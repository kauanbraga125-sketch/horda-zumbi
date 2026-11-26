extends RefCounted

const Art = preload("res://scripts/goteira_art.gd")
const INITIAL_CHARGE = 30.0
const EXTRA_CHARGE = 10.0
const HOLD_SECONDS = 1.5
const RECOVER_SECONDS = .34
const SLOW_AMOUNT = .25
const MIN_SPEED = 370.0
const MIN_LEAD = .26
const MAX_LEAD = .66
const GROUND_THREATS = ["gap","collapse","bomb","crate","spikes","hump"]

var remaining = INITIAL_CHARGE
var uses = 0
var age = -1.0
var flight_time = 0.0
var origin = Vector2.ZERO
var target: Dictionary = {}

func reset() -> void:
	remaining = INITIAL_CHARGE
	uses = 0
	flight_time = 0.0
	interrupt()

func interrupt() -> void:
	age = -1.0
	target = {}

func on_street(r) -> bool:
	return not (r.dead or r.sky.active or r.space.active or r.sewer.active or r.transform_left>0 or (r.perk_kind==3 and r.perk_left>0))

func wave_age() -> float:
	return age-Art.CAST_SECONDS

func strength() -> float:
	var time = wave_age()
	if time<0:return 0.0
	return 1.0-smoothstep(HOLD_SECONDS,HOLD_SECONDS+RECOVER_SECONDS,time)

func world_rate() -> float:
	return 1.0-SLOW_AMOUNT*strength()

func approach_time(r,lead: Dictionary,entity: Dictionary) -> float:
	if lead.is_empty() or entity.is_empty() or entity.get("taken",false):return INF
	var kind = str(entity.kind)
	var vehicle = MonsterCatalog.VEHICLES.has(kind)
	if kind not in GROUND_THREATS and not vehicle:return INF
	if r.boost_protected():return INF
	if vehicle and (entity.state!="normal" or (not entity.rushing and r.active_count()>=int(entity.required_count))):return INF
	var left = float(entity.x)
	if kind not in ["gap","collapse"]:
		left -= float(entity.width)*.5+14
	var closing = r.speed-float(entity.vx)
	if closing<=0 or left<=float(lead.x):return INF
	return (left-float(lead.x))/closing

func advance(bird,r,dt: float) -> void:
	flight_time += dt
	remaining = maxf(0,remaining-dt)
	if remaining<.000001:remaining = 0
	if not on_street(r):
		interrupt()
		return
	var index: int = r.leader_index()
	var lead: Dictionary = r.members[index] if index>=0 else {}
	if age>=0:
		if age<Art.CAST_SECONDS:
			var arrival = approach_time(r,lead,target)
			if arrival<Art.CAST_SECONDS-age+.05 or arrival>Art.CAST_SECONDS-age+1.15:
				interrupt()
				return
			age += dt
			if age>=Art.CAST_SECONDS-.000001:
				age = maxf(age,Art.CAST_SECONDS)
				uses += 1
				remaining = INITIAL_CHARGE+uses*EXTRA_CHARGE
				target = {}
				origin = Art.button_point(bird.point)
				r.events.append({"type":"goteira_pulse","x":origin.x,"y":origin.y})
		else:
			age += dt
			if wave_age()>=HOLD_SECONDS+RECOVER_SECONDS:interrupt()
		return
	if remaining>0 or lead.is_empty() or r.speed<MIN_SPEED:return
	var earliest = Art.CAST_SECONDS+MAX_LEAD
	for entity in r.entities:
		var eta = approach_time(r,lead,entity)
		if eta>=Art.CAST_SECONDS+MIN_LEAD and eta<=earliest:
			earliest = eta
			target = entity
	if not target.is_empty():age = 0.0

func paint(c: Node2D,bird) -> void:
	if age>=0 and age<Art.ACTION_SECONDS:
		Art.paint_power(c,bird.point,age)
	else:
		Art.paint_flight(c,bird.point,Art.BODY_HEIGHT,flight_time)
