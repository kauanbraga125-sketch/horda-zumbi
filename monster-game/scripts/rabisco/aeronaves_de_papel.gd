extends RefCounted
## Moving paper aircraft with a shared hatch position for physics and art.

const Art = preload("ceu_de_papel_arte.gd")
const PITCH := Color("#372d2b")
const RED := Color("#965952")
const CLOTH := Color("#e0d1b3")
const RIVET := Color("#ad9375")
const JUMP_SPACING := .44
const CARGO_DOOR := Vector2(-32, 9)
const ROTOR_DOOR := Vector2(-6, 10)

enum Kind { PLANE, HELICOPTER }

static func chute_exit(flight: Dictionary, time: float) -> Vector2:
	var since := time - float(flight.jump)
	var approach := maxf(.15, float(flight.jump) - float(flight.appear))
	var direction := float(flight.direction)
	var speed := float(flight.speed)
	var end := float(flight.x)
	var linear := end + direction * speed * since
	var entry := -151.0 if direction > 0.0 else 1431.0
	var ease := 1.0 - smoothstep(0.0, 1.0, (since + approach) / approach)
	var x := linear + (entry - end + direction * speed * approach) * ease
	x += direction * 122.0 * pow(maxf(0.0, since - JUMP_SPACING - .14), 2.0)
	var bob := sin((time - float(flight.appear)) * 5.7 + float(flight.id) * .8) * 4.0
	var y := float(flight.y) + bob - 19.0 * smoothstep(.62, 1.42, since)
	return Vector2(x, y)

static func incoming(flight: Dictionary, time: float) -> bool:
	return time >= float(flight.appear) and time < float(flight.jump) + 2.45

static func draw(canvas: Node2D, flight: Dictionary, time: float) -> void:
	if not incoming(flight, time):
		return
	var exit := chute_exit(flight, time)
	if exit.x < -164.0 or exit.x > 1444.0:
		return
	var age := time - float(flight.jump)
	var helicopter := int(flight.kind) == Kind.HELICOPTER
	var direction := float(flight.direction)
	var tilting := (sin(time * 5.9 + float(flight.id)) * .047 - .12 * smoothstep(.52, 1.7, age)) * direction
	var door := ROTOR_DOOR if helicopter else CARGO_DOOR
	var offset := Vector2(door.x * direction, door.y).rotated(tilting)
	canvas.draw_set_transform(exit - offset, tilting, Vector2(direction, 1.0))
	if helicopter:
		draw_helicopter(canvas, time)
	else:
		draw_plane(canvas, time)
	draw_hatch(canvas, door, age)
	canvas.draw_set_transform(Vector2.ZERO)

static func body(canvas: Node2D, points: Array, paint: Color, ink: Color = PITCH, width: float = 2.2) -> void:
	var outline := PackedVector2Array(points)
	canvas.draw_colored_polygon(outline, paint)
	outline.append(outline[0])
	Art.line(canvas, outline, ink, width)

static func draw_plane(canvas: Node2D, time: float) -> void:
	body(canvas, [Vector2(-90,2),Vector2(-117,-23),Vector2(-122,-40),Vector2(-103,-35),
		Vector2(-72,-15),Vector2(-59,-9),Vector2(49,-17),Vector2(81,-12),Vector2(91,-3),
		Vector2(93,12),Vector2(80,25),Vector2(51,28),Vector2(-49,20),Vector2(-77,12)],
		CLOTH)
	Art.line(canvas, PackedVector2Array([Vector2(-76,7),Vector2(-28,14),Vector2(15,15),Vector2(64,21),Vector2(86,14)]),
		RED, 2.2, .74)
	body(canvas,[Vector2(41,-13),Vector2(72,-10),Vector2(83,-2),Vector2(53,1)],Color("#838c76"))
	Art.line(canvas,PackedVector2Array([Vector2(65,-10),Vector2(69,0)]),PITCH,1.5)
	for i in range(3):
		var p := Vector2(-62 + i * 32.0,-3.0)
		canvas.draw_circle(p, 4.5, RIVET, true, -1, true)
		canvas.draw_arc(p, 4.7, 0.0, TAU, 15, PITCH, 1.3, true)
	body(canvas,[Vector2(25,9),Vector2(-11,35),Vector2(-61,38),Vector2(-57,31),Vector2(-31,14),Vector2(11,8)],
		Color("#bda88a"))
	for i in range(8):
		var p := Vector2(-47 + i * 7.8,31-i*1.5)
		Art.line(canvas,PackedVector2Array([p,p+Vector2(7,-5)]),PITCH,1.1,.66)
	Art.line(canvas,PackedVector2Array([Vector2(89,8),Vector2(106,8)]),PITCH,3.7)
	var rotor := Vector2(105,8)
	var blade := Vector2(cos(time*35.6)*9.0, sin(time*35.6)*27.0)
	Art.line(canvas,PackedVector2Array([rotor-blade,rotor,rotor+blade]),RED,3.1)
	canvas.draw_arc(rotor, 26, -1.24, 1.26, 18, Color(RED,.32),1.5,true)
	canvas.draw_circle(rotor,3.2,PITCH,true,-1,true)
	draw_stitches(canvas,Vector2(-96,-19),.74)
	draw_sigil(canvas,Vector2(32,8))

static func draw_helicopter(canvas: Node2D, time: float) -> void:
	body(canvas,[Vector2(-115,-16),Vector2(-104,-25),Vector2(-82,-9),Vector2(-33,-5),
		Vector2(-16,-15),Vector2(23,-21),Vector2(56,-12),Vector2(72,6),
		Vector2(67,22),Vector2(51,29),Vector2(6,28),Vector2(-20,21),Vector2(-37,8),Vector2(-96,1)],
		Color("#c7cdb0"))
	body(canvas,[Vector2(17,-17),Vector2(51,-10),Vector2(64,4),Vector2(64,13),Vector2(30,13)],
		Color("#838e7b"))
	Art.line(canvas,PackedVector2Array([Vector2(43,-11),Vector2(51,13)]),PITCH,1.4)
	Art.line(canvas,PackedVector2Array([Vector2(14,-17),Vector2(12,-31),Vector2(23,-34)]),PITCH,2.35)
	var f := time*43.0
	var length := .46 + .54 * absf(cos(f))
	var tip := Vector2(76.0*length, sin(f)*4.0)
	var hub := Vector2(21,-34)
	Art.line(canvas,PackedVector2Array([hub-tip,hub,hub+tip]),PITCH,3.5)
	Art.line(canvas,PackedVector2Array([hub+tip*.80,hub+tip]),RED,3.0)
	Art.line(canvas,PackedVector2Array([hub-tip*.79,hub-tip]),RED,3.0)
	canvas.draw_line(hub-Vector2(72,4),hub+Vector2(75,-2),Color(PITCH,.26),1.4,true)
	var tail := Vector2(-107,-11)
	var blade := Vector2.from_angle(time*39.5)*12.0
	Art.line(canvas,PackedVector2Array([tail-blade,tail+blade]),RED,2.3)
	canvas.draw_circle(tail,2.5,PITCH,true,-1,true)
	Art.line(canvas,PackedVector2Array([Vector2(38,27),Vector2(43,41),Vector2(58,37),Vector2(68,34)]),PITCH,2.2)
	Art.line(canvas,PackedVector2Array([Vector2(-5,28),Vector2(-9,42),Vector2(14,44),Vector2(43,41)]),PITCH,2.2)
	draw_stitches(canvas,Vector2(-57,0),.54)
	draw_sigil(canvas,Vector2(-23,9))

static func draw_stitches(canvas: Node2D, from: Vector2, rise: float) -> void:
	Art.line(canvas,PackedVector2Array([from,from+Vector2(9,-13*rise),from+Vector2(17,-4*rise)]),RED,1.5,.83)
	for i in range(4):
		var p := from+Vector2(i*4.1, -i*2.3*rise)
		Art.line(canvas,PackedVector2Array([p+Vector2(-3,-3),p+Vector2(2,2)]),PITCH,1.43,.78)

static func draw_sigil(canvas: Node2D, p: Vector2) -> void:
	Art.line(canvas,PackedVector2Array([p+Vector2(-8,1),p+Vector2(-1,-4),p+Vector2(7,0),p+Vector2(1,4),
		p+Vector2(-8,1)]),RED,1.3)
	canvas.draw_circle(p,1.55,PITCH,true,-1,true)

static func draw_hatch(canvas: Node2D, center: Vector2, time: float) -> void:
	var open := smoothstep(-.32,-.035,time) * (1.0-smoothstep(JUMP_SPACING+.04,JUMP_SPACING+.33,time))
	var frame := [center+Vector2(-15,-10),center+Vector2(13,-11),
		center+Vector2(15,11),center+Vector2(-15,11)]
	body(canvas,frame,CLOTH.lerp(PITCH,open*.91),PITCH,1.8)
	if open > .035:
		var flap := -15.0 - open*13.0
		var start := center+Vector2(-15.0,-10)
		body(canvas,[start,center+Vector2(flap,-11.0-4.0*open),
			center+Vector2(flap-1,9.0+4.0*open),center+Vector2(-15,11)],CLOTH,PITCH,1.5)
	Art.line(canvas,PackedVector2Array([center+Vector2(10,-3),center+Vector2(12,2)]),RIVET,1.4)
	if open > .65 and (time < -.017 or (time >= .20 and time < JUMP_SPACING-.02)):
		canvas.draw_circle(center-Vector2(1,0),7.2,Art.PAPER,true,-1,true)
		canvas.draw_circle(center+Vector2(2,-2),1.38,PITCH,true,-1,true)
		canvas.draw_circle(center+Vector2(3,3),1.73,PITCH,true,-1,true)
