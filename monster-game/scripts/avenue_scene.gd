extends Node2D
## A simulação fica congelada nas cenas. Os cortes preservam o tempo original
## da trilha de Lia e entregam o controle na mesma posição, mesmo ao pular.
enum Clip { APITO, BLOQUEIO, ESTACAO, BADALADA, PORTAO }
const INICIO := [0.0,31.76,40.5]
const FIM := [24.7,37.07,50.4]
const SIZE := Vector2(1280,720)
const CENTRO := SIZE * 0.5
const TELA := Rect2(Vector2.ZERO, SIZE)
const I := Transform2D.IDENTITY
const BRANCO := Color.WHITE
const OURO := Color("ffcc74")
const AZUL := Color("a6dcff")
const FRIO := Color("b9c9ef")
const NOITE := Color("090f22")
const FALA := [
	[0.64, 2.02, "LIA", "Esperem!", "ffcb81"],
	[2.18, 5.30, "LIA", "Na feira, eu chamava meu pai com esse apito.", "ffcb81"],
	[5.43, 7.53, "LIA", "Dois curtos e um longo.", "ffcb81"],
	[7.72, 10.15, "LIA", "Ele sempre me achava.", "ffcb81"],
	[10.48, 12.95, "ESQUELETO", "Eu até soprava, mas… cadê o pulmão?", "efbaff"],
	[15.88, 17.60, "VIGIA", "Lia?", "ffc49e"],
	[17.82, 19.69, "VOZ NO RÁDIO", "Pai! Eles roubaram meu apito!", "ff9082"],
	[19.79, 21.93, "VOZ NO RÁDIO", "Estão me levando pela avenida!", "ff9082"],
	[22.84, 24.96, "VIGIA", "Devolvam a minha filha!", "ffc49e"],
	[31.96, 34.03, "ESQUELETO", "A avenida tá fechada!", "efbaff"],
	[34.27, 36.93, "ZUMBI", "O fio da torre… passa por baixo!", "cef492"],
	[40.91,42.89,"ALTO-FALANTE","Pai! Eles roubaram meu apito!", "ff9082"],
	[43.07,44.98,"ALTO-FALANTE","Pai! Eles roubaram meu apito!", "ff9082"],
	[45.16,47.58,"ESQUELETO","A mesma frase, de novo! É uma gravação!", "efbaff"],
	[47.77,50.18,"ZUMBI","É a estação. Vamos pelos telhados!", "cef492"]
]

var t := 0.0
var clip := Clip.APITO
var sprites := {}
var brilho: Texture2D
var bordas: Texture2D
var fala: Font
var titulo: Font
var grade := I
var pilha: Array[Transform2D] = []
var area := TELA

func begin(g, part: int) -> void:
	clip = part
	t = INICIO[clip]
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	show_behind_parent = true
	var art = g.scenery.avenue
	var ids := ["estacao"]
	art.setup(g.scenery)
	sprites["vapor-da-arrancada"] = art.van.exhaust
	if clip == Clip.APITO:
		ids = ["lia","window","hero","ossos","radio","zumbi","zumbi_parado","esqueleto","esqueleto_parado"]
		for k in ["praca-da-torre","lia-na-torre"]:
			sprites[k] = g.scenery.cemetery_art.landscape("historia/ultima-badalada/"+k)
		for k in ["reacao","apito","esteira-de-espuma"]: sprites[k] = art.tex[k]
		sprites["caminhonete-roda"] = art.van.wheel
		sprites["caminhonete-carroceria"] = art.van.chassis
		sprites["farol-na-chuva"] = art.van.lights
		sprites["relogio-de-painel"] = art.van.midnight_art.clock
	elif clip == Clip.BLOQUEIO:
		ids = ["roadblock","policial","guarda"]
		sprites["fumaca-da-galeria"] = art.tex["fumaca-da-galeria"]
	for k in ids: sprites[k] = art.picture(k)
	fala = fonte("Lora",590)
	titulo = fonte("Cinzel",680)
	brilho = radial(false)
	bordas = radial(true)
	area = g.full_rect()
	var key := "estacao" if clip==Clip.ESTACAO else "tema"
	if not g.sound.clips.has(key):
		g.sound.clips[key] = AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://assets/audio/avenida/"+key+".bin"))

func music(sound) -> void:
	sound.set_music("estacao" if clip==Clip.ESTACAO else "tema")
	if clip==Clip.BLOQUEIO: sound.music.seek(INICIO[clip])

func advance(dt:float) -> bool:
	t+=dt
	queue_redraw()
	return t>=FIM[clip]

func skip() -> void:
	t = FIM[clip]

func fonte(familia: String, peso: int) -> Font:
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/"+familia+"-Variable.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): peso}
	return f

func radial(invertido: bool) -> GradientTexture2D:
	var g := GradientTexture2D.new()
	g.width = 512
	g.height = 400 if invertido else 512
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5,0.5)
	g.fill_to = Vector2(1,1 if invertido else 0.5)
	var r := Gradient.new()
	r.offsets = PackedFloat32Array([0,.21,.42,.65,.86,1])
	r.colors = PackedColorArray([Color(BRANCO,0),Color(BRANCO,0),Color(BRANCO,.03),Color(BRANCO,.19),Color(BRANCO,.50),Color(BRANCO,.8)] if invertido else [BRANCO,Color(BRANCO,.70),Color(BRANCO,.35),Color(BRANCO,.112),Color(BRANCO,.017),Color(BRANCO,0)])
	g.gradient = r
	return g

func em(p: Vector2, k:=1.0, ang:=0.0, sy:=1.0, centro:=Vector2.ZERO) -> void:
	pilha.push_back(grade)
	grade = grade * Transform2D(ang,Vector2(k,k*sy),0,p).translated_local(-centro)
	draw_set_transform_matrix(grade)

func volta() -> void:
	grade = pilha.pop_back()
	draw_set_transform_matrix(grade)

func camera(foco: Vector2, k: float, desloc:=Vector2.ZERO, ang:=0.0) -> void:
	em(CENTRO+desloc,k,ang,1.0,foco)

func imagem(id: String, p: Vector2, s: Vector2, cor:=BRANCO) -> void:
	draw_texture_rect(sprites[id],Rect2(p-s*.5,s),false,cor)

func faixa(id: String, r: Rect2, uv: Rect2, cor:=BRANCO) -> void:
	draw_texture_rect_region(sprites[id],r,uv,cor)

func luz(p: Vector2, raio: float, cor: Color, alfa: float, y:=1.0) -> void:
	if alfa <= .001: return
	var d := Vector2(raio,raio*y)
	draw_texture_rect(brilho,Rect2(p-d,d*2),false,Color(cor,alfa))

func centelha(p: Vector2, raio: float, intensidade: float, cor:=OURO, rot:=0.0) -> void:
	if intensidade < .01: return
	em(p,raio,rot)
	luz(Vector2.ZERO,2.7,cor,intensidade*.60)
	for i in 4:
		em(Vector2.ZERO,1.0,i*PI/2)
		draw_colored_polygon(PackedVector2Array([Vector2(-.092,0),Vector2(0,1 if i%2==0 else .71),Vector2(.092,0)]),Color("fff8cb",intensidade))
		volta()
	draw_circle(Vector2.ZERO,.093,Color(BRANCO,intensidade))
	volta()

func pulso(a: float, b: float, c: float, d: float, valor: float) -> float:
	return smoothstep(a,b,valor)*(1.0-smoothstep(c,d,valor))

func choque(inicio: float, dur: float, pot: float) -> Vector2:
	var u := clampf((t-inicio)/dur,0,1)
	return Vector2(sin(96*t),sin(131*t))*pot*pow(1-u,2)*smoothstep(0,.024,u)

func agua(p: Vector2, r: float, cor: Color, achat:=.17) -> void:
	em(p,1,0,achat)
	draw_arc(Vector2.ZERO,r,0,TAU,32,cor,1.65,true)
	volta()

func chuva(n: int, vel:=1.0, vento:=.17, alpha:=.21, compr:=1.0) -> void:
	for i in n:
		var v := (462.0+i*39%755)*vel
		var q := Vector2(fposmod(1327*i+81-t*v*vento,1500)-86,fposmod(i*271+t*v,832)-68)
		var cauda := (6.0+i*23%18)*compr
		draw_line(q,q+Vector2(-vento,1)*cauda,Color("bee4ff",alpha*(.39+i%9*.076)),.86 if i%4 else 1.36,true)

func pingos(y0:=576, profundidade:=104, num:=30) -> void:
	for i in num:
		var u := fposmod(i*.2147+t*(1.19+i%11*.14),1)
		var p := Vector2((103*i+43)%1296,y0+i*101%profundidade)
		agua(p,3+u*(9+i%15),Color("b6d9fa",.26*(1-u)))
		if u < .36:
			draw_line(p-Vector2(0,u*10),p+Vector2(2,-u*18),Color("cdeafb",.54-u),1.4,true)

func bruma(y: float, speed:=24.0, opac:=.17) -> void:
	for i in 6:
		var p := Vector2(fposmod(i*313+t*(speed+i*2),1848)-274,y+i*23%46)
		imagem("vapor-da-arrancada",p,Vector2(610,82+i*13%42),Color("aac4ee",opac))

func ator(id: String, p: Vector2, altura: float, f: float, cor:=BRANCO, ang:=0.0, flip:=false) -> void:
	var i := maxi(0,floori(f))
	var k := altura/191.0
	em(p,k,ang)
	if flip:
		grade = grade.scaled_local(Vector2(-1,1))
		draw_set_transform_matrix(grade)
	faixa(id, Rect2(-192,-278,384,320),Rect2(384*(i%6),floori(i/6.0)*320,384,320),cor)
	volta()

func sombra(p: Vector2, w: float, a:=.87) -> void:
	luz(p,w,Color("000418"),a,.135)

func respingo(p: Vector2, h: float, rel: float, op:=.82) -> void:
	for i in 12:
		var u := fposmod(rel*2.7+i*.23,1)
		var pt := p+Vector2((-42-i%6*22)*u,-(7+i*7%32)*4*u*(1-u))*h
		draw_line(pt,pt+Vector2(5,5-10*u)*h,Color("d2f3ff",(1.0-u)*op),h*1.98,true)
# Poses individuais têm referências no cinto. Os quadros não são interpolados entre si.
func atlas(id: String, i: int, cintura: Vector2, pivo: Vector2, k: float, r: float, sy:=1.0, cor:=BRANCO) -> void:
	var sz := (sprites[id] as Texture2D).get_size()*.5
	var origem := Vector2(i%2,floori(i/2.0))*sz
	if id=="reacao" and i>1:
		if i==3:
			origem.x -= 19
			sz.x += 19
		else: sz.x -= 19
	em(cintura,k,r,sy,pivo)
	faixa(id,Rect2(Vector2.ZERO,sz),Rect2(origem,sz),cor)
	volta()

func apito(p: Vector2, w: float, r: float, flash:=0.0) -> void:
	em(p,w/400,r)
	luz(Vector2.ZERO,278,OURO,.22,.6)
	imagem("apito",Vector2.ZERO,Vector2(400,200))
	centelha(Vector2(-9,-56),60,flash,Color("ffffcd"),-.4*r)
	volta()

func praca() -> void:
	imagem("praca-da-torre",CENTRO,SIZE)
	var janela := Vector2(947.6,366)
	var v := .88+.1*sin(7*t)
	luz(Vector2(947,282),102,OURO,.17)
	luz(janela+Vector2(0,46),37,OURO,.62*v,2.65)
	draw_colored_polygon(PackedVector2Array([janela,janela+Vector2(8,16),janela+Vector2(8,80),janela+Vector2(-8,80),janela+Vector2(-8,16)]),Color("ffc46f",v))
	var ponto := janela+Vector2(1.4*sin(5*t),38+sin(4*t))
	draw_circle(ponto,4.4,Color("3c2430"))
	draw_line(ponto+Vector2(0,6),janela+Vector2(0,79),Color("482530"),10,true)
	draw_line(ponto+Vector2(0,10),ponto+Vector2(-8,-2+2*sin(8*t)),Color("462530"),2.9,true)
	for p in [Vector2(117,441),Vector2(390,498),Vector2(806,507),Vector2(1130,511)]:
		luz(p,90,OURO,.28+.04*sin(t*7+p.x))
	bruma(539)
	pingos(620,81)

func chamada() -> void:
	var k := 1.0+.35*smoothstep(.08,2.19,t)
	var alvo := CENTRO.lerp(Vector2(880,469),smoothstep(.05,2.45,t))
	camera(alvo,k)
	praca()
	var u := smoothstep(0,.82,t)
	for i in 2:
		var pe := Vector2(274+155*i+u*117,629-i*6)
		var id := "esqueleto" if i==0 else "zumbi"
		var corre := t < .72-i*.16
		if not corre: id+="_parado"
		var quad := fposmod(t*(29 if corre else 9),[36,16,15,24][i+(0 if corre else 2)])
		var h := 148-i*14.0
		var rot := -.07*u*sin(PI*clampf((t-.55)/1.84,0,1))
		em(pe,1,0,-.44)
		ator(id,Vector2.ZERO,h,quad,Color("87aed6",.23),rot)
		volta()
		sombra(pe,110)
		ator(id,pe,h,quad,Color("e9e6ff"),rot)
		if corre: respingo(pe,.61,t)
	volta()
	chuva(230)
	luz(Vector2(110,77),541,AZUL,.091)

# Rotação limitada ao miolo vazado da engrenagem, atrás do peitoril.
func engrenagem() -> void:
	var xy := Vector2(448,126)
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	var theta := (floorf(t*4)+smoothstep(.0,.48,fposmod(t*4,1)))*TAU/120
	for i in 68:
		var a := Vector2.from_angle(i*TAU/68)
		vertices.append(xy+a*104)
		uv.append((xy+a.rotated(theta)*104)/SIZE)
	draw_polygon(vertices,PackedColorArray([Color("ddd5c9")]),uv,sprites.window)

func janela() -> void:
	var chamada_inicial := smoothstep(1.82,3.15,t)
	var close := pulso(3.24,5.12,5.80,7.12,t)
	var recuo := pulso(6.68,7.33,7.38,7.68,t)
	var gesto := smoothstep(7.36,7.73,t)
	var mira := Vector2(642+21*chamada_inicial-56*gesto,339-27*chamada_inicial+72*close)
	camera(mira,1.10+.13*chamada_inicial+.67*close-.15*gesto,Vector2.ZERO,.011*recuo)
	imagem("window",CENTRO,SIZE)
	engrenagem()
	luz(Vector2(1052,226),166,OURO,.13+.041*sin(9*t))
	luz(Vector2(958,111),254,Color("ffac57"),.35+.036*sin(22*t))
	luz(Vector2(572,235),376,Color("ff9948"),.14)
	for i in 48:
		var p := Vector2(278+fposmod(53*i+t*18,790),572-fposmod(i*127+t*(16+i%9),530))
		draw_circle(p,1+i%3*.47,Color("ffe6a7",.21+.15*sin(i*3+t*2)),true,-1,true)
	var pose := 0 if t<3.09 else (1 if t<6.91 else (2 if t<7.52 else 3))
	var piv: Vector2 = [Vector2(323,593),Vector2(330,596),Vector2(376,595),Vector2(338,598)][pose]
	var aceno := sin(PI*smoothstep(2.83,3.42,t))
	var p := Vector2(667+6*sin(3*t)+21*recuo-56*gesto,613+6*sin(t*3.4)-20*recuo+14*gesto+21*aceno)
	var r := .025*sin(3.1*t)+.114*recuo-.139*gesto
	var esc := .984
	var sy := 1.0+.012*sin(t*3.12)+.018*absf(sin(t*10))*(1.0 if pose==0 else .25)-.013*aceno
	atlas("lia",pose,p,piv,esc,r,sy,Color("ffeae0"))
	if pose==1:
		var ponto := Transform2D(r,Vector2(esc,esc*sy),0,p)*(Vector2(366,394)-piv)
		luz(ponto,112,Color("ffbf56"),.22)
		centelha(ponto+Vector2(-4,-9),31,pulso(3.82,4.24,4.32,4.68,t),BRANCO,t*.83)
	if pose==2:
		var ponta := Transform2D(r,Vector2(esc,esc*sy),0,p)*(Vector2(183,292)-piv)
		centelha(ponta,24,pulso(6.96,7.24,7.28,7.55,t))
	if pose==3:
		var u := clampf((t-7.52)/.65,0.,1.)
		var xy := Vector2(400-436*u,468-941*u+797*u*u)
		apito(xy,70+206*u,-1.12+6.9*u,.43)
	faixa("window",Rect2(0,591,1280,129),Rect2(0,772.41,1672,168.59))
	for i in 20:
		var u := fposmod(i*.237+2*t,1)
		agua(Vector2((i*127)%1280,604+i%3),12*u,Color("dffaff",.42*(1-u)))
	luz(Vector2(952,148),328,OURO,.084)
	volta()
	chuva(86,1.2,.23,.19,1.46)
	luz(Vector2(46,220),260,AZUL,.12,1.55)

func arremesso() -> void:
	var u := (t-7.97)/.95
	camera(Vector2(772,224+240*u),1.81-.13*u,Vector2.ZERO,-.13+.14*u)
	praca()
	volta()
	draw_rect(TELA,Color("0a1126",.42))
	chuva(232,.68,.14,.27,1.28)
	var p := Vector2(914-594*u,273+287*u-133*4*u*(1-u))
	var r := -1.6+u*TAU*1.40
	var w := 220+179*sin(u*PI)
	var sol := pulso(.33,.45,.50,.65,u)
	luz(p,w*1.38,OURO,.19)
	apito(p,w,r,sol)
	chuva(36,.91,.14,.46,2.23)

func ondas(p: Vector2, dt: float, peso: float) -> void:
	if dt < 0 or dt>.66: return
	var u := dt/.66
	var a := (1-u)*peso
	luz(p,154,OURO,.21*a)
	for i in 2:
		var r := (u*570+43+i*29)
		draw_arc(p,r,-.87,.43,64,Color("ffe6a1",.73*a),2+i*1.6,true)
		draw_arc(p,r+6,-.69,.25,48,Color("ffa762",.39*a),1.2,true)

func amigos() -> void:
	var troca := smoothstep(9.72,10.64,t)
	var detalhe := smoothstep(12.61,13.42,t)
	var troca2 := troca-detalhe
	var ar := pulso(12.94,13.42,13.44,13.62,t)
	var sopro := 0.0
	for x in [13.53,13.93,14.34]:
		sopro += pulso(x-.04,x+.034,x+(.86 if x>14 else .15),x+(.96 if x>14 else .235),t)
	var grave := smoothstep(14.35,15.29,t)
	var p := Vector2(539+338*troca2-87*detalhe+10*sin(t*3.7)+19*ar,692-20*troca2+11*ar-11*sopro+3*sin(3*t))
	var k := 1.136-.167*troca2+.082*detalhe+.115*grave
	var impacto := sin(PI*smoothstep(9.235,9.58,t))
	p.y += impacto*24+49*grave
	var pose := 0 if t<9.28 else (1 if t<13.14 else (2 if sopro<.26 else 3))
	var piv: Vector2 = [Vector2(271,550),Vector2(249,550),Vector2(254,559),Vector2(234,554)][pose]
	var r := -.07*ar+.021*sin(4*t)+.028*impacto+.021*sopro
	camera(Vector2(460-61*troca2-14*detalhe,413),2.21+.087*grave)
	imagem("praca-da-torre",CENTRO,SIZE,Color("819aff"))
	for i in 3: luz(Vector2(117+i*277,451+i*25),126,OURO,.40)
	bruma(500)
	volta()
	draw_rect(TELA,Color("02112d",.20))
	chuva(186,1.0,.19,.22)
	if troca2>.001:
		var osso := 0 if t<10.99 else (1 if t<11.61 else (2 if t<12.23 else 3))
		var b := Vector2(-325+639*troca2,688+sin(4*t)*6)
		var gesto := fposmod(maxf(t-10.39,0),.61)
		var y := sin(PI*smoothstep(0,.32,gesto))
		var eixo: Vector2 = [Vector2(320,556),Vector2(319,553),Vector2(318,552),Vector2(323,555)][osso]
		atlas("ossos",osso,b,eixo,.995,.028*sin(7*t)+.044*y,1+.025*y,Color("fff3ee"))
	var sy := 1.0+.014*sin(4*t)+.037*ar-.029*impacto+.01*sopro*sin(26*t)
	atlas("hero",pose,p,piv,k,r,sy,Color("fff5ed"))
	var local := Transform2D(r,Vector2(k,k*sy),0,p)
	if pose==0:
		var u := clampf((t-8.92)/.36,0,1)
		var fim := local*(Vector2(433,367)-piv)
		apito(fim+Vector2(330*(1-u),-581*(1-u*u)),244-75*u,-1.90*(1-u),.13)
	if pose==1:
		var ponto := local*(Vector2(459,387)-piv)
		centelha(ponto+Vector2(-26,-26),37,pulso(9.28,9.41,9.46,9.83,t),Color("ffe9a3"),t*3)
	if pose==3 or t>13.53:
		var fim := local*(Vector2(430,316)-piv)
		for x in [13.53,13.93,14.34,14.59,14.84]:
			ondas(fim,t-x,1.0 if x<14.5 else .53)
		luz(fim,166,OURO,.21*sopro)
	luz(Vector2(102,600),430,AZUL,.087)
	chuva(52,1.7,.2,.196,1.86)

func texto(f: Font, s: String, tam: int, y: float, tom: Color, a:=1.0, contorno:=5) -> void:
	var xy := Vector2(roundf((1280-f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,tam).x)*.5),roundf(y))
	draw_string_outline(f,xy+Vector2(1,3),s,HORIZONTAL_ALIGNMENT_LEFT,-1,tam,contorno+2,Color("010413",.57*a))
	draw_string_outline(f,xy,s,HORIZONTAL_ALIGNMENT_LEFT,-1,tam,contorno,Color("0b0713",.91*a))
	draw_string(f,xy,s,HORIZONTAL_ALIGNMENT_LEFT,-1,tam,Color(tom,a))

func legenda() -> void:
	for linha in FALA:
		if t < linha[0] or t>=linha[1]: continue
		var v := pulso(linha[0],linha[0]+.117,linha[1]-.101,linha[1],t)
		var cor := Color(linha[4])
		var y := 590.0+roundf(6*(1-v))
		luz(Vector2(640,676),978,Color("01030e"),.96*v,.201)
		var margem := titulo.get_string_size(linha[2],HORIZONTAL_ALIGNMENT_LEFT,-1,22).x*.5+21
		for dir in [-1,1]:
			var x: float = 640+dir*margem
			draw_line(Vector2(x,y-8),Vector2(x+dir*56*v,y-8),Color(cor,.73*v),1.2,true)
			em(Vector2(x,y-8),1,PI/4)
			draw_rect(Rect2(-2,-2,4,4),Color(cor,v))
			volta()
		texto(titulo,linha[2],22,y,cor,v,3)
		texto(fala,linha[3],37,y+49,Color("fff9ec"),v,4)
		return

func _draw() -> void:
	draw_rect(area,Color("03040b"))
	if t<1.83: chamada()
	elif t<7.97: janela()
	elif t<8.92: arremesso()
	elif t<15.17: amigos()
	elif t<17.70: pai()
	elif t<21.86: receptor()
	elif t<22.64: aviso()
	elif clip==Clip.APITO: pai()
	elif clip==Clip.BLOQUEIO: via_fechada()
	else: estacao()
	assert(pilha.is_empty())
	draw_texture_rect(bordas,TELA,false,Color("03071a",.93))
	legenda()
	draw_rect(Rect2(0,0,1280,37),Color("03040b"))
	draw_rect(Rect2(0,683,1280,37),Color("03040b"))
	if area.position.x<0:
		for x in [area.position.x,1280.0]:
			draw_rect(Rect2(x,area.position.y,-area.position.x,area.size.y),Color("03040b"))
	if area.position.y<0:
		for y in [area.position.y,720.0]:
			draw_rect(Rect2(0,y,1280,-area.position.y),Color("03040b"))
	var fade := 1.0-pulso(INICIO[clip],INICIO[clip]+.25,FIM[clip]-.18,FIM[clip],t)
	if fade>.001: draw_rect(TELA,Color("010208",fade))

func estacao() -> void:
	var rel := t-40.5
	var corte := smoothstep(4.16,8.75,rel)
	var foco := Vector2(927,229).lerp(Vector2(679,308),corte)
	var fase := fposmod(rel-.41,2.16)
	var frase := pulso(0,.09,1.75,1.94,fase) if rel>.41 and rel<4.6 else 0.0
	var voz := frase*(.64+.12*cos(fase*19)+.19*sin(fase*8)+.05*sin(fase*39))
	camera(foco,lerpf(1.95,1.19,corte),Vector2(0,2*sin(rel*2))+choque(4.44,.3,3))
	imagem("estacao",CENTRO,SIZE)
	for a in [Vector2(483,24),Vector2(851,46)]:
		var intensidade := .5+.45*cos(4.7*rel)
		luz(a,136,Color("ff240e"),intensidade)
		centelha(a,16,intensidade,Color("ffc974"),rel*.5)
	var alto := Vector2(1048,151)
	luz(alto,110,OURO,voz*.51)
	for i in 4:
		var u := fposmod(fase*1.69+.25*i,1.)
		draw_arc(alto,47+166*u,2.78,3.59,37,Color("ffd28e",voz*(1-u)*.79),1.15+(1-u)*3,true)
	for i in 3:
		var u := fposmod(rel*.26+i*.33,1.)
		var ponta := Vector2(69+1050*u,674-129*u-113*pow(u,4))
		luz(ponta,70,Color("ff2a16"),.59,.33)
		luz(ponta,22,OURO,.76,.42)
	bruma(443,43,.11)
	volta()
	chuva(244,1.24,.23,.19,1.1)
	luz(Vector2(696,334),711,Color("85b4fc"),.15*exp(-22*absf(rel-4.65)))

func picape(x: float, chao: float, escala: float, pose: int, distancia: float, corrida: float) -> void:
	em(Vector2(x,chao),escala)
	var treme := .17+.91*corrida
	var parada := sin(PI*smoothstep(24.05,24.8,t))
	var giro := -.018*parada+treme*sin(t*16)*.006
	var osc := treme*(sin(t*36)*.61+sin(t*13)*1.39)
	sombra(Vector2(0,.1),209,.99)
	var rodar := distancia/31.0
	for rx in [-101,104]:
		if corrida>.08:
			var q := Vector2(rx-49,-6)
			imagem("esteira-de-espuma",q,Vector2(124+sin(46*t)*16,28),Color("9ad5ff",.89*corrida))
			respingo(Vector2(rx-17,-2),.86,distancia*.002+rx,.86*corrida)
		em(Vector2(rx,-31),1,rodar)
		imagem("caminhonete-roda",Vector2.ZERO,Vector2(62,62))
		volta()
		luz(Vector2(rx+2,-26),31,AZUL,.08)
	em(Vector2(0,osc),1,giro)
	var corpo := Rect2(-174,-165,348,146.1)
	var lampada := Vector2(148.6,-86.4)
	var farol := .92+.07*sin(t*23)
	imagem("farol-na-chuva",lampada+Vector2(160,-2),Vector2(400,166),Color("ffecd3",.53*farol))
	imagem("caminhonete-carroceria",corpo.get_center(),corpo.size)
	var aperto := sin(PI*smoothstep(22.76,23.14,t))
	var susto := sin(PI*smoothstep(15.18,15.66,t))
	var reconhecimento := sin(PI*smoothstep(15.93,16.66,t))
	var magoa := sin(PI*smoothstep(17.31,17.74,t))
	var r := sin(t*3.96)*.016-.044*susto-.035*reconhecimento+.077*aperto+.05*magoa+.026*corrida*sin(14*t)
	var cintura := Vector2(-113-5*aperto-1.5*reconhecimento,-94+sin(t*4)*1.31+3*magoa-2*susto-.65*osc)
	var eixo: Vector2 = [Vector2(279,550),Vector2(290,550),Vector2(256,548),Vector2(254,551)][pose]
	var esc := .188 if pose != 3 else .181
	atlas("reacao",pose,cintura,eixo,esc,r,1.0+.017*sin(t*4.2)+.034*aperto,Color("fff1e2"))
	var grade_madeira := Rect2(.015,.433,.410,.267)
	faixa("caminhonete-carroceria",Rect2(corpo.position+corpo.size*grade_madeira.position,corpo.size*grade_madeira.size),Rect2(Vector2(736,309)*grade_madeira.position,Vector2(736,309)*grade_madeira.size))
	var mostrador := Vector2(-53,-80.4)
	luz(mostrador+Vector2(0,2),23,Color.BLACK,.87)
	imagem("relogio-de-painel",mostrador,Vector2(26.8,26.8),Color("ffdeae"))
	for a in [PI*1.5-.09,PI*1.5+.031,PI*1.5+.10472*floorf(t)]:
		draw_line(mostrador,mostrador+Vector2.from_angle(a)*8,Color("402532"),.96,true)
	draw_circle(mostrador,1.4,Color("b97628"))
	luz(mostrador,19,OURO,.17)
	luz(Vector2(-163,-53),22,Color("ff301c"),.42)
	luz(lampada,43,OURO,.49*farol)
	luz(lampada,14,Color("fff1cc"),.93*farol)
	luz(lampada+Vector2(54,8),109,OURO,.18,.46)
	luz(lampada+Vector2(107,82),171,OURO,.25,.086)
	volta()
	volta()

func pai() -> void:
	var antes := t<18
	var avanco := smoothstep(15.12,16.69,t) if antes else (1.0-smoothstep(23.7,24.93,t))
	var impacto := sin(PI*smoothstep(22.76,23.11,t))
	var partida := smoothstep(24.02,25.0,t)
	var k := 2.01+2.47*avanco+.13*impacto
	var base := 659.0+286*avanco
	var cx := 572+114*k-68*avanco+660*partida
	var d := choque(22.91,.47,7.0)+choque(17.34,.22,3.2)
	var fundo := Vector2(669+54*avanco,401-62*avanco)
	camera(fundo,1.35+.54*avanco,d*.35)
	imagem("praca-da-torre",CENTRO,SIZE,Color("b7caef"))
	luz(Vector2(806,506),135,OURO,.61)
	luz(Vector2(390,492),152,OURO,.60)
	bruma(482,22,.22)
	volta()
	chuva(203,.82,.24,.18)
	luz(Vector2(972,210),320,Color("d1e6ff"),.20)
	var pose := 0 if t<16.02 else (1 if t<17.43 else (2 if t<22.91 else 3))
	picape(cx+d.x,base+d.y,k,pose,260*partida,partida)
	luz(Vector2(75,300),412,Color("f08a3d"),.16,.7)
	chuva(103,1.52,.16,.221,1.6)
	var memoria := sin(PI*smoothstep(15.94,17.39,t))
	luz(Vector2(758,121),435,OURO,.125*memoria)

func receptor() -> void:
	var u := t-17.70
	var forca := .62+.155*cos(u*29)+.114*sin(u*13)+.11*cos(u*97)
	var c := smoothstep(.91,3.91,u)
	var v := smoothstep(.0,1.1,u)
	var k := 1.36-.291*v+.396*c
	var alvo := Vector2(479+152*v+215*c,362+31*v-19*c)
	camera(alvo,k,Vector2(1.4*sin(44*t),1.04*sin(t*38)),.021-.04*c)
	imagem("radio",CENTRO,SIZE)
	luz(Vector2(928,307),327,OURO,.077+.12*forca,.37)
	luz(Vector2(928,552),136,Color("ff3f16"),forca*.83)
	luz(Vector2(928,552),42,Color("ff4528"),forca*.88)
	luz(Vector2(928,552),15,Color("ffffba"),forca*.87)
	luz(Vector2(989,317),29,Color("ff3114"),forca*.62,1.76)
	var int_foto := pulso(.28,.62,.72,1.31,u)
	luz(Vector2(290,464),388,OURO,.19*int_foto)
	centelha(Vector2(500,562),22,int_foto,Color("fffbcb"),u)
	# Raios dos postes atravessam o para-brisa. A luz do receptor pulsa com o chiado.
	for i in 49:
		var f := fposmod(u*(.25+i%6*.12)+i*.13,1)
		var p := Vector2((i*113)%1290-f*4,f*127)
		draw_line(p,p-Vector2(-1,16+8*sin(t+i)),Color("a5dcfa",.24),1.8,true)
		luz(p,5,Color("ccefff"),.65,.8)
	for i in 4:
		var age := fposmod(t*2.76+i*.21,1.)
		agua(Vector2(928,424),46+248*age,Color("ffb455",.178*(1-age)*forca),.38)
	volta()
	var falha := pulso(17.68,17.76,17.85,18.18,t)+pulso(21.50,21.69,21.76,21.95,t)
	if falha>0:
		for i in 60:
			draw_rect(Rect2(fposmod(i*56+floorf(t*19)*142,1305),fposmod(t*614+i*131,724),47+i*13%159,1+i%4),Color("fbc982",.26*falha))
	luz(Vector2(1230,628),441,Color("fa340f"),.18*c*forca)

func aviso() -> void:
	# Contracampo. A verdadeira Lia está no mesmo lugar, batendo na janela.
	var d := choque(21.92,.26,7.4)+choque(22.14,.28,6.1)+choque(22.46,.24,6.2)
	camera(Vector2(619,317),1.14+.18*smoothstep(21.83,22.66,t),d)
	imagem("lia-na-torre",CENTRO,SIZE,Color("f5e3df"))
	for x in [21.92,22.14,22.46]:
		var u := clampf((t-x)/.26,0,1)
		luz(Vector2(459,422),180,Color("c9e2ff"),.27*sin(u*PI))
		if u>0:
			agua(Vector2(459,422),44+101*u,Color("fffaeb",.38*(1-u)),1.14)
	volta()
	chuva(155,1.24,.22,.27,1.32)

func vapor(p: Vector2, h: float, cor: Color, desvio:=.25, alpha:=.7) -> void:
	for i in 6:
		var u := fposmod(t*(.8+i*.042)+i*.143,1)
		var xy := p+Vector2((.059*sin(u*5+i)+desvio)*u,-u)*h
		em(xy,(.15+u)*h*.97,.54*u*sin(u*3+i))
		imagem("fumaca-da-galeria",Vector2.ZERO,Vector2(1,.92),Color(cor,(1-u)*alpha))
		volta()

const FIO := [Vector2(0,702),Vector2(41,681),Vector2(73,673),Vector2(180,665),
	Vector2(225,663),Vector2(263,659),Vector2(282,652),Vector2(274,636),
	Vector2(279,625),Vector2(306,613),Vector2(362,605),Vector2(408,608),
	Vector2(463,619),Vector2(523,624),Vector2(563,623),Vector2(597,617),Vector2(620,606)]

func eletricidade() -> void:
	for j in 2:
		var u := (t-33.75-j*.64)/1.37
		if u<=0 or u>=1.22: continue
		for i in 14:
			var fr := (u-i*.012)*16.0
			if fr<0 or fr>=16: continue
			var p: Vector2 = FIO[floori(fr)].lerp(FIO[floori(fr)+1],fr-floorf(fr))
			luz(p,54-1.8*i,Color("ff2508"),.43-.03*i,.72)
			luz(p,13.0-i*.69,Color("ffcd73"),.98-i*.067)
			if i==0: centelha(p,16,.83,OURO,.36)
	var v := pulso(35.08,35.21,35.32,35.72,t)+pulso(35.72,35.84,35.97,36.32,t)
	luz(Vector2(619,606),91,Color("ff3211"),.72*v)

func tampa() -> void:
	var centro := Vector2(790,569)
	var batida := sin(PI*smoothstep(35.12,35.49,t))+.96*sin(PI*smoothstep(35.78,36.07,t))+1.76*sin(PI*smoothstep(36.49,36.99,t))
	if batida>0.001:
		var aro := PackedVector2Array()
		var uv := PackedVector2Array()
		for i in 96:
			var v := Vector2.from_angle(i*TAU/96.0)
			var p := centro+Vector2(226,72)*v
			aro.append(p)
			uv.append(p/SIZE)
		draw_colored_polygon(aro,Color("06091b"))
		luz(centro+Vector2(23,54),221,Color("fe6622"),.79*batida,.12)
		em(centro-Vector2(1,8)*batida,1.0,.021*batida,1,centro)
		draw_polygon(aro,PackedColorArray([BRANCO]),uv,sprites.roadblock)
		volta()
	var acende := smoothstep(35.01,36.79,t)
	luz(centro,137,OURO,.25*acende,.67)
	luz(centro+Vector2(0,11),63,Color("ff9f28"),.36*batida,.5)
	if t>35.08:
		vapor(Vector2(926,531),217*acende,Color("a6bcda"),.29,.56)
		vapor(Vector2(575,550),119*acende,Color("bce9fb"),-.45,.56)
		agua(centro,248+fposmod(t-35.08,.69)*109,Color("c4eaff",.22*batida),.329)

func via_fechada() -> void:
	var d := t-31.76
	var q := smoothstep(31.76,32.93,t)
	var baixo := smoothstep(33.63,35.68,t)
	var vem := smoothstep(35.63,37.31,t)
	var k := 1.012+.146*q+.99*baixo+.48*vem
	var guia := Vector2(640-96*pulso(33.51,34.52,34.54,35.65,t)+104*baixo+46*vem,360-8*q+189*baixo+20*vem)
	var tremor := choque(31.81,.32,4)+choque(35.15,.28,4)+choque(35.82,.3,6)+choque(36.59,.53,10)
	camera(guia,k,tremor,.002*sin(3*t))
	imagem("roadblock",CENTRO,SIZE)
	luz(Vector2(636,211),299,Color("88bbfc"),.16)
	bruma(303,34,.09)
	for i in 2:
		var x := 356.0 if i==0 else 969.0
		var p := Vector2(x,250)
		var v := .055+.90*pow(maxf(0.0,.5+.5*cos(t*7.41+i*PI)),3.0)
		var c := Color("ff1a0d")
		luz(p,178,c,.78*v)
		luz(p,223,c,v*.72,.115)
		luz(p,46,Color("ff712a"),v)
		luz(p,13,Color("fffbde"),v)
		luz(Vector2(x,436),65,c,.61*v,1.45)
		var a := sin(t*7.41+i*PI)
		luz(Vector2(x+a*93,246),168,c,v*.28,.21)
		for j in 2:
			var foco := Vector2(238+70*j if i==0 else 1012+70*j,323)
			luz(foco,90,OURO,.57)
			luz(foco,20,Color("fff6cb"),.98)
	var entrada := smoothstep(31.52,32.96,t)
	for i in 2:
		var esquerda := i==0
		var u := entrada if esquerda else smoothstep(31.94,33.13,t)
		var p := Vector2(90+373*u if esquerda else 1252-414*u,412-7*u+i*11)
		var corre := u<.972
		var id := "policial" if corre else "guarda"
		var f := fposmod(t*14,12) if corre else fposmod((t+i*.23)*4,5)
		sombra(p,108)
		em(p,1,0,-.46)
		ator(id,Vector2.ZERO,172,f,Color("9babcc",.23),0,esquerda)
		volta()
		ator(id,p,172,f,Color("cecfe1"),-.014*sin(8*t),esquerda)
		if corre: respingo(p,.63,t)
	pingos(417,266,46)
	tampa()
	eletricidade()
	volta()
	chuva(186,1.07,.18,.195,1+baixo*.63)
	luz(Vector2(1242,316),265,Color("ff400f"),.082+.06*sin(t*7.41))
	var pre := smoothstep(36.87,37.12,t)
	draw_rect(TELA,Color("02050b",pre))
