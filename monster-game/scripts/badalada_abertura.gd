extends "res://scripts/estacao_final.gd"
## Dois curtos e um longo • Cidade em Caos, abertura da fase 4.
## Cada corte usa o tempo absoluto. A revisão em F6 e a campanha
## compartilham animação, som, personagens e regras de legendagem.
const HORIZONTE=preload("res://scripts/sinal_arte.gd")
const SOM_TORRE:="res://assets/audio/avenida/dois-curtos.bin"
const TOTAL:=164.
const RUBI:=Color("ff324c")
const VIOLETA:=Color("d785ff")
const COBRE:=Color("ff9148")
const FALAS_TORRE:=[
	[.66,2.91,"VIGIA","O pátio tá logo ali! Pulem!"],
	[4.73,6.32,"ZUMBI","Ele parou?"],
	[6.54,8.93,"ESQUELETO","Se ele perguntar, a gente morreu."],
	[9.56,12.02,"VOZ DO VIGIA","Não pulem. A passarela é segura."],
	[12.30,14.50,"VIGIA","Mas eu desliguei o rádio."],
	[14.96,16.80,"ALTO-FALANTE","A passarela é se… se…"],
	[17.38,19.62,"ZUMBI","Olha! Ele entrou no fio!"],
	[20.02,23.67,"ZUMBI","Cada antena que a gente ligava\ndeixava o Vulto maior!"],
	[23.91,26.70,"ESQUELETO","A gente viu a Lia na torre lá da praça!"],
	[26.86,29.32,"ESQUELETO","Pra que ligar tanta antena?"],
	[29.53,32.39,"VIGIA","Pra rastrear quem usou a voz dela."],
	[32.63,35.97,"VIGIA","As três apontaram pro mesmo lugar."],
	[36.23,39.07,"VIGIA","Aqui! Essa fita me fez caçar vocês!"],
	[39.34,42.22,"ZUMBI","Pera… ele queria que a gente ligasse a rede?"],
	[42.76,46.09,"VULTO","Eu precisava de força.\nVocês só precisavam de um susto."],
	[47.12,48.97,"VULTO","Carrilhoneiro…"],
	[49.56,51.22,"VULTO","Prenda o badalo."],
	[51.53,54.21,"VULTO","Se o sino tocar, eles entram."],
	[54.54,56.40,"LIA","Não! Solta a corda!"],
	[56.73,59.34,"LIA","Eles não vão alcançar a janela…"],
	[59.94,61.67,"LIA","A engrenagem!"],
	[64.27,66.44,"VIGIA","A peça que ela me deu…"],
	[67.92,70.22,"VIGIA","Dois curtos e um longo."],
	[70.43,73.64,"VIGIA","Na feira, ela me chamava assim com o apito."],
	[74.01,75.58,"ESQUELETO","Bate de volta."],
	[76.22,79.45,"ESQUELETO","Era só o que eu queria ouvir\ndo outro lado da tampa."],
	[82.47,83.87,"LIA","Pai?"],
	[84.23,86.14,"LIA","Você me ouviu!"],
	[86.66,88.66,"VIGIA","Espera… ela tá batendo de novo."],
	[88.87,91.63,"VIGIA","É código Morse! Eu ensinei pra ela."],
	[91.91,94.17,"ESQUELETO","O que ela tá dizendo?"],
	[95.88,98.30,"VIGIA","A Lia avisou que o badalo tá preso!"],
	[98.63,101.69,"ZUMBI","E se a gente saltar da ponte da praça?"],
	[102.07,105.87,"VIGIA","A única ponte pra ilha caiu no apagão.\nNem vocês pulam tão longe."],
	[106.22,109.70,"VIGIA","Tentei ir de barco.\nA correnteza me jogou nas pedras."],
	[110.04,113.28,"VIGIA","E o túnel sob o canal\nsó abre por dentro da torre."],
	[113.64,116.13,"ZUMBI","Lembra do que a Lia disse na estação?"],
	[116.5,121.18,"LIA","Quando o sino toca, a torre se aproxima\nde tudo que não tem vida."],
	[121.45,124.04,"ZUMBI","Foi assim que ela me jogou o apito!"],
	[124.32,126.58,"VIGIA","E me passou a engrenagem."],
	[126.85,129.32,"ZUMBI","Quando o eco acaba, a janela se afasta."],
	[129.59,132.93,"ESQUELETO","Então, na próxima badalada,\na gente pula pra dentro!"],
	[133.2,136.69,"VIGIA","Pra mim, a torre continua longe.\nEu ainda tô vivo."],
	[136.99,140.3,"VIGIA","Desçam com a Lia e abram o túnel.\nEu espero vocês aqui."],
	[140.63,143.69,"ZUMBI","Mas como a gente toca o sino\ncom o badalo preso?"],
	[144.0,147.87,"VIGIA","O martelo que marca as horas\nbate no sino por fora."],
	[148.11,151.29,"VIGIA","Cortaram os fios do rádio.\nA linha do relógio tá inteira."],
	[151.54,154.87,"VIGIA","Achem os dois fusíveis.\nEu ligo o motor."],
	[155.09,156.5,"ESQUELETO","E o grandão?"],
	[156.7,158.39,"VIGIA","Vocês distraem ele."],
	[158.63,160.34,"ESQUELETO","Devia ter ficado quieto."],
]
const SINAIS:=[61.93,62.34,62.77,66.47,66.88,67.31,79.84,80.25,80.68,81.80,82.21,82.62]
const NOVOS:=["patio","torre","guarda","vigia","dupla","lia","circuito","janela","campanario","relogio","fecho","gravador","canal","naufragio"]
const ANTERIORES:=[
	"cena-atores","cena-vigia","cena-ponte","cena-toque","hero","ossos","reacao","encontro","lembrancas",
	"zumbi","esqueleto","zumbi_parado","esqueleto_parado","sinal-silhuetas","sinal-torres","sinal-telhados","sinal-obras","sinal-assombro",
	"sinal-pecas","evolucao-rasgo","evolucao-abismo","sinal-pisos","sinal-susto",
	"cena-eco","apito","memoria"
]
func begin(g,part:int) -> void:
	clip=part
	t=0.
	area=g.full_rect()
	montar()
	if not g.sound.clips.has("dois_curtos"):g.sound.clips["dois_curtos"]=trilha()

func montar() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	show_behind_parent=true
	for id in NOVOS:sprites["badalada-"+id]=ARTE.picture("badalada-"+id)
	for id in ANTERIORES:sprites[id]=ARTE.picture(id)
	sprites["vapor-da-arrancada"] = preload("res://scripts/cemetery_scenery.gd").new().landscape("historia/abertura-cidade/vapor-da-arrancada")
	_tipografia()
	_montar_aviso()

func trilha() -> AudioStreamOggVorbis:
	return AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(SOM_TORRE))

func duracao() -> float:
	return TOTAL

func music(sound) -> void:
	sound.set_music("dois_curtos")
	musica=sound.music
	relogio_audio=true

func _draw() -> void:
	if sprites.is_empty():return
	draw_rect(area,TINTA)
	frase=[]
	for linha in FALAS_TORRE:
		if t>=linha[0] and t<linha[1]:
			frase=linha
			break
	if t<4.60:_fuga()
	elif t<17.08:_ponte_falsa()
	elif t<42.45:_fio()
	elif t<54.38:_ordem()
	elif t<67.91:_chamado()
	elif t<86.4:_resposta()
	elif t<98.4:_recado()
	elif t<101.9:_planos_da_torre(12.)
	elif t<109.9:_canal()
	else:_planos_da_torre(20.)
	assert(pilha.is_empty())
	draw_texture_rect(bordas,TELA,false,Color("01071a",.76))
	if not frase.is_empty():
		draw_texture_rect(vinheta,Rect2(0,448,1280,253),false)
		_legendas()
	draw_rect(Rect2(0,0,1280,37),TINTA)
	draw_rect(Rect2(0,683,1280,37),TINTA)
	for x in [area.position.x,1280.0]:
		if area.position.x<0:draw_rect(Rect2(x,area.position.y,-area.position.x,area.size.y),TINTA)
	for y in [area.position.y,720.0]:
		if area.position.y<0:draw_rect(Rect2(0,y,1280,-area.position.y),TINTA)
	var fade:=1.-pulso(0.,.39,TOTAL-.69,TOTAL,t)
	if fade>.001:draw_rect(TELA,Color(TINTA,fade))

func _foto(id:String,parte:int,foco:Vector2,k:float,rot:=0.,abalo:=Vector2.ZERO,cor:=BRANCO) -> void:
	var sz:Vector2=sprites[id].get_size()
	var m:=(Vector2(647.,330.)+Vector2(380.,689.)*absf(rot)+abalo.abs())/k
	camera(foco.clamp(m,Vector2(1280,640)-m),k,abalo,rot)
	faixa(id,Rect2(0,0,1280,640),Rect2(4,parte*sz.y*.5+7,sz.x-8,sz.y*.5-14),cor)

func _fundo(id:String,foco:Vector2,k:float,ang:=0.,abalo:=Vector2.ZERO,tom:=BRANCO) -> void:
	var m:=(Vector2(645.,328.)+Vector2(380.,689.)*absf(ang)+abalo.abs())/k
	camera(foco.clamp(m,SIZE-m),k,abalo,ang)
	imagem(id,CENTRO,SIZE,tom)

func _fig(id:String,src:Rect2,p:Vector2,h:float,ancora:=Vector2(.5,1.),giro:=0.,cor:=BRANCO) -> void:
	var s:=src.size*(h/src.size.y)
	em(p,1.,giro)
	faixa(id,Rect2(-s*ancora,s),src,cor)
	volta()

func _pulso_metal(p:Vector2,hora:float,cor:Color,vit:=1.,esc:=1.) -> void:
	var u:=(t-hora)/vit
	if u<0. or u>1.:return
	var v:=(1.-u)*(1.-u)
	luz(p,232.*esc,cor,.58*v)
	centelha(p,esc*(16.+91.*v),v,cor,u*3.6)
	for j in 2:
		var r:=esc*(12.+u*(174.-41*j))
		draw_arc(p,r,0.,TAU,80,Color(cor,.67*v),1.52+2*v,true)
		luz(p,r,cor,.29*v)
	for j in 19:
		var d:=Vector2.from_angle(j*2.398)
		var pos:=p+d*(26.+(1.-v)*(41+j%9*11))*esc
		draw_line(pos,pos+d*17.*esc*v,Color(cor,v),.8+j%3*.79,true)

func _arco(a:Vector2,b:Vector2,cor:Color,amp:float,ramo:=0.) -> void:
	if amp<=.001:return
	var n:=maxi(5,ceili(a.distance_to(b)/16.))
	var pol:=PackedVector2Array()
	var orto:=(b-a).orthogonal().normalized()
	for j in n+1:
		var q:=a.lerp(b,float(j)/n)
		if j!=0 and j!=n:q+=orto*(sin(j*41.4+ramo+floorf(t*19.))*9.7+cos(j*9.85+ramo+floorf(t*27.))*7.3)
		pol.push_back(q)
	for j in 3:draw_polyline(pol,Color(BRANCO if j==2 else cor,amp*[.16,.48,.90][j]),[14.,5.,1.65][j],true)

func _vulto(i:int,f:int,p:Vector2,h:float,giro:float,op:=1.) -> void:
	var id:String=["sinal-assombro","evolucao-rasgo","evolucao-abismo"][i]
	var uv:Rect2=HORIZONTE.ARTE_VULTO[i][f]
	var c:=p-Vector2(0,h*.5)
	luz(c,h*.96,Color("9c1c75"),op*.59)
	for j in 25:
		var u:=fposmod(.71*j+t*(.5+j%5*.185),1.)
		var q:=c+h*Vector2(-.22-u*.86,.28*cos(j*1.64+u*2.7)-.072*u)
		draw_line(q,q-Vector2(5.+u*23.,-3.*sin(j*7.55)),Color(RUBI,op*.65*(1.-u)),1.89,true)
	_fig(id,uv,p,h,Vector2(.5,1.),giro,Color(BRANCO,op))


func _fuga() -> void:
	if t<2.88:
		var dive:=smoothstep(1.79,2.64,t)
		var av:=smoothstep(1.61,2.87,t)
		camera(CENTRO,1.057+.067*av,choque(2.57,.34,17),-.023*av)
		imagem("sinal-torres",Vector2(684.-t*38.,352.),Vector2(1536,864))
		for j in 4:
			_fig("sinal-silhuetas",HORIZONTE.PERFIL[3],Vector2(j*600.-t*148.,678),302.,Vector2(.5,1.),0.,Color("77668c"))
		for j in 7:
			var onda:=PackedVector2Array()
			for i in 24:
				var u:=i/23.
				var frente:=Vector2(243.+dive*146.+53.*t,182.+137.*dive+22.*cos(t*5.7))
				onda.append(frente+Vector2(-369.*u,21.*(j-3)+sin(j*2.53+12.4*u+t*7.)*(38.*u+17.)+u*dive*47.))
			draw_polyline(onda,Color("35102f",.91),5.7,true)
			draw_polyline(onda,Color("e33071",.44),1.57,true)
		_vulto(2,5 if dive>.63 else (4 if dive>.18 else [0,1,2,1][floori(t*5.)%4]),Vector2(280.+dive*146.+53.*t,382.+139.*dive+20.*cos(t*5.7)),327.+61.*dive,.147*dive-.049*cos(t*3.))
		var fim:=2510.-t*801.
		for j in 4:
			var viga:=Vector2(fim-(j+1)*800.,551.)
			faixa("sinal-pisos",Rect2(viga,Vector2(800,81)),HORIZONTE.DECK[2])
			draw_rect(Rect2(viga+Vector2(0,77),Vector2(800,188)),Color("090c21"))
		draw_rect(Rect2(fim-17,550,18,171),Color("594052"))
		luz(Vector2(fim-9,574),59.,COBRE,.76)
		for i in range(4,-1,-1):
			var jmp:=clampf((t-1.956-.077*i)/.96,0.,1.)
			var p:=Vector2(721.-89.*i+535.*av+78.*jmp,545.-sin(jmp*PI)*263.+64.*jmp)
			if jmp>0.:
				_corpo("atores",4 if i==1 else 1,Vector2(p.x,546),203. if i==1 else 184.,546-p.y,-.25+jmp*.64,false,.5,Color("f0f4ff") if i<2 else Color("b6b9de"))
			else:_anda_horda(i==1,p,(210. if i==1 else 182.)-4.*i,true,t*532.+28.*i)
		if dive>.6:_arco(Vector2(742,500),Vector2(fim,538),RUBI,pulso(2.39,2.56,2.65,2.84,t))
		volta()
		_clarear(2.57,.58,.073,Color("fa9ddd"))
	else:
		var s:=t-2.88
		_fundo("badalada-patio",Vector2(533.-67.*s,351),1.36-.16*s,0.,choque(3.18,.43,6))
		pingos(526,144)
		for i in range(4,-1,-1):
			var u:=s-.078*i
			if u<-.12:continue
			var a:=clampf(u/.34,0.,1.)
			var x:=182.+496.*(1.-exp(-2.96*u))-96.*i
			var y:=552.+i*8.
			if i<2 and u>.73:
				_corpo("atores",7 if i==1 else 3,Vector2(x,y),194. if i==1 else 161.,0.,sin(6.*u)*.018)
			elif u<.34:
				_corpo("atores",4 if i==1 else 1,Vector2(x,y),208. if i==1 else 172.,(1.-a*a)*353.,.18-.23*a)
			else:_anda_horda(i==1,Vector2(x,y),185. if i==1 else 163.,u<.84,u*395.)
			_pouso(Vector2(x,y),3.22+.078*i,.93)
		_corpo("vigia",5 if s<.8 else 4,Vector2(920.,555.),256.+sin(t*4.)*2,0.,0.,true)
		volta()
	chuva(143,1.43,.36,.33,1.3)
	_clarear(2.89,.81,.067,GELO)

func _ponte_falsa() -> void:
	if t<9.13:
		var u:=smoothstep(4.61,6.37,t)
		var q:=smoothstep(6.33,7.36,t)
		_foto("badalada-dupla",0,Vector2(517.+302.*q,313.),1.105+.071*u+.237*q,-.011+.023*q)
		luz(Vector2(779,293),80.,GELO,.08+.071*cos(t*4.1))
		# Lâmpadas no telhado piscaram com a interrupção do sinal.
		var vento:=pulso(6.19,6.27,6.31,6.59,t)+pulso(8.65,8.72,8.76,9.10,t)
		luz(Vector2(641.,195.),387.,DOURADO,.13+.31*vento)
		volta()
		_clarear(4.63,.31,.089,AZUL)
	elif t<12.15 or t>=14.72:
		var s:=t-(9.13 if t<12.15 else 14.72)
		var outra:=t>=14.72
		var v:=smoothstep(0.,2.6,s)
		var potencia:=.33+.15*cos(22.*s)+.13*sin(13.*s)
		var cor:=RUBI if outra else COBRE
		_foto("badalada-circuito",0,Vector2(620.,262.),(1.46+.56*v) if outra else (1.075+.22*v),-.018+v*.024,choque(16.64,.43,15))
		var p:=Vector2(655,240)
		for i in 3:
			var ciclo:=fposmod(2.5*s+i/3.,1.)
			agua(p,21.+365.*ciclo,Color(cor,.45*(1.-ciclo)),1.24)
		luz(p,374.,cor,potencia)
		luz(p,88.,cor,potencia)
		if outra:
			for j in 4:
				var v2:=smoothstep(15.8+j*.07,16.98,t)
				_arco(p,p+Vector2.from_angle(j*1.82+t*.27)*447.*v2,VIOLETA,v2,j)
		volta()
		if outra:_clarear(16.64,.61,.08,VIOLETA)
		_chuvisco(.76 if outra else .23)
	else:
		var u:=smoothstep(12.15,14.72,t)
		_foto("badalada-vigia",0,Vector2(722.+181.*u,297.),1.082+.313*u,.012-.015*u,choque(12.16,.29,6))
		luz(Vector2(582,425),76.,RUBI,.62*(1.-smoothstep(12.16,12.37,t)))
		volta()
	chuva(121,1.12,.21,.26)

func _retratos(modo:int,prog:float) -> void:
	_fundo("badalada-patio",Vector2(705.+74.*sin(t*.54),281),1.41+.15*prog,0.,Vector2.ZERO,Color("828499"))
	volta()
	luz(Vector2(625,393),548.,Color("051333"),.71)
	match modo:
		0:
			_ator("hero",2 if t<18.94 else 0,384.+prog*54.,515.,686.,-.03)
			_ator("ossos",2 if t<18.13 else 0,865.-prog*21.,578.,697.,.045)
		1:
			_ator("ossos",0 if t<30.21 else (2 if t<31.74 else 3),494.,580.+21.*prog,709.,-.034)
			_ator("encontro",4 if t<30.23 else 5,1041.-64.*prog,525.,714.)
		2:_ator("encontro",6,734.-107.*prog,607.+49.*prog,714.+21.*prog,.028-.027*prog)
		3:_ator("ossos",2 if t<74.79 else 0,551.+67.*prog,602.+52.*prog,714.+27.*prog,.037-.075*prog)
		4:
			_ator("hero",2 if t<87.35 else 0,537.,567.,683.,.04)
			_ator("ossos",3 if t<87.44 else 0,993.,494.,686.,.027)
		5:_ator("reacao",3,722.+38.*prog,606.,705.,-.032,true)
		_:
			_ator("hero",2 if t<135.52 else 3,321.,484.,694.,-.02)
			_ator("ossos",2 if t<135.60 else 0,762.-prog*20.,543.,695.,.021)
	chuva(115,1.04,.163,.25)
	luz(Vector2(75,345),400.,AZUL,.22)


func _sinal_fio(a:Vector2,b:Vector2,c:Vector2,d:float) -> void:
	var p:=a.bezier_interpolate(b,b,c,d)
	for j in 14:
		var u:=maxf(0.,d-.014*j)
		var q:=a.bezier_interpolate(b,b,c,u)
		luz(q,107.-5.*j,Color("da187b"),.51*(1.-j/14.))
		if j%3==0 and d>.03:_arco(p,q,RUBI,.65-j*.035,j)
	centelha(p,65.,.87,VIOLETA,t*3.81)

func _fio() -> void:
	if t<18.11:_retratos(0,t-17.08)
	elif t<19.99:
		var v:=smoothstep(18.1,19.64,t)
		_fundo("badalada-patio",Vector2(459.+76.*v,302.+119.*v),1.09+.32*v,.044*(1.-v),choque(19.47,.45,13))
		var q:=Vector2(218,171)
		var p:=Vector2(734.-516.*v,219.-48.*v+51.*sin(PI*v))
		_vulto(2,4,p+Vector2(0.,166.*(1.-v)),361.-345.*v,-.35-1.23*v,1.-smoothstep(.86,.95,v))
		_arco(q,p,RUBI,1.-v)
		# Fragmentos do véu percorrem arcos diferentes até o mesmo isolador.
		for j in 56:
			var w:=clampf((t-18.15-fposmod(j*.27,.54))/.98,0.,1.)
			var nv:=Vector2(784.+cos(j*1.41)*143.,204.+sin(j*.76)*119.)
			var dir:=Vector2(0.,72.*sin(w*PI)*sin(j*2.42+6.*t))
			var z:=nv.lerp(q,w)+dir
			var a:=sin(w*PI)
			if a>.001:
				luz(z,18.,RUBI,.65*a)
				draw_line(z,z+Vector2(33.,sin(j*.52)*7.)*a,Color(VIOLETA,a),2.22,true)
		_pulso_metal(q,19.27,VIOLETA,.68,1.8)
		_sinal_fio(q,Vector2(77,441),Vector2(194,598),smoothstep(19.28,19.94,t))
		volta()
		chuva(181)
		_clarear(19.43,.48,.079,VIOLETA)
	elif t<23.81:
		# As três formas do perseguidor. A quarta antena da fase anterior é opcional.
		var e:=mini(2,floori((t-19.99)/1.27))
		var s:=t-19.99-e*1.27
		var cor:Color=[GELO,COBRE,Color("ee51a2")][e]
		var u:=smoothstep(0.,1.27,s)
		camera(Vector2(696.-150.*u,327.),1.167+.24*u,choque(19.99+e*1.27,.49,8),.031-.035*u)
		imagem("sinal-"+str(HORIZONTE.FUNDOS[e]),CENTRO,SIZE,Color("acbddc"))
		var x:=927.-153.*s
		_fig("sinal-pecas",HORIZONTE.PECAS[0],Vector2(x,612.),356.)
		var p:=Vector2(x,323.)
		luz(p,220.,GELO,.37+.41*u)
		_vulto(e,[0,1,2,1][floori(t*6.)%4],Vector2(402.+51.*s,451.-u*38),196.+e*48.+u*62.,-.12+.03*sin(6.*t))
		_arco(p,Vector2(464.,249.),cor,.93*pulso(.13,.34,.78,1.23,s))
		_pulso_metal(p,20.22+e*1.27,GELO,.75)
		volta()
		chuva(127,1.4,.37)
		_chuvisco(.41)
		_clarear(19.99+e*1.27,.57,.084,cor)
	elif t<26.77:
		_distancia(false,23.81,26.77)
		_clarear(23.81,.38,.142,GELO)
	elif t<29.43:
		var u:=smoothstep(26.77,29.43,t)
		_fundo("badalada-patio",Vector2(485,310),1.43+.17*u,0.,Vector2.ZERO,Color("8696b4"))
		volta()
		_ator("ossos",2 if t<27.91 else 0,485.+u*42,610.,698.,-.058+.064*u)
		chuva(117,1.12,.23,.22)
	elif t<32.5:
		_retratos(2,smoothstep(29.43,32.5,t))
		_clarear(29.43,.17,.16,GELO)
	elif t<36.1:_triangular()
	elif t<39.2:_fita()
	else:
		var u:=smoothstep(39.2,42.43,t)
		_fundo("badalada-patio",Vector2(492.+147.*u,312.),1.42+.27*u,0.,Vector2.ZERO,Color("957d9e"))
		volta()
		_ator("hero",0 if t<40.98 else 2,543.+u*55,572.+u*53.,710.,-.05)
		_ator("ossos",0 if t<41.2 else 2,1007.+u*54.,527.,720.,.045)
		luz(Vector2(639,124),760.,RUBI,.61*smoothstep(41.16,42.45,t))
		chuva(163,1.27,.18,.27)
		_chuvisco(.7*smoothstep(41.45,42.44,t))

# Três medições de direção sobre os próprios telhados da cidade.
func _triangular() -> void:
	var u:=smoothstep(32.5,35.16,t)
	var zoom:=smoothstep(35.27,36.36,t)
	camera(Vector2(655.,330.-77.*zoom),1.05+.16*u+zoom*.95,choque(35.29,.18,5))
	imagem("sinal-torres",Vector2(647.,323.),Vector2(1437.,810.),Color("637cad"))
	for i in 4:
		_fig("sinal-silhuetas",HORIZONTE.PERFIL[i],Vector2(120.+359.*i,561.+(i%2)*72.),240.,Vector2(.5,1.),0.,Color("62597b"))
	var alvo:=Vector2(644.,234.)
	_fig("sinal-silhuetas",HORIZONTE.PERFIL[3],Vector2(644,360),206.,Vector2(.5,1.),0.,Color("deceff"))
	bruma(367.,27.,.28)
	for i in 3:
		var p:Vector2=[Vector2(206,327),Vector2(1082,307),Vector2(506,459)][i]
		var h:float=[129.,131.,185.][i]
		var c:Color=[GELO,DOURADO,Color("c8b0ff")][i]
		var s:=t-32.67-i*.65
		var pul:=smoothstep(0.,.21,s)
		var ponto:=p+Vector2(0.,h*.181)
		_fig("sinal-pecas",HORIZONTE.PECAS[0],p,h,Vector2(.5,0.),0.,Color("555277").lerp(BRANCO,pul))
		var direcao:=(alvo-ponto).angle()
		var comprimento:=ponto.distance_to(alvo)*smoothstep(.02,.74,s)
		var linha:=ponto+Vector2.from_angle(direcao+.59*(1.-smoothstep(.03,.71,s)))*comprimento
		if s<=0.:continue
		luz(ponto,71.,c,.84*pul)
		_pulso_metal(ponto,32.67+i*.65,c,.66,.49)
		if comprimento<1.:continue
		draw_line(ponto,linha,Color(c,.18),10.,true)
		draw_line(ponto,linha,Color(c,.92),2.3,true)
		for j in 3:
			var q:=ponto.lerp(linha,fposmod(s*.79+j/3.,1.))
			luz(q,18.,c,.55)
			draw_circle(q,2.,BRANCO)
		centelha(linha,11.,pul,c,t)
	var cruza:=smoothstep(34.57,34.96,t)
	luz(alvo,216.,COBRE,.57*cruza)
	if cruza>0.:
		for j in 2:
			var raio:=36.+52.*(1.-cruza)+j*9.
			draw_arc(alvo,raio,t*4+j*PI,t*4+j*PI+4.6,60,Color(OURO,cruza),2.,true)
	centelha(alvo,37.,cruza,DOURADO,t)
	_pulso_metal(alvo,35.25,DOURADO,.89,.78)
	volta()
	chuva(139,.8,.14,.17)
	_clarear(32.5,.44,.14,GELO)
	_clarear(36.04,.65,.087,DOURADO)

func _bobina(p:Vector2,r:float,rot:float) -> void:
	var vertices:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in 90:
		var a:=Vector2.from_angle(i*TAU/90.)
		vertices.append(p+a*r)
		uv.append((p+a.rotated(-rot)*r)/SIZE)
	draw_polygon(vertices,PackedColorArray([BRANCO]),uv,sprites["badalada-gravador"])
	luz(p,50.,COBRE,.22)
	centelha(p+Vector2.from_angle(rot)*16,10.,.64,COBRE,-rot)

func _fita() -> void:
	var s:=t-36.1
	var u:=smoothstep(0.,2.63,s)
	_fundo("badalada-gravador",Vector2(653.-9.*u,269.+46.*u),1.145+.209*u,.018-.038*u,choque(38.77,.34,8))
	var a:=s*3.52-2.4*maxf(0.,s-2.43)
	_bobina(Vector2(418.4,222.3),208.2,a)
	_bobina(Vector2(862.3,222.3),208.6,a*1.028)
	for x in [183.,273.,1003.,1098.]:
		var p:=Vector2(x,551.)
		luz(p,88.,COBRE,.54+.26*sin(18.*s+.08*x),1.37)
	var fita:=Vector2(641,446)
	luz(fita,149.,RUBI,.27+.24*cos(35.*s))
	for j in 40:
		var altura:=2.+absf(22.*sin(t*6.8+j*.23)*sin(t*24.+j*.66))
		var p:=fita+Vector2((j-19.5)*3.1,0.)
		draw_line(p-Vector2(0,altura*.6),p+Vector2(0,altura*.6),Color("ff8792"),1.55,true)
	var mudanca:=smoothstep(37.95,39.18,t)
	_arco(Vector2(0,418),Vector2(126,372),VIOLETA,.62*mudanca)
	for x in [418.,862.]:
		luz(Vector2(x,222.),201.,RUBI,.59*mudanca)
		centelha(Vector2(x,222.),47.,mudanca,RUBI,t*.23)
	volta()
	_chuvisco(.26+.49*mudanca)
	_clarear(36.12,.75,.15,COBRE)
	_clarear(38.78,.47,.094,VIOLETA)

const POSES_GUARDA:=[Rect2(32,149,672,562),Rect2(774,7,589,705),Rect2(1423,0,745,713)]
# Cada elo segue a tangente da corrente e oscila após o tranco.
func _ferros(inicio:Vector2,fim:Vector2,hora:float,flacidez:float) -> void:
	var s:=t-hora
	if s<0.:return
	var u:=smoothstep(0.,.38,s)
	var n:=ceili(inicio.distance_to(fim)/21.)
	var ang:=(fim-inicio).angle()
	var amp:=flacidez+69.*sin(s*16.)*exp(-s*3.1)
	for j in range(floori(n*u)+1):
		var z:=float(j)/n
		var p:=inicio.lerp(fim,z)+Vector2(0,sin(PI*z)*amp)
		var r:=ang+atan2(amp*PI*cos(PI*z),inicio.distance_to(fim))
		em(p,1.,r)
		var a:=.19 if j%2 else .54
		agua(Vector2.ZERO,14.,Color("130d1f"),a)
		em(Vector2.ZERO,1.,0.,a)
		draw_arc(Vector2.ZERO,15.,0.,TAU,14,Color("0b0917"),10./sqrt(a),true)
		draw_arc(Vector2.ZERO,15.,0.,TAU,14,Color("805568"),5./sqrt(a),true)
		draw_arc(Vector2.ZERO,15.,-2.9,-.49,11,Color("e5a772"),2./sqrt(a),true)
		volta()
		volta()
	_pulso_metal(fim,hora+.36,COBRE,.58,.74)

func _sentinela(f:int,p:Vector2,h:float,despertar:float) -> void:
	var uv:Rect2=POSES_GUARDA[f]
	var olho:Vector2=[Vector2(448,383),Vector2(1145,161),Vector2(1801,132)][f]
	var motor:Vector2=[Vector2(336,445),Vector2(1113,288),Vector2(1802,265)][f]
	var base:=Vector2(uv.get_center().x,uv.end.y)
	var batida:=maxf(0.,sin(t*6.24))**6.
	var giro:=.014*sin(t*2.64)+.13*(1.-despertar)
	_contato(p,h*.56,.9)
	for reflexo in [true,false]:
		em(p,h/uv.size.y,0.,-.19 if reflexo else 1.)
		_espelhar()
		em(Vector2.ZERO,1.,giro)
		var cor:=Color("4b4666").lerp(BRANCO,despertar)
		faixa("badalada-guarda",Rect2(uv.position-base,uv.size),uv,Color("7293ce",.27) if reflexo else cor)
		if not reflexo:
			luz(motor-base,182.,COBRE,despertar*(.24+.41*batida))
			if f>0:
				_roda(motor-base,77. if f==1 else 93.,t*1.84,Color("de8848",.72))
				luz(motor-base,48.,COBRE,.72)
				for j in 2:
					var coroa:=fposmod(t*2.8+j*.5,1.)
					draw_arc(motor-base,39.+13.*coroa,-coroa*TAU,-coroa*TAU+3.9,38,Color(OURO,.63*(1.-coroa)),2.,true)
			centelha(motor-base,62.,despertar*batida,COBRE,t)
			if f>0:
				for j in [-1.,1.]:
					var q:=olho-base+Vector2(13.*j,-j if f==2 else 4*j)
					luz(q,39.,RUBI,.7)
					centelha(q,14.,.57+.36*batida,RUBI)
		volta()
		volta()

func _po(relogio:float,cor:Color,qtd:=87) -> void:
	for j in qtd:
		var p:=Vector2(fposmod(545.*j+19.*relogio+11.*cos(j+relogio*1.4),1300.),fposmod(191.*j-relogio*(9+j%40),730.))
		var a:=.34+.32*sin(2.*relogio+j*2.62)
		draw_circle(p,.7+.55*(j%4),Color(cor,a),true,-1,true)
		if j%4==0:luz(p,12.,cor,.43*a)

func _ordem() -> void:
	if t<46.43:
		var u:=smoothstep(42.46,46.41,t)
		_fundo("sinal-susto",Vector2(652,273),1.07+u*.86,0.,choque(42.51,.68,17),Color("ecabce"))
		for q in [Vector2(608,273),Vector2(700,273)]:
			luz(q,90.+55.*u,RUBI,.64+.21*sin(t*10.))
			centelha(q,29.+u*20.,.8,RUBI,t*.38)
		volta()
		chuva(145,1.53,.31,.34)
		_chuvisco(.22+smoothstep(45.89,46.41,t))
		for k in 4:
			var s:=t-42.48-k*.061
			if s<0. or s>.79:continue
			_onda_luz(Vector2(640,312),s,RUBI,.79,.52+.14*k)
		_clarear(42.52,.79,.092,RUBI)
		draw_rect(TELA,Color(TINTA,smoothstep(46.08,46.4,t)))
		return
	var f:=0 if t<49.48 else (1 if t<51.51 else 2)
	var u:=smoothstep(46.43,49.47,t)
	var a:=smoothstep(47.38,49.83,t)
	var pos:=Vector2(854.-45.*smoothstep(49.42,51.9,t),584.)
	var z:=smoothstep(51.34,53.34,t)
	var p:=Vector2(641.+143.*u-432.*z,342.+35.*u-136.*z)
	var solavanco:=choque(49.49,.42,9)+choque(51.54,.45,17)+choque(52.31,.43,9)+choque(52.86,.36,9)+choque(53.47,.52,13)
	_fundo("badalada-torre",p,1.08+u*.26+z*.85,0.,solavanco,Color("9cb2de"))
	_corpo("ponte",2 if t<49.4 else 0,Vector2(253.,456.),142.,0.,-.037,false)
	_sentinela(f,pos,(348.+63.*a if f==0 else 521.+26.*z)+3.*cos(t*3.),a)
	var badalo:=Vector2(354.,259.)
	# As duas pontas se fecham no badalo, deixando o bronze de fora livre.
	_ferros(Vector2(695,361),badalo,51.93,23.)
	_ferros(badalo,Vector2(64.,374.),52.48,33.)
	_ferros(badalo+Vector2(2,9),Vector2(39.,403.),53.09,12.)
	if t>52.29:
		var roca:=smoothstep(52.29,52.44,t)
		em(badalo+Vector2(0.,7.),roca,.021)
		draw_rect(Rect2(-26,-6,52,15),Color("291621"))
		draw_rect(Rect2(-25,-4,50,10),Color("ae5a29"))
		draw_rect(Rect2(-25,-3,50,2),DOURADO)
		for x in [-21.,-9.,9.,21.]:
			draw_circle(Vector2(x,1),3.,Color("3d192c"))
			draw_circle(Vector2(x,0),1.7,DOURADO)
		volta()
		_fagulhas(badalo,t-52.29,1.)
		_fagulhas(Vector2(64.,374.),t-52.84,1.)
		_fagulhas(Vector2(39.,403.),t-53.45,1.)
	_po(t,OURO)
	volta()
	_clarear(49.47,.62,.12,COBRE)
	_clarear(51.51,.35,.086,VIOLETA)
	_clarear(53.43,.57,.108,COBRE)
	draw_rect(TELA,Color(TINTA,.84*(1.-smoothstep(46.43,47.2,t))))


func _batidas_de_lia(p:Vector2,indice:int,cor:Color) -> void:
	for j in 3:
		var hora:float=SINAIS[indice+j]
		var longo:=j==2
		var v:=pulso(hora,hora+.026,hora+(.66 if longo else .093),hora+(.98 if longo else .252),t)
		_pulso_metal(p,hora,cor,1.10 if longo else .49,.76 if longo else .47)
		luz(p,148.,cor,v*.78)
		_ressonancia(p,t-hora,cor,longo)
		centelha(p,51.,v,cor,1.5*t)

func _chamado() -> void:
	if t<59.61:
		var u:=smoothstep(54.41,57.44,t)
		var q:=smoothstep(56.33,59.61,t)
		_foto("badalada-lia",0,Vector2(411.-59.*u,319.-63.*q),1.79+.16*u+.19*q,-.012+.028*q,choque(54.38,.56,13.)+choque(55.74,.34,6.))
		luz(Vector2(577,143),174.,COBRE,.25+.14*cos(t*9))
		luz(Vector2(271,214),226,GELO,.16*q)
		_fagulhas(Vector2(731,204),t-54.43,.65)
		_fagulhas(Vector2(685,180),t-55.74,.57)
		_po(t,OURO,51)
		volta()
		_clarear(54.4,.57,.16,COBRE)
	elif t<64.12:
		var u:=smoothstep(59.61,62.55,t)
		_foto("badalada-lia",1,Vector2(590.-109.*u,274.),1.109+.582*u,.017-.025*u)
		_batidas_de_lia(Vector2(501,306),0,GELO)
		centelha(Vector2(510,306),23.,.54+.24*sin(t*5),GELO,1.)
		volta()
		_po(t,GELO,41)
	else:
		var u:=smoothstep(64.12,66.46,t)
		_foto("cena-toque",1,Vector2(640.,317.),1.14+.61*u,.035-.056*u)
		_batidas_de_lia(Vector2(645,307),3,GELO)
		luz(Vector2(648,305),164,OURO,.24+.09*sin(t*6.))
		volta()
		chuva(91,.74,.18,.16)
		_clarear(64.12,.51,.22,GELO)

func _resposta() -> void:
	if t<70.35:
		var u:=smoothstep(67.91,70.35,t)
		_foto("badalada-vigia",1,Vector2(413.-92.*u,296),1.14+.52*u)
		luz(Vector2(273.,266.),47.,GELO,.52*(1.-u))
		volta()
		chuva(92,.91,.17,.19)
	elif t<73.87:
		var u:=smoothstep(70.35,73.92,t)
		_foto("lembrancas",1,Vector2(656.,318.),1.33-.237*u,.013-.019*u)
		for j in 14:
			var p:=Vector2(1167,139)+Vector2.from_angle(TAU*j/14+t*.38)*101.
			luz(p,24,DOURADO,.77+.21*sin(j+t*6))
		centelha(Vector2(576,337),37,sin(PI*u),DOURADO,t)
		volta()
		_estrelas(.62,true)
		_clarear(70.36,.82,.19,Color("ffdaad"))
	elif t<75.91:
		_retratos(3,smoothstep(73.87,75.91,t))
		_clarear(73.9,.48,.15,GELO)
	elif t<79.57:
		var u:=smoothstep(75.91,79.57,t)
		_foto("lembrancas",0,Vector2(655.-154.*u,307.-27.*u),1.155+.4*u,-.026+.06*u,choque(76.75,.23,5.)+choque(77.42,.24,6.))
		luz(Vector2(880,100),394,GELO,.16+.032*sin(t*8.))
		volta()
		_po(t,AZUL)
		draw_rect(TELA,Color(TINTA,.58*smoothstep(79.09,79.56,t)))
	elif t<81.76:
		var u:=smoothstep(79.57,81.76,t)
		_foto("badalada-dupla",1,Vector2(625.+57.*u,314.),1.102+.294*u,.008-.014*u,choque(79.84,.17,3)+choque(80.25,.17,3)+choque(80.68,.34,4))
		_batidas_de_lia(Vector2(703,339),6,DOURADO)
		volta()
		chuva(92,.76,.16,.15)
	else:
		var u:=smoothstep(81.76,85.7,t)
		_foto("badalada-lia",1,Vector2(485.+151.*u,295.-52.*u),1.5+.189*u,-.017+.032*u)
		_batidas_de_lia(Vector2(499,304),9,DOURADO)
		var lagrima:=Vector2(664.+30.*u,255.+19.*u+101.*u*u)
		luz(lagrima,8.,GELO,.43)
		draw_circle(lagrima,3.7,Color("9cdeff",.58))
		draw_circle(lagrima+Vector2(-1,-1),1.9,Color(BRANCO,.79))
		centelha(lagrima,11.,.27+.59*sin(u*PI),AZUL,t)
		luz(Vector2(615,265),365,DOURADO,.17*u)
		volta()
		_po(t,OURO)
		_clarear(81.77,.39,.153,DOURADO)

# Todos os efeitos podem ser reconstituídos em qualquer instante, inclusive em pausa.
const PECAS_SINO:="badalada-relogio"
const UV_MARTELO:=Rect2(113,1,448,722)
const UV_VIDRO:=Rect2(951,0,270,719)
const UV_RODA:=Rect2(1450,0,722,716)

func _roda(p:Vector2,h:float,angulo:float,cor:=BRANCO) -> void:
	_fig(PECAS_SINO,UV_RODA,p,h,Vector2(.5,.489),angulo,cor)

func _fagulhas(p:Vector2,s:float,fator:float) -> void:
	if s<0. or s>1.42:return
	for i in 42:
		var a:=i*2.39997
		var vida:=.43+.86*((i*7)%31)/31.
		var u:=s/vida
		if u>=1.:continue
		var impulso:=Vector2(cos(a),.86*sin(a)-.51)*(97.+float(i*53%179))
		var pos:=p+fator*s*(impulso+Vector2(0,393.*s))
		var dir:=(impulso+Vector2(0.,s*786.))
		var c:=Color("fff5b8").lerp(COBRE,u)
		luz(pos,12.,COBRE,.36*(1.-u))
		draw_line(pos,pos-dir*.032*fator,Color(c,1.-u*u),(.84+i%3*.63)*fator,true)

func _ressonancia(p:Vector2,s:float,cor:Color,longo:bool) -> void:
	if s<0. or s>(1.32 if longo else .48):return
	var u:=s/(1.32 if longo else .48)
	var e:=(1.-u)**2
	for i in 3:
		var arco:=PackedVector2Array()
		var base:=t*1.61+i*TAU/3.
		for j in 29:
			var a:=base+.067*j
			var r:=41.+(227. if longo else 110.)*u+6.*e*sin(a*16.+t*31.)
			arco.append(p+Vector2.from_angle(a)*r)
		draw_polyline(arco,Color(cor,e*.65),2.,true)
		luz(arco[28],15.,cor,e*.76)

func _passagem(p:Vector2,tempo:float,forca:float,matiz:=GELO) -> void:
	if forca<.008:return
	for j in 3:
		var u:=fposmod(tempo*.42+j/3.,1.)
		var cor:=Color(matiz,forca*(1.-u)**2*.51)
		em(p,1.,0.,1.18)
		draw_arc(Vector2.ZERO,110.+u*479.,0.,TAU,136,cor,2.3,true)
		volta()
	for i in 74:
		var u:=fposmod(tempo*(.4+i%5*.051)+i*.367,1.)
		var dir:=Vector2.from_angle(i*2.399+.13*sin(tempo*.71+i))
		var raio:=32.+u*u*(311.+i%7*47.)
		var q:=p+dir*raio
		var a:=forca*sin(u*PI)
		luz(q,16.+2*(i%3),matiz,a*.55)
		draw_line(q,q+dir*(1.2+36.*u*u),Color(matiz,a*.76),1.67,true)
		if i%7==0:centelha(q,8.*a,a,matiz,t*.71)

func _trava(inicio:float,duracao:float,lembrar:bool) -> void:
	var s:=t-inicio
	var u:=smoothstep(0,duracao,s)
	var golpe:=Vector2.ZERO
	if not lembrar:
		for k in [inicio+.47,inicio+.96,inicio+1.54]:
			golpe+=choque(k,.42,10.)
	var cor:=Color("879ada") if lembrar else Color("efecff")
	var zoom:=1.084+.456*(1.-u) if lembrar else 1.056+.332*u
	_fundo("badalada-fecho",Vector2(630.+287.*u,356.),zoom,.012-.022*u,golpe,cor)
	for x in [87.,1194.]:
		luz(Vector2(x,256),181.,COBRE,.34+.1*cos(t*17+x))
	if lembrar:
		var q:=Vector2(1075,381)
		luz(q,121.,DOURADO,.26+.22*sin(9.*s))
		centelha(q,36.,.78,DOURADO,-1.3*t)
	else:
		for k in [.47,.96,1.54]:
			var pancada:=pulso(k,k+.042,k+.12,k+.42,s)
			luz(Vector2(640,356),38.,GELO,.92*pancada,10.)
			if s>k:
				for x in [239,638,977]:
					var altura:float=394.+(s-k)**2*472.
					for i in 12:
						var px:=Vector2(x+i*5.+sin(i*5.9)*51.,altura+(s-k)*17*(i%4))
						if altura<712.:draw_circle(px,.7+.47*(i%3),Color("ffca87",.55*(1.-smoothstep(.24,.77,s-k))))
	luz(Vector2(640,660),332.,GELO,.27,.18)
	volta()
	_po(t,GELO,54)
	_clarear(inicio,.42,.13,GELO)

# Vista da torre através da chuva. Só a horda enxerga a janela encurtar o caminho.
func _noite(s:float) -> void:
	# Enquadra o trecho a leste do relógio no panorama de telhados.
	faixa("sinal-telhados",Rect2(-103.-13.*sin(s*.5),-58,1480.,834.),Rect2(Vector2(sprites["sinal-telhados"].get_size())*Vector2(.291,.002),Vector2(sprites["sinal-telhados"].get_size())*Vector2(.703,.987)),Color("97b7ee"))
	bruma(395.,-32.,.28)
	for i in 23:
		var v:=Vector2(53+i*53.,367.-41.*cos(i*.674)+i%4*25.)
		luz(v,14.,DOURADO,.37+.23*cos(i+s*3.))
		
func _beiral(s:float) -> void:
	# O centro da cidade e o parapeito mantêm o mesmo eixo durante o efeito.
	for i in 2:
		var pos:=Vector2(-51.+i*738.,587.)
		faixa("sinal-pisos",Rect2(pos,Vector2(738,99)),HORIZONTE.DECK[0])
	draw_rect(Rect2(-53,681,1444,112),Color("0c0e23"))
	for i in 19:
		var a:=fposmod(i*.68+s*1.36,1.)
		agua(Vector2(fposmod(i*131.,1294.),589.+i%6),3.+21.*a,Color(GELO,.44*(1.-a)),.14)

func _torre_perto(esc:float,x:float,y:float,s:float,luz_eco:float,mostrar_lia:bool) -> void:
	var cor:=Color("616caa").lerp(BRANCO,smoothstep(.139,.59,esc))
	em(Vector2(x,y),esc,0.,1.,Vector2(512,1035))
	imagem("badalada-janela",Vector2(512,768),Vector2(1024,1536),cor)
	luz(Vector2(511,393),226.,DOURADO,.36+.21*sin(5.*t))
	for xx in [261.,764.]:
		luz(Vector2(xx,609),91.,COBRE,.31+.17*sin(6.*t+xx))
	var p:=Vector2(512.,866.)
	luz(p,264.,GELO,.55*luz_eco,1.19)
	if mostrar_lia:
		var parte:=2 if s<2.5 else (0 if s<3.38 else (1 if s<4.12 else 3))
		var av:=smoothstep(2.47,4.39,s)
		var passo:=Vector2(560.-av*77.,1035.)
		em(passo,1.,.012*cos(4.*t))
		_espelhar()
		_fig("cena-ponte",CELS.ponte[parte],Vector2.ZERO,298.+3.*cos(t*4.))
		volta()
	luz(Vector2(513,1041),289.,GELO,.71*luz_eco,.108)
	volta()
	_passagem(Vector2(x,y-174*esc),s,luz_eco)


func _janela() -> void:
	if t<89.89:
		_retratos(4,smoothstep(86.4,89.89,t))
	elif t<93.49:
		_trava(89.89,3.6,false)
	elif t<96.29:
		_fundo("badalada-patio",Vector2(579,311),1.354+.147*smoothstep(93.49,96.29,t))
		volta()
		_ator("hero",0 if t<94.2 else 1,569.,617.,721.,.018-.05*sin(t*4.5))
		centelha(Vector2(699.,469.),28.,pulso(94.4,94.5,95.2,95.82,t),OURO,t)
		chuva(133,1.1,.17,.25)
		draw_rect(TELA,Color(GELO,.38*smoothstep(95.97,96.29,t)))
	elif t<98.17:
		# Um fragmento da fala que Lia já pronunciou no fim da Avenida.
		_plano("eco",1,672.,311.,1.13+.26*smoothstep(96.29,98.17,t))
		luz(Vector2(679,356),273.,GELO,.47)
		volta()
		_estrelas(.84)
		_clarear(96.29,.66,.26,GELO)
	elif t<104.2:
		_apito_no_ar()
	elif t<106.7:
		_lembrar_engrenagem()
	elif t<109.43:
		_fim_do_eco()
	elif t<113.02:
		var q:=smoothstep(109.43,112.97,t)
		_fundo("badalada-patio",Vector2(645.-114.*q,301),1.31+.27*q,0.,Vector2.ZERO,Color("acbdd9"))
		volta()
		_ator("ossos",0 if q<.19 else (2 if q<.56 else 3),496.+138.*q,556.+91.*q,709.-37.*sin(PI*q),-.068+q*.11)
		_ator("hero",2 if q<.60 else 0,1056.,457.+52.*q,699.,.07,true)
		_linhas_vento(Vector2(648,526),t-111.21)
		chuva(132,1.17,.24,.22)
		_clarear(109.44,.31,.12,GELO)
	elif t<116.91:
		var s:=t-113.02
		_noite(s)
		_torre_perto(.232,894.,341.,s,0.,false)
		_fig("sinal-silhuetas",HORIZONTE.PERFIL[0],Vector2(1037,629),244.,Vector2(.5,1.),0.,Color("6b749c"))
		_fig("sinal-silhuetas",HORIZONTE.PERFIL[1],Vector2(240,682),337.,Vector2(.5,1.),0.,Color("4f6288"))
		_beiral(s)
		var u:=smoothstep(.05,3.74,s)
		_ator("encontro",6 if u<.38 else 7,378.+38.*u,585.+55.*u,697.+14.*u,-.045+.03*u,true)
		luz(Vector2(894.,292.),82.,DOURADO,.35)
		chuva(176,1.31,.19,.29)
	elif t<118.43:
		_trava(116.91,1.52,true)
	else:
		var u:=smoothstep(118.44,120.44,t)
		_fundo("badalada-patio",Vector2(673.,350.),1.17+.12*u,.015-.02*u,Vector2.ZERO,Color("9a96bb"))
		volta()
		_ator("reacao",2 if u<.49 else 3,663.+41.*u,601.+34.*u,715.,.013,true)
		chuva(131,1.,.232,.22)

func _linhas_vento(p:Vector2,s:float) -> void:
	if s<=0. or s>1.1:return
	for j in 16:
		var x:=p.x+(j-8.)*38.
		var y:=p.y-(50.+j*31%170)*s
		var a:=sin(s*PI/1.1)*.4
		luz(Vector2(x,y),9.,GELO,a)
		draw_line(Vector2(x,y),Vector2(x,y+27.*a),Color(GELO,a),2.,true)

func _trajeto_apito(u:float) -> Vector2:
	return Vector2(737.,279.).bezier_interpolate(Vector2(610.,90.),Vector2(451.,114.),Vector2(429.,391.),u)

func _apito_no_ar() -> void:
	var s:=t-98.17
	var v:=smoothstep(.51,2.86,s)
	var k:=.216+.868*v+.035*sin(PI*v)
	var x:=914.-11.*v
	var y:=335.+186.*v
	var aparecer:=pulso(.33,.97,2.87,5.68,s)
	_noite(s)
	_torre_perto(k,x,y,s,aparecer,true)
	if v<1.:
		_fig("sinal-silhuetas",HORIZONTE.PERFIL[0],Vector2(965+321.*v,628.+212.*v),243.,Vector2(.5,1.),0.,Color("5f7098",1.-v))
	_fig("sinal-silhuetas",HORIZONTE.PERFIL[1],Vector2(180.-38.*v,634.),321.,Vector2(.5,1.),0.,Color("636d99"))
	_beiral(s)
	# A horda fica no mesmo parapeito enquanto a janela se aproxima.
	var gesto:=smoothstep(3.16,4.8,s)
	_corpo("atores",7 if s<1.89 else 6,Vector2(140.,588.),275.+sin(s*3.)*3.,0.,-.024-.05*v)
	if s<5.37:
		_corpo("ponte",6 if s<1.72 else (4 if s<4.22 else 5),Vector2(332.+33.*gesto,587.),246.+sin(s*4.)*2.,0.,-.072+.146*gesto)
	else:
		_corpo("ponte",6,Vector2(364.,587.),245.,0.,.05)
	var w:=clampf((s-4.05)/1.35,0.,1.)
	if s>3.83:
		for j in 17:
			var a:=w-.0108*j
			if a>0. and w<1.:
				luz(_trajeto_apito(a),47.-j*2.,GELO,.49-.023*j)
		var ponto:=_trajeto_apito(w)
		var brilho:=.65*aparecer+.32*sin(w*PI)+.32
		luz(ponto,90.,GELO,.5*sin(PI*w))
		apito(ponto,64.+88.*sin(w*PI),-TAU*w-.24,brilho)
		_pulso_metal(ponto,103.54,DOURADO,.61,.68)
	for i in 3:
		_onda_luz(Vector2(914,228),s-.43-.157*i,GELO,1.98,.93)
	_onda_luz(Vector2(x,532),s-2.16,GELO,1.74,.18)
	_clarear(98.61,.45,.22,GELO)
	_clarear(100.69,.35,.18,GELO)
	chuva(86,.66,.17,.19)

func _lembrar_engrenagem() -> void:
	var s:=t-104.2
	var u:=smoothstep(.19,1.48,s)
	if s<1.53:
		_fundo("badalada-patio",Vector2(626,371),1.31,0.,Vector2.ZERO,Color("66749a"))
		volta()
		var op:=1.-.79*smoothstep(.73,1.52,s)
		var gesto:=smoothstep(.07,.39,s)
		luz(Vector2(302.,343.),387.,GELO,.63*op)
		_corpo("ponte",1 if s<.25 else 3,Vector2(304.+35.*gesto,606.),404.,0.,.016,false,.5,Color("a3ebff",op))
		_corpo("vigia",6,Vector2(941.-42.*u,600.),417.+6.*u,0.,-.05,true,.43)
		var p:=Vector2(485.+314.*u,305.+22.*u-162.*sin(u*PI))
		for i in 14:
			var v:=u-i*.011
			if v>0.:
				luz(Vector2(485.+314.*v,305.+22.*v-162.*sin(v*PI)),29.-i*1.31,GELO if v<.5 else OURO,.42-i*.023)
		_peca(p,55.+50.*sin(PI*u),-u*TAU*1.66)
		_passagem(Vector2(297,328),s,.29*op)
		_onda_luz(Vector2(636,226),s-.77,GELO,.84)
		_clarear(104.2,.48,.112,DOURADO)
	else:
		_foto("cena-toque",1,Vector2(640.,315.),1.53+.19*smoothstep(1.53,2.45,s))
		_pulso_metal(Vector2(648.,309.),105.8,DOURADO,.78,.88)
		volta()
		_clarear(105.76,.65,.164,DOURADO)
	chuva(128,.89,.22,.23)

func _fim_do_eco() -> void:
	var s:=t-106.7
	var u:=smoothstep(.32,2.11,s)
	_noite(s+6.)
	_torre_perto(1.084-.852*u,903.-9.*u,521.-180.*u,7.+s,.78*sin(PI*u),true)
	_fig("sinal-silhuetas",HORIZONTE.PERFIL[0],Vector2(1037,629),244.,Vector2(.5,1.),0.,Color("6b749c",u))
	_beiral(s)
	_corpo("atores",7,Vector2(149.,588.),274.-u*4.,0.,-.071)
	_corpo("ponte",4 if u<.8 else 6,Vector2(358.,587.),245.,0.,.1-.16*u)
	_clarear(106.71,.52,.18,GELO)
	_clarear(107.53,.21,.11,GELO)
	chuva(141,1.22,.19,.24)

# Leva, manivela e martelo giram sobre o mesmo eixo. A silhueta âmbar
# ilustra o curso futuro. Nenhum toque acontece antes de recuperar as peças.
func _braco(p:Vector2,a:float,cor:Color) -> void:
	em(p,.56,a,1.,Vector2(340.,669.))
	faixa(PECAS_SINO,UV_MARTELO,UV_MARTELO,cor)
	volta()

func _sino_externo() -> void:
	var s:=t-120.49
	var mover:=smoothstep(2.87,5.17,s)
	var curso:=pulso(4.94,6.13,6.31,7.03,s)
	var eixo:=Vector2(960,491)
	var foco:=Vector2(383.+337.*mover,517.-157.*mover)
	_fundo("badalada-campanario",foco,1.69-.583*mover,0.,choque(120.65,.35,7))
	var cinza:=Color("7a748c")
	_roda(Vector2(1062,457),151.,.14,cinza)
	_roda(Vector2(1160,478),102.,-.22,cinza)
	draw_rect(Rect2(892,507,347,23),Color("150c1d"))
	draw_rect(Rect2(895,510,343,4),Color("c47c45"))
	draw_rect(Rect2(907,522,316,3),Color("8d6250"))
	for j in 7:draw_circle(Vector2(914.+50*j,517),3.5,Color("c68451"))
	_roda(Vector2(1046,482),93.,-.07,Color("ae8c85"))
	_braco(eixo,-.30,Color("e2d0c6"))
	if curso>.002:
		var a:=lerpf(-.30,-1.017,curso)
		_braco(eixo,a,Color("ffd576",.24+.44*curso))
		var topo:=eixo+Vector2(0.,-324.).rotated(a)
		luz(topo,128.,COBRE,.31*curso)
		for j in 9:
			var ponto:=eixo+Vector2(0,-376.).rotated(-.33-j*.064)
			if a<-.33-j*.064:
				draw_circle(ponto,2.4,DOURADO)
		luz(Vector2(575.,408.),98.,COBRE,.59*smoothstep(.67,.97,curso))
		centelha(Vector2(583,421.),28.,smoothstep(.87,.98,curso),OURO,t)
	_roda(eixo,105.,-.19,Color("d8b398"))
	draw_circle(eixo,16.,Color("160e21"))
	draw_circle(eixo,12.,Color("d5a153"))
	draw_circle(eixo,7.,Color("492837"))
	centelha(eixo-Vector2(7.,7.),11.,.77,DOURADO)
	var collar:=Vector2(309,561)
	luz(collar,135.,RUBI,(1.-mover)*(.24+.19*sin(t*7)))
	centelha(collar,27.,.75*(1.-mover),COBRE,t*1.9)
	_po(t,OURO,38)
	volta()
	_clarear(120.5,.48,.12,COBRE)
	_clarear(123.87,.24,.19,GELO)

func _relogio() -> void:
	if t<127.98:
		_sino_externo()
		return
	var s:=t-127.98
	var u:=smoothstep(0.,3.2,s)
	var chegada:=smoothstep(3.43,6.99,s)
	_foto("badalada-circuito",1,Vector2(660.-20.*u,201.+76.*u+53.*chegada),1.39-.31*u+.24*chegada,0.,choque(131.62,.25,3.)+choque(132.08,.26,4.))
	luz(Vector2(640,85),151.,DOURADO,.28+.19*cos(6.*s))
	# Dois caminhos vermelhos terminam antes das molas. Os encaixes continuam vazios.
	for j in 2:
		var dir:=1.-2.*j
		var p:=Vector2(535.+211.*j,172.)
		var hora:=131.62+.46*j
		var trilho:=Vector2(147.+991.*j,145.)
		var carga:=clampf((s-.62-j*.31)/1.82,0.,1.)
		var ponta:=trilho.lerp(p,carga)
		if carga>0. and carga<1.:
			luz(ponta,89.,COBRE,.57)
			centelha(ponta,14.,.83,DOURADO,t)
		var a:=smoothstep(hora,hora+.04,t)
		luz(p,84.,RUBI,a*(.69+.31*sin(9*t)))
		luz(p,32.,RUBI,a)
		centelha(p,29.,a,RUBI)
		_pulso_metal(p,hora,COBRE,.52,.41)
		_fagulhas(p,t-hora,.41)
		var vit:=pulso(hora+.14,hora+.68,134.35,134.94,t)
		if vit>.001:
			var sombra:=p+Vector2(0.,183.+5.*sin(4.*s+j))
			luz(sombra,78.,GELO,.57*vit,1.72)
			_fig(PECAS_SINO,UV_VIDRO,sombra,241.,Vector2(.5,.5),.02*dir,Color("a3eeff",.74*vit))
			centelha(sombra+Vector2(-18.,-82.),17.,vit,GELO,2.*t)
	volta()
	_clarear(127.98,.47,.17,DOURADO)

func _missao() -> void:
	if t<136.58:_retratos(6,t-135.0)
	elif t<138.48:_retratos(5,smoothstep(136.58,138.45,t))
	elif t<140.33:
		_fundo("badalada-patio",Vector2(556,266),1.45)
		volta()
		_ator("ossos",3,648.,613.+43.*smoothstep(138.48,140.33,t),716.,.036)
		chuva(111)
	else:
		var u:=smoothstep(140.33,141.13,t)
		_fundo("badalada-torre",Vector2(823,268),1.24+.54*u,0.,choque(140.41,.51,19.),Color("767aa1"))
		_sentinela(2,Vector2(853.-22.*u,653.+30.*u),555.+91.*u,1.)
		_fagulhas(Vector2(706,490),t-140.4,1.62)
		_fagulhas(Vector2(931,498),t-140.53,1.08)
		volta()
		_clarear(140.36,.74,.083,COBRE)
		var v:=smoothstep(140.83,141.23,t)
		draw_texture_rect(vinheta,Rect2(0,237,1280,471),false)
		_po(t,OURO,52)
		texto(titulo,"A ÚLTIMA BADALADA",54,518.+13.*(1.-v),Color("ffdf97"),v,5)
		var w:=314.*v
		draw_line(Vector2(640.-w,548),Vector2(640.+w,548),Color(OURO,.87*v),1.4,true)
		for x in [640.-w,640.+w]:centelha(Vector2(x,548),14.,v,OURO,t)
		texto(fala,"Recupere os dois fusíveis",34,603.,Color("c4efff"),v,4)



# Reutiliza a coreografia da praça e do sino no relógio local do plano.
# Nenhum deslocamento é acumulado pelo reprodutor ou pelo áudio.
func _planos_da_torre(atraso:float) -> void:
	var instante:=t
	var legenda:=frase
	t=instante-atraso
	if not legenda.is_empty():
		frase=[legenda[0]-atraso,legenda[1]-atraso,legenda[2],legenda[3]]
	if t<120.49:_janela()
	elif t<135.:_relogio()
	else:_missao()
	frase=legenda
	t=instante

# A chamada da feira e o aviso são dois sinais distintos. Os tempos abaixo
# são os mesmos dos pulsos gravados na trilha. O tempo absoluto permite
# reconstruir as letras inclusive voltando cinco segundos em F6.
const TEXTO_AVISO := "BADALO PRESO"
const MORSE := {"B":"-...", "A":".-", "D":"-..", "L":".-..", "O":"---", "P":".--.", "R":".-.", "E":".", "S":"..."}
const INICIO_AVISO := 86.8
const UNIDADE := .075
const RETARDO := .17
var batidas: Array[Vector2] = []
var fim_letra: Array[float] = []

func _montar_aviso() -> void:
	batidas.clear()
	fim_letra.clear()
	var unidades := 0
	for letra in TEXTO_AVISO:
		if letra == " ":
			unidades += 4 # A última letra já deixou três unidades de intervalo.
			fim_letra.append(fim_letra.back())
			continue
		var codigo:String = MORSE[letra]
		for bit in codigo:
			var duracao_bit := 1 if bit=="." else 3
			batidas.append(Vector2(unidades, duracao_bit))
			unidades += duracao_bit+1
		fim_letra.append(INICIO_AVISO+(unidades-1)*UNIDADE+RETARDO)
		unidades += 2

func aviso_lido(instante:float) -> String:
	var visiveis:=0
	for final in fim_letra:
		if instante<final:break
		visiveis+=1
	return TEXTO_AVISO.left(visiveis).strip_edges()

func _energia_codigo(instante:float) -> float:
	var v:=0.
	for b in batidas:
		var s:=instante-INICIO_AVISO-b.x*UNIDADE
		if s<0.:break
		var dur:=b.y*UNIDADE
		v=maxf(v,pulso(0.,.025,dur-.007,dur+.074,s))
	return v

func _lado_da_peca(id:String,esquerda:bool,centro:Vector2,foco:Vector2,k:float) -> void:
	var canto:=Vector2(694,0)
	var pe:=Vector2(580,720)
	var pontos:=PackedVector2Array([Vector2.ZERO,canto,pe,Vector2(0,720)] if esquerda else [canto,Vector2(1280,0),SIZE,pe])
	var uv:=PackedVector2Array()
	for ponto in pontos:
		var q:=foco+(ponto-centro)/k
		uv.append(Vector2((q.x/1280.)*.994+.003,.504+q.y*.492/640.))
	draw_polygon(pontos,PackedColorArray([BRANCO]),uv,sprites[id])

func _letreiro_aviso() -> void:
	var alpha:=pulso(86.85,87.29,96.48,96.93,t)
	if alpha<=.001:return
	var atual:=aviso_lido(t)
	var codificado:=(t-INICIO_AVISO-RETARDO)/UNIDADE
	luz(Vector2(640,460),668.,TINTA,alpha*.95,.207)
	luz(Vector2(640,450),580.,TINTA,alpha*.92,.143)
	var a:=Vector2(172,481)
	var b:=Vector2(1108,481)
	draw_line(a,b,Color(DOURADO,.49*alpha),1.4,true)
	for ponto in [a,b]:centelha(ponto,11.,alpha,DOURADO,.65)
	var indice:=0
	for i in TEXTO_AVISO.length():
		var letra:=TEXTO_AVISO.substr(i,1)
		if letra==" ":continue
		var x:=640.+(i-5.5)*68.
		var sigla:String=MORSE[letra]
		var pronto:bool=i<atual.length()
		var v:=smoothstep(fim_letra[i]-.02,fim_letra[i]+.115,t)
		var curso:=x-(sigla.length()-1)*7.
		for bit in sigla:
			var visivel:=codificado>=batidas[indice].x
			if visivel:
				var c:=Color(DOURADO if pronto else GELO,alpha*(.72 if pronto else 1.))
				if bit==".":
					draw_circle(Vector2(curso,408),3.,c,true,-1,true)
				else:
					draw_line(Vector2(curso-5,408),Vector2(curso+5,408),c,4.,true)
			curso+=14.
			indice+=1
		draw_line(Vector2(x-23,472),Vector2(x+23,472),Color(GELO,alpha*.31*(1.-v)),1.8,true)
		if pronto:
			var pos:=Vector2(x-titulo.get_string_size(letra,HORIZONTAL_ALIGNMENT_LEFT,-1,47).x*.5,464.+7.*(1.-v))
			draw_string_outline(titulo,pos,letra,HORIZONTAL_ALIGNMENT_LEFT,-1,47,7,Color(TINTA,alpha))
			draw_string(titulo,pos,letra,HORIZONTAL_ALIGNMENT_LEFT,-1,47,Color(Color("fff7cb").lerp(DOURADO,v*.74),alpha))
			luz(Vector2(x,447),47.,DOURADO,.44*alpha*(1.-v))
	var aceso:=pulso(95.57,95.73,95.89,96.63,t)
	if aceso>0.:centelha(a.lerp(b,smoothstep(95.55,96.52,t)),24.,aceso,DOURADO)
	
func _recado() -> void:
	var u:=smoothstep(86.4,96.96,t)
	var sai:=_energia_codigo(t)
	var recebe:=_energia_codigo(t-RETARDO)
	if t<96.94:
		# A peça pequena acompanha o pulso da roda grande. A mensagem ganha
		# uma letra apenas quando todos os seus pontos e traços chegaram.
		var ca:=Vector2(330.,300.)
		var cb:=Vector2(949.,300.)
		var foco_a:=Vector2(374.-39.*u,293.)
		var foco_b:=Vector2(647.-15.*u,288.)
		var ka:=1.211+.133*u
		var kb:=1.345-.122*u
		_lado_da_peca("badalada-vigia",true,ca,foco_a,ka)
		_lado_da_peca("badalada-lia",false,cb,foco_b,kb)
		var pa:=ca+(Vector2(272.,268.)-foco_a)*ka
		var pb:=cb+(Vector2(505.,302.)-foco_b)*kb
		luz(pa,97.,DOURADO,.18+.54*recebe)
		luz(pa,41.,GELO,.47*recebe)
		luz(pb,128.,GELO,.23+.46*sai)
		centelha(pa,20.+13.*recebe,recebe,DOURADO,t*.55)
		centelha(pb,17.+15.*sai,sai,GELO,-t*.4)
		for batida in batidas:
			var s:=t-INICIO_AVISO-batida.x*UNIDADE
			if s<0.:break
			if s<.52:
				var r:=s/.52
				draw_arc(pb,14.+84.*r,0,TAU,56,Color(GELO,.51*(1.-r)),1.8,true)
			if s>=RETARDO and s<RETARDO+.44:
				var r:=(s-RETARDO)/.44
				draw_arc(pa,17.+59.*r,0,TAU,56,Color(DOURADO,.47*(1.-r)),1.85,true)
		draw_line(Vector2(694,0),Vector2(580,720),TINTA,12.,true)
		draw_line(Vector2(694,0),Vector2(580,720),Color("edc48b",.86),2.,true)
		_po(t,GELO,57)
		_letreiro_aviso()
		_clarear(86.4,.33,.16,GELO)
	else:
		var v:=smoothstep(96.94,98.4,t)
		_fundo("badalada-patio",Vector2(536,302),1.375+.15*v,0.,Vector2.ZERO,Color("858dae"))
		volta()
		_ator("hero",2,272.,458.,706.,.012)
		_ator("ossos",0,542.,484.,714.,-.024)
		_ator("encontro",6 if v<.26 else 4,968.-14.*v,593.,706.,-.053+.089*v)
		chuva(153,1.14,.23,.22)
		_clarear(96.94,.34,.11,DOURADO)


# A chuva corre à frente das duas margens. A espuma se desfaz em arcos
# balísticos ao redor das pedras e dos pilares da ponte.
func _espuma(origem:Vector2,s:float,esc:float,verso:float) -> void:
	for i in 56:
		var u:=fposmod(.681*i+s*(.64+.078*(i%7)),1.)
		var h:=14.+(i*17)%64
		var v:=24.+(i*37)%103
		var pos:=origem+esc*Vector2(verso*(v*u+i%12*3.),-4.*h*u*(1.-u)+13.*u)
		var cor:=Color("a5dffc",.58*sin(PI*u))
		draw_line(pos,pos+Vector2(5.*verso,14.*(u-.5))*esc,cor,.96+esc*.34*(i%4),true)
	for i in 4:
		var u:=fposmod(.25*i+.72*s,1.)
		var pos:=origem+Vector2(u*82.*verso,-u*24.)*esc
		luz(pos,74.*esc,Color("97d9ff"),.27*sin(u*PI),.48)

func _canal() -> void:
	var s:=t-101.9
	if t<106.08:
		var u:=smoothstep(.09,4.22,s)
		# Da ilha até o vão central que separa a praça do relógio.
		_fundo("badalada-canal",Vector2(963.-333.*u,238.+99.*u),1.59-.555*u,.014-.015*u,choque(103.76,.43,6))
		luz(Vector2(1086,140),90.,DOURADO,.34+.094*sin(5.*s))
		for p in [Vector2(172.,312.),Vector2(952.,282.)]:
			luz(p,63.,COBRE,.43+.09*sin(19*s+p.x))
			centelha(p,11.,.57,DOURADO,s)
		_espuma(Vector2(764.,479.),s,.63,-1.)
		_espuma(Vector2(473.,575.),s,.93,1.)
		_espuma(Vector2(1208.,468.),s+1.6,.62,1.)
		_espuma(Vector2(582.,663.),s+1.1,.7,1.)
		luz(Vector2(869.,118.),442.,GELO,.47*pulso(1.68,1.84,1.91,2.16,s))
		bruma(296,-37,.19)
		volta()
		_clarear(101.9,.31,.13,GELO)
		_clarear(103.75,.42,.16,Color("acbbff"))
	else:
		var v:=smoothstep(106.08,109.9,t)
		_fundo("badalada-naufragio",Vector2(633.+54.*v,353.-11.*v),1.065+.198*v,.019-.031*v,choque(106.15,.6,5))
		var farol:=Vector2(722.,112.)
		var pul:=pow(.5+.5*cos((t-106.34)*6.02),3.)
		luz(farol,139.,RUBI,.28+.63*pul)
		luz(farol,198.,RUBI,.53*pul,.11)
		centelha(farol,46.,.83*pul,Color("ff9694"),.37*t)
		for i in 12:
			var q:=Vector2(714.+86.*sin(i*2.119+4.*s),577.+9.*i+6.*sin(i+7.*s))
			luz(q,57.,RUBI,.42*pul,.12)
		_espuma(Vector2(335.,501.),s,.89,1.)
		_espuma(Vector2(732.,542.),s,1.08,-1.)
		_espuma(Vector2(942.,492.),s,.85,1.)
		_espuma(Vector2(141.,459.),s,1.23,-1.)
		_espuma(Vector2(1185.,617.),s,.89,-1.)
		bruma(544,-104,.11)
		volta()
		_clarear(106.09,.53,.12,GELO)
	chuva(257,1.59,.33,.31,1.44)
	chuva(32,2.35,.32,.22,2.14)
