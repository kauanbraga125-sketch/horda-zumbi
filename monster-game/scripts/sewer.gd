extends RefCounted
## A temporary chapter of the SAME run. Boats contain stable member IDs.
const WATER = 555.0
const ENTRY_SECONDS = 5.7
const EXIT_SECONDS = 6.4
const SHAFT_DEPTH = 1100.0
const ENTRY_GRAVITY = 460.0
const GALLERY_PARALLAX = 0.28
const RAMP_WIDTH = 500.0
const RAMP_INSET = 12.0
const RAMP_RUN = 465.0
const RAMP_DECK_Y = WATER + 15.0
const RAMP_TEXTURE_DECK = 150.0
const EXIT_ELEVATION = 330.0
const EXIT_GRAVITY = 620.0
const EXIT_FORWARD_SPEED = 134.0
const CAPTURE_SECONDS = 1.05
const SEATS = 1
const HULL_HEIGHT = 82.0
const HULL_WATERLINE = HULL_HEIGHT * 0.5 - 2.0
const HULL_HALF_WIDTH = 105.0
const COLUMN_SPACE = 210.0
const MAX_CONVOY_SPAN = 366.0
const LANE_SPACE = 46.0
const PILOT_ANCHOR = Vector2(-8,21)
const LEAD = 790.0
const DOCK_TO_EDGE = 232.0
const JUMP_SPEED = 860.0
const JUMP_GRAVITY = 1650.0
const JUMP_HELD_GRAVITY = 1250.0
const DUCK_SECONDS = 1.25
const DUCK_LOWER_TIME = 0.14
const DUCK_RISE_TIME = 0.19
const COIN_REACH = Vector2(110.0, 78.0)
var active = false
var phase = "ground"
var age = 0.0
var phase_age = 0.0
var ride_age = 0.0
var duration = 30.0
var left = 30.0
var pressure = .12
var scroll = 0.0
var serial = 0
var next_encounter = 1.0
var start_world = 0.0
var start_tunnel = 0
var completed = 0
var captured = 0
var hits = 0
var safe_jumps = 0
var clean_exit = true
var wave_cooldown = 0.0
var objects: Array[Dictionary] = []
var boats: Array[Dictionary] = []
var starts: Dictionary = {}
var casualties: Array[Dictionary] = []
var splashes: Array[Dictionary] = []
var history: Array[Dictionary] = []
var visual = preload("res://scripts/sewer_visual.gd").new()
var jump_buffer = 0.0
var lane_count = 1
var random = RandomNumberGenerator.new()
var life = preload("res://scripts/sewer_life.gd").new()
var braking = 0.0
var jump_hold_until = -1.0
var camera_left = 0.0
var encounter = preload("res://scripts/sewer_event.gd").new()
var duck_buffer = 0.0
var clean_streak = 0
var sequence: Array = []
var rush_left = 0.0
var gallery_start := -10000.0
var compact_fleet := false
var column_stride := COLUMN_SPACE
var layout_rows = 1
var entry_edge_world = 0.0
var entry_gap_width = 200.0
var entry_travel = 0.0
var descent_camera = 0.0
var exit_ramp_origin = LEAD+160.0
var exit_speed = 705.0
var exit_first = 0.0
var exit_last = 0.0
var exit_wave_x = 0.0
var exit_gap = 380.0
var planned_slots: Dictionary = {}
var entry_min_lead = 0.0
var rider_order: Array[int] = []
var rider_index: Dictionary = {}

func reset(seed_value: int) -> void:
	visual.shaft.reset_cover()
	active = false;phase = "ground";age = 0;phase_age = 0;ride_age = 0;completed = 0;captured = 0;hits = 0
	boats.clear();objects.clear();starts.clear();splashes.clear();casualties.clear();history.clear();random.seed = seed_value^0x536e2
	rider_order.clear()
	rider_index.clear()
	life.reset();braking = 0;jump_hold_until = -1;entry_travel = 0;descent_camera = 0.0;exit_ramp_origin = LEAD+160.0;exit_speed = 705.0
	encounter.reset(seed_value);duck_buffer = 0;clean_streak = 0;sequence.clear();rush_left = 0;layout_rows = 1;compact_fleet = false;column_stride = COLUMN_SPACE;planned_slots.clear();entry_min_lead = 0.0
	exit_first = 0;exit_last = 0;exit_wave_x = 0;exit_gap = 380.0

func begin(r,force: bool = false) -> bool:
	if active or r.space.active or r.sky.active or r.sky.pending or r.dead or r.active_count()<=0: return false
	if not force and not r.power_eligible(): return false
	r.webbound.deliveries.carry_over(r)
	for e in r.entities:
		if e.state=="capture" and e.kind in ["civilian","police","soldier"]: r.complete_capture(e)
	for i in range(r.members.size()-1,-1,-1):
		if r.members[i].falling: r.remove_member(i,"fall")
	if r.dead: return false
	var from_opening = encounter.cutout_pending()
	if not from_opening: visual.shaft.reset_cover()
	entry_edge_world = encounter.dock_world-DOCK_TO_EDGE if from_opening else r.world_px+LEAD-DOCK_TO_EDGE
	entry_gap_width = encounter.gap_width if from_opening else 200.0
	active = true;phase = "entry";age = 0;phase_age = 0;ride_age = 0;duration = 32.0;left = duration
	pressure = .23;serial = 0;scroll = 0;next_encounter = .8;jump_buffer = 0;wave_cooldown = 0;clean_exit = true;safe_jumps = 0
	duck_buffer = 0;clean_streak = 0;rush_left = 0;encounter.pending = false
	sequence.assign(["rubble","pipe","fugitive","barrel","gate","rotor","collapse","rescue","rubble","gate","fugitive","barrel"])
	if random.randf()<.5: sequence[3] = "collapse";sequence[6] = "barrel"
	captured = 0;hits = 0;start_world = r.world_px;start_tunnel = r.tunnel_number();entry_travel = 0;descent_camera = 0.0
	boats.clear();objects.clear();starts.clear();splashes.clear();casualties.clear();history.clear();lane_count = 1
	gallery_start = -10000.0
	compact_fleet = r.pursuit.active
	layout_rows = maxi(1, floori(sqrt(float(r.active_count()))))
	column_stride = COLUMN_SPACE
	if compact_fleet:
		# Mesma capacidade da corrida, em fileiras intercaladas. A proa
		# continua na frente do grupo durante saltos e na saída pela rampa.
		layout_rows = maxi(1,ceili(float(r.active_count()) / r.formation_columns()))
		column_stride = 52.0 if r.active_count()<=6 else (40.0 if r.formation_columns()==10 else 56.0)
		limit_span(r.active_count())
	life.reset();braking = 0;jump_hold_until = -1
	r.perk_left = 0;r.perk_kind = -1;r.transform_left = 0;r.boost_left = 0;r.blessings.reset()
	r.jump_buffer_until = -1;r.wave_holds.clear();r.wave_durations.clear();r.wave_started.clear()
	for m in r.members:
		m.sewer_entry_vy = maxf(0.0,float(m.vy)) if float(m.y)>r.FLOOR else 0.0
		starts[int(m.id)] = Vector2(m.x,m.y);m.sewer_pose = "run";m.sewer_board = 0.0;m.jump_queue.clear();m.jump_at = -1;m.jump_delay = -1;m.falling = false;m.vy = 0;m.roof_id = -1
		m.sewer_drop_at = -1.0;m.sewer_onboard = false
	# Assign forward slots to the members already farthest along the street.
	# The required lead can wait offscreen while the fall camera opens out.
	planned_slots.clear();entry_min_lead = 0.0
	var ordered = r.members.duplicate();ordered.sort_custom(func(a,b):return a.x>b.x if a.x!=b.x else a.id<b.id)
	for rank in range(ordered.size()):
		planned_slots[int(ordered[rank].id)] = rank
		entry_min_lead = maxf(entry_min_lead,float(ordered[rank].x)-PILOT_ANCHOR.x+slot_offset(rank)+2.0)
	assign_boats(r)
	r.mission_stats.sewer_trips = int(r.mission_stats.get("sewer_trips",0))+1
	r.events.append({"type":"sewer_begin"})
	return true

func gallery_height(x:float) -> float:
	if not compact_fleet or phase!="ride":return 0.
	var along:float=scroll-gallery_start+x-LEAD
	return 186.*smoothstep(-80.,235.,along)*(1.-smoothstep(1310.,1810.,along))

func water_y(x: float) -> float:
	return water_surface(x, wave_edge() if phase == "ride" else INF)

func water_surface(x: float, edge: float) -> float:
	var influence = exp(-pow((x-edge)/180.0,2)) if edge != INF else 0.0
	return WATER+sin(x*.013+age*2.4)*7+sin(x*.027-age*3.3)*3+sin(x*.044-age*9)*5*influence

func boat_waterline(boat: Dictionary) -> float:
	var depth = float(boat.get("depth", 0.0))
	if phase == "entry": depth += entry_depth()
	return water_y(float(boat.x)) - gallery_height(boat.x) + depth - 24.0 + HULL_WATERLINE

func limit_span(count:int) -> void:
	if compact_fleet and count>1:
		column_stride = minf(column_stride, MAX_CONVOY_SPAN * layout_rows / (count-1))

func assign_boats(r) -> void:
	var unchanged: bool = rider_order.size() == r.members.size() and boats.size() == r.members.size()
	if unchanged:
		for i in range(r.members.size()):
			if rider_order[i] != int(r.members[i].id):
				unchanged = false
				break
	if unchanged: return
	limit_span(r.members.size())
	rider_order.clear()
	rider_index.clear()
	for i in range(r.members.size()):
		var id = int(r.members[i].id)
		rider_order.append(id)
		rider_index[id] = i
	for b in boats:
		b.ids = b.ids.filter(func(id): return rider_index.has(id))
	boats = boats.filter(func(b):return not b.ids.is_empty())
	var assigned: Array = []
	for b in boats: assigned.append_array(b.ids)
	for id in rider_order:
		if id in assigned: continue
		var seat: Dictionary = {}
		for candidate in boats:
			if candidate.ids.size()<SEATS: seat = candidate;break
		if seat.is_empty():
			var tail_slot = -1
			for b in boats: tail_slot = maxi(tail_slot, int(b.slot))
			var slot = int(planned_slots.get(id, tail_slot + 1))
			var predecessor: Dictionary = boats.back() if not boats.is_empty() else {}
			# The first rendered entry frame already uses the underground water level.
			var depth = float(slot_lane(slot)) * lane_space()
			var initial_y = WATER - 24.0 + (entry_depth() if phase=="entry" else depth)
			seat = {"id":id,"slot":slot,"ids":[],"x":400.0,"y":initial_y,"depth":depth if phase=="ride" else 0.0,"vy":0.0,"previous_y":initial_y,"jump_at":-1.0,"held":0.0,"bump":0.0,"angle":0.0,"arrival":age,"duck_at":-1.0,"duck_left":0.0,"duck_pose":0.0}
			boats.append(seat)
			seat.x = boat_x(r,boats.size()-1)
			seat.previous_x = seat.x
			if phase=="ride" and not predecessor.is_empty():
				var delay = maxf(0.0,float(predecessor.x)-float(seat.x))/scroll_speed(r)
				if predecessor.jump_at>=0.0 or predecessor.vy!=0.0:
					var from = float(predecessor.jump_at) if predecessor.jump_at>=0.0 else age-float(predecessor.held)
					seat.hold_for = predecessor.get("hold_for",0.08)
					if compact_fleet and from+delay<age and predecessor.vy!=0.:
						# Quem entra no meio da esquiva acompanha a trajetória da fileira.
						var lag:float=minf(delay,float(predecessor.held))
						var accel:float=JUMP_HELD_GRAVITY if predecessor.held<seat.hold_for else JUMP_GRAVITY
						seat.y=predecessor.y-predecessor.depth+seat.depth-predecessor.vy*lag+.5*accel*lag*lag
						seat.previous_y=seat.y
						seat.vy=predecessor.vy-accel*lag
						seat.held=predecessor.held-lag
					else:
						seat.jump_at = maxf(age,from+delay)
				if predecessor.duck_at>=0.0:
					seat.duck_at = predecessor.duck_at+delay
				elif predecessor.duck_left>0.0:
					var start = age-DUCK_SECONDS+float(predecessor.duck_left)+delay
					if start>age: seat.duck_at = start
					else: seat.duck_left = DUCK_SECONDS+start-age
		seat.ids.append(id)
	boats.sort_custom(func(a,b):return a.slot<b.slot)
	if compact_fleet:
		for i in boats.size(): boats[i].slot = i
	lane_count = 1
	for b in boats: lane_count = maxi(lane_count,slot_lane(int(b.slot))+1)

func member_index(r, id: int) -> int:
	var index = int(rider_index.get(id, -1))
	if index >= 0 and index < r.members.size() and int(r.members[index].id) == id: return index
	return r.members.find_custom(func(member): return int(member.id) == id)

func lanes() -> int: return lane_count

func slot_lane(slot: int) -> int: return slot % layout_rows
func slot_offset(slot: int) -> float: return slot * column_stride / layout_rows
func lane_space() -> float: return minf(35.,96./maxi(1,layout_rows-1)) if compact_fleet else LANE_SPACE

func fleet_size() -> Vector2:
	var span = slot_offset(int(boats.back().slot)-int(boats.front().slot)) if not boats.is_empty() else 0.0
	return Vector2(span+HULL_HALF_WIDTH*2,(lane_count-1)*lane_space()+154)

func boat_x(_r,index: int) -> float:
	return maxf(entry_min_lead,LEAD) - slot_offset(int(boats[index].slot))

func duck_pose(remaining: float) -> float:
	return smoothstep(0.0, DUCK_LOWER_TIME, DUCK_SECONDS - remaining) * smoothstep(0.0, DUCK_RISE_TIME, remaining)

func request_jump(r) -> void:
	if not active or phase!="ride": return
	if boats.is_empty() or boats[0].jump_at>=0 or boats[0].y<water_y(boats[0].x)-gallery_height(boats[0].x)-29+float(boats[0].get("depth",0)): return
	jump_buffer = .15
	jump_hold_until = age
	for i in range(boats.size()):
		var b = boats[i]
		if b.duck_left>.15: b.duck_left = .15
		# A última fileira ainda pode estar descendo quando a líder
		# toca a água. Guardar a ordem até o casco pousar.
		var returning:bool=compact_fleet and i>0 and b.vy>0.
		if b.jump_at<0 and (returning or b.y>=water_y(b.x)-gallery_height(b.x)-29+float(b.get("depth",0))):
			var travel = maxf(0,float(boats[0].x)-float(b.x))/scroll_speed(r)
			var delay = minf(.18,maxi(0,r.active_count()-16)*.003)*float(i)/maxi(1,boats.size()-1)
			if compact_fleet:
				for foe in objects:
					if foe.kind=="boia_vigia" and not foe.taken and not foe.passed and foe.x>=boats.front().x:
						travel/=RING_SPEED
						break
					if foe.kind=="marola_vigia" and not foe.taken and not foe.passed and foe.x<boats.front().x:
						travel=maxf(0.,b.x-boats.back().x)/REAR_SPEED
						break
			b.jump_at = age+travel+(0.0 if compact_fleet else delay)
			b.hold_for = .08

func request_duck(r) -> void:
	if not active or phase!="ride": return
	duck_buffer = .15
	for b in boats:
		var travel = maxf(0,float(boats[0].x)-float(b.x))/scroll_speed(r)
		b.duck_at = age+travel;b.jump_at = -1
	r.events.append({"type":"sewer_duck"})

func entry_launch() -> float: return smoothstep(3.65,ENTRY_SECONDS,phase_age)
func fall_age(r) -> float:
	var first = INF
	for member in r.members:
		var at = float(member.get("sewer_drop_at",-1.0))
		if at>=0: first = minf(first,at)
	return -1.0 if is_inf(first) else maxf(0,phase_age-first)

func entry_drop() -> float: return descent_camera
func entry_depth() -> float: return SHAFT_DEPTH-entry_drop()
func dock_x(r,slot: int) -> float:
	var index = boats.find_custom(func(b):return int(b.slot)==slot)
	return boat_x(r,index) if index>=0 else LEAD
func dock_y(_r,_slot: int) -> float: return WATER-24
func shore_edge() -> float: return entry_edge_world-start_world-entry_travel if active and phase=="entry" else LEAD-DOCK_TO_EDGE
func far_edge(r) -> float:
	return shore_edge()+entry_gap_width if active and phase=="entry" else encounter.right(r)
func entry_blend() -> float: return smoothstep(3.15,ENTRY_SECONDS,phase_age)
func ramp_left(_r) -> float: return exit_ramp_origin-exit_speed*phase_age
func takeoff_at(_r,b: Dictionary) -> float:
	return (exit_ramp_origin+RAMP_INSET+RAMP_RUN-float(b.get("exit_x",b.x)))/exit_speed

func exit_rise(_r) -> float:
	return EXIT_ELEVATION * smoothstep(exit_first, exit_first + 1.02, phase_age)

func exit_opening() -> float:
	return smoothstep(exit_first + 0.16, exit_first + 1.18, phase_age)

func exit_clear() -> float:
	return smoothstep(exit_last + 0.06, exit_last + 0.92, phase_age)

func exit_bank(r) -> float:
	return ramp_left(r) + RAMP_INSET + RAMP_RUN + exit_gap

func ramp_deck(x: float) -> float:
	# Fit to the painted tread and curled lip of the existing ramp.
	var u = clampf(x / RAMP_RUN, 0.0, 1.0)
	return RAMP_DECK_Y - 122.0 * u - 27.0 * pow(u, 8.0)

func ramp_angle(x: float) -> float:
	var u = clampf(x / RAMP_RUN, 0.0, 1.0)
	return -atan((122.0 + 216.0 * pow(u, 7.0)) / RAMP_RUN)

func exit_upward() -> float:
	return clampf(-tan(ramp_angle(RAMP_RUN)) * exit_speed, 520.0, 650.0)

func exit_level_velocity(r) -> float:
	var lip = ramp_deck(RAMP_RUN) - HULL_WATERLINE * cos(ramp_angle(RAMP_RUN))
	var elevation = lip + PILOT_ANCHOR.y - (r.FLOOR - EXIT_ELEVATION)
	var upward = exit_upward()
	return sqrt(maxf(0.0,upward*upward-2.0*EXIT_GRAVITY*elevation))

func ramp_offset(depth:float) -> float:
	if not compact_fleet: return 0.
	return (depth-(lane_count-1)*lane_space())*.72

func exit_boat(r,b: Dictionary) -> Dictionary:
	var x = float(b.get("exit_x",b.x))
	var distance = x - ramp_left(r) - RAMP_INSET
	var launch = phase_age - takeoff_at(r, b)
	var rise = exit_rise(r)
	var merge = smoothstep(-320.0, 0.0, distance)
	var angle = ramp_angle(distance)
	# As motos de trás usam o lado distante do tablado. A profundidade
	# converge durante o voo para que todos aterrissem no mesmo passeio.
	var z := ramp_offset(float(b.depth))*(1.-smoothstep(.21,.85,launch))
	var deck = Vector2(x, ramp_deck(distance) + rise + z)
	var hull = deck - Vector2(0, HULL_WATERLINE).rotated(angle)
	var waterline = lerpf(boat_waterline(b), RAMP_DECK_Y, merge) + rise
	var foot: Vector2
	var opacity = 1.0
	var land_time = INF
	var detach_time = 0.58
	var speed_y = 0.0
	if distance < 0.0:
		var from_y = lerpf(float(b.get("exit_y",b.y)) + rise, boat_waterline(b) - HULL_WATERLINE + rise, smoothstep(0.0, 0.6, phase_age))
		hull = Vector2(x, from_y).lerp(hull, merge)
		angle = lerpf(float(b.angle), angle, merge)
	if launch >= 0.0:
		var upward = exit_upward()
		land_time = (upward + exit_level_velocity(r)) / EXIT_GRAVITY
		var air = minf(launch, land_time)
		speed_y = -upward + EXIT_GRAVITY * air
		hull += Vector2(EXIT_FORWARD_SPEED * air, -upward * air + 0.5 * EXIT_GRAVITY * air * air)
		angle = lerpf(angle, 0.03, smoothstep(0.0, 0.92, air))
		foot = hull + PILOT_ANCHOR.rotated(angle)
		var separated = maxf(0, launch - detach_time)
		hull += Vector2(-150.0, 475.0) * separated * separated
		angle += separated * 0.8
		opacity = 1.0 - smoothstep(0.20, 0.70, separated)
	else:
		foot = hull + PILOT_ANCHOR.rotated(angle)
	return {"p":hull,"foot":foot,"angle":angle,"launch":launch,"detach":detach_time,"land_time":land_time,"vy":speed_y,"opacity":opacity,"depth":float(b.depth) if compact_fleet else float(b.depth)*(1.0-merge),"waterline":waterline,"water_contact":1.0-smoothstep(-65.0,0.0,distance)}

func wave_strength() -> float:
	if phase == "entry": return smoothstep(3.7, ENTRY_SECONDS, phase_age)
	if phase == "exit": return 1.0 - smoothstep(0.0, 1.35, phase_age)
	return 1.0

func object_surface(e: Dictionary) -> Vector2:
	return Vector2(e.x, water_y(e.x) + 15.0 + float(e.get("water_depth",0.0)))

func coin_position(e: Dictionary) -> Vector2:
	return Vector2(e.x, float(e.y) + float(e.get("water_depth",0.0)))

func coin_contact(e: Dictionary, b: Dictionary) -> bool:
	if absf(float(e.x) - float(b.x)) > COIN_REACH.x + absf(float(e.x) - float(e.previous_x)) + 18.0: return false
	var point = coin_position(e)
	var before = Vector2(e.previous_x, point.y) - Vector2(b.previous_x, b.previous_y - 24.0)
	var now = point - Vector2(b.x, b.y - 24.0)
	if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, before/COIN_REACH, now/COIN_REACH).length_squared() <= 1.0:
		return true
	# The one coin row remains shared by the depth lanes.
	var projected = Vector2(0, float(b.depth)-float(e.get("water_depth",0.0)))
	return Geometry2D.get_closest_point_to_segment(Vector2.ZERO, (before+projected)/COIN_REACH, (now+projected)/COIN_REACH).length_squared() <= 1.0

func spike_extension(e: Dictionary) -> float:
	var up = smoothstep(0.0, 0.19, float(e.age)-float(e.get("warning",0.85)))
	return up * (1.0 - smoothstep(0.0, 0.31, float(e.age)-float(e.get("retract_at",INF))))

func coin_height(i: int, offset: float, speed: float, kind: String) -> float:
	if kind not in ["polvo","piranhas","rubble","barrel","rotor","collapse","jacare","redemoinho","galeria"]: return WATER - 58.0
	var flight = (0.53 if kind=="rubble" else 0.45) + offset / speed
	var after_hold = maxf(0.0, flight - 0.19)
	var lift = JUMP_SPEED * flight - 0.5 * JUMP_HELD_GRAVITY * flight * flight - 0.5 * (JUMP_GRAVITY-JUMP_HELD_GRAVITY) * after_hold * after_hold
	return WATER - 13.0 - lift + 2.0 * sin(i * PI / 4.0)

func reward_line() -> void:
	if not active or phase!="ride": return
	pressure = maxf(.12,pressure-.10);rush_left = 1.6

func add_object(kind: String,x: float,y: float,extra: Dictionary = {}) -> Dictionary:
	var span = {"rubble":100.0,"barrel":36.0,"pipe":112.0,"gate":118.0,"rotor":42.0,"collapse":44.0,"fugitive":90.0}.get(kind,65.0)
	var depth = float(boats.front().get("depth",0.0)) if not boats.is_empty() else 0.0
	depth += minf(22.0, float(lane_count-1)*lane_space()*0.32)
	var e = {"kind":kind,"x":x,"previous_x":x,"y":y,"water_depth":depth,"taken":false,"state":"normal","age":0.0,"contacts":{},"row":-1,"width":span,"damaged":false,"passed":false}
	e.merge(extra,true);objects.append(e);return e

const REAR_SPEED:=820.
const CRASH_AT:=1.25
const RING_AIR:=.73
const RING_SPEED:=1.24

func attack_origin() -> Vector2:
	return Vector2(wave_edge()-72.,WATER-121.)

func ring_pos(e:Dictionary,pt:Vector2) -> Vector2:
	var t:=clampf(e.age/RING_AIR,0.,1.)
	var bounce:=maxf(0.,e.age-RING_AIR)
	return e.source.lerp(pt-Vector2(0.,42.),t)-Vector2(0.,sin(PI*t)*302.+absf(sin(bounce*PI/.36))*maxf(0.,60.-bounce*81.))

func spawn(r,kind: String = "") -> void:
	serial += 1
	var type = kind if not kind.is_empty() else sequence[posmod(serial-1,maxi(1,sequence.size()))]
	var speed = scroll_speed(r);var x = maxf(r.view_right+90,boats[0].x+speed*1.85)
	var e = add_object(type,x,WATER-35,{"encounter":serial,"variant":serial%3})
	if r.pursuit.active and type=="rubble":
		e.platform = true
		e.width = 90.0
	if compact_fleet and type in r.pursuit.extra.mix.CANAL:
		e.surprise=true
		e.width={"polvo":72.,"medusas":77.,"piranhas":77.}[type]
		if type=="medusas":e.ceiling_attached=true
	if compact_fleet and serial==2:
		# O resgate leva 1,05 s. Deixar a nova moto entrar na formação antes do próximo salto.
		add_object("rescue",x+speed*.51,WATER-8,{"variant":1})
	if type=="jacare":e.width=78.
	if type=="boia_vigia":
		e.width=48.
		e.source=attack_origin()
		r.pursuit.emit(r,"buzina")
	if type=="marola_vigia":
		e.x=tail_x()-130.
		e.previous_x=e.x
		e.width=43.
		r.pursuit.emit(r,"freio")
	if type=="redemoinho":e.width=83.
	if type=="galeria":e.width=95.
	if type in ["pipe","gate"]: e.y = WATER-90;e.ceiling_attached = true
	if type=="collapse":
		var visible_x = minf(r.view_right-80.0,boats[0].x+speed*0.62)
		e.warning = maxf(0.85,(x-visible_x)/speed)
		e.landed = false
	if type=="rescue": e.y = WATER-8;e.variant = serial%3
	if type=="fugitive": e.y = WATER-24;e.variant = 2 if random.randf()<.60 else random.randi_range(0,1)
	if type not in ["boia_vigia","marola_vigia"]:
		var row = r.new_coin_row(5)
		for i in range(5):
			var offset = -152.0 + i * 76.0
			add_object("coin",x+offset,coin_height(i,offset,speed,type),{"coin_row":row})
	history.append({"kind":type,"time":ride_age,"members":r.active_count()})
	next_encounter = 4.98 if type=="galeria" else 2.14 if compact_fleet else 2.65 if type not in ["rescue","fugitive"] else 2.9
	if compact_fleet:
		next_encounter=r.pursuit.extra.mix.interval(type,r.pursuit.difficulty,duration)
	var titles = {"pipe":"CANO BAIXO • ABAIXE!","gate":"COMPORTA FECHANDO • ABAIXE!","rescue":"SOBREVIVENTE À FRENTE • RESGATE","fugitive":"JET-SKI FUGINDO • ALCANCE OS SOBREVIVENTES!","rubble":"NAUFRÁGIO • SALTE!","barrel":"BARRIL EXPLOSIVO • SALTE!","rotor":"BOMBA GIRATÓRIA • SEGURE O SALTO!","collapse":"ESPINHO NA ÁGUA • SALTE!"}
	titles.merge({"jacare":"MORDIDA  •  SALTO ALTO!","redemoinho":"REDEMOINHO  •  SALTE!","galeria":"RAMPA  •  SEGURE PARA SUBIR"})
	titles.merge({"boia_vigia":"VIGIA  •  PULE A BOIA!","marola_vigia":"ONDA POR TRÁS  •  PULE!"})
	if e.get("surprise",false):
		var mix=r.pursuit.extra.mix
		titles[type]=mix.TITLE[type]+"  •  "+mix.ACTION[type]
	if e.get("platform",false): titles[type] = "PLATAFORMA FLUTUANTE • SALTE!"
	r.events.append({"type":"sewer_encounter","title":titles[type],"kind":type})

# Modulate boat encounters only. World travel and tunnel coordinates are unchanged.
func current(r) -> float:
	if not r.pursuit.active or phase!="ride": return 0.0
	var peak := maxf(1.0-absf(ride_age-8.0)/2.72,1.0-absf(ride_age-20.36)/3.44)
	return smoothstep(0.0,1.0,peak)

func scroll_speed(r) -> float:
	return clampf((r.view_right-r.view_left)*.49,565,705)*(1-braking*.15)*(1.055 if rush_left>0 else 1.0)*(1.0+.13*current(r))

func tail_x() -> float:
	var tail = LEAD
	for b in boats: tail = minf(tail,float(b.x)-HULL_HALF_WIDTH)
	return tail

func wave_edge() -> float:
	return wave_edge_at(tail_x())

func wave_edge_at(tail: float) -> float:
	if compact_fleet:return maxf(camera_left+292.,tail)+lerpf(-110.,44.,pressure)
	return maxf(camera_left+155.0,tail) + lerpf(-50.0,25.0,pressure)

func _world(r,dt: float) -> void:
	var target = HordeDirector.stage_speed(r.tunnel_number())*1.10
	r.cruise_speed = move_toward(r.cruise_speed,target,dt*90);r.speed = r.cruise_speed;r.last_effective_speed = r.speed;r.time_scale = 1
	var travel = (exit_speed if phase=="exit" else float(r.speed))*dt
	r.world_px += travel
	r.update_tunnels(true)
	r.hit_grace = maxf(0,r.hit_grace-dt)
	for e in r.entities: e.x -= travel

func advance(r,dt: float,held: bool) -> void:
	if not active or r.dead: return
	age += dt;phase_age += dt;_world(r,dt);assign_boats(r)
	if phase=="entry": entry_travel = r.world_px-start_world
	camera_left = r.view_left
	braking = maxf(0,braking-dt*.85);rush_left = maxf(0,rush_left-dt)
	if held and jump_hold_until>=0:
		var duration_held = clampf(age-jump_hold_until,.08,.19)
		for b in boats:
			if b.jump_at>=0 or b.vy<0: b.hold_for = duration_held
	if phase=="entry": scroll += scroll_speed(r)*dt*.65*entry_launch()
	life.advance(self,r,dt)
	for list in [splashes,casualties]:
		for i in range(list.size()-1,-1,-1):
			list[i].age += dt
			if list[i].age>1: list.remove_at(i)
	if phase=="exit":
		scroll += exit_speed * dt
		_update_members(r,dt)
		if phase_age>=EXIT_SECONDS or (phase_age>exit_last+1.0 and exit_formed(r)): finish(r)
		return
	if phase=="ride":
		ride_age += dt;left = maxf(0,left-dt);scroll += scroll_speed(r)*dt
		next_encounter -= dt;pressure = move_toward(pressure,.28+ride_age/duration*.16,dt*.018);wave_cooldown = maxf(0,wave_cooldown-dt)
		if next_encounter<=0 and left>3.6: spawn(r)
	var tail = tail_x() if phase == "ride" else INF
	for i in range(boats.size()):
		var b = boats[i]
		b.depth = lerpf(float(b.get("depth",0)),float(slot_lane(int(b.slot)))*lane_space(),1-exp(-dt*5))
		var floor_y = water_surface(b.x, wave_edge_at(tail) if tail != INF else INF)-24+float(b.depth)-gallery_height(b.x)
		b.previous_x = b.x
		b.x = lerpf(float(b.x),boat_x(r,i)+float(b.bump),1-exp(-dt*8));b.bump = move_toward(b.bump,0,dt*38);b.previous_y = b.y
		if tail != INF:
			var moved_tail = float(b.x) - HULL_HALF_WIDTH
			if moved_tail < tail: tail = moved_tail
			elif float(b.previous_x) - HULL_HALF_WIDTH == tail and moved_tail > tail: tail = tail_x()
		b.duck_left = maxf(0,b.duck_left-dt)
		if b.duck_at>=0 and age>=b.duck_at: b.duck_at = -1;b.duck_left = DUCK_SECONDS
		b.duck_pose = duck_pose(b.duck_left)
		if phase=="entry":
			b.x = boat_x(r,i);b.y = floor_y+entry_depth()
			b.vy = 0;b.angle = sin(age*4+i)*.012;b.water_touch_at = age
			continue
		if b.jump_at>=0 and age>=b.jump_at and (not compact_fleet or b.y>=floor_y-5.):
			b.jump_at = -1;b.vy = -JUMP_SPEED;b.held = 0
			splash(Vector2(b.x - 82, boat_waterline(b)), false, "takeoff")
		if b.y<floor_y-1 or b.vy<0:
			b.held += dt
			b.vy += (JUMP_HELD_GRAVITY if b.vy<0 and b.held<=float(b.get("hold_for",.08))+dt*.6 else JUMP_GRAVITY)*dt
			b.y += b.vy*dt
			if b.y>=floor_y:
				b.y = floor_y;b.vy = 0
				splash(Vector2(b.x, boat_waterline(b)), false, "landing")
		else: b.y = floor_y;b.vy = 0
		if b.vy == 0: b.water_touch_at = age
		b.angle = clampf(b.vy*.00023,-.18,.17)+sin(age*3+i)*.015
	if phase=="entry" and phase_age>=ENTRY_SECONDS:
		var remaining = SHAFT_DEPTH-descent_camera
		for b in boats: b.y -= remaining;b.previous_y -= remaining
		for item in splashes: item.p.y -= remaining
		descent_camera = SHAFT_DEPTH;phase = "ride";phase_age = 0;r.hit_grace = .8
	if phase=="ride":
		_update_objects(r,dt)
		if r.bird.rescue_pending():return
		if pressure>=.94 and wave_cooldown<=0 and not boats.is_empty():
			var b = boats[-1];damage_boat(r,b,"sewer_wave");wave_cooldown = 2.2;pressure = .69
		if left<=0 and not r.dead: begin_exit(r)
	_update_members(r,dt)

func begin_exit(r) -> void:
	if r.bird.rescue_pending():return
	for e in objects:
		if not e.taken and e.state=="capture": complete_rescue(r,e)
		elif e.kind=="coin" and not e.taken: r.miss_coin_row(e)
	objects.clear()
	exit_wave_x = wave_edge()
	exit_ramp_origin = boats.front().x + 350.0 - RAMP_INSET
	exit_speed = maxf(scroll_speed(r), (exit_ramp_origin+RAMP_INSET+RAMP_RUN-boats.back().x)/(EXIT_SECONDS-2.0))
	var rise_time = (exit_upward()-exit_level_velocity(r))/EXIT_GRAVITY
	exit_gap = (exit_speed+EXIT_FORWARD_SPEED)*rise_time+84.0
	for b in boats:
		b.exit_x = b.x
		b.exit_y = b.y
	exit_first = takeoff_at(r, boats.front())
	exit_last = takeoff_at(r, boats.back())
	prepare_landing(r)
	phase = "exit"
	phase_age = 0.0
	r.events.append({"type":"sewer_exit"})

func exit_formed(r) -> bool:
	for i in range(r.members.size()):
		var member = r.members[i]
		if member.sewer_pose!="land" or absf(float(member.x)-r.slot_x(i))>3.0: return false
	return true

func _update_members(r,_dt: float) -> void:
	for b in boats:
		for seat in range(b.ids.size()):
			var index = member_index(r, int(b.ids[seat]))
			if index<0: continue
			var m = r.members[index]
			var local = PILOT_ANCHOR;var foot = Vector2(b.x,b.y)+local.rotated(float(b.angle))
			var speed_y = float(b.vy)
			m.sewer_pose = "duck" if b.duck_pose>.001 else "ride"
			if phase=="entry":
				var start = Vector2(starts.get(int(m.id),foot))
				if float(m.get("sewer_drop_at",-1))<0 and shore_edge()<=start.x:
					# The moving road edge is shared with the renderer; each foot crosses once.
					var passed = maxf(0,start.x-shore_edge())/maxf(1,r.speed)
					m.sewer_drop_at = maxf(0,phase_age-minf(_dt,passed))
				if float(m.get("sewer_drop_at",-1))<0:
					foot = Vector2(start.x,lerpf(start.y,r.FLOOR,smoothstep(0,.4,phase_age))-entry_drop())
					m.sewer_pose = "run" if start.y>=r.FLOOR-6 or phase_age>=.4 else "board"
				else:
					var target = Vector2(b.x,b.y+entry_drop())+local.rotated(float(b.angle))
					var origin_y = maxf(r.FLOOR,start.y)
					var initial_vy = float(m.get("sewer_entry_vy",0.0))
					var duration_fall = (sqrt(initial_vy*initial_vy+2*ENTRY_GRAVITY*maxf(1,target.y-origin_y))-initial_vy)/ENTRY_GRAVITY
					var falling_time = maxf(0,phase_age-float(m.sewer_drop_at))
					var u = clampf(falling_time/duration_fall,0,1)
					# First fall inside the hole; move toward the boats below the road.
					var clear_road = (sqrt(initial_vy*initial_vy+2*ENTRY_GRAVITY*encounter.ROAD_THICKNESS)-initial_vy)/ENTRY_GRAVITY
					var travel = smoothstep(clear_road,duration_fall,falling_time)
					var shaft_x = start.x-r.speed*falling_time
					foot = Vector2(lerpf(shaft_x,target.x,travel),origin_y+initial_vy*falling_time+.5*ENTRY_GRAVITY*falling_time*falling_time-entry_drop())
					m.sewer_pose = "board";m.sewer_board = u
					if u>=1:
						foot = target-Vector2(0,entry_drop());m.sewer_pose = "ride"
						if not bool(m.get("sewer_onboard",false)):
							m.sewer_onboard = true
							splash(Vector2(b.x, boat_waterline(b)), false, "boarding")
			elif phase=="exit":
				var flight = exit_boat(r,b)
				var launch = float(flight.launch)
				var land_time = float(flight.land_time)
				foot = flight.foot
				speed_y = flight.vy
				m.sewer_angle = flight.angle
				m.sewer_pose = "ride"
				if launch > float(flight.detach):
					foot.y = lerpf(foot.y,r.FLOOR,smoothstep(land_time-0.09,land_time,launch))
					m.sewer_pose = "return"
					if launch>=land_time:
						var slot: float = r.slot_x(index)
						var convergence = clampf(absf(float(m.x)-slot)*4.0,135.0,exit_speed-100.0)
						foot = Vector2(move_toward(float(m.x),slot,_dt*convergence),r.FLOOR)
						speed_y = 0.0
						m.sewer_pose = "land"

			m.x = foot.x;m.y = foot.y;m.vy = speed_y;m.falling = false;m.roof_id = -1;m.air_time += _dt;m.air_pose = 0;m.jump_queue.clear();m.run_phase += _dt*.75
			if phase!="exit": m.sewer_angle = b.angle
			m.hurt_left = maxf(0,float(m.hurt_left)-_dt)

	if phase=="entry": _follow_descent(r,_dt)

func _follow_descent(r,dt: float) -> void:
	if r.members.is_empty(): return
	var previous = descent_camera
	var sum = 0.0
	for m in r.members: sum += float(m.y)+previous
	var landing = WATER-3.0+SHAFT_DEPTH-r.FLOOR
	var target = SHAFT_DEPTH*clampf((sum/r.members.size()-r.FLOOR)/landing,0,1)
	descent_camera = lerpf(previous,target,1-exp(-dt*6.0))
	var motion = descent_camera-previous
	for m in r.members: m.y -= motion
	for b in boats: b.y -= motion;b.previous_y -= motion
	for item in splashes: item.p.y -= motion

func _update_objects(r,dt: float) -> void:
	var step = scroll_speed(r)*dt
	for e in objects:
		e.previous_x=e.x
		e.age+=dt
		if e.kind=="marola_vigia":
			if e.age<CRASH_AT:continue
			if e.age-dt<CRASH_AT:
				splash(object_surface(e),false)
				r.pursuit.emit(r,"impulso")
			e.x+=REAR_SPEED*dt
			if e.x>r.view_right+274.:e.taken=true
		elif e.kind=="boia_vigia":
			e.x-=step*(1. if e.age<RING_AIR else RING_SPEED)
			if e.age<RING_AIR:continue
			if e.age-dt<RING_AIR:
				splash(object_surface(e),false)
				visual.notify("PULE A BOIA!")
		else:
			e.x-=step*(.74 if e.kind=="fugitive" else 1.)
		if e.taken: continue
		if e.state=="capture":
			if e.age>=CAPTURE_SECONDS:
				complete_rescue(r,e)
			continue
		if e.kind=="galeria":
			if not e.passed and not boats.is_empty() and e.x<=boats.front().x:
				e.passed=true
				var bow:Dictionary=boats.front()
				var lift:float=water_y(bow.x)-24.+bow.depth-bow.y
				if lift>=218.0 and bow.hold_for>=.145 and bow.held>=.31:
					gallery_start=scroll+float(bow.x)-LEAD
					r.pursuit.extra.secret=true
					visual.notify("GALERIA SECRETA  •  BÔNUS!")
					r.pursuit.emit(r,"impulso")
					var bonus:int=r.new_coin_row(12)
					for i in 12:
						add_object("coin",e.x+434.+i*77.+step,WATER-244.,{"coin_row":bonus,"upper":true})
				else:
					visual.notify("CANAL INFERIOR")
					add_object("fugitive",e.x+scroll_speed(r)*1.45,WATER-24,{"variant":2})
			continue
		var spike = spike_extension(e) if e.kind=="collapse" else 0.0
		if spike > 0.26 and not bool(e.get("landed",false)):
			e.landed = true
			var surface = object_surface(e)
			splash(surface,false)
			r.events.append({"type":"sewer_collapse","x":surface.x,"y":surface.y})
		for b in boats:
			if e.taken or r.dead: break
			if e.kind=="coin":
				if coin_contact(e,b):
					e.taken = true
					var amount: int = r.bird.coin_multiplier()
					r.gain_pickup_coins(amount)
					r.collect_coin_row(e)
					var coin = coin_position(e)
					r.events.append({"type":"coin","amount":amount,"x":coin.x,"y":coin.y,"physical_pickup":true,"sewer_airborne":boat_waterline(b)-HULL_WATERLINE-b.y>24.0})
				continue
			var event:bool=e.get("surprise",false)
			var hazard = event or e.kind in ["rubble","barrel","pipe","gate","rotor","collapse","jacare","redemoinho","boia_vigia","marola_vigia"]
			var cross = minf(e.previous_x,e.x)-e.width<=b.x+(HULL_HALF_WIDTH-12 if hazard else 0) and maxf(e.previous_x,e.x)+e.width>=b.x-(HULL_HALF_WIDTH-12 if hazard else 0)
			if e.kind=="redemoinho" and absf(e.x-b.x)<245. and b.y>WATER-116.+float(b.depth):
				b.bump=lerpf(b.bump,clampf((e.x-b.x)*.36,-51.,51.),1.-exp(-dt*18.))
				b.angle+=sin(age*22.+float(b.slot)*.25)*.09
			if not cross: continue
			if e.kind in ["rescue","fugitive"]:
				if absf(float(b.y)-float(b.get("depth",0))-float(e.y))<115:
					e.state = "capture";e.age = 0;e.capture_boat_id = b.id;e.capture_origin = object_surface(e)
					splash(e.capture_origin,false)
					break
			elif not e.contacts.has(b.id):
				var depth = float(b.get("depth",0))
				var lift = water_y(b.x)-24+depth-float(b.y)
				var clearance = 77.0 if not e.get("platform",false) else 69.0+7.0*sin(float(e.age)*4.0)
				if e.kind=="jacare":
					# O casco encontra primeiro o focinho. O ponto alto é o centro da mordida.
					clearance=lerpf(164.,75.,smoothstep(64.,162.,absf(e.x-b.x)))
				if e.kind=="marola_vigia":clearance=126.
				if e.kind=="boia_vigia":clearance=112.
				if e.kind=="redemoinho":clearance=105.
				if e.kind=="rotor": clearance = 123-minf(30,maxf(0,absf(float(e.x)-float(b.x))-50)*.3)
				if event:clearance=r.pursuit.extra.mix.water_limit(e.kind,absf(e.x-b.x))
				var collide = (b.duck_pose<.45 or lift>22) if e.kind in ["pipe","gate","medusas"] else lift<clearance
				if e.kind=="collapse": collide = spike>=0.62 and lift<116.0*spike
				if collide:
					e.contacts[b.id] = true
					e.damaged = true;b.bump = -23;b.vy = maxf(b.vy,190)
					if e.kind in ["pipe","gate","medusas"]: b.y = maxf(b.y,WATER-29+depth);b.duck_left = .55
					if event and not e.get("spent",false):
						var before:int=r.losses
						damage_boat(r,b,"sewer_"+str(e.kind))
						e.spent=true
						if r.losses>before:
							r.pursuit.extra.mix.losses+=1
							visual.notify(r.pursuit.extra.mix.TITLE[e.kind]+"  •  −1")
					elif not event and int(e.get("damage_count",0))<2:
						e.damage_count = int(e.get("damage_count",0))+1;damage_boat(r,b,"sewer_"+str(e.kind))
					if not event and e.kind not in ["pipe","gate","collapse","rotor","jacare","redemoinho","boia_vigia","marola_vigia"]:
						e.taken = true
						var surface = object_surface(e)
						splash(surface,e.kind=="barrel")
						if e.kind=="barrel": r.events.append({"type":"sewer_blast","x":surface.x,"y":surface.y-50.0})
		if not e.passed and (e.get("surprise",false) or e.kind in ["rubble","barrel","pipe","gate","rotor","collapse","jacare","redemoinho","boia_vigia","marola_vigia"]) and not boats.is_empty() and (e.x>boats.front().x+195. if e.kind=="marola_vigia" else e.x<tail_x()-70):
			e.passed = true
			if e.get("surprise",false):r.pursuit.extra.mix.completed.append(e.kind)
			if e.kind=="collapse": e.retract_at = e.age
			if not e.damaged: safe_jumps += 1;r.clean_jumps += 1;clean_streak += 1;pressure = maxf(.075 if compact_fleet else .12,pressure-(.095 if compact_fleet else .045))
	for i in range(objects.size()-1,-1,-1):
		if (objects[i].state!="capture" and objects[i].kind!="marola_vigia" and objects[i].x<r.view_left-(1936. if objects[i].kind=="galeria" else 180.)) or (objects[i].taken and objects[i].age>1):
			if objects[i].kind=="coin" and not objects[i].taken: r.miss_coin_row(objects[i])
			objects.remove_at(i)

func damage_boat(r,b: Dictionary,cause: String) -> void:
	if r.hit_grace>0: return
	for id in b.ids.duplicate():
		var index = member_index(r, int(id))
		if index<0: continue
		if r.pursuit.active:r.pursuit.extra.wet_hits+=1
		var before = r.losses;r.damage(index,cause)
		r.hit_grace = maxf(r.hit_grace,.8);pressure = minf(1,pressure+(.285 if compact_fleet else .21));b.bump = -25;braking = 1;clean_streak = 0
		if r.losses>before: hits += 1;clean_exit = false
		splash(Vector2(b.x,boat_waterline(b)),false);r.events.append({"type":"sewer_hit","x":b.x,"y":b.y,"cause":cause});break

func complete_rescue(r,e: Dictionary) -> void:
	if e.taken: return
	e.taken = true
	var count = 2 if e.kind=="fugitive" and int(e.variant)==2 else 1
	for i in range(count):
		r.souls += 1;captured += 1
		var kind = r.recruit_kind();r.add_member(kind,true)
		r.mission_stats.civilians = int(r.mission_stats.get("civilians",0))+1
		r.events.append({"type":"soul","kind":kind,"x":e.x+i*28,"y":e.y,"soldier":false,"from_vehicle":e.kind=="fugitive"})
	assign_boats(r)
	if e.kind=="fugitive": r.events.append({"type":"sewer_fugitives","count":count})

func splash(point: Vector2,explosion: bool,motion: String = "impact") -> void:
	if splashes.size()>16: splashes.pop_front()
	splashes.append({"p":point,"age":0.0,"explosion":explosion,"motion":motion,"scroll":scroll})

func casualty(r,m: Dictionary,kind: int) -> void:
	if casualties.size()>=10: casualties.pop_front()
	casualties.append({"p":Vector2(m.x,m.y),"kind":kind,"wear":r.cosmetics_for(m,kind).duplicate(),"age":0.0})

func prepare_landing(r) -> void:
	r.entities.clear();r.physics_surfaces.clear();r.physics_gaps.clear()
	reserve_ground(r,r.world_px+r.generation_horizon()+3500)

func reserve_ground(r,end: float) -> void:
	r.physics_surfaces.clear();r.physics_gaps.clear()
	r.terrain.segments.assign([{"start":r.world_px-100000.0,"end":end,"height":0.0,"state":HordeTerrain.State.NORMAL}])
	r.terrain.generated_to = end;r.terrain.state = HordeTerrain.State.NORMAL
	r.next_pattern_world = r.world_px+maxf(r.view_right,r.planning_right)+r.speed*1.5+300

func finish(r) -> void:
	if r.bird.rescue_pending():return
	prepare_landing(r);active = false;phase = "ground";completed += 1
	r.update_tunnels()
	r.recovery_left = 2.5;r.recovery_speed = HordeDirector.stage_speed(r.tunnel_number());r.hit_grace = 2.2;r.cached_active = -1
	r.jump_buffer_until = -1;r.wave_holds.clear();r.wave_durations.clear();r.wave_started.clear()
	for i in range(r.members.size()):
		var m = r.members[i];m.x = r.slot_x(i);m.y = r.ground_y(m.x);m.vy = 0;m.falling = false;m.air_time = 0;m.air_pose = 0;m.air_jumps = 0;m.roof_id = -1;m.land_left = .24;m.jump_queue.clear();m.jump_at = -1;m.jump_delay = -1
	objects.clear();r.bonus_director.collected(r)
	encounter.complete(r)
	r.mission_stats.sewer_captures = int(r.mission_stats.get("sewer_captures",0))+captured
	r.events.append({"type":"sewer_land","metres":int((r.world_px-start_world)/30),"to_tunnel":r.tunnel_number(),"clean":clean_exit})
