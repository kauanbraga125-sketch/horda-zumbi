extends RefCounted
## Shield bonuses share one membrane around the visible horde.

const SPRITE: Texture2D = preload("res://assets/art/escudo_horda.png")
const OPEN_SECONDS := .35
const BURST_SECONDS := .52
const ICE := Color("#bdfaff")
const BLUE := Color("#6eb8ff")
const GROUND_UV := .886

var charges := 0
var age := 0.0
var hit_age := 10.0
var burst_age := 10.0
var previous_run_time := -1.0
var dome := Rect2()
var broken := Rect2()
var impact := Vector2.ZERO
var burst_impact := Vector2.ZERO
var openings := 0
var breaks := 0


func reset() -> void:
	charges = 0
	age = 0.0
	hit_age = 10.0
	burst_age = 10.0
	previous_run_time = -1.0
	dome = Rect2()
	broken = Rect2()
	openings = 0
	breaks = 0


func note_impact(point: Vector2, remaining: int) -> void:
	if remaining < charges and dome.has_area():
		impact = point


func update(run, dt: float) -> void:
	if float(run.elapsed) < previous_run_time:
		reset()
	previous_run_time = float(run.elapsed)
	hit_age += dt
	burst_age += dt
	if burst_age < BURST_SECONDS:
		var drift := Vector2(-float(run.speed) * dt * .63, 0)
		broken.position += drift
		burst_impact += drift
	var available: int = int(run.shields)
	if available < charges and dome.has_area():
		hit_age = 0.0
		if available <= 0:
			broken = dome
			burst_age = 0.0
			burst_impact = impact
			breaks += 1
	charges = available

	var target := horde_rect(run) if available > 0 else Rect2()
	if not target.has_area():
		dome = Rect2()
		age = 0.0
		return
	if not dome.has_area():
		dome = target
		age = 0.0
		openings += 1
	else:
		var weight := 1.0 - exp(-dt * 16.0)
		var left := minf(lerpf(dome.position.x,target.position.x,weight),target.position.x + 8.0)
		var right := maxf(lerpf(dome.end.x,target.end.x,weight),target.end.x - 8.0)
		var top := minf(lerpf(dome.position.y,target.position.y,weight),target.position.y + 5.0)
		var bottom := maxf(lerpf(dome.end.y,target.end.y,weight),target.end.y - 4.0)
		dome = Rect2(Vector2(left,top),Vector2(right-left,bottom-top))
		age += dt


func horde_rect(run) -> Rect2:
	if run.sewer.active or run.space.active or run.sky.active or run.dead:
		return Rect2()
	var first := Vector2(INF, INF)
	var last := Vector2(-INF, -INF)
	var tall: bool = run.perk_kind == 2 and run.perk_left > 0 and int(run.power_levels.get("mask_size",0)) > 0
	var height := 157.0 if tall else 112.0
	for index in run.members.size():
		var member: Dictionary = run.members[index]
		if bool(member.falling):
			continue
		if member.get("agourinho_hidden",false):
			return Rect2()
		var foot := Vector2(run.member_x(index),float(member.y)-float(run.member_depth(index)))
		first = first.min(foot - Vector2(45.0,height))
		last = last.max(foot + Vector2(51.0, 5.0))
	if not first.is_finite():
		return Rect2()
	var shell_height := (last.y - first.y) * 1.62 + 42.0
	var bottom := last.y + 4.0
	return Rect2(first.x-73.0,bottom-GROUND_UV*shell_height,last.x-first.x+146.0,shell_height)


func paint(canvas: Node2D) -> void:
	if dome.has_area():
		var growth := smoothstep(0.0,OPEN_SECONDS,age)
		var floor_y := dome.position.y + GROUND_UV * dome.size.y
		var shape := dome
		shape.size.y *= lerpf(.05,1.0,growth)
		shape.position.y = floor_y - GROUND_UV * shape.size.y
		var shock := 1.0 - smoothstep(0.0,.25,hit_age)
		var shimmer := .86 + .040 * sin(age * 4.7) + .12 * shock
		canvas.draw_texture_rect(SPRITE,shape,false,Color(1.0,1.0,1.0,shimmer * smoothstep(0.0,.13,age)))
		if age < .52:
			var opening := 1.0 - smoothstep(.11,.52,age)
			var rim := PackedVector2Array()
			for i in range(33):
				var u := float(i) / 32.0
				var curve := Vector2(cos(u*TAU) * dome.size.x * (.17+.28*growth), sin(u*TAU) * (4.0+growth*3.0))
				rim.append(Vector2(dome.get_center().x,floor_y) + curve)
			canvas.draw_polyline(rim,Color(ICE,opening*.67),2.2,true)
		if age > .19:
			var u := fposmod((age-.19) * .69,1.0)
			var twinkle := sin(PI*u) * (.62+.16*sin(age*15.0))
			sparkle(canvas,crest(shape,.09+.82*u),8.0+3.0*sin(u*PI),twinkle)
			sparkle(canvas,crest(shape,.17+.66*fposmod(u+.46,1.0)),4.8,.57*twinkle)
		if hit_age < .27:
			cracks(canvas,dome,impact,hit_age,.27)

	if burst_age < BURST_SECONDS and broken.has_area():
		paint_break(canvas)


static func crest(shape: Rect2,fraction: float) -> Vector2:
	var crown := .89 - .695 * pow(maxf(0.0,sin(PI*fraction)),.67)
	return shape.position + shape.size * Vector2(fraction,crown)


static func sparkle(canvas: Node2D, point: Vector2, size: float, opacity: float) -> void:
	var vertices := PackedVector2Array([point+Vector2(-size,0),point+Vector2(-size*.19,-size*.17),
		point+Vector2(0,-size*.78),point+Vector2(size*.16,-size*.18),point+Vector2(size,0),
		point+Vector2(size*.16,size*.17),point+Vector2(0,size*.66),point+Vector2(-size*.19,size*.16)])
	canvas.draw_colored_polygon(vertices,Color(ICE,clampf(opacity,0.0,1.0)))


static func cracks(canvas: Node2D, box: Rect2, point: Vector2, time: float, duration: float) -> void:
	var progress := clampf(time/duration,0.0,1.0)
	var side := 1.0 if point.x >= box.get_center().x else -1.0
	var start := crest(box,.81 if side > 0.0 else .19) + Vector2(side*5.0,12.0)
	var reach := minf(box.size.x*.20,87.0)*smoothstep(0.0,.28,progress)
	var alpha := (1.0-smoothstep(.20,1.0,progress))*.86
	for i in range(3):
		var tip := start + Vector2(-side*reach*(.76+i*.13),(-28.0+i*25.0)*smoothstep(0.0,.57,progress))
		var notch := start.lerp(tip,.48)+Vector2(-side*4.0,(-6.0+i*5.0)*sin(progress*PI))
		canvas.draw_polyline(PackedVector2Array([start,notch,tip]),Color(ICE,alpha),1.7,true)
	sparkle(canvas,start,10.0+progress*7.0,alpha)


func paint_break(canvas: Node2D) -> void:
	var p := clampf(burst_age/BURST_SECONDS,0.0,1.0)
	var opacity := (1.0 - smoothstep(.13,1.0,p))*.88
	if p < .24:
		canvas.draw_texture_rect(SPRITE,broken,false,Color(1.0,1.0,1.0,(1.0-p/.24)*.78))
	cracks(canvas,broken,burst_impact,burst_age,.27)
	for i in range(22):
		var u := (float(i)+.6)/22.2
		var base := crest(broken,u)
		var away := (base-(broken.position+broken.size*Vector2(.5,.80))).normalized()
		var angle := (float(i%5)-2.0)*.33 + p*(3.1 if i%2==0 else -2.7)
		var drift := away * (30.0+float(i%6)*8.0)*p + Vector2(0.0,39.0*p*p)
		var point := base+drift
		var size := (3.8+float(i%5)*1.52)*(1.0-.42*p)
		var a := point+Vector2(-size*.9,-size*.52).rotated(angle)
		var b := point+Vector2(size*.9,-size*.39).rotated(angle)
		var c := point+Vector2(size*.18,size).rotated(angle)
		canvas.draw_colored_polygon(PackedVector2Array([a,b,c]),Color(BLUE,opacity*.57))
		canvas.draw_line(a,b,Color(ICE,opacity),1.35,true)
		if i%5==0:
			sparkle(canvas,point,4.0+size*.3,opacity*.74)
