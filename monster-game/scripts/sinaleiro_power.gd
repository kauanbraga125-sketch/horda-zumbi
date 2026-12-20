extends RefCounted

const Art = preload("res://scripts/sinaleiro_art.gd")
const WARNING_SECONDS := 3.0
const RETURN_SECONDS := 1.78

enum Phase { REST, WARNING, STOP }

var phase := Phase.REST
var phase_age := 0.0
var bonus_active := false


func reset() -> void:
	phase = Phase.REST
	phase_age = 0.0
	bonus_active = false


func expire() -> void:
	phase = Phase.STOP
	phase_age = 0.0


func advance(run, dt: float) -> void:
	phase_age += dt
	var due := false
	bonus_active = false
	for left in [run.perk_left, run.boost_left, run.blessings.left, run.awakening.left, run.scrap.left, run.bone_spring.left, run.titan.left, run.gravewing.left]:
		if left > 0.0:
			bonus_active = true
			due = due or left <= WARNING_SECONDS + .00001
	if phase == Phase.STOP and phase_age < RETURN_SECONDS:
		return
	var desired := Phase.WARNING if due else Phase.REST
	if desired != phase:
		phase = desired
		phase_age = 0.0


func flight_offset() -> Vector2:
	if phase == Phase.REST:
		return Vector2.ZERO
	var stop := phase == Phase.STOP
	var forward := smoothstep(0.0, .32 if stop else .47, phase_age)
	var back := smoothstep(.93 if stop else .79, RETURN_SECONDS if stop else 1.62, phase_age)
	var thrust := forward * (1.0 - back)
	var surge := 26.0 * sin(PI * forward)
	return Vector2((261.0 if stop else 223.0) * thrust + surge,
		-(36.0 if stop else 19.0) * thrust - 21.0 * sin(PI * thrust))


func lamp_index() -> int:
	if phase == Phase.STOP: return Art.RED
	if phase == Phase.WARNING: return Art.YELLOW
	return Art.GREEN if bonus_active else Art.YELLOW


func lamp_intensity(clock: float) -> float:
	if phase == Phase.REST:
		return .87 + .10 * sin(clock * 3.8) if bonus_active else .38 + .09 * sin(clock * 3.8)
	var beat := fposmod(phase_age, .31 if phase == Phase.STOP else .46)
	return .03 + .97 * (1.0 - smoothstep(.155, .208, beat))


func paint(game, bird) -> void:
	var canvas: Node2D = game.paint_target
	var point: Vector2 = bird.point + flight_offset()
	var view: Rect2 = game.full_rect()
	var view_canvas: Node2D = game.foreground_canvas
	var low := view_canvas.to_local(game.to_global(view.position + Vector2(23.0, 140.0)))
	var high := view_canvas.to_local(game.to_global(view.end - Vector2(23.0, 10.0)))
	# The whole sprite and its lamp stay clear of the HUD during the sprint.
	point.x = clampf(point.x, low.x + 99.0, high.x - 81.0)
	point.y = clampf(point.y, low.y + 86.0, high.y - 108.0)
	var stressed := phase != Phase.REST
	var lean := -.135 * sin(PI * smoothstep(0.0, .65, phase_age)) if stressed else 0.0
	if stressed:
		point += Vector2(cos(31.0 * phase_age), sin(24.0 * phase_age)) * (2.0 if phase == Phase.STOP else .85)
	Art.paint(canvas, point, bird.clock, int(phase), lamp_index(), lamp_intensity(bird.clock), Art.WORLD_SCALE, lean)
