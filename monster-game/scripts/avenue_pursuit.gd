extends RefCounted
## Simulação da segunda fase da Cidade. Cada encontro é relativo ao vão
## entre duas bocas de túnel. A topologia pertence a CityCourse e HordeRun.
# As três janelas deixam a pista livre durante todo o avanço e a freada.
const STRIKES := [.110, .443, .765]
const ROAD := [
	[.025,"civilian",1,"prata"], [.033,"gap",153], [.065,"moto",1], [.149,"coins",6,184],
	[.230,"scene","surprise_a"], [.279,"scene","sorte"], [.311,"car",2], [.344,"civilian",2], [.348,"crate"], [.388,"scene","cruzamento"],
	[.482,"coins",6,184], [.572,"scene","engavetamento"], [.674,"bomb"], [.681,"civilian",1],
	[.707,"scene","asfalto"], [.804,"coins",6,184], [.913,"scene","contramao"], [.956,"coins",6,188], [.961,"bomb"]
]
const FAST := [
	[.024,"civilian",1,"onix"], [.034,"bomb"], [.069,"moto",1,-105], [.151,"coins",6,184],
	[.234,"scene","surprise_b"], [.276,"bus",4,-64], [.305,"civilian",2], [.351,"scene","carga"], [.396,"car",1,-141],
	[.485,"coins",6,184], [.562,"crate"], [.601,"truck",3,-62], [.633,"civilian",0], [.665,"wreck"],
	[.71,"gap",171], [.780,"coins",5,184]
]
var charge_speed := 1510.0
const BUMPER := 165.0
const JUMP_NOW := .68
const BRAKING := .365
var extra := preload("res://scripts/avenue_gauntlet.gd").new()
# Recrutas de recuperação que entram depois do toque copiam o salto
# no mesmo ponto da pista, enquanto a horda atravessa o asfalto cedendo.
var crack_wave:=-1
var crack_launch:=0.
var crack_first_id:=-1
var parts:=preload("res://scripts/avenue_breakdown.gd").new()
var phase := "hidden"
var next_strike := 0
var charge_wave := -1
var clock := 0.0
var truck_x := -1900.0
var rear := 0.0
var brake_at := 0.0
var retreat := 0.0
var hit := false
var crash_at := -50.0
var crash_origin := Vector2.ZERO
var crash_kind := 0
var crash_wear := []
var checked := {}
var active := false
var section := 0
var difficulty := 1
var start := 0.0
var end := 0.0
var age := 0.0
var heat := 0.0
var wheel := 0.0
var stumble := 0.0
var rush := 0.0
var streak := 0
var attempts := 0
var captured := 0
var dodges := 0
var perfect := 0
var boosts := 0
var blocked := 0
var misses := 0
var warning := -1.0
var warning_span := 1.0
var last_losses := 0
var last_jumps := 0
var cleared_id := -1
var notice := ""
var notice_left := 0.0
var notice_tint := Color.WHITE
var first_drop := 0.0
var sewer_started := false
var sewer_landed := false
var roadblock_shown := false

func setup(r) -> void:
	crash_at = -50.0
	active = true
	difficulty = int(r.story_course.city_difficulty)
	end = float(r.tunnels[0].entry)
	first_drop = end + r.tunnels[0].length + 1130.0
	extra.choose(r)
	parts.plan()
	spawn(r,ROAD,0.0,end)

func spawn(r, layout: Array, a: float, b: float) -> void:
	for item in layout:
		var at := lerpf(a,b,float(item[0]))
		var x := float(r.ANCHOR)+at-float(r.world_px)
		var kind := str(item[1])
		match kind:
			"scene": extra.scene(r,str(item[2]),x)
			"coins":
				var row: int = r.new_coin_row(int(item[2]))
				for i in int(item[2]):
					var coin: Dictionary = r.add_entity("coin",x+i*HordeBalance.COIN_SPACING,r.FLOOR-(float(item[3]) if item.size()>3 else 53.0))
					coin.coin_row = row
					coin.budgeted_coin = false
			"civilian":
				var person:Dictionary = r.add_entity(kind,x,r.FLOOR,int(item[2]),70.0,true)
				if item.size()>3:
					person.singer_look = str(item[3])
					person.woman_time = 0.0
			"bomb","crate":r.add_entity(kind,x,r.FLOOR)
			"gap":
				r.add_entity(kind,x,r.FLOOR,0,float(item[2])+17*(difficulty-1))
			"wreck":
				var car: Dictionary = r.add_entity(kind,x,r.FLOOR,0,244.0)
				car.height = 98.0
			_:
				var e: Dictionary = r.add_entity(kind,x,r.FLOOR,0,70.0,false,int(item[2]))
				if item.size()>3: e.avenue_speed = float(item[3])*(.86+.14*difficulty)
				e.avenue_vehicle = true

func start_sewer(r) -> bool:
	if not active or sewer_started or r.world_px < first_drop or r.dead: return false
	if not r.sewer.begin(r,true): return false
	sewer_started = true
	section = 1
	cancel_attack()
	notice_left = 0.0
	# Reserve room for the normal falling shaft and launch ramp, even near
	# maximum exit velocity. Only the timer for new obstacles is adjusted.
	var pace := HordeDirector.stage_speed(r.tunnel_number())*1.10
	var span: float = float(r.tunnels[1].entry)-r.world_px
	var ride := clampf((span-5300.0)/pace-r.sewer.ENTRY_SECONDS,24.0,32.0)
	r.sewer.duration = ride
	r.sewer.left = ride
	r.sewer.sequence.assign(extra.mix.encounters())
	return true

func landing(r) -> void:
	if not active or sewer_landed or not sewer_started: return
	sewer_landed = true
	# The normal sewer ride clears old obstacles twice, including at touchdown.
	# Populate the last stretch only here, in the current world coordinates.
	start = float(r.tunnels[1].entry)+float(r.tunnels[1].length)
	end = float(r.tunnels[2].entry)
	r.terrain.generated_to = INF
	r.terrain.segments.assign([{"start":-100000.0,"end":INF,"height":0.0}])
	r.next_pattern_world = INF
	spawn(r,FAST,start,end)
	extra.finale(r,end)
	last_losses = r.losses
	last_jumps = r.clean_jumps
	streak = 0
	next_strike = 0
	age = 0.0

func exposed(r) -> bool:
	return active and section != 1 and r.world_px >= start and r.world_px < end and not r.sewer.active

func tail_index(r) -> int:
	var idx := -1
	for i in r.members.size():
		var m: Dictionary = r.members[i]
		if m.falling or m.get("agourinho_hidden",false): continue
		if idx < 0 or float(m.x) < float(r.members[idx].x) or (m.x == r.members[idx].x and int(m.formation_rank) > int(r.members[idx].formation_rank)):
			idx = i
	return idx

func incoming() -> bool:
	return phase in ["warn","charge"] and clock >= -.78 and clock <= .045

func cancel_attack() -> void:
	parts.dismiss()
	phase = "hidden"
	truck_x = -1900.0
	heat = 0.0
	warning = -1.0

func note(text: String, tint: Color, secs:=1.18) -> void:
	notice = text
	notice_tint = tint
	notice_left = secs

func emit(r, cue: String) -> void:
	r.events.append({"type":"avenue","cue":cue})

func overturned(r,e: Dictionary) -> void:
	if not exposed(r) or not e.has("avenue_vehicle"): return
	blocked += 1
	note("CAMINHO LIVRE!",Color("8ff5d0"),.78)

func stumble_on(r) -> void:
	if stumble > 0.0: return
	misses += 1
	streak = 0
	cleared_id = -1
	stumble = .66
	rush = 0.0
	note("TROPEÇO",Color("ff997b"),.88)
	emit(r,"tropeco")

func reward(r) -> void:
	perfect += 1
	streak += 1
	if streak == 3:
		streak = 0
		rush = 2.85
		boosts += 1
		emit(r,"impulso")
		note("3 PERFEITOS  •  IMPULSO!",Color("8ffff0"),1.65)
	else:
		emit(r,"limpo")
		note("SALTO PERFEITO  %d/3" % streak,Color("ffda89"))

func speed_factor() -> float:
	if rush > 0: return 1.16
	if stumble > 0: return .85
	return 1.0

func inspect(r,dt: float) -> void:
	var i: int = r.leader_index()
	if i<0 or r.dead: return
	var m: Dictionary = r.members[i]
	for e in r.entities:
		if e.taken: continue
		var delta := float(e.x)-float(m.x)
		if e.has("avenue_speed") and delta < 1390 and e.state=="normal":
			e.vx = float(e.avenue_speed) if delta>float(e.width)*.5+55 else 0.0
		if delta < -310 or delta > 240: continue
		if e.kind=="wreck":
			if delta < 110 and delta > -100 and float(m.y)>r.FLOOR-86.0 and not e.get("bumped",false):
				e.bumped = true
				stumble_on(r)
		if e.get("passed_front",false) or not (e.kind in ["wreck","gap"] or e.has("avenue_vehicle")): continue
		var offset := float(e.width)*.5 if e.kind=="gap" else 0.0
		if delta+offset > 0.0 or delta+offset < -maxf(36.0,r.speed*dt*2): continue
		e.passed_front = true
		if r.clean_air and float(m.y)<r.FLOOR-69.0 and not e.get("bumped",false):
			cleared_id = int(e.id)

# O relógio é zero quando o para-choque alcança a última fileira.
# Só há colisão no avanço. A ultrapassagem de volta é segura.
func attack(r, dt:float) -> void:
	if phase=="hidden":
		if next_strike>=STRIKES.size():return
		# Deixa espaço para o capô passar pela última fileira antes da ponte.
		var at:float=.743 if section==2 and next_strike==2 else STRIKES[next_strike]
		if (r.world_px-start)/(end-start)<at:return
		var i := tail_index(r)
		if i<0 or r.hit_grace>0 or r.transform_left>0: return
		next_strike += 1
		if end-r.world_px < r.speed*7.0: return
		attempts += 1
		hit = false
		checked.clear()
		rear = float(r.members[i].x)
		charge_speed = [1500.,1570.,1700.,1630.,1710.,1850.][attempts-1]+45.*(difficulty-1)
		warning_span = 1.61-.052*(attempts-1)-.055*(difficulty-1)
		clock = -warning_span
		brake_at = (float(r.ANCHOR)+BUMPER+74.0-rear)/charge_speed
		phase = "warn"
		emit(r,"buzina")
	clock += dt
	warning = -clock if clock<0 else -1.0
	var previous := truck_x
	if clock<-.71:
		heat = .21
		return
	if clock<=brake_at:
		phase = "charge"
		# Arranque fora do quadro, velocidade constante entre as fileiras.
		var ramp := clampf(-clock/.71,0,1)
		truck_x = rear-BUMPER+charge_speed*(clock+.19*ramp*ramp)
		heat = clampf(.98+minf(0,clock)*.91,.3,1.0)
		if not hit:
			for j in r.members.size():
				var m: Dictionary = r.members[j]
				if m.falling or m.get("agourinho_hidden",false) or checked.has(m.id): continue
				if m.x>truck_x+BUMPER or m.x<previous+BUMPER-4: continue
				checked[m.id] = true
				if m.y<=r.FLOOR-70 or r.boost_protected() or r.hit_grace>0: continue
				hit = true
				var before: int = r.losses
				r.damage(j,"investida")
				if r.losses>before:
					captured += 1
					last_losses = r.losses
					streak = 0
					cleared_id = -1
					note("O VIGIA ACERTOU UM!",Color("ff967c"))
				break
	elif clock < brake_at+BRAKING:
		if phase=="charge":
			emit(r,"freio")
			if not hit:
				dodges += 1
				cleared_id = -2
				note("POR UM TRIZ!",Color("9df9df"),.86)
		phase = "brake"
		var u := (clock-brake_at)/BRAKING
		truck_x = float(r.ANCHOR)+74.0+charge_speed*BRAKING*u*(1-.5*u)
		heat = .94-.82*u
	else:
		phase = "return"
		retreat = clock-brake_at-BRAKING
		var v:float = minf(r.speed*1.05,480.0)
		truck_x = float(r.ANCHOR)+74.0+charge_speed*BRAKING*.5-v*(retreat-.38*(1-exp(-retreat/.38)))
		heat = .11
		if truck_x < -840: cancel_attack()
	if phase!="hidden": wheel += maxf(0,r.speed*dt+truck_x-previous) if previous> -1800 else r.speed*dt

func tick(r,dt: float) -> void:
	if sewer_landed and section==1 and r.world_px>=start:
		section = 2
		emit(r,"volta")
	notice_left = maxf(0,notice_left-dt)
	rush = maxf(0,rush-dt)
	stumble = maxf(0,stumble-dt)
	if not exposed(r):
		cancel_attack()
		rush = 0.0
		stumble = 0.0
		cleared_id = -1
		return
	age += dt
	extra.stage(r,self,dt)
	if r.dead:return
	inspect(r,dt)
	if r.losses>last_losses: stumble_on(r)
	last_losses = r.losses
	if r.clean_jumps>last_jumps:
		if cleared_id!=-1: reward(r)
		cleared_id = -1
	elif not r.clean_air and cleared_id!=-1: cleared_id = -1
	last_jumps = r.clean_jumps
	attack(r,dt)
	parts.step(r,self,dt)
