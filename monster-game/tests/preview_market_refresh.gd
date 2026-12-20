extends SceneTree

const FPS := 30.0
const FINGER := 3
const Progression = preload("res://scripts/market_progression.gd")
const Unleashed := MonsterCatalog.HORDE_UNLEASHED_POWER
const Grinder := MonsterCatalog.GRAVE_GRINDER_POWER

class TouchMarker extends Node2D:
	var left := 0.0

	func show_tap(at: Vector2) -> void:
		position = at
		left = 0.46
		queue_redraw()

	func _process(dt: float) -> void:
		if left > 0.0:
			left = maxf(0.0, left - dt)
			queue_redraw()

	func _draw() -> void:
		if left > 0.0:
			var progress := 1.0 - left / 0.46
			draw_circle(Vector2.ZERO, 4.3, Color(1.0, 0.92, 0.70, 1.0 - progress), true, -1, true)
			draw_arc(Vector2.ZERO, 9.0 + progress * 16.0, 0.0, TAU, 36,
				Color(1.0, 0.82, 0.51, (1.0 - progress) * 0.88), 2.4, true)

var game
var marker := TouchMarker.new()
var movie := false
var inspect := false
var failed := false
var count := 0

func _initialize() -> void:
	call_deferred("demo")

func check(ok: bool, message: String) -> void:
	count += 1
	if not ok:
		failed = true
		push_error("MARKET_REFRESH " + message)

func hold(seconds: float) -> void:
	var frames := roundi(seconds * FPS) if movie or inspect else 2
	for i in maxi(1, frames):
		await process_frame

func shot(name: String, seconds: float) -> void:
	print("MARKET_SHOT ", Engine.get_process_frames(), " ", name)
	await hold(seconds)
	if inspect:
		await RenderingServer.frame_post_draw
		var width := str(root.size.x)
		var path := "res://../" + name + "-" + width + ".png"
		check(root.get_texture().get_image().save_png(path) == OK, "snapshot " + name)

func control(id: String) -> Rect2:
	for i in range(game.buttons.size() - 1, -1, -1):
		var button: Dictionary = game.buttons[i]
		if button.action == id:
			return button.rect
	return Rect2()

func event_at(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = FINGER
	event.position = game.to_global(at)
	event.pressed = pressed
	game._input(event)

func tap(id: String) -> void:
	await hold(0.05)
	var rect := control(id)
	check(rect.has_area(), "controle visível " + id)
	if not rect.has_area():
		return
	await tap_rect(rect)

func tap_rect(rect: Rect2) -> void:
	var point := rect.get_center()
	marker.show_tap(game.to_global(point))
	event_at(point, true)
	await hold(0.095)
	event_at(point, false)
	await hold(0.075)

func drag_up() -> void:
	var layout: Dictionary = game.market.layout(game.full_rect())
	var at: Vector2 = layout.grid.get_center() + Vector2(0, 102)
	var selection: int = game.market.progression.selected_row
	event_at(at, true)
	for i in 10:
		var drag := InputEventScreenDrag.new()
		drag.index = FINGER
		drag.position = game.to_global(at - Vector2(0, (i + 1) * 20.0))
		drag.relative = Vector2(0, -20)
		game._input(drag)
		await hold(0.033)
	event_at(at - Vector2(0, 200), false)
	await hold(0.06)
	check(game.market.scroll > 120 and game.market.progression.selected_row == selection,
		"rolagem sem ativar o cartão")

func upgrade_action(id: String) -> String:
	var index := MonsterCatalog.POWER_UPGRADES.find_custom(func(row: Dictionary) -> bool: return row.id == id)
	return "power_upgrade_%d" % index

func demo() -> void:
	movie = "--movie" in OS.get_cmdline_user_args()
	inspect = "--inspect" in OS.get_cmdline_user_args()
	if "--wide" not in OS.get_cmdline_user_args():
		root.size = Vector2i(1280, 720)
	seed(4568)
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	for i in 180:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("open_market"):
			game = current_scene
			break
	if not is_instance_valid(game):
		quit(1)
		return
	var layer := CanvasLayer.new()
	layer.layer = 101
	root.add_child(layer)
	layer.add_child(marker)
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	game.data = MonsterCatalog.defaults()
	game.data.player_level = 9
	game.data.wallet = 12400
	game.data.eyes = 46
	game.data.power_owned = [3, Unleashed, Grinder]
	game.data.power_levels.grinder_saw = 1
	game.open_market(1)
	var d: Dictionary = game.market.layout(game.full_rect())
	check(d.grid.size.x > 500 and d.stage.size.y > 155, "dimensões do mercado")
	var rows: Array[Dictionary] = game.market.items(game.data)
	check(rows[0].kind == Unleashed and rows[1].kind == Grinder and rows.size() == 13, "ordem da pista")
	check(rows[0].steps.map(func(step: Dictionary) -> String: return step.effect) == ["8 s", "11 s", "14 s", "18 s", "22 s"],
		"durações dos cinco níveis")
	check(rows[0].level == 1 and rows[0].next == 1, "percurso antigo preservado")
	await shot("pista", 3.25)

	await tap("market_step_0_4")
	var choice: Dictionary = game.market.progression.candidate(rows[0], 4)
	check(choice.requires == "Conclua o nível IV primeiro" and choice.preview_only, "seção futura explica o requisito")
	check(control(upgrade_action("unleashed_time")) == Rect2(), "nível futuro não tem botão de compra")
	await shot("nivel-v", 1.35)
	await tap("market_step_0_1")
	await hold(0.55)
	var upgrade := upgrade_action("unleashed_climb")
	await tap(upgrade)
	check(game.shop_dialog.is_open() and int(game.shop_dialog.item.price) == 850 and game.data.wallet == 12400,
		"confirmação antes de debitar")
	await shot("confirmar", 1.95)
	var confirm: Rect2 = game.shop_dialog.button_rect(game.full_rect().get_center(), 1)
	await tap_rect(confirm)
	check(not game.shop_dialog.is_open() and game.data.wallet == 11550 and int(game.data.power_levels.unleashed_climb) == 1,
		"melhoria II comprada na interface")
	if not game.capture_mode:
		var saved: Dictionary = game.read_save()
		check(saved.wallet == 11550 and int(saved.power_levels.unleashed_climb) == 1, "compra e saldo persistidos")
	await hold(0.62)
	await tap("market_step_0_1")
	await shot("nivel-ii", 1.28)

	await tap("market_step_1_1")
	await shot("serra", 1.72)
	await tap("market_step_1_2")
	await shot("propulsores", 2.16)
	await drag_up()
	await shot("rolagem", 1.0)
	await tap("market_filter_1")
	rows = game.market.items(game.data)
	check(rows.map(func(row: Dictionary) -> int: return row.kind) == [0, 1], "zumbi e esqueleto no filtro Horda")
	check(game.market.scroll == 0.0, "filtro reinicia posição")
	await tap("market_step_1_0")
	check(not control("skin_1").has_area(), "esqueleto bloqueado pelo capítulo")
	await shot("horda", 1.3)
	await tap("market_filter_2")
	rows = game.market.items(game.data)
	check(rows.map(func(row: Dictionary) -> int: return row.kind) == [8, 7], "filtro Espaço")
	await shot("espaco", 1.4)

	await tap("market_tab_0")
	check(not game.market.purchase_item(game.data, "object_buy_coin_magnet").is_empty(), "objeto inicial comprável")
	await shot("objetos", 1.28)
	await tap("market_filter_2")
	rows = game.market.items(game.data)
	check(rows.size() == 6 and rows.all(func(row: Dictionary) -> bool: return str(row.key).begins_with("power_")),
		"consumíveis de início organizados")
	await shot("poder-inicial", 1.4)
	await tap("market_filter_1")
	check(game.market.items(game.data).size() == 7, "ajudas de corrida organizadas")

	await tap("market_tab_2")
	await tap("market_filter_2")
	rows = game.market.items(game.data)
	check(rows.any(func(row: Dictionary) -> bool: return row.key == "area4" and not row.requires.is_empty()), "regra de cenário mantida")
	await tap("market_accessory_cemetery1")
	await shot("cenarios", 1.5)
	await tap("market_tab_4")
	rows = game.market.items(game.data)
	check(rows[0].price == 30 and rows[0].currency == "eyes", "preço de acesso das aves")
	await shot("aves", 1.45)
	if not movie:
		game.perform_action("market_monsters")
		check(game.market.progression.group == Progression.Group.HORDE, "atalho antigo para personagens")
		game.perform_action("worlds")
		check(game.market.category == 2 and game.market.accessory_filter == 2, "atalho para cenários")
		game.perform_action("power_tab_3")
		check(game.market.items(game.data)[game.market.progression.selected_row].kind == 3, "atalho para Super Fly")
	print("MARKET_REFRESH_OK ", count, " verificações, falhou=", failed)
	game.queue_free()
	layer.queue_free()
	for i in 4:
		await process_frame
	quit(1 if failed else 0)
