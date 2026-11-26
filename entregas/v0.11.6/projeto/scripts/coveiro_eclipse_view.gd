extends RefCounted

const Eclipse = preload("res://scripts/coveiro_eclipse.gd")
const ART := "historia/coveiro-movimento/"
const UPPER := Rect2(328, 15, 309, 847)
const LOWER := Rect2(1118, 55, 351, 810)
const SHOW_WIDTH := 97.0
const PALE := Color("eecefb")

var _gates: Texture2D
var _moon: Texture2D

func load_art(art) -> bool:
	_gates = art.landscape(ART + "portoes-do-eclipse")
	_moon = art.landscape(ART + "lua-do-eclipse")
	return _gates != null and _gates.get_size() == Vector2(1774, 887) and _moon != null

func paint_sky(game, spell: Eclipse) -> void:
	var strength := spell.shade()
	if strength <= 0.0:
		return
	var canvas: Node2D = game.paint_target
	var view: Rect2 = game.scenery.view_rect()
	var point := view.position + view.size * Vector2(0.806, 0.252)
	var size := view.size * Vector2(0.366, 0.624) * (0.96 + 0.04 * strength)
	canvas.draw_rect(view.grow(8.0), Color(0.075, 0.05, 0.19, strength * 0.67))
	game.cemetery_view.halo(game, point, size * 1.35, Color(Eclipse.VIOLET, strength * 0.22))
	canvas.draw_texture_rect(_moon, Rect2(point - size * 0.5, size), false, Color(1, 1, 1, strength))
	for i in 16:
		var angle := i * TAU / 16.0 + spell.elapsed * (0.31 + (i % 3) * 0.042)
		var radius := 0.37 + 0.075 * sin(spell.elapsed * 1.7 + i)
		var star := point + size * Vector2(cos(angle), sin(angle)) * radius
		var alpha := strength * (0.30 + 0.28 * sin(spell.elapsed * 3.7 + i * 2.8))
		canvas.draw_line(star, star - Vector2(3.0, -2.0), Color(PALE, alpha), 1.5, true)

func paint(game, spell: Eclipse, coveiro, rebound := true) -> void:
	var phase := spell.elapsed
	if phase > Eclipse.OMEN_AT and phase < spell.cast_times[0]:
		var view: Rect2 = game.scenery.view_rect()
		var at := Vector2(view.get_center().x, view.position.y + view.size.y * 0.245)
		game.text("ECLIPSE DO COVEIRO", at, 30, PALE, true, true, 4)
	if phase < spell.cast_times[-1] + 0.2 and coveiro.throw_cel >= 0:
		var source: Vector2 = coveiro.throw_point()
		game.cemetery_view.halo(game, source, Vector2(85, 83), Color(Eclipse.VIOLET, 0.68 + 0.11 * sin(phase * 38.0)))
	var track: float = game.runner.world_px
	for gate in spell.gates:
		var x := gate.world_x - track
		if x < float(game.scenery.view_left) - 130.0 or phase - gate.passed_at > Eclipse.SHATTER_TIME:
			continue
		paint_gate(game, gate, x, phase)
	paint_hint(game, spell)
	if rebound and spell.cleared_at != INF:
		paint_break(game, spell, coveiro, phase - spell.cleared_at)

func paint_gate(game, gate: Eclipse.Gate, x: float, clock: float) -> void:
	var age := clock - gate.born
	var form := smoothstep(0.0, 0.28, age)
	var break_age := maxf(0.0, clock - gate.passed_at)
	var alpha := (1.0 - smoothstep(0.0, Eclipse.SHATTER_TIME, break_age)) * smoothstep(0.0, 0.13, age)
	var canvas: Node2D = game.paint_target
	var spade := gate.floor_y - 94.0
	var top := lerpf(spade - 15.0, gate.opening_top(), form) - 72.0 * break_age
	var bottom := lerpf(spade + 12.0, gate.opening_bottom(), form) + 63.0 * break_age
	var start := lerpf(spade - 50.0, float(game.scenery.view_top) - 6.0, form)
	var base := lerpf(spade + 44.0, gate.floor_y + 3.0, form)
	var width := lerpf(18.0, SHOW_WIDTH, form) * (1.0 + 0.34 * break_age)
	var gold := gate.lowest > 0.0 and gate.index == 0
	var rim := Eclipse.GOLD if gold else Eclipse.MINT
	var tint := Color(0.87, 0.84, 1.0, alpha)
	if top > start:
		canvas.draw_texture_rect_region(_gates, Rect2(x - width * 0.5, start, width, top - start), UPPER, tint, false, true)
	if gate.lowest > 0.0 and base > bottom:
		canvas.draw_texture_rect_region(_gates, Rect2(x - width * 0.5, bottom, width, base - bottom), LOWER, tint, false, true)
	var gap := maxf(1.0, bottom - top)
	var opening := Vector2(x, (top + bottom) * 0.5)
	game.cemetery_view.halo(game, opening, Vector2(width * 2.15, gap * 0.81), Color(rim, alpha * 0.27))
	var edge := Eclipse.HALF_WIDTH
	var glow := 0.73 + 0.27 * sin(clock * 16.0 + gate.index)
	canvas.draw_line(Vector2(x - edge - 5.0, top), Vector2(x + edge + 5.0, top), Color(rim, alpha * glow), 2.3, true)
	if gate.lowest > 0.0:
		canvas.draw_line(Vector2(x - edge - 5.0, bottom), Vector2(x + edge + 5.0, bottom), Color(rim, alpha * glow), 2.3, true)
	for i in 9:
		var life := fposmod(age * 1.8 + i * 0.112, 1.0)
		var at := Vector2(x + 29.0 + 93.0 * life, lerpf(start + 8.0, base, fposmod(i * 0.31, 1.0)))
		at.y += (13.0 + 99.0 * break_age) * sin(age * 5.6 + i) * life
		canvas.draw_line(at, at + Vector2(7.5 + life * 12, -1.0), Color(Eclipse.VIOLET, sin(life * PI) * alpha * 0.82), 1.9, true)
	if break_age > 0.0:
		for i in 9:
			var ray := Vector2.from_angle(i * TAU / 9.0 + gate.index * 0.39)
			var particle := opening + ray * break_age * 289.0
			canvas.draw_line(particle, particle - ray * 14.0, Color(rim, alpha * 0.87), 2.0, true)

func paint_hint(game, spell: Eclipse) -> void:
	for gate in spell.gates:
		var arrival := spell.arrival(gate, game.runner)
		if arrival < 0.065 or arrival > 0.77:
			continue
		var instructions := ["PULO CURTO!", "FIQUE NO CHÃO!", "SEGURE O PULO!", "SOLTE E POUSE!"]
		var point := Vector2(game.runner.ANCHOR + 90.0, float(game.scenery.view_top) + 113.0)
		var color := Eclipse.GOLD if gate.lowest > 0.0 else Eclipse.MINT
		game.text(instructions[gate.index], point, 23, color, true, true, 3)
		break

func paint_break(game, spell: Eclipse, coveiro, age: float) -> void:
	var canvas: Node2D = game.paint_target
	var track: float = game.runner.world_px
	var target: Vector2 = coveiro.sprite_origin() - Vector2(0, 56)
	if age < Eclipse.IMPACT_AT:
		var wave := clampf(age / Eclipse.IMPACT_AT, 0.0, 1.0)
		var from := Vector2(spell.return_world - track, float(coveiro.floor_y) - 35.0)
		var tip := from.lerp(target, wave)
		for i in 7:
			var delay := maxf(0, wave - i * 0.042)
			var at := from.lerp(target, delay) + Vector2(0, sin(delay * 21.0 + i) * 21.0 * sin(wave * PI))
			game.cemetery_view.halo(game, at, Vector2(61 - i * 5, 39 - i * 3), Color(Eclipse.MINT, (1.0 - i * 0.10) * 0.79))
		game.cemetery_view.halo(game, tip, Vector2(117, 85), Color(PALE, 0.65))
		return
	var burst := age - Eclipse.IMPACT_AT
	var opacity := 1.0 - smoothstep(0.07, 1.05, burst)
	game.cemetery_view.halo(game, target, Vector2.ONE * (89 + burst * 190), Color(Eclipse.VIOLET, opacity * 0.77))
	canvas.draw_arc(target, maxf(1.0, 12 + burst * 119), 0.0, TAU, 38, Color(Eclipse.MINT, opacity), 2.6, true)
	for i in 16:
		var ray := Vector2.from_angle(i * TAU / 16.0 + sin(i * 2.9) * 0.24)
		var bit := target + ray * burst * (98.0 + 8.0 * (i % 6)) + Vector2(0.0, 46.0 * burst * burst)
		canvas.draw_line(bit, bit - ray * 12.0, Color(PALE if i % 3 == 0 else Eclipse.VIOLET, opacity), 2.5, true)

func paint_result(game, spell: Eclipse, victory: bool) -> void:
	var view: Rect2 = game.full_rect()
	var center := view.get_center()
	game.paint_target.draw_rect(view.grow(4.0), Color(0.05, 0.018, 0.10, 0.50))
	var border := Color("af82ca") if victory else Color("987594")
	game.home_menu.slab(game, Rect2(center - Vector2(276, 119), Vector2(552, 238)), Color("231735"), border, 16, 2)
	var title := "COVEIRO VENCIDO!" if victory else "O ECLIPSE VENCEU"
	var message := "%d / %d PORTÕES SEM DANO" % [spell.clean, Eclipse.CAST_TIMES.size()] if victory \
		else "%d / %d PORTÕES ATRAVESSADOS" % [spell.opened, Eclipse.CAST_TIMES.size()]
	game.text(title, center + Vector2(0, -54), 41, Eclipse.GOLD if victory else PALE, true, true, 4)
	game.text(message, center + Vector2(0, -11), 19, Eclipse.MINT, true, true, 2)
	game.button(Rect2(center + Vector2(-127, 31), Vector2(254, 53)), "JOGAR DE NOVO", "retry", Color("75508f"), -2, 21)
