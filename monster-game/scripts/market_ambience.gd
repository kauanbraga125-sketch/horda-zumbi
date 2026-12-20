extends RefCounted

const SHADER = preload("res://scripts/market_ambience.gdshader")
const OBJECTS := "res://assets/art/mercado_objetos/balcao.webp"
const UPGRADES := "res://assets/art/mercado_melhorias/oficina.webp"
const SHOWROOM := "res://assets/art/mercado_acessorios/mostruario.webp"
const REWARDS := "res://assets/art/mercado_recompensas/vitrines.webp"
const PLATES := [OBJECTS, UPGRADES, SHOWROOM, REWARDS]
const OBJECTS_PROPS := {
	"candles": [Vector3(365, 708, 26), Vector3(388, 719, 34), Vector3(412, 766, 24)],
	"pumpkins": [Vector2(95, 800), Vector2(1723, 749)],
	"lanterns": [Vector2(1119, 245), Vector2(-100, -100)],
	"cloth_roof": Vector4(596, -25, 1060, 119),
	"cloth_counter": Vector4(540, 788, 1190, 940),
	"curtain_left": Vector4(1028, 105, 1154, 480),
	"curtain_right": Vector4(1432, 104, 1535, 480),
	"mist_edges": Vector2(353, 1647),
}
const UPGRADE_PROPS := {
	"candles": [Vector3(353, 710, 28), Vector3(369, 718, 40), Vector3(406, 767, 25)],
	"pumpkins": [Vector2(101, 801), Vector2(1740, 741)],
	"lanterns": [Vector2(1321, 266), Vector2(-100, -100)],
	"cloth_roof": Vector4(596, -28, 1184, 130),
	"cloth_counter": Vector4(548, 775, 1188, 941),
	"curtain_left": Vector4(1280, 156, 1433, 440),
	"curtain_right": Vector4(1516, 167, 1652, 466),
	"mist_edges": Vector2(355, 1682),
}
const REWARD_PROPS := {
	"candles": [Vector3(369, 720, 26), Vector3(1051, 471, 25), Vector3(1066, 483, 13),
		Vector3(1282, 476, 22), Vector3(1503, 477, 24), Vector3(1630, 742, 25), Vector3(1615, 787, 20)],
	"pumpkins": [Vector2(103, 738), Vector2(1721, 774)],
	"lanterns": [Vector2(432, 254), Vector2(1636, 254)],
	"cloth_roof": Vector4(540, -24, 1588, 149),
	"cloth_counter": Vector4(536, 786, 1436, 934),
	"curtain_left": Vector4(459, 511, 915, 788),
	"curtain_right": Vector4(-140, -140, -40, -40),
	"mist_edges": Vector2(404, 1658),
}

var sprite: Sprite2D
var material: ShaderMaterial
var scenery: Array[Texture2D] = [null, null, null, null]
var scene := -1
var fitted := Rect2()

func attach(parent: Node2D) -> void:
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.z_index = -3
	sprite.hide()
	material = ShaderMaterial.new()
	material.shader = SHADER
	sprite.material = material
	parent.add_child(sprite)

func sync(g, wanted: int) -> void:
	var visible: bool = g.screen == "market"
	sprite.visible = visible
	if not visible:
		return
	var view: Rect2 = g.full_rect()
	if wanted != scene:
		activate(wanted)
		fitted = Rect2()
	if fitted != view:
		fitted = view
		var size := sprite.texture.get_size()
		sprite.scale = view.size / size
		sprite.position = view.position
	material.set_shader_parameter("clock", float(g.ui_time))

func treasure(light: Vector2) -> void:
	material.set_shader_parameter("treasure_light", light.x)
	material.set_shader_parameter("chest_recoil", light.y)

func activate(wanted: int) -> void:
	scene = wanted
	if scenery[scene] == null:
		var image := Image.new()
		var path: String = PLATES[scene]
		var result := image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
		assert(result == OK, "Cenário do Mercado ausente: " + path)
		scenery[scene] = ImageTexture.create_from_image(image)
	sprite.texture = scenery[scene]
	var props := UPGRADE_PROPS
	if scene == 0:
		props = OBJECTS_PROPS
	elif scene == 3:
		props = REWARD_PROPS
	if scene == 2:
		props = props.duplicate()
		props.curtain_left = Vector4(-140, -140, -40, -40)
		props.curtain_right = Vector4(1455, 155, 1652, 424)
	material.set_shader_parameter("rewards", scene == 3)
	material.set_shader_parameter("artwork_size", sprite.texture.get_size())
	for parameter in props:
		match parameter:
			"candles":
				var flames := PackedVector3Array(props[parameter])
				material.set_shader_parameter("candle_count", flames.size())
				flames.resize(7)
				material.set_shader_parameter(parameter, flames)
			"pumpkins", "lanterns": material.set_shader_parameter(parameter, PackedVector2Array(props[parameter]))
			_: material.set_shader_parameter(parameter, props[parameter])
