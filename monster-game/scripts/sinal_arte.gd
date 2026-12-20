extends RefCounted
## Sinal nos Telhados. Mundos em pixels da corrida, interface em pixels da tela.
const Ceu = preload("res://scripts/ceu_telhados.gd")
var ceu:=Ceu.new()
const Arte = preload("res://scripts/avenue_art.gd")
const Rota = preload("res://scripts/sinal.gd")
const AZUL := Color("77efff")
const OURO := Color("ffd787")
const ROSA := Color("ff566e")
const VERDE := Color("a0ffbb")
const GELO := Color("deefff")
const PRETO := Color("0a081b")
const FUNDOS := ["telhados","obras","torres"]
const NOMES := ["TELHADOS DA CIDADE","OBRA NAS ALTURAS","TORRES DE TRANSMISSÃO"]
const TONS := [Color("8adfff"),Color("ffbe68"),Color("dfacff")]
const PECAS := [Rect2(52,41,308,404),Rect2(424,121,324,315),Rect2(817,17,306,434),Rect2(1209,35,298,415),
	Rect2(25,529,356,457),Rect2(439,512,273,474),Rect2(774,531,350,461),Rect2(1159,549,360,443)]
const PERFIL := [Rect2(32,19,819,395),Rect2(929,9,817,405),Rect2(38,441,803,420),Rect2(925,445,818,416)]
const DECK := [Rect2(66,166,1401,192),Rect2(50,487,1440,140),Rect2(53,765,1434,151)]
const ESPECTRO := [Rect2(19,103,466,349),Rect2(498,104,472,351),Rect2(1014,80,513,384),
	Rect2(9,580,430,323),Rect2(456,586,563,285),Rect2(1020,546,516,409)]
const MAQUINAS := [Rect2(103,33,571,450),Rect2(1006,7,293,496),Rect2(117,521,538,474),Rect2(874,592,555,388)]
const METAL := [Rect2(179,16,190,470),Rect2(686,30,164,456),Rect2(1151,16,222,470),Rect2(124,536,298,452),Rect2(535,527,467,458),Rect2(1039,678,454,163)]
const RASGO := [Rect2(25,102,435,363),Rect2(479,104,502,359),Rect2(995,72,518,397),Rect2(18,575,396,329),Rect2(449,574,545,315),Rect2(1007,549,519,408)]
const ABISMO := [Rect2(11,49,460,430),Rect2(517,41,485,435),Rect2(1039,8,493,470),Rect2(10,532,408,415),Rect2(443,535,568,380),Rect2(1022,530,505,458)]
const ARTE_VULTO := [ESPECTRO,RASGO,ABISMO]
const VERSOES := ["assombro","rasgo","abismo"]
const LUA := [Rect2(59,48,420,431),Rect2(548,9,418,463),Rect2(1037,63,463,364),Rect2(34,551,505,441),Rect2(588,515,367,482),Rect2(1009,553,485,367)]
const NOITE := [Rect2(18,98,487,380),Rect2(527,54,471,444),Rect2(1026,72,489,402),Rect2(17,561,477,407),Rect2(524,564,486,408),Rect2(1033,548,485,407)]
const ARCANO := [Rect2(61,59,392,406),Rect2(495,88,504,338),Rect2(1026,68,459,382),Rect2(59,542,382,423),Rect2(522,517,402,444),Rect2(941,521,557,434)]
# Metro, personagem, cota dos pés, altura, deslocamento por metro e plano.
# Os pontos das ações são medidos em metros. Até quem joga no difícil vê os gestos principais.
const GIGANTE := [589,9,551,302,4.2,0]
const FIGURAS := [
	[12,6,399,86,14.2,1],[67,0,0,64,0.,0],[98,1,276,67,9.4,0],
	[113,18,360,80,11.6,1],[146,12,421,89,17.5,2],[193,7,332,80,12.4,1],
	[239,3,261,73,17.2,1],[265,19,353,98,16.7,2],[300,8,354,69,13.6,1],
	[455,13,291,55,12.6,0],[478,20,330,88,15.1,2],[508,4,0,103,14.6,1],
	[548,11,361,80,14.2,2],GIGANTE,[632,14,287,57,15.8,1],
	[708,21,384,92,16.8,2],[737,5,253,63,14.7,1],[765,16,365,78,13.7,1],
	[795,24,394,93,18.2,2],[931,2,253,70,8.7,0],[967,22,324,88,15.9,2],
	[1002,15,270,83,10.1,1],[1079,10,381,86,15.6,1],[1130,26,350,57,12.5,1],
	[1174,27,263,71,11.4,0],[1226,17,287,87,14.,1],[1265,25,389,106,15.9,2],
	[1345,28,308,50,8.8,0],[1394,23,371,91,17.8,2],[1437,29,256,68,13.,1]]

const CELULAS := {
	"sessao":[Rect2(33,11,221,266),Rect2(320,11,223,266),Rect2(608,11,224,266),Rect2(888,11,239,266),Rect2(59,299,169,266),Rect2(326,299,212,266),Rect2(610,299,220,266),Rect2(907,299,201,266)],
	"passos":[Rect2(40,11,208,266),Rect2(358,11,147,266),Rect2(614,11,211,266),Rect2(936,11,143,266),Rect2(45,299,198,266),Rect2(358,299,148,266),Rect2(622,299,196,266),Rect2(940,299,135,266)],
	"palco":[Rect2(61,11,165,266),Rect2(331,11,202,266),Rect2(618,11,203,266),Rect2(888,11,240,266),Rect2(16,299,256,266),Rect2(311,299,241,266),Rect2(626,299,188,266),Rect2(875,340,266,225)],
	"afeto":[Rect2(45,11,198,266),Rect2(330,11,203,266),Rect2(599,11,241,266),Rect2(904,11,207,266),Rect2(67,299,153,266),Rect2(359,299,145,266),Rect2(647,299,146,266),Rect2(942,299,132,266)],
	"chuvisco":[Rect2(41,11,206,266),Rect2(329,11,205,266),Rect2(617,11,205,266),Rect2(882,11,251,266),Rect2(67,299,153,266),Rect2(339,299,186,266),Rect2(626,299,188,266),Rect2(896,299,224,266)],
	"oficina":[Rect2(27,11,234,266),Rect2(328,11,208,266),Rect2(633,11,174,266),Rect2(923,11,169,266),Rect2(67,299,154,266),Rect2(349,299,166,266),Rect2(634,299,172,266),Rect2(902,299,212,266)],
	"colosso":[Rect2(11,77,432,366),Rect2(465,63,432,380),Rect2(919,64,432,379),Rect2(11,498,432,399),Rect2(465,543,432,354),Rect2(919,481,432,416)],
	"rua":[Rect2(11,39,378,350),Rect2(411,41,378,348),Rect2(811,54,378,335),Rect2(11,450,378,339),Rect2(411,425,378,364),Rect2(811,414,378,375)],
}

const CIDADE := ["sotao","voo","jogo","fogo","marca","choque"]


const MORDIDA := [Rect2(10,15,426,407),Rect2(453,15,426,407),Rect2(896,15,426,407),Rect2(1340,15,426,407)]

const PEDAL := [Rect2(15,13,410,420),Rect2(459,13,410,420),Rect2(902,13,410,420),Rect2(1346,13,410,420)]


const ARCADE := [Rect2(11,1,478,510),Rect2(519,1,496,511),Rect2(1035,52,499,437),Rect2(1,564,508,405),Rect2(),Rect2(1027,516,506,477)]
const IMPULSOS := [Rect2(8,10,492,476),Rect2(520,130,497,257),Rect2(1031,129,501,258),Rect2(54,569,400,397),Rect2(516,517,505,492),Rect2(1029,518,505,502)]

const NOVOS:=["rasgo","abismo","metal","noite","arcano","luar","galeria"]
const SONS:=["susto","fita","trovao","carga","vulto","chama","galeria","mutacao","foco","laser","rajada","estalo"]
var alerta:Dictionary={}
var sala:=-1
var forma:=0


var tex:Dictionary={}
var brilho:GradientTexture2D
var c:Node2D
var t:float
var d:float
var w:float
var vis:Rect2
var area:int

func preparar(g,livre:=false) -> void:
	if brilho!=null:return
	brilho=GradientTexture2D.new()
	brilho.width=192
	brilho.height=192
	brilho.gradient=Gradient.new()
	brilho.gradient.offsets=PackedFloat32Array([0.,.19,.48,1.])
	brilho.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.6),Color(1,1,1,.18),Color(1,1,1,0)])
	brilho.fill=GradientTexture2D.FILL_RADIAL
	brilho.fill_from=Vector2(.5,.5)
	brilho.fill_to=Vector2(1.,.5)
	for chave in FUNDOS+["assombro","silhuetas","pisos","pecas","susto"]:
		tex[chave]=Arte.picture("sinal-"+chave)
	for id in NOVOS:tex[id]=Arte.picture("evolucao-"+id)
	for id in CIDADE:tex[id]=Arte.picture("cidade-"+id)
	for id in CELULAS:tex[id]=Arte.picture("bairro-"+id)
	ceu.preparar(tex)
	tex["maquinas"]=maquinas()
	for id in ["vulto","estacao"]:
		if g.scenery.avenue.tex.has(id): tex[id]=g.scenery.avenue.tex[id]
		else: tex[id]=Arte.picture(id)
	if livre:return
	for id in SONS+["faisca"]:
		var src:="res://assets/audio/avenida/"+("sinal-" if id in ["susto","fita","trovao","carga","vulto"] else "evolucao-")+str(id)+".bin"
		if id=="faisca":src="res://assets/audio/avenida/cidade-faisca.bin"
		if FileAccess.file_exists(src):
			g.sound.clips["sinal_"+id]=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(src))

func sincronizar(g) -> void:
	c=g.paint_target
	t=g.runner.elapsed
	w=g.runner.world_px
	d=w/30.
	vis=g.scenery.view_rect()
	area=trecho(d)
	sala=g.runner.sinal.galeria(d)
	forma=g.runner.sinal.forma(d)

func trecho(m:float) -> int:
	return 0 if m<376 else (1 if m<842 else 2)

func x_m(m:float) -> float:
	return m*30.+MonsterCatalog.ANCHOR-w

func halo(p:Vector2,raio:float,tom:Color,intensidade:float,y:=1.) -> void:
	if intensidade<.001:return
	var v:=Vector2(raio,raio*y)
	c.draw_texture_rect(brilho,Rect2(p-v,2.*v),false,Color(tom,intensidade))

func recorte(id:String,uv:Rect2,pe:Vector2,altura:float,cor:=Color.WHITE,a:=0.,inverter:=false,ancora:=Vector2(.5,1.)) -> void:
	var tam:=uv.size*altura/uv.size.y
	c.draw_set_transform(pe,a,Vector2(-1,1) if inverter else Vector2.ONE)
	c.draw_texture_rect_region(tex[id],Rect2(-tam*ancora,tam),uv,cor)
	c.draw_set_transform(Vector2.ZERO)

func peca(i:int,pe:Vector2,altura:float,tom:=Color.WHITE,a:=0.) -> void:
	recorte("pecas",PECAS[i],pe,altura,tom,a)

func abranger(id:String,r:Rect2,u:float,v:float,k:float,cor:=Color.WHITE) -> void:
	var tam:Vector2=tex[id].get_size()
	var fator:=maxf(r.size.x/tam.x,r.size.y/tam.y)*k
	var amostra:=r.size/fator
	c.draw_texture_rect_region(tex[id],r,Rect2((tam-amostra)*Vector2(u,v),amostra),cor)

func cabo(a:Vector2,b:Vector2,curva:float,cor:Color,larg:float) -> void:
	var pontos:=PackedVector2Array()
	for i in 21:
		var s:=i/20.
		pontos.append(a.lerp(b,s)+Vector2(0,curva*4*s*(1-s)))
	c.draw_polyline(pontos,cor,larg,true)

func chuva(r:Rect2,relogio:float,n:int,vento:float,forca:float) -> void:
	for i in n:
		var h:=fposmod(i*137.+relogio*(580.+i*97%623),r.size.y+63.)
		var x:=fposmod(i*281.57-h*vento-relogio*125,r.size.x+90.)
		var p:=r.position+Vector2(x-40,h-42)
		c.draw_line(p,p+Vector2(-vento,1)*(7.+float(i%6)*3.1),Color("bbe1ff",forca*(.43+.12*(i%6))),1.+.35*(i%2),true)

func arco(a:Vector2,b:Vector2,largura:float,branco:Color,base:Color,amp:float) -> void:
	var pts:=PackedVector2Array([a])
	for i in range(1,15):
		var p:=a.lerp(b,i/15.)+Vector2(sin(7.81*i+floorf(t*15.)*1.9),cos(2.44*i)) * amp * sin(i*PI/15.)
		pts.append(p)
		if i%5==3:
			c.draw_line(p,p+Vector2(1.4*amp,amp),Color(branco,.67),largura*.51,true)
	pts.append(b)
	c.draw_polyline(pts,Color(base,.17),largura*6.,true)
	c.draw_polyline(pts,Color(base,.61),largura*2.3,true)
	c.draw_polyline(pts,branco,largura,true)

func fundo(g,livre:=-1,progresso:=0.) -> void:
	sincronizar(g)
	if livre>=0:
		area=livre
		sala=-1
		d=lerpf([0.,426.,892.][area],[350.,816.,1470.][area],progresso)
		w=d*30.
	var r:=vis.grow(8.)
	# A troca de panorama só ocorre quando o campo de visão está dentro da galeria.
	if area==0:noite_fixa(r)
	elif area==1:abranger("obras",r,clampf((d-393.)/428.,0.,1.),.15,1.24,Color("eddae2"))
	else:abranger("torres",r,clampf((d-871.)/590.,0.,1.),.12,1.21,Color("e3d8ff"))
	if area==2:
		var lampejo:=fposmod(t+.29,5.31)
		if lampejo<.33:
			var x:=vis.position.x+vis.size.x*(.24+.54*fposmod(floorf(t/5.31)*.618,1.))
			if lampejo<.15:arco(Vector2(x,vis.position.y),Vector2(x+109,319),2.,Color("bbdeff"),Color("9e72ff"),33.)
			c.draw_rect(r,Color("c4caff",.19*exp(-lampejo*8.)))
	# Nuvens, silhuetas e fios se deslocam em velocidades distintas.
	for i in 8:
		var cx:=vis.position.x-430.+fposmod(i*564.-w*.12-t*48.,vis.size.x+860.)
		halo(Vector2(cx,364.+78*sin(i*1.7+t*.45)),552.,TONS[area],.11+(.078 if area==2 else .0),.23)
	ceu.pintar(self,0)
	if area==1:horizonte()
	perfil_longe()
	ceu.pintar(self,1)
	avistamentos(0)
	halo(Vector2(vis.get_center().x,523),vis.size.x*.99,Color("080b22"),.52,.25)
	avistamentos(1)
	detalhes()
	avistamentos(2)
	revoada()
	if livre<0:perseguidor(g)
	chuva(r,t,105+area*43,.19+area*.12,.14)
	if livre<0:galeria_alta(g)

func detalhes() -> void:
	var off:=w*.57
	for n in range(floori((vis.position.x+off)/695.)-1,ceili((vis.end.x+off)/695.)+1):
		var x:=n*695.-off
		var idx:=trecho((n*695.+290.)/17.1)
		var p:=Vector2(x+75.,133.+19*sin(n*2.3))
		if idx==0:
			if n%2==0:
				cabo(p-Vector2(300,60),p+Vector2(641,0),68.,Color("0d1020"),4.)
				for j in 6:
					var q:=(j+1.)/8.
					var v:=(p-Vector2(300,60)).lerp(p+Vector2(641,0),q)+Vector2(0,68*4*q*(1.-q))
					c.draw_line(v,v+Vector2(0,7.),Color("140f27"),3.)
					var luz:=v+Vector2(0,9.)
					var cor:=Color("edad64") if j%3 else Color("cc5d88")
					c.draw_circle(luz,2.6,cor)
					halo(luz,21.,cor,.46+.2*sin(j+t*4.))
			else:
				if n%4==1:peca(2,Vector2(x,620),214.,Color("7982ac"))

		elif idx==1:
			if n%2:continue
			var y:=192.+49.*sin(t*1.76+n)
			var centro:=x+200.+87*sin(t*.93+n)
			for lado in [-1.,1.]:
				var pino:=Vector2(centro+lado*122.,y)
				c.draw_line(Vector2(centro,vis.position.y-56.),pino,Color("211626"),4.,true)
				c.draw_circle(pino,6.,OURO)
			c.draw_texture_rect_region(tex.pisos,Rect2(centro-191.,y,382.,34.),DECK[1],Color("a7989a"))
			if n%2==0:
				var ponta:=Vector2(x-184,674)
				c.draw_colored_polygon(PackedVector2Array([ponta,Vector2(x-360+214*sin(t*.9),vis.position.y),Vector2(x-166+214*sin(t*.9),vis.position.y)]),Color("ffddaa",.10))
		else:
			cabo(p,p+Vector2(695.,19.*(sin((n+1)*2.3)-sin(n*2.3))),80.+9.*sin(t*1.56),Color("191028"),6.)
			cabo(p,p+Vector2(695.,19.*(sin((n+1)*2.3)-sin(n*2.3))),104.+10.*sin(t*1.56),Color("782346"),3.)
			trelica(p,551.,39.)
			halo(p,63.,ROSA,.65+.28*sin(5*t))
			c.draw_circle(p,5.,Color("ffe9b9"))
			peca(7,p+Vector2(0,119),78.,Color("9587bd"))

func trelica(p:Vector2,altura:float,largura:float) -> void:
	var q:=p+Vector2(0,altura)
	for i in [-1,1]:
		c.draw_line(p+Vector2(i*4,0),q+Vector2(i*largura,0),Color("161125"),7.,true)
	for j in 14:
		var a:=j/14.
		var b:=(j+1)/14.
		var s:=1. if j%2 else -1.
		var l:=p+Vector2(lerpf(4,largura,a)*s,altura*a)
		var h:=p+Vector2(-lerpf(4,largura,b)*s,altura*b)
		c.draw_line(l,h,Color("21152f"),4.,true)
		c.draw_line(l,l-Vector2(2.*lerpf(4,largura,a)*s,0),Color("291c34"),3.,true)

func pos_lua() -> Vector2:
	return vis.position+vis.size*Vector2(.641,.305)

func noite_fixa(r:Rect2) -> void:
	# Apenas o céu distante se desloca. A lua é mostrada uma vez, na mesma posição de tela.
	var amostra:=r.size/maxf(r.size.x/1180.,r.size.y/905.)
	var x:float=clampf((d+10.)/382.,0.,1.)*(1270.-amostra.x)
	c.draw_texture_rect_region(tex.telhados,r,Rect2(Vector2(x,0),amostra),Color("cddafa"))
	var centro:=pos_lua()
	var raio:=vis.size.y*.094
	halo(centro,raio*3.25,Color("347dea"),.39)
	halo(centro,raio*1.46,Color("a2efff"),.69)
	var pts:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var tam:Vector2=tex.telhados.get_size()
	for j in 74:
		var vetor:=Vector2.RIGHT.rotated(TAU*j/74.)
		pts.append(centro+vetor*raio)
		uvs.append((Vector2(1332.4,100.9)+vetor*41.45)/tam)
	c.draw_polygon(pts,PackedColorArray([Color("eef9ff")]),uvs,tex.telhados)
	c.draw_arc(centro,raio,0,TAU,64,Color("e5fbff",.72),.9,true)

func carteiro() -> void:
	# Ele cruza a tela da esquerda para a direita, com o vento na direção oposta.
	var s:float=(d-36.)/52.
	if s<0. or s>1.:return
	var centro:=pos_lua()
	var x:float=lerpf(vis.position.x-65.,vis.end.x+65.,s)
	var q:=Vector2(x,centro.y+13.*sin(6.28*s+2.)+6.*sin(12.8*s)-7.)
	var h:=vis.size.y*.129
	var f:=floori(t*9.5)%4
	var giro:=.075*cos(s*8.)-.052
	var tom:=Color("babcdf").lerp(Color("687197"),smoothstep(100.,24.,absf(x-centro.x)))
	recorte("voo",PEDAL[f],q,h,tom,giro,false,Vector2(.5,.52))
	var cubo:=q+Vector2(.115,.215).rotated(giro)*h
	for j in 7:
		var vv:=Vector2.RIGHT.rotated(t*6.13+j*TAU/7.+giro)
		c.draw_line(cubo+vv*h*.025,cubo+vv*h*.183,Color("ffd89a",.58),.8,true)
	for j in 8:
		var u:=fposmod(t*1.9+j*.127,1.)
		var p:=q+Vector2(-h*(.46+u),h*.10*sin(u*6.+j*2.03))
		c.draw_line(p,p-Vector2(8.,1.),Color("fff5cd",.48*(1.-u)),1.,true)

func quadro_tempo(poses:Array,hz:float,offset:=0.) -> int:
	return poses[floori((t+offset)*hz)%poses.size()]

func perfil_longe() -> void:
	# Edifícios de fundo, vistos através da primeira faixa de névoa.
	var r:=vis.grow(8.)
	var mist:=.045*(1.+sin(d*.075))
	var off:=w*.182
	for n in range(floori((vis.position.x+off)/915.)-1,ceili((vis.end.x+off)/915.)+1):
		var x:=n*915.-off+335.
		var perfil:=posmod(n,2) if area==0 else area+1
		var alto:=239.+36.*sin(2.*n+1.)+area*21.
		var y:=616.+sin(n*3.7)*24.
		recorte("silhuetas",PERFIL[perfil],Vector2(x,y),alto,Color("8b93bc") if area!=1 else Color("9f839e"),0.,area!=0 and n%2==1)
		if perfil==3:
			for i in [-1,1]:
				halo(Vector2(x+i*alto*.397,y-alto*.946),50.,Color("ff1542"),.5+.25*sin(5.*t+n))
	c.draw_rect(r,Color("100e29",.15+mist))

# O colosso fica atrás de todas as fachadas e dos guindastes.
func horizonte() -> void:
	var m:float=d-GIGANTE[0]
	var x:float=600.-m*GIGANTE[4]
	var h:float=GIGANTE[3]
	var tempo:=fposmod((m+34.)/5.6,4.)
	var f:=floori(tempo)
	var foco:=smoothstep(-33.,-10.,m)*(1.-smoothstep(13.,34.,m))
	var pausa:=smoothstep(-22.,-10.,m)*(1.-smoothstep(9.,25.,m))
	if m> -25. and m< -12.: f=4
	if m>=-12. and m<12.:f=5
	if m>=12. and m<18.:f=4
	var alturas:=[1.,.991,.998,1.019,.949,1.073]
	var desloca:=[.0,.015,.018,.023,-.02,.009]
	var s:float=alturas[f]
	var pe:=Vector2(x+h*float(desloca[f]),GIGANTE[2]+3.*absf(sin(PI*tempo))*(1.-pausa))
	var centro:=pe-Vector2(0,h*.53)
	var uv:Rect2=CELULAS.colosso[f]
	var tam:=uv.size*h*s/uv.size.y
	halo(centro,tam.x*.80,Color("e69565"),.15)
	halo(centro+Vector2(-74,-48),142.,Color("3482cb"),.18+foco*.38)
	# Recorte ajustado à origem de cada passada. A névoa atenua a cor, sem tornar o bicho translúcido.
	recorte("colosso",uv,pe,h*s,Color("85829f").lerp(Color("aaa2bd"),foco*.7))
	var alto:=pe-Vector2(0,tam.y)
	for j in 8:
		var a:=j/7.
		var pos:=alto+tam*Vector2(-.334+.45*a, .608-.542*sin(a*1.37))
		var u:=maxf(0.,cos(t*4.8-a*4.6))
		halo(pos,24.,AZUL,u*u*(.16+.39*foco))
	var nariz:=alto+tam*Vector2(.36,.174)
	if f==5:
		var brilho_olho:=.69+.16*cos(t*14.)
		halo(nariz,34.,Color("ff963e"),brilho_olho)
		halo(nariz,75.,Color("ff6631"),brilho_olho*.51)
		for i in 14:
			var u:=fposmod(.16*i+1.38*t,1.)
			var p:=nariz+Vector2(18.+u*(48.+31.*sin(i*2.1)),-11.-106.*u*u-31.*u*cos(i))
			halo(p,6.+17.*u,Color("f79e69"),.26*(1.-u))
			c.draw_line(p,p+Vector2(2,-2),Color(OURO,.75*(1.-u)),1.5,true)
	for i in 12:
		var fase:=fposmod(.73*i+t*.29,1.)
		var q:=pe+Vector2(-211+i*37+fase*26.,-48.-fase*149.)
		halo(q,79.+49.*fase,Color("b36063"),.26*sin(PI*fase),.73)
	# A segunda linha de horizonte passa em frente às pernas em velocidade própria.
	var ritmo:=6.55*m
	for j in range(floori((vis.position.x+ritmo-574.)/339.)-1,ceili((vis.end.x+ritmo-574.)/339.)+2):
		var cx:=float(j)*339.-ritmo+574.
		if cx<vis.position.x-300. or cx>vis.end.x+300.:continue
		var nivel:=226.+24.*sin(3.73*j)
		recorte("silhuetas",PERFIL[3 if j%2==0 else 2],Vector2(cx,613.),nivel,Color("876386"),0.,j%2==0)
	halo(Vector2(x,427.),490.,Color("ca7463"),.22,.27)
	# Um holofote varre a superfície. A aeronave cruza o vale muito à frente do gigante.
	if m> -84. and m<84.:
		var origem:=Vector2(482.+(m+6.)*9.2,238.+sin(t*1.7)*18.)
		var mira:=centro.lerp(Vector2(x+44,431.),.48+.40*sin(t*2.4))
		var normal:=(mira-origem).orthogonal().normalized()*47.
		c.draw_colored_polygon(PackedVector2Array([origem,mira+normal,mira-normal]),Color("ffe6b3",.082*smoothstep(-65.,-47.,m)*(1.-smoothstep(48.,65.,m))))
		c.draw_polyline(PackedVector2Array([origem+Vector2(-26,-9),origem+Vector2(-23,-3),origem,origem+Vector2(9,1)]),Color("261932"),3.,true)
		halo(origem+Vector2(3,4),15.,OURO,.7)
		c.draw_set_transform(origem,0.,Vector2(1.,.58))
		c.draw_circle(Vector2.ZERO,11.,Color("291f39"))
		c.draw_set_transform(Vector2.ZERO)
		c.draw_line(origem+Vector2(4,-3),origem+Vector2(8,-1),Color("f5bd70"),2.,true)
		var ponta:=Vector2(21.*cos(t*43.),0.)
		c.draw_line(origem-Vector2(0,8)-ponta,origem-Vector2(0,8)+ponta,Color("161126"),2.,true)
		c.draw_line(origem-Vector2(0,4),origem-Vector2(0,8),PRETO,2.,true)
		if sin(t*11.)>0.:halo(origem-Vector2(25,7),10.,ROSA,1.)

func revoada() -> void:
	for centro in [77,192,432,598,698,952,1171,1422]:
		var m:float=d-centro
		if absf(m)>32.:continue
		for j in 6:
			var v:float=(m+32.)/64.
			var p:=Vector2(lerpf(vis.end.x+85.,vis.position.x-208.,v)+31.*j,271.+33.*sin(7.*v+j*.54)-m*1.5)
			var batida:=cos(t*14.1+j*2.51)
			var r:=4.5+j%3
			for lado in [-1.,1.]:
				var a:=p+Vector2(r*.49*lado,-1.4+batida*r*.58)
				var b:=p+Vector2(r*lado,batida*r)
				c.draw_polyline(PackedVector2Array([p,a,b]),Color("120e24",.84),1.8,true)


func figura(chave:String,pose:int,p:Vector2,h:float,cor:Color,centro:=.5,ang:=0.) -> void:
	recorte(chave,CELULAS[chave][pose],p,h,cor,ang,false,Vector2(centro,1.))

func contato(p:Vector2,r:float,cor:=Color("719de3")) -> void:
	halo(p,r*1.7,cor,.32,.12)
	halo(p+Vector2(0,1),r*1.15,PRETO,.97,.15)
	halo(p,r*.86,PRETO,1.,.088)

func predio(base:Vector2,n:int,larg:float,plano:int) -> void:
	var tom:=Color("9897b4") if plano==1 else Color("b3a2bd")
	var uv:Rect2=CELULAS.rua[n]
	var h:=larg*uv.size.y/uv.size.x
	var topo:=base+Vector2(0,1.)
	if n==0 or n==3:
		# A pequena estrela do frontão fica atrás da platibanda.
		topo.y-=h*.05
	var alt:=maxf(689.,vis.end.y+6.)
	var recorte_parede:=Rect2(uv.position+uv.size*Vector2(.055,.65),uv.size*Vector2(.89,.34))
	var y:=topo.y+h-4.
	var andar:=maxf(36.,h*.36)
	while y<alt:
		c.draw_texture_rect_region(tex.rua,Rect2(topo.x-larg*.446,y,larg*.892,andar+1.),recorte_parede,Color("676181"))
		y+=andar
	recorte("rua",uv,topo+Vector2(0,h),h,tom)
	var lin:=base-Vector2(larg*.467,0.)
	var fim:=base+Vector2(larg*.467,0.)
	c.draw_line(lin,fim,Color("151023"),6.)
	c.draw_line(lin-Vector2(0,2),fim-Vector2(0,2),Color("81769b"),1.1)
	c.draw_line(lin+Vector2(0,2),fim+Vector2(0,2),Color("9c603c"),1.3)
	if n==0:
		for i in range(-5,6):
			var lampada:=topo+Vector2(larg*.082*i,h*(.504+.059*pow(i/5.,2.)))
			var intensidade:=.44+.46*cos(t*6.+i*.72)
			halo(lampada,14.,OURO,intensidade)
			c.draw_circle(lampada,1.2,Color(OURO,intensidade))
	if n==1:
		for i in [-1,0,1]:
			halo(topo+Vector2(i*larg*.292,h*.19),larg*.11,Color("ffac42"),.3+.22*cos(t*4.+i))
	if n==3:
		var eixo:=topo+Vector2(0,.29*h)
		for j in 2:
			var v:=Vector2.UP.rotated(t*(.3+1.37*j))*(.06+.055*j)*h
			c.draw_line(eixo,eixo+v,Color("302039"),1.6,true)
		halo(eixo,23.,OURO,.42)

func coluna(p:Vector2,larg:float) -> void:
	var uv:Rect2=CELULAS.rua[5]
	var h:=larg*uv.size.y/uv.size.x
	var y:=p.y
	while y<vis.end.y:
		recorte("rua",uv,Vector2(p.x,y+h),h,Color("857592"))
		y+=h-3.

func ponte(p:Vector2,larg:float,dupla:=true) -> void:
	var laje:=Rect2(p-Vector2(larg*.5,1),Vector2(larg,19.))
	if dupla:
		for lado in [-1,1]:coluna(p+Vector2(lado*(larg*.5-41.),5.),80.)
	else:coluna(p+Vector2(0,4.),larg*.78)
	c.draw_texture_rect_region(tex.pisos,laje,Rect2(DECK[1].position,Vector2(minf(larg*6.,DECK[1].size.x),DECK[1].size.y)),Color("aaa0bb"))
	c.draw_line(p-Vector2(larg*.5,1.),p+Vector2(larg*.5,-1.),Color("9b8998"),1.5)
	for j in [-1.,1.]:
		var luz:=p+Vector2(j*(larg*.5-6),6.)
		halo(luz,19.,OURO,.57+.2*cos(t*5.))
		c.draw_circle(luz,2.,OURO)

func gradil(p:Vector2,larg:float,alto:float,tom:Color) -> void:
	var a:=p-Vector2(larg*.5,alto)
	var b:=p+Vector2(larg*.5,-alto)
	c.draw_line(a,b,tom,2.6,true)
	var n:=ceili(larg/21.)
	for j in n+1:
		var pos:=a.lerp(b,float(j)/n)
		c.draw_line(pos,pos+Vector2(0,alto),tom,2.,true)
		if j==0 or j==n:c.draw_circle(pos,2.5,Color("916a45"))

func sinalizador(p:Vector2,h:float,cor:Color) -> void:
	var a:=p-Vector2(0,h)
	c.draw_line(p,a,Color("282236"),4.,true)
	c.draw_line(p-Vector2(.9,0),a-Vector2(.9,0),Color("7e644e"),1.3,true)
	c.draw_circle(a,6.,PRETO)
	c.draw_circle(a,4.,cor)
	halo(a,34.,cor,.63+.28*sin(t*4.6))

func coberta(p:Vector2,larg:float) -> void:
	# Haste, flange junto à laje e fios de sustentação.
	var topo:=p-Vector2(0,larg*.62)
	c.draw_line(p,topo,Color("18152c"),3.)
	for lado in [-1,1]:c.draw_line(topo+Vector2(0,larg*.24),p+Vector2(lado*larg*.13,0),Color("221831"),1.,true)
	for i in 3:
		var q:=topo+Vector2(0,8.+i*7.)
		var r:=Vector2(10.+i*3.,-3.)
		c.draw_line(q-r,q+r,Color("42334b"),2.,true)
	halo(topo,13.,ROSA,.7+.3*sin(t*7.))
	c.draw_circle(topo,1.5,ROSA)


# Cada sequência usa a distância à sua marca para que o gesto fique no campo de visão.
func momento(m:float,poses:Array,passo:float,inicio:float) -> int:
	return poses[clampi(floori((m-inicio)/passo),0,poses.size()-1)]

func morador(p:Vector2,h:float,id:int,plano:int,m:float) -> void:
	var cor:=Color("d3cce2") if plano==1 else Color("eee2ed")
	match id:
		6:
			predio(p,0,200.,plano)
			gradil(p-Vector2(0,2.),168.,22.,Color("2f2035"))
			# Uma fileira de lâmpadas acompanha a curva da marquise.
			var f:=momento(m,[0,0,1,1,2,2,1,0,3,3,3,1,0],2.95,-15.)
			var q:=p+Vector2(0,1.)
			contato(q,52.,OURO)
			figura("sessao",f,q,h,cor,.47 if f==3 else .50)
			var brilho_lente:=.77+.21*cos(t*21.)
			halo(q-Vector2(0,h*.74),56.,Color("99c9ff"),.22*brilho_lente)
			if f==3:
				for j in 8:
					var u:=clampf((m-8.6)/9.-.036*j,0.,1.)
					var pos:=q+Vector2(14.+u*(27.+3.*j),-h*.48-4.*u*(1.-u)*(41.+j*3.)+u*u*28.)
					c.draw_circle(pos,2.,Color("ffe48d",1.-u))
			for j in [-1.,1.]:
				sinalizador(p+Vector2(j*84.,0.),32.,Color("ffba62"))
		7:
			predio(p,1,171.,plano)
			coberta(p-Vector2(63,0),142.)
			var f:=momento(m,[0,0,1,0,1,1,2,2,3,3,3,3,2,1,0],2.61,-21.)
			var q:=p+Vector2(0,.8)
			var tela:=p-Vector2(0,h*.49)
			halo(tela,94.,Color("57cbff"),.24+.14*cos(26.*t))
			contato(q,h*.52,AZUL)
			figura("chuvisco",f,q,h*[1.,1.,1.035,1.065][f],cor)
			if f<2:
				for i in 9:
					var y:=tela.y+h*(-.184+.343*fposmod(t*3.3+i*.319,1.))
					c.draw_line(Vector2(tela.x-h*.186,y),Vector2(tela.x+h*.186,y),Color(GELO,.18+.13*cos(t*27.+i)),1.2)
		8:
			predio(p,3,164.,plano)
			for lado in [-1.,1.]:sinalizador(p+Vector2(lado*66,0),24.,Color("ff7462"))
			var f:=momento(m,[0,0,0,1,3,1,2,2,2,1,3,3,1,0],2.64,-18.)
			var centro:float=[.48,.35,.56,.43][f]
			var q:=p+Vector2(5.*sin(t*4.3),1)
			contato(q,28.,OURO)
			figura("sessao",4+f,q,h,cor,centro)
			if f==2:halo(q+Vector2(.007,-.802)*h,14.,ROSA,.85)
		11:
			ponte(p,135.,false)
			gradil(p,127.,25.,Color("302038"))
			var f:=momento(m,[0,0,1,1,2,3,3,0,1,1,2,3,0],2.61,-15.)
			var q:=p+Vector2(-8.,.6)
			contato(q,33.,OURO)
			figura("chuvisco",4+f,q,h*(.932 if f==1 or f==2 else 1.),cor,.43 if f==3 else .5)
			if f==2:
				var luz:=q+Vector2(.245,-.79)*h
				var u:=1.-fposmod((m+15.)/2.61,1.)
				halo(luz,69.,Color("ffe7ba"),u*.91)
				for j in 8:
					var r:=Vector2.RIGHT.rotated(j*TAU/8.+.16)
					c.draw_line(luz,luz+r*u*(14.+float(j%2)*16.),Color(Color.WHITE,.84*u),1.8,true)
		18,25:
			ronda(p,h,id,m,cor)
		19:
			predio(p,2,183.,plano)
			var a:=p-Vector2(66.,77.)
			var b:=p+Vector2(66.,-70.)
			for q in [a,b]:
				c.draw_line(q,Vector2(q.x,p.y),Color("251733"),4.)
				for i in 3:
					var v:Vector2=q+Vector2(0,6*i)
					c.draw_line(v-Vector2(8,0),v+Vector2(8,0),Color("3d2b38"),2.)
			for i in 3:
				cabo(a+Vector2(0,i*6),b+Vector2(0,i*6),28.+i*3.,Color("1b152b"),1.4)
			var f:=momento(m,[0,0,0,1,2,2,2,3,3,2,2,1,0],3.,-17.)
			contato(p,48.,Color("66cdb0"))
			figura("palco",f,p+Vector2(0,.7),h*(.958 if f==3 else 1.),cor)
			if f<2:
				var centro:=p-Vector2(0,h*.54)
				for j in 3:
					var u:=fposmod(j*.32+t*1.95,1.)
					for lado in [-1,1]:
						var a0:=0. if lado==1 else PI
						c.draw_arc(centro,26.+u*17.,a0-.28,a0+.28,11,Color(OURO,.72*(1.-u)),1.7,true)
		20:arame(p,h,m,cor)
		22:balanco(p,h,m,cor)
		23:guincho(p,h,m,cor)
		21,24:
			var susto:=id==24
			if susto:
				ponte(p,154.,false)
				gradil(p,142.,24.,Color("30203a"))
				for i in [-1,1]:sinalizador(p+Vector2(i*60,0),30.,Color("f85859"))
			else:
				ponte(p,185.,true)
				c.draw_line(p,p-Vector2(0,h*.86),Color("372031"),6.)
				c.draw_line(p+Vector2(-45,-h*.69),p+Vector2(45,-h*.71),Color("3d2430"),6.)
			var f:=momento(m,[0,0,1,1,2,2,2,3,3,3,2,1],2.8,-18.)
			contato(p,37.,OURO)
			figura("oficina",f+(4 if susto else 0),p+Vector2(0,.8),h*(.93 if f==3 and not susto else 1.),cor)
			if susto and f==3:halo(p-Vector2(0,h*.696),33.,Color("ff8031"),.52)
		_:acessorio(p,h,id,plano,cor)

func acessorio(p:Vector2,h:float,id:int,plano:int,cor:Color) -> void:
	if id==12:
		predio(p,2,149.,plano)
		var f:=quadro_tempo([0,0,1,1,2,2,3,1,0],6.1)
		var q:=p+Vector2(0,.8)
		contato(q-Vector2(h*.19,0),29.)
		recorte("sotao",MORDIDA[f],q,h,cor)
		for j in 3:
			var u:=fposmod(t*1.39+.36*j,1.)
			var baba:=q+Vector2(-1.5+4.*j,(-.204+.23*u*u)*h)
			c.draw_line(baba-Vector2(0,6.+u*5),baba,Color("a3d647",.79*(1.-u)),2.3,true)
		if f==3:
			for j in 6:
				var pos:=q+Vector2(h*.35+11*sin(12*t+j),-h*.49+12*cos(12*t+j))
				c.draw_circle(pos,1.7,Color("c5df58"))
		return
	if id==10 or id==26:predio(p,1,h*2.03,plano)
	else:ponte(p,155.,false)
	var uv:Rect2=NOITE[4] if id==10 else (ARCANO[4] if id==16 else ARCADE[2])
	var chave:="noite" if id==10 else ("arcano" if id==16 else "jogo")
	contato(p,h*.56)
	recorte(chave,uv,p+Vector2(0,2.),h,cor)
	if id==26:
		for i in mini(4,1+floori(fposmod(t*4.,4.))):
			var a:=p+h*Vector2(-.17,-.8+.048*i)
			c.draw_line(a,a+Vector2(14.,0),Color("6e4046"),1.)
	if id==16:halo(p-Vector2(0,h*.735),39.,AZUL,.3+.24*sin(t*9.))


func ronda(p:Vector2,h:float,id:int,m:float,cor:Color) -> void:
	var vigia:=id==18
	var larg:=276. if vigia else 337.
	var total:=larg*.60
	if vigia:
		predio(p,1,larg,1)
		gradil(p,larg*.89,22.,Color("241932"))
		for lado in [-1.,1.]:
			sinalizador(p+Vector2(lado*larg*.425,0.),52.,Color("ffb85e"))
	else:
		ponte(p,larg,true)
		gradil(p,larg*.959,26.,Color("271b2e"))
		for lado in [-1.,1.]:
			var apoio:=p+Vector2(lado*larg*.46,0.)
			sinalizador(apoio,72.,Color("f74866"))
			for j in 5:
				var u:=fposmod(j*.245+t*.72,1.)
				halo(apoio+Vector2(-30.*u,-40.-73.*u),13.+u*22.,Color("c9bbdc"),.37*(1.-u))
	var avanco:=clampf(.5+m/48.,0.,1.)
	var x:=(avanco-.5)*total
	var ciclo:=x/(h*.99)
	var f:=posmod(floori(ciclo*4.+.5),4)
	var q:=p+Vector2(x,.76)
	var porte:=h*(.972+.028*pow(sin(ciclo*TAU),2.))
	contato(q,h*.39)
	var centro:float=[.49,.46,.48,.50][f]
	figura("passos",f+(0 if vigia else 4),q,porte,cor,centro)
	if vigia:
		var lanterna:=q+Vector2([.28,.21,.29,-.14][f],[-.37,-.30,-.4,-.29][f])*porte
		halo(lanterna,24.,Color("ffa646"),.56+.18*sin(t*13.))
		halo(lanterna+Vector2(0,porte*.31),38.,OURO,.34,.13)
	else:
		halo(q-Vector2(0,porte*.69),22.,OURO,.32+.18*sin(t*5.))

func arame(p:Vector2,h:float,m:float,cor:Color) -> void:
	var a:=p-Vector2(168.,20.)
	var b:=p+Vector2(168.,-24.)
	# O mesmo cálculo da curva desenha a corda e mantém a sola sobre ela.
	var curva:=23.+1.8*sin(t*4.)
	var u:=.27+.46*smoothstep(-22.,19.,m)
	var q:=a.lerp(b,u)+Vector2(0,4.*u*(1.-u)*curva)
	for lado in [a,b]:
		coluna(lado+Vector2(0,42.),64.)
		sinalizador(lado+Vector2(0,42.),54.,Color("ffa84f"))
	cabo(a,b,curva,PRETO,3.7)
	cabo(a,b,curva,Color("b48256"),1.25)
	cabo(a+Vector2(0,43.),b+Vector2(0,43.),49.,Color("281831"),1.5)
	for j in 13:
		var fr:=(j+.5)/13.
		var luz:=a.lerp(b,fr)+Vector2(0,46.+196.*fr*(1.-fr))
		var tom:=Color("ffb554") if j%2==0 else Color("ff6196")
		c.draw_circle(luz,1.9,tom)
		halo(luz,13.,tom,.46+.34*cos(6.*t+j))
	var f:=momento(m,[0,1,0,1,2,2,3,3,3,2,0,1,0],2.83,-20.)
	var centro:float=[.50,.38,.35,.20][f]
	figura("palco",4+f,q+Vector2(0,.7),h*(.831 if f==3 else 1.),cor,centro,.031*sin(t*4.))

func balanco(p:Vector2,h:float,m:float,cor:Color) -> void:
	var fase:=m*.144
	var ang:=.317*sin(fase)
	var eixo:=Vector2(p.x,vis.position.y-12.)
	var raio:=p.y-eixo.y
	var base:=eixo+Vector2(0,raio).rotated(ang)
	var pose:=2 if sin(fase)<-.56 else (1 if sin(fase)>.56 else (3 if cos(fase)>0. else 0))
	var largura_rosto:float=[.568,.49,.54,.418][pose]
	var apoio:float=[.689,.744,.768,.681][pose]
	var tamanho:float=h*[1.,.918,.844,.986][pose]
	for lado in [-1.,1.]:
		var fixo:=eixo+Vector2(lado*.253*h,0)
		var fim:=base+Vector2(lado*.253*h,-h*.61).rotated(ang)
		c.draw_line(fixo,fim,Color("251628"),3.3,true)
		c.draw_line(fixo,fim,Color("b38451"),1.3,true)
	halo(base-Vector2(0,h*.3),h*.91,Color("bc6372"),.22)
	recorte("afeto",CELULAS.afeto[pose],base,tamanho,cor,ang,false,Vector2(largura_rosto,apoio))

func guincho(p:Vector2,h:float,m:float,cor:Color) -> void:
	var subida:=smoothstep(-28.,-3.,m)
	var saida:=smoothstep(9.,32.,m)
	var base:=p+Vector2(0,151.-151.*subida-106.*saida+2.*sin(t*4.))
	var alt:=h*1.69
	var ref:Rect2=CELULAS.rua[4]
	var largura:=alt*ref.size.x/ref.size.y
	var chao:=base+Vector2(0,alt*.121)
	for lado in [-1.,1.]:
		var a:=chao+Vector2(lado*.2*largura,-alt*.923)
		c.draw_line(a,Vector2(a.x,vis.position.y-20.),Color("20182a"),4.,true)
		c.draw_line(a,Vector2(a.x,vis.position.y-20.),Color("96694c"),1.25,true)
	halo(base-Vector2(0,h*.5),h*.72,Color("e3984e"),.32)
	figura("rua",4,chao,alt,Color("b1a0b7"))
	var f:=momento(m,[0,0,1,1,2,2,2,3,3,3,2,1],2.9,-17.)
	contato(base,.32*h)
	figura("afeto",4+f,base+Vector2(0,.65),h*(1.04 if f==3 else 1.),cor)
	var caixa:=base-Vector2(0,h*[.495,.55,.526,.932][f])
	halo(caixa,26.,Color("ff5941"),.38+.21*cos(t*10.))
	for i in [-1.,1.]:
		var v:=base+Vector2(i*largura*.445,alt*.036)
		halo(v,23.,OURO,.46+.23*sin(6.*t))
	if f==3:
		for i in 6:
			var u:=fposmod(t*1.3+.17*i,1.)
			var a:=caixa+Vector2.RIGHT.rotated(i*TAU/6.)*(17.+14.*u)
			halo(a,6.,OURO,.81*(1.-u))


func coracao(p:Vector2,h:float) -> void:
	var linhas:=["0110110","1231321","1333331","0133310","0013100","0001000"]
	var l:=h/6.*(.96+.06*cos(8*t))
	halo(p,h,Color("fd3572"),.53)
	for y in linhas.size():
		for x in 7:
			var n:=int(linhas[y][x])
			if not n:continue
			var q:=p+Vector2(x-3.5,y-3.)*l
			c.draw_rect(Rect2(q,Vector2(l-.9,l-.9)),[PRETO,Color("b74470"),Color("fff8b6"),Color("f47298")][n])
	for i in [-1.,1.]:
		for j in 3:
			var a:=p+Vector2(i*(l*3.34+j),-l*.84+l*j*.78)
			var b:=a+Vector2(i*l*(2.88-j*.62),l*(1.32*sin(t*12.+j*.27)-.8))
			c.draw_line(a,b,Color("8fc4db"),l*.58,true)

func avistamentos(plano:int) -> void:
	for caso in FIGURAS:
		if caso[5]!=plano:continue
		var id:int=caso[1]
		if id==0:
			if area==0:carteiro()
			continue
		var h:float=caso[3]
		var x:float=644.+(caso[0]-d)*caso[4]
		if x<vis.position.x-435. or x>vis.end.x+435.:continue
		var y:float=caso[2]
		var osc:=sin(t*2.6+id)
		if id==9:continue
		if id in [6,7,8,10,11,12,16,18,19,20,21,22,23,24,25,26]:
			morador(Vector2(x,y),h,id,plano,d-caso[0])
			continue
		var cor:=Color("abaed5",.93) if plano==0 else Color("cfcaec")
		var p:=Vector2(x+38.*sin(t*.89+id),y+16.*osc)
		var giro:=.089*cos(t*2.6+id)
		if id==28:
			coracao(p,h)
			continue
		var chave:String=["luar","noite","arcano","","jogo"][id/6]
		var uv:Rect2=[LUA,NOITE,ARCANO,[],ARCADE][id/6][id%6]
		if id==4:
			var a:=.34*sin(t*2.06)
			var fix:=Vector2(x,vis.position.y-20.)
			var centro:=fix+Vector2(0,134.).rotated(a)
			for m in [-1.,1.]:
				c.draw_line(fix+Vector2(26*m,0),centro+Vector2(22*m,11.).rotated(a),PRETO,3.,true)
			recorte(chave,uv,centro,h,cor,a,false,Vector2(.5,0.))
			continue
		if id==2:
			c.draw_colored_polygon(PackedVector2Array([p,p+Vector2(-96,259),p+Vector2(82,259)]),Color(VERDE,.11))
			halo(p+Vector2(0,30.),80.,VERDE,.37)
		if id in [3,13,17,29]:
			for z in 12:
				var f:=fposmod(z/12.+t*1.23,1.)
				var q:=p-Vector2(h*.49+f*78,10+cos(z*4.)*13.)
				c.draw_line(q,q-Vector2(15,2),Color(AZUL if id==29 else OURO,.68*(1.-f)),1.91,true)
		if id==15:
			halo(p,101.,Color("fe3e9b"),.26)
			for n in 2:
				var dir:=Vector2(-1+2*n,0)
				recorte(chave,uv,p+dir*(92.+12.*osc)+Vector2(0,40.+12.*sin(4.*t+n)),h*.42,cor,giro,true,Vector2(.5,.5))
		if id==27:halo(p,h*.68,VERDE,.26+.2*sin(4.5*t))
		recorte(chave,uv,p,h,cor,giro,false,Vector2(.5,.5))


func galeria_alta(g) -> void:
	for k in 2:
		var lim:Array=Rota.GALERIAS[k]
		var x:=x_m(lim[0])
		var fim:=x_m(lim[1])
		if x>vis.end.x+120 or fim<vis.position.x-120:continue
		var base:=Color("ebb089") if k==0 else Color("cab6ff")
		var acento:=OURO if k==0 else Color("f17cff")
		var larg:=(fim-x)/2.
		var fundo:=Rect2(x,vis.position.y-24,fim-x,vis.size.y+60)
		c.draw_rect(fundo,Color("0f0b1c"))
		for j in 2:
			var dst:=Rect2(x+j*larg,574.-maxf(626.,618.-vis.position.y),larg+1.,maxf(626.,618.-vis.position.y)+16.)
			c.draw_texture_rect(tex.galeria,dst,false,base)
		c.draw_rect(fundo,Color("080821",.22))
		for j in 9:
			var eixo:=x+(fim-x)*j/8.
			if eixo<vis.position.x-175 or eixo>vis.end.x+175: continue
			var ponto:=Vector2(eixo,292.+sin(j)*18.)
			halo(ponto,125.,acento,.25+.1*sin(15*t))
			halo(Vector2(eixo,565),104.,acento,.64,.17)
			if j==4:
				recorte("metal",METAL[3],Vector2(eixo,578.),569.,Color("898396"))
		if k<g.runner.tunnels.size():
			var letreiro:=Vector2(x+241.,176.)
			c.draw_rect(Rect2(letreiro-Vector2(91.,29.),Vector2(182.,42.)),Color("160f26"))
			c.draw_string(g.art.title_font,letreiro-Vector2(91.,0.),"TÚNEL %d"%g.runner.tunnels[k].number,HORIZONTAL_ALIGNMENT_CENTER,182.,23,acento)
		var a:=x+106.
		var b:=fim-106.
		for l in [a,b]:
			var topo:=Vector2(l,215.)
			halo(topo,121.,acento,.49)
			for i in 4:
				var off:=11.*i
				c.draw_polyline(PackedVector2Array([topo+Vector2(off-29.,-10),topo+Vector2(off-21.,0),topo+Vector2(off-29.,10)]),acento,4.,true)
		for v in 75:
			var p:=Vector2(x+fposmod(v*534.2-t*99.,fim-x),183.+fposmod(v*42.7-t*23,386.))
			c.draw_circle(p,1.+float(v%3)*.4,Color(acento,.45+.3*sin(t*3+v)),true,-1.,true)
		# A silhueta é revelada no escuro, antes de a galeria se abrir.
		var u:float=(d-lim[0])/(lim[1]-lim[0])
		var op:=smoothstep(.09,.37,u)*(1.-smoothstep(.75,.975,u))
		if op>0:
			var q:=Vector2(vis.get_center().x+98-220*(u-.5),vis.get_center().y+14.)
			var virar:=smoothstep(.44,.53,u)
			halo(q,438.,Color("26062c"),.92*op,.62)
			for i in [0,1]:
				var id:int=k+i
				var alpha:float=(virar if i else 1.-virar)*op
				var f:=2 if u>.33 and u<.68 else 1
				var uv:Rect2=ARTE_VULTO[id][f]
				var h:float=261.+id*32+sin(u*PI)*28.
				recorte(VERSOES[id],uv,q,h,Color(Color("111122").lerp(Color("e5c5f7"),.28+.55*virar),alpha),.0,false,Vector2(.5,.5))
			var clar:=op*exp(-abs(u-.49)*47.)
			if clar>.02:
				arco(q-Vector2(72.,343.),q+Vector2(35.,149.),3.,GELO,acento,47.)
				c.draw_rect(fundo,Color(acento,.32*clar))
			for i in 24:
				var ponto:=q+Vector2.RIGHT.rotated(i*TAU/24.+2*u)*(57+282*fposmod(i*.359+u*1.3,1.))
				c.draw_line(ponto,ponto+(ponto-q)*.041,Color(acento,.63*op),1.8,true)
		for lado in [x,fim]:
			recorte("metal",METAL[1],Vector2(lado,580.),637.,Color("71677b"))

func portas() -> void:
	for k in 2:
		var a:=x_m(Rota.GALERIAS[k][0])
		var b:=x_m(Rota.GALERIAS[k][1])
		if a>vis.end.x+241. or b<vis.position.x-241:continue
		for y in [vis.position.y+13.,vis.end.y-6.]:
			c.draw_line(Vector2(a,y),Vector2(b,y),PRETO,31.)
			c.draw_line(Vector2(a,y+14.),Vector2(b,y+14.),Color("8c5c48"),4.)
		for x in [a,b]:
			if x<vis.position.x-258. or x>vis.end.x+258.:continue
			var h:=maxf(vis.size.y+60.,650.)
			var pe:=Vector2(x,vis.end.y+28.)
			var op:=.38+.62*smoothstep(65.,294.,absf(x-206.))
			recorte("metal",METAL[3],pe,h,Color(Color("a894a8"),op))
			halo(pe-Vector2(0,h*.62),104.,OURO,.49*op)
		for j in 8:
			var p:=Vector2(a+(j+.5)*(b-a)/8.,vis.position.y)
			c.draw_line(p,p+Vector2(0,43+j%2*31),PRETO,5.)
			p.y+=43+j%2*31
			c.draw_circle(p,10.,PRETO)
			c.draw_circle(p,6.,OURO)
			halo(p,69.,OURO,.38)

func adorno(p:Vector2,altura:float,idx:int) -> void:
	var src:Rect2=METAL[idx]
	var tam:=maxf(112.,altura+95.)
	var larg:=minf(53.,tam*src.size.x/src.size.y)
	c.draw_texture_rect_region(tex.metal,Rect2(p.x-larg*.5,p.y-2,larg,tam),src)
	var luz:=OURO if idx!=2 else ROSA
	halo(p+Vector2(0,tam*.51),37.,luz,.44+.14*sin(5.*t))


func ataque(g) -> Dictionary:
	var melhor:Dictionary={}
	var margem:=2.
	for e in g.runner.entities:
		if not e.has("tel") or e.tel not in Rota.SOMBRA: continue
		var eta:float=(e.x-MonsterCatalog.ANCHOR)/g.runner.speed
		if eta<-.51 or eta>1.75 or absf(eta-.37)>=margem:continue
		margem=absf(eta-.37)
		melhor=e
	return melhor

func perseguidor(g) -> void:
	alerta=ataque(g)
	var op:=smoothstep(165.,214.,d)
	if d<165.:
		op=smoothstep(49.,70.,d)*(1.-smoothstep(93.,112.,d))*.52
	if op<=.01:return
	var f:=forma
	var altura:float=[149.,207.,253.][f]+sin(t*3.7)*6.
	var pe:=Vector2(vis.position.x+150.+f*46.+61*sin(t*1.9),361.+f*43.+23.*sin(2.6*t))
	var pose:int=[0,0,1,1,2,2,1,1][floori(t*(4.+f*.76))%8]
	var ang:=.052*sin(4.*t)
	var carga:=0.
	var eta:=99.
	var garras:=false
	var alvo:=Vector2.ZERO
	var tom:=Color("f52659")
	if not alerta.is_empty():
		eta=(alerta.x-MonsterCatalog.ANCHOR)/g.runner.speed
		carga=smoothstep(1.72,1.19,eta)*smoothstep(-.5,-.11,eta)
		garras=alerta.tel=="bote"
		alvo=Vector2(alerta.x,alerta.y)
		pose=1 if eta>1.55 else (3 if eta>1.07 else 4)
		if garras:
			var dive:=smoothstep(1.18,.10,eta)*smoothstep(-.5,-.14,eta)
			pose=2 if eta>1.18 else (3 if eta>.9 else (4 if eta>.55 else 5))
			var fim:=alvo-Vector2(altura*.55,3.)
			pe=pe.lerp(fim,dive)-Vector2(0,63*sin(PI*dive))
			ang*=1.-dive
		else:
			var alvo_h:=160. if alerta.tel=="alto" else (116. if alerta.tel=="duplo" else 40.)
			alvo.y-=alvo_h
			var avance:=smoothstep(1.07,.82,eta)*smoothstep(.01,.68,eta)
			pe+=Vector2(-19.+64.*avance,6.-15.*sin(PI*carga))*carga
			tom=Color("ff386b") if alerta.tel!="alto" else Color("b677ff")
	if d<165.:
		pe=Vector2(580.+(87.-d)*19.,298.-38.*sin(3*t))
		altura=121.
	var uv:Rect2=ARTE_VULTO[f][pose]
	var largo:=altura*uv.size.x/uv.size.y
	if pose==4:
		var fator:=minf(1.,420./largo)
		altura*=fator
		largo*=fator
	if d>=165. and not garras:
		pe.y=maxf(pe.y,vis.position.y+65.+altura)
	var centro:=pe-Vector2(0,altura*.52)
	var paleta:=Color("c1bedf").lerp(Color.WHITE,carga)
	halo(centro,altura*.93,tom,op*(.22+.15*carga))
	if f>0:
		for j in 22:
			var frac:=fposmod(t*1.12+j*.249,1.)
			var p:=centro+Vector2(-frac*182.,sin(j*2.783+frac)*111.*altura/285.)
			c.draw_line(p,p-Vector2(11,6),Color(tom,op*(1.-frac)*.73),1.8,true)
	recorte(VERSOES[f],uv,pe,altura,Color(paleta,.96*op),ang)
	if alerta.is_empty() or garras:return
	# As coordenadas das garras são locais à pose. A órbita acompanha a inclinação do corpo.
	if eta>1.55 or eta<.51:return
	var juntas:Vector2=[Vector2(.626,.711),Vector2(.706,.677),Vector2(.714,.548)][f]
	var abertas:Vector2=[Vector2(.844,.633),Vector2(.883,.576),Vector2(.901,.537)][f]
	var coleta:Rect2=ARTE_VULTO[f][3]
	var fechado:=Vector2((juntas.x-.5)*altura*coleta.size.x/coleta.size.y,(juntas.y-1.)*altura)
	var estendido:=Vector2((abertas.x-.5)*largo,(abertas.y-1.)*altura)
	var mao:=pe+fechado.lerp(estendido,smoothstep(1.12,.976,eta)).rotated(ang)
	var sai:=smoothstep(1.01,.61,eta)
	var forca:=smoothstep(1.55,1.16,eta)*smoothstep(.54,.73,eta)
	var raio:=(28.+3.7*f)*forca*(1.+.05*sin(24.*t))
	var violeta:=Color("b151ff")
	var cor:=violeta.lerp(tom,.64)
	halo(mao,raio*3.3,cor,.84*forca)
	for j in 13:
		var s:=fposmod(t*1.83+j*.251,1.)
		var theta:=j*2.4+5.*s
		var v:=Vector2.RIGHT.rotated(theta)
		var pos:=mao+v*(raio*.48+48.*(1.-s))
		c.draw_line(pos,pos-v.rotated(1.07)*6.,Color(Color("ffdfff"),sin(PI*s)*forca),1.45,true)
	var par:bool=alerta.tel=="duplo"
	var focos:=[alvo]
	if par:focos=[Vector2(alerta.x,alerta.y-Rota.TOPO-13.),Vector2(alerta.x,alerta.y-22.)]
	for fim:Vector2 in focos:
		var orb:=mao
		if sai>0.:
			var delta:=fim-mao
			var curva:=clampf(delta.length()*.24,14.,109.)
			var pts:=PackedVector2Array()
			var ponta:=maxf(.0,sai-.52)
			for i in 18:
				var u:=lerpf(ponta,sai,i/17.)
				orb=mao.lerp(fim,u)-Vector2(0,curva*sin(PI*u))
				pts.append(orb)
			c.draw_polyline(pts,Color(cor,.16*forca),11.,true)
			c.draw_polyline(pts,Color(cor,.76*forca),3.5,true)
			c.draw_polyline(pts,Color(GELO,.92*forca),1.2,true)
		var r:=raio*(1.-.36*sai)
		halo(orb,r*2.45,cor,.94*forca)
		if r>.5:
			recorte("marca",IMPULSOS[0],orb,r*2.34,Color(Color.WHITE,forca),sin(6.*t)*.21-.65*sai,false,Vector2(.5,.5))
		if sai<=0.:break

func selo(p:Vector2,r:float,tom:Color,op:float) -> void:
	if op<.02:return
	var q:=p-Vector2(0,2.)
	var cor:=tom.lerp(Color("fff1da"),.48)
	halo(q,r*1.66,tom,.7*op,.19)
	# Projeção no plano das telhas, com dois anéis em rotação oposta.
	for i in 2:
		var v:=.79 if i==1 else 1.
		for j in 4:
			var pts:=PackedVector2Array()
			var ang:=j*PI*.5+t*(2. if i else -1.3)
			for a in 11:
				var theta:=ang+.131*a
				pts.append(q+Vector2(r*cos(theta),9.*sin(theta))*v)
			c.draw_polyline(pts,Color(tom,.43*op),3.6,true)
			c.draw_polyline(pts,Color(cor,op*.92),1.3,true)
	for i in 10:
		var a:=TAU*i/10.-t*1.3
		var pos:=q+Vector2(r*cos(a),9.*sin(a))
		var u:=fposmod(.17*i+t*1.46,1.)
		var b:=pos-Vector2(0,23.*u)
		c.draw_line(b,b-Vector2(0,5.),Color(cor,op*(1.-u)),1.6,true)
		if i%2==0:halo(pos,8.,cor,op)

func lanca(q:Vector2,par:bool,baixo:bool,op:float) -> void:
	var tom:=Color("ff2a76") if baixo else Color("ba51ff")
	var tint:=Color("ff6986") if baixo else Color.WHITE
	var h:=(47. if par else 65.)*(.74+.26*op+.06*sin(21.*t))
	var n:=Vector2(.33,.5)
	var luz:=.5+.5*sin(21.*t)
	halo(q,h*1.56,tom,op*.82,.52)
	recorte("marca",IMPULSOS[2],q+Vector2(15.+7.*luz,0.),h*.88,Color(tint,op*(.42+.42*luz)),0.,false,n)
	recorte("marca",IMPULSOS[1],q,h,Color(tint,op),0.,false,n)
	for j in 11:
		var u:=fposmod(j*.178+3.13*t,1.)
		var v:=q+Vector2((u-.16)*h*1.98,sin(j*2.14+u*3.7)*h*(.18+.23*u))
		c.draw_line(v,v+Vector2(6.+5.*u,-2.*cos(j)),Color(tom.lerp(GELO,.56),op*(1.-u)),1.4,true)

func disparo(e:Dictionary,p:Vector2,eta:float) -> void:
	if eta>1.64:return
	var op:=smoothstep(1.64,1.29,eta)
	var k:=smoothstep(.83,.54,eta)
	var duplo:bool=e.tel=="duplo"
	var alto:bool=e.tel=="alto"
	var cor:=Color("ff235a")
	var raio:=46. if duplo else (104. if e.tel=="rajada" else 62.)
	selo(p,raio,VERDE if alto else cor,op)
	if duplo:
		var meio:=p-Vector2(0,138.)
		halo(meio,58.,VERDE,.39*op,.54)
		if eta>.26:
			for j in 3:
				var centro:=meio+Vector2(-15+15*j+4.*sin(11.*t),0)
				var tri:=PackedVector2Array([centro+Vector2(-6,-8),centro,centro+Vector2(-6,8)])
				c.draw_polyline(tri,Color(PRETO,op),7.,true)
				c.draw_polyline(tri,Color(VERDE,op),4.,true)
	if alto or duplo:
		var nivel:=Rota.TOPO+13. if duplo else 166.
		lanca(p-Vector2(0,nivel),duplo,false,k)
		if duplo:lanca(p-Vector2(0,22.),true,true,k)
		elif eta>.33:
			var seta:=p-Vector2(0,40.+6.*cos(10.*t))
			var tri:=PackedVector2Array([seta+Vector2(-13,-11),seta,seta+Vector2(13,-11)])
			c.draw_polyline(tri,Color(PRETO,op),8.,true)
			c.draw_polyline(tri,Color(VERDE,op),4.,true)
	else:
		var quant:=3 if e.tel=="rajada" else 1
		for i in quant:
			var h:=47.+10.*sin(t*9.+i*2.5)
			var ponto:=p+Vector2(69.*(i-(quant-1)*.5),-h)
			var a:=clampf(k*1.62-i*.25,.0,1.)
			halo(ponto,85.,cor,.8*a,.62)
			recorte("metal",METAL[5],ponto,54.-i*5.,Color(Color.WHITE,a),0.,true,Vector2(.24,.5))
			for j in 9:
				var u:=fposmod(j*.179+t*2.,1.)
				var v:=ponto+Vector2(121.*u,18.*sin(j*3.38+4.*u)-11.*u)
				c.draw_line(v,v+Vector2(6.+4.*u,0),Color(OURO.lerp(cor,u),a*(1.-u)),1.6,true)
		if eta>.40:marca(p-Vector2(0,114),OURO)


func aviso_ataque(g,tela:Rect2) -> void:
	var ameaca:=ataque(g)
	if ameaca.is_empty():return
	var eta:float=(ameaca.x-MonsterCatalog.ANCHOR)/g.runner.speed
	if eta<-.08 or eta>1.52:return
	var titulos:={"alto":"FIQUE NO CHÃO","baixo":"PULE","rajada":"SEGURE O PULO","duplo":"TOQUE CURTO","bote":"PULE A GARRA"}
	var cor:Color=VERDE if ameaca.tel=="alto" else (OURO if ameaca.tel=="duplo" else Color("ff688e"))
	var centro:=Vector2(tela.end.x-224.,tela.position.y+137.)
	var caixa:=Rect2(centro-Vector2(150.,23.),Vector2(300.,46.))
	g.panel(caixa,Color("130b22f4"),cor,9,2,false)
	var v:=clampf(1-eta/1.52,0,1)
	c.draw_arc(centro-Vector2(124,0),12,-PI*.5,-PI*.5+v*TAU,25,cor,4.,true)
	g.home_menu.label(g,titulos[ameaca.tel],centro+Vector2(12,8),23,cor,true,239)


# O mesmo intervalo que abre uma falha na colisão recorta a passarela.
func pisos(g) -> void:
	sincronizar(g)
	var r=g.runner
	var vaos:Array=[]
	for e in r.entities:
		if e.kind=="gap" and e.x<vis.end.x+140. and e.x+e.width>vis.position.x-120.:
			vaos.append(e)
	for s in r.terrain.segments:
		var a:=maxf(vis.position.x-4.,float(s.start)-w)
		var b:=minf(vis.end.x+4.,float(s.end)-w)
		if b<=a:continue
		var y:float=r.FLOOR-s.height
		for e in vaos:
			if e.x>=b or e.x+e.width<=a:continue
			if e.x>a:trecho_piso(a,e.x,y)
			a=e.x+e.width
		if b>a:trecho_piso(a,b,y)
		if s.height>0 and float(s.start)-w>vis.position.x-90.:
			marca(Vector2(s.start-w-33.,y+21.),OURO)
	for e in vaos:
		var tm:=trecho((w+e.x-MonsterCatalog.ANCHOR)/30.)
		var cor:=OURO if not e.ponte else ROSA
		var p:=Vector2(e.x,e.y)
		var fim:=p+Vector2(e.width,0)
		if e.ponte:
			var dz:=maxf(0.,t-e.desaba) if not e.shut else 0.
			var alerta:=smoothstep(790.,180.,e.x-MonsterCatalog.ANCHOR)
			for j in 3:
				var u:=float(e.width)/3.
				var freio:=maxf(0.,dz-.032*j)
				var pos:=p+Vector2(u*(j+.5)+freio*(j-1)*30.,1114.*freio*freio)
				var racha:=sin(t*30.+2.*j)*alerta
				c.draw_set_transform(pos+Vector2(0,racha*2.),racha*.048+freio*(j-1.4)*3.)
				c.draw_texture_rect_region(tex.pisos,Rect2(-u*.5,0,u+1.,49.),Rect2(51.+j*261.,487,248,135),Color("ff9987"))
				c.draw_set_transform(Vector2.ZERO)
			if e.shut:
				c.draw_line(p,fim,Color(ROSA,.74+.2*sin(t*23)),4.)
		for borda in [p,fim]:
			c.draw_line(borda,borda+Vector2(0,37),Color("211026"),7.)
			c.draw_line(borda,borda+Vector2(0,32),cor,3.)
			halo(borda,44.,cor,.66)
		if e.x>MonsterCatalog.ANCHOR-80.:
			marca(p-Vector2(48,26),cor)
		if tm!=0:
			cabo(p+Vector2(0,63.),fim+Vector2(0,66.),125.,Color("211329"),6.)
	for n in range(4):
		if not r.city_signals.has(n):continue
		var x:=x_m(Rota.ANTENAS[n][0])
		if x<vis.position.x-210 or x>vis.end.x+170.: continue
		var solo:float=r.ground_y(x)
		var p:=Vector2(x,solo-Rota.ANTENAS[n][1])
		antena(p,solo,true)
		var k:=clampf((t-r.sinal.pulsos.get(n,t-2.))/.89,0.,1.)
		c.draw_arc(p,10.+k*194.,0,TAU,66,Color(VERDE,.87*(1.-k)),3.,true)
		if k<.89:halo(p,170.,AZUL,.7*(1.-k))
	for s in r.terrain.segments:
		if s.height<1.:continue
		var y:float=r.FLOOR-s.height
		for limite in [s.start,s.end]:
			var x:float=limite-w
			if x<vis.position.x-70. or x>vis.end.x+70.:continue
			var sinal:=1. if limite==s.start else -1.
			var p:=Vector2(x+sinal*17,y)
			adorno(p,s.height,trecho((limite-MonsterCatalog.ANCHOR)/30.))
			c.draw_line(Vector2(x,y+1),Vector2(x,y+s.height),Color("221627"),4.)
			c.draw_line(Vector2(x+sinal*2.,y+3.),Vector2(x+sinal*2.,y+s.height-3.),Color(TONS[area],.61),1.7)
	rastro_fitas(g)
	var porta:=x_m(Rota.TOTAL)
	if porta<vis.end.x+380:
		var ponto:=Vector2(porta,574)
		trelica(ponto-Vector2(0,367),369.,78.)
		peca(7,ponto-Vector2(0,247),127)
		var tom:=VERDE if r.sinal.completo(r) else ROSA
		var faixa:=Rect2(porta-109.,371.,218.,49.)
		g.panel(faixa,Color("160f28"),tom,9,2,false)
		g.home_menu.label(g,"SUBESTAÇÃO",faixa.get_center()+Vector2(0,8),24,tom,true,192)
		for j in 2:
			halo(ponto-Vector2(78-j*156,162),47.,tom,.88)

func trecho_piso(ini:float,fim:float,y:float) -> void:
	var x:=ini
	while x<fim-.01:
		var mundo:=w+x-MonsterCatalog.ANCHOR
		var j:=trecho((mundo+.01)/30.)
		var gal:=(mundo>=350.*30. and mundo<426.*30.) or (mundo>=816.*30. and mundo<892.*30.)
		var limite:float=[376.*30.,842.*30.,INF][j]
		var u:=fposmod(mundo,908.)
		var tamanho:=minf(fim-x,minf(908.-u,limite-mundo))
		if tamanho<.004:
			x+=.005
			continue
		for borda in [350.,426.,816.,892.]:
			if mundo+.001<borda*30.:tamanho=minf(tamanho,borda*30.-mundo)
		if gal:j=2
		var src:Rect2=DECK[j]
		var px:=src.size.x/908.
		var h:=src.size.y/px
		if j==0:
			c.draw_rect(Rect2(x,y+28,tamanho+.75,maxf(0.,vis.end.y-y+1.)),Color("1d1326"))
			for n in range(floori((mundo+80.)/162.),ceili((mundo+tamanho+80.)/162.)):
				var dx:=n*162.-mundo-80.
				if dx>1 and dx<tamanho-3:
					c.draw_line(Vector2(x+dx,y+73.),Vector2(x+dx,vis.end.y+1),Color("37243a"),3.)
		else:
			for n in range(floori(mundo/375.),ceili((mundo+tamanho)/375.)):
				var dx:=n*375.-mundo+53.
				if dx<0. or dx>tamanho: continue
				var l:=Vector2(x+dx,y+h-12.)
				c.draw_line(l,l+Vector2(0,338),Color("170f23"),24.)
				c.draw_line(l,l+Vector2(0,338),Color("453346"),10.)
				c.draw_line(l,l+Vector2(187,339),Color("1b1227"),14.,true)
		var uv:=Rect2(src.position+Vector2(u*px,0),Vector2(tamanho*px,src.size.y))
		c.draw_texture_rect_region(tex.pisos,Rect2(x,y-2,tamanho+.6,h),uv)
		c.draw_line(Vector2(x,y),Vector2(x+tamanho,y),Color(TONS[j],.68),2.)
		x+=tamanho

func marca(p:Vector2,tom:Color) -> void:
	p.y+=3.*sin(t*8.)
	halo(p,38.,tom,.45)
	for j in 2:
		var at:=p+Vector2(0,j*10)
		var pts:=PackedVector2Array([at-Vector2(10,0),at-Vector2(0,7),at+Vector2(10,0)])
		c.draw_polyline(pts,PRETO,7.,true)
		c.draw_polyline(pts,tom,3.5,true)

func maquinas() -> Texture2D:
	var img:=Image.new()
	img.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/avenida/evolucao-maquinas.webp"))
	var dados:=img.get_data()
	var mapa:=PackedByteArray()
	for j in 256:mapa.append(roundi(255.*smoothstep(226.,243.,j)))
	for j in range(3,dados.size(),4):
		var a:=int(dados[j])
		dados[j]=mapa[a]
		if a>225 and a<242:
			var teto:=roundi(62+193*smoothstep(231.,243.,a))
			dados[j-3]=mini(dados[j-3],teto)
			dados[j-2]=mini(dados[j-2],teto)
			dados[j-1]=mini(dados[j-1],teto)
	img.set_data(img.get_width(),img.get_height(),false,Image.FORMAT_RGBA8,dados)
	img.fix_alpha_edges()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func antena(p:Vector2,solo:float,acesa:bool) -> void:
	var cor:=VERDE if acesa else AZUL
	var alto:float=solo-p.y
	var top:=p
	var pe:=Vector2(p.x,solo+2.)
	halo(pe,104.,PRETO,.96,.12)
	halo(pe,78.,cor,.64,.12)
	if alto>100.:
		recorte("maquinas",MAQUINAS[1],pe,(alto+3.)/.902,Color("8affb9") if acesa else Color.WHITE)
		for j in 3:
			var k:=fposmod(t*1.24+j*.333,1.)
			var q:=pe.lerp(p,.09+.69*k)
			halo(q,19.,cor,.61)
			c.draw_circle(q,2.,Color.WHITE)
	else:
		recorte("maquinas",Rect2(1006,290,293,211),pe,33.)
		peca(0,pe-Vector2(0,19),66.,Color("81ffaa") if acesa else Color.WHITE)
		top.y=solo-72.
	halo(top,89.,cor,.44+.18*sin(10*t))
	for n in 3:
		var k:=fposmod(t*1.21+n/3.,1.)
		for lado in [0.,PI]:
			c.draw_arc(top,26.+47.*k,lado-.63,lado+.63,14,Color(cor,.91*(1.-k)),2.9,true)
	if acesa:
		halo(top,41.,VERDE,.76)
		c.draw_polyline(PackedVector2Array([top-Vector2(12,1),top+Vector2(-3,9),top+Vector2(13,-10)]),GELO,4.,true)

func fita(p:Vector2,altura:float) -> void:
	var envelope:=.48+.35*sin(6*t)
	var a:=t*2.52
	var q:=p+Vector2(0,6.*sin(a))
	var tam:=Vector2(79.+6.*cos(a),57.)
	halo(Vector2(p.x,altura),66.,OURO,.32,.085)
	for j in 6:
		var u:=fposmod(t*1.18+j*.17,1.)
		var v:=Vector2(q.x+sin(4.*j+u)*23.,lerpf(altura-5,q.y+22,u))
		c.draw_line(v,v-Vector2(0,6),Color(OURO,.71*sin(u*PI)),2.,true)
	halo(q,77.,OURO,.39+envelope*.27)
	c.draw_set_transform(q,.088*sin(a+.5))
	c.draw_texture_rect_region(tex.maquinas,Rect2(-tam*.5,tam),MAQUINAS[3])
	for lado in [-1.,1.]:
		var b:=Vector2(lado*tam.x*.187,-6.)
		for j in 3:
			var vetor:=Vector2.RIGHT.rotated(t*5.75+j*TAU/3.)
			c.draw_line(b+vetor*1.4,b+vetor*4.8,OURO,1.5,true)
	c.draw_set_transform(Vector2.ZERO)
	for j in 3:
		var u:=fposmod(t*.7+j*.333,1.)
		var x:=q+Vector2(cos(u*TAU)*50.,sin(u*TAU)*33.)
		var h:=4.+3.*sin(17.*t+j)
		c.draw_line(x-Vector2(h,0),x+Vector2(h,0),Color.WHITE,1.5,true)
		c.draw_line(x-Vector2(0,h),x+Vector2(0,h),OURO,1.5,true)

func rastro_fitas(g) -> void:
	for indice in g.runner.sinal.gravacoes:
		var dt:float=t-g.runner.sinal.gravacoes[indice]
		if dt<0. or dt>.7:continue
		var k:=dt/.7
		var x:=x_m(Rota.FITAS[indice][0])
		var q:=Vector2(x,g.runner.ground_y(x)-Rota.FITAS[indice][1])
		halo(q,132.,OURO,.65*(1.-k))
		for j in 12:
			var v:=Vector2.RIGHT.rotated(j*PI/6.-k)
			c.draw_line(q+v*(22.+74.*k),q+v*(30.+91.*k),Color(OURO,1.-k),3.,true)
		recorte("maquinas",MAQUINAS[3],q-Vector2(0,72*k),60.*(1.-k*k),Color(Color.WHITE,1.-k*k),.6*k,false,Vector2(.5,.5))

func forno(p:Vector2) -> void:
	var calor:=.76+.16*cos(t*17.)+.07*sin(t*33.)
	var brasa:=Color("ff5520")
	var q:=p-Vector2(0,92.)
	halo(p,109.,PRETO,.99,.19)
	halo(p,118.,brasa,.83*calor,.18)
	for j in 7:
		var u:=fposmod(t*.66+.146*j,1.)
		var centro:=q+Vector2(16.*sin(u*7.+j)-u*52.,-134.*u)
		halo(centro,20.+36.*u,Color("705263"),.44*(1.-u))
	halo(q,119.,brasa,.76*calor,.81)
	recorte("maquinas",MAQUINAS[0],p+Vector2(0,3.),113.)
	# A base do fogo fica atrás do lábio metálico mesmo quando a chama estica.
	var f:=floori(t*13.)%6
	var origem:=Rect2((f%3)*512,512*floori(f/3.)+88,512,329)
	var h:=52.+3.8*sin(t*10.8)
	c.draw_texture_rect_region(tex.fogo,Rect2(q.x-51.,q.y-h+1.,102.,h),origem)
	halo(q-Vector2(0,8.),75.,Color("ffae24"),.42*calor,.29)
	halo(p-Vector2(0,34.),54.,brasa,calor*.97,.74)
	for j in [-1,1]:halo(p+Vector2(14.*j,-66.),14.,brasa,calor,.6)
	for i in 15:
		var u:=fposmod(t*(1.09+.16*(i%4))+i*.427,1.)
		var org:=Vector2(37.*sin(2.8*i),-17.-13.*absf(cos(i)))
		var vel:=Vector2(8.*sin(10.*u+i)-u*u*57.,-u*(46.+i*2.6))
		var v:=q+org+vel
		var cor:=Color("ffeb83").lerp(brasa,u)
		c.draw_line(v,v+Vector2(3.*u,3.),Color(cor,1.-u),1.8,true)
		halo(v,7.,cor,(1.-u)*.77)

func descarga(im:Dictionary) -> void:
	var idade:float=t-im.t
	var u:=clampf(idade/.76,0.,1.)
	var p:=Vector2(im.x-w,im.solo)
	var foco:=p-Vector2(0,73.)
	var azul:=Color("18e6ff")
	var violeta:=Color("7851fe")
	var branco:=Color("f2ffff")
	var brilho_forte:=1.-smoothstep(.06,.48,idade)
	halo(p,150.,azul,.78*(1.-u),.17)
	halo(foco,172.,violeta,brilho_forte*.88)
	if idade<.4:
		var etapa:=3 if idade<.066 else (4 if idade<.20 else 5)
		recorte("marca",IMPULSOS[etapa],foco,107.+u*249.,Color(Color.WHITE,1.-smoothstep(.23,.4,idade)),.39*u,false,Vector2(.5,.5))
	# O choque no escudo também solta faíscas, mas só a baixa real ganha um corpo ejetado.
	var ini:Vector2=im.pe-Vector2(w,49)
	# Conserva o impulso do corredor para que até o último da fila apareça até o fim.
	var percurso:float=w-im.origem
	var recuo:=clampf(ini.x+percurso-vis.position.x-86.,0.,113.)
	var centro:=ini+Vector2(percurso-u*u*recuo,-132.*4.*u*(1.-u)+u*42.)
	if im.baixa:
		var idx:=[0,1,2,2,3,4,2,3,4,5,5,5]
		var f:int=idx[mini(idx.size()-1,floori(idade*16.))]
		var alpha:=1.-smoothstep(.58,.76,idade)
		var ang:=-.12-.22*sin(33.*idade)*(1.-u)-1.74*pow(u,3.)
		var uv:=Rect2((f%3)*512,floori(f/3.)*512,512,512)
		halo(centro,99.,azul,alpha*.72)
		halo(centro,74.,Color("2c144c"),alpha)
		recorte("choque",uv,centro,127.,Color(Color.WHITE,alpha),ang,false,Vector2(.5,.5))
		if idade<.32:
			arco(foco,centro+Vector2(-23.,26.),1.8,branco,azul,11.)
		if idade<.53:
			for i in [-1,1]:
				var a:=centro+Vector2(i*21.,-38.)
				var b:=centro+Vector2(i*32.,23.)
				arco(a,b,1.3,branco,azul,7.)
		else:
			for j in 3:halo(centro-Vector2(18.*sin(2.*j),46.+(j+1)*u*15.),17.+j*4.,Color("9c98c6"),alpha*.43)
	for j in 24:
		var cor:=azul if j%3 else OURO
		var a:=-PI*(.04+.92*fposmod(.618*j,1.))
		var v:=Vector2.RIGHT.rotated(a)*(142.+34.*(j%6))
		var q:=foco+v*idade+Vector2(0,429.*idade*idade)
		if q.y>p.y:continue
		c.draw_line(q,q+(v+Vector2(0,858.*idade))*.027,Color(cor,1.-u),2.,true)
		halo(q,8.,cor,1.-u)


func quadro(p:Vector2) -> void:
	halo(p,119.,ROSA,.54,.2)
	recorte("maquinas",MAQUINAS[2],p+Vector2(0,3.),149.)
	var q:=p-Vector2(0,134)
	for lado in [-1,1]:
		halo(q+Vector2(36.*lado,0.),41.,AZUL,.77)
		halo(p+Vector2(58.*lado,-48.),19.,ROSA,.6+.37*sin(t*18))
	arco(q-Vector2(35,0),q+Vector2(35,0),2.,Color.WHITE,AZUL,11.)
	if sin(13.*t)>.42:
		arco(q-Vector2(33,0),p-Vector2(58.,19.),1.4,GELO,AZUL,16.)
	halo(q,66.,AZUL,.41+.3*sin(t*10))


func item(g,e:Dictionary) -> void:
	var p:=Vector2(e.x,e.y)
	var dist:=p.x-MonsterCatalog.ANCHOR
	var eta:float=dist/maxf(g.runner.speed,1.)
	if e.kind=="city_relay":
		antena(p,g.runner.ground_y(p.x),false)
		return
	if e.kind=="fita":
		fita(p,g.runner.ground_y(p.x))
		return
	if e.tel in Rota.SOMBRA and e.tel!="bote":
		disparo(e,p,eta)
		return
	var aviso:=smoothstep(1.65,.51,eta)
	var pulso:=.67+.29*sin(21*t)
	halo(p,82.,ROSA,aviso*pulso,.27)
	match e.tel:
		"chamine":forno(p)
		"quadro":quadro(p)
		"carga":
			var baixar:=smoothstep(1.29,.42,eta)
			var y:=p.y-187.*(1.-baixar)+7.*sin(t*19.)*baixar*(1.-smoothstep(.41,.91,baixar))
			var topo:=Vector2(p.x,y-171.)
			for j in [-1.,1.]:
				c.draw_line(Vector2(p.x+13*j,vis.position.y-10.),topo+Vector2(12*j,0),PRETO,5.,true)
				c.draw_line(Vector2(p.x+13*j,vis.position.y-10.),topo+Vector2(12*j,0),Color("b18a67"),1.5,true)
			peca(5,Vector2(p.x,y),176.)
			if baixar<1.:
				for lado in [-1.,1.]:
					c.draw_line(p+Vector2(38.*lado,-8.),p+Vector2(38.*lado,-27.),OURO,3.)
				halo(p,97.,ROSA,pulso,.12)
		"bote","raio":
			selo(p,55.,Color("e24b7c") if e.tel=="bote" else OURO,aviso)
			var cor:=Color("e285ff") if e.tel=="bote" else OURO
			if eta>0.12:
				var centro:=p-Vector2(0,44)
				halo(centro,74,ROSA,pulso)
				c.draw_arc(centro,27,0,TAU,40,Color(PRETO,.94),12,true)
				c.draw_arc(centro,27,-PI*.5,-PI*.5+TAU*clampf(1.-eta/2.,.02,1.),36,cor,4.,true)
				g.home_menu.label(g,"!",centro+Vector2(0,12),35,Color.WHITE)
			if e.tel=="raio":
				if eta<.28:
					var a:=minf(1.,maxf(0.,(eta+.5)*3.))
					if a>.0:
						arco(p-Vector2(65,675),p,3.5,Color.WHITE,Color("e886ff"),31.)
						halo(p,133.,Color("b58eff"),a)
						halo(p,86.,Color.WHITE,a,.27)
						if eta>.16:c.draw_rect(vis,Color("dbcaff",.115))
				if eta<.31:peca(6,p,85)
			else:
				if eta<.32:
					for z in 3:
						c.draw_arc(p-Vector2(0,39.),35.+z*8.,-.63+z*.16,1.66+z*.19,18,Color("fc5689",.87),3.,true)
	if dist>14 and dist<680:
		var y:=165. if e.tel=="chamine" else (179. if e.tel=="quadro" else 93.)
		if e.tel=="carga":y=205.
		marca(p-Vector2(0,y),OURO if e.tel=="chamine" else ROSA)

func frente(g) -> void:
	sincronizar(g)
	if sala<0:chuva(vis,t,52+area*40,.32+.12*area,.235)
	if area>0:
		for i in 47:
			var f:=fposmod(i*57.7+t*(.3+.19*(i%3)),1.)
			var pos:=Vector2(vis.position.x+fposmod(351.1*i-t*135.,vis.size.x),vis.end.y-f*vis.size.y)
			var cor:=OURO if area==1 else Color("d3bdff")
			var a:=sin(PI*f)*.61
			c.draw_line(pos,pos+Vector2(3.,6.),Color(cor,a),1.+i%2,true)
			if i%3==1:halo(pos,13,cor,a*.63)
	portas()
	var im:Dictionary=g.runner.sinal.choque
	if im.get("quadro",false):
		if t-im.t<.78:descarga(im)
		return
	if not im.is_empty() and t-im.t<.44:
		var u:float=(t-im.t)/.44
		var q:=Vector2(im.x-w,im.y)
		for j in 14:
			var f:=Vector2.RIGHT.rotated(j*TAU/14.)
			c.draw_line(q+f*(11+u*74.),q+f*(21.+u*95.),Color(ROSA,1.-u),3.)
		halo(q,118.,ROSA,1.-u)

func hud(g,r:Rect2) -> void:
	sincronizar(g)
	aviso_ataque(g,r)
	var estado=g.runner.sinal
	var n:int=g.runner.city_signals.size()
	var cor:Color=TONS[area]
	var painel:=Rect2(r.position.x+23,r.end.y-96.,395.,76.)
	g.panel(painel,Color("100e24ee"),Color(cor,.83),10,2,false)
	var p:=painel.position
	var nome:String=NOMES[area] if sala<0 else ["GALERIA DO RELÓGIO","GALERIA DAS BOBINAS"][sala]
	g.home_menu.label(g,"3/4   •   "+nome,p+Vector2(16,25),18,cor,false,261)
	g.home_menu.label(g,"%d m"%maxi(0,Rota.TOTAL-int(d)),p+Vector2(333,25),18,GELO,true,88)
	var fortes:bool=g.runner.active_count()>=5
	recorte("maquinas",MAQUINAS[1],p+Vector2(25,58),28)
	g.home_menu.label(g,("ANTENAS  %d/3"%n if n<4 else "4/4  +40"),p+Vector2(45,53),17,VERDE if n>=3 else Color.WHITE,false,128)
	g.home_menu.label(g,"HORDA  %d/5"%g.runner.active_count(),p+Vector2(174,53),17,VERDE if fortes else OURO,false,111)
	recorte("maquinas",MAQUINAS[3],p+Vector2(309,55),20)
	g.home_menu.label(g,"%d/3"%estado.fitas,p+Vector2(330,53),17,OURO,false,47)
	g.progress_bar(Rect2(p+Vector2(16,63),Vector2(361,5)),d/Rota.TOTAL,cor)
	var v:=minf(1.,(estado.fala_ate-t)*5.)
	if g.perfect_left>0. and sala<0 and ataque(g).is_empty() and g.runner.speech_left<=0.:
		g.home_menu.label(g,"PERFEITO!",Vector2(r.end.x-134.,r.position.y+135.),24,Color(OURO,minf(1.,g.perfect_left*2)),true,202,false,4)
	if v>0.:
		var centro:=Vector2(painel.end.x+(r.end.x-painel.end.x-244.)*.5,painel.get_center().y)
		var largura:=minf(533.,r.end.x-painel.end.x-291.)
		if largura<307.:
			centro=Vector2(r.get_center().x,r.position.y+172.)
			largura=512.
		var caixa:=Rect2(centro-Vector2(largura*.5,33),Vector2(largura,66))
		var quem:String=estado.locutor
		var tom:=ROSA if quem=="VOZ PIRATA" else (VERDE if quem=="ZUMBI" else (Color("ffadf1") if quem=="ESQUELETO" else AZUL))
		g.panel(caixa,Color("0a081cea"),Color(tom,.7),9,2,false)
		for j in 8:
			var q:=caixa.position+Vector2(20+j*4,34)
			var h:=3.+12.*absf(sin(t*11.+j*6.71)*sin(t*4.+j*.55))
			c.draw_line(q-Vector2(0,h),q+Vector2(0,h),Color(tom,v),2.)
		g.home_menu.label(g,quem,caixa.position+Vector2(65,23),16,Color(tom,v),false,largura-78.)
		g.home_menu.label(g,estado.mensagem,caixa.position+Vector2(65,48),20,Color(GELO,v),false,largura-78.)

func avancar_intro(g,dt:float) -> void:
	var r=g.runner.sinal
	r.abertura=maxf(0.,r.abertura-dt)
	if not r.som_intro and r.abertura<=Rota.INTRO-1.92:
		g.sound.play("sinal_susto",-5.)
		r.som_intro=true

func abertura(g) -> void:
	c=g.paint_target
	var r:Rect2=g.full_rect()
	var u:float=Rota.INTRO-g.runner.sinal.abertura
	var meio:=r.get_center()
	var tr:=smoothstep(.08,1.84,u)
	var tinta:=Color("e1e8ff")
	var v:=smoothstep(.0,.25,u)
	if u<1.92:
		abranger("estacao",r,.46+.54*tr,.1,1.02+tr*.69,Color(tinta,.99))
		c.draw_rect(r,Color("070319",.23+.56*tr))
		var b:=meio+Vector2(20.-95.*tr,61.)
		var tam:=144.+267.*tr
		var capa:=Rect2(b-Vector2(tam,tam*.44),Vector2(tam*2.,tam*1.12))
		c.draw_texture_rect(tex.vulto,capa,false,Color("6679ae",smoothstep(.8,1.82,u)*.86))
		chuva(r,u,230,.26,.29)
		if u>1.46:
			for i in 24:
				c.draw_rect(Rect2(r.position.x,r.position.y+fposmod(i*77+floorf(30*u)*23,r.size.y),r.size.x,1.+i%6),Color("8aaeff",.13*absf(sin(31*u))))
		var a:=v*(1.-smoothstep(1.56,1.9,u))
		g.home_menu.label(g,"VIGIA  •  PELO RÁDIO",meio+Vector2(0,185),20,Color(AZUL,a),true,700,false,5)
		g.home_menu.label(g,"Não olhem pra trás.",meio+Vector2(0,230),36,Color(Color.WHITE,a),true,980,false,6)
	elif u<2.99:
		var z:=u-1.92
		var golpe:=Vector2(sin(z*111.),cos(z*93.))*25.*exp(-7.*z)
		var alvo:=Rect2(r.position+golpe,r.size)
		c.draw_rect(r,PRETO)
		abranger("susto",alvo,.5,.372,1.09+.59*smoothstep(.0,.19,z)-.26*smoothstep(.21,.82,z))
		chuva(r,u*1.57,149,.38,.32)
		c.draw_rect(r,Color("b4e4ff",.72*exp(-z*21.)))
		c.draw_rect(r,Color("050113",smoothstep(.64,1.,z)))
	else:
		var s:=u-2.99
		var m:=smoothstep(0.,.41,s)*(1.-smoothstep(1.96,2.367,s))
		var fade:=1.-smoothstep(1.93,2.37,s)
		abranger("telhados",r,.07,.22,1.13+.07*exp(-1.55*s),Color(Color.WHITE,fade))
		c.draw_rect(r,Color("05031a",(.53+.47*exp(-s*8.))*fade))
		chuva(r,u,164,.23,m*.27)
		var p:=meio+Vector2(0,-12.+12.*exp(-4.*s))
		halo(p,463.,Color("2c1b45"),m*.77,.55)
		g.home_menu.label(g,"CIDADE EM CAOS    •    FASE 3",p-Vector2(0,69),22,Color(AZUL,m),true,980,false,4)
		for lado in [-1,1]:
			var olho:=p+Vector2(368*lado,-8)
			c.draw_line(olho,olho+Vector2(lado*92,0),Color(OURO,m),2.)
			halo(olho,21,OURO,m)
			c.draw_circle(olho,5.,Color(OURO,m))
		g.home_menu.label(g,"SINAL NOS TELHADOS",p+Vector2(0,17),72,Color(OURO,m),true,706,true,8)
		g.home_menu.label(g,"Acenda 3 antenas e chegue com 5 na horda.",p+Vector2(0,85),26,Color(GELO,m),true,882,false,4)
		v=fade
	if u<.4:c.draw_rect(r,Color("070515",1.-v))
	for y in [r.position.y,r.end.y-42.]:
		c.draw_rect(Rect2(r.position.x,y,r.size.x,42.),Color("020313",v))
	g.home_menu.label(g,"TOQUE PARA PULAR",r.end-Vector2(122,15),15,Color(GELO,v*.8),true,203)

