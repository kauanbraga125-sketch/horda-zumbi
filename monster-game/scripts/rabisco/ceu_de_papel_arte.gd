extends RefCounted
## Original graphite silhouettes and paper transitions for the sky encounter.

const GRAPHITE := Color("#302825")
const SOFT := Color("#66574e")
const PAPER := Color("#fff8e6")
const FIBRE := Color("#d7b893")
const RIVER := Color("#9aab9d")
const MOSS := Color("#53664d")
const ACID := Color("#c5d47a")
const TEAL := Color("#307463")
const GOLD := Color("#9c611e")
const HAZARD := Color("#924137")

static func line(canvas: Node2D, points: PackedVector2Array, color: Color, width: float, alpha: float = 1.0) -> void:
	if alpha <= .004 or points.size() < 2:
		return
	canvas.draw_polyline(points, Color(color, alpha * .92), width, true)
	var smudge := PackedVector2Array()
	for i in range(points.size()):
		smudge.append(points[i] + Vector2(sin(i * 3.37) * 1.2, .92 + sin(i * 1.79) * .68))
	canvas.draw_polyline(smudge, Color(color, alpha * .28), maxf(.95, width * .51), true)

static func paint_sky(canvas: Node2D, size: Vector2, sky: Texture2D) -> void:
	canvas.draw_rect(Rect2(Vector2(-640, -360), size + Vector2(1280,720)), Color("#f9efdd"))
	canvas.draw_texture_rect(sky, Rect2(0,0,size.x,675), false, Color.WHITE)
	for i in range(7):
		var y := 41.0 + i * 105.0
		canvas.draw_circle(Vector2(17,y), 5.6, Color("#ded0b6"), true, -1, true)
		canvas.draw_arc(Vector2(17,y), 5.6, 0, TAU, 14, Color(SOFT,.29), 1, true)
	line(canvas, PackedVector2Array([Vector2(34,1),Vector2(32,145),Vector2(36,286),Vector2(34,434),
		Vector2(32,571),Vector2(36,size.y)]), HAZARD, 1.0, .25)

static func paint_drifting_paper(canvas: Node2D, t: float) -> void:
	for i in range(12):
		var x := fposmod(i*187.61 + t*(17 + i%5*7), 1370.0) - 54
		var y := 117.0 + fposmod(i*61.13, 422) + sin(t*1.6+i*.8)*9
		var p := Vector2(x,y)
		var fan := sin(t * 4 + i) * 2.4
		line(canvas, PackedVector2Array([p+Vector2(-8,fan),p+Vector2(-2,-3),p+Vector2(7,fan+1)]),
			SOFT, 1.35, .29 if i % 4 == 0 else .17)

static func paint_surface(canvas: Node2D, t: float, y: float) -> void:
	var ridge := PackedVector2Array()
	for i in range(75):
		var x := i * 1280.0 / 74.0
		ridge.append(Vector2(x, y + sin(x*.030+t*3.0)*3.3 + sin(x*.079-t*2.45)*1.6))
	var water := ridge.duplicate()
	water.append_array(PackedVector2Array([Vector2(1280,720),Vector2(0,720)]))
	canvas.draw_colored_polygon(water, Color(RIVER,.56))
	line(canvas,ridge,MOSS,2.8,.84)
	for i in range(115):
		var x := fposmod(i*68.41 - t*(17+i%4*13), 1340.0) - 31
		var depth := 7.0 + fposmod(i*39.2, 119.0)
		var at := Vector2(x, y+depth+sin(i+t*1.9)*2.6)
		var r := 7.0 + fposmod(i*13.3, 28.0)
		line(canvas, PackedVector2Array([at-Vector2(r,1),at,at+Vector2(r+8,-4)]),
			PAPER if i%4 == 0 else MOSS, 1.25, .19 + depth*.002)

static func boat_pose(x: float, t: float, deck: float) -> Transform2D:
	return Transform2D(sin(t*4.3)*.033, Vector2(x, deck + sin(t*4.0)*2.1))

static func paint_rescue_boat(canvas: Node2D, x: float, t: float, deck: float) -> void:
	canvas.draw_set_transform_matrix(boat_pose(x,t,deck))
	var body := PackedVector2Array([Vector2(-83,1),Vector2(-57,19),Vector2(-37,29),Vector2(37,30),
		Vector2(60,17),Vector2(83,1),Vector2(37,4),Vector2(-33,4)])
	canvas.draw_colored_polygon(body,Color("#e0c8a7"))
	body.append(body[0])
	line(canvas,body,GRAPHITE,2.7)
	for i in range(10):
		var at := Vector2(-52+i*10,9+(i%2)*2)
		line(canvas,PackedVector2Array([at,at+Vector2(9,13)]),SOFT,1.2,.57)
	line(canvas,PackedVector2Array([Vector2(-39,2),Vector2(-35,-23),Vector2(-11,-29),Vector2(4,-21),Vector2(12,2)]),GRAPHITE,2.65)
	line(canvas,PackedVector2Array([Vector2(-19,-28),Vector2(-20,-49),Vector2(6,-40),Vector2(-20,-34)]),HAZARD,2.3)
	canvas.draw_circle(Vector2(-17,-14), 5.5, Color(GOLD,.71+.21*sin(t*6.5)), true, -1, true)
	canvas.draw_set_transform(Vector2.ZERO)

static func paint_horde(canvas: Node2D, x: float, t: float, surface: float, bite_age: float, bite_x: float) -> void:
	var rise := smoothstep(0,.165,bite_age) * (1.0-smoothstep(.31,.44,bite_age))
	var where := lerpf(x, bite_x, .61 * rise)
	for i in range(5):
		var w := 52 + i * 20
		var p := Vector2(where,surface+6+i*7.5+sin(t*4.2+i)*3)
		line(canvas,PackedVector2Array([p-Vector2(w,3),p-Vector2(w*.43,8),p+Vector2(15,-3),p+Vector2(w,3)]),
			MOSS,1.6,.37-i*.045)
	canvas.draw_set_transform(Vector2(where,surface))
	var back := PackedVector2Array([Vector2(-120,21),Vector2(-91,0),Vector2(-67,-11),Vector2(-52,-8),
		Vector2(-26,-21),Vector2(8,-17),Vector2(23,-23),Vector2(56,-14),Vector2(103,5),Vector2(120,24),
		Vector2(72,42),Vector2(-73,42)])
	canvas.draw_colored_polygon(back,Color("#414b3b"))
	line(canvas,back,MOSS,2.5,.86)
	for i in range(21):
		var p := Vector2(-87+i*8,21+sin(t*4.7+i*1.6)*4)
		line(canvas,PackedVector2Array([p,p+Vector2(12,13)]),GRAPHITE,1.18,.62)
	for i in range(7):
		var p := Vector2((i-3)*22, -12 + 12 * absf(i-3)/3 + sin(t*3.8+i)*2.4 - rise*23)
		var blink := 1.0 - .9*smoothstep(.93,.999,sin(t*2+i*1.4))
		var eye := PackedVector2Array([p+Vector2(-8,0),p+Vector2(-1,-4*blink),
			p+Vector2(7,-1*blink),p+Vector2(3,4*blink),p+Vector2(-4,3*blink)])
		canvas.draw_colored_polygon(eye,ACID)
		line(canvas,PackedVector2Array([p+Vector2(1,-3*blink),p+Vector2(1,3*blink)]),GRAPHITE,1.7)
	if rise >= .03:
		paint_mouth(canvas,rise)
	canvas.draw_set_transform(Vector2.ZERO)

static func paint_mouth(canvas: Node2D, open: float) -> void:
	var lip := -20 - 47*open
	var chamber := PackedVector2Array([Vector2(-81,14),Vector2(-62,lip+20),Vector2(-31,lip+3),
		Vector2(0,lip-3),Vector2(35,lip+5),Vector2(63,lip+22),Vector2(80,12),
		Vector2(41,26),Vector2(0,29),Vector2(-41,26)])
	canvas.draw_colored_polygon(chamber,GRAPHITE)
	chamber.append(chamber[0])
	line(canvas,chamber,MOSS,3)
	for i in range(9):
		var x := (i - 4.0) * 13
		var upper := lip + absf(i-4)*3.1 + 8
		var length := 6 + 9*open + (i%3)*2.4
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x-4,upper),Vector2(x+5,upper-1),
			Vector2(x+1,upper+length)]),PAPER)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x-5,19),Vector2(x+5,20),
			Vector2(x+2,19-length*.92)]),Color(PAPER,.91))

static func paint_current(canvas: Node2D, route: PackedVector2Array, t: float, opacity: float) -> void:
	if route.size() < 2:
		return
	canvas.draw_polyline(route,Color(TEAL,.095*opacity),58,true)
	var shimmer := fposmod(t*3.4,1.0)
	for i in range(1,route.size()):
		var a := route[i-1]
		var d := (route[i]-a).normalized()
		var v := d.orthogonal()
		var p := a.lerp(route[i],shimmer)
		line(canvas,PackedVector2Array([a+v*sin(i+t*3)*3,a.lerp(route[i],.54)+v*2,route[i]]),TEAL,2.55,opacity)
		if i % 4 == 0 or i == route.size()-1:
			line(canvas,PackedVector2Array([p-d*15+v*8,p,p-d*15-v*8]),TEAL,2.7,opacity)

static func paint_split(canvas: Node2D, at: Vector2, amount: float) -> void:
	if amount < .009:
		return
	var w := 16 + 39*amount
	var edge := PackedVector2Array([at+Vector2(-w,0),at+Vector2(-w*.58,-8*amount),at+Vector2(-3,-5*amount),
		at+Vector2(9,-13*amount),at+Vector2(w,0),at+Vector2(w*.65,8*amount),at+Vector2(0,15*amount),
		at+Vector2(-w*.67,9*amount)])
	canvas.draw_colored_polygon(edge,Color(GRAPHITE,amount*.90))
	edge.append(edge[0])
	line(canvas,edge,FIBRE,3.5,amount)
	line(canvas,PackedVector2Array([at+Vector2(-w,-2),at+Vector2(-w-7,9),at+Vector2(-w-19,8)]),SOFT,1.4,amount)

static func paint_person(canvas: Node2D, t: float, variant: int, airborne: float, alpha: float) -> void:
	var center := Vector2(1,-55) + Vector2(2.2*sin(t),2.8*sin(t*.93+variant))
	var head := PackedVector2Array()
	for i in range(15):
		var theta := TAU*i/14.0
		head.append(center + Vector2.from_angle(theta)*Vector2(13,14)*(1.0+.047*sin(theta*3)))
	var paint := head.duplicate()
	paint.remove_at(paint.size()-1)
	canvas.draw_colored_polygon(paint,Color(PAPER,alpha*.9))
	line(canvas,head,GRAPHITE,2.55,alpha)
	canvas.draw_circle(center+Vector2(4,-3),1.8,Color(GRAPHITE,alpha),true,-1,true)
	canvas.draw_circle(center+Vector2(9,3),2.1,Color(GRAPHITE,alpha),true,-1,true)
	var middle := Vector2(-1,-22)+Vector2(2*sin(t),0)
	var neck := center+Vector2(0,14)
	line(canvas,PackedVector2Array([neck,neck.lerp(middle,.56)+Vector2(-2,1),middle]),GRAPHITE,3.1,alpha)
	for side in [-1.0,1.0]:
		var cycle: float = t + (PI if side < 0.0 else 0.0)
		var toe := Vector2(side*10+sin(cycle)*6,-4+cos(cycle)*4)
		line(canvas,PackedVector2Array([middle,middle.lerp(toe,.56)+Vector2(4,3),toe,toe+Vector2(6,2)]),
			GRAPHITE,2.4,alpha)
		var shoulder := neck+Vector2(side*5,8)
		var hand := shoulder+Vector2(side*lerpf(11,20,airborne),lerpf(9,-19,airborne))
		line(canvas,PackedVector2Array([shoulder,shoulder.lerp(hand,.48)+Vector2(-side*4,8),hand]),
			GRAPHITE,2.38,alpha)
	if variant % 3 == 1:
		line(canvas,PackedVector2Array([center+Vector2(-14,-10),center+Vector2(-8,-18),center+Vector2(5,-18),
			center+Vector2(11,-12),center+Vector2(17,-12)]),SOFT,2.05,alpha)
	elif variant % 3 == 2:
		line(canvas,PackedVector2Array([center+Vector2(-13,-10),center+Vector2(-18,-4),center+Vector2(-17,4)]),HAZARD,1.9,alpha)

static func chute_color(variant: int) -> Color:
	return Color("#e6b9a3") if variant % 3 == 1 else Color("#c8d2a9")

static func paint_chute(canvas: Node2D, open: float, sway: float, alpha: float, variant: int, tether: bool = true) -> void:
	var center := Vector2(sway,-98)
	var edge := PackedVector2Array()
	for i in range(19):
		var theta := PI*i/18.0
		var offset := Vector2(-cos(theta)*33*open,-sin(theta)*(12+14*open))
		edge.append(center+offset)
	var canopy := edge.duplicate()
	for i in range(5,-1,-1):
		var x := lerpf(-32*open,32*open,i/5.0)
		canopy.append(center+Vector2(x,3.1-absf(sin(i*2.0))*2.9))
	canvas.draw_colored_polygon(canopy,Color(chute_color(variant),alpha))
	canopy.append(canopy[0])
	line(canvas,canopy,GRAPHITE,2.35,alpha)
	for i in range(8):
		var x := (-23+i*6.6)*open
		var upper := -sqrt(maxf(0,1.0-pow(x/(33*open),2))) * (12+14*open)
		line(canvas,PackedVector2Array([center+Vector2(x,upper+4),center+Vector2(x-2,-3)]),MOSS,1.0,alpha*.57)
	if not tether:
		return
	for i in range(4):
		var x := (-25+17*i)*open
		var end := Vector2(-16 if i < 2 else 17,-65)
		line(canvas,PackedVector2Array([center+Vector2(x,1),center+Vector2(x*.75,15),end]),GRAPHITE,1.47,alpha)

static func paint_fallen_chute(canvas: Node2D, foot: Vector2, age: float, id: int, eaten: bool) -> void:
	var alpha := 1.0-smoothstep(.91,1.7,age)
	if alpha <= .006:
		return
	var water := age/.44
	if water < 1.0:
		for i in range(9):
			var d := Vector2.from_angle(PI+(i*.71+id*.2)*.58)
			var p := foot + d*water*(53.0 if eaten else 37.0) + Vector2((i-4)*2.3,14*water*water)
			line(canvas,PackedVector2Array([p,p+d*(4+i%3*2)]),MOSS,1.8,(1-water)*alpha)
	var at := foot + Vector2((10 if id%2 == 0 else -13)*age,-13*(1-smoothstep(0,.6,age)))
	var fabric := PackedVector2Array([at+Vector2(-20,4),at+Vector2(-14,-6),at+Vector2(-2,-8),
		at+Vector2(9,-6),at+Vector2(20,2)])
	canvas.draw_colored_polygon(fabric,Color(PAPER,alpha*.85))
	fabric.append(fabric[0])
	line(canvas,fabric,MOSS,1.9,alpha)

static func paint_obstacle(canvas: Node2D, at: Vector2, kind: int, age: float, direction: float) -> void:
	if kind == 0:
		var lift := sin(age*25.0)*22
		canvas.draw_set_transform(at, sin(age*6)*.075, Vector2(direction,1))
		var wings := PackedVector2Array([Vector2(-33,-9+lift),Vector2(-23,-13+lift*.7),Vector2(-8,-4),
			Vector2(-3,-13),Vector2(0,-7),Vector2(5,-14),Vector2(9,-6),Vector2(22,-14+lift*.7),
			Vector2(34,-11+lift),Vector2(28,13+lift*.56),Vector2(17,7),Vector2(8,18),Vector2(0,12),
			Vector2(-7,17),Vector2(-15,7),Vector2(-26,13+lift*.56)])
		canvas.draw_colored_polygon(wings,Color("#5a3a38"))
		wings.append(wings[0])
		line(canvas,wings,GRAPHITE,2.05)
		canvas.draw_circle(Vector2(2,-3),2.1,Color("#f2cf93"),true,-1,true)
		line(canvas,PackedVector2Array([Vector2(-49,2),Vector2(-66,5),Vector2(-81,7)]),HAZARD,1.3,.66)
		canvas.draw_set_transform(Vector2.ZERO)
	else:
		var cloud := PackedVector2Array()
		for i in range(28):
			var a := float(i)*TAU/28
			var r := 1.0 + .12 * sin(a*5+age*2.6)
			cloud.append(at + Vector2.from_angle(a)*Vector2(75,30)*r)
		canvas.draw_colored_polygon(cloud,Color("#baa293"))
		cloud.append(cloud[0])
		line(canvas,cloud,HAZARD,1.95,.89)
		for i in range(10):
			var p := at+Vector2(-50+i*11,10+sin(i+age*6)*6)
			var tail := Vector2(direction*(9+i%4),11+i%3*5)
			line(canvas,PackedVector2Array([p,p+tail]),SOFT,1.35,.41)
		line(canvas,PackedVector2Array([at+Vector2(-14,-2),at+Vector2(-3,-8),at+Vector2(7,-2)]),GRAPHITE,1.75)
		line(canvas,PackedVector2Array([at+Vector2(19,5),at+Vector2(36,6),at+Vector2(30,14),at+Vector2(48,13)]),HAZARD,2.3)

static func paint_hourglass(canvas: Node2D, at: Vector2, age: float, left: float, title: Font) -> void:
	var alpha := smoothstep(0,.14,age) * (.68 + .32*smoothstep(0,.59,left))
	canvas.draw_circle(at,32,Color(PAPER,alpha*.78),true,-1,true)
	canvas.draw_arc(at,32,0,TAU,39,Color(GOLD,alpha*.62),1.85,true)
	for side in [-1.0,1.0]:
		var flap := 9 * sin(age * 17.1)
		var feather := PackedVector2Array([at+Vector2(side*18,-8),at+Vector2(side*34,-14+flap),
			at+Vector2(side*46,-7+flap),at+Vector2(side*33,4),at+Vector2(side*22,2)])
		canvas.draw_colored_polygon(feather,Color(PAPER,alpha))
		line(canvas,feather,GOLD,1.7,alpha)
	var shape := PackedVector2Array([at+Vector2(-13,-18),at+Vector2(13,-18),at+Vector2(9,-7),
		at+Vector2(2,0),at+Vector2(10,9),at+Vector2(13,18),at+Vector2(-13,18),at+Vector2(-11,9),
		at+Vector2(-2,1),at+Vector2(-9,-7),at+Vector2(-13,-18)])
	line(canvas,shape,GRAPHITE,2.5,alpha)
	canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(-9,14),at+Vector2(9,14),at+Vector2(1,6)]),Color(GOLD,alpha))
	canvas.draw_circle(at+Vector2(0,fposmod(age*15,11)-5),1.65,Color(GOLD,alpha),true,-1,true)
	centered(canvas,title,at+Vector2(0,53),"+3 s",20,Color(GOLD,alpha))

static func paint_added_time(canvas: Node2D, font: Font, at: Vector2, age: float) -> void:
	var fade := 1.0-smoothstep(.52,1.15,age)
	var p := at-Vector2(0,age*61.0)
	centered(canvas,font,p,"+3 s",maxi(22,roundi(34-8*age)),Color(GOLD,fade))
	for i in range(6):
		var d := Vector2.from_angle(i*TAU/6.0+age)
		line(canvas,PackedVector2Array([at+d*age*40,at+d*(8+age*45)]),GOLD,1.45,fade*.8)

static func paint_impact(canvas: Node2D, at: Vector2, amount: float) -> void:
	for i in range(6):
		var d := Vector2.from_angle(i*TAU/6.0)
		var from := at+d*(13+amount*25)
		line(canvas,PackedVector2Array([from,from+d*(12-amount*6)]),HAZARD,2.7,1.0-amount)

static func paint_hud(canvas: Node2D, title: Font, body: Font, caught: int, offered: int, left: float,
		duration: float, hint: bool, elapsed: float) -> void:
	canvas.draw_rect(Rect2(49,22,243,56),Color(PAPER,.93))
	line(canvas,PackedVector2Array([Vector2(49,76),Vector2(147,77),Vector2(206,74),Vector2(292,77)]),GRAPHITE,1.7,.57)
	canvas.draw_string(title,Vector2(63,57),"CÉU DE PAPEL",HORIZONTAL_ALIGNMENT_LEFT,-1,31,GRAPHITE)
	canvas.draw_rect(Rect2(534,22,212,56),Color(PAPER,.91))
	line(canvas,PackedVector2Array([Vector2(548,65),Vector2(722,64)]),SOFT,3,.40)
	var ratio := clampf(left/duration,0,1)
	if ratio > .003:
		line(canvas,PackedVector2Array([Vector2(548,65),Vector2(548 + 174*ratio,64)]),
			HAZARD if left < 2.5 else MOSS,3.8)
	centered(canvas,title,Vector2(636,53),"%d s" % ceili(maxf(0,left)),23,GRAPHITE)
	canvas.draw_rect(Rect2(1058,22,179,56),Color(PAPER,.93))
	canvas.draw_string(title,Vector2(1073,45),"CAPTURAS",HORIZONTAL_ALIGNMENT_LEFT,-1,16,SOFT)
	canvas.draw_string(title,Vector2(1073,69),"%d / %d" % [caught,offered],HORIZONTAL_ALIGNMENT_LEFT,-1,24,GRAPHITE)
	if hint:
		var alpha := 1.0-smoothstep(3.35,4.4,elapsed)
		canvas.draw_rect(Rect2(402,630,476,38),Color(PAPER,.94*alpha))
		centered(canvas,body,Vector2(640,655),"Arraste e solte para guiar a queda",19,Color(GRAPHITE,alpha))

static func centered(canvas: Node2D, font: Font, at: Vector2, word: String, size: int, color: Color) -> void:
	var width := font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	canvas.draw_string(font,at - Vector2(width*.5,0),word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

static func paint_page_turn(canvas: Node2D, size: Vector2, origin: Vector2, time: float, close: bool) -> void:
	var t := 1.0-time if close else time
	var extent := smoothstep(0,.36,t)*(1.0-smoothstep(.53,1.0,t))
	if extent < .004:
		return
	var from := clampf(origin.x,147,1138)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in range(35):
		var y := (float(i)/34)*(size.y+110)-54
		var edge := (sin(i*11.1)*18.0+sin(i*.79)*12.0)*extent
		left.append(Vector2(lerpf(from-3,-77,extent)+edge,y))
		right.append(Vector2(lerpf(from+3,size.x+77,extent)-edge,y))
	var page := left.duplicate()
	for i in range(right.size()-1,-1,-1):
		page.append(right[i])
	canvas.draw_colored_polygon(page,PAPER)
	for i in range(10):
		var k := 2+i*3
		var a := left[k].lerp(right[k],.12 + (i%4)*.23)
		line(canvas,PackedVector2Array([a,a+Vector2(-8,22)*extent]),FIBRE,2.3,.57)
	line(canvas,left,FIBRE,8.2,.93)
	line(canvas,right,FIBRE,8.2,.93)
