extends RefCounted

var overlay: Node2D
var cinema


func sync(g) -> void:
	var slot = g.runner.bird.cinema_slot()
	cinema = slot.cinema if slot != null and g.screen in ["run", "pause"] and slot.cinema.on_street(g.runner) else null
	var shown: bool = cinema != null and cinema.cast_age >= cinema.WARMUP and cinema.landed < cinema.kinds.size()
	if not shown:
		if overlay != null:
			overlay.hide()
		return
	if overlay == null:
		overlay = Node2D.new()
		var material := ShaderMaterial.new()
		material.shader = preload("res://scripts/cinema_projection.gdshader")
		overlay.material = material
		g.foreground_canvas.add_child(overlay)
		overlay.draw.connect(paint.bind(g))
	overlay.show()
	overlay.queue_redraw()


func paint(g) -> void:
	if cinema != null:
		cinema.paint_ghosts(g, overlay)
