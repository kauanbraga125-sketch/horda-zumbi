extends RefCounted

const ART := "historia/beco-das-oficinas/torre-da-oficina"
const SCREEN_X := 752.0
const TOWER_HEIGHT := 324.0
const SEAM := 0.532
const HELICOPTER_HEIGHT := 57.0
const PACE := 458.0
const SHADE := Color("a4adca")

var tower: Texture2D

func load_art(art) -> bool:
	if tower == null:
		tower = art.landscape(ART)
	return tower != null

func paint(scenery, canvas: Node2D, clip: Rect2, distance: float, time: float, yard_y: float,
		scroll: float, fire) -> void:
	var age := distance / PACE
	if age < -4.4 or age > 4.4 or tower == null:
		return
	var art = scenery.cemetery_art
	var source := tower.get_size()
	var size := source * (TOWER_HEIGHT / source.y)
	var ground := Vector2(SCREEN_X - distance * scroll, yard_y)
	var hinge := ground - Vector2(0.0, size.y * (1.0 - SEAM))
	var contact := hinge - Vector2(size.x * 0.36, 4.0)
	if clip.grow(174.0).has_point(ground):
		paint_tower(canvas, source, size, ground, hinge, age)
	if age < 0.0:
		paint_flight(scenery, canvas, clip, contact, age, time)
		return
	if clip.grow(238.0).has_point(contact):
		paint_wreck(scenery, canvas, contact, ground, age)
		paint_debris(art, canvas, clip, contact, ground, age, fire)

func paint_tower(canvas: Node2D, source: Vector2, size: Vector2, ground: Vector2,
		hinge: Vector2, age: float) -> void:
	if age <= 0.0:
		canvas.draw_texture_rect(tower, Rect2(ground - Vector2(size.x * 0.5, size.y), size), false, SHADE)
		return
	var lower := Vector2(size.x, size.y * (1.0 - SEAM))
	canvas.draw_texture_rect_region(tower, Rect2(hinge - Vector2(size.x * 0.5, 0.0), lower),
		Rect2(0.0, source.y * SEAM, source.x, source.y * (1.0 - SEAM)), SHADE)
	var upper := Vector2(size.x, size.y * SEAM)
	var tilt := pow(clampf((age - 0.07) / 1.13, 0.0, 1.0), 2.0)
	var drop := pow(clampf((age - 0.34) / 0.94, 0.0, 1.0), 2.0)
	var shudder := sin(age * 45.0) * exp(-age * 11.0) * 0.035
	canvas.draw_set_transform(hinge + Vector2(27.0 * tilt, 120.0 * drop), shudder + tilt * 1.48)
	canvas.draw_texture_rect_region(tower, Rect2(-Vector2(upper.x * 0.5, upper.y), upper),
		Rect2(0.0, 0.0, source.x, source.y * SEAM), SHADE)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	if age < 0.78:
		var crack := PackedVector2Array([hinge + Vector2(-42, -4), hinge + Vector2(-20, 2),
			hinge + Vector2(-8, 9), hinge + Vector2(9, 2), hinge + Vector2(41, 6)])
		canvas.draw_polyline(crack, Color(0.09, 0.071, 0.093, 0.94 - age), 3.5, true)

func paint_flight(scenery, canvas: Node2D, clip: Rect2, contact: Vector2, age: float, time: float) -> void:
	var fall := smoothstep(-2.10, -0.04, age)
	var pitch := sin(time * 19.0) * fall * 0.044 + 0.66 * fall
	var texture: Texture2D = scenery.art.helicopter
	var nose := Vector2(HELICOPTER_HEIGHT * texture.get_width() / texture.get_height() * 0.39, 7.0)
	var height := clip.position.y + 66.0 + sin(time * 4.7) * 7.0
	var center := Vector2(contact.x + age * 464.0, lerpf(height, contact.y, fall * fall)) - nose.rotated(pitch)
	if not clip.grow(92.0).has_point(center):
		return
	var lamp := center + Vector2(21.0, 14.0)
	var aim := 26.0 + sin(time * 1.9) * 47.0
	canvas.draw_polygon(PackedVector2Array([lamp, lamp + Vector2(aim - 62.0, 194.0),
		lamp + Vector2(aim + 58.0, 194.0)]), PackedColorArray([
		Color(1.0, 0.79, 0.52, 0.15 * (1.0 - fall)), Color.TRANSPARENT, Color.TRANSPARENT,
	]))
	for i in 6:
		var puff := fposmod(time * 0.73 + float(i) / 6.0, 1.0)
		var smoke := center - Vector2(31.0 + puff * 117.0, 4.0 + puff * 50.0)
		mist(scenery.cemetery_art, canvas, clip, smoke, Vector2(33.0, 25.0) * (1.0 + puff),
			Color(0.18, 0.19, 0.25, (1.0 - puff) * fall * 0.67))
	scenery.helicopter(canvas, center, HELICOPTER_HEIGHT, time, pitch, Color("aab6d1"), false)

func paint_wreck(scenery, canvas: Node2D, contact: Vector2, ground: Vector2, age: float) -> void:
	var texture: Texture2D = scenery.art.helicopter
	var size := texture.get_size() * (HELICOPTER_HEIGHT / texture.get_height())
	var tumble := clampf(age / 0.83, 0.0, 1.0)
	var spot := contact + Vector2(-size.x * 0.37 + 34.0 * tumble,
		lerpf(-14.0, ground.y - contact.y - 12.0, tumble * tumble))
	canvas.draw_set_transform(spot, lerpf(0.66, 1.86, tumble))
	canvas.draw_texture_rect(texture, Rect2(-size * 0.5, size), false, Color("666579"))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_debris(art, canvas: Node2D, clip: Rect2, contact: Vector2, ground: Vector2,
		age: float, fire) -> void:
	var flash := exp(-age * 7.1)
	mist(art, canvas, clip, contact, Vector2(204.0, 142.0), Color(1.0, 0.39, 0.11, 0.65 * flash))
	mist(art, canvas, clip, contact, Vector2(96.0, 75.0), Color(1.0, 0.78, 0.45, 0.94 * flash))
	for i in 3:
		var phase := maxf(0.0, age - i * 0.076)
		var flame := contact.lerp(ground + Vector2(-22.0, -6.0), clampf(phase * 1.65, 0.0, 1.0))
		flame.x += (i - 1.0) * 19.0
		fire.paint_flame(canvas, Transform2D.IDENTITY, flame,
			(52.0 - i * 8.0) * exp(-phase * 0.68), phase * 13.0 + i,
			(1.0 - smoothstep(1.6, 3.45, phase)) * 0.81)
	for i in 13:
		var flight := age - float(i % 4) * 0.046
		if flight < 0.0:
			continue
		var outward := sin(i * 2.31)
		var at := contact + Vector2(outward * (23.0 + i * 5.9) * minf(flight, 1.35),
			-(18.0 + float(i % 4) * 11.0) * flight + 181.0 * flight * flight)
		at.y = minf(at.y, ground.y - 4.0 + sin(i * 0.97) * 4.0)
		if not clip.grow(23.0).has_point(at):
			continue
		var size := Vector2(8.0, 6.0) + Vector2(1.5, 1.1) * float(i % 6)
		var chip := Rect2(82 + i % 3 * 31, 757 + i % 4 * 29, 38, 28)
		canvas.draw_set_transform(at, minf(flight, 1.15) * (3.0 + i % 5) * outward)
		canvas.draw_texture_rect_region(tower, Rect2(-size * 0.5, size), chip, SHADE)
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
		if flight < 0.57:
			canvas.draw_line(at, at + Vector2(-outward * 5.0, -3.0),
				Color(1.0, 0.62, 0.29, (1.0 - flight / 0.57) * 0.85), 1.35, true)
	for i in 7:
		var drift := age - i * 0.13
		if drift < 0.0:
			continue
		var center := ground + Vector2(sin(i * 1.74) * (41.0 + drift * 30.0),
			-14.0 - drift * (28.0 + float(i % 3) * 8.0))
		var haze := sin(PI * smoothstep(0.0, 2.5, drift))
		mist(art, canvas, clip, center, Vector2(111.0 + drift * 34.0, 58.0 + drift * 23.0),
			Color(0.36, 0.33, 0.40, haze * 0.50))

func mist(art, canvas: Node2D, clip: Rect2, at: Vector2, size: Vector2, color: Color) -> void:
	if color.a > 0.005:
		art.draw_clipped(canvas, art.mist_texture(), Rect2(at - size * 0.5, size),
			color, clip.position.x, clip.end.x)
