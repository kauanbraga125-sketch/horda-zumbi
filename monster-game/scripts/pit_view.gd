extends RefCounted

const DEPTH := 314.0
const TOP_MARGIN := 49.0
const SIDE_MARGIN := 31.0
const FOG_NOISE := "res://assets/art/bird_powers/estatica/Estatica_Nevoa.webp.bin"
const RIM_FOG := "res://assets/art/cemiterio/nevoa-abismo-ciclo.webp"
const RIM_FOG_FRAMES := 84.0
const RIM_FOG_FPS := 12.0

var backdrop: BackBufferCopy
var road: Node2D
var caves: Node2D
var material: ShaderMaterial
var openings: Array[Rect2] = []
var soil: Texture2D

func attach(game) -> void:
	backdrop = BackBufferCopy.new()
	backdrop.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	road = Node2D.new()
	road.material = game.foreground_canvas.material
	road.draw.connect(paint_road.bind(game))
	caves = Node2D.new()
	material = ShaderMaterial.new()
	material.shader = preload("res://scripts/pit_blend.gdshader")
	material.set_shader_parameter("rear_floor", HordeRun.FLOOR)
	var fog := Image.new()
	if fog.load_webp_from_buffer(FileAccess.get_file_as_bytes(FOG_NOISE)) == OK:
		material.set_shader_parameter("fog_noise", ImageTexture.create_from_image(fog))
	var cycle := Image.new()
	if cycle.load_webp_from_buffer(FileAccess.get_file_as_bytes(RIM_FOG)) == OK:
		cycle.convert(Image.FORMAT_R8)
		material.set_shader_parameter("rim_fog_sheet", ImageTexture.create_from_image(cycle))
	soil = game.scenery.cemetery_art.landscape("subsolo-comum")
	caves.material = material
	caves.draw.connect(paint_caves)
	# Capture only the scenery, then cut through the real road before the actors are drawn.
	for layer in [backdrop, road, caves]:
		layer.hide()
		game.world_canvas.add_child(layer)
		game.world_canvas.move_child(layer, game.foreground_canvas.get_index())

func active() -> bool:
	return caves.visible

func sync(game) -> void:
	openings.clear()
	var run = game.runner
	var view: Rect2 = game.scenery.view_rect()
	var fog = game.special_birds.fog
	# Nos telhados o próprio tablado deixa os vãos abertos para a cidade.
	if not run.sinal.ativo and game.world_canvas.visible and game.screen != "prepare" and not game.run_victory() \
		and not run.sewer.active and not run.space.active and not run.sewer.encounter.cutout_pending() \
		and (fog == null or fog.deck_visibility <= 0.08):
		for e: Dictionary in run.entities:
			if e.taken or (e.kind != "gap" and not (e.kind == "collapse" and e.get("collapsed", false))): continue
			var gap := Rect2(float(e.x), float(e.y), float(e.width), view.end.y - float(e.y))
			if not gap.has_area() or gap.end.x + SIDE_MARGIN < view.position.x or gap.position.x - SIDE_MARGIN > view.end.x: continue
			if game.art.vale.is_bridge_gap(run, gap, view.end.x): continue
			openings.append(gap)
	var visible := soil != null and not openings.is_empty()
	backdrop.visible = visible
	road.visible = visible
	caves.visible = visible
	if not visible: return
	var clock := float(run.elapsed)
	material.set_shader_parameter("clock", clock)
	material.set_shader_parameter("rim_fog_frame", fposmod(clock * RIM_FOG_FPS, RIM_FOG_FRAMES))
	road.queue_redraw()
	caves.queue_redraw()

func cut_ground(spans: Array) -> Array:
	for gap in openings:
		var banks: Array[Vector2] = []
		for span: Vector2 in spans:
			if span.x < gap.position.x:
				banks.append(Vector2(span.x, minf(span.y, gap.position.x)))
			if span.y > gap.end.x:
				banks.append(Vector2(maxf(span.x, gap.end.x), span.y))
		spans = banks
	return spans

func paint_road(game) -> void:
	var previous: Node2D = game.paint_target
	game.paint_target = road
	game.ground(game.runner.world_px)
	game.paint_target = previous

func paint_caves() -> void:
	for gap in openings:
		var left := gap.position.x - SIDE_MARGIN
		var right := gap.end.x + SIDE_MARGIN
		var top := gap.position.y - TOP_MARGIN
		var bottom := maxf(gap.end.y + 2.0, gap.position.y + DEPTH)
		var vertices := PackedVector2Array([Vector2(left, top), Vector2(right, top), Vector2(right, bottom), Vector2(left, bottom)])
		var uvs := PackedVector2Array()
		for point in vertices:
			uvs.append((point - gap.position) / Vector2(gap.size.x, DEPTH))
		caves.draw_polygon(vertices, PackedColorArray([Color.WHITE]), uvs, soil)
