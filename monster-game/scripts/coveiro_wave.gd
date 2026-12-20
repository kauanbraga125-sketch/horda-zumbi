extends RefCounted

enum Result { NONE, HIT, DODGE }

const ART := "historia/coveiro-movimento/onda-espectral"
const WINDUP_AT := 2.66
const SPEED := 152.0
const WIDTH := 182.0
const HEIGHT := 33.0
const HIT_FROM := 10.0
const HIT_TO := 55.0
const PLAYER_RADIUS := 11.0
const VIOLET := Color("ab57ff")
const LILAC := Color("e2bdff")
const AQUA := Color("a5f2fb")
const CELLS: Array[Rect2] = [Rect2(57, 225, 782, 158), Rect2(929, 158, 806, 225),
	Rect2(42, 524, 806, 276), Rect2(930, 634, 808, 170)]
const CREST: Array[float] = [37.0, 45.0, 51.0, 40.0]
const BLADE_GUIDES: Array[Vector2] = [Vector2(362, 257), Vector2(394, 309)]

var active := false
var world_x := 0.0
var age := 0.0
var strikes := 0
var dodges := 0
var impact := Vector2.ZERO

var _atlas: Texture2D
var _track := 0.0
var _floor := 0.0
var _resolved := false
var _dissolve := 0.0
var _charge := 0.0
var _feedback := 0.0
var _follow_up := false
var _show_jump_hint := false
var _speed := SPEED

func load_art(art) -> bool:
	_atlas = art.landscape(ART)
	return _atlas != null and _atlas.get_size() == Vector2(1774, 887)

func reset(track: float) -> void:
	_track = track
	active = false
	world_x = 0.0
	age = 0.0
	strikes = 0
	dodges = 0
	_resolved = false
	_dissolve = 0.0
	_charge = 0.0
	_feedback = 0.0
	_follow_up = false
	_show_jump_hint = false

func charge(phase: float, release: float) -> bool:
	var start := _charge <= 0.0 and phase > WINDUP_AT and phase < release
	_charge = smoothstep(WINDUP_AT, release, phase) if phase < release else 0.0
	return start

func cast(point: Vector2, track: float, follow_up := false, always_prompt := false, speed_scale := 1.0) -> void:
	active = true
	world_x = point.x + track - 6.0
	_track = track
	_floor = point.y
	age = 0.0
	_resolved = false
	_dissolve = 0.0
	_feedback = 0.0
	_follow_up = follow_up
	_show_jump_hint = follow_up or always_prompt or strikes + dodges == 0
	_speed = SPEED * speed_scale

func time_to_leader(run) -> float:
	var leader: int = run.leader_index()
	if not active or _resolved or leader < 0:
		return INF
	return (world_x - float(run.world_px) + HIT_FROM - run.member_x(leader) - PLAYER_RADIUS) / (float(run.speed) + _speed)

func advance(delta: float, run) -> Result:
	_feedback = maxf(0.0, _feedback - delta)
	if not active:
		return Result.NONE
	var before := world_x - _track
	_track = float(run.world_px)
	world_x -= _speed * delta
	age += delta
	var front := world_x - _track
	_floor = run.ground_y(front + 24.0)
	if _resolved:
		_dissolve += delta
		active = _dissolve < 0.28
		return Result.NONE
	var crest_left := front + HIT_FROM - PLAYER_RADIUS
	var crest_right := before + HIT_TO + PLAYER_RADIUS
	var rear := INF
	var victim := -1
	var nearest := -INF
	for index: int in run.members.size():
		var member: Dictionary = run.members[index]
		if member.falling:
			continue
		var x := float(member.x)
		rear = minf(rear, x)
		if x >= crest_left and x <= crest_right and float(member.y) >= _floor - HEIGHT and x > nearest:
			victim = index
			nearest = x
	if victim >= 0 and run.damage(victim, "onda_espectral"):
		_resolved = true
		strikes += 1
		impact = Vector2(nearest, _floor - 16.0)
		return Result.HIT
	if rear != INF and front + HIT_TO + PLAYER_RADIUS < rear:
		dodges += 1
		_feedback = 0.78
		_resolved = true
		impact = Vector2(rear, _floor - 11.0)
		return Result.DODGE
	if age > 2.8:
		active = false
	return Result.NONE

func paint(game) -> void:
	if not active:
		return
	var canvas: Node2D = game.paint_target
	var x := world_x - _track
	var growth := lerpf(0.24, 1.0, smoothstep(0.0, 0.17, age))
	var fade := (1.0 - smoothstep(0.04, 0.28, _dissolve)) * smoothstep(0.0, 0.09, age)
	var frame := posmod(floori(age * 13.0), CELLS.size())
	var crest := CREST[frame] * growth
	var width := WIDTH * growth
	var glow_color := AQUA if _follow_up else VIOLET
	var tint := Color(0.75, 0.98, 1.0, fade) if _follow_up else Color(1, 1, 1, fade)
	var reflection := Vector2(x + width * 0.43, _floor + 2.0)
	game.cemetery_view.halo(game, reflection, Vector2(width * 1.19, 19.0), Color(glow_color, 0.54 * fade))
	game.cemetery_view.halo(game, Vector2(x + width * 0.22, _floor - crest * 0.39),
		Vector2(width * 0.75, crest * 1.63), Color(glow_color, 0.38 * fade))
	canvas.draw_texture_rect_region(_atlas, Rect2(x, _floor - crest + 1, width, crest), CELLS[frame], tint, false, true)
	for index in 8:
		var drift := fposmod(age * 2.95 + float(index) * 0.135, 1.0)
		var point := Vector2(x + width * (0.17 + 0.97 * drift), _floor - 3.0 - 21.0 * sin(drift * PI))
		var alpha := fade * sin(drift * PI) * 0.82
		var color := AQUA if index % 3 == 0 else LILAC
		canvas.draw_line(point - Vector2(4.2, -1), point, Color(color, alpha), 1.35, true)
		canvas.draw_circle(point, 1.5, Color(color, alpha), true, -1.0, true)

func paint_charge(game, coveiro) -> void:
	if _charge <= 0.0:
		return
	var canvas: Node2D = game.paint_target
	var origin: Vector2 = coveiro.sprite_origin()
	var cel: int = coveiro.pose
	var lantern: Vector2 = coveiro.art_point(coveiro._sprite.attachment(coveiro.LANTERNS[cel], cel), origin)
	var guide := BLADE_GUIDES[1 if cel == coveiro.Pose.LOWER else 0]
	var blade: Vector2 = coveiro.art_point(coveiro._sprite.attachment(guide, cel), origin)
	var pulse := 0.78 + 0.22 * sin(float(game.runner.elapsed) * 19.0)
	game.cemetery_view.halo(game, lantern, Vector2(34, 36), Color(VIOLET, _charge * 0.89))
	game.cemetery_view.halo(game, blade, Vector2(45, 36), Color(LILAC, _charge * 0.84 * pulse))
	for index in 6:
		var progress := fposmod(float(game.runner.elapsed) * 2.4 + index * 0.16, 1.0)
		var bead := lantern.lerp(blade, progress) - Vector2(0, sin(progress * PI) * 18.5)
		canvas.draw_circle(bead, 1.2 + 0.95 * sin(progress * PI), Color(AQUA, _charge * pulse), true, -1.0, true)
	for index in 5:
		var x := float(coveiro.x) + 21.0 - 39.0 * index - 17.0 * fposmod(float(game.runner.elapsed) * 2.65, 1.0)
		var floor_y: float = game.runner.ground_y(x)
		var point := Vector2(x, floor_y + 1.0)
		var opacity := _charge * (0.91 - 0.11 * index)
		game.cemetery_view.halo(game, point, Vector2(39, 13), Color(VIOLET, opacity * 0.50))
		canvas.draw_polyline(PackedVector2Array([point + Vector2(8, -4), point + Vector2(-6, 0),
			point + Vector2(8, 4)]), Color(LILAC, opacity), 1.7, true)

func wants_jump_hint(run) -> bool:
	var leader: int = run.leader_index()
	if leader < 0 or not _show_jump_hint:
		return false
	var arrival := time_to_leader(run)
	var floor_y: float = run.ground_y(run.member_x(leader))
	return arrival > 0.20 and arrival <= 0.44 and float(run.members[leader].y) >= floor_y - 14.0

func paint_feedback(game, show_dodge := true) -> void:
	var run = game.runner
	var leader: int = run.leader_index()
	if leader < 0:
		return
	var x: float = run.member_x(leader)
	var floor_y: float = run.ground_y(x)
	var feet_y: float = run.members[leader].y
	if show_dodge and _feedback > 0.0:
		var rise := 24.0 * (1.0 - _feedback / 0.78)
		game.text("DESVIOU!", Vector2(x, minf(floor_y - 135.0, feet_y - 122.0) - rise), 19,
			Color(AQUA, minf(1.0, _feedback * 2.7)), true, true, 2)
		return
	if wants_jump_hint(run):
		var message := "PULE DE NOVO!" if _follow_up else "PULE!"
		game.text(message, Vector2(x + 8.0, floor_y - 137.0), 20, AQUA if _follow_up else LILAC, true, true, 3)
