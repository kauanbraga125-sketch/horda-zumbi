class_name HordeEffects
extends RefCounted

const ForegroundOutline = preload("res://scripts/foreground_outline.gd")

const LIMIT = 240
var particles: Array[Dictionary] = []
var trails: Array[Dictionary] = []
var flashes: Array[Dictionary] = []
var deaths: Array[Dictionary] = []
var wrecks: Array[Dictionary] = []

func clear() -> void :
	particles.clear();trails.clear();flashes.clear();deaths.clear();wrecks.clear()

func add(kind: String, pos: Vector2, velocity: Vector2, color: Color, size: float, life: float, gravity: float = 0, drift: bool = true) -> Dictionary:
	if particles.size() >= LIMIT: particles.pop_front()
	var p = {"kind": kind, "pos": pos, "velocity": velocity, "color": color, "size": size, "life": life, "duration": life, "gravity": gravity, "drift": drift, "spin": randf_range(-6, 6), "rotation": randf_range( - PI, PI)}
	particles.append(p)
	return p

func dust(pos: Vector2, count: int = 6, force: float = 1) -> void :
	for i in range(count):
		add("dust", pos + Vector2(randf_range(-10, 10), -2), Vector2(randf_range(-50, 50), randf_range(-55, -12)) * force, Color("baafc2"), randf_range(4, 9) * force, randf_range(0.28, 0.55), -10)

func spark(pos: Vector2, color: Color, count: int = 12) -> void :
	for i in range(count):
		add("spark", pos, Vector2(randf_range(-170, 170), randf_range(-200, 45)), color, randf_range(2, 5), randf_range(0.3, 0.7), 190)

func ring(pos: Vector2, color: Color) -> void :
	add("ring", pos, Vector2.ZERO, color, 22, 0.55)

func fuba_gust(pos: Vector2) -> void:
	for i in range(3):
		add("fuba_wind",pos+Vector2((i-1)*9,16+i*7),Vector2(i*18-18,-110-i*26),
			Color("fff1c0") if i==1 else Color("b0efda"),25+i*10,.27+i*.05,0,false)
	for i in range(8):
		add("fuba_feather",pos+Vector2(randf_range(-15,15),15),Vector2(randf_range(-120,120),randf_range(-190,-65)),
			Color("ffe397") if i%2==0 else Color("f9edcb"),randf_range(5,9),randf_range(.28,.5),210)

func peck_wake(pos: Vector2, forward: Vector2) -> void:
	var side = forward.orthogonal()
	for i in range(3):
		var offset = side*(i-1)*13
		var color = Color("fff4ca") if i==1 else Color("77def5")
		var p = add("peck_streak",pos+offset,-forward*(65+i*18),color,40+i*12,.20+i*.022)
		p.angle = forward.angle()

func peck_impact(pos: Vector2, result: String) -> void:
	var color = Color("ffad53") if result=="bomb" else Color("86f8ed") if result=="vehicle" else Color("f59ce2")
	var success = result!="miss"
	add("peck_burst",pos,Vector2.ZERO,color,37 if success else 26,.23 if success else .17)
	for i in range(8 if success else 4):
		var forward = Vector2.from_angle(i*2.39996)
		var p = add("peck_streak",pos+forward*9,forward*randf_range(108,230),color,randf_range(12,26),.21,54)
		p.angle = forward.angle()
	spark(pos,color,7 if success else 3)

func pickup(pos: Vector2, icon: int, target: Vector2) -> void :
	var p = add("pickup", pos, Vector2.ZERO, Color.WHITE, 26, 0.48, 0, false)
	p.origin = pos;p.target = target;p.icon = icon

func smash(pos: Vector2, object_kind: String, start_angle: float = 0, geometry: Dictionary = {}) -> void :
	if not geometry.get("underbite_flip", false):
		dust(Vector2(pos.x, float(geometry.get("floor_y", HordeRun.FLOOR))), 13, 1.4)
		spark(pos, Color("ffc66a"), 22)
		ring(pos, Color("ee917e"))
	for i in range(8): add("chip", pos, Vector2(randf_range(-190, 170), randf_range(-260, -100)), Color("99705f"), randf_range(3, 8), 0.9, 750)
	if MonsterCatalog.VEHICLES.has(object_kind):
		var width = float(geometry.get("width",MonsterCatalog.VEHICLES[object_kind].width))
		var height = float(geometry.get("height",MonsterCatalog.VEHICLES[object_kind].height))
		if geometry.get("grinder_sawn", false):
			var orientation := -1.0 if MonsterCatalog.VEHICLES[object_kind].reverse else 1.0
			for half in range(2):
				var side := (float(half) * 2.0 - 1.0) * orientation
				var fragment := add("vehicle_shard", pos + Vector2(side * width * 0.25, 0.0),
					Vector2(58.0 + side * 136.0, -160.0 - side * 52.0), Color.WHITE, 1.0, 0.79, 700.0)
				fragment.object = object_kind
				fragment.region = Rect2(half * 0.5, 0.0, 0.5, 1.0)
				fragment.part_size = Vector2(width * 0.5, height)
				fragment.rotation = start_angle
				fragment.spin = side * 2.1
			return
		if wrecks.size() >= 12: wrecks.pop_front()
		var laser = bool(geometry.get("laser_destroyed",false))
		wrecks.append({"object": object_kind, "pos": pos, "origin_y": pos.y, "age": 0.0, "laser":laser, "flip_delay": float(geometry.get("flip_delay", 0.0)), "start_angle": start_angle, "width":width, "height":height, "floor_y": float(geometry.get("floor_y", HordeRun.FLOOR)), "roll_on_ground": geometry.get("chapter_vehicle", false), "awakened": geometry.get("awakened", false), "bone_bitten": geometry.get("bone_bitten", false)})
		if geometry.get("webbound_flip", false):
			wrecks.back().webbound_flip = true
		if geometry.get("underbite_flip", false):
			wrecks.back().underbite_flip = true
		if laser:
			# Six pieces reuse the damaged art; no texture copies or particle nodes.
			for row in range(2):
				for col in range(3):
					var offset = Vector2((col-1)*width/3.0,(row-.5)*height/2.0)
					var p = add("vehicle_shard",pos+offset,Vector2((col-1)*145,-210-row*65),Color.WHITE,1,.72,700)
					p.object = object_kind;p.region = Rect2(col/3.0,row/2.0,1.0/3,.5);p.part_size = Vector2(width/3,height/2)
					p.rotation = start_angle;p.spin = (col-1)*3.5+(1 if row==0 else -1)
	elif object_kind in ["bomb", "helicopter", "air_bomb"]: explosion(pos)

func cargo_debris(pos: Vector2, size: float, angle: float, floor_y: float) -> void:
	dust(Vector2(pos.x, floor_y), 8)
	spark(pos, Color("dfaa6e"), 7)
	var plank := Vector2(size / 3.0, size / 2.0)
	for row in range(2):
		for col in range(3):
			var offset := plank * Vector2(col - 1.0, row - 0.5)
			var kick := Vector2(-55.0 + offset.x * 4.5, -135.0 + offset.y * 5.0)
			var wood := add("cargo_wood", pos + offset.rotated(angle), kick, Color.WHITE, 1.0, 0.68, 920.0)
			wood.part_size = plank
			wood.region = Rect2(col / 3.0, row / 2.0, 1.0 / 3.0, 0.5)
			wood.rotation = angle
			wood.spin = (col - 1.0) * 4.8 + (0.9 if row == 0 else -1.6)
			wood.floor_y = floor_y

func capture(pos: Vector2, kind: int) -> void :
	var p = add("capture", pos, Vector2.ZERO, Color.WHITE, 110, 0.55)
	p.monster = kind
	spark(pos, [Color("9ce4c7"), Color("fff1d3"), Color("ee917e"), Color("c39cf3")][clampi(kind, 0, 3)], 12)

func soul(pos: Vector2, target: Vector2, life: float = 0.75) -> void :
	var p = add("soul", pos, Vector2.ZERO, Color.WHITE, 36, life, 0, false)
	p.origin = pos;p.target = target

func explosion(pos: Vector2, size: float = 140.0) -> void :
	add("explosion", pos, Vector2.ZERO, Color.WHITE, size, 0.62)
	spark(pos, Color("ffc66a"), 25);dust(pos, 10, 1.4)

func death(kind: int, pos: Vector2) -> void :
	if deaths.size() >= 24: deaths.pop_front()
	var duration: float = HordeFlyApprovedSprite.DAMAGE_SECONDS + 0.16 if kind == 3 else 0.85
	if kind == 2: duration = HordeMaskedApprovedSprite.DAMAGE_SECONDS + 0.16
	deaths.append({"kind": kind, "pos": pos if kind in [2, 3] else Vector2(pos.x, HordeRun.FLOOR), "life": duration, "duration": duration})
	if kind == 1:
		for index in [0, 1, 2, 3, 4, 5, 6, 7, 5, 6, 7]:
			var p = add("bone", pos + Vector2(randf_range(-12, 12), randf_range(-45, 18)), Vector2(randf_range(-140, 140), randf_range(-250, -70)), Color.WHITE, 35 if index == 0 else 20, 0.8, 850)
			p.part = index
	elif kind == 2:
		for i in range(14): add("dust", pos + Vector2(0, -30), Vector2(randf_range(-60, 60), randf_range(-80, -20)), Color("ae8bca"), randf_range(8, 16), 0.55)
	elif kind == 3:
		var centre: = pos - Vector2(0, 60)
		for i in range(7):
			add("spark", centre, Vector2(randf_range(-95, 95), randf_range(-100, 50)), Color("ffd4b8"), randf_range(1.8, 3.0), 0.19, 130)
		add("ring", centre, Vector2.ZERO, Color("f5a3a6"), 10, 0.2)
	else: dust(Vector2(pos.x, HordeRun.FLOOR), 12, 1.2)

func ghost(kind: int, foot: Vector2, phase: float, state: String, landing: float) -> void :
	if trails.size() >= 8: trails.pop_front()
	trails.append({"kind": kind, "foot": foot, "phase": phase, "state": state, "landing": landing, "life": 0.32})

func update(dt: float, speed: float) -> void :
	for w in wrecks:
		w.age += dt;w.pos.x -= speed * dt
		var height = float(w.height)
		w.pos.y = float(w.floor_y) - height * 0.44 - sin(clampf((float(w.age) - float(w.get("flip_delay", 0.0))) / 0.7, 0.0, 1.0) * PI) * (8 if w.get("laser",false) else 46)
	for i in range(wrecks.size() - 1, -1, -1):
		if wrecks[i].pos.x + float(wrecks[i].width) * 0.5 < -650: wrecks.remove_at(i)
	for i in range(particles.size() - 1, -1, -1):
		var p = particles[i]
		p.life -= dt
		p.pos += p.velocity * dt
		if p.drift: p.pos.x -= speed * dt
		p.velocity.y += p.gravity * dt
		p.rotation += p.spin * dt
		if p.kind == "vehicle" and p.pos.y > HordeRun.FLOOR - p.size * 0.45:
			p.pos.y = HordeRun.FLOOR - p.size * 0.45;p.velocity.y = 0
		if p.kind == "cargo_wood" and p.velocity.y > 0.0:
			var contact := float(p.floor_y) - float(p.part_size.x) * 0.45
			if p.pos.y > contact:
				p.pos.y = contact
				p.velocity.y = -p.velocity.y * 0.28 if p.velocity.y > 70.0 else 0.0
				p.velocity.x *= 0.7
				p.spin *= 0.55
		if p.life <= 0: particles.remove_at(i)
	for i in range(trails.size() - 1, -1, -1):
		trails[i].life -= dt;trails[i].foot.x -= speed * dt * 0.85
		if trails[i].life <= 0: trails.remove_at(i)
	for i in range(deaths.size() - 1, -1, -1):
		deaths[i].life -= dt;deaths[i].pos.x -= speed * dt
		if deaths[i].life <= 0: deaths.remove_at(i)

func draw_trails(canvas: Node2D, actor: HordeActor, time: float) -> void :
	for p in trails:
		actor.paint(canvas, p.kind, p.foot, 112, p.phase, p.state, time, p.landing, Color(0.65, 1, 0.9, 0.18 * p.life / 0.32))

func paint(canvas: Node2D, art: HordeArt, actor: HordeActor = null) -> void :
	for d in deaths:
		if d.kind == 2 and actor != null:
			var age: float = float(d.duration) - float(d.life)
			var progress = clampf(age / HordeMaskedApprovedSprite.DAMAGE_SECONDS, 0.0, 1.0)
			actor.paint(canvas, 2, d.pos, 112.0, progress, "panic", age, 0.0, Color(1, 1, 1, smoothstep(0.0, 0.16, float(d.life))))
			continue
		if d.kind == 3 and actor != null:
			var age: float = float(d.duration) - float(d.life)
			var damage_progress: float = clampf(age / HordeFlyApprovedSprite.DAMAGE_SECONDS, 0.0, 1.0)
			var fade: float = smoothstep(0.0, 0.16, float(d.life))
			var recoil: = Vector2( - sin(damage_progress * PI) * 8, - sin(damage_progress * PI) * 10)
			actor.paint(canvas, 3, d.pos + recoil, 112.0, damage_progress, "panic", age, 0.0, Color(1.0, 1.0, 1.0, fade))
			continue
		if d.kind != 0: continue
		var t = 1 - d.life / d.duration
		var point = d.pos + Vector2(0, maxf(0, t - 0.63) * 140)
		var alpha = minf(1, d.life / 0.18)
		if actor != null and t < 0.5: actor.paint(canvas, 0, point - Vector2(0, 20 - t * 80), 90 * (1 - t * 0.7), t, "fall", t, 0, Color(1, 1, 1, alpha))
		var size = art.props[1].get_size() * (112 / art.props[1].get_height())
		canvas.draw_set_transform(point - Vector2(0, 48), - 0.3, Vector2(1, 1))
		canvas.draw_texture_rect(art.props[1], Rect2( - size * 0.5, size), false, Color(1, 1, 1, alpha))
		if t > 0.25:
			var closing = clampf((t - 0.25) / 0.25, 0, 1)
			var lid_size = art.props[2].get_size() * (108 / art.props[2].get_height())
			canvas.draw_set_transform(point + Vector2((1 - closing) * 55, -50), - 0.3 - (1 - closing) * 0.8)
			canvas.draw_texture_rect(art.props[2], Rect2( - lid_size * 0.5, lid_size), false, Color(1, 1, 1, alpha))
		canvas.draw_set_transform(Vector2.ZERO)
	for p in particles:
		var progress = 1.0 - p.life / p.duration
		var color = p.color
		color.a *= minf(1, p.life / p.duration * 1.6)
		match p.kind:
			"speed":
				canvas.draw_set_transform(p.pos)
				canvas.draw_line(Vector2.ZERO, Vector2( - p.size, 0), color, 2, true)
			"fuba_wind":
				canvas.draw_set_transform(p.pos,-.19,Vector2(1,.43))
				var radius = p.size*(.62+progress*.75)
				canvas.draw_arc(Vector2.ZERO,radius,2.2,6.0,24,Color(color,color.a*.3),7,true)
				canvas.draw_arc(Vector2.ZERO,radius,2.45,5.92,24,Color(color,color.a*.91),2.4,true)
				canvas.draw_arc(Vector2.ZERO,radius*.78,3.28,5.77,18,Color("fff9e9",color.a*.85),1.3,true)
			"fuba_feather":
				canvas.draw_set_transform(p.pos,p.rotation,Vector2(p.size,p.size))
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(-.78,.49),Vector2(-.38,-.36),Vector2(.7,-.55),
					Vector2(.43,.13),Vector2(.03,.39)]),color)
				canvas.draw_line(Vector2(-.87,.63),Vector2(.45,-.38),Color("fff5da",color.a),.11,true)
			"peck_streak":
				canvas.draw_set_transform(p.pos,p.angle)
				var length = p.size*(.65+progress*.8)
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(4,0),Vector2(-10,-2.5),Vector2(-length,0),Vector2(-10,2.5)]),Color(color,color.a*.78))
				canvas.draw_line(Vector2(-length*.56,0),Vector2(-2,0),Color("fff4d4",color.a*.86),1.2,true)
			"peck_burst":
				canvas.draw_set_transform(p.pos,0,Vector2(1,.74))
				var outer = PackedVector2Array()
				for i in range(12):
					var radius = (p.size if i%2==0 else p.size*.31)*(1-.38*progress)
					outer.append(Vector2.from_angle(i*TAU/12-.4)*radius)
				if progress<.68:
					var core = PackedVector2Array()
					for point in outer:core.append(point*.64)
					canvas.draw_colored_polygon(outer,Color(color,color.a*(1-progress)))
					canvas.draw_colored_polygon(core,Color("fff6d9",color.a*(1-progress)))
				var radius = p.size*(.64+1.15*progress)
				canvas.draw_arc(Vector2.ZERO,radius,-1.1,1.0,12,color,2.2,true)
				canvas.draw_arc(Vector2.ZERO,radius,2.05,3.8,10,Color(color,color.a*.69),1.7,true)
			"dust":
				canvas.draw_set_transform(p.pos, 0, Vector2(1.3, 0.7))
				color.a *= 0.35
				var size = p.size * (0.6 + progress * 1.3)
				canvas.draw_circle(Vector2.ZERO, size, color)
				canvas.draw_circle(Vector2( - size * 0.5, - size * 0.4), size * 0.7, color)
				canvas.draw_circle(Vector2(size * 0.6, - size * 0.2), size * 0.6, color)
			"ring":
				canvas.draw_set_transform(p.pos, 0, Vector2(1, 0.7))
				canvas.draw_arc(Vector2.ZERO, p.size + progress * 68, 0, TAU, 30, color, 3, true)
			"spark":
				canvas.draw_set_transform(p.pos, p.rotation)
				canvas.draw_circle(Vector2.ZERO, p.size * 2, Color(color.r, color.g, color.b, color.a * 0.12))
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, - p.size), Vector2(p.size * 0.3, - p.size * 0.3), Vector2(p.size, 0), Vector2(p.size * 0.3, p.size * 0.3), Vector2(0, p.size), Vector2( - p.size * 0.3, p.size * 0.3), Vector2( - p.size, 0), Vector2( - p.size * 0.3, - p.size * 0.3)]), color)
			"chip":
				canvas.draw_set_transform(p.pos, p.rotation)
				canvas.draw_rect(Rect2( - p.size * 0.5, - p.size * 0.5, p.size, p.size), color)
			"vehicle":
				canvas.draw_set_transform(p.pos, minf(PI, p.get("start_angle", 0) + (PI - p.get("start_angle", 0)) * progress * 1.65), Vector2(-1 if MonsterCatalog.VEHICLES[p.object].reverse else 1, 1))
				var texture = art.vehicle(p.object)
				var size = Vector2(MonsterCatalog.VEHICLES[p.object].width, p.size)
				canvas.draw_texture_rect(texture, Rect2( - size * 0.5, size), false, color)
			"vehicle_shard":
				var texture = art.damaged_vehicles[int(MonsterCatalog.VEHICLES[p.object].icon)]
				var region: Rect2 = p.region
				canvas.draw_set_transform(p.pos,p.rotation,Vector2(-1 if MonsterCatalog.VEHICLES[p.object].reverse else 1,1))
				canvas.draw_texture_rect_region(texture,Rect2(-p.part_size*.5,p.part_size),Rect2(region.position*texture.get_size(),region.size*texture.get_size()),color)
			"cargo_wood":
				var texture: Texture2D = art.items[6]
				var region: Rect2 = p.region
				canvas.draw_set_transform(p.pos, p.rotation)
				canvas.draw_texture_rect_region(texture, Rect2(-p.part_size * 0.5, p.part_size),
					Rect2(region.position * texture.get_size(), region.size * texture.get_size()), color)
			"capture":
				var texture = art.vfx[3 + mini(2, int(progress * 3))]
				var size = texture.get_size() * (p.size / texture.get_height())
				canvas.draw_set_transform(p.pos, progress * 0.3)
				canvas.draw_texture_rect(texture, Rect2( - size * 0.5, size), false, color)
			"soul":
				var t = 1 - pow(1 - progress, 2)
				var pos = p.origin.lerp(p.target, t) + Vector2(sin(progress * TAU) * 18, - sin(progress * PI) * 80)
				canvas.draw_set_transform(pos, sin(progress * TAU) * 0.1)
				canvas.draw_circle(Vector2.ZERO, 23, Color(0.3, 1, 0.8, color.a * 0.08))
				var texture = art.soul(progress * 1.2)
				var size = texture.get_size() * (p.size / texture.get_height()) * (1 - progress * 0.4)
				canvas.draw_texture_rect(texture, Rect2( - size * 0.5, size), false, color)
			"bone", "mask", "fly", "wing", "explosion":
				var texture: Texture2D = art.props[5]
				match p.kind:
					"bone": texture = art.rigs[1][p.part]
					"mask": texture = art.rigs[2][0]
					"fly": texture = art.rigs[3][0]
					"wing": texture = art.rigs[3][8]
				var size = texture.get_size() * (p.size / texture.get_height())
				if p.kind == "explosion": size *= 0.7 + progress * 0.7
				canvas.draw_set_transform(p.pos, 0 if p.kind == "explosion" else p.rotation)
				canvas.draw_texture_rect(texture, Rect2( - size * 0.5, size), false, color)
			"pickup":
				var t = 1 - pow(1 - progress, 3)
				var pos = p.origin.lerp(p.target, t) + Vector2(0, - sin(progress * PI) * 65)
				var texture = art.items[p.icon]
				var size = texture.get_size() * (p.size / texture.get_height()) * (1 - progress * 0.55)
				canvas.draw_set_transform(pos, progress * TAU)
				canvas.draw_texture_rect(texture, Rect2( - size * 0.5, size), false, color)
		canvas.draw_set_transform(Vector2.ZERO)

func paint_wrecks(canvas: Node2D, art: HordeArt, time: float, left: float) -> void :
	for w in wrecks:
		var spec = MonsterCatalog.VEHICLES[w.object]
		var size = Vector2(w.width, w.height)
		if w.pos.x + size.x * 0.5 < left - 90: continue
		var turn = clampf((float(w.age) - float(w.get("flip_delay", 0.0))) / 0.7, 0, 1)
		var webbound_flip := bool(w.get("webbound_flip", false))
		var underbite_flip := bool(w.get("underbite_flip", false))
		var angle = lerpf(float(w.start_angle), -PI if webbound_flip or underbite_flip else PI, smoothstep(0, 1, turn))
		var mix = smoothstep(0.65, 1.0, turn)
		if not w.get("laser",false):
			var pivot: Vector2 = w.pos
			var length_scale := 1.0
			if w.bone_bitten:
				# Roll around the rear wheel first, then let the body lift clear of the road.
				length_scale -= 0.22 * sin(PI * turn)
				var extent: float = size.x * length_scale * 0.46 * absf(sin(angle)) + size.y * 0.47 * absf(cos(angle))
				pivot.y = minf(pivot.y, float(w.floor_y) - extent)
			elif w.awakened:
				# A little foreshortening as the shock rolls the vehicle away from the track.
				length_scale -= 0.12 * sin(PI * turn)
				var extent: float = size.x * length_scale * 0.49 * absf(sin(angle)) + size.y * 0.48 * absf(cos(angle))
				pivot.y = minf(pivot.y, float(w.floor_y) - extent - 7.0 * sin(PI * turn))
			elif webbound_flip:
				var lift := smoothstep(0.0, 0.28, turn)
				var extent: float = size.x * lerpf(0.25, 0.47, lift) * absf(sin(angle)) + size.y * 0.48 * absf(cos(angle))
				pivot.y = minf(lerpf(float(w.origin_y), pivot.y, lift), float(w.floor_y) - extent)
			elif underbite_flip:
				var height: float = size.x * 0.45 * absf(sin(angle)) + size.y * 0.48 * absf(cos(angle))
				pivot.y = float(w.floor_y) - height - 91.0 * sin(PI * turn)
				pivot.x += 39.0 * smoothstep(0.0, 0.68, turn)
			elif w.roll_on_ground:
				# The large wings turn away from the camera as the plane rolls.
				if w.object == "plane":
					length_scale -= 0.41 * sin(PI * turn)
				var extent: float = size.x * length_scale * 0.38 * absf(sin(angle)) + size.y * 0.47 * absf(cos(angle))
				pivot.y = minf(pivot.y, float(w.floor_y) - extent)
			canvas.draw_set_transform(pivot, angle, Vector2(-length_scale if spec.reverse else length_scale, 1))
			ForegroundOutline.sprite(canvas, art.damaged_vehicles[int(spec.icon)], Rect2(-size * 0.5, size), Color(1, 1, 1, 1 - mix))
		else:mix = smoothstep(0,.16,float(w.age))
		canvas.draw_set_transform(w.pos, 0, Vector2(1 if spec.reverse else -1, 1))
		ForegroundOutline.sprite(canvas, art.wreck_vehicles[int(spec.icon)],
			Rect2(-size * Vector2(0.5, 0.44), size * Vector2(1, 0.88)), Color(1, 1, 1, mix))
		canvas.draw_set_transform(Vector2.ZERO)
		if w.age < 0.55: continue
		var places = {"moto": [ - 0.08], "car": [ - 0.3, 0.16], "bus": [ - 0.34, - 0.12, 0.12, 0.34], "truck": [ - 0.34, 0.18], "tank": [ - 0.12, 0.23], "plane": [ - 0.24, 0.02, 0.29]}[w.object]
		var height = {"moto": 65, "car": 92, "bus": 128, "truck": 148, "tank": 165, "plane": 168}[w.object]
		for i in range(places.size()):
			var at = Vector2(w.pos.x + float(places[i]) * size.x, float(w.floor_y) - size.y * 0.27)
			var grow = smoothstep(0.55, 1.5, w.age)
			var frame = (3 if w.object in ["truck", "tank", "plane"] else 0) + posmod(int(time * 10 + i), 3)
			var h = float(height) * grow * (1 + sin(time * 7 + i) * 0.07)
			var texture = art.fire_frames[frame]
			var flame_size = texture.get_size() * (h / texture.get_height())
			canvas.draw_circle(at - Vector2(0, h * 0.3), h * 0.65, Color(1, 0.36, 0.06, 0.045 * grow))
			canvas.draw_texture_rect(texture, Rect2(at - Vector2(flame_size.x * 0.5, h), flame_size), false)
			for spark in range(2):
				var phase = fposmod(time * 0.8 + i * 0.4 + spark * 0.5, 1)
				canvas.draw_circle(at + Vector2(sin(time * 3 + i + spark) * h * 0.18, - phase * h), 1.7, Color(1, 0.67, 0.19, 1 - phase))
