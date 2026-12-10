extends RefCounted
## The coin positions come from the opaque pixels of each object's own sprite.

const PITCH := 17.5
const STRIPS := 14
const SHADOW_GOLD := Color("523924")
const TOP_GOLD := Color("fff4c3")

var silhouettes: Dictionary = {}

static func release_at(beat: Dictionary) -> float:
	if beat.jackpot:
		return 0.86
	return 0.62 if beat.object == "bomb" else 0.76

func silhouette(kind: String, texture: Texture2D, size: Vector2, mirrored: bool) -> Dictionary:
	if silhouettes.has(kind):
		return silhouettes[kind]
	var sprite := texture as AtlasTexture
	var image := sprite.atlas.get_image() if sprite != null else texture.get_image()
	if image == null or image.is_empty():
		return {}
	if image.is_compressed() and image.decompress() != OK:
		return {}
	var crop := Rect2i(sprite.region) if sprite != null else Rect2i(Vector2i.ZERO, image.get_size())
	var columns := maxi(4, roundi(size.x / PITCH))
	var rows := maxi(4, roundi(size.y / (PITCH * 0.86)))
	var grid := Vector2(columns, rows)
	var frame := Vector2(crop.size)
	var stamps := PackedVector4Array()
	for x in columns:
		for y in rows:
			var u := (float(x) + (0.71 if y % 2 == 0 else 0.29)) / grid.x
			var uv := Vector2(u, (float(y) + 0.5) / grid.y)
			if mirrored:
				uv.x = 1.0 - uv.x
			var inside := 0.0
			var light := 0.0
			for offset: Vector2 in [Vector2.ZERO, Vector2(-0.24, 0), Vector2(0.24, 0), Vector2(0, -0.24), Vector2(0, 0.24)]:
				var sample := Vector2i((uv + offset / grid) * frame)
				var pixel := crop.position + sample.clamp(Vector2i.ZERO, crop.size - Vector2i.ONE)
				var ink := image.get_pixelv(pixel)
				var value := ink.r * 0.32 + ink.g * 0.52 + ink.b * 0.16
				# Preserve depth in windows and tires when the original colors go away.
				value *= 1.0 - 0.66 * smoothstep(0.07, 0.43, ink.b - ink.r)
				inside += ink.a
				light += value * ink.a
			if inside >= 2.75:
				stamps.append(Vector4(u, uv.y, light / inside, inside / 5.0))
	var data := {"stamps": stamps, "pitch": size / grid}
	silhouettes[kind] = data
	return data

func paint(g, beat: Dictionary, centre: Vector2, age: float) -> void:
	var kind := str(beat.object)
	var vehicle := MonsterCatalog.VEHICLES.has(kind)
	var texture: Texture2D = g.art.vehicle(kind) if vehicle else g.art.props[0]
	var size := Vector2(beat.width, beat.height)
	if not vehicle:
		size.x = size.y * texture.get_size().aspect()
	var mirrored: bool = vehicle and MonsterCatalog.VEHICLES[kind].reverse
	var data := silhouette(kind, texture, size, mirrored)
	var rolls: bool = vehicle and not beat.jackpot
	var action := smoothstep(0.0, 0.31, age) if rolls else 0.0
	var angle := lerpf(float(beat.tilt), PI, action)
	var centre_y := float(beat.floor_y) - size.y * 0.5
	if rolls:
		var extent := absf(cos(angle)) * size.y * 0.48 + absf(sin(angle)) * size.x * 0.43
		centre_y = minf(centre_y, float(beat.floor_y) - extent)
	var shove := (102.0 if beat.jackpot and vehicle else 31.0) * smoothstep(0.07, 0.48, age)
	var body := Transform2D(angle, Vector2(centre.x + shove, centre_y))
	var mint_at := 0.19 if rolls else 0.026
	var sweep := 0.36 if beat.jackpot else 0.24
	var c: Node2D = g.paint_target
	paint_original(c, texture, body, size, mirrored, age - mint_at, sweep)
	if not data.is_empty():
		paint_coins(c, g.art.items[1], beat, body, size, age, mint_at, sweep, data)
	c.draw_set_transform(Vector2.ZERO)

func paint_original(c: Node2D, texture: Texture2D, body: Transform2D, size: Vector2,
		mirrored: bool, age: float, sweep: float) -> void:
	if age > sweep + 0.16:
		return
	var source := texture.get_size()
	var tile := Vector2(size.x / STRIPS, size.y)
	for strip in STRIPS:
		var u := float(strip) / STRIPS
		var t := age - u * sweep
		var fade := 1.0 - smoothstep(0.045, 0.155, t)
		if fade <= 0.001:
			continue
		var tone := smoothstep(0.0, 0.076, t)
		var tint := Color(tone, 162.0 / 255.0, 224.0 / 255.0, fade) if tone > 0.001 else Color.WHITE
		var at := body * Vector2((u - 0.5) * size.x + tile.x * 0.5, 0.0)
		var source_strip := STRIPS - 1 - strip if mirrored else strip
		c.draw_set_transform(at, body.get_rotation(), Vector2(-1.0 if mirrored else 1.0, 1.0))
		c.draw_texture_rect_region(texture, Rect2(-tile * 0.5, tile + Vector2(0.22, 0)),
			Rect2(source.x * float(source_strip) / STRIPS, 0, source.x / STRIPS, source.y), tint)

func paint_coins(c: Node2D, coin: Texture2D, beat: Dictionary, body: Transform2D, size: Vector2,
		age: float, mint_at: float, sweep: float, data: Dictionary) -> void:
	var stamps: PackedVector4Array = data.stamps
	var pitch: Vector2 = data.pitch
	var payout := mini(int(beat.amount), 16)
	var release := release_at(beat)
	var flash_x := fposmod((age - mint_at) * 1.18, 1.35) - 0.14
	for i in stamps.size():
		var stamp := stamps[i]
		var mint_age := age - mint_at - stamp.x * sweep
		var formed := smoothstep(0.012, 0.13, mint_age)
		if formed <= 0.001:
			continue
		var next_paid := int(float(i + 1) * payout / stamps.size())
		var paid := next_paid > int(float(i) * payout / stamps.size())
		var drift := maxf(0.0, age - release - stamp.x * 0.18 - float(i % 3) * 0.024)
		var alpha := formed * (1.0 - smoothstep(0.18, 0.70 if paid else 0.42, drift))
		if alpha <= 0.001:
			continue
		var at := body * ((Vector2(stamp.x, stamp.y) - Vector2(0.5, 0.5)) * size)
		var wave := 1.0 - smoothstep(0.0, 0.107, absf(stamp.x - 0.21 * stamp.y - flash_x))
		var lean := (float(i % 7) - 3.0) * 0.027
		var vel := Vector2(84.0 * (stamp.x - 0.41) + 34.0 * sin(float(i) * 4.2),
			-72.0 - 66.0 * (1.0 - stamp.y) - float(i % 4) * 13.0)
		if paid:
			vel += Vector2(28.0, -100.0 - float(i % 4) * 18.0)
		at += vel * drift + Vector2(0.0, 222.0 * drift * drift)
		var shine := clampf(stamp.z * 1.34 + wave * 0.33 + smoothstep(0.0, 0.14, drift) * 0.31, 0.0, 1.0)
		var tint := SHADOW_GOLD.lerp(TOP_GOLD, shine)
		var flip := smoothstep(0.03, 0.19, drift)
		var diameter := minf(pitch.x, pitch.y * 1.06) * lerpf(0.72, 1.16, stamp.w)
		var dimensions := Vector2(0.97 - flip * 0.59 * absf(sin(drift * 20.0 + float(i))),
			1.02 + (0.45 * flip if paid else 0.0)) * diameter * (0.69 + 0.31 * formed)
		if paid and drift > 0.04:
			c.draw_set_transform(Vector2.ZERO)
			c.draw_line(at - (vel + Vector2(0.0, drift * 444.0)).normalized() * 21.0,
				at, Color(TOP_GOLD, alpha * 0.48), 2.0, true)
		c.draw_set_transform(at, body.get_rotation() + lean + drift * (3.6 if i % 2 == 0 else -2.9))
		c.draw_texture_rect(coin, Rect2(-dimensions * 0.5, dimensions), false, Color(tint, alpha))
