extends RefCounted
## Figurinos de uma mesma civil. O comportamento e a captura continuam em HordeRun.
const Outline = preload("res://scripts/foreground_outline.gd")
const LABELS := ["CANTANDO", "SUSTO", "CORRIDA", "QUEDA / CAPTURA"]
const SONG := [0, 1, 2, 3, 2, 1]
const TAKEOFF := 0.80
const RUN_FPS := 16.0

const PRATA := [
	Rect2(59,8,167,289), Rect2(336,10,178,287), Rect2(614,11,199,285), Rect2(899,11,167,286),
	Rect2(64,313,156,269), Rect2(316,313,198,271), Rect2(605,309,174,242), Rect2(861,322,223,257),
	Rect2(36,595,199,250), Rect2(348,596,156,243), Rect2(602,591,177,253), Rect2(859,593,249,223),
	Rect2(58,857,164,257), Rect2(341,855,164,258), Rect2(601,853,179,260), Rect2(854,853,254,224),
	Rect2(16,1129,212,260), Rect2(288,1127,244,261), Rect2(573,1144,233,244), Rect2(844,1192,264,201),
]
const ONIX := [
	Rect2(57,1,176,301), Rect2(335,2,179,300), Rect2(609,2,202,300), Rect2(889,1,178,301),
	Rect2(38,303,185,282), Rect2(301,302,207,285), Rect2(579,303,202,254), Rect2(835,307,248,279),
	Rect2(14,585,208,259), Rect2(287,586,221,259), Rect2(558,586,223,258), Rect2(823,588,280,236),
	Rect2(8,847,213,268), Rect2(297,849,201,267), Rect2(559,848,223,268), Rect2(811,848,298,235),
	Rect2(6,1118,223,274), Rect2(271,1122,261,270), Rect2(535,1138,267,251), Rect2(818,1168,291,225),
]

# A coluna da cintura, em pixels do atlas, evita que a cauda do cabelo
# ou a mão que segura o microfone empurrem a personagem para o lado.
const WAIST := {
	"prata": [153, 429, 694, 976, 135, 382, 692, 973, 131, 415, 686, 972, 134, 414, 685, 967, 119, 397, 691, 944],
	"onix": [153, 426, 696, 973, 133, 389, 689, 969, 137, 416, 688, 967, 139, 416, 686, 965, 129, 402, 682, 935],
}
const POSES := {"prata": PRATA, "onix": ONIX}
const LIFT := [0,0,0,0, 0,0,16,0, 0,0,1,11, 0,0,1,11, 0,3,4,0]
var sheets := {}

func prepare(look: String) -> bool:
	if not POSES.has(look): return false
	if sheets.has(look): return sheets[look] != null
	var img := Image.new()
	var path := "res://assets/art/avenida/diva-" + look + ".webp"
	if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		sheets[look] = null
		return false
	# Corte resíduos de alfa na borda antes do filtro para telas pequenas.
	var data := img.get_data()
	var lut := PackedByteArray()
	for i in 256: lut.append(roundi(255.0 * smoothstep(30.,219.,i)))
	for i in range(3,data.size(),4):data[i]=lut[data[i]]
	img.set_data(img.get_width(),img.get_height(),false,Image.FORMAT_RGBA8,data)
	img.fix_alpha_edges()
	img.generate_mipmaps()
	sheets[look] = ImageTexture.create_from_image(img)
	return true

static func sample(e: Dictionary) -> int:
	if e.get("state", "normal") == "capture":
		# O agarre aéreo tem uma fase de aproximação antes da queda.
		return 16 + mini(3, int(HordeCaptureMotion.grip_progress(e) * 4.6))
	var age := maxf(0.0, float(e.get("woman_time", 0.0)))
	match e.get("woman_clip", "idle"):
		"startle":
			# A personagem pode já estar ao alcance visual no primeiro passo.
			if age < 0.34: return mini(3, int(age * 12.0))
			if age < 0.47: return 4
			if age < 0.58: return 5
			if age < 0.70: return 6
			if age < TAKEOFF: return 7
			age -= TAKEOFF
		"run":
			age += 1.0 - TAKEOFF
		_:
			return SONG[int(age * 6.0) % SONG.size()]
	return 8 + int(age * RUN_FPS) % 8

# A bancada usa o mesmo relógio de poses do jogo. Segura o último desenho
# da queda por um instante para permitir conferir os pés e o microfone.
static func preview(look: String, action: int, clock: float) -> Dictionary:
	var e := {"singer_look":look, "woman_clip":"idle", "woman_time":clock}
	match action:
		1:
			e.woman_clip = "startle"
			e.woman_time = fposmod(clock, 1.20) * 0.80
		2:
			e.woman_clip = "run"
		3:
			e.state = "capture"
			e.capture_duration = 0.62
			e.capture_left = maxf(0.0, 0.62 - fposmod(clock, 1.04))
	return e

func paint(c: Node2D, e: Dictionary, foot: Vector2, height: float, tint: Color, angle: float) -> bool:
	var look := str(e.singer_look)
	if not prepare(look): return false
	var f := sample(e)
	var src: Rect2 = POSES[look][f]
	var origin := Vector2(float(WAIST[look][f]), src.end.y - 3.0)
	var scale := height / (283.0 if look == "prata" else 295.0)
	var at := (foot - Vector2(0, float(LIFT[f]) * height / 104.0)).round()
	var face := -1.0 if e.get("woman_reverse", false) else 1.0
	c.draw_set_transform(at, angle, Vector2(face, 1.0))
	var dest := Rect2(((src.position - origin) * scale).round(), (src.size * scale).round())
	Outline.region(c, sheets[look], dest, src, tint)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	return true
