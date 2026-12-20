extends RefCounted
## Each playthrough deals two different events and reserves a third for extra time.

const Art = preload("ceu_de_papel_arte.gd")
const DARK := Color("#3b302c")
const VIOLET := Color("#74627b")
const TOOTH := Color("#f9edcd")

enum Kind { GHOST, HAND, DENTURE }

const TYPES := [Kind.GHOST, Kind.HAND, Kind.DENTURE]
const SPANS := [2.13, 2.28, 3.07]

var schedule: Array[Dictionary] = []
var played: Array[int] = []
var effects: Array[int] = [0, 0, 0]
var current: Dictionary = {}
var cursor := 0
var bite_at := -100.0

func reset(rng: RandomNumberGenerator) -> void:
	schedule.clear()
	played.clear()
	effects.assign([0, 0, 0])
	current.clear()
	cursor = 0
	bite_at = -100.0
	var deck := TYPES.duplicate()
	for window in [Vector2(1.26,1.49),Vector2(4.53,4.79),Vector2(10.33,10.60)]:
		var kind: int = deck.pop_at(rng.randi_range(0,deck.size()-1))
		schedule.append({"kind":kind,"time":rng.randf_range(window.x,window.y),"direction":1.0 if rng.randf()<.5 else -1.0})

func advance(time: float, deadline: float, targets: Array[Vector2]) -> String:
	if not current.is_empty() and time >= float(current.time) + float(SPANS[int(current.kind)]):
		current = {}
	if cursor >= schedule.size() or not current.is_empty() or time + .65 >= deadline:
		return ""
	var entry := schedule[cursor]
	if time < float(entry.time):
		return ""
	current = entry.duplicate()
	current.serial = cursor
	cursor += 1
	var center := targets[0] if not targets.is_empty() else Vector2(650, 185)
	current.aim = Vector2(clampf(center.x,181.0,1099.0),clampf(center.y + 126,171,407))
	var selected := int(current.kind)
	played.append(selected)
	match selected:
		Kind.GHOST: return "space_warning"
		Kind.HAND: return "sewer_gate"
		_: return "zombie_chuckle_1"

func sneeze_due(previous: float, time: float) -> bool:
	if current.is_empty() or int(current.kind) != Kind.GHOST:
		return false
	var cue := float(current.time) + .81
	return previous < cue and time >= cue

func impulse(point: Vector2, time: float) -> Vector2:
	if current.is_empty():
		return Vector2.ZERO
	var age := time - float(current.time)
	var direction := float(current.direction)
	match int(current.kind):
		Kind.GHOST:
			var eye := ghost_position(age)
			var front := (point.x - eye.x) * direction
			if (age >= .81 and age < 1.39 and front >= 31.0
					and front < 1030.0 - 440.0 * (1.39 - age) and absf(point.y - eye.y) < 91):
				return Vector2(direction * 208.0, .13)
		Kind.HAND:
			var tip := hand_position(age)
			if age >= .86 and age <= 1.32 and ((point - tip) / Vector2(77,66)).length_squared() < 1:
				return Vector2(direction * 114.0, .58)
	return Vector2.ZERO

func denture_x(time: float, mouth: float) -> float:
	if current.is_empty() or int(current.kind) != Kind.DENTURE:
		return INF
	var age := time - float(current.time)
	if age >= .41 and age < 2.82:
		return clampf(mouth + float(current.direction) * (166.0 + 28.0 * sin(age * 4.6)), 65.0, 1215.0)
	return INF

func ghost_position(age: float) -> Vector2:
	var direction := float(current.direction)
	var at := 85.0 if direction > 0 else 1195.0
	var retreat := smoothstep(1.52, 2.13, age)
	var x := at + direction * (82.0 * smoothstep(0, .61, age) - 105.0 * retreat)
	return Vector2(x, Vector2(current.aim).y + 7.0 * sin(age * 6.8))

func hand_position(age: float) -> Vector2:
	var at: Vector2 = current.aim
	var reach := smoothstep(.18, .89, age) * (1.0 - smoothstep(1.43, 2.28, age))
	return Vector2(at.x + float(current.direction) * (19.0 * sin(age * 6.5) - 70.0 * (1.0 - reach)),
		lerpf(83.0, at.y, reach))

func paint(canvas: Node2D, time: float, surface: float, mouth: float, font: Font) -> void:
	if current.is_empty():
		return
	var age := time - float(current.time)
	match int(current.kind):
		Kind.GHOST: paint_ghost(canvas, age, font)
		Kind.HAND: paint_hand(canvas, age)
		Kind.DENTURE: paint_denture(canvas, age, time, surface, mouth, font)

func paint_ghost(canvas: Node2D, age: float, font: Font) -> void:
	var fade := smoothstep(0,.19,age) * (1.0 - smoothstep(1.8,2.13,age))
	if fade <= .002:
		return
	var at := ghost_position(age)
	var inhale := smoothstep(.21,.76,age) * (1.0 - smoothstep(.77,.91,age))
	var shout := smoothstep(.77,.87,age) * (1.0 - smoothstep(.93,1.3,age))
	var direction := float(current.direction)
	var tail := sin(age * 13.6) * 10.0
	canvas.draw_set_transform(at, -.22 * shout * direction, Vector2(direction * (1 + .25 * inhale), 1 - .14 * shout))
	var outline := PackedVector2Array([Vector2(-54,36+tail),Vector2(-24,16),Vector2(-31,0),
		Vector2(-29,-23),Vector2(-15,-43),Vector2(5,-47),Vector2(27,-37),Vector2(39,-17),
		Vector2(45,6),Vector2(39,27),Vector2(25,24+tail*.4),Vector2(15,41+tail*.6),
		Vector2(4,28+tail*.42),Vector2(-14,44+tail*.67),Vector2(-22,29)])
	canvas.draw_colored_polygon(outline,Color("#e7ded4",.99*fade))
	outline.append(outline[0])
	Art.line(canvas,outline,VIOLET,2.7,fade)
	for i in range(6):
		var p := Vector2(-14+i*6,17+i%2*4)
		Art.line(canvas,PackedVector2Array([p,p+Vector2(-5,11)]),VIOLET,1.22,fade*.63)
	canvas.draw_circle(Vector2(9,-18),5.7-4*inhale,Color(DARK,fade),true,-1,true)
	canvas.draw_circle(Vector2(25,-19),4.5-3.1*inhale,Color(DARK,fade),true,-1,true)
	canvas.draw_circle(Vector2(30,2),3.4+11.3*shout,Color(DARK,fade),true,-1,true)
	canvas.draw_circle(Vector2(10,2),5.6+7.6*inhale,Color(Art.HAZARD,fade*(.22+.47*inhale)),true,-1,true)
	canvas.draw_set_transform(Vector2.ZERO)
	if shout > .05:
		var text_alpha := smoothstep(.05,.59,shout)
		Art.centered(canvas,font,at+Vector2(direction*73,-48),"ATCHIM!",25,Color(VIOLET,text_alpha))
	if age >= .81 and age <= 1.53:
		var phase := clampf((age-.81)/.72,0,1)
		var gust := smoothstep(0,.22,phase) * (1.0-smoothstep(.4,1,phase))
		for i in range(4):
			var route := PackedVector2Array()
			for j in range(10):
				var x := 74.0 + j*(28 + phase*64) + i*21*phase
				var y := (i-1.5)*34.0 + sin(i*.89+j*1.05-age*11)*13
				route.append(at + Vector2(direction*x,y))
			Art.line(canvas,route,VIOLET,2.1,gust*.73)

func paint_hand(canvas: Node2D, age: float) -> void:
	var fade := smoothstep(.09,.26,age) * (1.0 - smoothstep(1.86,2.27,age))
	if fade <= .002:
		return
	var tip := hand_position(age)
	var direction := float(current.direction)
	var above := Vector2(tip.x - 84.0*direction, 74.0)
	var wrist := tip + Vector2(-29.0 * direction,-71.0)
	var side := (wrist-above).normalized().orthogonal()
	var sleeve := PackedVector2Array([above-side*27,above+side*29,wrist+side*19,wrist-side*18])
	canvas.draw_colored_polygon(sleeve,Color("#514444",fade))
	sleeve.append(sleeve[0])
	Art.line(canvas,sleeve,DARK,2.5,fade)
	var clench := smoothstep(.78,1.04,age) * (1.0 - smoothstep(1.27,1.51,age))
	var palm := tip + Vector2(0,-47)
	for i in range(5):
		var spread := (i - 2.0) * 15.0
		var bend := sin(age*9.0+i) * 5.0
		var end := tip+Vector2(spread*(1.0-clench*.58)+bend,(9-absf(i-2)*9)*(1.0-clench)+6*clench)
		var edge := palm + Vector2(spread*.72,-2)
		var fingers := PackedVector2Array([edge,edge.lerp(end,.50)+Vector2(spread*.26,-5),end])
		canvas.draw_polyline(fingers,Color(DARK,fade),9.2,true)
		Art.line(canvas,fingers,Color("#cfa99c"),5.2,fade)
		Art.line(canvas,PackedVector2Array([end,end+Vector2(-spread*.12,7)]),Art.HAZARD,2.0,fade)
	Art.line(canvas,PackedVector2Array([wrist,wrist.lerp(palm,.58)+Vector2(5*direction,-2),palm]),DARK,16.0,fade)
	Art.line(canvas,PackedVector2Array([wrist,wrist.lerp(palm,.58)+Vector2(5*direction,-2),palm]),Color("#cfa99c"),11.0,fade)

func paint_denture(canvas: Node2D, age: float, time: float, surface: float, mouth: float, font: Font) -> void:
	var fade := smoothstep(.06,.35,age) * (1.0 - smoothstep(2.68,3.07,age))
	if fade <= .002:
		return
	var direction := float(current.direction)
	var raw_x := clampf(mouth+direction*(166.0+28.0*sin(age*4.6)),65.0,1215.0)
	var x := lerpf(mouth,raw_x,smoothstep(.08,.52,age))
	var bite := time-bite_at
	var ready := smoothstep(0.0,.14,bite) * (1.0-smoothstep(.31,.42,bite))
	var snap := smoothstep(.32,.36,bite) * (1.0-smoothstep(.41,.48,bite))
	var recent := smoothstep(.32,.39,bite) * (1.0-smoothstep(.44,.72,bite))
	var hop := (8.0+24.0*absf(sin(age*8.9))) * fade + ready * 17.0
	var gap := maxf(.5+.5*sin(age*28.0),1.4*ready) * (1.0-.91*snap)
	var at := Vector2(x,surface-hop)
	canvas.draw_set_transform(at,sin(age*5.4)*.13,Vector2(direction,1))
	var smile := PackedVector2Array([Vector2(-40,6),Vector2(-37,-8),Vector2(-25,-11-15*gap),
		Vector2(23,-14-14*gap),Vector2(37,-9-8*gap),Vector2(42,2),Vector2(26,10),
		Vector2(-23,13)])
	canvas.draw_colored_polygon(smile,Color("#8c4d46",fade))
	smile.append(smile[0])
	Art.line(canvas,smile,DARK,2.7,fade)
	for i in range(6):
		var local := Vector2(-28+i*10.5, 7)
		var tooth := Rect2(local-Vector2(3.5,7.2),Vector2(7.6,8.1))
		canvas.draw_rect(tooth,Color(TOOTH,fade))
		canvas.draw_rect(Rect2(tooth.position-Vector2(-1.0,8+13*gap),tooth.size),Color(TOOTH,fade))
	canvas.draw_set_transform(Vector2.ZERO)
	if recent > .01:
		Art.centered(canvas,font,at-Vector2(0,43.0+19*(1.0-recent)),"NHAC!",22,Color(Art.HAZARD,recent*fade))
	for i in range(5):
		var p := Vector2(x+(i-2)*25+sin(time*9+i)*6,surface+(i%3)*3)
		Art.line(canvas,PackedVector2Array([p-Vector2(10,0),p,p+Vector2(5,-3)]),Art.MOSS,1.43,fade*.57)
