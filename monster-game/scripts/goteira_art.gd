extends RefCounted

const FLIGHT = "res://assets/art/goteira/flight.webp"
const POWER = "res://assets/art/goteira/power.webp"
const WAVE = "res://assets/art/goteira/wave.webp"
const BODY_HEIGHT = 54.0
const CAST_SECONDS = 1.8
const ACTION_SECONDS = 3.6
const WAVE_SECONDS = .5
const CELL = 128
const COLUMNS = 6
const FLIGHT_FPS = 12.0
const FLIGHT_FRAMES = 72
const POWER_FPS = 15.0
const POWER_FRAMES = 54
const WAVE_CELL = 192
const WAVE_FPS = 24.0
const FLIGHT_CENTER = Vector2(112,103)/256.0
const POWER_CENTER = Vector2(131,114)/256.0
const BUTTON_AT_CAST = Vector2(187,142)/256.0
# The visible alpha spans about 157 and 188 source pixels in these atlases.
const FLIGHT_SCALE = 256.0/157.0
const POWER_SCALE = 256.0/188.0
static var atlases: Dictionary = {}

static func texture(path: String) -> Texture2D:
	if not atlases.has(path):
		var image = Image.new()
		var error = image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
		assert(error==OK,"Could not load Goteira's sprite: "+path)
		atlases[path] = ImageTexture.create_from_image(image)
	return atlases[path]

static func warm() -> void:
	for path in [FLIGHT,POWER,WAVE]:
		texture(path)

static func paint(c: Node2D,path: String,index: int,point: Vector2,extent: float,anchor: Vector2,tint: Color = Color.WHITE) -> void:
	var tile = Rect2((index%COLUMNS)*CELL,floori(float(index)/COLUMNS)*CELL,CELL,CELL)
	c.draw_texture_rect_region(texture(path),Rect2(point-anchor*extent,Vector2.ONE*extent),tile,tint)

static func paint_flight(c: Node2D,point: Vector2,height: float,time: float,tint: Color = Color.WHITE) -> void:
	var index = posmod(floori(time*FLIGHT_FPS),FLIGHT_FRAMES)
	paint(c,FLIGHT,index,point,height*FLIGHT_SCALE,FLIGHT_CENTER,tint)

static func paint_power(c: Node2D,point: Vector2,age: float) -> void:
	var index = clampi(floori(age*POWER_FPS+.0001),0,POWER_FRAMES-1)
	paint(c,POWER,index,point,BODY_HEIGHT*POWER_SCALE,POWER_CENTER)

static func button_point(point: Vector2) -> Vector2:
	return point+(BUTTON_AT_CAST-POWER_CENTER)*(BODY_HEIGHT*POWER_SCALE)

static func paint_wave(c: Node2D,origin: Vector2,age: float,radius: float) -> void:
	if age<0 or age>=WAVE_SECONDS:return
	var index = mini(11,floori(age*WAVE_FPS))
	var tile = Rect2((index%4)*WAVE_CELL,floori(float(index)/4)*WAVE_CELL,WAVE_CELL,WAVE_CELL)
	var side = radius*WAVE_CELL/82.0
	c.draw_texture_rect_region(texture(WAVE),Rect2(origin-Vector2.ONE*side*.5,Vector2.ONE*side),tile)
