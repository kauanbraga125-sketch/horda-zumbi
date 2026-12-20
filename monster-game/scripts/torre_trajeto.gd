extends "res://scripts/torre_aparicoes.gd"

func tunel(area:Rect2,pe:float,x:float,w:float,indice:int,claro:bool)->void:
	if x>area.end.x+280. or x+w<area.position.x-280.:return
	var tom:=AZUL if indice%3!=1 else MEL
	var ret:=Rect2(x-34.,area.position.y,w+68.,area.size.y)
	c.draw_rect(ret,Color("0d091e"))
	var partes:=ceili(ret.size.x/868.)
	for parte in partes:
		var largura:=ret.size.x/partes
		var pedaco:=Rect2(ret.position+Vector2(parte*largura,0),Vector2(largura+.75,ret.size.y))
		if pedaco.intersects(area):
			c.draw_texture_rect_region(tex.linhas,pedaco,Rect2(388,421,563,398),Color("524658"))
	# A parede corre com o piso. O arco da frente cobre a emenda do fundo.
	var arcos:=maxi(6,roundi(w/390.))
	for j in arcos:
		var q:=Vector2(x+w*(j+.5)/arcos,pe+3)
		if q.x<area.position.x-179. or q.x>area.end.x+179.:continue
		if claro and q.x>x+w-263.:continue
		peca("usina",PORTAL,q,307.,0.,false,Color("564565"),Vector2(.5,1.))
		peca("relogio",RODA,q-Vector2(0,176),116.,rel*(1. if j%2 else -1.),false,Color("78616a"))
		luz(q-Vector2(0,219),119.,tom,.14)
		estrela(q-Vector2(0,176),14.,tom)
		if j%2:linha(q-Vector2(0,315),q-Vector2(0,673),Color("25152e"),21.)
	for j in arcos:
		var u:=x+j*w/arcos
		if u>area.end.x or u+w/arcos<area.position.x:continue
		c.draw_texture_rect_region(tex.usina,Rect2(u,pe-468.,w/arcos+1.,163),PONTE_FERRO,Color("826c84"))
		var q:=Vector2(u+w*.5/arcos,pe-322)
		linha(q-Vector2(0,64),q,Color("110c25"),6.)
		luz(q,102.,tom,.48)
		estrela(q,23.,tom)
		var c1:=Color(tom,.058)
		c.draw_colored_polygon(PackedVector2Array([q-Vector2(8,0),q+Vector2(8,0),q+Vector2(120,328),q+Vector2(-120,328)]),c1)
	for j in 2:
		if claro and j==1:continue
		var q:=Vector2(x+j*w,pe+2.)
		c.draw_texture_rect_region(tex.usina,Rect2(q.x-52,q.y-621,104.,626.),Rect2(18,511,83,291),Color("b98778"))
		peca("usina",LAMPIAO,q,265.,0.,false,Color("c0a1a3"),Vector2(.5,1.))
		estrela(q-Vector2(0,211),29.,tom,.93)
		luz(q-Vector2(0,211),119.,tom,.44)
	texto("TÚNEL %d"%indice,Vector2(x+168.,pe-376.),25,tom)
	if claro:
		# Câmara de serviço presa à saída do último túnel.
		var fim:=x+w
		var camara:=Rect2(fim-2.,area.position.y,1410.,area.size.y)
		c.draw_rect(camara,Color("110f20"))
		c.draw_texture_rect_region(tex.linhas,camara,Rect2(184,420,989,410),Color("564569"))
		c.draw_texture_rect_region(tex.usina,Rect2(fim-29.,pe-656.,66.,660.),Rect2(18,511,83,291),Color("51435b"))
		for j in range(-1,4):
			var u:=fim+j*398.
			c.draw_texture_rect_region(tex.usina,Rect2(u,pe-573.,399.,170.),PONTE_FERRO,Color("745568"))
			var q:=Vector2(u+132,pe-407.)
			estrela(q,21.,MEL)
			luz(q,148.,MEL,.39)
		peca("usina",PORTAL,Vector2(fim+256.,pe+4.),447.,0.,false,Color("7a6887"),Vector2(.5,1.))
		for lado in [-1,1]:
			var lamp:=Vector2(fim+256.+253.*lado,pe+2.)
			peca("usina",LAMPIAO,lamp,257.,.0,false,Color("a58fa4"),Vector2(.5,1))
			estrela(lamp-Vector2(0,201),21.,MEL)

func rua(g)->void:
	usar(g,g.world_canvas,g.runner.elapsed)
	var b=g.torre
	var r=b.rota
	var d:float=g.runner.world_px
	var s=g.scenery
	var area:=Rect2(s.view_left,s.view_top,s.view_right-s.view_left,s.view_bottom-s.view_top)
	var pe:float=g.runner.FLOOR
	if r.canal:
		margem(g,b,area,d,pe)
		return
	var tipo:int=r.trecho()
	if d>=(r.entrada+r.saida)*.5:tipo=(tipo+1)%3
	rua_assombrada(area,r,d,pe,tipo)
	for t in g.runner.tunnels:
		tunel(area,pe,g.runner.ANCHOR+t.entry-d,t.length,t.number,t.setor==2 and g.runner.city_signals.size()==2)
	luz(Vector2(area.get_center().x,pe),area.size.x*.93,Color("0f0627"),.39,.19)

func sinal_pulo(p:Vector2,subir:bool,tom:Color)->void:
	var v:=1. if subir else -1.
	for k in 2:
		var q:=p+Vector2(0,(k*13.+sin(rel*6.)*4.)*v)
		for j in [-1.,1.]:
			var a:=q+Vector2(j*15.,v*9.)
			linha(q,a,BREU,9.)
			linha(q,a,tom,4.1)

func aureola(q:Vector2,r:float,cor:Color,ativo:bool)->void:
	disco(q,r*.93,Color("131028",.71))
	luz(q,1.86*r,cor,.59)
	arco(q,r,0.,TAU,Color("160f28"),7.)
	arco(q,r,0.,TAU,Color(cor,.48),1.7)
	for k in 3:
		var a:=k*TAU/3.+rel*1.73
		var b:=k*TAU/3.-rel*1.09
		arco(q,r+4.,a,a+1.22,Color(cor,.88),3.)
		arco(q,r-7.,b,b+1.54,Color(MEL if ativo else cor,.84),1.8)
		var p:=q+Vector2.from_angle(a+1.22)*(r+4.)
		estrela(p,10.+4.*cos(rel*4.+k),NEVE,.79)
	for k in 16:
		var u:=Vector2.from_angle(k*TAU/16.-rel*.42)
		linha(q+u*(r+8.),q+u*(r+(15. if k%4==0 else 11.)),Color(cor,.86),1.8)
	if ativo:
		var v:=fposmod(rel*.98,1.)
		arco(q,r+28.*v,.0,TAU,Color(cor,.52*(1.-v)),2.)

func fusivel(g,p:Vector2,_carro:bool)->void:
	usar(g,g.paint_target,g.runner.elapsed)
	p.y+=sin(rel*4.)*3.4
	var ok:bool=g.torre.rota.alimentado
	var tom:=MUSGO if ok else RUBI
	aureola(p,52.,tom,ok)
	peca("relogio",FUS,p,86.,sin(rel*2.)*.09,false,BRANCO if ok else Color("ce859b"))
	if ok:
		raio(p-Vector2(0,21),p+Vector2(0,21),AZUL,.66,4.)
		estrela(p,19.,AZUL,.8)
	else:
		for j in [-1,1]:
			raio(p+Vector2(-37,-j*29),p+Vector2(37,j*29),RUBI,.65,4.)
	texto("FUSÍVEL" if ok else "PROTEGIDO",p-Vector2(0,74),18,tom)

func ponto_de_contato(p:Vector2,alto:bool)->void:
	aureola(p,39.,AZUL,true)
	peca("usina",MOTOR,p,54.)
	estrela(p,23.,AZUL)
	texto("CONTATO",p-Vector2(0,64),18,AZUL)
	sinal_pulo(p-Vector2(0,115),alto,AZUL)


const SINO=Rect2(77,31,477,575)
const ESPUMA=Rect2(626,86,627,480)
const ILHA=Rect2(2,872,623,298)
const BARCO=Rect2(630,767,620,353)

# O peitoril está na linha 1034 de 1536. As mãos passam na frente,
# mas o tronco e a descida do guardião ficam atrás dessa borda.
const SOLEIRA=1034./1536.
const POSES_ECO=[
	Rect2(31,44,353,315), Rect2(452,44,350,315), Rect2(876,44,336,315),
	Rect2(29,454,343,324), Rect2(441,458,355,320), Rect2(850,442,391,336),
	Rect2(13,860,384,352), Rect2(422,868,405,344), Rect2(844,864,399,351)]
const OLHOS_ECO=[
	Vector2.ZERO,Vector2(669,191),Vector2(1082,162),
	Vector2(255,575),Vector2(653,649),Vector2(1090,544),
	Vector2(238,932),Vector2(618,955),Vector2(1079,1028)]
const NUCLEOS_ECO=[
	Vector2(220,257),Vector2(637,255),Vector2(1054,245),
	Vector2(224,660),Vector2(622,687),Vector2(1066,649),
	Vector2(251,1034),Vector2(586,1070),Vector2(1058,1111)]

const EIXOS_ECO=[
	Vector2(172,143),Vector2(589,142),Vector2(1006,134),
	Vector2(169,550),Vector2(585,572),Vector2(989,537),
	Vector2(142,961),Vector2(522,970),Vector2(976,982)]

static func instante_pancada(n:float,tempo:float)->float:
	if n>=.77:return .63
	if n>=.66 and tempo>=1.13:return 1.52
	return .50

# As reações usam o último contato real, inclusive em tentativas repetidas.
# A frequência de respiração muda com a distância, sem depender dos FPS.
static func gesto_eco(n:float,tempo:float,bom:bool,saindo:float)->int:
	if saindo>.16:return 0
	if saindo>.025:return 8
	if not bom and tempo<.68:return 0 if tempo>.14 else 4
	if n<.055:return 0
	if n<.22:return 1
	if n<.37:return 2 if tempo<1.62 else 1
	if n<.55:
		if tempo<.38:return 2
		if tempo<1.14:return 3
		return 2
	if n<.77:
		var golpe:=instante_pancada(n,tempo)
		if tempo<golpe:return 3
		if tempo<golpe+.34:return 4
		if tempo<golpe+.59:return 2
		return 5 if n>.64 else 3
	if n<.91:
		if tempo<.28:return 5
		if tempo<.63:return 6
		if tempo<.97:return 4
		return 8 if tempo<1.43 else 5
	if tempo<.54:return 6
	if tempo<.98:return 7
	if tempo<1.31:return 8
	if tempo<1.65:return 6
	if tempo<1.99:return 7
	return 8

func impacto_eco(p:Vector2,t:float,h:float)->void:
	if t<.0 or t>.51:return
	var u:=t/.51
	estrela(p,h*.11,MEL,pow(1.-u,3.))
	for i in 13:
		var dir:=Vector2.from_angle(-.39-float(i)*.19)
		var v:=dir*h*(.087+.022*(i%5))
		var q:=p+u*(v+Vector2(0,h*.109*u))
		linha(q,q-v*.091,Color(MEL if i%2 else NEVE,.94*(1.-u)),maxf(.8,h*.003))

func guardiao_eco(janela:Vector2,h:float,n:float,tempo:float,bom:bool,saindo:float,magia:float)->void:
	var fuga:=smoothstep(.032,.46,saindo)
	if fuga>=1.:return
	var pose:=gesto_eco(n,tempo,bom,saindo)
	if magia>=-1.:
		pose=6 if magia<-.17 else (7 if magia<.36 else 8)
	var uv:Rect2=POSES_ECO[pose]
	var escuro:=1.-smoothstep(.0,.36,n)
	var brasa:=smoothstep(.07,.98,n)
	var tempo_baque:=tempo-instante_pancada(n,tempo)
	var baque:=0.
	if n>=.55 and n<.91 and bom and tempo_baque>=0. and tempo_baque<.43:
		baque=exp(-tempo_baque*9.6)
	var preparo:=0.
	if pose in [3,6] and tempo_baque<.0:
		preparo=smoothstep(-.37,-.048,tempo_baque)
	var esticar:=0.
	if pose==7:
		var inicio:=.54 if tempo<1. else 1.65
		esticar=sin(PI*clampf((tempo-inicio)/(.44 if inicio<1. else .34),0.,1.))
	if magia>=-1.:
		esticar=smoothstep(-.175,.03,magia)*(1.-smoothstep(.18,.38,magia))
		baque=0.
		preparo=0.
	var recuo:=0. if bom else .16*sin(PI*clampf(tempo/.76,0.,1.))
	var respiracao:=sin(rel*3.1)+.58*brasa*sin(rel*7.5)
	var pulso:=.5+.5*cos(6.*rel+brasa*sin(rel*5.))
	var largura:=h*(.212+.061*n+.035*esticar+.012*preparo-.018*baque-.048*recuo-.076*fuga)
	var escala:=largura/uv.size.x
	var altura:=escala*uv.size.y
	var descer:=.074*escuro+.26*fuga+recuo*.48
	var apoio:=janela+Vector2((.003+.004*brasa)*sin(rel*2.36)-.012*esticar+.006*preparo,
		.011+descer-.002*respiracao+.004*baque-.003*preparo)*h
	# Espelhar o braço esticado para que o golpe venha em direção à horda.
	var topo:=apoio+Vector2(largura*.5,-altura)
	var visivel:=minf(altura,janela.y+h*.015-topo.y)
	if visivel<1.:return
	var cor:=Color("414563").lerp(Color("e4d7e6"),smoothstep(.0,.50,n)).lerp(Color("ffefda"),brasa)
	cor=cor.lerp(Color("221b35"),minf(.94,fuga+recuo*2.7))
	var olho:=topo+(Vector2(OLHOS_ECO[pose])-uv.position)*Vector2(-escala,escala)
	var nucleo:=topo+(Vector2(NUCLEOS_ECO[pose])-uv.position)*Vector2(-escala,escala)
	var calor:=Color("ff4a19")
	var intensidade:=(1.-fuga)*(.2+.8*brasa)*(.81+.19*pulso)
	luz(janela-Vector2(0,h*.115),h*.21,calor,intensidade*.67)
	if brasa>.12:
		for j in 13:
			var u:=fposmod(rel*(.37+.068*(j%6))+j*.618,1.)
			var q:=janela+Vector2(.113*cos(j*4.63+u*.73),-.235*u)*h
			var alfa:=sin(PI*u)*intensidade
			linha(q,q+Vector2(.002,.008)*h,Color(MEL,alfa),h*.0028)
	c.draw_set_transform(topo,0.,Vector2(-1,1))
	c.draw_texture_rect_region(tex.furia,Rect2(0,0,largura,visivel),Rect2(uv.position,Vector2(uv.size.x,visivel/escala)),cor)
	c.draw_set_transform(Vector2.ZERO)
	# A guarnição central cobre a capa. Os dedos ultrapassam o parapeito.
	var faixa:=.048 if pose<5 or pose==8 else .054
	if descer>.011:faixa=.14
	c.draw_texture_rect_region(tex.janela,Rect2(janela-Vector2(h*faixa,0),Vector2(2.*h*faixa,h*.019)),
		Rect2(512.-faixa*1536.,1034.,faixa*3072.,29.184),Color("9caad5").lerp(Color("ffeadd"),n))
	var eixo:=topo+(Vector2(EIXOS_ECO[pose])-uv.position)*Vector2(-escala,escala)
	if eixo.y+escala*32.<janela.y:
		var volta:=rel*.84+brasa*4.2+.41*preparo+.19*baque
		disco(eixo,escala*26.,Color("160c17"))
		peca("relogio",RODA,eixo,escala*59.,volta,false,cor*Color("daab89"))
	if nucleo.y<janela.y:
		luz(nucleo,h*.063,calor,intensidade*.69)
		estrela(nucleo,h*.016,MEL,intensidade)
	if pose!=0 and olho.y<janela.y:
		var delta:=(Vector2(12.,-2.) if pose>=5 else Vector2(11.4,2.6))*Vector2(-escala,escala)
		luz(olho,h*.082,Color("ff190b"),.36*intensidade,.62)
		for lado in [-1.,1.]:
			var mundo:Vector2=olho+delta*lado
			luz(mundo,h*.018,Color("ff1407"),.55+.29*intensidade)
			var ponta:=Vector2(.0037*lado,.0025*brasa)*h
			linha(mundo-ponta,mundo+ponta,Color("ff7123").lerp(Color("ffe386"),brasa),maxf(1.,h*.0033))
		luz(olho,h*(.031+.072*brasa),Color("ff430d"),intensidade*.62,.058)
	if n>=.55 and n<.91 and bom and magia< -1.:
		impacto_eco(janela+Vector2(-.084,.002)*h,tempo_baque,h)
	if esticar>0.:
		luz(janela+Vector2(-.063,-.006)*h,h*.12,calor,.49*esticar,.19)


# O desenho da magia e a verificação de altura compartilham o mesmo
# marco na pista. No fim do voo a cabeça do projétil alcança o líder.
const FOGO_ECO=Color("ff591c")
const RAIO_ECO=Color("ae81ff")

static func trajeto_magia(inicio:Vector2,alvo:Vector2,u:float,rasante:bool)->Vector2:
	var x:=lerpf(inicio.x,alvo.x,u*(.76+.24*u))
	var y:=lerpf(inicio.y,alvo.y,smoothstep(.0,.66 if rasante else .46,u))
	return Vector2(x,y)

func chama_eco(q:Vector2,r:float,fase:float)->void:
	var v:=smoothstep(.0,.37,fase)
	luz(q,r*2.26,FOGO_ECO,.69)
	disco(q,r*.80,Color("401126"))
	peca("relogio",RODA,q,r*1.84,-rel*6.8,false,Color("ff9962"))
	# Línguas presas ao aro. Na descida, a esteira aponta para a mão.
	var vento:=Vector2(1.,-.69*(1.-smoothstep(.12,.68,fase)))
	for j in 7:
		var a:float=rel*4.8+TAU*j/7.
		var d:=Vector2.from_angle(a)
		var ponta:=q+d*r*.79
		var onda:=sin(rel*14.+j*5.7)
		var tamanho:=.27+v*(.69+.40*d.x+.18*onda)
		var fim:=ponta+(vento*tamanho+d*.16+Vector2(0,onda*.18))*r
		var meio:=ponta.lerp(fim,.45)+Vector2(0.,.13*cos(a+rel*9.))*r
		linha(ponta,meio,Color(FOGO_ECO,.83),r*.135)
		linha(meio,fim,Color(FOGO_ECO,.66),r*.068)
		linha(ponta,meio,MEL,r*.051)
		disco(fim+vento*r*(.1+.06*onda),r*.028,Color(MEL,.85))
	luz(q,r*1.26,FOGO_ECO,.84)
	estrela(q,r*.71,MEL,.87)
	disco(q,r*.19,NEVE)

func raio_eco_alto(q:Vector2,r:float)->void:
	luz(q,r*2.24,RAIO_ECO,.87)
	disco(q,r*.78,Color("21114d"))
	for i in 3:
		var a:float=rel*4.4+TAU*i/3.
		arco(q,r*.79,a,a+1.7,RAIO_ECO,maxf(1.,r*.14))
		arco(q,r*.75,a,a+1.28,NEVE,maxf(.8,r*.038))
		var p:=q+Vector2.from_angle(a)*r*.88
		if r>14.:raio(q,p,RAIO_ECO,r/68.,r*.148)
	disco(q,r*.29,AZUL)
	estrela(q,r*.83,RAIO_ECO)
	disco(q,r*.147,NEVE)

func poder_canal(janela:Vector2,h:float,pe:float,o:Dictionary,fase:float)->void:
	var baixo:bool=o.alto
	var cor:=FOGO_ECO if baixo else RAIO_ECO
	var abrir:=smoothstep(-.24,.045,fase)
	var palma:=janela+Vector2(-.075-.018*abrir,-.167+.065*abrir)*h
	var alvo:=Vector2(HordeRun.ANCHOR,pe-(57. if baixo else 215.))
	var u:=maxf(.0,fase)
	var q:=trajeto_magia(palma,alvo,u,baixo)
	var r:=lerpf(3.,23.,smoothstep(-1.,.0,fase))+22.*smoothstep(.0,.40,u)
	var foco:=smoothstep(-1.,-.42,fase)
	if fase<.0:
		for j in 9:
			var t:=fposmod(fase*1.7+j*.38,1.)
			var ang:=j*2.39-2.3*t
			var a:=q+Vector2.from_angle(ang)*r*(3.4-2.4*t)
			linha(a,a.lerp(q,.185),Color(MEL if baixo else AZUL,foco*t),2.1)
		luz(palma,93.,cor,foco*.39)
	else:
		var cauda:=trajeto_magia(palma,alvo,maxf(.0,u-.34),baixo)
		for j in range(12,0,-1):
			var k:=j/12.
			var p:=trajeto_magia(palma,alvo,maxf(.0,u-k*.34),baixo)
			var brilho:=(1.-k)*smoothstep(.0,.19,u)
			luz(p,r*(.74+.49*k),cor,.38*brilho)
			var gota:=p+Vector2(cos(j*15.2+rel*8.),sin(j*9.4+rel*8.))*k*38.
			linha(gota,gota+Vector2(8.,-4.),Color(MEL if baixo else NEVE,brilho),1.82)
		if not baixo and u>.14:arco_vivo(q,cauda,RAIO_ECO,.84,12.)
		luz(palma,h*.21,cor,.72*(1.-smoothstep(.0,.27,u)))
	if baixo:
		chama_eco(q,r,fase)
		luz(Vector2(q.x,pe-3.),92.,FOGO_ECO,smoothstep(.34,.63,u)*.61,.14)
	else:raio_eco_alto(q,r)
	if fase>=.04:
		var guia:=Vector2(q.x,minf(pe-159.,q.y-r-44.) if baixo else maxf(pe-86.,q.y+r+43.))
		sinal_pulo(guia,baixo,MEL if baixo else MUSGO)

func nevoa_fuga(p:Vector2,u:float)->void:
	var op:=smoothstep(.0,.24,u)*(1.-smoothstep(.60,.99,u))
	for i in 14:
		var a:=i*2.4+u*3.15
		var q:=p+Vector2(cos(a)*(56.+94.*u),-u*(i%4)*26.-26.+17.*sin(a))
		luz(q,71.+i*4.,Color("879fcb"),op*.38,.38)
	for i in 3:
		var t:=fposmod(u*1.8+.333*i,1.)
		espuma(p+Vector2(0,t*13.),93.+257.*t,7.,rel*.87+i,op*(1.-t)*.68)
	luz(p,137.,AZUL,.51*op,.114)


func ilha(b,n:float,pos:Vector2,altura:float,saindo:float,magia:float,fuga:float)->Vector2:
	var sinal:bool=b.rota.fim_janela>=0. or saindo>0.
	var tempo:float=rel-b.rota.brilho
	var janela:=pos-Vector2(0,altura*(1.-SOLEIRA))
	var luzinha:=pos-Vector2(0,altura*.744)
	var p:=janela-Vector2(0,altura*.132)
	var apoio:=pos-Vector2(0,altura*.049)
	var espuma_ilha:=apoio+Vector2(0,altura*.337)
	var op:=1.-smoothstep(.31,.81,fuga)
	var fachada:=Color("9caad5").lerp(Color("ffeadd"),n).lerp(Color("65799e"),smoothstep(.06,.48,fuga))
	fachada.a=op
	if op<=.001:return janela
	luz(espuma_ilha,altura*.48,AZUL,.22*op,.15)
	peca("mar",ILHA,apoio,altura*.37,.0,false,Color("9db4d4",op),Vector2(.5,0))
	if fuga<=.0:estela(espuma_ilha,altura*.65,NEVE)
	else:espuma(espuma_ilha,altura*.65,6.,rel,op*.53)
	sombra_piso(pos,altura*.51,.94*op)
	peca("janela",Rect2(0,0,1024,1536),pos,altura,0.,false,fachada,Vector2(.5,1.))
	var aceso:=1.-smoothstep(.02,.36,fuga)
	estrela(luzinha,altura*.096,MEL,.69*aceso)
	var intensidade:=smoothstep(.32,1.,n)
	for lado in [-1.,1.]:
		var lamparina:=pos+Vector2(.162*lado,-.605)*altura
		luz(lamparina,altura*.117,MEL.lerp(Color("ff3410"),intensidade),(.38+.26*intensidade+.072*cos(rel*7.))*aceso)
	luz(p,altura*.178,AZUL if sinal else ROXO,(.30 if sinal else .10)*aceso)
	guardiao_eco(janela,altura,n,tempo,b.rota.positivo,maxf(saindo,smoothstep(.0,.37,fuga)),magia)
	if sinal or tempo<.92:
		var tinta:=AZUL if sinal or b.rota.positivo else RUBI
		var forca:=1. if sinal else 1.-smoothstep(.46,.92,tempo)
		for k in 2:
			var u:=fposmod(rel*.85+k*.5,1.)
			var raio_eco:=altura*(.153+u*.172)
			var tom:=Color(tinta,.72*(1.-u)*forca)
			arco(p,raio_eco,-1.27,1.27,tom,1.7)
			arco(p,raio_eco,PI-1.27,PI+1.27,tom,1.7)
	if sinal:
		var entrada:=smoothstep(.035,.45,saindo)
		estrela(janela-Vector2(0,altura*.012),altura*.13,AZUL,.91*(1.-entrada))
		linha(janela-Vector2(altura*.13,0),janela+Vector2(altura*.13,0),Color(AZUL,.95*(1.-entrada)),3.)
		if entrada>.0:estrela(p,altura*.105,AZUL,entrada)
		if saindo==0.:sinal_pulo(p-Vector2(0,altura*.161),true,NEVE)
	return janela

# Dois vãos do tabuleiro por pórtico. O fim da ponte fica sem arcos
# altos para enquadrar a janela, mesmo quando a câmera abre no salto.
const VAO_ECO=372.
const PORTICO_ECO=Rect2(0,0,1774,847)
const TRILHO_ECO=Rect2(617,814,540,32)

static func primeiro_portico(origem:float)->float:
	return ceilf((origem+1210.)/VAO_ECO)*VAO_ECO

func portico_eco(centro:Vector2)->void:
	var escala:=VAO_ECO*2./PORTICO_ECO.size.x
	var topo:=centro-Vector2(0,847.*escala)
	var bronze:=Color("897c9d")
	for lado in [-1.,1.]:
		var pe:=centro+Vector2(358.*lado,-22.)*escala
		sombra_piso(pe,131.)
	peca("portico",PORTICO_ECO,centro,847.*escala,0.,false,bronze,Vector2(.5,1))
	for lado in [-1.,1.]:
		var lanterna:=topo+Vector2(361.*lado,436.)*escala
		var op:=.79+.071*sin(rel*6.+lado)+.043*sin(rel*11.23)
		luz(lanterna,65.,MEL,op*.67)
		estrela(lanterna,12.,MEL,op*.91)
		luz(centro+Vector2(358.*lado,-38.)*escala,46.,MEL,.26,.20)
	luz(topo+Vector2(0,318.)*escala,21.,MEL,.44)

func guarda_corpo_eco(area:Rect2,d:float,rota,pe:float,limite:float)->void:
	var inicio:=primeiro_portico(rota.origem)
	for j in rota.porticos:
		var x:float=inicio+VAO_ECO*j-d
		if x+VAO_ECO>limite or x<area.position.x-VAO_ECO or x>area.end.x+VAO_ECO:continue
		portico_eco(Vector2(x,pe+1.))
	# A mesma grade de vãos registra os cunhos, as correntes e as chapas do piso.
	var a:=floori((area.position.x+d-inicio)/VAO_ECO)
	var z:=ceili((minf(limite,area.end.x)+d-inicio)/VAO_ECO)
	for i in range(a,z+1):
		var x:=inicio+i*VAO_ECO-d
		if x>limite-18. or i in rota.porticos or i+1 in rota.porticos or i-1 in rota.porticos:continue
		var q:=Vector2(x,pe+1.)
		if (i<9 and posmod(i,3)==0) or (i>=12 and posmod(i,13) in [3,9]):
			peca("usina",LAMPIAO,q,156.,0.,false,Color("bda3b1"),Vector2(.5,1.))
			estrela(q-Vector2(0,128),14.,MEL,.82)
		else:
			peca("portico",Rect2(19,704,102,132),q-Vector2(0,4.),45.,0.,false,Color("897993"),Vector2(.5,1.))
		if i+2 in rota.porticos or x+VAO_ECO>limite-18.:continue
		var ant:=q+Vector2(0,-33.)
		for elo in range(1,17):
			var u:=elo/16.
			var seg:=q+Vector2(u*VAO_ECO,-33.+75.*u*(1.-u))
			linha(ant,seg,Color("0d0b1b"),3.6)
			linha(ant-Vector2(0,1.3),seg-Vector2(0,1.3),Color("6c5d6b"),.91)
			ant=seg


func margem(g,b,area:Rect2,d:float,pe:float,avanco:=0.,limite:=9999.)->Vector2:
	var r=b.rota
	var n:float=r.proximidade
	var aproximar:=smoothstep(.0,1.,n)
	panorama(area,3,d-r.origem)
	var agua:float=nivel_agua(area,3)
	var centro:float=area.get_center().x
	canal_vivo(area,d-r.origem,agua,pe)
	var dist:float=r.no_canal/1276.
	var afastar:=sin(PI*clampf((rel-r.brilho)/1.18,0.,1.)) if not r.positivo else 0.
	var deriva:=sin(dist)*62.*(1.-n)+afastar*94.
	var x:float=lerpf(area.end.x-143.,centro+area.size.x*.18,aproximar)+deriva-169.*avanco
	var h:=lerpf(190.,486.,aproximar)+345.*avanco-60.*afastar
	var base_ilha:=Vector2(x,lerpf(agua+10.,pe-29.,aproximar)+88.*avanco)
	var fuga:float=r.forca_fuga(rel)
	if fuga>.0:
		var distancia:=smoothstep(.0,.74,fuga)
		h*=1.-.62*distancia
		base_ilha=base_ilha.lerp(Vector2(area.end.x-area.size.x*.22,agua+2.),distancia)
	var tiro:Dictionary=r.poder_atual()
	var fase:float=-2. if tiro.is_empty() else r.etapa_tiro(tiro)
	var acesso:=ilha(b,n,base_ilha,h,avanco,fase,fuga)
	if fuga>.0:nevoa_fuga(base_ilha+Vector2(0,h*.25),fuga)
	# Névoa e pilares em planos diferentes fazem a torre entrar e sair de vista.
	for i in 9:
		var mx:=fposmod(179.*i-d*.28-rel*25.,area.size.x+352.)+area.position.x-176.
		luz(Vector2(mx,agua+52.+26.*sin(i+rel)),222.,Color("8ec0dc"),.19,.23)
	guarda_corpo_eco(area,d,r,pe,limite)
	if not tiro.is_empty():poder_canal(acesso,h,pe,tiro,fase)
	chuva(201,area,.29)
	return acesso

func piso(area:Rect2,pe:float,d:float,ponte:bool,limite:float=9999.)->void:
	var largura:=VAO_ECO if ponte else 494.
	var x:=floorf((area.position.x+d)/largura)*largura-d
	while x<minf(area.end.x,limite):
		var tam:=minf(largura,limite-x)
		if ponte:
			c.draw_texture_rect_region(tex.usina,Rect2(x,pe-5.,tam+.8,159),Rect2(422,532,tam/largura*408.,192))
			# Chapa contínua embutida sob os apoios, inclusive no último vão cortado.
			var trilho:=Rect2(TRILHO_ECO.position,Vector2(TRILHO_ECO.size.x*tam/largura,TRILHO_ECO.size.y))
			c.draw_texture_rect_region(tex.portico,Rect2(x,pe-8.,tam+.5,16.),trilho,Color("897c9d"))
			linha(Vector2(x,pe),Vector2(x+tam,pe),Color("96d5e8"),2.)
			linha(Vector2(x,pe+5.),Vector2(x+tam,pe+5.),Color("253549"),4.)
			if tam>50.:
				var q:=Vector2(x+32.,pe+30.)
				disco(q,5.,MEL)
				luz(q,21.,MEL,.78)
		else:
			c.draw_texture_rect_region(tex["sinal-pisos"],Rect2(x,pe-2,tam+.7,62),Rect2(56,765,1422*tam/largura,151))
			c.draw_texture_rect_region(tex["sinal-pisos"],Rect2(x,pe+60,tam+.7,85),Rect2(57,487,1422*tam/largura,140),Color("787390"))
			linha(Vector2(x,pe),Vector2(x+tam,pe),AZUL,2.5)
		x+=largura
	if ponte and limite>area.position.x and limite<area.end.x+48.:
		c.draw_texture_rect_region(tex.usina,Rect2(limite-45.,pe+6.,45.,145.),Rect2(774,555,49,175))

func passarela(g)->void:
	usar(g,g.foreground_canvas,g.runner.elapsed)
	var r=g.torre.rota
	var pe:float=g.runner.FLOOR
	var s=g.scenery
	var area:=Rect2(s.view_left,s.view_top,s.view_right-s.view_left,s.view_bottom-s.view_top)
	piso(area,pe,g.runner.world_px,r.canal)
	if not r.canal and g.runner.city_signals.size()==2:
		var final:=Vector2(g.runner.ANCHOR+r.fim-g.runner.world_px,pe)
		if final.x<area.end.x+70.:
			var base:=final+Vector2(256.,-6.)
			painel_montado(base)
			var vigia:=final+Vector2(479.,1.)
			luz(vigia,98.,BREU,.9,.1)
			peca("cena-vigia",Rect2(978,456,287,418),vigia,176.,.017*sin(rel*5.),true,BRANCO,Vector2(.5,1.))
	for o in r.objetos:
		if o.at<area.position.x-324. or o.at>area.end.x+350.:continue
		var p:=Vector2(o.at,pe)
		var alto:bool=o.alto
		var a:String=o.alvo
		if a in ["gap","bomb","crate"]:continue
		var tempo:float=rel-o.instante
		var q:=p-Vector2(0,227. if alto else 68.)
		var info:=a in ["contato","fusivel"]
		if o.has("voo"):
			if o.feito:
				var explosao:=Vector2(g.runner.ANCHOR,pe-(57. if alto else 215.))
				faiscas(explosao,tempo,MEL if alto else RAIO_ECO,117.,23)
				if tempo<.38:luz(explosao,104.,MUSGO if o.ok else RUBI,.57*(1.-tempo/.38))
				continue
			if o.at-g.runner.ANCHOR>o.voo+o.carga:continue
		if o.feito and tempo<.72:
			faiscas(q if info else p-Vector2(0,73),tempo,MUSGO if o.ok else RUBI,132.,24)
			if not o.ok and not info:
				var z:=p-Vector2(-tempo*151.,79.)
				luz(z,116.,RUBI,.5*(1.-tempo/.72))
				for j in 5:
					var k:=TAU*j/5.+rel*4.
					if tempo<.36:raio(z+Vector2.from_angle(k)*32.,z+Vector2.from_angle(k+.37)*(97.+sin(rel*8.)*21.),AZUL,.86,11.)
			if o.ok and info:
				var u:=smoothstep(.0,.56,tempo)
				var flash:=q-Vector2(-u*184.,u*235.)
				if a=="fusivel":peca("relogio",FUS,flash,maxf(1.,84.*(1.-u)),TAU*u)
				estrela(flash,88.*(1.-u),AZUL)
		if info and o.feito:continue
		if o.feito and not o.ok and a=="caixa":continue
		match a:
			"contato":ponto_de_contato(q,alto)
			"fusivel":fusivel(g,q,false)
			"bobina":
				transformador(p,not o.feito or o.ok)
				if not o.feito:sinal_pulo(p-Vector2(0,229),true,MEL)
			"caixa":
				sapata(p,110.)
				peca("usina",CARGA,p-Vector2(0,6),103.,0.,false,BRANCO,Vector2(.5,1))
				if not o.feito:sinal_pulo(p-Vector2(0,168),true,MEL)
			"arco":
				suspenso(p,not o.feito or o.ok)
				if not o.feito:sinal_pulo(p-Vector2(0,81),false,MUSGO)
			"onda":
				onda_viva(p,tempo if o.feito else -1.)
				if not o.feito:sinal_pulo(p-Vector2(0,199),true,MEL)
		if not o.feito and alto and not info:
			var alvo:=p-Vector2(g.runner.speed*.49,5.)
			var w:float=g.runner.speed*.123
			var dentro:=absf(alvo.x-g.runner.ANCHOR)<w
			linha(alvo-Vector2(w,0),alvo+Vector2(w,0),MUSGO if dentro else Color(MEL,.67),4.)
			if dentro:luz(alvo,w,MUSGO,.7,.16)

func hud_rota(g,view:Rect2)->void:
	var b=g.torre
	var r=b.rota
	usar(g,g,g.runner.elapsed)
	if b.dano>.0:
		luz(Vector2(view.position.x,360),244.,RUBI,b.dano,3.)
		luz(Vector2(view.end.x,360),244.,RUBI,b.dano,3.)
	var y:=view.end.y-53.
	var cor:=MUSGO if r.canal else AZUL
	var p:=Vector2(view.position.x+236,y)
	faixa(p,424.,74.,cor,.94)
	var f:int=g.runner.city_signals.size()
	if r.canal:
		texto("ECO DA TORRE",p+Vector2(-121.,-6.),18,MEL)
		var risco:int=r.erros_restantes()
		var aviso_erros:="ERROS %d/%d" % [r.falhas,r.limite_erros]
		if risco==1:aviso_erros="ÚLTIMA CHANCE"
		if risco<=1:luz(p+Vector2(38,-12),99.,RUBI,.32+.12*sin(rel*6.),.25)
		texto(aviso_erros,p+Vector2(39,-6),16 if risco==1 else 17,RUBI if risco<=1 else Color("ffaf8c"))
		texto("%d / %d" % [r.marco,r.meta],p+Vector2(158.,-5.),19,NEVE)
		var w:float=383./r.meta
		for j in r.meta:
			var q:=p+Vector2(-191.+w*j,7.)
			c.draw_rect(Rect2(q,Vector2(w-4,12)),Color("443555"))
			var t:float=clampf(r.proximidade*r.meta-j,0,1)
			if t>.001:c.draw_rect(Rect2(q,Vector2((w-4.)*t,12)),cor if j<r.marco else RUBI)
			if j<r.marco:linha(q,q+Vector2(w-4.,0),NEVE,1.7)
	else:
		var indice:int=r.trecho()
		var no_tunel:bool=g.runner.world_px>=r.entrada
		var de:float=r.entrada if no_tunel else r.inicio
		var ate:float=r.saida if no_tunel else r.entrada
		var parte:=clampf((g.runner.world_px-de)/maxf(ate-de,1.),0.,1.)
		var restante:=ceili(maxf(.0,ate-g.runner.world_px)/30.)
		var x0:=p+Vector2(-194.,29.)
		linha(x0,x0+Vector2(388,0),Color("453b59"),4.)
		if parte>0.:linha(x0,x0+Vector2(388*parte,0),MEL if no_tunel else cor,4.)
		estrela(x0+Vector2(388*parte,0),8.,cor)
		var nome:String=r.NOMES[indice].to_upper()
		if no_tunel:nome="TÚNEL %d · "%g.runner.tunnel_number()+(["TURBINAS","RELÉS","PAINEL" if f==2 else "BOBINAS"][indice])
		texto("%d/3   %s" % [indice+1,nome],p+Vector2(-40.,-9.),17,cor)
		texto("%d m"%restante,p+Vector2(153.,-9.),17,MEL)
		texto("VOLTA  %02d"%r.volta,p+Vector2(-129.,16.),16,NEVE)
		texto("FUSÍVEIS  %d/2"%f,p+Vector2(35.,16),17,MEL)
		for j in 2:
			peca("relogio",FUS,p+Vector2(146.+27*j,10),29.,0.,false,BRANCO if j<f else Color("504466"))
	var msg:=""
	var tom:=NEVE
	var proximo:Dictionary={}
	for o in r.objetos:
		if not o.feito:
			proximo=o
			break
	if r.canal and r.fugindo():
		msg="A torre sumiu na névoa." if r.forca_fuga(rel)>.66 else r.aviso
		tom=RUBI
	elif r.canal and r.disponivel>=.0:
		msg="Salte pra janela!" if r.fim_janela>=0. else "Eco completo. Espere a badalada."
		tom=MUSGO if r.fim_janela>=0. else MEL
	elif r.canal and not r.poder_atual().is_empty():
		msg="Brasa rasteira. Pule!" if proximo.alto else "Raio alto. Fique no chão!"
		tom=MEL if proximo.alto else MUSGO
	elif not proximo.is_empty() and not proximo.has("voo") and proximo.at<g.runner.ANCHOR+g.runner.speed*1.54:
		match str(proximo.alvo):
			"arco":msg="Descarga alta. Fique no chão!";tom=MUSGO
			"contato":msg="Contato azul. Salte!" if proximo.alto else "Contato azul. Passe no chão!";tom=AZUL
			"fusivel":
				msg="Salte até o fusível!" if proximo.alto else "Pegue o fusível no chão!"
				tom=MEL
				if not r.alimentado:msg="Campo ativo. Tente na próxima volta.";tom=RUBI
			"onda":msg="Salte sobre a onda!";tom=MEL
			_:msg="Salte na marca!";tom=MEL
	elif rel<r.aviso_fim:
		msg=r.aviso
		tom=MUSGO if r.positivo else RUBI
	elif r.canal:
		if r.erros_restantes()==1:
			msg="Mais um erro e ele escapa!"
			tom=RUBI
		elif r.falhas==0 and r.marco==0:msg="Com %d erros, a torre desaparece." % r.limite_erros
		else:msg="Cada desvio aproxima a torre."
	elif g.runner.world_px>=r.entrada:
		msg="Siga até a saída!" if f<2 else "O Vigia está no painel."
	elif r.entrada-g.runner.world_px<g.runner.speed*3.:
		msg="Túnel adiante!"
	elif r.trecho()==2:
		if r.tem_fusivel:msg="Vá ao painel!" if f==2 else "Na próxima volta, inverta a altura."
		elif r.contato_lido:msg="Outra volta pra tentar." if g.runner.world_px>r.proxima_peca or not r.alimentado else "O campo se abriu!"
		else:msg="Ative o contato antes do fusível."
	elif r.trecho()==1:msg="No próximo setor, procure o contato azul."
	else:msg="Um fusível a cada três setores." if f==0 else "Na segunda coleta, inverta a altura."
	var caixa:=Vector2((view.position.x+467.+view.end.x)*.5,y+2.)
	var largura:=clampf(fala.get_string_size(msg,0,-1,22).x+84.,410.,view.size.x-517.)
	faixa(caixa,largura,55.,tom,.95)
	texto(msg,caixa+Vector2(0,8.),22,tom,1,3)
	if r.fim_janela>=0.:
		var fracao:float=clampf((r.fim_janela-b.t)/[1.76,1.32,.98][b.grau],0.,1.)
		linha(caixa-Vector2(largura*.44,-20.),caixa+Vector2(largura*.44*(2.*fracao-1.),20.),MUSGO,3.4)
	if r.canal and b.t<.44:c.draw_rect(view,Color(BREU,1.-smoothstep(.0,.44,b.t)))
	if not r.canal and f==2 and r.fim-g.runner.world_px<83.:
		c.draw_rect(view,Color(BREU,.97*(1.-smoothstep(.0,83.,r.fim-g.runner.world_px))))

func salto_ilha(g,b)->void:
	var t:float=b.t
	var v:=smoothstep(.0,1.71,t)
	rel=g.runner.elapsed+t
	var d:float=g.runner.world_px+375.*t
	var chao:=590.+133.*v
	var limite:=670.-375.*t
	var ponto:=margem(g,b,TELA,d,chao,v,limite)
	piso(TELA,chao,d,true,limite)
	for i in range(mini(11,b.nomes.size())-1,-1,-1):
		var u:=clampf((t-i*.036)/1.26,0.,1.)
		if u>=1.:continue
		var de:=Vector2(340.-i*32.,chao-(574.-b.saida_y))
		var a:Vector2=de.lerp(ponto,u)-Vector2(0,174.*4.*u*(1.-u))
		g.actor.paint(c,b.nomes[i],a,(157.-i*2.)*(1.-.33*u),rel*1.68+i*.21,"rise" if u<.5 else "fall",rel,0.,Color(1,1,1,1.-smoothstep(.8,1.,u)))
	luz(ponto-Vector2(0,86),263.*v,AZUL,.65*v)
	c.draw_rect(TELA,Color(BREU,smoothstep(1.39,1.86,t)))

