extends RefCounted
## Camadas distantes de Sinal nos Telhados. A distância controla as entradas.
## A animação local usa o relógio da corrida e para junto com ela.
const Arte = preload("res://scripts/avenue_art.gd")
const EXTENSAO := 921.2121
const MEL := Color("ffbc63")
const GELO := Color("9ce8ff")
const COBRE := Color("e88549")
# Metro central, nome, entrada, saída, posição relativa, deslocamento por metro,
# altura de referência, camada (0 atrás dos prédios, 1 antes das figuras próximas).
const ENCONTROS := [
	[41,"luneta",0,74,.555,.369,-13.6,85.,1],
	[157,"anhanga",82,243,.690,.848,-6.95,241.,0],
	[215,"saci",183,239,.630,.423,22.2,79.,1],
	[318,"sino",291,350,.689,.347,-20.3,86.,1],
	[442,"enxame",426,474,.598,.392,-25.2,36.,1],
	[524,"aviador",498,558,.652,.348,-18.95,87.,1],
	[726,"observatorio",639,815,.652,.777,-7.37,291.,0],
	[951,"cabana",899,995,.677,.548,-14.24,116.,1],
	[1048,"escafandro",972,1139,.648,.987,-6.3,336.,0],
	[1189,"icaro",1140,1223,.601,.364,15.6,94.,1],
	[1301,"baleia",1229,1399,.620,.413,-7.24,188.,0],
	[1418,"boitata",1387,1466,.582,.376,18.9,99.,1]]
const DISTANTES := {
	"guardioes":[Rect2(11,39,378,350),Rect2(411,36,378,353),Rect2(811,25,378,364),Rect2(57,411,285,378),Rect2(434,411,331,378),Rect2(846,411,307,378)],
	"mares":[Rect2(11,121,378,268),Rect2(411,83,378,306),Rect2(811,116,378,273),Rect2(26,411,347,378),Rect2(455,411,289,378),Rect2(834,411,331,378)],
	"aviadores":[Rect2(11,11,201,202),Rect2(235,11,201,202),Rect2(459,11,202,202),Rect2(22,235,179,202),Rect2(235,314,202,123),Rect2(459,278,202,159)],
	"alturas":[Rect2(29,11,166,202),Rect2(253,11,166,202),Rect2(477,11,166,202),Rect2(20,235,184,202),Rect2(235,281,202,156),Rect2(459,289,202,148)],
	"lendas":[Rect2(52,11,196,278),Rect2(333,11,233,278),Rect2(656,11,187,278),Rect2(30,311,240,278),Rect2(350,311,200,278),Rect2(635,311,230,278)],
}
const ABA := [0,1,2,1]
var vis:Rect2
var t:float
var d:float
var c:Node2D

func preparar(texturas:Dictionary) -> void:
	for k in DISTANTES:
		texturas[k]=Arte.picture("distancia-"+str(k))

static func nevoa(m:float,e:Array) -> float:
	if m<=e[2] or m>=e[3]:return 0.
	var dura:float=minf(18.,(e[3]-e[2])*.16)
	return smoothstep(e[2],e[2]+dura,m)*(1.-smoothstep(e[3]-dura,e[3],m))

static func ponto(r:Rect2,metros:float,e:Array) -> Vector2:
	# Conserva a passagem entre as mesmas torres em telas mais largas.
	var x:float=e[4]+(metros-e[0])*e[6]/EXTENSAO
	var y:float=r.position.y+r.size.y*e[5]
	if e[8]==0:y+=.22*(135.-r.position.y)
	return Vector2(r.position.x+r.size.x*x,y)

func pintar(a,plano:int) -> void:
	d=a.d
	t=a.t
	vis=a.vis
	c=a.c
	for e in ENCONTROS:
		if e[8]!=plano:continue
		var op:=nevoa(d,e)
		if op<.005:continue
		var p:=ponto(vis,d,e)
		if p.x<vis.position.x-342. or p.x>vis.end.x+342.:continue
		var m:float=d-e[0]
		var h:float=e[7]
		match e[1]:
			"luneta":luneta(a,p,h,m,op)
			"anhanga":anhanga(a,p,h,m,op)
			"saci":saci(a,p,h,m,op)
			"sino":sino(a,p,h,m,op)
			"enxame":enxame(a,p,h,m,op)
			"aviador":aviador(a,p,h,m,op)
			"observatorio":observatorio(a,p,h,m,op)
			"cabana":cabana(a,p,h,m,op)
			"escafandro":escafandro(a,p,h,m,op)
			"icaro":icaro(a,p,h,m,op)
			"baleia":baleia(a,p,h,m,op)
			"boitata":boitata(a,p,h,m,op)
	c=null

func pose(a,chave:String,f:int,p:Vector2,h:float,cor:Color,ancora:Vector2,ang:=0.,espelho:=false) -> void:
	a.recorte(chave,DISTANTES[chave][f],p,h,cor,ang,espelho,ancora)

func ponto_de_luz(a,p:Vector2,cor:Color,r:float,op:float) -> void:
	a.halo(p,r,cor,.69*op)
	a.halo(p,r*.38,cor,.87*op)
	c.draw_circle(p,maxf(1.,r*.057),Color(cor.lightened(.55),.88*op),true,-1.,true)

func fulgor(a,p:Vector2,r:float,cor:Color,op:float) -> void:
	a.halo(p,r*2.8,cor,.55*op)
	for q in [Vector2(r,0),Vector2(0,r*1.37)]:
		c.draw_line(p-q,p+q,Color(cor,op),1.1,true)

func anhanga(a,p:Vector2,h:float,m:float,op:float) -> void:
	# O focinho baixa atrás dos telhados. O brilho acompanha o olho em cada pose.
	var ciclo:=fposmod(m+7.,43.)
	var f:=0 if ciclo<13. else (1 if ciclo<23. else (0 if ciclo<31. else 2))
	var k:float=[1.,.982,1.013][f]
	var ancora:Vector2=[Vector2(.54,1),Vector2(.546,1),Vector2(.53,1)][f]
	var olho:Vector2=[Vector2(-.376,-.765),Vector2(-.461,-.526),Vector2(-.37,-.794)][f]
	var centro:=p+Vector2(0,-h*.48)
	p.y+=3.3*sin(m*.49)
	a.halo(centro,h*.86,Color("738dff"),.39*op)
	pose(a,"guardioes",f,p,h*k,Color(Color("9ec9fa"),.91*op),ancora)
	ponto_de_luz(a,p+olho*h,MEL,21.,op)
	for i in 13:
		var u:=fposmod(.711*i+.29*t,1.)
		var q:=p+h*Vector2(.30+.63*u+.061*(i%3),-.58-.082*sin(5.*u+i*1.21)-.28*u)
		fulgor(a,q,1.6+i%3,GELO,op*sin(u*PI)*.81)
	# A bruma atenua as patas antes da sobreposição das fachadas.
	a.halo(p-Vector2(0,h*.15),h*1.27,Color("42588f"),op*.73,.45)
	quarteirao(a,false,op)

func observatorio(a,p:Vector2,h:float,m:float,op:float) -> void:
	var passo:=fposmod(m+4.,32.)
	var f:int=[0,1,0,2][floori(passo/8.)]
	var cx:float=[.516,.40,.453][f]
	var k:float=[1.,.991,1.005][f]
	p.y+=4.8*cos(m*PI/8.)
	var lente:=p+Vector2(-.114,-.659)*h
	var alvo:=lente+Vector2(-103.+107.*sin(t*1.42),h*.80)
	# O facho se perde na névoa antes da primeira linha de telhados.
	for i in 3:
		var v:=Vector2(63.-16.*i,0.)
		c.draw_polygon(PackedVector2Array([lente,alvo-v,alvo+v]),PackedColorArray([Color(MEL,.165*op),Color(MEL,0.),Color(MEL,0.)]))
	a.halo(lente,161.,MEL,.25*op)
	pose(a,"mares",f+3,p,h*k,Color(Color("d3bdc3"),op),Vector2(cx,1.))
	ponto_de_luz(a,lente,MEL,42.,op*(.88+.12*cos(t*5.4)))
	a.halo(p-Vector2(0,h*.18),h*.79,Color("a9565e"),.46*op,.39)
	for j in 5:
		var u:=fposmod(.2*j+t*.58,1.)
		a.halo(p+Vector2((1.-float(j%2)*2.)*(53.+u*41.),-45.-u*91.),47.+14.*u,Color("f79769"),.14*sin(u*PI)*op)

func cabana(a,p:Vector2,h:float,m:float,op:float) -> void:
	pouso(a,p,m,op)
	var ciclo:=t*1.1
	var f:int=[0,1,2,1][floori(ciclo*4.)%4]
	var eixo:float=[.554,.465,.61][f]
	var ang:=.075*sin(ciclo*TAU)
	p.y+=.8-7.*pow(sin(TAU*ciclo),2.)
	var alt:float=h*[1.,1.02,1.][f]
	var centro:=p+Vector2(0.,-alt*.602)
	var chamine:=centro+Vector2(.182,-.316).rotated(ang)*h
	for j in 6:
		var u:=fposmod(.167*j+t*.70,1.)
		a.halo(chamine+Vector2(42.*u+sin(t*4.+u*6.)*5.,-71.*u),9.+u*22.,Color("c9b5de"),.54*(1.-u)*op)
	pose(a,"lendas",3+f,centro,alt,Color(Color("c6abca"),op),Vector2(eixo,.398),ang)
	for j in [-1.,1.]:
		a.halo(centro+Vector2(-.054+.075*j,.011).rotated(ang)*h,12.,MEL,op*.73)

func escafandro(a,p:Vector2,h:float,m:float,op:float) -> void:
	var f:=2 if m>=-8. and m<12. else (1 if m>=-19. and m<22. else 0)
	var k:float=[1.,.97,.986][f]
	var ancora:Vector2=[Vector2(.505,1),Vector2(.564,1),Vector2(.574,1)][f]
	p.y+=5.*cos(t*2.)+17.*(1.-smoothstep(-46.,-20.,m))
	var luz:Vector2=[Vector2(-.17,-.818),Vector2(-.246,-.763),Vector2(-.206,-.817)][f]
	var lente:=p+luz*h
	var mar:=Color("60e4ce")
	a.halo(lente,196.,Color("6381d3"),.43*op)
	pose(a,"guardioes",3+f,p,h*k,Color(Color("bfb5d2"),.955*op),ancora)
	ponto_de_luz(a,lente,mar,32.,op*(.82+.18*sin(t*5.)))
	a.halo(lente+Vector2(17,6),52.,mar,.24*op)
	# As bolhas saem atrás do capacete e derivam em direção aos fios.
	for i in 15:
		var u:=fposmod(i*.341+t*(.46+.05*(i%4)),1.)
		var q:=lente+Vector2(52.+u*(29.+i*3.7)+8.*sin(6.*u+i),13.-u*(138.+25.*sin(i)))
		var raio:=1.5+(i%5)*u*1.77
		var al:=op*.64*sin(PI*u)
		c.draw_circle(q,raio,Color(mar,al),false,1.,true)
		c.draw_arc(q,raio*.75,-2.9,-1.43,7,Color(GELO,al),1.35,true)
		a.halo(q,raio*2.,mar,al*.47)
	a.halo(p-Vector2(0,h*.3),h,Color("705994"),.51*op,.34)
	quarteirao(a,true,op)

func baleia(a,p:Vector2,h:float,m:float,op:float) -> void:
	var f:int=ABA[floori(t*4.35)%4]
	var ang:=.093*sin(t*1.38)
	# A barbatana se move sem mudar o tamanho do corpo ou a posição dos mastros.
	var campo:Rect2=DISTANTES.mares[f]
	var largura:=h*1.39
	var altura:=largura*campo.size.y/campo.size.x
	p.y+=14.*cos(t*1.34)-21.*cos(m*.046)
	var olho:=p+Vector2(-.215*largura,.017*largura).rotated(ang)
	var nivel:float=[.544,.49,.542][f]
	a.halo(p,largura*.84,Color("af88d9"),.32*op,.65)
	for i in 20:
		var u:=fposmod(.217*i+.23*t,1.)
		var pos:=p+Vector2(83.+177.*u,37.*cos(i*5.4+u*2.38)-44.*u+13.)
		fulgor(a,pos,1.1+i%4,Color("a5daff"),.83*op*sin(PI*u))
	pose(a,"mares",f,p,altura,Color(Color("d5c8ff"),op*.96),Vector2(.50,nivel),ang)
	ponto_de_luz(a,olho,MEL,20.,op)
	a.halo(p+Vector2(.151,-.034).rotated(ang)*largura,17.,MEL,op*(.57+.22*cos(t*4.8)))


# Fileira de prédios à frente das pernas. A posição segue a cidade e independe do monstro.
func quarteirao(a,torres:bool,op:float) -> void:
	var passo:=253.
	var off:=d*8.24
	var y:=vis.end.y+4.
	var tom:=Color("716395") if torres else Color("5973a6")
	for i in range(floori((vis.position.x+off)/passo)-1,ceili((vis.end.x+off)/passo)+2):
		var x:=i*passo-off
		var alto:=196.+12.*cos(3.62*i)
		var idx:=3 if torres else posmod(i,2)
		a.recorte("silhuetas",a.PERFIL[idx],Vector2(x,y),alto,Color(tom,op),0.,i%2==0)

func pouso(a,p:Vector2,m:float,op:float) -> void:
	var teto:=p+Vector2(m*2.58,0)
	var uv:Rect2=a.CELULAS.rua[1]
	var altura:=240.
	var larg:=altura*uv.size.x/uv.size.y
	var centro:=teto+Vector2(0,altura)
	var tom:=Color(Color("766899"),op)
	if centro.y<vis.end.y+1.:
		var fonte:=Rect2(uv.position+uv.size*Vector2(.067,.646),uv.size*Vector2(.866,.348))
		c.draw_texture_rect_region(a.tex.rua,Rect2(centro.x-larg*.433,centro.y-4.,larg*.866,92.),fonte,tom)
	a.recorte("rua",uv,centro,altura,tom)
	var lado:=Vector2(larg*.445,0.)
	c.draw_line(teto-lado,teto+lado,Color(Color("292141"),op),4.)
	c.draw_line(teto-lado-Vector2(0,2.),teto+lado-Vector2(0,2.),Color(Color("9181ac"),op),1.4)
	a.halo(p,36.,Color("171029"),op,.15)
	for v in [-1.,1.]:
		var q:Vector2=teto+lado*v
		c.draw_line(q,q-Vector2(0,24.),Color(Color("382238"),op),2.2)
		ponto_de_luz(a,q-Vector2(0,24.),Color("ff7949"),13.,op)


func luneta(a,p:Vector2,h:float,m:float,op:float) -> void:
	var f:=2 if m>=-7. and m<8. else (1 if absf(m)<12. else 0)
	var ang:=.105*sin(t*2.55)
	p.y-=.66*m+10.*cos(t*2.21)
	var cesta:=p+Vector2(0,h*.25).rotated(ang)
	a.halo(p,63.,COBRE,op*.19)
	pose(a,"alturas",f,p,h,Color(Color("e3d6fb"),op),Vector2(.5,.5),ang)
	a.halo(cesta-Vector2(0,15),12.,MEL,(.48+.38*cos(t*9.))*op)
	if f==2:
		var lente:=p+Vector2(-.308,.244).rotated(ang)*h
		fulgor(a,lente,7.,GELO,op*pow(maxf(0.,cos(m*.71)),4))

func saci(a,p:Vector2,h:float,m:float,op:float) -> void:
	var f:int=a.momento(m,[0,1,1,0,2,2,0,1,0,2,2,0],2.85,-17.)
	p.y+=21.*sin(m*.267)-.52*m
	var ang:=.18+.13*sin(m*.41)
	var pe:=p+Vector2(.08,.196).rotated(ang)*h
	for i in 14:
		var u:=fposmod(i*.31+t*.87,1.)
		var g:=i*2.4+t*6.5
		var q:=pe+Vector2(cos(g)*23.-u*u*74.,sin(g)*7.+17.*u+u*u*24.*cos(i*2.8))
		var v:=Vector2(2.9,0).rotated(g)
		c.draw_line(q-v,q+v,Color(MEL if i%2 else GELO,op*(1.-u)),1.85,true)
	a.halo(pe,36.,GELO,.24*op)
	pose(a,"lendas",f,p,h*(.95 if f==1 else 1.),Color(Color("efdefb"),op),Vector2(.5,.5),ang,true)
	for i in 3:
		var u:=fposmod(t*1.8+i*.331,1.)
		var q:=pe+Vector2(-6.*u,18.*u)
		c.draw_set_transform(q,ang,Vector2(1.,.26))
		c.draw_arc(Vector2.ZERO,22.-14.*u,1.+u*TAU,3.92+u*TAU,17,Color(GELO,op*.75*(1.-u)),1.,true)
		c.draw_set_transform(Vector2.ZERO)

func sino(a,p:Vector2,h:float,m:float,op:float) -> void:
	var f:int=ABA[floori(t*7.7)%4]
	var ang:=.15*sin(t*4.8)
	var tam:float=h*[1.,.775,.706][f]
	var asa:Vector2=[Vector2(.31,.54),Vector2(.286,.4),Vector2(.30,.258)][f]
	p.y+=5.*sin(t*11.6)-.74*m
	pose(a,"alturas",3+f,p,tam,Color(Color("c4cde9"),op),asa,ang)
	var bronze:=p+Vector2(.04,.332).rotated(ang)*h
	a.halo(bronze,20.,MEL,.5*op)
	for i in 2:
		var u:=fposmod(t*1.8+.5*i,1.)
		for dir in [0.,PI]:
			c.draw_arc(bronze,14.+u*18.,dir-.36,dir+.36,9,Color(MEL,.67*op*(1.-u)),1.15,true)

func aviador(a,p:Vector2,h:float,m:float,op:float) -> void:
	var f:int=a.momento(m,[0,0,1,1,2,2,2,0,1,2,2,0],2.79,-17.)
	var ang:=.28*cos(m*.16)
	p.y+=20.*sin(m*.16)+42.*exp(-pow((m+.5)/6.2,2.))
	for i in 16:
		var u:=i/16.
		var r:=p+Vector2(29.+108.*u,-4.+14.*u*(sin(t*4.-u*6.)-1.)+sin(i)*4.).rotated(ang)
		a.halo(r,7.+12.*u,Color("ead1c8"),op*(.31-.31*u))
	pose(a,"aviadores",f,p,h,Color(Color("f6d5df"),op),Vector2(.5,.5),ang)
	var q:=p+Vector2(-.477,.074).rotated(ang)*h
	var v:=Vector2(3.*sin(t*47.),19.*cos(t*47.)).rotated(ang)
	c.draw_line(q-v,q+v,Color(MEL,.85*op),2.3,true)
	c.draw_set_transform(q,ang,Vector2(.225,1.))
	c.draw_arc(Vector2.ZERO,18.,0.,TAU,24,Color(Color("f5e2bd"),.44*op),1.4,true)
	c.draw_set_transform(Vector2.ZERO)
	fulgor(a,q,3.5,Color("ffdb90"),op*.69)

func icaro(a,p:Vector2,h:float,m:float,op:float) -> void:
	var f:int=ABA[floori(t*8.9)%4]
	var base:Vector2=[Vector2(.59,.535),Vector2(.62,.447),Vector2(.57,.348)][f]
	var k:float=[1.,.629,.761][f]
	p.y+=7.*sin(t*13.9)-22.*sin(m*.103)
	var ang:=-.14*cos(m*.103)
	for j in 9:
		var u:=fposmod(j*.47+t*.53,1.)
		var q:=p+Vector2(-34.-u*139.,-12.+u*u*81.+16.*sin(u*7.1+j))
		var pluma:=Vector2(3.8,0).rotated(1.28*t+j*1.44)
		var cor:=Color(MEL if j%2 else GELO,op*(1.-u))
		c.draw_line(q-pluma,q+pluma,cor,2.,true)
		a.halo(q,6.,cor,cor.a*.56)
	pose(a,"aviadores",3+f,p,h*k,Color(Color("eed6fc"),op),base,ang)


# Os besouros são desenhados em blocos espelhados. A formação se abre em leque e volta a se fechar.
const CASCO := [0x04,0x02,0x13,0x3f,0x2c,0x3e,0x13,0x01,0x06]
const CARAPACA := [0x00,0x00,0x02,0x03,0x02,0x03,0x01,0x00,0x00]
const ASA_A := [0x20,0x60,0x70,0x70,0x30,0x10,0x00,0x00,0x00]
const ASA_B := [0x00,0x00,0x00,0x20,0x30,0x70,0x60,0x40,0x00]

func besouro(p:Vector2,u:float,cor:Color,op:float,f:int) -> void:
	var lado:Array=ASA_A if f==0 else ASA_B
	var claro:=Color(cor.lightened(.18),op)
	var luz:=Color(Color("ecf9ff"),op)
	var escuro:=Color(Color("29213f"),op)
	for i in 9:
		for j in 7:
			var bit:=1<<j
			if not ((CASCO[i]|lado[i])&bit):continue
			var tom:=escuro if CASCO[i]&bit else claro
			if CARAPACA[i]&bit:tom=claro
			if (i==3 and j==2) or (i==6 and j==0):tom=luz
			var q:=Vector2(j,i-4)*u
			c.draw_rect(Rect2(p+q,Vector2.ONE*(u+.08)),tom)
			if j>0:c.draw_rect(Rect2(p+Vector2(-q.x,q.y),Vector2.ONE*(u+.08)),tom)

func enxame(a,p:Vector2,h:float,m:float,op:float) -> void:
	for j in range(6,-1,-1):
		var fila:=float(ceili(j*.5))
		var lado:=float((j%2)*2-1)
		var u:=m-2.7*fila
		var abre:=smoothstep(-10.,0.,u)*(1.-smoothstep(2.,13.,u))
		var q:=p+Vector2(37.*fila,12.*sin(u*.22)+lado*(13.*fila+36.*abre))
		var tinta:Color=[Color("feb75e"),Color("65c4be"),Color("d497f0"),Color("7eb6e0")][int(fila)]
		var escala:=h*(.081 if j==0 else .054)
		q=q.round()
		a.halo(q,h,tinta,.19*op)
		besouro(q,escala,tinta,.89*op,floori(7.*t+j*.41)%2)

# As articulações da cobra seguem a mesma curva com atraso. A cabeça guia a trilha inteira.
func rastro(p:Vector2,m:float,u:float,h:float) -> Vector2:
	var fase:=m*.20-u*7.
	return p+Vector2(-u*h*2.49,h*(.286*sin(fase)+.134*sin(.45*fase-1.6)+.087*sin(2.3*fase)))

func boitata(a,p:Vector2,h:float,m:float,op:float) -> void:
	var fogo:=Color("f88a40")
	var ponta:=rastro(p,m,0.,h)
	var trilha:=PackedVector2Array()
	for i in 51:trilha.append(rastro(p,m,i/50.,h))
	for i in range(50,0,-1):
		var u:=i/50.
		var q:=trilha[i]
		var escama:=(1.-u*.88)*(1.+.11*sin(i*1.9+t*5.))
		var tom:=Color("d4583e").lerp(Color("ffc059"),.8-.66*u+.14*sin(i*.5+t*6.))
		c.draw_line(q,trilha[i-1],Color(Color("7f363a"),op*.9),16.*escama,true)
		c.draw_line(q,trilha[i-1],Color(tom,.94*op),12.*escama,true)
		c.draw_line(q-Vector2(0,2.*escama),trilha[i-1]-Vector2(0,2.*escama),Color(Color("ffe8a3"),.77*op),2.*escama,true)
		if i%3==0:
			var v:=fposmod(i*.6+t*2.25,1.)
			var fagulha:=q+Vector2(-v*19.,-v*(20.+i%17))
			a.halo(q,23.*escama,fogo,op*.44)
			c.draw_line(fagulha,fagulha+Vector2(3.,-4.),Color(MEL,.77*op*(1.-v)),1.4,true)
	c.draw_set_transform(ponta,(ponta-trilha[1]).angle(),Vector2(1.26,1.26))
	for j in 6:
		var u:=fposmod(j*.44+t*2.2,1.)
		var q:=Vector2(-5.-21.*u,(-2.-j)*1.6)
		c.draw_colored_polygon(PackedVector2Array([q+Vector2(3,6),q+Vector2(-13.*u,-4.-3.*sin(j+t*9.)),q+Vector2(4,-1)]),Color(MEL,op*(1.-u)))
	c.draw_polyline(PackedVector2Array([Vector2(12.,4.),Vector2(22.,5.+cos(t*19.)*2.),Vector2(29.,3.)]),Color(Color("fea465"),op),1.5,true)
	c.draw_line(Vector2(22.,5.+cos(t*19.)*2.),Vector2(27.,10.),Color(Color("f99846"),op),1.2,true)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-19,-12),Vector2(-7,-7),Vector2(-10,-17),Vector2(2,-9),Vector2(14,-5),Vector2(18,3),Vector2(10,7),Vector2(-10,7)]),Color(fogo,op))
	c.draw_polyline(PackedVector2Array([Vector2(-10,-15),Vector2(3,-8),Vector2(13,-5),Vector2(17,2)]),Color(MEL,op),2.,true)
	c.draw_line(Vector2(1,2),Vector2(15,4),Color(Color("932c39"),op),1.2,true)
	c.draw_circle(Vector2(4,-4),3.,Color(Color("54213d"),op))
	c.draw_circle(Vector2(5,-4),1.8,Color(Color("fffab8"),op))
	c.draw_set_transform(Vector2.ZERO)
	a.halo(ponta,39.,fogo,.56*op)

