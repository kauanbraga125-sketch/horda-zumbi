extends RefCounted
## Animated reactions in the same pencil style as the falling civilians.

const Art = preload("ceu_de_papel_arte.gd")
const RIP_LENGTH := .86
const BITE := .36
const BOAT_LENGTH := 1.64
const TEAR_INK := Color("#587783")

enum Mood { JOY, SAD }

static func torn_chute(canvas: Node2D, age: float, sway: float, variant: int) -> void:
	var split := smoothstep(.005, .16, age) * (1.0 - smoothstep(.45, RIP_LENGTH, age))
	var center := Vector2(sway, -98)
	for side in [-1.0, 1.0]:
		var sign: float = side
		var jagged := PackedVector2Array([Vector2(-2,-26),Vector2(4,-19),Vector2(-2,-14),
			Vector2(4,-8),Vector2(-1,-3),Vector2(3,3)])
		var edge := PackedVector2Array()
		for step in range(10):
			var theta := float(step) * PI / 18.0
			edge.append(Vector2(sign * cos(theta) * 33.0, -sin(theta) * 26.0))
		for i in range(1, jagged.size()):
			var cut := jagged[i]
			cut.x *= split
			edge.append(cut)
		edge.append(Vector2(sign*31, 3))
		var tilt := sign * split * (.40 + sin(age*24.0+sign)*.15)
		var offset := center + Vector2(sign * split * (11.0+sin(age*27.0)*1.8), split * (9.0+sign*5.0))
		var pose := Transform2D(tilt, offset)
		var shell := transformed(edge, pose)
		canvas.draw_colored_polygon(shell, Art.chute_color(variant))
		shell.append(shell[0])
		Art.line(canvas, shell, Art.GRAPHITE, 2.4)
		var seam := transformed(jagged, pose)
		Art.line(canvas, seam, Art.HAZARD, 1.8, split)
		for i in range(5):
			var x := sign * (7 + 4.4 * i)
			var top := -sqrt(1.0 - pow(x/33.0, 2.0)) * 26.0
			Art.line(canvas, transformed(PackedVector2Array([Vector2(x,top+3.7),Vector2(x-sign*2.2,-1.5)]),pose),
				Art.MOSS, 1.1, .57)
		var tip := pose * Vector2(sign*26, 2)
		var hand := Vector2(sign*16, -65)
		Art.line(canvas, PackedVector2Array([tip, tip.lerp(hand, .60) + Vector2(sign*6*split,4), hand]), Art.GRAPHITE, 1.6)
		var loose := pose * Vector2(sign*5, 4)
		Art.line(canvas, PackedVector2Array([loose, loose+Vector2(sign*3,8), loose+Vector2(sign*(6+5*split),17)]),
			Art.GRAPHITE, 1.5, .5+.5*split)
	var repair := smoothstep(.48,.63,age) * (1.0 - smoothstep(.71,RIP_LENGTH,age))
	for i in range(4):
		var at := center + Vector2(sin(i*4.4)*1.5, -20.0+i*6.0)
		Art.line(canvas,PackedVector2Array([at+Vector2(-8,-3),at+Vector2(0,1),at+Vector2(8,-1)]),Art.GOLD,2.2,repair)

static func transformed(points: PackedVector2Array, pose: Transform2D) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points:
		result.append(pose * point)
	return result

static func scraps(canvas: Node2D, origin: Vector2, age: float, direction: float, variant: int) -> void:
	var reveal := smoothstep(0,.06,age)
	var alpha := reveal * (1.0 - smoothstep(.48,.76,age))
	if alpha <= .004:
		return
	for i in range(7):
		var angle := float(i) * 5.31 + variant*.31
		var d := Vector2.from_angle(angle)
		var p := (origin + d*(3.0+i*1.7) + (d*Vector2(71,108)+Vector2(direction*43,-46))*age
			+ Vector2(0,210*age*age))
		var a := Vector2(4+float(i%3), 1).rotated(age*(7+i)+angle)
		var b := a.orthogonal() * (.55+.1*(i%3))
		var edge := PackedVector2Array([p-a,p-b,p+a+b*.12,p+b])
		canvas.draw_colored_polygon(edge,Color(Art.chute_color(variant),alpha))
		edge.append(edge[0])
		Art.line(canvas,edge,Art.GRAPHITE,1.1,alpha)

static func painted_landing(canvas: Node2D, ship: Transform2D, x: float, impact: Vector2, age: float, variant: int) -> void:
	if age >= BOAT_LENGTH:
		return
	var opacity := 1.0 - smoothstep(1.38,BOAT_LENGTH,age)
	var fold := smoothstep(.05,.51,age)
	if fold < .997:
		var pack := impact + Vector2(-16*fold, 82.0*fold)
		canvas.draw_set_transform(pack, -.24*fold, Vector2.ONE)
		Art.paint_chute(canvas, lerpf(.88,.13,fold), 0.0, 1.0-fold, variant, false)
		canvas.draw_set_transform(Vector2.ZERO)
	var settle := smoothstep(0,.062,age) * (1.0-smoothstep(.07,.21,age))
	var jump := smoothstep(.19,.35,age) * (1.0-smoothstep(.39,.60,age))
	var wave := smoothstep(.52,.77,age)
	var feet := ship * Vector2(x, -2.0 - 24.0*jump)
	canvas.draw_set_transform(feet, ship.get_rotation() + sin(age*12.0)*.06*wave,
		Vector2(.95 + .21*settle,.95 - .23*settle + .05*jump))
	expression(canvas, age, variant, Mood.JOY, opacity, settle, wave)
	canvas.draw_set_transform(Vector2.ZERO)
	celebration(canvas, feet-Vector2(0,51), age, opacity)

static func celebration(canvas: Node2D, at: Vector2, age: float, alpha: float) -> void:
	var joy := smoothstep(.17,.31,age) * (1.0 - smoothstep(.71,1.16,age)) * alpha
	if joy <= .006:
		return
	for i in range(5):
		var d := Vector2.from_angle(PI+(i+.7)/5.9*PI)
		var p := at + d * (26 + age*22)
		Art.line(canvas,PackedVector2Array([p-d*5,p+d*5]),Art.GOLD,2.1,joy)
		Art.line(canvas,PackedVector2Array([p-d.orthogonal()*3,p+d.orthogonal()*3]),Art.GOLD,1.5,joy*.84)

static func eaten(canvas: Node2D, origin: Vector2, mouth: Vector2, age: float, variant: int) -> void:
	if age >= BITE + .045:
		return
	var droop := smoothstep(.035,.19,age)
	var gulp := smoothstep(.18,BITE+.04,age)
	var fade := 1.0 - smoothstep(BITE-.049,BITE+.045,age)
	var foot := (origin-Vector2(0,5*droop)).lerp(mouth+Vector2(0,48), gulp)
	var tilt := .058 * sin(33*age+variant) * droop
	canvas.draw_set_transform(foot, tilt, Vector2(1.04-.43*gulp, 1.06-.46*gulp))
	Art.paint_chute(canvas, .88-.43*gulp, 3.0*sin(25*age), .91*fade, variant)
	expression(canvas, age, variant, Mood.SAD, fade, droop, 0.0)
	canvas.draw_set_transform(Vector2.ZERO)

static func expression(canvas: Node2D, age: float, variant: int, mood: int, alpha: float,
		drop: float, wave: float) -> void:
	var happy := mood == Mood.JOY
	var at := Vector2(sin(age*14)*1.7, -55.0 + drop*(2.0 if happy else 5.4))
	var jaw := Vector2(-.5,-42.0) + Vector2(0, drop*5.0)
	var hip := Vector2(-.3, -22.0 + drop*4.0)
	Art.line(canvas, PackedVector2Array([jaw, jaw.lerp(hip,.54)+Vector2(-1.4,0), hip]), Art.GRAPHITE, 3.1, alpha)
	for side in [-1.0, 1.0]:
		var sign: float = side
		var foot := Vector2(sign * (9.8+3.2*drop), -2.0)
		var knee := hip.lerp(foot,.58) + Vector2(sign*(4.0*drop+1.3),-1.3)
		Art.line(canvas,PackedVector2Array([hip,knee,foot,foot+Vector2(sign*6.1,1)]),Art.GRAPHITE,2.45,alpha)
		var shoulder := jaw + Vector2(sign*4.4,8.0)
		var swing := sin(age*26.0+sign*.7) * 5.0
		var hand := Vector2(sign*(22.0+wave*swing), lerpf(-18.0,-60.0,wave))
		if not happy:
			hand = shoulder + Vector2(sign*(16.0-9.0*drop),-18.0+drop*43.0)
		var elbow := shoulder.lerp(hand,.50)+Vector2(sign*(7.0-drop*2),4)
		Art.line(canvas,PackedVector2Array([shoulder,elbow,hand]),Art.GRAPHITE,2.6,alpha)
		if happy and wave > .14:
			var sweep := Vector2(sign*7.3,-3.3)
			Art.line(canvas,PackedVector2Array([hand+sweep,hand+sweep+Vector2(sign*3.0,-6)]),
				Art.GOLD,1.45,alpha*wave*.78)
	var head := PackedVector2Array()
	for i in range(20):
		var theta := TAU*float(i)/20.0
		head.append(at+Vector2.from_angle(theta)*Vector2(14.8,14.4)*(1.0+.043*sin(theta*3.0)))
	canvas.draw_colored_polygon(head,Color(Art.PAPER,alpha))
	head.append(head[0])
	Art.line(canvas,head,Art.GRAPHITE,2.5,alpha)
	if variant % 3 == 1:
		Art.line(canvas,PackedVector2Array([at+Vector2(-13,-9),at+Vector2(-8,-18),at+Vector2(5,-18),
			at+Vector2(12,-12),at+Vector2(16,-12)]),Art.SOFT,2.0,alpha)
	elif variant % 3 == 2:
		Art.line(canvas,PackedVector2Array([at+Vector2(-12,-9),at+Vector2(-17,-3),at+Vector2(-16,4)]),Art.HAZARD,1.9,alpha)
	if happy:
		smiling(canvas, at, age, alpha)
	else:
		crying(canvas, at, age, alpha)

static func smiling(canvas: Node2D, at: Vector2, age: float, alpha: float) -> void:
	var relief := smoothstep(0.04,.15,age)
	for x in [-6.2, 6.2]:
		var p := at + Vector2(x,-3.4)
		Art.line(canvas,PackedVector2Array([p+Vector2(-3.5,0),p+Vector2(0,-2.9),p+Vector2(3.5,0)]),
			Art.GRAPHITE,1.9,alpha)
		canvas.draw_circle(p+Vector2(signf(float(x))*2.8,8),2.54,Color(Art.HAZARD,.38*alpha),true,-1,true)
	var lip := PackedVector2Array([at+Vector2(-7,3),at+Vector2(0,4.7),
		at+Vector2(7,3),at+Vector2(4.6,8.2+relief*2),at+Vector2(-3,8.1+relief*2)])
	canvas.draw_colored_polygon(lip,Color(Art.GRAPHITE,alpha))
	Art.line(canvas,PackedVector2Array([at+Vector2(-4.1,4.4),at+Vector2(1,5.8),at+Vector2(5,4.8)]),
		Art.PAPER,1.24,alpha*.85)

static func crying(canvas: Node2D, at: Vector2, age: float, alpha: float) -> void:
	for side in [-1.0, 1.0]:
		var sign: float = side
		var cheek := at + Vector2(sign * 5.7, -.5)
		var lid := PackedVector2Array([cheek+Vector2(-3.8,-1.6),cheek+Vector2(0,1.6),cheek+Vector2(3.8,-1.9)])
		Art.line(canvas,lid,Art.GRAPHITE,2.02,alpha)
		Art.line(canvas,PackedVector2Array([cheek+Vector2(-sign*2.9,-8),cheek+Vector2(sign*4.6,-4.5)]),
			Art.GRAPHITE,2.0,alpha)
		var time := maxf(0.0,age-.018)
		for i in range(2):
			var drift := maxf(0.0, time-float(i)*.048)
			var drop := cheek+Vector2(sign*(4.5+45*drift+float(i)*2),4+drift*(19+187*drift))
			var liquid := PackedVector2Array([drop+Vector2(-1,-3.9),drop+Vector2(2.2,-.9),
				drop+Vector2(1,2.8),drop+Vector2(-2.6,1.9)])
			canvas.draw_colored_polygon(liquid,Color(TEAR_INK,alpha*(1.0-smoothstep(.17,.36,drift))))
	var lip := at+Vector2(.6,8.9+sin(age*36.0)*.65)
	Art.line(canvas,PackedVector2Array([lip+Vector2(-5.9,1.5),lip+Vector2(-2,-2.8),lip+Vector2(1.3,-2.9),
		lip+Vector2(5.4,1.2)]),Art.GRAPHITE,1.97,alpha)
