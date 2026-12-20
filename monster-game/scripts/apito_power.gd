extends RefCounted

const Art = preload("res://scripts/apito_art.gd")
const COOLDOWN = 40.0
const DURATION = 3.0
const MULTIPLIER = 2
const LEAD_SECONDS = 1.04

var remaining = COOLDOWN
var power_left = 0.0
var ready_age = -1.0
var cast_age = -1.0
var finish_age = -1.0
var uses = 0
var target: Dictionary = {}

func reset() -> void:
	remaining = COOLDOWN
	uses = 0
	interrupt()

func interrupt() -> void:
	power_left = 0.0
	ready_age = -1.0
	cast_age = -1.0
	finish_age = -1.0
	target = {}

func multiplier() -> int:
	return MULTIPLIER if power_left>0 else 1

func on_street(r) -> bool:
	return not (r.dead or r.sky.active or r.space.active or r.sewer.active or r.transform_left>0)

func available_for(r,entity: Dictionary,effort: int) -> bool:
	if entity.is_empty() or entity.get("taken",false) or entity.get("rushing",false):return false
	var spec: Dictionary = MonsterCatalog.VEHICLES.get(entity.kind,{})
	if spec.is_empty():return false
	var need = int(entity.get("required_count",spec.need))
	return effort<need and effort*MULTIPLIER>=need and not r.boost_protected()

func nearest_target(r,lead: Dictionary,effort: int) -> Dictionary:
	var next: Dictionary = {}
	var limit = maxf(0,r.speed)*LEAD_SECONDS
	for entity in r.entities:
		if not available_for(r,entity,effort):continue
		var edge = float(entity.x)-float(entity.width)*.5
		var distance = edge-float(lead.x)
		if distance>=-24.0 and distance<=limit:
			limit = distance
			next = entity
	return next

func advance(bird,r,dt: float) -> void:
	remaining = maxf(0.0,remaining-dt)
	if remaining<.000001:remaining = 0.0
	if not on_street(r):
		interrupt()
		return
	if power_left>0:
		power_left = maxf(0.0,power_left-dt)
		cast_age += dt
		if power_left<=.000001:
			power_left = 0.0
			cast_age = -1.0
			finish_age = 0.0
		return
	if finish_age>=0:
		finish_age += dt
		if finish_age>=Art.FINISH_SECONDS:finish_age = -1.0
		return
	if remaining>0:return
	if ready_age<0:
		ready_age = 0.0
		return
	ready_age += dt
	if ready_age<Art.READY_SECONDS-.000001:return
	var lead_index: int = r.leader_index()
	if lead_index<0:return
	var lead: Dictionary = r.members[lead_index]
	var effort: int = r.grounded_strength()*r.member_force()
	if cast_age>=0:
		var edge = float(target.get("x",0))-float(target.get("width",0))*.5
		if not available_for(r,target,effort) or edge-float(lead.x)<-24:
			target = {}
			cast_age = -1.0
			return
		cast_age += dt
		if cast_age>=Art.WINDUP-.000001:
			cast_age = maxf(cast_age,Art.WINDUP)
			remaining = COOLDOWN
			power_left = DURATION
			ready_age = -1.0
			target = {}
			uses += 1
			r.events.append({"type":"apito_rally","x":bird.point.x,"y":bird.point.y,"force":effort})
		return
	target = nearest_target(r,lead,effort)
	if not target.is_empty():
		cast_age = 0.0
		r.events.append({"type":"apito_whistle","x":bird.point.x,"y":bird.point.y})

func paint(c: Node2D,bird) -> void:
	if cast_age>=0 and cast_age<Art.CALL_SECONDS:
		Art.paint_clip(c,bird.point,cast_age,Art.READY_FRAMES,Art.CALL_FRAMES)
		if power_left>0:Art.paint_wave(c,bird.point,cast_age-Art.WINDUP)
	elif finish_age>=0:
		Art.paint_clip(c,bird.point,finish_age,Art.READY_FRAMES+Art.CALL_FRAMES,Art.FINISH_FRAMES)
	elif ready_age>=0 and ready_age<Art.READY_SECONDS:
		Art.paint_clip(c,bird.point,ready_age,0,Art.READY_FRAMES)
	else:
		Art.paint_flight(c,bird.point,Art.BODY_HEIGHT,bird.clock)
