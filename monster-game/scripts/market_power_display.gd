extends RefCounted

const Grinder = preload("res://scripts/grave_grinder.gd")
const GrinderArt = preload("res://scripts/grave_grinder_view.gd")
const LIME := Color("b7f49d")
const JADE := Color("64ca93")
const GOLD := Color("f9ca74")
const STACK := [
	Vector2(-60, 0), Vector2(-15, 0), Vector2(32, -2),
	Vector2(-37, -52), Vector2(9, -54), Vector2(-13, -105),
]
const DESCRIPTIONS := {
	"grinder_saw": "Lance a serra de pulso contra bombas aéreas e helicópteros. Ela volta para o braço.",
	"grinder_turbo": "Segure o pulo para acender os propulsores e descer devagar. Solte para cair.",
	"grinder_time": "Mais 5 s por ativação.",
	"webbound_swing": "Toque de novo no ar para balançar na teia. Ganhe +1 de força ao puxar veículos.",
	"webbound_cocoons": "Puxe dois civis extras. Passageiros dos veículos puxados entram em casulos.",
	"webbound_brood": "A cada dois recrutas, recarregue o resgate ou guarde +3 de força.",
	"gravewing_thermal": "A primeira bomba incendiada no salto dá um novo impulso para outro rasante.",
	"underbite_escape": "Ao cair num buraco, a horda escava sozinha até alcançar a outra borda.",
}

static func unleashed(g, stage: Rect2, unit: float, age: float) -> void:
	var canvas: Node2D = g.paint_target
	var time := fposmod(age, 5.4)
	var foot := Vector2(stage.get_center().x, stage.end.y - 2.0 * unit)
	var open := smoothstep(0.43, 1.16, time)
	var relic_alpha := 1.0 - smoothstep(1.05, 1.56, time)
	if time > 4.65:
		relic_alpha = smoothstep(4.65, 5.25, time)
		open = 0.0
	if relic_alpha > 0.005:
		var focus := foot + Vector2(0, -84.0 + sin(age * 3.4) * 6.0) * unit
		g.reliquary_view.draw_reliquary(canvas, focus, 55.0 * unit, age, open, relic_alpha)

	var alpha := smoothstep(0.95, 1.56, time) * (1.0 - smoothstep(4.40, 5.04, time))
	if alpha <= 0.005:
		return
	var rise := smoothstep(1.44, 2.54, time) * (1.0 - smoothstep(3.58, 4.11, time))
	var crash := smoothstep(3.68, 3.83, time) * (1.0 - smoothstep(3.83, 4.18, time))
	var light := foot - Vector2(0.0, (51.0 + 59.0 * rise) * unit)
	for ring in 3:
		canvas.draw_circle(light, (74.0 + ring * 15.0) * unit,
			Color(JADE, alpha * (0.072 - 0.013 * ring)), true, -1, true)
	for i in range(8):
		var p := fposmod(time * 0.64 + i * 0.171, 1.0)
		var offset := Vector2(cos(i * 2.39) * (58.0 + 28.0 * p), -22.0 - p * (101.0 + rise * 64.0))
		canvas.draw_circle(foot + offset * unit, (1.8 + float(i % 3) * 0.4) * unit,
			Color(GOLD if i % 3 == 0 else LIME, sin(p * PI) * alpha * 0.77), true, -1, true)
	for i in STACK.size():
		var rest: Vector2 = STACK[i]
		var lane := Vector2((i - 2.5) * 27.0, -5.0 * (i % 2))
		var placed := lane.lerp(rest, rise)
		placed.x += sin(time * 8.1 + i * 0.74) * lerpf(7.5, 2.4, rise)
		placed.y -= absf(sin(time * 6.5 + i * 0.88)) * (3.7 + 7.4 * rise)
		var at := foot + placed * unit
		var tint := Color("bddec7").lerp(Color.WHITE, 0.36 + i * 0.095)
		tint.a = alpha
		var height := (79.0 + (i % 3) * 4.0) * unit
		if i >= 3 and rise > 0.22:
			g.unleashed_view.climb(g, at, height, time + i * 0.15, -0.14 * rise, tint)
		else:
			g.actor.paint(canvas, 0, at, height, time * 1.46 + i * 0.15, "run", age, 0.0, tint)
	if crash > 0.005:
		canvas.draw_set_transform(foot, 0.0, Vector2(1.0, 0.20))
		canvas.draw_arc(Vector2.ZERO, (54.0 + 40.0 * (1.0 - crash)) * unit, 0.0, TAU, 32,
			Color(LIME, crash * 0.68), 4.0 * unit, true)
		canvas.draw_set_transform(Vector2.ZERO)

static func grinder(g, pedestal: Vector2, unit: float, age: float, level: int) -> bool:
	var view = g.grinder_view
	if not view.load_art():
		return false
	var canvas: Node2D = g.paint_target
	var time := fposmod(age, 4.0)
	var lift := smoothstep(1.14, 1.82, time) * (1.0 - smoothstep(2.55, 3.38, time))
	var turbo: bool = level >= 2 and lift > 0.015 and view.load_turbo()
	var flight := smoothstep(0.98, 1.55, time) * (1.0 - smoothstep(1.63, 2.32, time)) if level == 1 else 0.0
	var detached := flight > 0.02
	var strength := lift if turbo else flight
	var foot := pedestal + Vector2(-28.0 + sin(time * TAU * 0.25) * 12.0, -65.0 * lift if turbo else 0.0) * unit
	var scale := Grinder.SCALE * unit * 0.95
	var step := floori(fposmod(time * 12.0, 16.0))
	var body: Texture2D = view.flying if detached else view.running
	var source := GrinderArt.cell(step >> 1 if detached else step)
	var angle := -0.13 * lift if turbo else 0.024 * sin(time * 12.0)
	var wrist: Vector2 = foot + (Grinder.REGULAR_GUIDES[step] - Grinder.ORIGIN).rotated(angle) * scale
	if turbo:
		var pose := 0 if time < 1.44 else 1 if time < 1.86 else 2 if time < 2.48 else 3
		body = view.turbo_poses
		source = Rect2(Vector2(pose % 2, pose >> 1) * Grinder.CELL, Grinder.CELL)
		wrist = foot + (Grinder.TURBO_GUIDES[pose] - Grinder.ORIGIN).rotated(angle) * scale
		paint_jets(canvas, view.turbo_chamas, foot, unit, time, lift)
	var ground := Vector2(foot.x + 14.0 * unit, pedestal.y)
	canvas.draw_set_transform(ground, 0.0, Vector2(1, 0.19))
	canvas.draw_circle(Vector2.ZERO, 60.0 * unit, Color(Color("251925"), 0.33), true, -1, true)
	canvas.draw_set_transform(foot, angle)
	canvas.draw_texture_rect_region(body, Rect2(-Grinder.ORIGIN * scale, Grinder.CELL * scale), source)
	canvas.draw_set_transform(Vector2.ZERO)
	if turbo or detached:
		var saw_at := wrist + Vector2(104.0, -59.0) * flight * unit
		if detached:
			for i in 3:
				var trail := saw_at - Vector2((12.0 + i * 12.0) * flight, -i * 5.0) * unit
				canvas.draw_circle(trail, (7.0 - i * 1.5) * unit,
					Color(Color("ffce82"), flight * (0.36 - i * 0.07)), true, -1, true)
		view.saw(canvas, saw_at, (0.21 if detached else GrinderArt.WRIST_SCALE) * unit,
			-0.33 * strength + angle, floori(time * 28.0) % 4)
	return true

static func paint_jets(canvas: Node2D, atlas: Texture2D, foot: Vector2, unit: float, time: float, strength: float) -> void:
	var index := floori(time * 22.0)
	for jet in 2:
		var frame := (index + jet) % 4
		var src := Rect2(Vector2(frame * GrinderArt.JET_CELL.x, 0), GrinderArt.JET_CELL)
		var at := foot + Vector2(-18.0 + jet * 35.0, -14.0 - jet * 10.0) * unit
		var scale := Vector2(0.12 + 0.12 * strength, 0.135) * unit
		canvas.draw_set_transform(at, -1.38 + jet * 0.08)
		canvas.draw_texture_rect_region(atlas, Rect2(-GrinderArt.JET_MOUTH * scale,
			GrinderArt.JET_CELL * scale), src, Color(Color.WHITE, strength))
		canvas.draw_set_transform(Vector2.ZERO)
