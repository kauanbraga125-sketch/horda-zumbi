extends RefCounted
const Catalog = preload("res://scripts/bird_catalog.gd")
const Art = preload("res://scripts/bird_art.gd")
const BaraoArt = preload("res://scripts/barao_art.gd")
const TocTocArt = preload("res://scripts/toc_toc_art.gd")
const FubaArt = preload("res://scripts/fuba_art.gd")
const HiperArt = preload("res://scripts/hiper_art.gd")
const Tranco = preload("res://scripts/tranco_power.gd")
const SCENE_BIRDS = ["lastro","dimitri","estatica","turbina","carbono","rabisco"]
const Cinema = preload("res://scripts/cinema_power.gd")
var pipoco = preload("res://scripts/pipoco_power.gd").new()
var fiapo = preload("res://scripts/fiapo_power.gd").new()
var ferrugem = preload("res://scripts/ferrugem_power.gd").new()
var agourinho = preload("res://scripts/agourinho_power.gd").new()
var barao = preload("res://scripts/barao_power.gd").new()
var toc_toc = preload("res://scripts/toc_toc_power.gd").new()
var fuba = preload("res://scripts/fuba_power.gd").new()
var goteira = preload("res://scripts/goteira_power.gd").new()
var apito = preload("res://scripts/apito_power.gd").new()
var sinaleiro = preload("res://scripts/sinaleiro_power.gd").new()
var tranco: Tranco
var cinema: Cinema
var companion
var slot_index = 0
var id = ""
var level = 0
var clock = 0.0
var emotion_left = 0.0
var rescued = false
var attacks = 0
var point = Vector2(300,350)
var chirp_at = 8.0

func configure(data: Dictionary) -> void:
	var slots: Array = Catalog.equipped_slots(data)
	id = str(slots[0]);level = Catalog.level(data,id) if Catalog.available(data,id) else 0
	companion = null
	if slots.size()>1 and not str(slots[1]).is_empty() and slots[0]!=slots[1]:
		companion = load("res://scripts/bird_run.gd").new();companion.slot_index = 1
		var other = data.duplicate(true);other.bird_equipped_slots = [slots[1],""];other.bird_equipped = slots[1]
		companion.configure(other)
	if level<=0: id = ""
	pipoco.reset(level)
	fiapo.reset(level)
	ferrugem.reset(level)
	agourinho.reset()
	barao.reset()
	toc_toc.reset()
	fuba.reset()
	goteira.reset()
	apito.reset()
	sinaleiro.reset()
	tranco = Tranco.new() if id == "tranco" else null
	cinema = Cinema.new() if id == "blefe_farsa" else null
	# Load action textures before the first cast.
	if id=="pipoco":Art.spit_texture()
	if id=="ferrugem":Art.laser_texture()
	if id=="agourinho":Art.texture("agourinho");Art.ritual_texture();Art.portal_texture()
	if id=="barao":BaraoArt.warm()
	if id=="toc_toc":TocTocArt.warm()
	if id=="fuba":FubaArt.warm()
	if id=="goteira":preload("res://scripts/goteira_art.gd").warm()
	if id=="bill":Art.special_texture("bill", "res://assets/art/bird_powers/bill/voo.webp")
	if id=="apito":preload("res://scripts/apito_art.gd").warm()
	if id=="sinaleiro":preload("res://scripts/sinaleiro_art.gd").warm()
	if tranco != null or cinema != null: HiperArt.warm(id)
	chirp_at = 8.0
	clock = 0;emotion_left = 0;rescued = false;attacks = 0

func resting_point(r) -> Vector2:
	var lead = r.leader_index()
	if lead>=0:
		var m = r.members[lead];var desired = Vector2(m.x-55-slot_index*80,m.y-155-slot_index*34)
		if id=="sinaleiro":
			desired += Vector2(-36,-63)
			if r.perk_kind == 3 and r.perk_left > 0.0:
				desired.y = maxf(desired.y, r.ground_y(float(m.x)) - 127.0)
		if tranco != null or cinema != null:
			desired = Vector2(m.x - 82.0 - slot_index * 55.0, m.y - (183.0 if tranco != null else 155.0) - slot_index * 106.0)
			desired.x = maxf(desired.x, r.view_left + 100.0)
			var paired := companion != null and (companion.tranco != null or companion.cinema != null)
			var minimum_top := (146.0 if tranco != null else 170.0) + (90.0 if paired else 0.0)
			desired.y = maxf(desired.y, r.view_top + minimum_top)
		if r.sewer.active: desired.y -= 30
		return desired
	return point


func pose_opening(r, seconds: float) -> void:
	var dt := maxf(0.0, seconds - clock)
	point = resting_point(r)
	clock = seconds
	chirp_at = 8.0 + seconds
	if id == "goteira":
		goteira.flight_time = seconds
	if tranco != null:
		tranco.advance_flight(point,dt)
	if cinema != null:
		cinema.advance_flight(point,dt)


func advance(r,dt: float,real_dt: float = -1.0) -> void:
	# Apply the multiplier before either bird checks its coin contacts.
	if companion!=null and id!="barao":companion.advance(r,dt,real_dt)
	if id.is_empty(): return
	clock += dt;emotion_left = maxf(0,emotion_left-dt)
	var desired := resting_point(r)
	point = desired if clock<=dt*1.5 else point.lerp(desired,1-exp(-dt*6))
	if id=="pipoco":pipoco.advance(self,r,dt)
	if id=="fiapo":fiapo.advance(self,r,dt)
	if id=="ferrugem":ferrugem.advance(self,r,dt)
	if id=="agourinho":agourinho.advance(r,dt)
	if id=="toc_toc":toc_toc.advance(self,r,dt)
	if id=="fuba":fuba.advance(self,r,dt)
	if id=="apito":apito.advance(self,r,real_dt if real_dt>=0 else dt)
	if id=="sinaleiro":sinaleiro.advance(r,dt)
	if tranco != null: tranco.advance(self, r, dt)
	if cinema != null: cinema.advance(self, r, dt)
	if id=="barao":
		barao.advance(self,r,dt)
		if companion!=null:companion.advance(r,dt,real_dt)
	if r.sky.active or (r.space.active and r.space.phase!="flight") or (r.sewer.active and r.sewer.phase!="ride"): return
	if id not in ["toc_toc","fuba","goteira","apito","sinaleiro","tranco","blefe_farsa"] and id not in SCENE_BIRDS and id!="maquinista" and clock>=chirp_at:
		chirp_at = clock+10+Catalog.tier(id)*1.3;r.events.append({"type":"bird_chirp","bird":id})

func coin_multiplier() -> int:
	if id=="barao" and barao.doubles_coins():return 2
	return companion.coin_multiplier() if companion!=null else 1

func barao_slot():
	if id == "barao":
		return self
	return companion if companion != null and companion.id == "barao" else null

func fuba_slot():
	if id=="fuba":return self
	return companion if companion!=null and companion.id=="fuba" else null

func goteira_slot():
	if id=="goteira":return self
	return companion if companion!=null and companion.id=="goteira" else null

func apito_slot():
	if id=="apito":return self
	return companion if companion!=null and companion.id=="apito" else null

func sinaleiro_slot():
	if id=="sinaleiro":return self
	return companion if companion!=null and companion.id=="sinaleiro" else null

func tranco_slot():
	if tranco != null: return self
	return companion if companion != null and companion.tranco != null else null

func cinema_slot():
	if cinema != null: return self
	return companion if companion != null and companion.cinema != null else null

func timed_bonus_duration(seconds: float, run = null) -> float:
	var slot = sinaleiro_slot()
	if slot == null:
		return seconds
	var extra := Catalog.sinaleiro_extra_seconds(slot.level)
	if run != null:
		run.events.append({"type":"sinaleiro_extend","bird":"sinaleiro","extra":extra})
	return seconds + extra

func bonus_ended() -> void:
	var slot = sinaleiro_slot()
	if slot != null: slot.sinaleiro.expire()

func vehicle_multiplier() -> int:
	var slot = apito_slot()
	return slot.apito.multiplier() if slot!=null else 1

func coin_scale() -> float:
	if id=="barao":return barao.coin_scale()
	return companion.coin_scale() if companion!=null else 1.0

func on_perfect(r) -> void:
	if companion!=null: companion.on_perfect(r)
	if id=="maquinista":
		r.gain_pickup_coins(3)
		emotion_left=.76
		r.events.append({"type":"coin","amount":3,"x":point.x,"y":point.y,"physical_pickup":false})
	if id=="barao":emotion_left = .9

func prepare_last_chance(r,m: Dictionary) -> bool:
	if companion!=null and companion.prepare_last_chance(r,m): return true
	if id!="agourinho" or rescued or not agourinho.last_member(r,m): return false
	rescued = true;agourinho.begin(self,r,m)
	return true

func rescue_pending() -> bool:
	return (id=="agourinho" and agourinho.phase=="ritual") or (companion!=null and companion.rescue_pending())

func advance_ritual(r,dt: float) -> bool:
	if not rescue_pending():return false
	clock += dt
	if companion!=null and companion.rescue_pending():companion.advance_ritual(r,dt)
	elif id=="agourinho":agourinho.advance(r,dt)
	return true

func cancel_ritual(r) -> void:
	if companion!=null:companion.cancel_ritual(r)
	agourinho.cancel(r)

func paint(g) -> void:
	if companion!=null: companion.paint(g)
	paint_slot(g)

func paint_slot(g) -> void:
	if id.is_empty() or id in SCENE_BIRDS: return
	if id=="maquinista":
		Art.paint(g.paint_target,id,point,75. if emotion_left>0 else 65.,clock)
		return
	if id=="pipoco":pipoco.paint(g,self);return
	if id=="fiapo":fiapo.paint(g,self);return
	if id=="ferrugem":ferrugem.paint(g,self);return
	if id=="agourinho":agourinho.paint(g,self);return
	if id=="toc_toc":toc_toc.paint(g,self);return
	if id=="fuba":fuba.paint(g,self);return
	if id=="goteira":
		if g.goteira_view.slot==null:goteira.paint(g.paint_target,self)
		return
	if id=="apito":apito.paint(g.paint_target,self);return
	if id=="sinaleiro":sinaleiro.paint(g,self);return
	if tranco != null: tranco.paint(g);return
	if cinema != null: cinema.paint(g);return
	if id == "bill":
		var suite = g.special_birds.bill
		if suite != null and suite.acts.replaces_bird(): return
		var at: Vector2 = suite.position() if suite != null else point
		if suite != null and suite.ready("dinheiro") and not suite.occupied() and g.intro_left <= 0.0:
			g.paint_target.draw_circle(at, 38.0, Color(1.0, 0.69, 0.20, 0.12 + sin(clock * 8.0) * 0.05), true, -1.0, true)
		Art.paint_bill(g.paint_target, at, 89.0, clock)
		return
	if id=="barao":barao.paint(g,self)
