extends "res://scripts/avenue_scene.gd"
## Quem atendeu ao chamado • epílogo da Avenida Travada.
## Cada plano depende do tempo absoluto. Saltos de quadro e repetições não
## acumulam transformações nem disparam eventos da corrida ou da campanha.
const ARTE = preload("res://scripts/avenue_art.gd")
const FAIXA := "res://assets/audio/avenida/chamado.bin"
const DURACAO := 146.0
const GELO := Color("75f2ff")
const TINTA := Color("020718")
const DOURADO := Color("ffce6c")
const LETRAS := {
	"VIGIA":"ffbf92","ZUMBI":"c8f880","ESQUELETO":"ffacf2","LIA":"8ff4ff",
	"CIVIL":"ffde87","RECRUTA":"ccfc92","ALTO-FALANTE":"ff9876","???":"ff8976",
	"VULTO":"ff628d","VOZ DO VIGIA":"ff9876"
}
const FALAS := [
	[3.28,5.93,"ZUMBI","Pronto. Agora dá pra explicar."],
	[6.10,8.39,"VIGIA","Onde arrumaram esse apito?!"],
	[8.53,11.34,"ZUMBI","Sua filha jogou pra gente. Lá da torre."],
	[11.50,14.65,"VIGIA","Da torre?! Fica a quilômetros da praça!"],
	[14.82,17.25,"ESQUELETO","Pensando bem… como foi que ela fez isso?"],
	[17.42,19.45,"ZUMBI","Mas ela tava tão perto…"],
	[19.72,22.86,"VIGIA","E vocês querem que eu acredite\nque vieram salvar a minha filha?"],
	[23.01,23.94,"ZUMBI","Sim."],
	[24.10,26.51,"VIGIA","VOCÊS DEVORARAM METADE DA CIDADE!"],
	[26.85,29.45,"ESQUELETO","Precisávamos montar uma equipe de busca."],
	[31.99,34.37,"RECRUTA","Eu só tava procurando meu carro!"],
	[34.88,37.19,"ESQUELETO","Tá vendo? Já tinha experiência."],
	[37.30,38.70,"VIGIA","E meus policiais?!"],
	[38.88,40.14,"ZUMBI","Reforços."],
	[40.32,42.94,"VIGIA","E por que diabos viraram aqueles carros?!"],
	[45.73,48.29,"ESQUELETO","Essa parte aí não foi ideia nossa."],
	[48.61,51.50,"VIGIA","Mas por que vocês se importam com ela?"],
	[53.22,57.30,"ESQUELETO","Sabe quanto tempo eu passei batendo\nna tampa do meu caixão?"],
	[57.52,60.95,"ESQUELETO","Eu sei como é pedir ajuda e ninguém aparecer."],
	[61.12,65.05,"ZUMBI","Sua filha foi a primeira que olhou pra gente\ne não saiu correndo."],
	[65.38,67.04,"RECRUTA","Eu também não corri."],
	[67.32,69.57,"ESQUELETO","Você tava preso no trânsito."],
	[72.91,75.22,"LIA","Vocês acharam meu pai?!"],
	[75.36,76.70,"ZUMBI","Ele tá aqui!"],
	[76.91,79.13,"VIGIA","Com quem você tá falando?"],
	[79.46,81.03,"LIA","Pai?"],
	[82.10,84.30,"LIA","Ele não consegue me ouvir…"],
	[84.47,86.38,"LIA","Espera. Tenta pegar isso."],
	[88.28,90.60,"VIGIA","Isso… é do relógio da torre."],
	[90.74,93.41,"ZUMBI","O apito também atravessou assim!"],
	[93.60,97.35,"LIA","Quando o sino toca, a torre se aproxima\nde tudo que não tem vida."],
	[97.50,100.00,"ESQUELETO","Peraí… você morreu também?"],
	[100.09,101.04,"LIA","NÃO!"],
	[101.15,103.47,"ESQUELETO","Foi mal. Acontece muito por aqui."],
	[103.61,106.13,"ZUMBI","Lia… quem tocou o sino naquela noite?"],
	[106.39,107.58,"LIA","Fui eu."],
	[107.71,110.14,"LIA","Tava tudo escuro. Eu tava com medo."],
	[110.28,112.78,"LIA","Achei que meu pai ia me ouvir."],
	[113.13,115.79,"LIA","Mas foram vocês que responderam."],
	[116.02,118.97,"VIGIA","Se ela tá aí… pergunta se lembra da feira."],
	[119.19,121.52,"LIA","Ele ainda tem aquele pato ridículo?"],
	[121.66,124.03,"ZUMBI","Ela perguntou se ainda tem o pato ridículo."],
	[124.55,125.98,"VIGIA","Lia…?"],
	[126.15,128.18,"ALTO-FALANTE","Pai! Eles roubaram meu apito!"],
	[128.29,130.11,"VIGIA","É uma gravação!"],
	[130.25,133.75,"VIGIA","Liguem três antenas nos telhados!\nVou rastrear essa voz."],
	[134.00,136.25,"LIA","Naquela noite…"],
	[136.41,139.45,"LIA","…vocês não foram os únicos que acordaram."],
	[140.18,142.13,"???","Encontrei vocês."]
]

var musica: AudioStreamPlayer
var pausado := false
var pulou := false
var relogio_audio := false
var vinheta: Texture2D

func begin(g, part:int) -> void:
	clip = part
	t = 0
	area = g.full_rect()
	g.scenery.avenue.setup(g.scenery)
	_preparar(g.scenery.avenue)
	if not g.sound.clips.has("chamado"):
		g.sound.clips["chamado"] = trilha()

func trilha() -> AudioStreamOggVorbis:
	return AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(FAIXA))

func music(sound) -> void:
	sound.set_music("chamado")
	musica = sound.music
	relogio_audio = true

func _preparar(art) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	show_behind_parent = true
	for id in [
		"cena-atores", "cena-batidas", "cena-captura", "cena-maos", "cena-confronto", "cena-eco", "cena-flagra",
		"cena-garagem", "cena-mudanca", "cena-passos", "cena-ponte", "cena-praca", "cena-toque", "cena-transito", "cena-vigia"
	]:
		sprites[id] = ARTE.picture(id)
	for id in ["lembrancas","estacao","window","hero","ossos","lia","coro","encontro","recruta","memoria","vulto","zumbi","esqueleto","zumbi_parado","esqueleto_parado"]:
		sprites[id] = ARTE.picture(id)
	for id in ["reacao","boia","apito","postes","destroco","pecas-vigia","esteira-de-espuma"]:
		sprites[id] = art.tex[id]
	sprites["caminhonete-roda"] = art.van.wheel
	sprites["caminhonete-carroceria"] = art.van.chassis
	sprites["farol-na-chuva"] = art.van.lights
	sprites["vapor-da-arrancada"] = art.van.exhaust
	sprites["relogio-de-painel"] = art.van.midnight_art.clock
	sprites["praca-da-torre"] = preload("res://scripts/cemetery_scenery.gd").new().landscape("historia/ultima-badalada/praca-da-torre")
	_tipografia()

func duracao() -> float:
	return DURACAO

func _tipografia() -> void:
	fala = fonte("Lora",620)
	titulo = fonte("Cinzel",730)
	brilho = radial(false)
	bordas = radial(true)
	var fade := GradientTexture2D.new()
	fade.width = 4
	fade.height = 256
	fade.fill_to = Vector2(0,1)
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0,.25,.57,.89,1])
	fade.gradient.colors = PackedColorArray([Color(TINTA,0),Color(TINTA,.32),Color(TINTA,.89),Color(TINTA,.99),TINTA])
	vinheta = fade

func advance(dt:float) -> bool:
	if pulou: return true
	if pausado: return false
	t += dt
	# Só corrige o relógio quando o áudio real se afastar. Sem som ou no
	# Movie Maker o tempo de jogo continua independente do dispositivo.
	if relogio_audio and is_instance_valid(musica) and musica.playing and not musica.stream_paused and DisplayServer.get_name() != "headless" and not OS.has_feature("movie"):
		var audio := musica.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		if audio>0.0 and absf(audio-t)>.12 and audio<duracao()+.25:
			t = audio
	queue_redraw()
	return t >= duracao()

func skip() -> void:
	pulou = true
	t = duracao()
	if is_instance_valid(musica): musica.stop()


func _espelhar() -> void:
	grade = grade.scaled_local(Vector2(-1,1))
	draw_set_transform_matrix(grade)

func _clarear(inicio:float, pico:float, cauda:float, cor:=BRANCO) -> void:
	if t >= inicio and t < inicio+cauda*6.:
		draw_rect(TELA,Color(cor,pico*exp(-(t-inicio)/cauda)))

func _particulas(p:Vector2, u:float, n:int, cor:Color, peso:float, vel:float) -> void:
	if u<0 or u>1.5: return
	for i in n:
		var vida := .45+float(i*17%38)/37.
		if u>=vida: continue
		var dir := Vector2.from_angle(i*2.4)*vel*(.2+float(i*13%41)/45.)-Vector2(0,peso*.44)
		var xy := p+dir*u+Vector2(0,peso*u*u)
		var alpha := 1.-u/vida
		draw_line(xy,xy+dir*.033*alpha,Color(cor,alpha),1+i%4,true)
		if i%3==1: luz(xy,18,cor,.37*alpha)

func _estrelas(intensidade:float, quente:=false) -> void:
	if intensidade<=0.: return
	for i in 65:
		var xy := Vector2(fposmod(17+i*151+24*sin(t*1.3+i),1277.),651.-fposmod(i*113+t*(17+i%10*5),620.))
		var a := (.55+.43*sin(t*2.2+i*6.6))*intensidade
		var cor := DOURADO if quente else GELO
		draw_circle(xy,1.+float(i%8)*.23,Color(cor,a),true,-1,true)
		if i%5==0: centelha(xy,8+i%9,a,cor,t+i)

func _fachada(v:float=1.0) -> void:
	imagem("estacao",CENTRO,SIZE,Color("c2ccf1"))
	for p in [Vector2(483,24),Vector2(851,46),Vector2(441,173),Vector2(886,200)]:
		var a := .55+.43*cos(t*4.4+p.x*.04)
		luz(p,72,Color("ff140d"),a*v)
		centelha(p,14,a*v,Color("ffada2"),t*.3)
	luz(Vector2(681,407),252,DOURADO,.18*v,.78)
	for i in 3:
		var f := fposmod(i*.333+t*.39,1.)
		var pos := Vector2(60+1100*f,677-116*f-157*pow(f,4.))
		luz(pos,87,Color("fe271c"),.51*v,.34)
		luz(pos,30,DOURADO,.63*v,.25)
	bruma(418,42,.11)

# Planos de rua. O ponto de referência é sempre o contato com o piso, inclusive
# no reflexo. A câmera é aplicada ao conjunto depois de resolver esses pontos.
const PISO := 526.
const ASFALTO := 511.
const CHAO_CARRO := 476.
const VERDE := Color("a6ff65")

func _externa(rua:=false, vento:=0.) -> void:
	var id := "cena-garagem" if rua else "cena-praca"
	imagem(id,CENTRO,SIZE,Color("d4dbf7") if rua else Color("ccd3ea"))
	var brilho_agua := .09+.026*sin(t*6)
	luz(Vector2(659,516),555,DOURADO,brilho_agua,.247)
	if rua:
		luz(Vector2(1012,213),89,Color("ff260d"),.27+.12*sin(t*6.1))
	else:
		for p in [Vector2(479,28),Vector2(810,28)]:
			luz(p,52,Color("ff2211"),.36+.29*cos(t*5+p.x))
		luz(Vector2(641,388),133,DOURADO,.19+.069*sin(t*3.))
	bruma(410,32+vento,.156)
	pingos(433,191,50)
	chuva(148,1.,.18,.164,1.16)

func _contato(p:Vector2,w:float,a:=1.) -> void:
	sombra(p,w,.93*a)
	luz(p,w*.7,Color("000115"),a,.067)

func _pouso(p:Vector2,hora:float,tam:=1.) -> void:
	var v := t-hora
	if v<0. or v>.59: return
	for i in 2:
		agua(p,(10+i*17+v*117)*tam,Color("a2cdf3",.62*(1.-v/.59)),.12)
	for j in 23:
		var s := v/(.24+(j*73%30)*.01)
		if s>1.: continue
		var d := -1. if j%2 else 1.
		var w := 33.+float((j*59)%120)
		var h := 11.+float((j*39)%61)
		var b := p+Vector2(d*(6.+w*s),-h*4*s*(1-s))*tam
		var cauda := Vector2(d*w,-h*4*(1.-2.*s))*.053*tam
		draw_line(b,b-cauda,Color("d3f5ff",.82*(1-s*s)),1.3+float(j%4)*.62,true)

# Desenha o par indivisível personagem/reflexo. Os limites de CELS foram
# medidos sobre o alfa dos pés de cada desenho, não sobre a grade da folha.
func _corpo(id:String, i:int, p:Vector2, h:float, salto:=0., ang:=0., vira:=false, eixo:=.5, cor:=BRANCO) -> void:
	var rect:Rect2 = CELS[id][i]
	var s := rect.size*(h/rect.size.y)
	var op := cor.a*(1.-.73*smoothstep(0,166,salto))
	_contato(p,minf(s.x*.89,h*.71),op)
	for espelho in [true,false]:
		em(p,1.,0.,-.26 if espelho else 1.)
		em(Vector2(0,-salto),1.,ang)
		if vira: _espelhar()
		faixa("cena-"+id,Rect2(-s.x*eixo,1.-h,s.x,s.y),rect,Color("8eb8e3",.24*op) if espelho else cor)
		volta()
		volta()

func _anda_horda(osso:bool,p:Vector2,h:float,corre:bool,dist:float) -> void:
	var id := "esqueleto" if osso else "zumbi"
	if not corre: id += "_parado"
	var voltas := (36 if osso else 16) if corre else (15 if osso else 24)
	var q := fposmod(dist*voltas/(h*1.4) if corre else t*9.5,float(voltas))
	_contato(p,h*.59)
	em(p,1.,0.,-.27)
	ator(id,Vector2.ZERO,h,q,Color("9bbae8",.26))
	volta()
	ator(id,p,h,q)
	if corre: respingo(p,.68,dist*.003,.7)

func _poste() -> void:
	var s := maxf(0,t-1.73)
	em(Vector2(502,PISO),.354,.161*smoothstep(0,.3,s)+.059*sin(s*18)*exp(-s*3.7))
	faixa("postes",Rect2(-188,-1524,376,1525),Rect2(101,0,376,1525))
	var a := .78 if s==0. else (.28+.23*cos(s*32))
	luz(Vector2(0,-1250),372,Color("ffa236"),a)
	volta()

func _ferro(x:float,s:float) -> void:
	# A carroceria gira em torno do pneu traseiro até o para-choque
	# dianteiro tocar o asfalto. O banco da caçamba oculta a cintura.
	em(Vector2(x,PISO),1.67)
	_espelhar()
	if s<0.:
		picape(0.,0.,1.,3,1750.-x,1.)
	else:
		var inclina := .101*smoothstep(.0,.205,s)+.019*exp(-s*3.5)*sin(s*21)
		_contato(Vector2.ZERO,247.)
		imagem("caminhonete-roda",Vector2(-101,-31),Vector2(62,62))
		em(Vector2(-101,0),1.,inclina,1.,Vector2(-101,0))
		imagem("caminhonete-carroceria",Vector2(0,-92),Vector2(348,146.1))
		if s<.208:
			var pancada := smoothstep(.02,.21,s)
			atlas("reacao",2,Vector2(-113+17*pancada,-91+4*pancada),Vector2(256,548),.189,.17*pancada)
			faixa("caminhonete-carroceria",Rect2(-169,-102,143,39),Rect2(11,134,302,82))
		imagem("relogio-de-painel",Vector2(-53,-80.4),Vector2(26.8,26.8))
		luz(Vector2(148,-88),75,OURO,exp(-s*4.)*.87)
		luz(Vector2(-163,-53),32,Color("ff412f"),.47)
		volta()
	volta()
	if s>=0.:
		var motor := Vector2(x-236,PISO-93)
		for i in 6:
			var age := fposmod(s*.73+i*.18,1.)
			var z := motor+Vector2(-76*age+21*sin(i+age*4),-222*age)
			imagem("vapor-da-arrancada",z,Vector2(211,126)*(.51+age),Color("c4d1e6",minf(1.,s*4.)*(1.-age)*.47))

func _roda_solta(s:float) -> void:
	if s<0 or s>1.45: return
	var r := 52.+s*95.
	var quique := 0.
	var inicio := 0.
	for fim in [.584,.951,1.19,1.34,1.45]:
		if s<=fim:
			quique=1610.*(s-inicio)*(fim-s)
			break
		inicio=fim
	var p := Vector2(612.-622.*s, PISO+112.*s)
	_contato(p,r*1.2,.95-quique/218.)
	em(p-Vector2(0,r+quique),1.,-10.5*s)
	imagem("caminhonete-roda",Vector2.ZERO,Vector2.ONE*2.*r)
	volta()
	_pouso(Vector2(249,591),2.314,1.04)
	_pouso(Vector2(20,633),2.681,.7)

func _queda(s:float) -> void:
	if s<.208: return
	var v := clampf((s-.208)/.686,0.,1.)
	var p := Vector2(980.-301.*v,554)
	var ar := (1.-v)*71.+437.*v*(1.-v)
	var respiro := sin(t*4.6)
	if v<1.:
		_corpo("vigia",0,p,236.,ar,.24-.48*v,true)
	elif s<1.19:
		_corpo("vigia",1,p,191.-8*sin(PI*(s-.894)/.296),0.,.01,true)
	elif s<1.46:
		_corpo("vigia",2,p,222.+9.*smoothstep(1.19,1.46,s),0.,0.,true)
	else:
		var pose := 3 if t<4.07 else 5
		_corpo("vigia",pose,p,255.+respiro*1.8,0.,.012*respiro,true)
	_pouso(p,2.624,1.28)

func _batida() -> void:
	var s := t-1.73
	var k := smoothstep(.06,1.67,t)
	var abalo := choque(1.73,.51,17.)+choque(2.624,.39,10.)
	if t<2.414:
		camera(Vector2(421+217*k,399.-64*k),1.69-.56*k,abalo,-.024*(1.-k))
	else:
		var u := smoothstep(2.42,3.27,t)
		camera(Vector2(698-56*u,372+28*u),1.583-.253*u,abalo,.029*(1.-u))
	_externa(false,52.)
	_poste()
	for i in 2:
		var dt := t-i*.151
		var a := clampf(dt/1.42,0.,1.)
		var d := 575.*a*(1.57-.57*a)
		var p := Vector2(-193.+d-144.*i,541+13*i)
		if i==1 and dt>1.34 and dt<1.919:
			_corpo("atores",4,p,171.,0.,.093*(1.-smoothstep(1.34,1.919,dt)))
			respingo(p,.62,dt,.57)
		else:
			_anda_horda(i==1,p,168.+16*i,a<1.,d)
		_pouso(p,1.30+.15*i,.57)
	var u := clampf((t-.36)/1.37,0.,1.)
	var cx := 1750.-965.*u+23*smoothstep(0,.24,s)
	_ferro(cx,s)
	if s>=0:
		_particulas(Vector2(518,440),s,78,DOURADO,740,490)
		_pouso(Vector2(562,525),1.877,.83)
		_queda(s)
		_roda_solta(s)
	volta()
	_clarear(1.73,.59,.066,Color("fff1c2"))
	chuva(73,1.32,.26,.22,1.57)

func _grupo(hora:float, modo:int) -> void:
	var u := smoothstep(hora,hora+2.12,t)
	camera(Vector2(542+43*u,443.+8*sin(2.*u)),1.39+.176*u,Vector2.ZERO,-.008*u)
	_externa()
	_poste()
	_ferro(808.,t-1.73)
	var pos_z := Vector2(392,542)
	var pos_e := Vector2(235,550)
	var pos_v := Vector2(679,554)
	if modo==0:
		_corpo("ponte",7,pos_e,184.+1.6*sin(3.9*t))
		_corpo("atores",3,pos_z,174.+1.9*sin(5*t))
		_queda(t-1.73)
	else:
		_corpo("atores",6 if modo==1 else 7,pos_e,188.+1.4*sin(4*t))
		_corpo("ponte",6,pos_z,172.+1.44*sin(3.84*t))
		var i := 4 if modo==1 else 5
		_corpo("vigia",i,pos_v,255.+2.2*sin(5*t),0.,.011*sin(t*4),true,.43 if i==4 else .5)
	volta()


# Os enquadramentos usam os limites reais de cada desenho e o eixo do tronco.
# O olho do ator continua no mesmo lugar quando muda o tamanho do gesto.
const POSES := {
	"hero":[Rect2(91,18,483,560),Rect2(710,18,464,560),Rect2(65,646,506,570),Rect2(662,646,553,570)],
	"ossos":[Rect2(7,4,549,605),Rect2(638,24,536,582),Rect2(3,640,606,604),Rect2(635,640,616,604)],
	"lia":[Rect2(41,43,550,572),Rect2(655,35,538,580),Rect2(13,657,579,586),Rect2(648,661,577,581)],
	"reacao":[Rect2(46,30,532,566),Rect2(695,30,446,566),Rect2(30,657,516,566),Rect2(608,657,636,566)],
	"coro":[Rect2(68,3,397,500),Rect2(597,5,339,499),Rect2(1103,2,350,503),Rect2(13,515,453,505),Rect2(565,515,403,502),Rect2(1061,527,404,492)],
	"encontro":[Rect2(11,33,426,403),Rect2(453,27,425,409),Rect2(914,24,379,412),Rect2(1355,16,380,420),
		Rect2(1,451,439,426),Rect2(506,449,330,428),Rect2(935,456,328,421),Rect2(1416,456,341,421)],
	"recruta":[Rect2(5,29,427,402),Rect2(470,48,377,383),Rect2(890,24,408,407),Rect2(1353,3,409,428),
		Rect2(18,468,390,407),Rect2(458,471,413,404),Rect2(907,463,373,412),Rect2(1342,463,408,412)],
}
const FALANTE := {"hero":"ZUMBI","ossos":"ESQUELETO","lia":"LIA","reacao":"VIGIA","recruta":"RECRUTA"}
var frase := []
func _ator(id:String, i:int, x:float, alto:float, y:=697., giro:=0., flip:=false, tinta:=BRANCO, gesto:=1.) -> void:
	var src:Rect2 = POSES[id][i]
	var voz:String = FALANTE.get(id,"")
	if id=="coro": voz = "ZUMBI" if i<3 else "ESQUELETO"
	if id=="encontro": voz = "LIA" if i<4 else "VIGIA"
	var d := 0.
	var a := 0.
	var acento := 0.
	if not frase.is_empty() and frase[2]==voz:
		d = t-float(frase[0])
		a = pulso(0,.12,float(frase[1])-float(frase[0])-.29,float(frase[1])-float(frase[0]),d)
		acento = sin(PI*smoothstep(0,.37,d))+.45*sin(PI*smoothstep(.55,1.09,d))
	var fase := float(voz.unicode_at(0)%9) if voz!="" else 1.
	var respira := sin(t*(2.55+fase*.124)+fase)
	var direcao := -1. if voz=="VIGIA" else 1.
	var inflexao := sin(15*d)+.55*sin(23*d)+.26*sin(34*d)
	var r := giro+gesto*(.012*sin(t*2.71+fase)+direcao*(.048*acento+.007*a*inflexao))
	var k := alto/src.size.y
	var b := Vector2(x+gesto*3*sin(2*t+fase),y+gesto*(3*respira-5*acento))
	var alonga := 1.+gesto*(.009*respira+.006*a*inflexao+.016*acento)
	var cor := Color("d4daed",tinta.a)*Color(tinta.r,tinta.g,tinta.b,1)
	cor = cor.lerp(tinta,.52+.48*a)
	em(b,k,r,alonga)
	if flip: _espelhar()
	var pos := -src.size*Vector2(.5,1)
	# Os retratos já têm o contorno desenhado. Uma segunda silhueta
	# deslocada duplica a borda no cabelo quando a câmera se aproxima.
	faixa(id,Rect2(pos,src.size),src,cor)
	if id=="coro": _olhar(pos-src.position,i)
	if id=="hero" and i==1:
		centelha(Vector2(106,-199),31,.53+.39*sin(t*6.),DOURADO,t)
	volta()

func _rua(px:float, zoom:float, desloc:=Vector2.ZERO, fria:=0.) -> void:
	var foco := Vector2(px+10*sin(t*.61),362+9*sin(t*.74))
	camera(foco,zoom,desloc*.46)
	imagem("cena-praca",CENTRO,SIZE,Color("b6c5dd"))
	volta()
	draw_rect(TELA,Color("020b26",.39+fria*.32))
	luz(Vector2(102,281),535,Color("436ce7"),.25,.89)
	luz(Vector2(1038,371),450,Color("f68938"),.26*(1.-fria),1.43)
	chuva(147,1.08,.19,.13)
	bruma(469,37,.135)

func _dupla(morto:int, osso:int, lado:=0., chega:=0., foco:=0.) -> void:
	var f := pulso(14.56,15.17,16.66,17.52,t)
	_rua(528+lado*.31,1.77+f*.13)
	_ator("ossos",osso,339+lado-660*chega,590+35*f,694.,-.029)
	if morto>=4:
		_ator("coro",morto-4,822+lado,532+foco,692.,.02)
	else:
		_ator("hero",morto,822+lado,531+foco,692.,.015)
	luz(Vector2(1188,346),413,OURO,.19)

func _vigia(i:int, tempo:float, escala:=1., mov:=0., impacto:=0.) -> void:
	var u := smoothstep(0,2.8,t-tempo)
	var shake := choque(tempo,.45,impacto)
	_rua(774-43*u,1.81-.13*u,shake)
	var p := Vector2(670-31*u,696)+shake
	var h := 590*escala+29*u
	_ator("encontro" if i>=4 else "reacao",i,p.x,h,p.y+maxf(0.,h-603)*.84,mov, i<4)
	luz(Vector2(156,238),490,AZUL,.16)

# Cada prancha tem dois planos independentes de 1280 x 640. Permanecem
# no espaço da câmera até volta(), para que luzes, chuva e pontos de contato
# acompanhem a perspectiva da ilustração.
const CELS := {
	"captura":[Rect2(70,62,596,398),Rect2(814,58,611,409),Rect2(38,561,696,408),Rect2(783,563,721,406)],
	"ponte":[Rect2(75,11,338,416),Rect2(522,12,292,415),Rect2(989,14,213,416),Rect2(1360,10,370,417),
		Rect2(116,456,242,422),Rect2(550,454,236,424),Rect2(987,455,192,423),Rect2(1390,453,245,425)],
	"vigia":[Rect2(86,8,343,384),Rect2(498,109,345,322),Rect2(980,58,292,377),Rect2(1400,8,299,427),
		Rect2(68,450,371,424),Rect2(522,450,323,424),Rect2(978,456,287,418),Rect2(1420,465,206,408)],
	"atores":[Rect2(75,57,318,366),Rect2(481,6,371,378),Rect2(954,32,319,391),Rect2(1410,6,286,421),
		Rect2(31,456,389,419),Rect2(513,446,337,428),Rect2(952,457,324,417),Rect2(1404,461,260,413)],
	"passos":[Rect2(41,13,364,419),Rect2(531,15,318,415),Rect2(975,13,300,423),Rect2(1399,2,299,426),
		Rect2(30,448,377,427),Rect2(483,453,362,423),Rect2(965,459,308,418),Rect2(1378,447,333,427)],
	"mudanca":[Rect2(34,12,329,428),Rect2(508,32,256,394),Rect2(939,7,287,389),Rect2(1374,4,338,409),
		Rect2(33,508,325,372),Rect2(518,455,308,422),Rect2(978,451,245,428),Rect2(1424,452,272,427)]
}

func _plano(id:String, i:int, x:float, y:float, k:float, giro:=0., treme:=Vector2.ZERO, tinta:=BRANCO) -> void:
	var sz := (sprites["cena-"+id] as Texture2D).get_size()
	var limite := Vector2(646.+355.*absf(giro),329.+650.*absf(giro))/k
	var foco := Vector2(clampf(x,limite.x,1280.-limite.x),clampf(y,limite.y,640.-limite.y))
	camera(foco,k,treme,giro)
	faixa("cena-"+id,Rect2(0,0,1280,640),Rect2(3,i*sz.y*.5+3,sz.x-6,sz.y*.5-6),tinta)

func _debate(lado:int, inicio:float, dur:float, forca:=0.) -> void:
	var u := smoothstep(inicio,inicio+dur,t)
	var f := t-inicio
	if lado==0:
		_plano("confronto",0,696+83*u,321-29*u,1.125+.197*u,.018*(1.-u),choque(inicio,.42,forca))
		luz(Vector2(1145,444),224,OURO,.16+.055*cos(t*7))
		bruma(436,-52,.12)
	else:
		_plano("confronto",1,538+68*u,282+32*u,1.343-.244*u,-.022+.033*u)
		var oro := pulso(.25,.49,.59,1.11,f)
		var p := Vector2(325,462)
		luz(p,118,DOURADO,.11+oro*.42)
		centelha(p,37,oro,OURO,f*3.)
	volta()
	chuva(107,.89,.22,.143)

func _distancia(perto:bool, inicio:float, fim:float) -> void:
	var u := smoothstep(inicio,fim,t)
	if not perto:
		_plano("eco",0,817-178*u,253+66*u,1.556-.47*u,-.012+.017*u)
		var p := Vector2(1102,112)
		luz(p,131,DOURADO,.24+.125*cos(t*5))
		bruma(390,-66,.146)
		volta()
		chuva(164,1.,.24,.169)
	else:
		_plano("eco",1,635+117*u,320-29*u,1.08+.199*u,.016-.019*u)
		luz(Vector2(698,321),224,GELO,.24+.082*sin(t*6),1.77)
		volta()
		_estrelas(.66)
		_onda_luz(Vector2(653,330),t-inicio,GELO,1.21)
		_clarear(inicio,.53,.173,GELO)
		_clarear(fim-.084,.4,.141,GELO)

func _interrogatorio() -> void:
	if t<4.68:
		_grupo(3.10,0)
	elif t<5.99:
		var u := smoothstep(4.68,5.99,t)
		_rua(508,1.84)
		_ator("hero",1,602+67*u,623+37*u,708.+21*u,-.036+.046*u)
		centelha(Vector2(757+47*u,488),41,sin(u*PI),DOURADO,t*1.87)
	elif t<7.52:
		_debate(0,5.99,1.53,8.)
	elif t<8.46:
		_vigia(2,7.53,1.12,-.029,3.)
	elif t<10.31:
		_debate(1,8.46,1.85)
	elif t<11.42:
		_dupla(4,1,47.)
	elif t<12.38:
		_vigia(0,11.42,1.15,-.05,6.)
	elif t<14.71:
		_distancia(false,12.38,14.71)
	elif t<17.33:
		_dupla(2,1 if t<15.9 else 3,39.)
	elif t<18.28:
		var u := smoothstep(17.33,18.28,t)
		_rua(483,2.18)
		_ator("coro",2,656-36*u,645+64*u,739+47*u,-.03)
	elif t<19.62:
		_distancia(true,18.28,19.62)
	elif t<21.12:
		_vigia(1,19.65)
	elif t<22.96:
		_grupo(21.12,1)
	elif t<24.02:
		_rua(533,1.68)
		_ator("coro",1,642,588,696.,.0,false,BRANCO,.39)
	elif t<25.09:
		_vigia(4,24.02,1.32,-.05,17.)
		_clarear(24.02,.24,.061,Color("ffa98c"))
	else:
		_recrutamento()


# A lata amassada repousa no teto. A buzina não move o carro.
func _sucata(x:float,y:float,w:float,sinal:=0.) -> void:
	var p := Vector2(x,y)
	var dim := Vector2(w,w*679./1806.)
	var metal := Rect2(80,64,1806,679)
	var r := Rect2(Vector2(-.5*dim.x,-dim.y+1.),dim)
	_contato(p,w*.71)
	em(p,1.,0.,-.25)
	faixa("destroco",r,metal,Color("88bae8",.28))
	volta()
	em(p)
	faixa("destroco",r,metal,Color("e4dbef"))
	for i in 2:
		var farol := Vector2(w*(-.449 if i==0 else .458),dim.y*(-.336 if i==0 else -.499))
		var cor := DOURADO if i==0 else Color("ff2814")
		luz(farol,98,cor,.14+sinal*.87)
		luz(farol,27,BRANCO,sinal*.93)
		centelha(farol,41,sinal,BRANCO,t*.51)
		luz(Vector2(farol.x,15),112,cor,sinal*.8,.17)
	volta()

func _procurando() -> void:
	var dt := t-25.09
	var x := 142.+dt*156.
	var etapa := dt*8.96
	var indice := floori(etapa)%8
	var offset:float = [.49,.433,.433,.416,.539,.499,.441,.444][indice]
	var h := 204.-4.*sin(PI*etapa*.5)
	var p := Vector2(x,ASFALTO)
	_corpo("passos",indice,p,h,0.,0.,false,offset)
	# Um apoio a cada meio ciclo. A onda permanece onde o pé tocou.
	var ciclo := floori(etapa/4)
	var hora := 25.09+float(ciclo)*4./8.96
	_pouso(Vector2(142.+(hora-25.09)*156.+50.,ASFALTO),hora,.295)

# O suspensório e as quatro mãos pertencem ao mesmo desenho em cada
# pose. O apoio dos pés continua no asfalto mesmo quando o civil sobe.
func _puxao() -> void:
	var i := 0
	for marca in [28.63,28.77,28.98]:
		if t>=marca: i+=1
	var arco := smoothstep(28.53,28.63,t)
	var freio := smoothstep(28.63,28.84,t)
	var tranco := smoothstep(28.85,29.11,t)
	var volta_plano := smoothstep(29.98,30.15,t)
	var h := 205.-7.*sin(PI*freio)-4.*tranco+3.*volta_plano
	var x := 466.+21.*arco-16.*freio-6.*tranco-9.*volta_plano
	var voo := 12.*(1.-arco)
	var r:Rect2 = CELS.captura[i]
	var w := h*r.size.x/r.size.y
	var civil:float = [.74,.717,.667,.74][i]
	_contato(Vector2(x+w*civil,ASFALTO),108.,.98-.51*tranco)
	_corpo("captura",i,Vector2(x+w*.247,ASFALTO),h,voo,0.,false,.247)
	# O brilho marca o instante em que a tira estica, junto à fivela.
	if i==2:
		var fivela := Vector2(x+w*.556,ASFALTO-h*.476)
		centelha(fivela,22.,sin(PI*clampf((t-28.77)/.21,0.,1.)),OURO,5*t)

func _recrutamento() -> void:
	# O chaveiro corta para a mão do civil. No retorno, já há alguém
	# andando atrás dele. A mesma trajetória continua fora de quadro.
	if t>=26.39 and t<27.11:
		var f := smoothstep(26.39,27.11,t)
		_plano("flagra",0,606-61*f,302+34*f,1.113+.146*f,-.012+.026*f)
		var p := Vector2(611,361)
		luz(p,166,OURO,.26)
		centelha(p+Vector2(16,43),38,sin(f*PI),BRANCO,t*4.)
		luz(Vector2(136,417),74,Color("ff261f"),.17+.58*f,.46)
		volta()
		return
	if t>=29.12:
		var f := smoothstep(29.12,29.98,t)
		_plano("flagra",1,598.+72.*f,308.-24.*f,1.298-.139*f,.033-.056*f,choque(29.12,.27,7.))
		centelha(Vector2(849,356),57,sin(f*PI),DOURADO,t*2.)
		_particulas(Vector2(849,356),t-29.45,23,OURO,197,214)
		luz(Vector2(442,392),177,VERDE,smoothstep(29.48,30.01,t)*.5)
		volta()
		_clarear(29.12,.29,.066,DOURADO)
		return
	var d := smoothstep(25.09,26.39,t)
	var u := smoothstep(27.11,28.95,t)
	var salto := clampf((t-28.167)/.463,0.,1.)
	var abalo := choque(28.63,.312,9.)
	if t<26.39:
		camera(Vector2(376+62*d,432-8*d),1.806-.212*d,abalo,.012-.017*d)
	else:
		camera(Vector2(391+201*u,416.-13*u),1.74-.196*u,abalo,-.016+.031*u)
	_externa(true,41.)
	_sucata(996,CHAO_CARRO,473.)
	if t<28.53:
		_procurando()
	else:
		_puxao()
	if t>=27.11:
		var pos_e := Vector2(53+189*smoothstep(27.11,28.09,t),518)
		if t<27.81: _anda_horda(true,pos_e,183.,true,pos_e.x)
		else: _corpo("atores",5,pos_e,184.+sin(t*4.)*2.,0.,-.017*(1.-u),false,.435)
		var z := Vector2(167.+205.*smoothstep(27.0,27.96,t),ASFALTO+3.)
		if t<27.90:
			_anda_horda(false,z,168.,true,z.x)
		elif t<28.167:
			_corpo("atores",0,z,153.-11.*sin(smoothstep(27.9,28.167,t)*PI),0.,.028)
		elif t<28.53:
			z.x+=214.*salto
			_corpo("atores",1,z,159.,203.*salto*(1.-salto),-.15+.37*salto)
		_pouso(Vector2(350,514),28.167,.414)
		_pouso(Vector2(505,ASFALTO),28.63,.41)
	volta()
	_clarear(25.09,.23,.061,Color("ffd7ad"))

func _faiscas(centro:Vector2,carga:float) -> void:
	for a in [30.53,30.93]:
		_particulas(centro,t-a,67,VERDE,176,518)
	if carga<.05:return
	for i in 6:
		var last := centro
		for j in 8:
			var dir := Vector2.from_angle(1.047*i+sin(17.*j+floorf(t*24.)+i)*.23)
			var pt := centro+dir*(85.+23*j)
			if j>0:
				draw_line(last,pt,Color("82ed4a",.58*carga),6,true)
				draw_line(last,pt,Color("eeffbf",.94*carga),1.83,true)
			last = pt

func _transformacao() -> void:
	if t<31.979:
		var carga := pulso(29.89,30.48,31.12,31.65,t)
		var treme := choque(30.55,.72,13.)+choque(31.39,.39,8.)
		var impulso := clampf((t-30.539)/.837,0.,1.)
		var salto := 318.*impulso*(1.-impulso)
		var x := 658.+impulso*44.
		var p := Vector2(x,ASFALTO)
		var centro := p-Vector2(0,97+salto)
		var agacha := pulso(29.97,30.494,30.54,30.69,t)
		var fase := 0
		for marca in [30.15,30.54,30.98,31.376,31.77]:
			if t>=marca: fase+=1
		if t>30.49 and t<31.06 and int((t-30.49)*16)%3==1: fase=3
		camera(Vector2(619.+39.*impulso,419.+26*agacha-51.*sin(impulso*PI)),1.78+.29*agacha-.24*impulso,treme,.029*agacha)
		_externa(true)
		_sucata(996,CHAO_CARRO,473.)
		var recuo := smoothstep(30.15,30.84,t)
		_corpo("atores",6,Vector2(128.,521.),188.+1.6*sin(4*t))
		if fase==0:
			_puxao()
		else:
			_corpo("atores",3,Vector2(522.-81.*recuo,514),170.,26.*sin(PI*recuo),-.22*sin(PI*recuo))
		draw_rect(TELA,Color("030521",.59*carga))
		luz(centro,272,VERDE,carga*.88)
		luz(p,263,VERDE,carga*.83,.134)
		if carga>.01:
			for j in 22:
				var dir := Vector2.from_angle(j*2.4+t*2.7)
				var pts := PackedVector2Array([centro+dir*(75.+(j%7)*8.),centro+dir.rotated(-.018)*820,centro+dir.rotated(.019)*820])
				draw_colored_polygon(pts,Color(VERDE,.155*carga))
		if fase>0:
			var h:float = [183.,204.,208.,157.,207.][fase-1]
			_corpo("mudanca",fase,p,h,salto,.044*sin(t*44.)*carga-.038*sin(PI*impulso))
		_faiscas(centro,carga)
		_chave_no_ar()
		_pouso(p,31.376,1.16)
		_pouso(Vector2(441,514),30.84,.62)
		volta()
		for a in [30.53,30.93]:
			_clarear(a,.76,.066,Color("ceff95"))
			_onda_luz(Vector2(641,343),t-a,VERDE,.62)
		return
	if t<33.66:
		var v := smoothstep(31.97,33.66,t)
		camera(Vector2(667.+38*v,348.),1.071+.119*v)
		imagem("cena-garagem",CENTRO,SIZE,Color("8d90b9"))
		chuva(124)
		_ator("recruta",5,611,624,715.,-.054+.061*v)
		centelha(Vector2(817,268),46,pulso(32.04,32.18,32.32,32.61,t),BRANCO,-t*2.1)
		volta()
		return
	_buzina()

func _buzina() -> void:
	var som := pulso(34.26,34.34,34.42,34.55,t)+pulso(34.57,34.65,34.76,34.94,t)
	var u := smoothstep(33.66,34.63,t)
	var volta_civil := smoothstep(34.84,35.54,t)
	var treme := choque(34.27,.22,3.)+choque(34.58,.22,3.)
	camera(Vector2(772.+47.*u-280.*volta_civil,404+15.*volta_civil),1.47-.059*u+.16*volta_civil,treme)
	_externa(true)
	_sucata(996,CHAO_CARRO,473.,som)
	_corpo("atores",5 if t<36.19 else 6,Vector2(213.+105.*volta_civil,514),181.+1.4*sin(4.*t),0.,-.011*sin(3*t),false,.44)
	_corpo("atores",3,Vector2(480,520),167.+1.7*sin(5*t))
	var fase := 5 if t<34.57 else (7 if t>36.41 else 6)
	_corpo("mudanca",fase,Vector2(682,ASFALTO),205.+1.3*cos(5.*t),0.,-.012*sin(t*5),false,.41 if fase==5 else .5)
	volta()


func _engarrafamento(policiais:bool) -> void:
	if policiais:
		var u := smoothstep(39.21,40.25,t)
		_plano("transito",0,661,277+44*u,1.46-.392*u,-.025+.025*u)
		for i in 2:
			var p := Vector2(451.,91.) if not i else Vector2(894.,143.)
			var a := .47+.46*sin((t-39.19)*18.+PI*i)
			var cor := Color("1a8bff") if not i else Color("ff1426")
			luz(p,207,cor,a)
			luz(p,363,cor,a,.091)
		volta()
		_clarear(39.21,.57,.073,AZUL)
	else:
		var u := smoothstep(67.28,69.66,t)
		_plano("transito",1,641.-121.*u,322.-37*u,1.079+.26*u,.021-.031*u)
		luz(Vector2(1067,137),78,Color("04ff83"),.68)
		for i in 4:
			var p := Vector2(944.+77*i,346.-42*(i%3))
			luz(p,102,Color("ff1710"),.39+.28*sin(5.*t+i*.66))
		for i in 4:
			var v := fposmod(t*.76+.25*i,1.)
			imagem("vapor-da-arrancada",Vector2(932-137*v,404.-63*v),Vector2(208,124)*(.52+v),Color("abc5f4",.39*(1.-v)))
		volta()
		_clarear(67.28,.29,.08,DOURADO)
	chuva(137,1.31,.25,.16)

func _dois_carros() -> void:
	var u := smoothstep(41.43,43.04,t)
	camera(Vector2(612+68*u,374+19*u),1.084+.128*u,Vector2.ZERO,-.012+.024*u)
	_externa(true)
	_sucata(983,CHAO_CARRO,491.)
	_sucata(266,504,555.)
	_corpo("vigia",4 if t<42.37 else 5,Vector2(642,526),241.+sin(4*t)*1.5,0.,0.,t<42.37,.44)
	bruma(473,62,.115)
	volta()

func _madeira() -> void:
	var u := smoothstep(51.63,53.26,t)
	var bate := 0.
	var tremor := Vector2.ZERO
	for a in [51.95,52.38,52.81]:
		bate+=pulso(a-.157,a,a+.015,a+.182,t)
		tremor+=choque(a,.21,6.)
	_plano("batidas",0,616.+85*u-19*bate,319-12.*u,1.129+.149*u+.034*bate,.019-.034*u,tremor)
	for a in [51.95,52.38,52.81]:
		_particulas(Vector2(865,252),t-a,16,AZUL,240,146)
	luz(Vector2(869,256),92,OURO,bate*.42)
	volta()
	chuva(96,.88,.2,.135)

func _silencio() -> void:
	var u := smoothstep(58.67,60.23,t)
	_plano("batidas",1,711+13*u,329+28*u,1.186+.133*u,-.012+.018*u,Vector2.ZERO,Color("adaecd"))
	for p in [Vector2(514,386),Vector2(934,331)]:
		luz(p,72,GELO,(1.-u)*.49)
	volta()
	_clarear(58.67,.704,.176,Color("050316"))
	draw_rect(TELA,Color("050316",.69*smoothstep(59.86,60.23,t)))

func _toque() -> void:
	var u := smoothstep(80.39,82.19,t)
	_plano("toque",0,643.+56*u,313.-41*u,1.091+.253*u,-.018+.021*u)
	var pele := Vector2(886,322)
	luz(pele,192.,GELO,.38+.43*sin(PI*u))
	for i in 3: _onda_luz(pele,t-80.46-i*.186,GELO,.99)
	_particulas(pele,t-80.54,52,GELO,49,274)
	volta()
	_estrelas(.73)
	_clarear(80.39,.37,.112,GELO)

func _nas_maos() -> void:
	var u := smoothstep(88.15,89.47,t)
	_plano("toque",1,636.,321.,1.41-.329*u,.043-.045*u,choque(88.15,.34,8.))
	var p := Vector2(644.,306.)
	luz(p,203,OURO,.29+.168*cos(t*8.))
	centelha(p-Vector2(34,46),64,1.-u,DOURADO,t*3.)
	_particulas(p,t-88.15,38,DOURADO,173,265)
	volta()
	chuva(66,1.57,.16,.16)
	_clarear(88.15,.58,.125,DOURADO)

func _antenas() -> void:
	var u := smoothstep(131.46,133.88,t)
	camera(Vector2(727.-38.*u,171+125.*u),2.47-1.251*u,Vector2.ZERO,.029-.029*u)
	_fachada()
	for i in 3:
		var q:Vector2 = [Vector2(483,27),Vector2(848,47),Vector2(887,199)][i]
		var sinal := t-131.74-.48*i
		if sinal>0.:
			_onda_luz(q,sinal,Color("ffa648"),2.21,.52)
			luz(q,126,Color("ff2013"),.87)
			centelha(q,34,maxf(0.,1.-sinal),DOURADO,t)
	volta()
	chuva(148)


func _tarefa() -> void:
	var a := smoothstep(44.31,44.57,t)
	if a<=0: return
	var p := Vector2(640,115-198*(1.-a)+6*sin((t-44.31)*25.)*exp(-maxf(0,t-44.55)*7.))
	em(p,1.,0.)
	var placa := StyleBoxFlat.new()
	placa.bg_color = Color("130e24",.96)
	placa.border_color = DOURADO
	placa.set_corner_radius_all(13)
	placa.set_border_width_all(2)
	placa.shadow_size = 12
	placa.shadow_color = Color("040413",.78)
	draw_style_box(placa,Rect2(-217,-35,434,70))
	draw_circle(Vector2(-172,0),20,Color("4ad68a"))
	draw_polyline(PackedVector2Array([Vector2(-182,-1),Vector2(-175,7),Vector2(-160,-9)]),TINTA,5,true)
	draw_string(titulo,Vector2(-134,10),"VIRE 2 VEÍCULOS",HORIZONTAL_ALIGNMENT_LEFT,-1,27,Color("fff4bd"))
	draw_string(fala,Vector2(137,10),"2/2",HORIZONTAL_ALIGNMENT_LEFT,-1,27,Color("afffb8"))
	volta()
	centelha(p+Vector2(-172,-8),48,pulso(44.54,44.66,44.73,45.17,t),DOURADO,t*3.)

func _acusacao() -> void:
	if t<37.24:
		_buzina()
	elif t<39.21: _vigia(3,37.27,1.12,-.054,6.)
	elif t<40.21: _engarrafamento(true)
	elif t>=41.43 and t<43.04: _dois_carros()
	elif t<43.04:
		_vigia(4 if t<41.93 else 3,40.29,1.06,-.034,7.)
	elif t<45.65:
		var k := smoothstep(43.04,45.65,t)
		_rua(652,1.4-.11*k)
		# Os quatro encaram o jogador em tempos ligeiramente diferentes.
		_ator("ossos" if t<43.26 else "coro",0 if t<43.26 else 4,202,507-9*k,688.,0.,false,BRANCO,.26)
		_ator("encontro",4 if t<43.98 else 5,1092,521,688.,0.,false,BRANCO,.26)
		_ator("recruta",5 if t<43.73 else 6,782,437,690.,0.,false,BRANCO,.24)
		_ator("coro",0 if t<43.5 else 1,482,475,692.,0.,false,BRANCO,.24)
		_tarefa()
	else:
		_rua(618,2.21)
		_ator("coro",4,640,719.,790.,.011,false,BRANCO,.34)
		if t>47.18:
			var u := smoothstep(47.19,47.49,t)
			_ator("coro",1,-224+398*u,414,709,.134,false,BRANCO,.21)

func _batidas() -> void:
	if t>=54.41 and t<58.67:
		_caixao()
		return
	if t<49.69:
		_grupo(48.4,2)
	elif t<51.63:
		_vigia(5 if t<49.19 else 1,48.49,.99)
	elif t<53.26:
		_madeira()
	elif t<54.41 or (t>=60.23 and t<61.06):
		var entrega := t>60.
		var u := smoothstep(53.26,54.41,t) if not entrega else smoothstep(60.23,61.06,t)
		_rua(534,1.96,Vector2.ZERO,.65)
		var x := 573+44*u
		_ator("coro",5,x,645+58*u,743+39*u,-.036*u,false,BRANCO,.64)
		luz(Vector2(920,189),520,GELO,.18)
		_clarear(60.23,.69,.179,Color("060316"))
	elif t<60.23: _silencio()
	elif t<65.19:
		var aproxima := smoothstep(61.06,65.19,t)
		camera(Vector2(640.+68.*aproxima,360.-23.*aproxima),1.+.234*aproxima)
		_rua(519,1.74,Vector2.ZERO,.39)
		_ator("coro",5,282,512,689.,-.02,false,Color("b2c2eb"),.65)
		_ator("coro",2,780,604,685.,-.01)
		volta()
	elif t>=67.28 and t<69.66: _engarrafamento(false)
	elif t<69.66:
		_rua(555,1.67)
		_ator("coro",4 if t<67.2 else 3,387,540,685.,-.013)
		var u := smoothstep(65.19,65.54,t)
		_ator("recruta",7 if t<68.41 else 4,888,538,1240.-554*u+75*smoothstep(68.39,69.59,t),-.041)


func _legendas() -> void:
	if frase.is_empty():return
	var v := pulso(frase[0],frase[0]+.09,frase[1]-.085,frase[1],t)
	var nome:String = frase[2]
	var cor := Color(LETRAS[nome])
	var linhas := str(frase[3]).split("\n")
	var y := (568. if linhas.size()>1 else 593.)+roundf(6*(1.-v))
	var margem := titulo.get_string_size(nome,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x*.5+19
	for dir in [-1,1]:
		var x:float = 640+dir*margem
		draw_line(Vector2(x,y-8),Vector2(x+dir*74*v,y-8),Color(cor,.77*v),1.25,true)
		em(Vector2(x,y-8),1,PI/4)
		draw_rect(Rect2(-3,-3,6,6),Color(cor,v))
		volta()
	texto(titulo,nome,23,y,cor,v,3)
	for linha in linhas:
		var tam := 36 if linhas.size()>1 else 38
		while tam>24 and fala.get_string_size(linha,HORIZONTAL_ALIGNMENT_LEFT,-1,tam).x>1170:
			tam-=1
		y+=43 if linhas.size()>1 else 48
		texto(fala,linha,tam,y,Color("fff7e6"),v,4)

func _draw() -> void:
	if sprites.is_empty():return
	draw_rect(area,Color("010410"))
	frase = []
	for linha in FALAS:
		if t>=linha[0] and t<linha[1]:
			frase = linha
			break
	if t<3.10: _batida()
	elif t<29.98: _interrogatorio()
	elif t<34.87: _transformacao()
	elif t<48.40: _acusacao()
	elif t<69.66: _batidas()
	else: _segunda_parte()
	assert(pilha.is_empty())
	draw_texture_rect(bordas,TELA,false,Color("01071a",.83))
	if t>=3.1 and t<142.2:
		if (t<69.66 or t>=116.) and not (t>=54.41 and t<58.67 or t>=117.26 and t<119.09):chuva(53,1.57,.17,.156,1.48)
		var piso_visible := t<4.68 or (t>=21.12 and t<22.96) or (t>=25.09 and t<31.979) or (t>=33.66 and t<37.24) or (t>=41.43 and t<43.04) or (t>=48.4 and t<49.69) or (t>=75.13 and t<78.45) or (t>=86.42 and t<88.15)
		draw_texture_rect(vinheta,Rect2(0,501,1280,201) if piso_visible else Rect2(0,447,1280,256),false)
		_legendas()
	draw_rect(Rect2(0,0,1280,37),Color("02040e"))
	draw_rect(Rect2(0,683,1280,37),Color("02040e"))
	if area.position.x<0:
		for x in [area.position.x,1280.0]:
			draw_rect(Rect2(x,area.position.y,-area.position.x,area.size.y),Color("02040e"))
	if area.position.y<0:
		for y in [area.position.y,720.0]:
			draw_rect(Rect2(0,y,1280,-area.position.y),Color("02040e"))
	var fade := 1.-pulso(0.,.41,DURACAO-.52,DURACAO,t)
	if fade>.001: draw_rect(TELA,Color("01030a",fade))

func _segunda_parte() -> void:
	if t<72.8: _despertador()
	elif t<86.42: _ponte()
	elif t<97.43: _prova()
	elif t<106.24: _pergunta()
	elif t<115.93: _lembranca()
	elif t<126.1: _feira()
	elif t<133.88: _radio_falso()
	elif t<140.: _invasor()
	else: _telhados()

func _onda_luz(p:Vector2, u:float, cor:Color, dur:=1.35, sy:=1.) -> void:
	if u<0. or u>dur: return
	var r := 34.+u/dur*912.
	var a := 1.-u/dur
	em(p,1.,0.,sy)
	for j in 3:
		draw_arc(Vector2.ZERO,r-j*11,0,TAU,108,Color(cor,a*(.52-.164*j)),1.+a*(4+j*7),true)
	volta()

func _despertador() -> void:
	var u := t-69.66
	var centro := Vector2(640,349)
	camera(centro,1.04+.38*smoothstep(0,2.41,u),choque(71.41,.56,12))
	_rua(734,1.6)
	faixa("caminhonete-carroceria",Rect2(-192,115,1664,467),Rect2(15,139,295,82),Color("67679c"))
	luz(centro,651,GELO,.09+.42*smoothstep(.62,2.05,u))
	imagem("relogio-de-painel",centro,Vector2(467,467))
	for i in 3:
		var resto := 1.-smoothstep(.48,1.74,u)
		var a:float = -PI*.5+[1.1,5.6,12.42][i]*resto
		var ponta:Vector2 = centro+Vector2.from_angle(a)*[96.,150.,166.][i]
		var c := Color("75292d") if i==2 else Color("302033")
		draw_line(centro,ponta,c,[13.,8.,4.][i],true)
		draw_circle(ponta,7-i*2,c,true,-1,true)
	draw_circle(centro,17,Color("63331b"),true,-1,true)
	draw_circle(centro,10,DOURADO,true,-1,true)
	volta()
	chuva(88)
	if u>1.74:
		var v := smoothstep(1.74,2.63,u)
		imagem("window",CENTRO,SIZE,Color("73cfff",v))
		_mostrar_brilho()
		for i in 3:
			_onda_luz(centro,u-1.74-i*.215,GELO)
			_onda_luz(Vector2(640,621),u-1.81-i*.221,GELO,1.29,.109)
		_clarear(71.41,.79,.23,GELO)

func _mostrar_brilho() -> void:
	luz(Vector2(633,290),483,GELO,.44+.076*sin(5*t),.94)
	bruma(516,-31,.31)
	_estrelas(.77)

func _entre_mundos(q:float, x:=640.) -> void:
	_rua(565,1.33,Vector2.ZERO,.31)
	if q<.001: return
	camera(Vector2(x+6*cos(1.71*t),347),1.143+.04*sin(t*.92))
	imagem("window",CENTRO,SIZE,Color("7ecaff",q*.77))
	if q>.87: engrenagem()
	luz(Vector2(1063,223),156,GELO,.76*q)
	volta()
	for i in 8:
		var px := 124+i*154+22*sin(t*.92+i*2.2)
		luz(Vector2(px,284),36+18*sin(i+t),GELO,.126*q,11.)
	luz(Vector2(618,317),688,Color("1587b4"),.37*q)
	bruma(482,24,.16*q)

func _aparicao(i:int,x:float,h:float,y:=691.,flip:=false,v:=1.,giro:=0.) -> void:
	if v<.01:return
	var p := Vector2(x,y+7*sin(t*2.55))
	var op := v*(.88+.04*sin(7*t)+.024*sin(t*21))
	luz(p-Vector2(0,h*.55),h*.78,GELO,.53*v,1.16)
	_ator("encontro",i,p.x,h,p.y,giro,flip,Color("a5efff",op),.75)
	_estrelas(v*.81)
	# Fragmentos de luz flutuam no mesmo plano que a aparição.
	for b in 14:
		var y0 := fposmod(257.*b+t*72.,555.)
		var xy := p+Vector2(sin(37.*b+1.37*t)*h*.49,-y0)
		luz(xy,14+b%7,GELO,.31*v,.62)

# A presença é visível para os mortos. Ao passar ao ponto de vista do
# Vigia a câmera continua no mesmo eixo e a pessoa entre eles desaparece.
func _visao(p:Vector2,pose:int,h:float,v:float,dir:=false) -> void:
	if v<=.002:return
	luz(p-Vector2(0,h*.52),h*.666,GELO,.58*v,1.33)
	luz(p,181,GELO,.54*v,.12)
	var cor := Color("a5f1ff",v*(.84+.047*sin(8.*t)))
	_corpo("ponte",pose,p,h+1.8*sin(3.1*t),0.,.011*sin(4.*t),dir,.5,cor)
	for i in 32:
		var u := fposmod(i*.34+t*(.33+i%3*.156),1.)
		var q := p+Vector2((51.+i*13%53)*cos(i+t*1.3),-u*h)
		var a := v*.87*sin(PI*u)
		luz(q,7.+i%4,GELO,a)
		draw_circle(q,.9+float(i%4)*.22,Color("d6fbff",a))
	for i in 3:
		var u := fposmod(t*.75+.333*i,1.)
		agua(p,52.+105.*u,Color(GELO,.6*v*(1.-u)),.177)

func _presenca() -> void:
	var u := smoothstep(75.02,78.41,t)
	var v := 1.-smoothstep(76.674,76.825,t)
	var pose := 5 if t<76.78 else 6
	camera(Vector2(556.+76.*u,421.+9.*u),1.32+.116*u)
	_externa()
	_ferro(987.,t-1.73)
	imagem("window",CENTRO,SIZE,Color("61beed",.46*v))
	bruma(472,-41,.12*v)
	_corpo("ponte",7,Vector2(267,529),187.+sin(4.9*t)*1.3)
	_corpo("ponte",pose,Vector2(410,538),178.+2.*cos(t*3.93),0.,.013*sin(4.*t),false,.429 if pose==5 else .5)
	_corpo("vigia",3 if t<76.78 else 5,Vector2(879,537),249.+1.6*sin(t*2.92),0.,-.013*sin(3*t),true)
	_visao(Vector2(637.,519),0,253.,v,true)
	volta()
	_estrelas(v*.41)
	_clarear(76.76,.38,.081,AZUL)

func _arco_peca(u:float) -> Vector2:
	return Vector2(406.+461.*u,333.+37.*u-606.*u*(1.-u))

func _arremessar() -> void:
	var u := clampf((t-86.42)/1.73,0.,1.)
	var v := 1.-smoothstep(.31,.56,u)
	var foco := _arco_peca(u)
	var s := sin(PI*u)
	# A câmera acompanha a peça por cima do chão compartilhado. Nos
	# extremos do arco ela entra e sai das mãos em escala de cena.
	camera(Vector2(494.+305.*u,374.+10.*u-115.*s),1.47+.549*s,Vector2.ZERO,.021*s)
	_externa()
	_ferro(1059.,t-1.73)
	imagem("window",CENTRO,SIZE,Color("5bc1fb",v*.42))
	_visao(Vector2(300,518),3,244.,1.-smoothstep(.4,.77,u))
	_corpo("vigia",6,Vector2(933,522),263.+1.6*sin(t*4),0.,-.017*sin(t*4),true,.4)
	# Arcos dourados no instante em que o metal deixa de ser espectral.
	for i in 16:
		var a := u-i*.009
		if a>=0.: luz(_arco_peca(a),27.-i*.82,GELO if a<.51 else OURO,.32-i*.018)
	_onda_luz(_arco_peca(.5),t-87.28,GELO,.88)
	_particulas(_arco_peca(.5),t-87.28,36,DOURADO,242,437)
	_peca(foco,31.+39*s,-u*TAU*1.69)
	volta()
	_clarear(87.28,.34,.077,AZUL)
	chuva(88)

func _chave_no_ar() -> void:
	# A chave escapa durante a descarga e cai de volta na mão direita.
	if t<30.54 or t>=31.376:return
	var u := (t-30.54)/.836
	var p := Vector2(684.+74*u+67.*sin(PI*u),436.+23.*u-731.*u*(1.-u))
	em(p,.436,-u*TAU*1.98)
	faixa("cena-mudanca",Rect2(-21,-37,42,75),Rect2(311,742,42,75))
	centelha(Vector2(2,31),23,1.-u,DOURADO,2*t)
	volta()


func _ponte() -> void:
	if t<75.13:
		var v := smoothstep(72.77,73.19,t)
		_entre_mundos(1.)
		_aparicao(0,880,567,704,true,v)
		_ator("hero",0,330,513,684.,-.025)
	elif t<78.45: _presenca()
	elif t<79.33: _vigia(0,78.45)
	elif t>=80.39 and t<82.19: _toque()
	elif t<82.19:
		var u := smoothstep(79.41,80.41,t)
		_entre_mundos(1.)
		_ator("reacao",1,897,577,699.,-.04,true)
		_aparicao(0,313+302*u,573,690,false,1.,-.1+.155*u)
		var mao := Vector2(586+296*u,404)
		if u>.29:
			luz(mao,205,GELO,(u-.29)*1.19)
			centelha(mao,51,sin(u*PI),BRANCO,t*2.4)

	elif t<84.46:
		var fecha := smoothstep(82.11,84.46,t)
		_entre_mundos(1.)
		_aparicao(3,638,620+fecha*66,730+43*fecha,false,1.,.012)
	else:
		var gesto := smoothstep(85.63,86.42,t)
		_entre_mundos(1.)
		_aparicao(0 if t<85.92 else 1,567+25*gesto,554.,687.,false,1.,-.05+.064*gesto)
		centelha(Vector2(838,294),65,gesto,DOURADO,t*2)

func _peca(p:Vector2,k:float,r:float) -> void:
	em(p,k/60.,r)
	luz(Vector2.ZERO,57,DOURADO,.59)
	faixa("encontro",Rect2(-29,-29,58,58),Rect2(817,120,58,58))
	centelha(Vector2(0,-19),15,.82,DOURADO,t*3)
	volta()

func _prova() -> void:
	if t<88.15: _arremessar()
	elif t<89.47: _nas_maos()
	elif t<90.67:
		var u := smoothstep(89.47,90.67,t)
		_rua(723,1.74)
		_ator("encontro",6,683-22*u,595+70*u,698+52*u,-.04,true)
		var p := Vector2(529-23*u,436+31*u)
		luz(p,143,DOURADO,.39)
		centelha(p,43,pulso(88.16,88.35,88.53,89.02,t),DOURADO,t)
		_particulas(p,t-88.17,16,DOURADO,110,170)
	elif t>=95.21 and t<97.43:
		_distancia(true,95.21,97.43)
	elif t<93.54:
		# Eco da primeira cena. O arremesso e a recepção ocupam o mesmo espaço.
		var u := smoothstep(90.76,92.14,t)
		_entre_mundos(1.)
		_ator("hero",0 if t<92.14 else 1,345,516,694.)
		_aparicao(0,948,529,694.,true)
		if t<92.14:
			var q := Vector2(716-231*u,421-288*u*(1.-u)+37*u)
			apito(q,163-35*u,-TAU*u,.78)
			luz(q,139,OURO,.37)
		_onda_luz(Vector2(586,352),t-91.43,OURO,.82)
		_clarear(90.68,.43,.17,Color("d7f4ff"))
	else:
		var u := smoothstep(93.54,97.3,t)
		_entre_mundos(1.,620-41*u)
		_ator("coro",2,323,482,698.,-.046)
		_aparicao(0,844,561+35*u,693,true)
		luz(Vector2(617,327),419,GELO,.13)

func _pergunta() -> void:
	_entre_mundos(1.)
	if t<100.05:
		_aparicao(0,884,547.,700.,true,.88)
		_ator("ossos",1 if t<98.23 else 3,346,562,681.,.033)
	elif t<101.11:
		var u := sin(smoothstep(100.05,100.63,t)*PI)
		var s := choque(100.09,.41,13.)
		_ator("lia",0,644+s.x,674+37*u,758+s.y,-.033,false,Color("bbefff"))
		_estrelas(.91)
		_clarear(100.09,.31,.063,GELO)
	elif t<103.54:
		_ator("ossos",2 if t<101.8 else 3,655,585,698.,-.011)
		_estrelas(.56)
	else:
		_aparicao(3,909,537,689.,true,.87)
		_ator("coro",2,392,577,687.,.019)
		_clarear(106.15,.41,.15,GELO)


# Recortes articulados no espaço da pintura. O sino pende do suporte,
# e as mãos sobem separadamente por trás do barranco do primeiro plano.
func _recorte(coords:Array) -> void:
	var pontos := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in range(0,coords.size(),2):
		var v := Vector2(coords[i],coords[i+1])
		pontos.append(v)
		uvs.append(v/Vector2(1672,941))
	draw_polygon(pontos,PackedColorArray([BRANCO]),uvs,sprites.memoria)

func _sino() -> void:
	var u := t-108.45
	camera(Vector2(667,304),1.26+.14*cos(u*1.74),choque(109.21,.62,11.))
	imagem("praca-da-torre",CENTRO,SIZE,Color("698fc8"))
	bruma(448)
	luz(Vector2(637,338),455,AZUL,.41)
	var canto := Vector2(657,36)
	var angulo := -.42*cos(4.15*u)*exp(-u*.19)
	em(canto,1.31,angulo,1.,Vector2(1261,27))
	_recorte([1182,1,1340,1,1340,40,1301,46,1348,61,1372,80,1386,104,1398,174,1414,221,1433,258,
		1469,319,1479,352,1468,370,1421,389,1363,403,1284,409,1274,425,1261,428,1249,412,1180,406,
		1122,396,1078,379,1051,363,1047,345,1054,324,1093,252,1108,222,1121,181,1136,108,1156,79,1186,60,
		1230,46,1182,44])
	luz(Vector2(1264,253),175,OURO,.23+.1*sin(6.*u))
	centelha(Vector2(1264,162),48,.67,OURO,.2*t)
	volta()
	volta()
	for h in [109.21,109.46,109.74]: _onda_luz(Vector2(447,416),t-h,GELO,1.17,.74)
	_clarear(109.21,.59,.128,Color("f5debb"))
	_estrelas(.81,true)

# Os dois pulsos têm pivôs próprios abaixo da terra. A manga continua
# atrás do barranco, inclusive durante o balanço depois da subida.
func _mao_cemiterio(osso:bool, subida:float) -> void:
	if subida<=0.: return
	var src := Rect2(687,6,524,1248) if osso else Rect2(98,8,510,1246)
	var base := Vector2(844,557) if osso else Vector2(314,548)
	var pivo := Vector2(867,872) if osso else Vector2(290,876)
	var dt := t-(113.71 if osso else 113.31)
	var direcao := -1. if osso else 1.
	var ang := direcao*(.084+.1*sin(dt*6.)*exp(-maxf(0.,dt)*1.74))
	var y := 537.*(1.-subida)-10.*sin(maxf(0.,dt)*8.)*exp(-maxf(0.,dt)*2.9)
	em(base+Vector2(0,y),.516 if osso else .538,ang,1.,pivo-src.position)
	faixa("cena-maos",Rect2(Vector2.ZERO,src.size),src)
	volta()

func _erguer() -> void:
	var terra := smoothstep(112.14,113.02,t)
	var acorda := smoothstep(112.93,113.42,t)
	var osso := smoothstep(113.29,113.81,t)
	var recua := smoothstep(112.91,115.79,t)
	var treme := choque(112.98,.63,12)+choque(113.41,.51,8.)
	camera(Vector2(655,376-45*terra+15*recua),1.16+.03*terra-.11*recua,treme)
	faixa("memoria",TELA,Rect2(3,475,830,463))
	luz(Vector2(789,89),179,GELO,.46)
	bruma(411,-32,.31)
	for i in 3:_onda_luz(Vector2(715,345),t-110.93-i*.31,GELO,1.61,.48)
	luz(Vector2(612,562),511,GELO,.69*terra,.54)
	if terra>0.:
		_mao_cemiterio(false,acorda)
		_mao_cemiterio(true,osso)
		em(Vector2.ZERO,1280./836.,0.,1.,Vector2(836,471))
		em(Vector2(0,99*(1.-terra)))
		_recorte([839,820,846,810,875,800,888,802,914,819,928,833,949,837,967,830,
			979,825,997,836,1005,845,1029,841,1043,849,1065,861,1077,870,1083,881,
			1105,884,1132,895,1141,915,1168,908,1184,902,1188,888,1204,883,1224,873,
			1241,880,1251,880,1255,867,1275,858,1292,848,1315,859,1331,863,1344,856,
			1355,856,1370,851,1389,840,1411,853,1431,863,1447,851,1465,837,1474,844,
			1483,852,1494,871,1518,878,1544,884,1582,897,1607,903,1633,903,1654,896,
			1669,891,1669,939,839,939])
		volta()
		volta()
	volta()
	for i in 2:
		var s := t-112.94-i*.39
		_particulas(Vector2(338+501*i,548),s,53,GELO,416,374)
		if s<0. or s>1.2:continue
		for j in 20:
			var pos := Vector2(314+530*i+(j%9-4)*81*s,555-(364+j*71%523)*s+777*s*s)
			em(pos,3+j%6,j+9*s)
			draw_colored_polygon(PackedVector2Array([Vector2(-1,0),Vector2(0,-.83),Vector2(1,.32),Vector2(-.4,1.1)]),Color("372132"))
			draw_line(Vector2(-1,0),Vector2(0,-.83),Color("82d3d9"),.29)
			volta()
	_clarear(112.98,.53,.132,GELO)
	_estrelas(terra*.87)

func _lembranca() -> void:
	if t<108.45:
		var u := smoothstep(106.21,108.39,t)
		var puxao := smoothstep(107.68,108.39,t)
		camera(Vector2(695+52*u,352-72*puxao),1.17+.26*u,Vector2(0,9*sin(t*6)),.014-.028*u)
		faixa("memoria",TELA,Rect2(3,3,829,464))
		luz(Vector2(66,122),260,OURO,.36)
		luz(Vector2(1227,241),210,OURO,.34+.045*sin(t*24))
		volta()
		_estrelas(.58,true)
		_clarear(106.24,.79,.172,AZUL)
	elif t<110.22: _sino()
	else:
		_erguer()
		_clarear(110.22,.57,.24,GELO)

func _feira() -> void:
	if t>=117.26 and t<119.09:
		_parque()
		return
	if t<119.08:
		_rua(686,1.9,Vector2.ZERO,.37)
		_ator("encontro",6 if t<117.07 else 7,655,614,712.,-.009,t<117.07,BRANCO,.56)
		_clarear(115.93,.68,.153,GELO)
	elif t<121.62:
		_entre_mundos(1.)
		_aparicao(2,671,636,732.,false,1.,-.04)
	elif t<124.09:
		_rua(586,1.45)
		_ator("encontro",5,958,562,686.)
		_ator("coro",0,349,546,691.,-.01)
	elif t<124.68:
		# Um lampejo do passeio no esgoto denuncia o Vigia.
		_entre_mundos(.27)
		var u := (t-124.09)/.59
		em(Vector2(629,336+23*cos(u*TAU)),.91+.14*sin(u*PI),-.138*sin(u*TAU))
		for i in 38:
			var q := Vector2.from_angle(TAU*i/38)
			draw_line(q*298,q*875,Color("ffe49a",.21),4+i%6,true)
		var src:Rect2 = [Rect2(35,17,564,591),Rect2(655,16,552,613),Rect2(29,633,568,614),Rect2(640,628,571,607)][int(8*u)%4]
		faixa("boia",Rect2(-src.size*.5,src.size),src)
		volta()
		_clarear(124.09,.57,.079,DOURADO)
	else:
		_rua(708,2.23,Vector2.ZERO,.19)
		var u := smoothstep(124.66,126.1,t)
		_ator("encontro",7,657,696+79*u,774+59*u,-.026,false,BRANCO,.34)
		var lagrima := Vector2(586+6*u,319+24*u+12*u*u)
		luz(lagrima,18,AZUL,.37,.79)
		draw_circle(lagrima,3.,Color("e8ffff",.7),true,-1,true)
		centelha(lagrima,18,.7*sin(u*PI),GELO,.29)

func _falante(s:float,forca:float) -> void:
	var a := forca*(.7+.22*cos(28*s)+.08*sin(61*s))
	var b := Vector2(1047,151)
	luz(b,166,Color("ff2e20"),a*.85)
	for i in 4:
		var f := fposmod(s*1.64+i*.25,1.)
		draw_arc(b,48+167*f,2.76,3.56,44,Color("ffd88c",a*(1.-f)*.92),1.+(1.-f)*3,true)

func _chuvisco(a:float) -> void:
	for i in 39:
		var y := fposmod(i*193+floorf(t*20)*391,718.)
		draw_rect(Rect2(fposmod(i*271+floorf(t*26)*236,1267.)-128,y,39+i*421%412,1+i%3),Color("93e3ff",a*(.04+.043*(i%5))))

func _radio_falso() -> void:
	if t>=131.46:
		_antenas()
	elif t<128.23:
		var u := t-126.1
		camera(Vector2(964,190),2.25+.14*u,choque(126.15,.44,12))
		_fachada()
		_falante(u,1.)
		volta()
		_chuvisco(.81)
		_clarear(126.1,.52,.09,Color("ff8e6f"))
	else:
		_rua(707,1.47)
		_ator("coro",2,301,488,689.,-.07)
		_ator("reacao",0 if t<130.16 else 3,897,578,694.,.082 if t>130.16 else -.026,true)

func _invasor() -> void:
	var u := smoothstep(134.13,137.22,t)
	var corte := smoothstep(138.96,139.94,t)
	_entre_mundos(1.)
	draw_rect(TELA,Color("06021d",u*.68))
	var alvo := Vector2(668+76*u,706-536*u+9*sin(t*3.))
	luz(alvo,458,Color("bd080e"),.71*u)
	var k := .55+.29*u+.09*corte
	em(alvo,k,-.062+.06*u,1.,Vector2(798,271))
	imagem("vulto",Vector2(836,470),Vector2(1672,941),Color(BRANCO,u))
	for x in [773,823]:
		luz(Vector2(x,270),86,Color("ff0000"),u*(.79+.2*sin(11*t)))
		luz(Vector2(x,270),163,Color("ff3724"),u*.59,.089)
	volta()
	_aparicao(0 if t<136.34 else 3,633-251*u,542-97*u,694.,t>136.34,1.-corte,.041*u)
	_chuvisco(.08+.89*corte)
	if t>139.32:
		var h := 720*pow(1.-smoothstep(139.32,139.95,t),2)
		draw_rect(Rect2(0,0,1280,(720-h)/2.),TINTA)
		draw_rect(Rect2(0,360+h*.5,1280,361-h*.5),TINTA)
		luz(CENTRO,782,GELO,pulso(139.53,139.82,139.9,139.99,t),.013)

func _telhados() -> void:
	var u := smoothstep(140.12,143.53,t)
	camera(Vector2(948-257*u,231+103*u),2.12-.89*u)
	_fachada()
	_falante(t-140.,1.-smoothstep(141.66,142.19,t))
	volta()
	draw_rect(TELA,Color("050919",.6-.46*u))
	chuva(227,.98,.26,.22)
	_chuvisco(1.-u)
	_clarear(140.,.97,.29,Color("020312"))
	var a := smoothstep(142.32,142.87,t)
	if a>.001:
		draw_texture_rect(vinheta,Rect2(0,310,1280,383),false,Color(BRANCO,a))
		texto(titulo,"SINAL NOS TELHADOS",50,550+18*(1.-a),Color("ffdf94"),a,4)
		var w := 328*a
		draw_line(Vector2(640-w,571),Vector2(640+w,571),Color(OURO,.73*a),1.33,true)
		for x in [640-w,640+w]: centelha(Vector2(x,571),14,a,OURO,t)
		texto(fala,"Acenda 3 das 4 antenas",33,625,Color("c7eeff"),a,3)


func _caixao() -> void:
	var u := smoothstep(54.4,58.67,t)
	var desloc := Vector2.ZERO
	var pulou_po := 0.
	for n in 3:
		var hora := 55.14+.43*n
		desloc += choque(hora,.26,4.5)
		pulou_po += 1.6*maxf(0.,1.-absf(t-hora)*5.)
	camera(Vector2(650-139*u,319-49*u),1.22+.34*u,desloc,.027-.039*u)
	faixa("lembrancas",Rect2(0,0,1280,640),Rect2(3,3,1248,620),Color("efedff"))
	luz(Vector2(846,77),391,Color("83c8ff"),.22+.11*pulou_po,.57)
	for j in 45:
		var y := fposmod(t*(35+j%15)+j*31,376)
		var p := Vector2(812+107*sin(j*14)+26*sin(j+t*2)-.67*y,y+82)
		draw_circle(p,1.+.51*(j%4),Color("c3edff",.31+.27*sin(t*2.3+j)),true,-1,true)
	for olho in [Vector2(426,283),Vector2(504,252)]:
		draw_circle(olho,10.4 if olho.x<460 else 7.1,Color("050414"))
		var apagar := 1.-.88*smoothstep(57.25,58.6,t)
		var xy:Vector2 = olho+Vector2(-6+13*smoothstep(54.89,55.23,t),-6+13*smoothstep(56.15,58.18,t))
		draw_circle(xy,6.5*apagar,GELO,true,-1,true)
		luz(xy,26,GELO,.7*apagar)
	volta()
	draw_rect(TELA,Color("050316",.74*smoothstep(57.3,58.77,t)))
	_clarear(54.41,.83,.21,Color("090724"))

func _parque() -> void:
	var u := smoothstep(117.26,119.1,t)
	camera(Vector2(638+8*u,303-11*u),1.19-.056*u,Vector2.ZERO,.019-.036*u)
	faixa("lembrancas",Rect2(0,0,1280,640),Rect2(3,630,1248,620))
	var roda := Vector2(1167,139)
	for i in 14:
		var p := roda+Vector2.from_angle(TAU*i/14+t*.38)*101
		luz(p,22,DOURADO,.77+.21*sin(i+t*6))
	for p in [Vector2(85,180),Vector2(155,172),Vector2(232,53),Vector2(302,55),Vector2(545,18),Vector2(589,59),Vector2(679,123)]:
		luz(p,76,Color("ffb444"),.49+.29*sin(t*5+p.x))
	centelha(Vector2(577,336),33,sin(u*PI),DOURADO,t)
	volta()
	_estrelas(.63,true)
	_clarear(117.26,.91,.21,Color("fff4db"))


# As luzes nos olhos do Esqueleto acompanham a placa, depois o jogador.
# O silêncio da piada tem um movimento próprio, independente do eixo do corpo.
func _olhar(origem:Vector2, pose:int) -> void:
	if pose==4:
		var desvia := pulso(44.42,44.58,45.04,45.27,t)
		var espiada := pulso(47.28,47.46,47.81,48.03,t)
		var pisca := pulso(45.94,46.,46.05,46.13,t)+pulso(66.55,66.62,66.68,66.76,t)
		for centro in [Vector2(742,670),Vector2(798,670)]:
			var xy:Vector2 = centro+origem
			draw_circle(xy,15.,Color("090915"),true,-1,true)
			xy+=Vector2(6*desvia-7*espiada,-10*desvia+4*espiada)
			em(xy,1.,0.,1.-.92*pisca)
			draw_circle(Vector2.ZERO,11.5,Color("73efed"),true,-1,true)
			draw_circle(Vector2(-2,-3),6,Color("bbffff",.71),true,-1,true)
			luz(Vector2.ZERO,29,GELO,.25)
			volta()
	elif pose==5:
		var brilho_olho := pulso(52.9,53.27,53.54,54.31,t)+pulso(58.71,59.11,59.97,60.76,t)
		for xy in [Vector2(1349,733),Vector2(1385,748)]:
			luz(xy+origem,24,GELO,.5*brilho_olho)
	elif pose==2 or pose==0:
		var p := Vector2(1339,202) if pose==2 else Vector2(305,199)
		centelha(origem+p,11,pulso(18.14,18.32,18.41,18.69,t)+pulso(62.11,62.29,62.38,62.79,t),BRANCO,.42)

