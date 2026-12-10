extends RefCounted

const ForegroundOutline = preload("res://scripts/foreground_outline.gd")

const Rules := preload("res://scripts/grave_grinder.gd")
const AMBER := Color("ffae53")
const WHITE_HOT := Color("fff0ba")
const VIOLET := Color("dc65ff")
const SAW_CELL := Vector2(420, 190)
const SAW_ROOT := Vector2(95, 95)
const SAW_SCALE := 0.205
const WRIST_SCALE := 0.164
const JET_CELL := Vector2(400, 152)
const JET_MOUTH := Vector2(382, 76)

var running: ImageTexture
var flying: ImageTexture
var turbo_poses: ImageTexture
var turbo_chamas: ImageTexture

func load_art() -> bool:
	if running == null:
		running = load_sheet("res://assets/art/grave_grinder/corrida.webp")
	if flying == null:
		flying = load_sheet("res://assets/art/grave_grinder/serra-voadora.webp")
	return running != null and flying != null

func load_turbo() -> bool:
	if turbo_poses == null:
		turbo_poses = load_sheet("res://assets/art/grave_grinder/turbo-poses.webp")
	if turbo_chamas == null:
		turbo_chamas = load_sheet("res://assets/art/grave_grinder/turbo-chamas.webp")
	return turbo_poses != null and turbo_chamas != null

static func load_sheet(path: String) -> ImageTexture:
	var image := Image.new()
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return null
	return ImageTexture.create_from_image(image)

static func cell(index: int) -> Rect2:
	return Rect2(Vector2(index % 4, floori(float(index) / 4.0)) * Rules.CELL, Rules.CELL)

func paint_member(g, member: Dictionary, foot: Vector2, tint: Color) -> void:
	if not load_art():
		return
	var run = g.runner
	var power: Rules = run.grave_grinder
	var leading: bool = run.leader_index() >= 0 and int(run.members[run.leader_index()].id) == int(member.id)
	var airborne_saw := power.detached() and int(member.id) == power.owner
	var index := Rules.frame(member)
	var c: Node2D = g.paint_target
	var pose := power.turbo_pose(member)
	if pose >= 0 and load_turbo():
		var angle := power.pitch_for(member, leading)
		var strength := power.jet_strength(run, member)
		if strength > 0.0:
			paint_jet(c, power, member, pose, leading, float(run.elapsed), strength)
		var source := Rect2(Vector2(pose % 2, pose >> 1) * Rules.CELL, Rules.CELL)
		c.draw_set_transform(foot, angle)
		ForegroundOutline.region(c, turbo_poses,
			Rect2(-Rules.ORIGIN * Rules.SCALE, Rules.CELL * Rules.SCALE), source, tint)
		c.draw_set_transform(Vector2.ZERO)
		if not airborne_saw:
			var wrist := foot + power.body_offset(member, Rules.TURBO_GUIDES[pose], leading)
			saw(c, wrist, WRIST_SCALE, float(Rules.TURBO_WRIST_PITCH[pose]) + angle,
				floori(float(run.elapsed) * 29.0) % 4, tint)
		return
	c.draw_set_transform(foot, power.pitch_for(member, leading))
	ForegroundOutline.region(c, flying if airborne_saw else running,
		Rect2(-Rules.ORIGIN * Rules.SCALE, Rules.CELL * Rules.SCALE),
		cell(index >> 1 if airborne_saw else index), tint)
	c.draw_set_transform(Vector2.ZERO)

func paint_jet(c: Node2D, power: Rules, member: Dictionary, pose: int, leading: bool,
		time: float, strength: float) -> void:
	var angle: float = Rules.EXHAUST_PITCH[pose] + power.pitch_for(member, leading)
	var wave := time * 36.0 + float(member.id) * 0.7
	var frame := floori(wave * 0.76) % 4
	for nozzle in range(2):
		var mouth := power.exhaust(member, pose, leading, nozzle == 0)
		var length := (0.29 if nozzle == 0 else 0.36) * (0.91 + 0.09 * sin(wave + float(nozzle)))
		var size := Vector2(length * lerpf(0.32, 1.0, strength), length * 0.76)
		var origin := JET_MOUTH * size
		c.draw_set_transform(mouth, angle - PI + sin(wave + float(nozzle)) * 0.04)
		var source := Rect2(Vector2(float((frame + nozzle) % 4) * JET_CELL.x, 0), JET_CELL)
		c.draw_texture_rect_region(turbo_chamas, Rect2(-origin, JET_CELL * size), source,
			Color(Color.WHITE, strength * (0.75 if nozzle == 0 else 1.0)))
		c.draw_set_transform(Vector2.ZERO)
		c.draw_circle(mouth, 13.0 * strength, Color(AMBER, 0.16 * strength), true, -1, true)

func saw(c: Node2D, point: Vector2, scale: float, angle: float, frame: int, tint := Color.WHITE) -> void:
	if flying == null:
		return
	var source := Rect2(Vector2(270 + frame * 960, 1665), SAW_CELL)
	c.draw_set_transform(point, angle)
	ForegroundOutline.region(c, flying, Rect2(-SAW_ROOT * scale, SAW_CELL * scale), source, tint)
	c.draw_set_transform(Vector2.ZERO)

func pickup(g, point: Vector2) -> void:
	var t := float(g.ui_time)
	icon(g.paint_target, point, 38.0, t)

func icon(c: Node2D, point: Vector2, radius: float, time: float) -> void:
	if not load_art():
		return
	c.draw_circle(point, radius + 9.0, Color(VIOLET, 0.16), true, -1.0, true)
	c.draw_circle(point, radius, Color("33223b"), true, -1.0, true)
	c.draw_arc(point, radius, 0, TAU, 40, AMBER, 2.5, true)
	c.draw_arc(point, radius + 6.0, time * 2.4, time * 2.4 + 1.5, 18, VIOLET, 3.0, true)
	var span := radius * 0.0048
	saw(c, point - Vector2(radius * 0.46, 0.0), span, sin(time * 3.0) * 0.13, 0)

func paint_flight(g) -> void:
	var run = g.runner
	var power: Rules = run.grave_grinder
	if not power.active():
		return
	var c: Node2D = g.paint_target
	var scroll := Vector2(float(run.world_px), 0.0)
	if power.state == Rules.FlightState.WINDING and run.leader_index() >= 0:
		var lead: Dictionary = run.members[run.leader_index()]
		var point := power.wrist(run, lead, false) - scroll
		var amount := clampf(power.age / Rules.WINDUP, 0.0, 1.0)
		c.draw_arc(point, lerpf(27.0, 12.0, amount), -amount * TAU, -amount * TAU + 4.6,
			24, Color(AMBER, 0.4 + amount * 0.5), 2.4, true)
		return
	if not power.detached() or not load_art():
		return
	for i in range(1, power.trail.size()):
		var fade := float(i) / maxf(1.0, float(power.trail.size() - 1))
		var a := power.trail[i - 1] - scroll
		var b := power.trail[i] - scroll
		c.draw_line(a, b, Color(VIOLET, fade * fade * 0.23), 28.0 * fade, true)
		c.draw_line(a, b, Color(AMBER, fade * fade * 0.46), 11.0 * fade, true)
		c.draw_line(a, b, Color(WHITE_HOT, fade * 0.73), 3.2 * fade, true)
	var center := power.position - scroll
	c.draw_circle(center, 25.0, Color(VIOLET, 0.17), true, -1.0, true)
	c.draw_circle(center, 15.0, Color(AMBER, 0.16), true, -1.0, true)
	var glow_time := float(run.elapsed)
	for i in range(5):
		var t := fposmod(glow_time * 4.2 + float(i) * 0.19, 1.0)
		var spread := sin(float(i) * 5.2 + glow_time * 4.0) * t * 16.0
		var ember := center - power.direction * t * 59.0 + power.direction.orthogonal() * spread
		var color := VIOLET if i % 2 == 0 else WHITE_HOT
		c.draw_circle(ember, 1.6 + (1.0 - t) * 2.3, Color(color, (1.0 - t) * 0.88), true, -1.0, true)
	var scale := SAW_SCALE
	var lead: int = run.leader_index()
	if power.state == Rules.FlightState.INBOUND and lead >= 0 and power.turbo_pose(run.members[lead]) >= 0:
		scale = lerpf(SAW_SCALE, WRIST_SCALE, smoothstep(0.62, 1.0, power.age / Rules.RETURN))
	saw(c, center, scale, power.pitch, floori(glow_time * 34.0) % 4)

func hud(g, rect: Rect2) -> void:
	var power: Rules = g.runner.grave_grinder
	g.home_menu.slab(g, rect, Color("3b2935"), AMBER, 12, 2)
	icon(g.paint_target, rect.position + Vector2(35, 36), 23.0, float(g.ui_time))
	g.text(MonsterCatalog.GRAVE_GRINDER_NAME, rect.position + Vector2(67, 29), 20, AMBER, true, false, 2)
	var action := "SERRA TERRESTRE"
	var lead: int = g.runner.leader_index()
	if lead >= 0 and power.jet_strength(g.runner, g.runner.members[lead]) > 0.18:
		action = "DESCIDA LENTA" if g.jump_held and float(g.runner.members[lead].vy) >= 0.0 else "PULO TURBINADO"
	elif power.state == Rules.FlightState.INBOUND:
		action = "RECOLHENDO"
	elif power.detached():
		action = "SERRA EM VOO"
	elif power.turbo_upgraded:
		action = "SEGURE O PULO"
	elif power.upgraded:
		action = "SERRA VOADORA"
	g.text("%d s  ·  %s" % [ceili(power.left), action], rect.position + Vector2(67, 55), 14, g.CREAM, true, false, 1)
	g.paint_target.draw_rect(Rect2(rect.position + Vector2(67, 66),
		Vector2((rect.size.x - 86.0) * clampf(power.left / power.duration, 0.0, 1.0), 3.4)), AMBER)
