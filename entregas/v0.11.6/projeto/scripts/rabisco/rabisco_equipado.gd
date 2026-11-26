extends Node2D

const Flight = preload("rabisco_voo.gd")
const Titan = preload("tita_de_papel.gd")
const TitanArt = preload("tita_arte.gd")
const Track = preload("rabisco_pista.gd")
const Sketch = preload("rascunho_vivo.gd")
const Paper = preload("rabisco_com_portal.gd")
const CONTROLS = [["tita", "TITÃ DE PAPEL"], ["pista", "PISTA DE PAPEL"], ["rascunho", "RASCUNHO VIVO"], ["caos", "CAOS DE PAPEL"]]
const ASSETS := "res://assets/art/bird_powers/rabisco/"

var game
var run
var slot_index := 0
var rig: Flight
var titan_art: TitanArt
var effect: Node2D
var mode := ""
var flight_time := 0.0
var spent: Dictionary = {}
var portal_used := false
var portal_rng := RandomNumberGenerator.new()

func bind(host, index: int) -> bool:
	game = host
	run = host.runner
	slot_index = index
	portal_rng.seed = int(run.run_seed) + 19237
	rig = Flight.new()
	add_child(rig)
	rig.scale = Vector2.ONE * 0.35
	rig.z_index = 4
	return rig.load_art(Flight.ATLAS_PATH)

func busy() -> bool:
	return not mode.is_empty()

func resting() -> Vector2:
	var slot = run.bird if slot_index == 0 else run.bird.companion
	var point: Vector2 = slot.point
	point.y = maxf(point.y - 46.0, float(run.view_top) + 132.0 + slot_index * 54.0)
	return point

func pose_opening(intro, seconds: float, incoming: bool) -> void:
	var transform_: Transform2D = intro.flight_pose(game.scenery.view_left, slot_index, resting(), seconds, incoming)
	rig.position = transform_.origin
	rig.rotation = transform_.get_rotation()
	flight_time = seconds
	rig.set_flight(seconds)

func use(key: String) -> bool:
	if busy() or spent.get(key, false):
		return false
	if key == "tita":
		if not run.papel.can_cast(run):
			return false
		if titan_art == null:
			titan_art = TitanArt.new()
			add_child(titan_art)
			titan_art.z_index = 3
			if not titan_art.setup(game, ASSETS + "tita_pecas.png"):
				titan_art.queue_free()
				titan_art = null
				return false
		if run.papel.cast(run):
			mode = key
			spent[key] = true
			game.show_toast("RABISCO • TITÃ DE PAPEL", 1.2)
			return true
		return false
	match key:
		"pista": effect = Track.new()
		"rascunho": effect = Sketch.new()
		"caos": effect = Paper.new()
		_: return false
	add_child(effect)
	if not effect.setup(game, Flight.ATLAS_PATH):
		clear_effect()
		return false
	effect.set_process_input(false)
	effect.set_physics_process(false)
	rig.hide()
	mode = key
	match key:
		"pista": effect.begin_draw()
		"rascunho":
			effect.cast()
			spent[key] = true
		"caos":
			effect.deck_rng = portal_rng
			effect.portal_used = portal_used
			effect.cast()
			portal_used = effect.portal_used
	return true

func track_step(dt: float) -> float:
	if mode != "pista":
		return dt
	var bypass: bool = effect.tick(dt)
	if effect.phase == Track.Phase.DONE:
		spent[mode] = true
		clear_effect()
	elif effect.phase == Track.Phase.READY:
		clear_effect()
	if bypass:
		return 0.0
	return dt * effect.speed_factor() if effect != null else dt

func tick(dt: float) -> void:
	flight_time += dt
	if mode == "tita":
		update_titan(dt)
	elif mode == "rascunho":
		effect.tick(dt)
		if effect.age > 8.0:
			clear_effect()
	elif mode == "caos":
		tick_portal(dt)
	if mode != "tita" and titan_art != null:
		titan_art.advance(dt)
	if mode in ["", "tita"]:
		var target := resting()
		if mode == "tita" and run.papel.phase == Titan.Phase.DRAW:
			target = target.lerp(titan_art.sketch_point(), smoothstep(0.0, 0.7, run.papel.age))
		rig.position = rig.position.lerp(target, 1.0 - exp(-12.0 * dt))
		rig.rotation = 0.0
		rig.set_flight(flight_time)

func tick_portal(dt: float) -> void:
	if mode != "caos":
		return
	effect.tick(dt)
	if effect.age < 0.0 and effect.gate_age < 0.0 and not effect.flag_owned:
		clear_effect()

func tick_if_frozen(dt: float) -> void:
	if mode == "caos" and effect.flag_owned:
		tick_portal(dt)

func update_titan(dt: float) -> void:
	var shell = run.papel
	var masked: bool = shell.wrap_active() or shell.phase == Titan.Phase.SHRED
	for member in run.members:
		if masked and not member.get("agourinho_hidden", false):
			member.agourinho_hidden = true
			member.paper_art_mask = true
		elif not masked and member.get("paper_art_mask", false):
			member.erase("agourinho_hidden")
			member.erase("paper_art_mask")
	for event in shell.signals:
		var kind: String = event.kind
		if event.has("point"):
			titan_art.scatter(event.point, kind)
		match kind:
			"draw": game.sound.play("creeper_wing", -19)
			"form": game.sound.play("perk", -17)
			"zap": game.sound.play("space_dash", -14)
			"rip": game.sound.play("smash", -17)
			"fall": game.sound.play("pit_fall", -11)
			"end": game.sound.play("power_end", -17)
	shell.signals.clear()
	titan_art.advance(dt)
	if shell.phase == Titan.Phase.REST:
		mode = ""

func input_for_power(event: InputEvent) -> bool:
	if mode == "caos" and effect.flag_owned:
		return effect.encounter.on_input(event)
	if mode != "pista":
		return false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var touch := InputEventScreenTouch.new()
		touch.position = event.position
		touch.pressed = event.pressed
		return effect.input(touch)
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var drag := InputEventScreenDrag.new()
		drag.position = event.position
		return effect.input(drag)
	return effect.input(event)

func clear_effect() -> void:
	if effect != null:
		if mode == "pista": effect.clear_mask()
		if mode == "caos": effect.thaw()
		effect.hide()
		effect.queue_free()
		effect = null
	mode = ""
	rig.show()

func close() -> void:
	clear_effect()
	for member in run.members:
		if member.get("paper_art_mask", false):
			member.erase("agourinho_hidden")
			member.erase("paper_art_mask")
	hide()
	queue_free()

func controls(g, available: bool) -> void:
	if g.intro_left > 0.0 or run.dead or run.sky.active or run.sewer.active or run.space.active:
		return
	var view: Rect2 = g.full_rect()
	for i in range(CONTROLS.size()):
		var key: String = CONTROLS[i][0]
		var ready: bool = available and not spent.get(key, false)
		var color := Color("29515d") if ready else Color("253341")
		g.button(Rect2(view.position + Vector2(19.0, 142.0 + 37.0 * i), Vector2(181.0, 32.0)), CONTROLS[i][1], "rabisco_" + key, color, -2, 15)
