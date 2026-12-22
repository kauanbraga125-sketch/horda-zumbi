extends "res://scripts/portao_palco.gd"
const DueloVulto=preload("res://scripts/vulto.gd")
enum Parte { ENTRADA, TERRA, RUPTURA, AR, DESFECHO }
const TRILHAS:=["limiar","revanche","ruptura","abismo","amanhecer"]
const DURACOES:=[41.,0.,16.,0.,26.]
const FALAS_PORTAO:=[
	[1.14,3.38,"LIA","O Vulto tá passando!"],
	[3.56,4.96,"LIA","Ferrugem, volta!"],
	[5.17,6.88,"ESQUELETO","Eu pego ele!"],
	[8.06,10.18,"ZUMBI","Aguenta aí! A gente vai abrir!"],
	[10.81,12.76,"ESQUELETO","O Ferrugem tá comigo!"],
	[12.95,15.12,"ESQUELETO","O Vulto ainda tá aqui! Depressa!"],
	[15.57,17.94,"ZUMBI","Um em cada trava. No três!"],
	[18.55,20.31,"ZUMBI","Um… dois…"],
	[20.42,21.61,"HORDA","TRÊS!"],
	[26.66,28.92,"ZUMBI","Da próxima vez, me espera."],
	[29.19,32.46,"ESQUELETO","Eu esperei. Você demorou."],
	[33.13,35.21,"ESQUELETO","Olha atrás de você."],
	[35.52,37.84,"ZUMBI","A capela? Como a gente voltou pra cá?"],
	[38.05,40.81,"VULTO","O sino que acordou vocês…\ntambém me acordou."],
]
const FALAS_RUPTURA:=[
	[.24,2.56,"ESQUELETO","A capa tá rasgando!"],
	[2.93,5.16,"ZUMBI","Pra trás! Tá crescendo!"],
	[6.12,8.28,"ESQUELETO","E eu achando que ele era baixinho."],
	[10.62,12.99,"LIA","O Ferrugem tá deixando um rastro!"],
	[13.15,15.78,"ZUMBI","As penas! Elas vão direto pro olho!"]
]
const FALAS_FINAIS:=[
	[4.12,6.29,"ESQUELETO","Você me segurou!"],
	[6.56,8.82,"ZUMBI","Da próxima vez, você me segura."],
	[9.28,12.62,"LIA","Naquela noite, eu só queria\nque você ouvisse o sino."],
	[13.09,15.76,"VIGIA","E acordou o cemitério inteiro."],
	[16.37,17.99,"LIA","Ainda bem."],
	[18.69,21.03,"ESQUELETO","Vem. A gente vai junto."],
]
const PAUSA:=Rect2(1167,12,101,81)
const VOLTAR:=Rect2(375,335,530,79)
const SAIR:=Rect2(375,438,530,70)
var d:=DueloVulto.new()
var parte:=Parte.ENTRADA
var jogo
var reprise:=false
var toque_id:=-99
var sair:=false
var fonte_jogo:Font
var ja_pago:=false
var piloto_seed:=-1

func begin(g,part:int)->void:
	jogo=g
	reprise=g.revisitando_portao
	fonte_jogo=g.art.title_font
	preparar_palco(g,part)
	_mudar(Parte.ENTRADA)

func jogando()->bool:return parte==Parte.TERRA or parte==Parte.AR
func _mudar(p:int)->void:
	parte=p
	t=0.
	pulou=false
	pausado=false
	toque_id=-99
	if p==Parte.TERRA:d.iniciar(jogo.story.difficulty,randi() if piloto_seed<0 else piloto_seed)
	elif p==Parte.AR:d.mudar(3)
	elif p==Parte.DESFECHO and not reprise and not ja_pago:
		ja_pago=true
		jogo.liquidar_portao(true,d.total)
	var chave:String=TRILHAS[p]
	if not jogo.sound.clips.has(chave):
		jogo.sound.clips[chave]=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://assets/audio/avenida/portao-"+chave+".bin"))
		if jogando():jogo.sound.clips[chave].loop=true
	if jogo.screen=="avenue_scene":music(jogo.sound)
	queue_redraw()

func music(sound)->void:
	sound.set_music(TRILHAS[parte])
	musica=sound.music
	relogio_audio=not jogando()
func duracao()->float:return DURACOES[parte]
func pausar()->void:
	if not jogando() or d.fim==d.PERDEU:return
	pausado=not pausado
	d.comando(false)
	toque_id=-99
	if is_instance_valid(musica):musica.stream_paused=pausado or not jogo.sound.enabled
	queue_redraw()

func skip()->void:
	if jogando():pausar()
	else:super.skip()

func comando(baixo:bool,id:int,xy:Vector2)->void:
	if not jogando():return
	if not baixo:
		if toque_id==id:
			toque_id=-99
			d.comando(false)
		return
	if pausado or d.fim==d.PERDEU:
		if VOLTAR.has_point(xy) or id==-2:
			if pausado:pausar()
			else:
				toque_id=-99
				d.reiniciar()
		elif SAIR.has_point(xy):
			sair=true
			pausado=false
		return
	if PAUSA.has_point(xy):
		pausar()
		return
	if toque_id==-99:
		toque_id=id
		d.comando(true)

func entrada(ev:InputEvent)->void:
	if ev is InputEventScreenTouch:comando(ev.pressed,ev.index,jogo.to_local(ev.position))
	elif ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT:comando(ev.pressed,-1,jogo.to_local(ev.position))
	elif ev is InputEventKey and not ev.echo:
		if ev.keycode in [KEY_SPACE,KEY_ENTER,KEY_UP]:comando(ev.pressed,-2,Vector2.ZERO)
		elif ev.pressed and ev.keycode in [KEY_ESCAPE,KEY_BACK,KEY_P]:
			if d.fim==d.PERDEU:sair=true
			else:pausar()

func advance(dt:float)->bool:
	if sair:
		if not ja_pago:
			ja_pago=true
			jogo.liquidar_portao(false,d.total)
		return true
	if not jogando():
		if not super.advance(dt):return false
		if parte==Parte.DESFECHO or (reprise and pulou):return true
		_mudar(parte+(2 if reprise else 1))
		return false
	if pausado or d.fim==d.PERDEU:return false
	var falta:=minf(dt,.16)
	while falta>.000001 and d.fim==d.RODANDO:
		var passo:=minf(1./120.,falta)
		d.passo(passo)
		falta-=passo
	t=d.idade
	for chave in d.sons:
		jogo.sound.play(chave,-12 if chave!="explosion" else -15)
	d.sons.clear()
	if d.fim==d.VIRAR:_mudar(Parte.RUPTURA)
	elif d.fim==d.FIM:_mudar(Parte.DESFECHO)
	queue_redraw()
	return false

func _iniciar()->void:
	if t<7.79:_fresta()
	elif t<18.09:_trio()
	elif t<23.43:_mutirao()
	elif t<26.47:_encontro_portao()
	elif t<32.86:_abraco(smoothstep(26.47,32.86,t))
	else:
		var u:=smoothstep(32.86,36.2,t)
		var f:=smoothstep(35.45,38.25,t)
		_ceu(1.14)
		var v:=Vector2(874.-u*241.,314.)
		luz(v,483.,VIOLETA,.88)
		_runa(v,221.+249.*u,1.-f,VIOLETA)
		imagem("capela",CENTRO,Vector2(1310,737),Color("e1c8fa",u))
		draw_rect(TELA,Color(CARVAO,u*.33))
		if t<35.41:
			_ator("ossos",1,290.-88.*u,482.,714.,.034)
			_ator("coro",2,1044.+95.*u,508.,712.,-.025,true)
		else:
			_corrompido(0,Vector2(637.,335.-81.*sin(PI*f)+12.*cos(t*2.)),91.+476.*f,0.,.77*f,f)
			_clarear(35.41,.41,.15,Color("d5beff"))
			_particulas(Vector2(640,569),t-36.4,52,VIOLETA,190,431)
		_vento(526,VIOLETA,.33)
		_estrelas(.7)

func _ruptura()->void:
	if t<2.86:
		var k:=smoothstep(0.,2.85,t)
		imagem("fundicao",CENTRO,Vector2(1431,808),Color("9481ad"))
		_corrompido(2,Vector2(722.+71.*k,311.+42.*k),496.+104.*k,1.,k)
		_ator("ossos",3,216.+66.*k,482.,704.,-.071)
		for i in 5:
			var a:float=.93*i+2.3
			var anterior:=Vector2(788.,274.)
			for j in 12:
				var q:=anterior+Vector2.from_angle(a+.51*sin(2.2*j+5.*i))*k*37.
				draw_line(anterior,q,Color("ffefba",k),maxf(1.,6.-j*.49),true)
				luz(q,22.,DOURADO,k*.68)
				anterior=q
		_particulas(Vector2(713,222),t-1.61,55,RUBRO,211.,314.)
	elif t<5.38:
		var k:=smoothstep(2.9,5.4,t)
		var h:=890.+k*1750.
		var q:=Vector2(640.,308.+55.*sin(t*1.78))
		_colossal(q+Vector2(.163,.231)*h,h,k,k)
		draw_rect(TELA,Color(CARVAO,.83*(1.-smoothstep(2.89,4.84,t))))
		luz(q,212.+k*110.,RUBRO,.72,.38)
		centelha(q,65.+38.*k,1.-k,Color("ff7123"),t)
		_vento(548,Color("fa3264"),.33,2.2)
	else:
		var k:=smoothstep(5.38,9.31,t)
		var e:=smoothstep(9.92,13.,t)
		camera(CENTRO,1.06,choque(5.42,.64,12.)+choque(8.96,.8,6.))
		imagem("orbita",CENTRO,Vector2(1388,792))
		_estrelas(.9)
		var h:=1323.-847.*k+93.*e
		var olho:=_colossal(Vector2(782.+137.*e,316.+31.*sin(t*2.3)),h,.96,.71)
		if t<10.49:
			_onda_luz(olho,t-8.9,Color("ff448e"),2.1,.71)
			_vento(578,VIOLETA,.36,2.25)
			_ator("ossos",3,135.+71.*k,287.,676.,.14)
			_ator("coro",2,381.+16.*k,286.,698.,-.14)
		else:
			var q:=smoothstep(10.5,15.9,t)
			var ave:=Vector2(154.,539.).lerp(olho,q)-Vector2(0,233.*sin(q*PI))
			for i in 6:
				var u:=q-i*.091
				if u>0.:_pluma(Vector2(154.,539.).lerp(olho,u)-Vector2(0,215.*sin(u*PI))+Vector2(0,76.*sin((q-u)*PI)),72.-34.*u)
			_bird(ave,158.-79.*q,false,-.3+.49*q)
			luz(olho,170.,DOURADO,smoothstep(14.56,15.79,t))
		volta()
		_clarear(5.38,.84,.27,Color("ffe8d6"))
		_clarear(10.49,.32,.18,CELESTE)
	_clarear(2.86,.78,.12,DOURADO)

func _amanhecer()->void:
	if t<4.:
		var k:=smoothstep(.44,2.83,t)
		imagem("orbita",CENTRO,SIZE)
		var p:=Vector2(698.,325.)+choque(.29,.45,13.)+Vector2(48.,-214.)*k
		var olho:=_colossal(p,606.*(1.-k)+3.,1.,1.,1.-k)
		if t<1.3:_pluma(Vector2(83,432).lerp(olho,smoothstep(0.,.28,t)),102.)
		for i in 4:_particulas(olho,t-.3-.28*i,54,CELESTE if i%2==0 else DOURADO,209,560.)
		_onda_luz(olho,t-.3,DOURADO,2.4,.93)
		_clarear(.32,.95,.27)
		_vento(632.-k*241.,CELESTE,.29)
		var par:=Vector2(184.+412.*k,594.-267.*k+396.*smoothstep(2.4,4.02,t))
		_amigo(5,par,122.+95.*k,0.,false,-.32+.49*k)
		draw_rect(TELA,Color(BRANCO,smoothstep(3.49,4.,t)))
	elif t<9.03:
		_abraco(smoothstep(4.,9.03,t))
		_clarear(4.,1.,.44)
	elif t<16.45:
		var u:=smoothstep(9.03,16.45,t)
		camera(Vector2(599.+68*u,297.),1.56+.22*u)
		_ferrolho(1.,true)
		volta()
		luz(Vector2(641,320),512,DOURADO,.3)
		_ator("encontro",7 if t<13.4 else 5,915.-67.*u,592.+56.*u,707.+11.*u,.015,t>=13.4)
		_ator("lia" if t<13.44 else "encontro",0 if t<11.13 else (1 if t<13.44 else 2),376.+53.*u,519.+57*u,698.+9.*u,-.01)
		_estrelas(.55,true)
	elif t<18.7:
		var s:=smoothstep(16.45,18.7,t)
		_ceu(1.39,Vector2(670-85*s,317))
		_ator("encontro",2,644.+14.*s,593.+65*s,691.+33*s,-.025)
		_clarear(16.45,.28,.33,DOURADO)
	elif t<22.49:
		var s:=smoothstep(18.7,22.67,t)
		camera(Vector2(640,456.-96.*s),1.51-.51*s)
		_ceu()
		var a:=smoothstep(20.59,22.65,t)
		var b:=smoothstep(20.83,22.84,t)
		var e:=Vector2(796.+762.*a,596.)
		var z:=Vector2(483.+868.*b,618.)
		if a<.014:_corpo("atores",6,e,230.+4.*cos(t*3.5),0.,-.04,true)
		else:_anda_horda(true,e,224.,true,a*762.)
		if b<.015:_corpo("atores",3,z,213.+3.*cos(t*4.))
		else:_anda_horda(false,z,207.,true,b*868.)
		_bird(Vector2(399.+871.*s,299.+45.*cos(t*2.9)),168.+76.*sin(s*PI))
		volta()
	else:
		imagem("orbita",CENTRO,SIZE,Color("c8b4dd"))
		_estrelas(.53)
		var q:=Vector2(1015.,187.)
		for x in [22.73,23.13,23.63]:
			var op:=pulso(x-.1,x,x+.045,x+.27,t)
			luz(q,50.,CELESTE,op)
			centelha(q,21.,op,BRANCO,t)
			_onda_luz(q,t-x,CELESTE,.54,.69)
		draw_rect(TELA,Color(CARVAO,.27+smoothstep(23.69,25.46,t)*.73))
		var v:=pulso(22.63,23.38,25.11,25.93,t)
		luz(CENTRO,416,DOURADO,v*.19,.35)
		for dir in [-1.,1.]:
			var a:=Vector2(640.+207.*dir,351.)
			draw_line(a,a+Vector2(dir*102.*v,0),Color(DOURADO,.81*v),2.,true)
			centelha(a,10.,v,DOURADO,t*.61)
		texto(titulo,"FIM DO MUNDO 1",38,365.,Color("ffe1a6"),v,2)

func _cinema()->void:
	frase=[]
	var linhas:Array=FALAS_PORTAO if parte==Parte.ENTRADA else (FALAS_RUPTURA if parte==Parte.RUPTURA else FALAS_FINAIS)
	for linha in linhas:
		if t>=linha[0] and t<linha[1]:
			frase=linha
			break
	match parte:
		Parte.ENTRADA:_iniciar()
		Parte.RUPTURA:_ruptura()
		Parte.DESFECHO:_amanhecer()
	draw_texture_rect(bordas,TELA,false,Color("08051b",.85))
	if not frase.is_empty():
		draw_texture_rect(vinheta,Rect2(0,465,1280,237),false)
		if frase[2]=="HORDA":
			texto(titulo,"HORDA",23,593.,DOURADO)
			texto(fala,"TRÊS!",40,641.,Color("fffae7"))
		else:_legendas()
	draw_rect(Rect2(0,0,1280,38),CARVAO)
	draw_rect(Rect2(0,682,1280,38),CARVAO)
	var f:=1.-pulso(0.,.39,duracao()-.39,duracao(),t)
	if f>.001:draw_rect(TELA,Color(CARVAO,f))

func _fundo_arena(i:int,op:=1.)->void:
	var id:String=["capela","bairro","fundicao"][i]
	imagem(id,Vector2(640.-83.*sin(t*.32),[300.,347.,312.][i]),Vector2(1514,697),Color("ded2f2",op))
	if i==1:chuva(61,1.6,.32,.2*op)
	if i==2:_estrelas(.66*op,true)
	_vento(486.,[VIOLETA,GELO,Color("ff813d")][i],.29*op,1.85)

func _ladrilhos(op:float,y:float)->void:
	if y>746. or op<=.002:return
	var x:float=-fposmod(d.world_px,652.)
	var tam:Vector2=sprites.piso.get_size()
	for j in 3:faixa("piso",Rect2(x+j*652.,y,653.,161.),Rect2(0.,tam.y*.34,tam.x,tam.y*.62),Color("988ab7",op))
	draw_line(Vector2(0,y),Vector2(1280,y),Color("090514",op),14.)
	draw_line(Vector2(0,y-3.),Vector2(1280,y-3.),Color("edbe84",op),2.)
	for i in 12:
		var xx:=fposmod(x+i*108.6667,1304.)
		draw_line(Vector2(xx,y-5.),Vector2(xx+3.,y+5.),Color("140f23",op),4.)
		draw_circle(Vector2(xx+9.,y+4.),2.,Color(DOURADO,op*.54))

func _correr()->void:
	var y:=d.pe()
	var ar:bool=d.sky.active
	var flash:=1.-smoothstep(.0,.39,t-d.ferida)
	var op:=.45 if flash>.001 and sin(t*61.)<0 else 1.
	for j in [1,0]:
		var x:float=d.ANCHOR-j*110.
		var h:float=(114.-j*10.) if not ar else (92.-j*9.)
		var base:=Vector2(x,y+(8.*sin(6.*t) if j else 0.)*float(ar))
		if not ar:sombra(Vector2(x,d.FLOOR),101.-.106*(d.FLOOR-y),.85)
		if ar or y<d.FLOOR-1.:
			for k in 6:
				var a:=k/6.
				var z:=base+Vector2(-18.-111.*a,-39.+8.*sin(6.*a+t*7.)+a*(d.sky.velocity*.064 if ar else -float(d.corpo.vy)*.079))
				luz(z,38.*(1.-a)+11.,CELESTE if j==0 else VIOLETA,.67*(1.-a))
			var rot:=clampf(-d.sky.velocity*.00041 if ar else d.corpo.vy*.00045,-.38,.37)
			ator("esqueleto" if j else "zumbi",base,h,(9. if j else 4.)+roundf(1.4*sin(t*5.+j)),Color(BRANCO,op),rot)
		else:
			var n:=36 if j else 16
			ator("esqueleto" if j else "zumbi",base,h,fposmod(t*2.18*n+5.*j,n),Color(BRANCO,op))
			if d.fase==1:respingo(base,.39,t,.42)
		if flash>0.:luz(base-Vector2(0,46),91.,RUBRO,flash)
	if ar and d.sky.boost_left>.0:
		var z:float=1.-d.sky.boost_left/.35
		_onda_luz(Vector2(d.ANCHOR-42.,y+92.*z),z*.48,CELESTE,.6,.65)
		_particulas(Vector2(d.ANCHOR-56.,y),z*.35,18,CELESTE,290,286)
	_bird(Vector2(94.+32.*sin(2.16*t),minf(438.,y-157.)+16.*cos(t*3.51)),86.,false,-.12)

func _risco(de:Vector2,para:Vector2,cor:Color,v:float,raio:=3.)->void:
	if v<=.01:return
	var pts:=PackedVector2Array()
	for k in 19:
		var u:=k/18.
		pts.append(de.lerp(para,u)+Vector2(0,13.*sin(53.*t+32.*k)*sin(u*PI)))
	draw_polyline(pts,Color(cor,.25*v),raio*5.,true)
	draw_polyline(pts,Color(cor,.75*v),raio*2.,true)
	draw_polyline(pts,Color(BRANCO,.94*v),raio,true)

func _contra_ataque(alvo:Vector2)->void:
	var a:float=(t-d.devolveu)/d.IMPACTO
	if a>=0. and a<=1.:
		for k in 9:
			var u:=maxf(0.,a-k*.035)
			var q:Vector2=d.origem.lerp(alvo,u)-Vector2(0,125.*sin(PI*u))
			luz(q,61.-4.*k,CELESTE,.82-k*.085)
			if k==0:
				if d.fase==3:_pluma(q,65.)
				else:centelha(q,37.,1.,BRANCO,t*9.3)
	var idade:=t-d.atingiu
	if idade<.86:
		_onda_luz(alvo,idade,DOURADO,1.,.82)
		_particulas(alvo,idade,38,DOURADO,231.,382.)
		luz(alvo,233.,BRANCO,exp(-8.2*idade))

func _ataque_terra(olho:Vector2)->void:
	if d.atraso>0.:return
	if d.tempo>1.6:
		centelha(olho,18.,.6,Color("ffc674"),t*2.)
		return
	var k:=d.aparencia()
	var cor:Color=d.reator.CORES[k]
	var prog:=1.-clampf(d.tempo/minf(1.6,d.duracao),0.,1.)
	var x:=lerpf(olho.x,d.ANCHOR,prog)
	var h:float=[d.Finta.LANTERN_LOW,d.Finta.LANTERN_HIGH,50.,28.][k]
	if d.invertido:h=lerpf([29.,173.][d.poder],[173.,29.][d.poder],smoothstep(1.07,1.36,d.tempo))
	if k==2:h+=sin(PI*prog)*253.
	var p:=Vector2(x,lerpf(olho.y,d.FLOOR-h,smoothstep(0.,.55,prog)))
	if d.invertido and d.tempo>1.07:
		var miragem:=Vector2(x,lerpf(olho.y,d.FLOOR-202.+h,smoothstep(0.,.55,prog)))
		_parte_abissal(4,miragem,65.,-t*2.,Color("a57ad9",.4))
	var pronto:=smoothstep(.06,.92,prog)
	var altura:float=d.FLOOR-[36.,165.,38.,23.][k]
	if k!=2 and prog>.34:
		for i in 14:
			var a:=Vector2(d.ANCHOR+i*26.,altura)
			if a.x<p.x:draw_line(a,a+Vector2(12.,0),Color(cor,pronto*.61),3.)
	if k==1:_risco(olho,p,cor,prog,.94)
	if k==2:
		luz(Vector2(d.ANCHOR,d.FLOOR),118.,RUBRO,pronto,.19)
		_runa(Vector2(d.ANCHOR,d.FLOOR-44.),39.,pronto,RUBRO)
	var lista:=[p]
	if k==3:lista.append(Vector2(x,lerpf(olho.y,d.FLOOR-232.,smoothstep(0.,.53,prog))))
	for q in lista:
		luz(q,94.,cor,.86)
		if d.fase==1:_parte_abissal(4,q,67.+8.*cos(t*6.),.22*sin(t*8.))
		else:
			var uv:Rect2
			if d.fase==0:
				var acervo=preload("res://scripts/coveiro_feints_view.gd")
				uv=acervo.BELL if k==2 else acervo.LANTERN
			else:uv=preload("res://scripts/industria/fundidor.gd").BOLAS[k]
			var sz:=uv.size*(85. if k!=2 else 96.)/uv.size.y
			em(q,1.,.34*sin(t*6.) if d.fase==0 else (0. if k==2 else 4.*t))
			faixa("lanternas" if d.fase==0 else "magma",Rect2(-sz*.5,sz),uv)
			volta()
		draw_arc(q,47.,t*5.,t*5.+PI*1.71,32,cor,2.,true)
		centelha(q,13.,.67,cor,t*2.72)

func _luta_terra()->void:
	var a:=t-d.desde
	var op:=smoothstep(.0,.61,a)
	if op<1. and d.fase!=0:_fundo_arena(d.ultima_fase)
	_fundo_arena(d.fase,op)
	draw_rect(TELA,Color("080522",.31))
	if a<.84:_onda_luz(CENTRO,a,Color("efa3ff"),3.45,.78)
	_ladrilhos(1.,d.FLOOR)
	var furia:float=(d.fase+d.acertos/float(d.meta()))/3.
	var altura:float=[293.,371.,441.][d.fase]+d.acertos*13.+12.*sin(t*2.4)
	var q:=Vector2(961.+42.*cos(t*1.7),338.+29.*sin(t*2.41))+choque(d.atingiu,.39,11.)
	sombra(Vector2(q.x,d.FLOOR),316.,.85)
	var olho:=_corrompido(d.fase,q,altura,furia,1.-smoothstep(.0,.43,t-d.atingiu))
	_ataque_terra(olho)
	_correr()
	_contra_ataque(olho)
	_clarear(d.desde,.61,.14,VIOLETA)

func _no_ceu()->void:
	var altura:float=d.sky.altitude
	var op:=smoothstep(35.,656.,altura)
	var espaco:=smoothstep(716.,1670.,altura)
	imagem("limiar",CENTRO,SIZE)
	if op>.002:imagem("aereo",Vector2(640.,-164.+minf(870.,altura*.63)),Vector2(1298,1947),Color(BRANCO,op))
	if espaco>.002:
		imagem("orbita",Vector2(640.+36.*sin(.27*t),342.+43.*espaco),Vector2(1408,831),Color(BRANCO,espaco))
		_estrelas(espaco)
	_vento(211.,VIOLETA,.21,2.73)
	draw_rect(TELA,Color(CARVAO,.19))
	var furia:=d.acertos/float(d.meta())
	var p_olho:=Vector2(955.+32.*cos(1.5*t)+46.*(1.-op),d.y_chefe+67.-68.*(1.-op))
	var energia:=1.-smoothstep(.0,.39,t-d.atingiu)
	var pulso_agora:=maxf(energia,1.-smoothstep(.0,.86,absf(d.proxima-t)))
	var alvo:=_colossal(p_olho+choque(d.atingiu,.52,9.),436.+77.*op+30.*furia+12.*cos(t*2.1),furia,pulso_agora)
	_vento(491.+68.*op,VIOLETA,.29,3.1)
	_ladrilhos(1.-op,d.FLOOR+maxf(0.,altura*.38))
	if d.sky.pending:
		var x:float=d.sky.pad_world-d.world_px
		var y:float=d.FLOOR
		sombra(Vector2(x,y),177.,.86)
		luz(Vector2(x,y-55.),159.,CELESTE,.54,.32)
		faixa("molas",Rect2(x-129.,y-96.,258.,106.),FRAMES[0])
		for i in 3:
			var f:=fposmod(t+i*.333,1.)
			var p:=Vector2(x,y-98.-108.*f)
			draw_polyline(PackedVector2Array([p+Vector2(-24,15),p,p+Vector2(24,15)]),Color(CELESTE,1.-f),5.,true)
	elif d.atraso<=0.:
		var x:=d.alvo_x()
		if x<1220.:
			var y:=d.proj(d.altura_alvo)-52.
			var p:=Vector2(x,clampf(y,122.,601.))
			var tempo:=d.proxima-t
			for j in (2 if d.duplo_ceu else 1):
				var perigo:=d.perigo if j==0 else 2.*d.altura_alvo-d.perigo
				var q:=Vector2(x,d.proj(perigo)-52.)
				if q.y<68. or q.y>651.:continue
				if d.ataque==1:
					if tempo>.05 and tempo<.94:
						draw_line(Vector2(0,q.y),Vector2(1071,q.y),Color("ff3b81",.51),3.,true)
						_risco(alvo,q,RUBRO,.78,1.5)
					elif tempo<=.05 and tempo>-.148:_risco(Vector2(-5,q.y),Vector2(1197,q.y),RUBRO,.97,13.)
				luz(q,94.,RUBRO,.9)
				_parte_abissal(4,q,77.,.24*sin(t*5.))
			for j in 7:luz(p+Vector2(23.*j,10.*sin(7.*t+j*.47)),30.-j*2.,CELESTE,.8-j*.113)
			if absf(y-p.y)>.1:
				var dir:=signf(y-p.y)
				draw_polyline(PackedVector2Array([p+Vector2(-16,23.*dir),p+Vector2(0,39.*dir),p+Vector2(16,23.*dir)]),DOURADO,4.,true)
			else:draw_arc(p,55.+5.*cos(t*4.),t*3.,t*3.+1.75*PI,36,CELESTE,2.5,true)
			_pluma(p,74.+7.*cos(t*7.))
	_correr()
	_contra_ataque(alvo)
	_clarear(d.desde,.6,.24,CELESTE)

func _moldura(r:Rect2,cor:Color,borda:=DOURADO)->void:
	var a:=r.position
	var b:=r.end
	var k:=minf(r.size.y*.24,15.)
	var pla:=PackedVector2Array([a+Vector2(k,0),Vector2(b.x-k,a.y),Vector2(b.x,a.y+k),b-Vector2(0,k),b-Vector2(k,0),Vector2(a.x+k,b.y),Vector2(a.x,b.y-k),a+Vector2(0,k),a+Vector2(k,0)])
	draw_colored_polygon(pla,cor)
	draw_polyline(pla,Color("100b23"),6.,true)
	draw_polyline(pla,borda,2.,true)

func _rotulo(txt:String,p:Vector2,tam:int,tom:=BRANCO)->void:
	var v:=p-Vector2(fonte_jogo.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,tam).x*.5,-tam*.33)
	draw_string_outline(fonte_jogo,v,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,tam,5,Color("0b061d"))
	draw_string(fonte_jogo,v,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,tam,tom)

func _painel_duelo()->void:
	var fundo:=Color("1d102dea")
	var turquesa:=Color("80ffdb")
	var marfim:=Color("fff2c9")
	_moldura(Rect2(339,15,602,75),fundo)
	_rotulo(("O COLOSSO" if d.fase==3 else "O VULTO")+"   •   "+d.TITULOS[d.fase],Vector2(642,39),23,marfim)
	_parte_abissal(4,Vector2(340,53),68.)
	var n:=d.meta()
	var dx:=526./n
	for j in n:
		var r:=Rect2(389+j*dx,61,dx-5,13)
		var aceso:=j<n-d.acertos+int(d.devolveu>d.atingiu)
		draw_rect(r,Color("f42e58") if aceso else Color("4e3859"))
		draw_rect(Rect2(r.position,r.size*Vector2(1.,.31)),Color("ff967e") if aceso else Color("655176"))
	_moldura(Rect2(21,27,235,55),fundo,turquesa)
	for i in d.vida_max:
		var p:=Vector2(138.+(i-(d.vida_max-1.)*.5)*minf(42.,204./d.vida_max),54)
		var c:=Color("b6f36c") if i<d.vida else Color("503459")
		draw_circle(p+Vector2(-5.8,-4),7.,c)
		draw_circle(p+Vector2(5.8,-4),7.,c)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-12,-1),p+Vector2(12,-1),p+Vector2(0,13)]),c)
		if i<d.vida:draw_circle(p+Vector2(-7,-6),2.6,marfim)
	_moldura(Rect2(1185,23,66,59),fundo)
	for x in [1206,1222]:draw_rect(Rect2(x,40,8,25),marfim)
	var pista:=d.fase<3
	if not pista:
		_moldura(Rect2(24,96,203,46),fundo,turquesa)
		faixa("molas",Rect2(35,96,29,46),FRAMES[1])
		_rotulo("× %d   •   %d m" % [d.sky.charges,roundi(d.sky.altitude/30.)],Vector2(140,119),22,turquesa)
	var dica:String
	var pronto:=false
	if d.atraso>0.:dica="DEFESA QUEBRADA!"
	elif pista:
		if t<d.ate:dica=d.dica.to_upper()
		elif t-d.desde<1.13:dica="DESVIE PARA REBATER"
		elif d.invertido and d.tempo>1.13:dica="CUIDADO COM A FINTA"
		else:dica=d.AVISO[d.aparencia()]
		pronto=d.tempo<=d.limiar()
	elif d.sky.pending:
		pronto=d.ate_mola()>.29 and d.ate_mola()<.75
		dica="TOQUE CURTO AGORA!" if pronto else (d.dica.to_upper() if t<d.ate else "PULE E CAIA NA MOLA")
	else:dica=d.dica.to_upper() if t<d.ate else "TOQUE PARA SUBIR   •   ALCANCE AS PENAS"
	var largura:=maxf(329.,fonte_jogo.get_string_size(dica,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x+93.)
	_moldura(Rect2(640.-largura*.5,636,largura,58),Color("105347f6") if pronto else fundo,turquesa if pronto else DOURADO)
	_rotulo(dica,Vector2(640,662),26,turquesa if pronto else marfim)
	if pista and d.atraso<=0.:
		draw_rect(Rect2(657.-largura*.5,685,(largura-34.)*(1.-clampf(d.tempo/d.duracao,0.,1.)),4),turquesa if pronto else DOURADO)
	if pausado or d.fim==d.PERDEU:
		draw_rect(TELA,Color(CARVAO,.79))
		_moldura(Rect2(328,185,624,368),fundo)
		_rotulo("PAUSA" if pausado else "A HORDA CAIU",Vector2(640,267),49,marfim)
		_moldura(VOLTAR,Color("105347"),turquesa)
		_moldura(SAIR,Color("381e43"))
		_rotulo("CONTINUAR" if pausado else "REPETIR ESTA ETAPA",VOLTAR.get_center(),34)
		_rotulo("SAIR DA LUTA",SAIR.get_center(),30,marfim)

func _draw()->void:
	draw_rect(area,CARVAO)
	if jogando():
		camera(CENTRO,1.013,choque(d.ferida,.38,5.))
		if parte==Parte.AR:_no_ceu()
		else:_luta_terra()
		volta()
		draw_texture_rect(bordas,TELA,false,Color("08051b",.73))
		_painel_duelo()
	else:_cinema()
	assert(pilha.is_empty())
	if area.position.x<0.:
		draw_rect(Rect2(area.position,Vector2(-area.position.x,area.size.y)),CARVAO)
		draw_rect(Rect2(Vector2(1280,area.position.y),Vector2(-area.position.x,area.size.y)),CARVAO)
	if area.position.y<0.:
		draw_rect(Rect2(0,area.position.y,1280,-area.position.y),CARVAO)
		draw_rect(Rect2(0,720,1280,-area.position.y),CARVAO)
