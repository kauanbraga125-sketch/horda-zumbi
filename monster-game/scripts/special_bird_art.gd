extends RefCounted

const BASE := "res://assets/art/bird_powers/"
const PORTRAITS := {
	"carbono": ["carbono.webp.bin", Rect2(100,75,1350,935)],
	"dimitri": ["Dimitri_Voo_4.webp.bin", Rect2(0,0,269,287)],
	"estatica": ["Estatica_Voo.webp.bin", Rect2(0,0,340,242)],
	"lastro": ["Lastro_Voo.webp.bin", Rect2(0,0,288,288)],
	"turbina": ["turbina.webp.bin", Rect2(35,38,1470,955)],
}
static var portraits: Dictionary = {}

static func texture(path: String, mipmaps: bool = false) -> Texture2D:
	var image := Image.new()
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty() or image.load_webp_from_buffer(bytes) != OK:
		push_error("Não foi possível carregar o sprite " + path)
		return null
	if mipmaps:
		image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

static func paint(c: Node2D, id: String, at: Rect2, tint: Color) -> void:
	if not portraits.has(id):
		var spec: Array = PORTRAITS[id]
		var source := Image.new()
		if source.load_webp_from_buffer(FileAccess.get_file_as_bytes(BASE + id + "/" + str(spec[0]))) != OK:
			return
		var crop := source.get_region(spec[1])
		var height := mini(180,crop.get_height())
		crop.resize(roundi(float(crop.get_width()) * height / crop.get_height()),height,Image.INTERPOLATE_LANCZOS)
		portraits[id] = ImageTexture.create_from_image(crop)
	var tex: Texture2D = portraits[id]
	var size := tex.get_size()
	size *= minf(at.size.x / size.x,at.size.y / size.y)
	c.draw_texture_rect(tex,Rect2(at.get_center()-size*.5,size),false,tint)
