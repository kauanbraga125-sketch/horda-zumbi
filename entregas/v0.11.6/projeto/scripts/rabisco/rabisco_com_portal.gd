extends "caos_de_papel.gd"
## Rolls the rare encounter at the same entry point as the ordinary power.

const Encounter = preload("boca_do_esgoto.gd")
const Graphite = preload("ceu_de_papel_arte.gd")
const PORTAL_CHANCE := .05
const DRAW_IN := .36
const DRAW_OUT := 1.44
const GATE := [
	Vector2(-101,-5), Vector2(-85,-26), Vector2(-91,-49), Vector2(-81,-69),
	Vector2(-94,-93), Vector2(-87,-118), Vector2(-77,-138), Vector2(-76,-164),
	Vector2(-52,-180), Vector2(-45,-199), Vector2(-24,-197), Vector2(-4,-218),
	Vector2(13,-207), Vector2(34,-212), Vector2(57,-191), Vector2(76,-182),
	Vector2(73,-169), Vector2(97,-152), Vector2(93,-123), Vector2(101,-99),
	Vector2(88,-71), Vector2(102,-49), Vector2(92,-25), Vector2(103,-5),
	Vector2(75,1), Vector2(51,-8), Vector2(24,1), Vector2(1,-8),
	Vector2(-28,1), Vector2(-50,-6), Vector2(-74,1), Vector2(-101,-5),
]

var deck_rng := RandomNumberGenerator.new()
var portal_used := false
var portal_entries := 0
var run_stamp := 0
var gate: Node2D
var encounter: Encounter
var gate_age := -1.0
var reentry := -1.0
var gate_anchor := Vector2.ZERO
var gate_path := Curve2D.new()
var frozen_at := 0.0
var flag_owned := false
var thaw_was_frozen := false
var portal_joined: Array[int] = []

func setup(host, atlas: String) -> bool:
	if not super.setup(host, atlas):
		return false
	deck_rng.randomize()
	run_stamp = int(run.run_seed)
	for point in GATE:
		gate_path.add_point(point)
	gate_path.bake_interval = 4.0
	gate = new_layer(2, paint_gate)
	var full_screen := CanvasLayer.new()
	full_screen.layer = 24
	add_child(full_screen)
	encounter = Encounter.new()
	full_screen.add_child(encounter)
	if not encounter.setup(host):
		return false
	encounter.completed.connect(return_to_run)
	return true

func take_portal(sample: float) -> bool:
	if portal_used or sample >= PORTAL_CHANCE:
		return false
	portal_used = true
	return true

func _input(event: InputEvent) -> void:
	if is_instance_valid(game) and game.screen != "run":
		return
	if encounter != null and encounter.on_input(event):
		get_viewport().set_input_as_handled()
		return
	if gate_age < 0 and not (is_instance_valid(game) and game.capture_freeze):
		super._input(event)

func _physics_process(dt: float) -> void:
	if encounter == null:
		return
	if run_stamp != int(run.run_seed):
		run_stamp = int(run.run_seed)
		portal_used = false
		portal_entries = 0
		portal_joined.clear()
		gate_age = -1.0
		reentry = -1.0
		encounter.phase = Encounter.Phase.HIDDEN
		encounter.hide()
		clear_ordinary()
		thaw()
		gate.queue_redraw()
	if encounter.phase != Encounter.Phase.HIDDEN:
		encounter.visible = game.screen == "run"
		if encounter.visible:
			tick(dt)
	elif playable():
		tick(dt)

func cast() -> void:
	if gate_age >= 0 or age >= 0 or game.capture_freeze:
		return
	if not take_portal(deck_rng.randf()):
		super.cast()
		return
	gate_age = 0.0
	var x := lead().x + float(run.world_px) + float(run.last_effective_speed) * 1.90 + 96.0
	gate_anchor = Vector2(x, road(x))
	game.show_toast("RABISCO • PORTAL DE PAPEL", 1.65)
	game.sound.play("space_energy", -15)

func tick(dt: float) -> void:
	if encounter.phase != Encounter.Phase.HIDDEN:
		encounter.advance(dt)
		return
	if gate_age < 0.0:
		super.tick(dt)
		# The host can fire the ability again after the ordinary scene has cleared.
		if age > 13.0:
			clear_ordinary()
		return
	clock += dt
	gate_age += dt
	if reentry >= 0.0:
		reentry += dt
		pose_bird(dt)
		if reentry > .77:
			reentry = -1.0
			gate_age = -1.0
	else:
		paint_flight(dt)
		var from_horde := street(gate_anchor).x - lead().x
		if gate_age >= DRAW_OUT + .13 and from_horde <= 41.0:
			enter_portal()
	gate.queue_redraw()
	accent.queue_redraw()

func clear_ordinary() -> void:
	age = -1.0
	stages.clear()
	civilians.clear()
	splashes.clear()
	captured.assign([0, 0, 0])
	tip_seen.assign([false, false, false])
	joined_ids.clear()
	plane_callout = false

func paint_flight(dt: float) -> void:
	var rise := smoothstep(DRAW_IN - .31, DRAW_IN, gate_age)
	var done := smoothstep(DRAW_OUT + .02, DRAW_OUT + .48, gate_age)
	var blend := rise * (1.0 - done)
	var home := Vector2(minf(lead().x, float(run.ANCHOR)) - 39.0, lead().y - 208)
	wing_time += dt * lerpf(1.0, 1.21, blend)
	rig.set_flight(wing_time)
	rig.rotation = blend * (.08 + sin(gate_age * 19.0) * .044)
	var foot := (rig.roller_contact() * rig.scale.x).rotated(rig.rotation)
	rig.position = home.lerp(tip_world() - foot, blend)

func progress() -> float:
	return clampf(inverse_lerp(DRAW_IN, DRAW_OUT, gate_age), 0, 1)

func tip_world() -> Vector2:
	return street(gate_anchor) + gate_path.sample_baked(progress() * gate_path.get_baked_length())

func enter_portal() -> void:
	var point: Vector2 = game.world_canvas.get_global_transform_with_canvas() * (street(gate_anchor) - Vector2(0, 100))
	var view := get_viewport_rect().size
	var factor := minf(view.x / Encounter.SIZE.x, view.y / Encounter.SIZE.y)
	point = (point - (view - Encounter.SIZE * factor) * .5) / factor
	frozen_at = run.world_px
	thaw_was_frozen = game.capture_freeze
	flag_owned = true
	game.capture_freeze = true
	game.jump_held = false
	game.jump_touches.clear()
	run.release_jump()
	portal_entries += 1
	game.sound.play("sewer_gate", -13)
	encounter.start(point)

func return_to_run(amount: int) -> void:
	reentry = 0.0
	var origin := lead()
	for index in range(amount):
		var x := origin.x - 18.0 - 28.0 * index
		var position := Vector2(x, run.ground_y(x) - 5.0 - (index % 3) * 9.0)
		var person := {
			"kind": "civilian", "taken": false, "state": "normal", "group": -1,
			"rescued": false, "from_vehicle": false, "x": x, "y": position.y,
		}
		var before := run.members.size()
		run.complete_capture(person, position)
		if run.members.size() > before:
			portal_joined.append(int(run.members[-1].id))
		game.effects.spark(position - Vector2(0, 48), Ink.INK, 9)
	thaw()
	if amount > 0:
		game.show_toast("PORTAL DE PAPEL  •  +%d NA HORDA" % portal_joined.size(), 2.05)
	game.sound.play("tunnel_exit", -16)

func thaw() -> void:
	if flag_owned and is_instance_valid(game):
		game.capture_freeze = thaw_was_frozen
		flag_owned = false

func _exit_tree() -> void:
	thaw()

func paint_accents() -> void:
	if gate_age < 0.0:
		super.paint_accents()
	elif progress() > 0.0 and progress() < 1.0:
		var point := tip_world()
		accent.draw_circle(point, 15, Color(Graphite.FIBRE, .36), true, -1, true)
		accent.draw_circle(point, 5, Graphite.PAPER, true, -1, true)

func paint_gate() -> void:
	var portion := progress()
	if gate_age < 0 or portion <= 0.0:
		return
	var anchor := street(gate_anchor)
	var opacity := 1.0 if reentry < 0.0 else (1.0 - smoothstep(.06, .76, reentry))
	if opacity < .01:
		return
	var ran := gate_path.get_baked_length() * portion
	var outline := PackedVector2Array()
	var count := maxi(2, ceili(portion * 99.0))
	for i in range(count + 1):
		outline.append(anchor + gate_path.sample_baked(ran * i / count))
	gate.draw_polyline(outline, Color(Graphite.FIBRE, .24 * opacity), 17.0, true)
	if portion >= .999:
		var fill := PackedVector2Array()
		var uv := PackedVector2Array()
		for i in range(GATE.size() - 1):
			fill.append(anchor + GATE[i])
			var such: Vector2 = GATE[i]
			uv.append(Vector2(.04+(such.x+103)/219.0*.76,.03+(such.y+218)/240.0*.86))
		gate.draw_polygon(fill, PackedColorArray([Color(Color.WHITE,opacity)]), uv, encounter.sky)
		var open := smoothstep(DRAW_OUT + .025, DRAW_OUT + .56, gate_age)
		if reentry >= 0.0:
			open *= 1.0-smoothstep(.06,.58,reentry)
		paint_flap(anchor, -1.0, open, opacity)
		paint_flap(anchor, 1.0, open, opacity)
		for i in range(13):
			var elapsed := maxf(gate_age - DRAW_OUT, 0.0)
			var p := fposmod(elapsed * 1.7 + i * .27, 1.0)
			var direction := Vector2.from_angle(i*7.61)
			var at := anchor - Vector2(0,110) + direction*(83+69*p) + Vector2(17*p,45*p*p)
			var crease := direction.orthogonal()*3.4
			var shade := opacity * open * (1.0-p)
			gate.draw_colored_polygon(PackedVector2Array([at+crease,at+direction*7,at-crease]),Color(Graphite.PAPER,shade))
	Graphite.line(gate, outline, Graphite.FIBRE, 7.1, opacity)
	Graphite.line(gate, outline, Graphite.PAPER, 3.4, opacity)

func paint_flap(anchor: Vector2, side: float, open: float, opacity: float) -> void:
	var inner := lerpf(0, 102.0, open)
	var outer := lerpf(82.0, 133.0, open)
	var wing := PackedVector2Array([
		anchor + Vector2(side*inner,-194),
		anchor + Vector2(side*(inner+6),-161),
		anchor + Vector2(side*(inner-5),-128),
		anchor + Vector2(side*(inner+9),-91),
		anchor + Vector2(side*(inner+1),-58),
		anchor + Vector2(side*(inner+6),-15),
		anchor + Vector2(side*outer,-18-open*26),
		anchor + Vector2(side*(outer+7),-98),
		anchor + Vector2(side*(outer-12),-164+open*35),
		anchor + Vector2(side*lerpf(39,110,open),-186+open*28),
	])
	gate.draw_colored_polygon(wing, Color(Graphite.PAPER.lerp(Graphite.FIBRE, open * .56), opacity))
	wing.append(wing[0])
	Graphite.line(gate, wing, Graphite.SOFT, 2.5, opacity * .89)
	for i in range(12):
		var y := -133.0 + i * 8.3
		var x := side * lerpf(inner + 10, outer - 10, .53 + .16 * cos(i))
		Graphite.line(gate, PackedVector2Array([anchor+Vector2(x,y),anchor+Vector2(x+side*7,y+6)]),
			Graphite.SOFT, 1.25, opacity*.69)
