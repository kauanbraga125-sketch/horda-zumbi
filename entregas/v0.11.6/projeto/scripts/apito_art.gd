extends RefCounted

const FLIGHT = "res://assets/art/apito/flight.webp"
const POWER = "res://assets/art/apito/power.webp"
const WAVE = "res://assets/art/apito/wave.webp"
const BODY_HEIGHT = 54.0
const CELL = 128
const COLUMNS = 6
const FLIGHT_FRAMES = 72
const FLIGHT_FPS = 12.0
const POWER_FPS = 15.0
const READY_FRAMES = 14
const CALL_FRAMES = 33
const FINISH_FRAMES = 14
const READY_SECONDS = READY_FRAMES/POWER_FPS
const CALL_SECONDS = CALL_FRAMES/POWER_FPS
const FINISH_SECONDS = FINISH_FRAMES/POWER_FPS
const WINDUP = 10.0/POWER_FPS
const WAVE_SECONDS = .5
const WAVE_CELL = 192
const FLIGHT_CENTER = Vector2(124,115)/256.0
const POWER_CENTER = Vector2(124,123)/256.0
const FLIGHT_SCALE = 256.0/159.0
const POWER_SCALE = 256.0/178.0
static var atlases: Dictionary = {}

static func texture(path: String) -> Texture2D:
	if not atlases.has(path):
		var image = Image.new()
		var error = image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
		assert(error==OK,"Could not load Apito's sprite: "+path)
		atlases[path] = ImageTexture.create_from_image(image)
	return atlases[path]

static func warm() -> void:
	for path in [FLIGHT,POWER,WAVE]:texture(path)

static func draw_frame(c: Node2D,path: String,index: int,point: Vector2,size: float,center: Vector2,tint: Color = Color.WHITE) -> void:
	var tile = Rect2((index%COLUMNS)*CELL,floori(float(index)/COLUMNS)*CELL,CELL,CELL)
	c.draw_texture_rect_region(texture(path),Rect2(point-center*size,Vector2.ONE*size),tile,tint)

static func paint_flight(c: Node2D,point: Vector2,height: float,time: float,tint: Color = Color.WHITE) -> void:
	var index = posmod(floori(time*FLIGHT_FPS),FLIGHT_FRAMES)
	draw_frame(c,FLIGHT,index,point,height*FLIGHT_SCALE,FLIGHT_CENTER,tint)

static func paint_clip(c: Node2D,point: Vector2,age: float,start: int,length: int) -> void:
	var index = start+clampi(floori(age*POWER_FPS+.0001),0,length-1)
	draw_frame(c,POWER,index,point,BODY_HEIGHT*POWER_SCALE,POWER_CENTER)

static func paint_wave(c: Node2D,point: Vector2,age: float) -> void:
	if age<0 or age>=WAVE_SECONDS:return
	var i = mini(11,floori(age*24.0))
	var tile = Rect2((i%4)*WAVE_CELL,floori(float(i)/4)*WAVE_CELL,WAVE_CELL,WAVE_CELL)
	var origin = point+Vector2(20,-14)
	var size = 146.0
	c.draw_texture_rect_region(texture(WAVE),Rect2(origin-Vector2(35,96)/WAVE_CELL*size,Vector2.ONE*size),tile)
