extends RefCounted

enum Pattern {
	CROWS, WAVE, DOUBLE_WAVE, SEPARATED_CROWS, COFFIN_CROSSING,
	TRICK_CROSSING, LANTERN_DESCENDS, LANTERN_ASCENDS, RETURNING_BELL,
	ECLIPSE, ROAD_TRAPS, WAVE_AND_CROWS,
}

const Motion = preload("res://scripts/coveiro_motion.gd")
const Wave = preload("res://scripts/coveiro_wave.gd")
const Crows = preload("res://scripts/coveiro_crows.gd")
const Crossing = preload("res://scripts/coveiro_crossing.gd")
const CrossingView = preload("res://scripts/coveiro_crossing_view.gd")
const Feints = preload("res://scripts/coveiro_feints.gd")
const FeintsView = preload("res://scripts/coveiro_feints_view.gd")
const Eclipse = preload("res://scripts/coveiro_eclipse.gd")
const EclipseView = preload("res://scripts/coveiro_eclipse_view.gd")
const Fight = preload("res://scripts/coveiro_fight.gd")
const FightView = preload("res://scripts/coveiro_fight_view.gd")


var coveiro := Motion.new()
var wave := Wave.new()
var echo := Wave.new()
var crows := Crows.new()
var crossing := Crossing.new()
var crossing_view := CrossingView.new()
var feints := Feints.new()
var feints_view := FeintsView.new()
var eclipse := Eclipse.new()
var eclipse_view := EclipseView.new()
var fight := Fight.new()
var fight_view := FightView.new()
var pattern := Pattern.TRICK_CROSSING
var _patterns: Array[int] = []
var _decoy_layout := 0
var _finishing_pattern := false
var _art_ready := false

func load_art(art) -> bool:
	if not _art_ready:
		_art_ready = coveiro.load_art(art) and wave.load_art(art) and echo.load_art(art) and crows.load_art(art) \
			and crossing.load_art(art) and feints_view.load_art(art) and eclipse_view.load_art(art) and fight_view.load_art(art)
	return _art_ready

func start(game, checkpoint := false, keep_ride := false) -> void:
	var runner = game.runner
	crossing.opened_at = INF
	crossing.cleared_at = INF
	crossing.decoys.clear()
	if not keep_ride:
		coveiro.reset(runner.world_px, runner.ANCHOR, runner.ground_y(runner.ANCHOR))
	wave.reset(runner.world_px)
	echo.reset(runner.world_px)
	crows.reset(runner.world_px)
	feints.reset()
	fight.start(runner, checkpoint)
	runner.coveiro_crossing = crossing
	begin_round(game)

func next_pattern(game) -> void:
	var runner = game.runner
	if not _patterns.is_empty():
		set_pattern(game, _patterns.pop_front())
	elif fight.state == Fight.State.ATTACK:
		fight.offer_shard(runner)
		game.sound.play("ritual_fill", -19)

func begin_round(game) -> void:
	var runner = game.runner
	fight.start_round(runner)
	match fight.level:
		1:
			_patterns.assign([Pattern.WAVE, Pattern.CROWS, Pattern.LANTERN_DESCENDS,
				Pattern.RETURNING_BELL, Pattern.COFFIN_CROSSING, Pattern.ECLIPSE])
		2:
			_patterns.assign([Pattern.ROAD_TRAPS, Pattern.DOUBLE_WAVE, Pattern.SEPARATED_CROWS,
				Pattern.LANTERN_ASCENDS, Pattern.TRICK_CROSSING, Pattern.RETURNING_BELL])
		3:
			_patterns.assign([Pattern.WAVE_AND_CROWS, Pattern.ROAD_TRAPS, Pattern.ECLIPSE])
	next_pattern(game)

func set_pattern(game, next: int) -> void:
	var runner = game.runner
	pattern = next
	coveiro.age = 0.0
	_finishing_pattern = false
	if pattern == Pattern.COFFIN_CROSSING:
		crossing.plan(runner)
	elif pattern == Pattern.TRICK_CROSSING:
		crossing.plan(runner, _decoy_layout)
		_decoy_layout = (_decoy_layout + 1) % Crossing.DECOY_LAYOUTS.size()
	elif pattern == Pattern.ECLIPSE:
		eclipse.reset(runner, fight.level == 1)
	elif pattern == Pattern.ROAD_TRAPS:
		fight.plan_road(runner)

func crossing_pattern() -> bool:
	return pattern in [Pattern.COFFIN_CROSSING, Pattern.TRICK_CROSSING]

func spell_kind() -> int:
	match pattern:
		Pattern.LANTERN_DESCENDS:
			return Feints.Kind.LANTERN_DESCENDS
		Pattern.LANTERN_ASCENDS:
			return Feints.Kind.LANTERN_ASCENDS
		Pattern.RETURNING_BELL:
			return Feints.Kind.BELL
	return -1

func advance(game, step: float) -> void:
	var runner = game.runner
	if fight.state != Fight.State.ATTACK:
		advance_counter(game, step)
		return
	if pattern == Pattern.ECLIPSE:
		advance_eclipse(game, step)
		return
	if pattern == Pattern.ROAD_TRAPS:
		coveiro.sail_with_throw(step, runner.world_px, runner.ANCHOR, runner.ground_y(coveiro.x), 7.0, -1)
		if fight.road_clear(runner):
			next_pattern(game)
		return
	if crossing_pattern():
		advance_crossing(game, step)
		return
	var spell := spell_kind()
	if spell >= 0:
		advance_spell(game, step, spell)
		return
	advance_attack(game, step)

func advance_attack(game, step: float) -> void:
	var runner = game.runner
	if _finishing_pattern:
		coveiro.sail_with_throw(step, runner.world_px, runner.ANCHOR, runner.ground_y(coveiro.x), 0.0, -1)
		advance_projectiles(game, step)
		if not wave.active and not echo.active and not crows.active:
			next_pattern(game)
		return
	var pace := fight.pace()
	var before := coveiro.age
	var contact := coveiro.advance(step, runner.world_px, runner.ANCHOR, runner.ground_y(coveiro.x), pace)
	if coveiro.age < before:
		_finishing_pattern = true
		return
	var aerial := pattern in [Pattern.CROWS, Pattern.SEPARATED_CROWS]
	var combo := pattern == Pattern.WAVE_AND_CROWS
	var warning := crows.charge(coveiro.age) if aerial else wave.charge(coveiro.age, Motion.PLANT_AT)
	if warning:
		game.sound.play("power_warning", -21)
	if aerial and before < Crows.CAST_AT and coveiro.age >= Crows.CAST_AT:
		var light := crows.lantern(coveiro)
		crows.cast(light, runner.world_px, pattern == Pattern.SEPARATED_CROWS, false, pace)
		game.effects.spark(light, Crows.AMBER, 12)
		game.sound.play("creeper_wing", -17)
		game.sound.play("soul_capture", -23)
	match contact:
		Motion.Contact.SHOVEL:
			game.sound.play("metal_push", -22)
			if not aerial:
				wave.cast(coveiro.contact_point, runner.world_px, false, not combo, pace)
				game.sound.play("creeper_wing", -20)
			if combo:
				var light := crows.lantern(coveiro)
				crows.cast(light, runner.world_px, false, true, pace)
				game.effects.spark(light, Crows.AMBER, 13)
		Motion.Contact.LANDING:
			game.sound.play("land", -18)
			if pattern == Pattern.DOUBLE_WAVE:
				var nose := Vector2(coveiro.x - 32.0, coveiro.floor_y)
				echo.cast(nose, runner.world_px, true, false, pace)
				game.effects.spark(nose, Wave.AQUA, 12)
				game.sound.play("creeper_wing", -19)
	advance_projectiles(game, step)

func advance_projectiles(game, delta: float) -> void:
	var runner = game.runner
	advance_wave(game, wave, delta)
	advance_wave(game, echo, delta)
	match crows.advance(delta, runner):
		Crows.Result.HIT:
			game.effects.spark(crows.impact, Crows.EMBER, 15)
		Crows.Result.DODGE:
			game.effects.spark(crows.impact, Crows.AMBER, 8)
			game.sound.play("perfect", -21)

func advance_crossing(game, delta: float) -> void:
	var runner = game.runner
	var world_x: float = runner.world_px + coveiro.x
	var rise := smoothstep(crossing.left - 156.0, crossing.left, world_x)
	var descend := smoothstep(crossing.right - 10.0, crossing.right + 148.0, world_x)
	var lift := rise * (1.0 - descend) * (40.0 + 7.0 * sin(float(runner.elapsed) * 4.7))
	coveiro.sail_with_throw(delta, runner.world_px, runner.ANCHOR, runner.ground_y(coveiro.x), lift, crossing.throw_frame(runner))
	crossing.advance(game, coveiro)
	if crossing.cleared_at != INF:
		coveiro.age = 0.0
		next_pattern(game)

func advance_spell(game, delta: float, spell: int) -> void:
	var runner = game.runner
	var before := coveiro.age
	coveiro.age += delta * fight.pace()
	var phase := coveiro.age
	var lift := 19.0 * sin(clampf((phase - Feints.CAST_AT + 0.18) / 0.67, 0.0, 1.0) * PI)
	coveiro.sail_with_throw(delta, runner.world_px, runner.ANCHOR, runner.ground_y(coveiro.x), lift, feints.throw_frame(phase))
	if before < Feints.WINDUP_AT and phase >= Feints.WINDUP_AT:
		game.sound.play("power_warning", -22)
	if before < Feints.CAST_AT and phase >= Feints.CAST_AT:
		feints.cast(spell, coveiro.throw_point(), game)
	feints.advance(game)
	if phase >= Motion.PERIOD and not feints.active:
		coveiro.age = 0.0
		next_pattern(game)

func advance_eclipse(game, step: float) -> void:
	var runner = game.runner
	var phase := eclipse.elapsed + step
	var lift := (14.0 + 3.0 * sin(phase * 6.2)) * eclipse.shade()
	coveiro.sail_with_throw(step, runner.world_px, runner.ANCHOR, runner.ground_y(coveiro.x), lift, eclipse.throw_frame(phase))
	eclipse.advance(game, coveiro.throw_point())
	if eclipse.elapsed - eclipse.cleared_at >= Eclipse.SHATTER_TIME:
		next_pattern(game)

func advance_counter(game, step: float) -> void:
	var runner = game.runner
	var age := float(runner.elapsed) - fight.state_started
	var reacted := fight.state == Fight.State.COUNTER and fight.hit != Fight.Hit.NONE
	var recoil := 0.0
	if reacted:
		var progress := clampf((age - Fight.HIT_AT) / 0.97, 0.0, 1.0)
		recoil = sin(PI * progress)
	var y: float = runner.ground_y(coveiro.x)
	coveiro.sail_with_throw(step, runner.world_px, runner.ANCHOR, y, 6.0 + 62.0 * recoil, 3 if reacted and recoil > 0.15 else -1, recoil)
	if pattern == Pattern.ECLIPSE:
		eclipse.advance(game, coveiro.throw_point())
	match fight.advance(game, boss_center()):
		Fight.Result.REPEAT_ATTACK:
			var encore := [Pattern.WAVE, Pattern.DOUBLE_WAVE, Pattern.WAVE_AND_CROWS]
			set_pattern(game, encore[fight.level - 1])
		Fight.Result.NEXT_ROUND:
			if runner.active_count() < 3:
				runner.add_member(0, false)
				game.sound.play("recruit", -22)
			begin_round(game)
		Fight.Result.WON:
			runner.cemetery_mission.won = runner.active_count() > 0
			runner.finish()

func boss_center() -> Vector2:
	return coveiro.sprite_origin() - Vector2(0.0, 59.0)

func advance_wave(game, attack, delta: float) -> void:
	var runner = game.runner
	match attack.advance(delta, runner):
		Wave.Result.HIT:
			game.effects.spark(attack.impact, Wave.LILAC, 14)
		Wave.Result.DODGE:
			game.effects.spark(attack.impact, Wave.AQUA, 8)
			game.sound.play("perfect", -21)

func paint_ground(game, offset: float) -> void:
	crossing_view.paint_road(game, crossing, offset)

func paint_backdrop(game) -> void:
	fight_view.paint_atmosphere(game, fight)
	if pattern == Pattern.ECLIPSE:
		eclipse_view.paint_sky(game, eclipse)

func paint_world(game) -> void:
	wave.paint(game)
	echo.paint(game)
	if fight.health > 0 or (fight.hit == Fight.Hit.FINAL and not game.runner.dead):
		coveiro.paint(game)
	if pattern == Pattern.ECLIPSE:
		eclipse_view.paint(game, eclipse, coveiro, false)
	if crossing_pattern():
		crossing_view.paint_throw(game, coveiro)
	crossing_view.paint_feedback(game, crossing)
	feints_view.paint(game, feints, coveiro, spell_kind())
	crows.paint(game)
	wave.paint_charge(game, coveiro)
	crows.paint_charge(game, coveiro)
	if pattern != Pattern.WAVE_AND_CROWS:
		wave.paint_feedback(game, not echo.wants_jump_hint(game.runner))
	echo.paint_feedback(game)
	crows.paint_feedback(game)
	var phase := coveiro.age
	if phase > 2.72 and phase < Motion.PLANT_AT:
		var caption_at := Vector2(coveiro.x, coveiro.floor_y - 157.0)
		if pattern == Pattern.DOUBLE_WAVE:
			game.text("ONDA DUPLA", caption_at, 17, Wave.LILAC, true, true, 2)
		elif pattern == Pattern.SEPARATED_CROWS:
			game.text("DUAS LEVAS", caption_at, 17, Crows.AMBER, true, true, 2)
	fight_view.paint_world(game, fight, boss_center())
	if pattern == Pattern.WAVE_AND_CROWS and fight.state == Fight.State.ATTACK:
		fight_view.paint_combo(game, wave)
	elif pattern == Pattern.ROAD_TRAPS and fight.state == Fight.State.ATTACK:
		fight_view.paint_road_warning(game)
