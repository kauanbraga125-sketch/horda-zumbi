extends RefCounted

const Art = preload("res://scripts/goteira_art.gd")
var buffer: BackBufferCopy
var filter: ColorRect
var overlay: Node2D
var material: ShaderMaterial
var slot
var world_radius = 0.0

func attach(g) -> void:
	buffer = BackBufferCopy.new()
	buffer.z_index = -1
	buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	buffer.hide()
	g.add_child(buffer)
	filter = ColorRect.new()
	filter.z_index = -1
	filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filter.hide()
	material = ShaderMaterial.new()
	material.shader = preload("res://scripts/goteira_wave.gdshader")
	filter.material = material
	g.add_child(filter)
	overlay = Node2D.new()
	overlay.z_index = -1
	overlay.hide()
	overlay.draw.connect(paint)
	g.add_child(overlay)

func sync(g) -> void:
	var bird = g.runner.bird.goteira_slot()
	slot = bird if (bird!=null and g.screen in ["run","pause"] and bird.goteira.on_street(g.runner) and bird.goteira.strength()>0) else null
	filter.visible = slot!=null
	buffer.visible = filter.visible
	overlay.visible = filter.visible
	if slot==null:return
	var position: Vector2 = g.world_canvas.get_global_transform_with_canvas()*slot.goteira.origin
	var size: Vector2 = g.get_viewport_rect().size
	var far = Vector2(maxf(position.x,size.x-position.x),maxf(position.y,size.y-position.y))
	var radius = far.length()+size.x*.06
	var progress = clampf(slot.goteira.wave_age()/Art.WAVE_SECONDS,0,1)
	var cover: Rect2 = g.full_rect().grow(12)
	filter.position = cover.position
	filter.size = cover.size
	material.set_shader_parameter("origin_uv",position/size)
	material.set_shader_parameter("radius",radius*(.029+.971*pow(progress,.86))/size.y)
	material.set_shader_parameter("desaturation",slot.goteira.strength())
	overlay.transform = g.world_canvas.transform
	world_radius = radius/overlay.scale.x
	overlay.queue_redraw()

func paint() -> void:
	if slot==null:return
	slot.goteira.paint(overlay,slot)
	Art.paint_wave(overlay,slot.goteira.origin,slot.goteira.wave_age(),world_radius)
