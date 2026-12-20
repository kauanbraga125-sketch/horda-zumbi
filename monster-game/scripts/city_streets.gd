extends RefCounted

static func location(run: HordeRun) -> String:
	if run.inside_tunnel():
		return "TÚNEL %d" % run.tunnel_number()
	if run.pursuit.active:
		if run.sewer.active: return "GALERIAS"
		return "VIA EXPRESSA" if run.pursuit.sewer_landed else "RUA DO CINEMA"
	var after := -1
	for i in run.tunnels.size():
		var tunnel := run.tunnels[i]
		if run.world_px < float(tunnel.entry) + float(tunnel.length):
			break
		after = i
	if after == int(run.story_course.get("city_alley_after", -2)):
		return "BECO DAS OFICINAS"
	if after == int(run.story_course.get("city_avenue_after", -2)):
		return "AVENIDA TRAVADA"
	if run.story_course.get("tower_route", false) and after == run.tunnels.size() - 1:
		return "ACESSO AOS TELHADOS"
	return "A RUA SEM LUZ"

static func paint(scenery, canvas: Node2D, run: HordeRun, time: float) -> void:
	var view: Rect2 = scenery.view_rect()
	var origin := HordeRun.ANCHOR - float(run.world_px)
	var previous_exit := 0.0
	for i in run.tunnels.size():
		var tunnel := run.tunnels[i]
		var entrance := float(tunnel.entry)
		var left := view.position.x if i == 0 else maxf(view.position.x, origin + previous_exit)
		var right := minf(view.end.x, origin + entrance)
		if right > left:
			paint_street(scenery, canvas, run, time, view, left, right, previous_exit, entrance, i - 1)
		previous_exit = entrance + float(tunnel.length)
	var last_left := maxf(view.position.x, origin + previous_exit)
	if last_left < view.end.x:
		paint_street(scenery, canvas, run, time, view, last_left, view.end.x,
			previous_exit, previous_exit + view.size.x, run.tunnels.size() - 1)

	# The tunnel walls cover scenery that reaches over a portal.
	for tunnel in run.tunnels:
		var entrance := origin + float(tunnel.entry)
		var left := maxf(view.position.x, entrance)
		var right := minf(view.end.x, entrance + float(tunnel.length))
		if right <= left:
			continue
		canvas.draw_rect(Rect2(left, view.position.y, right - left, view.size.y), Color("171421"))
		scenery.paint_tunnel(canvas, run, time, left, right)

static func paint_street(scenery, canvas: Node2D, run: HordeRun, time: float, view: Rect2,
		left: float, right: float, start: float, end: float, after: int) -> void:
	var length := end - start
	var travelled := clampf(run.world_px - start, 0.0, length)
	var clip := Rect2(left, view.position.y, right - left, view.size.y)
	if after == int(run.story_course.get("city_alley_after", -2)):
		scenery.city_alley.paint_alley(scenery, canvas, run, view, left, right, travelled, length, time)
	elif after == int(run.story_course.get("city_avenue_after", -2)):
		scenery.city_avenue.paint(scenery, canvas, run, view, clip, travelled, length, time)
	elif run.story_course.get("tower_route", false) and after == run.tunnels.size() - 1:
		scenery.city_avenue.paint_roof_access(scenery.cemetery_art, canvas, view, clip,
			HordeRun.ANCHOR + start - float(run.world_px), time)
	else:
		scenery.paint_outside(canvas, run, time, run.area(), left, right)
