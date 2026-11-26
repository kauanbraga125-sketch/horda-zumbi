extends RefCounted

const Cofre = preload("bill_dinheiro_vivo.gd")
const Roubo = preload("bill_roubo_de_cena.gd")
const Aparicoes = preload("bill_aparicoes.gd")
const Figurantes = preload("bill_figurantes.gd")
const PACT_COOLDOWN := 45.0
const PUPPET_COOLDOWN := 50.0
const SHADOW_COOLDOWN := 60.0
const BUTTONS := [
	["investida", "INVESTIDA"],
	["avesso", "CIDADE DO AVESSO"],
	["pacto", "PACTO DO OLHO"],
	["dinheiro", "DINHEIRO VIVO"],
]

var run: HordeRun
var slot
var cash := Cofre.new()
var scene := Roubo.new()
var acts := Aparicoes.new()
var figures := Figurantes.new()
var pact_ready := 0.0
var puppet_ready := PUPPET_COOLDOWN
var shadow_ready := SHADOW_COOLDOWN
var next_offer := 0.20
var dash_used := false
var invert_used := false
var letter_used := false
var last_vale_entry := -1
var shadow_queued := false
var last_jumps := 0
var captured := 0
var copies: Array[int] = []

func bind(g, index: int) -> void:
	run = g.runner
	slot = run.bird if index == 0 else run.bird.companion
	cash.bind(run, slot)
	scene.bind(run, g.scenery)
	acts.bind(run, slot)
	figures.bind(run, cash)

func close(g) -> void:
	acts.finish(g, false)
	figures.stop(true)
	scene.close()
	cash.stop()
	run = null
	slot = null

func occupied() -> bool:
	return cash.rolling or scene.active() or acts.active() or figures.active()

func has_ground() -> bool:
	if run.inside_tunnel() or run.leader_index() < 0: return false
	var head := run.members[run.leader_index()]
	return run.has_floor(float(head.x)) and absf(float(head.y) - run.ground_y(float(head.x))) < 19.0

func ready(key: String) -> bool:
	match key:
		"investida": return not dash_used
		"avesso": return not invert_used
		"pacto": return float(run.elapsed) >= pact_ready
		"dinheiro": return not cash.spent
	return false

func use(g, key: String, allowed: bool) -> bool:
	if not allowed or occupied() or not ready(key) or not has_ground(): return false
	match key:
		"pacto":
			if not acts.start_pact(): return false
			pact_ready = float(run.elapsed) + PACT_COOLDOWN
			g.sound.play("space_discovery", -13)
		"investida":
			acts.start_dash()
			dash_used = true
			g.sound.play("metal_push", -12)
		"avesso":
			invert_used = true
			run.sky.begin_bill_inversion(run, run.members[run.leader_index()])
			g.show_toast("Gravidade era só uma sugestão.", 1.75)
		"dinheiro":
			return cash.activate(g)
		_: return false
	return true

func before_step() -> void:
	if acts.mode == "investida" and acts.age >= 0.79 and acts.age < Aparicoes.DASH_END:
		run.hit_grace = maxf(run.hit_grace, 0.24)

func step(g, dt: float, allowed: bool) -> void:
	for event in run.events:
		var variant := int(event.get("ordinary_civilian", -1))
		if variant < 0: continue
		captured += 1
		if captured == 3:
			copies.append(variant)
			captured = 0
	if run.clean_jumps > last_jumps and float(run.elapsed) >= shadow_ready:
		shadow_queued = true
	last_jumps = run.clean_jumps
	var busy := occupied()
	cash.step(g, dt)
	acts.step(g, dt)
	scene.step(dt)
	figures.step(g, dt)
	if busy:
		next_offer = maxf(next_offer, float(run.elapsed) + 0.72)
		return
	if not allowed or not has_ground(): return
	if run.area() == MonsterCatalog.VALE_ANOMALIAS and int(run.completed_tunnels) != last_vale_entry:
		acts.start_entry()
		last_vale_entry = int(run.completed_tunnels)
		g.sound.play("space_discovery", -14)
		return
	if float(run.elapsed) < next_offer: return
	next_offer = float(run.elapsed) + 0.15
	offer(g)

func offer(g) -> void:
	var now := float(run.elapsed)
	if shadow_queued:
		figures.start_shadow()
		shadow_queued = false
		shadow_ready = now + SHADOW_COOLDOWN
		g.sound.play("space_discovery", -20)
		return
	if not copies.is_empty():
		figures.start_copy(copies.pop_front())
		g.sound.play("space_discovery", -19)
		return
	if now >= puppet_ready:
		var target := figures.next_vehicle(false)
		if not target.is_empty():
			figures.start_vehicle("marionete", target)
			puppet_ready = now + PUPPET_COOLDOWN
			return
	if now < 5.5: return
	if not letter_used:
		var bus := figures.next_vehicle(true)
		if not bus.is_empty():
			figures.start_vehicle("letra", bus)
			letter_used = true
			return
	var head := float(run.members[run.leader_index()].x)
	if scene.offer(head): g.sound.play("space_discovery", -21)

func position() -> Vector2:
	var rest: Vector2 = slot.point
	if cash.rolling: return cash.bird_point(rest)
	if scene.active(): return scene.bill_point(rest)
	return figures.bird_point(rest)

func paint_background(g) -> void:
	acts.paint_background(g)

func paint_street(g) -> void:
	cash.paint(g)
	acts.paint(g)
	figures.paint(g, position())
	if scene.active() and scene.age < 1.23:
		var ink := Color("ffe0a1")
		ink.a = smoothstep(0.0, 0.19, scene.age) * (1.0 - smoothstep(0.92, 1.23, scene.age))
		g.text("ROUBO DE CENA", position() - Vector2(0, 56.0), 20, ink, true, true, 4)

func paint_controls(g) -> void:
	if g.intro_left > 0.0 or run.dead or run.sky.active or run.sewer.active or run.space.active: return
	var viewport: Rect2 = g.full_rect()
	var x := viewport.end.x - 224.0
	var y := viewport.position.y + 103.0
	var grounded := has_ground() and not occupied()
	for index in range(BUTTONS.size()):
		var key: String = BUTTONS[index][0]
		var label: String = BUTTONS[index][1]
		if key == "pacto" and not ready(key):
			label += "   %ds" % ceili(pact_ready - float(run.elapsed))
		var enabled := grounded and ready(key)
		var color := Color("4d315a") if enabled else Color("272137")
		g.button(Rect2(x, y + 38.0 * index, 199.0, 32.0), label, "bill_" + key, color, -2, 15)
