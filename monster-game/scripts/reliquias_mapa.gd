extends RefCounted
## Imagens empacotadas diretamente para o leitor Android.
const Imagem=preload("res://scripts/progression_art.gd")
const OURO:=Color("ffca63")
const GELO:=Color("89faff")
const QUADROS:={
	"reliquias":[[108,31,478,576],[650,25,559,572],[28,723,575,438],[679,644,498,587]],
	"mascaras":[[5,39,400,348],[547,38,168,354],[858,109,375,195],[13,513,380,232],[423,456,404,324],[868,454,353,331],[49,870,322,317],[458,844,348,373],[845,914,400,239]],
	"lendas":[[28,8,285,291],[348,10,277,289],[664,12,275,288],[991,17,262,282],[21,323,281,277],[356,324,260,282],[650,322,282,276],[977,323,263,283],[42,635,258,286],[360,635,247,289],[669,635,252,286],[988,636,235,286],[17,948,274,284],[362,947,236,285],[655,949,268,285],[990,951,235,282]],
	"cinema":[[7,6,408,382],[422,57,409,328],[842,29,403,354],[11,426,401,405],[428,421,379,408],[872,425,346,382],[44,844,344,399],[434,839,398,390],[843,866,395,353]]
}
static var folhas:Dictionary={}
static func atlas(k:String)->Texture2D:
	if not folhas.has(k):
		var im:=Image.new()
		if im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/story_map/"+k+".png"))!=OK:return null
		im.generate_mipmaps()
		folhas[k]=ImageTexture.create_from_image(im)
	return folhas[k]

static func arte(c:Node2D,k:String,i:int,p:Vector2,h:float,r:=0.,espelho:=false,cor:=Color.WHITE)->void:
	var v:Array=QUADROS[k][i]
	var uv:=Rect2(v[0],v[1],v[2],v[3])
	var tam:=uv.size*(h/uv.size.y)
	c.draw_set_transform(p,r,Vector2(-1 if espelho else 1,1))
	c.draw_texture_rect_region(atlas(k),Rect2(-tam*.5,tam),uv,cor)
	c.draw_set_transform(Vector2.ZERO)

static func estrela(c:Node2D,p:Vector2,r:float,tom:Color)->void:
	var vertices:=PackedVector2Array()
	for i in 8:vertices.append(p+Vector2.from_angle(i*TAU/8.)*r*(1. if i%2==0 else .24))
	c.draw_colored_polygon(vertices,tom)

static func gema(c:Node2D,p:Vector2,h:float,t:float)->void:
	Imagem.light(c,p,Vector2(2.7,2.2)*h,Color("16c5ff",.42+.12*cos(t*6.)))
	arte(c,"reliquias",2,p,h,.065*sin(t*4.))
	var u:=fposmod(t*1.31,1.)
	estrela(c,p+Vector2(-.41+u*.76,-.29)*h,h*.32*sin(PI*u),Color("f5ffff"))

# Cada dupla ocupa seu próprio trecho. Os passeios invertem no fim da estrada.
const PASSEIOS:=[
	["lendas",0,520,561,688,520,59,.32],
	["lendas",1,931,394,1057,423,54,.46],
	["lendas",2,735,680,853,655,58,.54],
	["lendas",3,1222,444,1457,412,65,.5],
	["mascaras",0,315,138,611,127,63,.36],
	["mascaras",1,241,482,286,479,54,.33],
	["mascaras",2,108,445,156,479,22,.58],
	["mascaras",3,454,754,611,794,32,.62],
	["mascaras",4,1340,657,1435,622,62,.43],
	["mascaras",5,1410,639,1505,604,49,.43],
	["mascaras",6,831,577,901,574,54,.63],
	["mascaras",7,755,565,825,562,66,.63],
	["mascaras",8,1477,423,1477,423,33,.5],
	["cinema",2,1139,134,1337,180,53,.39],
	["cinema",3,888,197,795,206,43,.38],
	["cinema",4,1006,498,1072,491,51,.5],
	["cinema",5,1122,467,1122,467,36,0.],
	["cinema",6,1040,801,1040,801,47,0.],
	["cinema",7,1040,759,1040,759,42,.59],
	["cinema",8,118,752,197,770,45,.48]
]
static func povo(c:Node2D,a,t:float)->void:
	for j in PASSEIOS.size():
		var it:Array=PASSEIOS[j]
		var fase:=t*float(it[7])
		if not j in [8,9,10,11]:fase+=j*1.65
		var w:=.5+.5*sin(fase)
		var q:=Vector2(it[2],it[3]).lerp(Vector2(it[4],it[5]),w)
		var h:float=it[6]*a.scale
		var voa:=j in [4,5,6,7,9,13,14]
		var perna:=sin(t*8.6+j)
		if j==18:q.y+=17.*(1.-sin(fase))
		var p:Vector2=a.project(q)
		if not voa and j!=18:
			c.draw_set_transform(p,0.,Vector2(1.,.24))
			c.draw_circle(Vector2.ZERO,h*.44,Color("100a21",.38))
			c.draw_set_transform(Vector2.ZERO)
		var quadro:int=it[1]
		if it[0]=="lendas":quadro=quadro*4+posmod(floori(t*7.)+j,4)
		var parado:=j in [12,16,17]
		var balanco:=0. if parado else (.055*sin(2.4*t+j) if voa else .06*perna)
		p.y-=h*(.5+(0. if parado else (.12*sin(t*2.5+j) if voa else .04*absf(perna))))
		arte(c,it[0],quadro,p,h,balanco,not parado and cos(fase)*(it[4]-it[2])<0,Color("efe2fb",.93))
		if j==5:
			c.draw_line(p+Vector2(0,h*.47),p+Vector2(sin(t)*4,h*.84),Color("8a514e"),1.)
		if j==7:
			for i in 3:
				var r:=fposmod(t*1.21+i*.33,1.)
				c.draw_arc(p+Vector2(0,h*.41),r*h*.96,0.,PI,14,Color(GELO,(1.-r)*.41),1.5)
