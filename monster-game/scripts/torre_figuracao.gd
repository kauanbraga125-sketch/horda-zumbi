extends "res://scripts/torre_oficina.gd"
## Figurantes decorativos. Nenhuma dessas rotinas altera a partida ou o sorteio de obstáculos.

const AEREOS=[
	Rect2(22,18,221,111.5),	Rect2(282.5,9,222.5,125),	Rect2(562.5,12.5,158,122.5),
	Rect2(17.5,161.5,209,145),	Rect2(267.5,150.5,235.5,155.5),	Rect2(543,175.5,206.5,119),
	Rect2(16,374.5,238,83),	Rect2(294.5,301.5,175.5,203),	Rect2(533.5,304,216,183),
]
const FUGA=[
	Rect2(5.5,2.5,157,137),	Rect2(203,2.5,82,141),	Rect2(332,1.5,99.5,142),	Rect2(452.5,6.5,150,135.5),	Rect2(639,2.5,91.5,141.5),	Rect2(778,1.5,96,142.5),
	Rect2(3,150.5,164.5,141.5),	Rect2(193.5,151.5,95,144),	Rect2(324,149,104.5,145),	Rect2(452,152.5,154.5,142.5),	Rect2(635,153,97,143.5),	Rect2(776.5,149,97,147.5),
	Rect2(6,297.5,158.5,141.5),	Rect2(185,298,101.5,144.5),	Rect2(330.5,297.5,95.5,145),	Rect2(449.5,298.5,156.5,143.5),	Rect2(635,298.5,97,145),	Rect2(775,297.5,98,146),
]
const CACADORES=[
	Rect2(12.5,6,255.5,95),	Rect2(294,6,245.5,108),	Rect2(572.5,6,225,108),	Rect2(824.5,6,244.5,108),
	Rect2(4,134.5,270,93.5),	Rect2(281,133.5,258,94.5),	Rect2(545.5,136,256.5,94),	Rect2(813.5,129,258.5,102),
	Rect2(20.5,243,242,112.5),	Rect2(316,241.5,192.5,108.5),	Rect2(609.5,241.5,151,114),	Rect2(845,241.5,197,105.5),
]
const SILHUETAS=[
	Rect2(32.5,7.5,124,166.5),	Rect2(209,4,126.5,170),	Rect2(388.5,4,127.5,171),	Rect2(572,4.5,122.5,170.5),
	Rect2(10,209.5,148.5,124),	Rect2(187.5,192,168.5,159.5),	Rect2(374.5,202,158.5,134.5),	Rect2(548.5,201.5,172,129.5),
	Rect2(17,366,147.5,168.5),	Rect2(221.5,364,100,172),	Rect2(378,367.5,148.5,168.5),	Rect2(550,364,160.5,170.5),
]
const TRANSITO=[
	Rect2(23,2,339,165),	Rect2(382,0,361.5,167),
	Rect2(67,168,245,166),	Rect2(370.5,166.5,344.5,167.5),
	Rect2(69,327,203,185),	Rect2(376.5,334.5,345.5,177.5),
]
const COLOSSOS=[
	Rect2(4,33,513,197),	Rect2(553,39,496,191),	Rect2(1093,26,502,204),	Rect2(1635,0,482,230),
	Rect2(0,237,511,255),	Rect2(544,282,510,210),	Rect2(1084,332,512,212),	Rect2(1627,237,513,260),
	Rect2(0,555,527,137),	Rect2(548,527,507,180),	Rect2(1084,561,527,154),	Rect2(1633,528,537,180),
]


# As marcas são distâncias relativas. A rolagem continua em saltos e em
# telas largas. O relógio da fase comanda as poses, luzes, hélices e asas.
const NO_CHAO=Vector2(.5,1.)
const CAMINHO=1487.
const NOITE=Color("b3b0d9")
const FUNDO_AR=Color("a7addb",.91)

static func marca(d:float,tamanho:float)->float:
	return CAMINHO*d/maxf(1.,tamanho)

func holofote(a:Vector2,b:Vector2,raio:float,cor:Color,op:float)->void:
	var lado:=(b-a).orthogonal().normalized()*raio
	var luz1:=Color(cor,op)
	var luz2:=Color(cor,.016)
	c.draw_polygon(PackedVector2Array([a-lado*.043,b-lado,b+lado,a+lado*.043]),PackedColorArray([luz1,luz2,luz2,luz1]))
	luz(b,raio*1.37,cor,op*.81,.24)

func rastro(p:Vector2,rumo:float,h:float,cor:Color,n:int)->void:
	for j in n:
		var t:=fposmod(rel*1.36+j*.317,1.)
		var a:=p+Vector2(-rumo*t*1.57,(.125+.36*t)*sin(j*5.7+rel*3.))*h
		var r:=maxf(.86,h*.038)*(1.-t)
		c.draw_rect(Rect2(a,Vector2.ONE*r*1.9),Color(cor,.92-.92*t))

func aeronave(id:int,p:Vector2,h:float,dir:float,t:float)->void:
	var w:float=h*AEREOS[id].size.aspect()
	var ang:=.046*cos(2.*t)
	var tom:=FUNDO_AR
	if id==0:
		var foco:=p+Vector2(.386*w*dir,.29*h)
		holofote(foco,foco+Vector2(h*(.65+sin(t*1.91)*1.35)*dir,h*3.),h*.67,Color("b0e8ff"),.34)
		var eixo:=p+Vector2(.054*w*dir,-.465*h)
		linha(eixo-Vector2(w*.428,0),eixo+Vector2(w*.428,0),Color(FRIO,.28),2.)
		for lado in [-1.,1.]:
			linha(eixo,eixo+Vector2(cos(t*32.)*w*.43,sin(t*32.)*.035*h)*lado,Color("aaa9c9"),1.6)
		ang=0.
	elif id==1:
		# A vaca sobe girando dentro do raio e se esconde sob a fuselagem.
		var b:=p+Vector2(0,h*.388)
		var fase:=.5-.5*sin(t*1.59)
		var a:=b+Vector2(h*.089*cos(t*3.1),(.026+fase*1.46)*h)
		holofote(b,b+Vector2(0,2.09*h),h*.83,MUSGO,.65)
		peca("aeronautas",AEREOS[2],a,h*.495,.29*sin(2.8*t)-.32,dir<0,Color("cadaeb",.93))
		luz(a,h*.56,MUSGO,.35)
		for j in 11:
			var u:=fposmod(t*.79+j*.189,1.)
			disco(b+h*Vector2(sin(j*7.8)*.37*u,1.85*u),.94,Color(MUSGO,sin(u*PI)))
		ang=0.
	elif id==3:
		rastro(p+Vector2(-dir*w*.39,h*.21),dir,h,ROXO,15)
	elif id==6:
		for j in [-.321,.196]:
			var turbina:=p+Vector2(j*w*dir,.29*h)
			holofote(turbina,turbina+Vector2(-dir, .4)*h*1.27,h*.15,AZUL,.68)
			estrela(turbina,h*.38,AZUL,.86)
		rastro(p-Vector2(dir*w*.49,0),dir,h*1.35,AZUL,11)
	elif id==7:
		luz(p,w,FRIO,.27)
		rastro(p+Vector2(0,h*.4),dir,h*.74,MEL,9)
	elif id==8:
		ang=.21*sin(1.8*t)*dir
	peca("aeronautas",AEREOS[id],p,h,ang,dir<0,tom)
	match id:
		0:
			var rotor:=p+Vector2(-.449*w*dir,-.177*h)
			var pala:=Vector2.from_angle(t*27.)*h*.134
			linha(rotor-pala,rotor+pala,Color("b1acc8"),1.32)
			estrela(rotor,h*.19,RUBI,.3+.56*pow(cos(t*5.),6.))
			estrela(p+Vector2(.395*w*dir,.239*h),h*.3,NEVE,.92)
		1:
			for j in 5:
				var a:=t*3.+j*TAU/5.
				if cos(a)<0.:continue
				estrela(p+Vector2(.437*w*sin(a),.128*h*cos(a)),.139*h,AZUL,.88)
			estrela(p+Vector2(0,.398*h),h*.368,MUSGO,.89)
		3:
			estrela(p+Vector2(w*.25*dir,-h*.05),h*.23,MUSGO,.72+.24*sin(t*7.))
		4,5:
			var eixo_helice:=p+Vector2(dir*w*.414,h*.144).rotated(ang)
			var radio:=h*(.18 if id==4 else .36)
			var aspa:=Vector2(.057*w*cos(41.*t),radio*sin(41.*t))
			linha(eixo_helice-aspa,eixo_helice+aspa,Color(NEVE,.61),1.35)
			luz(eixo_helice,radio,MEL,.24)
			rastro(p-Vector2(dir*w*.47,0),dir,h*.68,MEL,6)
		6:
			estrela(p+Vector2(.45*w*dir,.03*h),h*.254,MEL,.88)
		7:
			estrela(p+Vector2(-.04*w*dir,.009*h),h*.17,MEL,.6+.29*sin(t*4.))

func voo_bestial(id:int,p:Vector2,w:float,dir:float,t:float)->void:
	var k:=posmod(floori(t*(7.9 if id==10 else 6.1)),4)
	var uv:Rect2=COLOSSOS[(4 if id==10 else 8)+k]
	var h:=w/uv.size.aspect()
	# O corpo mantém o mesmo ponto de apoio quando muda a área
	# ocupada pelas asas ou pela cauda.
	var py:float=([.62,.5,.252,.62] if id==10 else [.51,.39,.51,.39])[k]
	var boca:=p+Vector2(.473*w*dir,0.)
	if id==10:
		var fogo:=maxf(0.,sin(t*2.6))
		if fogo>.02:
			var ponta:=boca+Vector2(w*dir*.44,w*.187)*fogo
			holofote(boca,ponta,w*.078*fogo,Color("ff884b"),.62)
			for j in 9:
				var q:=fposmod(t*3.+j*.31,1.)
				var a:=boca.lerp(ponta,q)+Vector2(0,w*.044*q*sin(9.*j+t*6.))
				luz(a,(.026+q*.061)*w,Color("ff655a"),.67*(1.-q))
				disco(a,w*.011*fogo,Color(MEL,1.-q))
	else:
		rastro(p-Vector2(dir*w*.47,0),dir,w*.24,AZUL,12)
		luz(p,w*.76,AZUL,.16,.47)
	peca("titas",uv,p,h,0.,dir<0,FUNDO_AR,Vector2(.5,py))
	estrela(boca-Vector2(dir*w*.066,w*.038),w*.037,MEL,.76)

func leviata(p:Vector2,dir:float,t:float,w:float)->void:
	var rugido:=fposmod(t,4.2)
	var etapa:=clampi(floori((1.41-absf(rugido-1.65))*4.),0,3)
	var uv:Rect2=COLOSSOS[etapa]
	var h:=w*uv.size.y/514.
	# A base se perde na bruma das chaminés, por trás das fachadas.
	c.draw_set_transform(p,0.,Vector2(dir,1.))
	var origem_uv:=Vector2(-245.*w/514.,-h)
	var cor:=Color("929bca")
	var fim:=Color(cor,0.)
	var tam:=Vector2(uv.size.x*w/514.,h)
	c.draw_texture_rect_region(tex.titas,Rect2(origem_uv,tam*Vector2(1.,.68)),Rect2(uv.position,uv.size*Vector2(1.,.68)),cor)
	var q0:=origem_uv+Vector2(0,h*.68)
	var canto:Vector2=tex.titas.get_size()
	var esq:=(uv.position+Vector2(0,uv.size.y*.68))/canto
	var baixo:=uv.end/canto
	c.draw_polygon(PackedVector2Array([q0,Vector2(origem_uv.x+tam.x,q0.y),Vector2(origem_uv.x+tam.x,0),Vector2(origem_uv.x,0)]),
		PackedColorArray([cor,cor,fim,fim]),PackedVector2Array([esq,Vector2(baixo.x,esq.y),baixo,Vector2(esq.x,baixo.y)]),tex.titas)
	c.draw_set_transform(Vector2.ZERO)
	for j in 5:
		var a:=p+Vector2(dir*(-.118+j*.058),-.26-.06*sin(.62*j))*w
		luz(a,w*.123,AZUL,.19+.16*cos(rel*6.-j))
	if etapa==3:
		var q:=p+Vector2(dir*w*.411,-w*.334)
		var golpe:=1.-smoothstep(.14,.61,absf(rugido-1.65))
		var b:=q+Vector2(.47*dir,-.14)*w*golpe
		holofote(q,b,w*.084,AZUL,.61*golpe)
		estrela(q,w*.065,AZUL,golpe)
		if golpe>.03:arco_vivo(q,b,AZUL,.33*golpe,6.)

# Invasão de fliperama com duas poses e nave de defesa.
const INVASORES=[[34,28,107,127,42,65],[34,28,107,127,85,34],[8,28,28,93,127,42]]
func marciano(p:Vector2,f:int,cor:Color,s:float)->void:
	for j in 6:
		var bits:int=INVASORES[f][j]
		var k:=0
		while k<7:
			if bits & (1<<k):
				var inicio:=k
				while k<7 and (bits & (1<<k)):k+=1
				c.draw_rect(Rect2(p+Vector2(inicio-3.5,j-3)*s,Vector2((k-inicio)*s,s)),cor)
			else:k+=1

func fliperama(p:Vector2,t:float,s:float)->void:
	var op:=.79+.094*sin(7.*t)
	var k:=posmod(floori(t*3.),2)
	var nave:=p+Vector2(43.*sin(t*2.3),67.)*s
	luz(p,84.*s,FRIO,.19,.48)
	for j in 2:
		for i in range(-2,3):
			var a:=p+Vector2(i*24.+j*7.,j*18.)*s
			marciano(a,k,Color(MUSGO if j==1 else ROXO,op),s*2.)
			if i==posmod(floori(t*1.6),5)-2 and j==1:
				var q:=a+Vector2(0,48.*s*fposmod(1.6*t,1.))
				linha(q,q+Vector2(0,3.*s),Color(ROXO,op),1.3)
	marciano(nave,2,Color(AZUL,op),s*2.)
	var tiro:=nave-Vector2(0,54.*s*fposmod(3.*t,1.))
	linha(tiro,tiro+Vector2(0,5.*s),Color(NEVE,op),1.2)

# Marca no centro da tela, modelo, velocidade aparente, cota e tamanho em pixels.
const ROTAS=[
	[-60,1,-4.1,162,63],[10,0,6.,153,60],[52,3,5.7,230,48],
	[102,5,7.7,127,41],[79,9,-4.1,0,387],[132,6,-8.2,196,38],
	[217,4,-3.1,186,78],[223,8,6.,137,54],[212,12,-5.4,192,1],[289,13,5.8,113,1],
	[305,7,4.8,152,98],[345,5,-8.5,220,46],[360,10,6.78,175,202],
	[461,0,-5.7,116,48],[495,1,4.1,183,54],[504,8,-5.8,231,51],
	[556,6,7.5,154,39],[657,14,-5.2,196,1],[602,12,-4.6,209,1],[650,11,-5.8,153,179],
	[703,3,4.4,218,56],[739,13,6.2,136,1],[749,0,-6.2,142,59],[791,5,8.8,236,41],
	[851,4,3.7,145,86],[886,9,-3.4,0,408],[912,8,6.4,189,58],
	[958,10,-7.2,147,197],[1009,1,4.9,183,60],[1056,14,5.1,219,1],[1071,7,-4.8,152,118],
	[1127,0,6.7,224,48],[1164,12,-4.9,149,1],[1216,6,7.8,209,39],
	[1268,3,-4.8,132,53],[1328,11,4.7,211,182],[1294,13,-5.4,176,1],[1387,8,6.9,157,58],
	[1441,5,-8.2,234,47],[1501,10,-5.5,139,185],[1570,4,4.,209,76]]
const PORTO_AEREO=[
	[-31,4,-3.2,169,80],[35,11,5.1,219,234],[91,0,-6.8,126,59],
	[161,8,5.5,150,51],[228,5,-7.6,248,45],[255,7,-3.5,146,101],
	[303,10,6.4,207,186],[374,1,4.6,142,55],[398,13,-5.6,114,1],[424,3,-6.3,208,45],
	[488,6,7.9,221,36],[546,11,-4.8,154,216],[621,0,5.4,224,57],
	[676,12,-5.1,147,1],[750,4,4.4,208,70],[824,5,-6.8,143,57],
	[862,11,4.2,209,205],[945,3,-5.1,151,51]]

# Cada percurso é periódico no próprio plano. O centro da câmera e o
# relógio do jogo nunca voltam ao começo quando um voo sai de cena.
const CICLO_AEREO=1048.

static func primeiro_voo(u:float,marco:float,vel:float,borda:float)->float:
	var periodo:=absf(vel)*CICLO_AEREO
	return fposmod((u-marco)*vel+borda,periodo)-borda

func ceus(area:Rect2,d:float,tipo:int,tamanho:float,volta:int)->void:
	var canal:=tipo==3
	var z:=maxf(c.scale.x,.1)
	var meio:=Vector2(area.get_center().x,area.position.y)
	var u:=d/23.05 if canal else marca(d,tamanho)
	var invertido:=volta%2==0 and not canal
	if invertido:u=CAMINHO-u
	# Estrelas cadentes e uma pequena revoada atravessam os planos de trás.
	for j in 9:
		var t:=fposmod(rel*.39+j*.236,1.)
		var x:=fposmod(731.4*j-d*.088-t*246.,2140.)-1070.
		if absf(x)>area.size.x*z*.5+75.:continue
		var q:=meio+Vector2(x,80.+posmod(j*87,126)+t*88.)/z
		var cor:=Color(AZUL if j%3 else ROXO,.72*sin(PI*t))
		linha(q,q+Vector2(27,-10)/z,Color(cor,cor.a*.46),1./z)
		disco(q,1.52/z,cor)
	for j in 2:
		var x:=fposmod(d*(.18+.052*j)+j*1104.+105.,2290.)-1145.
		if absf(x)>area.size.x*z*.5+161.:continue
		for k in 9:
			var a:=k*4.19
			var q:=meio+Vector2(x-k*15.,259.-j*131.+sin(rel*2.+a)*8.+24.*cos(a))/z
			var v:=Vector2(6.+k*.22,sin(12.2*rel+a)*6.)/z
			linha(q,q-v,Color("171436"),1.47)
			linha(q,q+Vector2(v.x,-v.y*.78),Color("151338"),1.55)
	for rota in (PORTO_AEREO if canal else ROTAS):
		var n:int=rota[1]
		var borda:=area.size.x*z*.5+(484. if n==9 else 280.)
		var dx:float=primeiro_voo(u,rota[0],rota[2],borda) if canal else (u-rota[0])*rota[2]
		if absf(dx)>borda:continue
		while dx<=borda:
			var t:float=rel+rota[0]*.238
			var dir:=signf(rota[2])*(-1. if invertido else 1.)
			var p:=meio+Vector2(dx,float(rota[3])+10.*sin(1.8*t)+3.7*cos(t*3.5))/z
			var h:float=rota[4]/z
			if n==9:
				leviata(Vector2(p.x,HordeRun.FLOOR-191.),dir,t,h)
			elif n==10 or n==11:voo_bestial(n,p,h,dir,t)
			elif n==12:fliperama(p,t,1./z)
			elif n==13:blocos(p,t,1./z)
			elif n==14:atalho(p,t,1./z)
			else:aeronave(n,p,h,dir,t)
			if not canal:break
			dx+=absf(rota[2])*CICLO_AEREO


# Fuga a pé. A coordenada p fica no piso, inclusive nas passadas aéreas.
func pedestre(p:Vector2,id:int,h:float,passada:float,esq:bool,tom:Color)->void:
	var fase:=posmod(floori(passada),6)
	var uv:Rect2=FUGA[id*6+fase]
	var salto:=h*.059 if fase%3==0 else 0.
	var centro:=p-Vector2(0,salto)
	sombra_piso(p,h*.72,.67*tom.a)
	peca("multidao",uv,centro,h*uv.size.y/143.5,0.,esq,tom,NO_CHAO)
	if id==2:
		var q:=centro+Vector2(-1. if esq else 1.,0.)*(uv.size.x*h*.00276)-Vector2(0,h*.43)
		luz(q,h*.23,MUSGO,.46*tom.a)

func bicho(p:Vector2,id:int,w:float,fase:float,esq:bool,tom:Color)->void:
	var uv:Rect2=CACADORES[id*4+posmod(floori(fase),4)]
	var h:=w*uv.size.y/(261.5 if id!=2 else 231.5)
	sombra_piso(p,w*.77,.7*tom.a)
	peca("feras",uv,p,h,0.,esq,tom,NO_CHAO)

func espirito(p:Vector2,id:int,h:float,esq:bool,t:float,op:=.84)->void:
	var tom:Color=[Color("dbccec"),MUSGO,ROXO,MEL][id]
	var q:=p+Vector2(0,h*(.152*sin(t*3.8)+.052*cos(t*6.)))
	luz(q,h*1.1,tom,op*.24)
	peca("vigias",SILHUETAS[4+id],q,h,.12*sin(2.7*t),esq,Color(NOITE,op))
	estrela(q+Vector2(.21*(-1. if esq else 1.) if id!=3 else 0.,-.15 if id!=3 else .077)*h,h*.112,tom,op)
	rastro(q+Vector2(.39 if esq else -.39,.29)*h,-1. if esq else 1.,h*.68,tom,6)

# Coordenadas em pixels da fileira de fachadas, antes do espelhamento.
const JANELAS=[
	[Vector2(266,204),Vector2(426,277),Vector2(616,275),Vector2(721,180),Vector2(893,282),
	Vector2(1115,276),Vector2(1221,271),Vector2(1362,272),Vector2(1463,225),Vector2(1646,282),Vector2(1745,252)],
	[Vector2(430,615),Vector2(535,563),Vector2(830,573),Vector2(906,572),Vector2(980,573),
	Vector2(1086,614),Vector2(1234,548),Vector2(1520,536),Vector2(1606,616)]]

static func ponto_bairro(pos:Vector2,uv:Rect2,esc:float,virar:bool,q:Vector2)->Vector2:
	return pos+(q-Vector2(uv.get_center().x,uv.end.y))*Vector2(-esc if virar else esc,esc)

func moradores(area:Rect2,pos:Vector2,uv:Rect2,esc:float,virar:bool,fabril:bool,i:int,canal:bool)->void:
	saltos(area,pos,uv,esc,virar,fabril,i)
	var rua:Array=JANELAS[int(fabril)]
	var chao:=655. if fabril else 318.
	for k in rua.size():
		var q:=ponto_bairro(pos,uv,esc,virar,rua[k])
		if q.x<area.position.x-20. or q.x>area.end.x+20.:continue
		var t:=rel+3.26*i+1.41*k
		var op:=.13+.77*smoothstep(-.62,.11,sin(t*1.28))*(.92+.08*sin(t*12.))
		var rosto:=posmod(floori(t*1.28/TAU+.25)+i+k,4)
		peca("vigias",SILHUETAS[rosto],q,esc*45.,0.,virar,Color("e9cabc",op))
		luz(q,esc*48.,MEL,op*.38)
	# A fileira que corre pelo cais some atrás das árvores nas duas pontas.
	for k in (3 if canal else 4):
		var t:=rel*(.168+.011*posmod(i,3))+.397*i
		var u:=fposmod(t-k*.047,1.)
		var op:=smoothstep(.0,.079,u)*smoothstep(.0,.079,1.-u)
		var q:=ponto_bairro(pos,uv,esc,virar,Vector2(107.+u*1826.,chao))
		if q.x<area.position.x-42. or q.x>area.end.x+42.:continue
		var cor:=Color("a39ac5",op)
		if k==3:bicho(q, posmod(i,3),esc*119.,rel*10.,virar,cor)
		else:pedestre(q,posmod(k+i,3),esc*(58.+k*3.),t*70.+k*1.72,virar,cor)
	# O pequeno cinema de rua projeta espectros. No quarteirão seguinte
	# a cabine se materializa, o telescópio brilha e o organista toca.
	var lugar:=posmod(i,4)
	var palco:=ponto_bairro(pos,uv,esc,virar,Vector2(800. if fabril else 1309.,chao))
	if absf(palco.x-area.get_center().x)>area.size.x*.5+113.:return
	var lado:=-1. if virar else 1.
	var h:=105.*esc
	var t:=rel+i*4.45
	var op:=.33+.6*smoothstep(-.64,.69,sin(t*3.)) if lugar==1 else .92
	var cor:=Color(NOITE,op)
	if lugar==0:
		var a:=palco+Vector2(.373*lado,-.38)*h
		var b:=a+Vector2(2.02*lado,-.93+.22*sin(1.41*t))*h
		holofote(a,b,h*.67,MEL,.47)
		espirito(b,0,h*.85,not virar,t,.63+.22*cos(19.*t))
		estrela(a,h*.24,MEL,.79)
	elif lugar==1:
		estrela(palco-Vector2(0,.94*h),h*.43,AZUL,op)
		luz(palco,h*1.58,AZUL,op*.5,.13)
	elif lugar==2:
		estrela(palco+Vector2(.35*lado,-.84)*h,h*.32,NEVE,.46+.38*sin(4.45*t))
	else:
		for j in 4:
			var u:=fposmod(t*.72+j*.25,1.)
			var nota:=palco+Vector2(.33*lado+sin(6.*u)*.25,-.57-u*1.16)*h
			disco(nota,h*.048,Color(MEL,1.-u))
			linha(nota,nota+Vector2(.024,-.133)*h,Color(MEL,1.-u),.91)
	peca("vigias",SILHUETAS[8+lugar],palco,h,.043*sin(t*8.) if lugar==3 else 0.,virar,cor,NO_CHAO)

# Percurso longo atrás das colunas. O jogador enxerga o grupo nos intervalos
# do cenário, inclusive pelos arcos da ferrovia e pela grade dos mezaninos.
func cortejo(area:Rect2,u:float,piso:float,setor:int)->void:
	var meio:=area.get_center().x
	for fila in 2:
		var v:=-7.04 if fila==0 else -2.18
		var passo:=1090. if fila==0 else 1370.
		var origem:=u*v+setor*337.+(267. if fila==0 else 69.)
		var primeiro:=floori((area.position.x-meio-origem-295.)/passo)
		var fim:=ceili((area.end.x-meio-origem+295.)/passo)
		for i in range(primeiro,fim+1):
			var x:=meio+origem+passo*i
			var quem:=posmod(i+setor+fila,3)
			var lado:=-1. if fila==0 else 1.
			var h:=34. if fila==0 else 42.
			var pe:=piso+fila*6.
			var base:=Vector2(x,pe)
			var tom:=Color("848bc6") if fila==0 else Color("bd879f")
			if absf(x-meio)>area.size.x*.5+277.:continue
			for k in 3:
				var q:=base+Vector2((k*46.+4.*cos(2.*rel+k))*lado,k%2*1.2)
				pedestre(q,posmod(quem+k,3),h-k*1.75,rel*(11.1+float(k)*.55)+k*2.62,lado<0,tom)
			var r:=base-Vector2((91.+8.*sin(3.*rel+i))*lado,0.)
			if posmod(i+setor,4)==0 and fila==1:
				bicho(r,0,h*2.31,rel*11.6,lado<0,tom)
			elif posmod(i+setor,4)==1:
				espirito(r-Vector2(0,h*1.36),posmod(i+fila,4),h*1.1,lado<0,rel+fila)
			else:
				bicho(r,quem,h*2.33,rel*10.9+i,lado<0,tom)
				if quem==0:bicho(r-Vector2(lado*67.,0.),0,h*1.9,rel*10.7+2.,lado<0,tom)

static func salto_vagao(x:float)->float:
	return maxf(0.,1.-pow((x-208.)/35.,2.))*25.

func passageiros(trilho:Vector2,esq:float,frente:float,volta:bool,limite:float)->void:
	# O trem anda independentemente da câmera. As pessoas atravessam o
	# engate por cima e entram nos túneis junto com a respectiva carruagem.
	for j in 2:
		for k in 6:
			var x:float=esq+j*204.+[45.,83.,106.,130.,155.,177.][k]
			if absf(x)>limite-5. or (j+k)%3==1:continue
			var rosto:=trilho+Vector2(x,-43.+sin(rel*5.+j+k))
			disco(rosto,2.48,Color("302039"))
			luz(rosto+Vector2(0,4.),4.4,BREU,.95)
	for k in 3:
		var dx:=112.+(frente+15.)*.237-k*54.
		if dx<15. or dx>397.:continue
		var x:=esq+dx
		if absf(x)>limite-10.:continue
		var op:=smoothstep(10.,37.,limite-absf(x))*smoothstep(15.,45.,dx)*(1.-smoothstep(361.,397.,dx))
		var q:=trilho+Vector2(x,-68.8-salto_vagao(dx))
		var tom:=Color("d1bfdc",op)
		if k==2:
			bicho(q,2 if volta else 0,61.,rel*11.8,false,tom)
		else:
			pedestre(q,posmod(k+int(volta),3),34.-k,dx*.23+k,false,tom)

func mezanino_vivo(area:Rect2,d:float,chao:float,tipo:int)->void:
	cortejo(area,d/15.26,chao-5.,tipo)
	for i in 2:
		var x:=fposmod(d*(-.219)+701.*i+tipo*239.,1577.)-788.5
		if absf(x)>area.size.x*.5+128.:continue
		var p:=Vector2(area.get_center().x+x,chao-59.-i*127.)
		if i==0:atalho(p,rel,1.09)
		elif tipo==1:blocos(p,rel,.91)
		else:fliperama(p,rel,.88)
	for j in 2:
		var x:=fposmod(824.*j+d*(.153 if j else -.313)+tipo*457.,1782.)-891.
		if absf(x)>area.size.x*.5+143.:continue
		var q:=Vector2(area.get_center().x+x,chao-182.-56.*j+24.*cos(2.*rel+j))
		var id:=posmod(tipo+j+1,4)
		if id==3:
			var b:=q+Vector2(sin(1.43*rel)*128.,chao-q.y)
			holofote(q,b,29.,MEL,.32)
		espirito(q,id,54.-j*8.,j==0,rel+4.*j)



# Raios e centros medidos nos seis veículos. O eixo e o farol são locais.
const EIXOS_FROTA=[
	[Vector3(.279,.86,.093),Vector3(.831,.857,.092),Vector2(.957,.703)],
	[Vector3(.189,.831,.127),Vector3(.858,.836,.13),Vector2(.935,.607)],
	[Vector3(.158,.773,.157),Vector3(.844,.77,.151),Vector2(.803,.439)],
	[Vector3(.23,.844,.093),Vector3(.806,.846,.099),Vector2(.967,.652)],
	[Vector3(.302,.879,.094),Vector3(.714,.68,.273),Vector2(.708,.309)],
	[Vector3(.122,.765,.123),Vector3(.663,.77,.126),Vector2(.852,.453)]]
const DESFILE=[
	[-61,4,-9.7],[1,0,-11.7],[71,2,6.8],[158,3,-12.7],[206,4,-9.4],
	[301,1,5.6],[389,5,-12.3],[465,2,-14.5],[524,0,6.1],[688,4,-10.1],
	[748,1,-11.9],[881,3,6.9],[964,2,-13.7],[1022,0,5.6],[1132,5,-12.5],
	[1238,4,4.3],[1280,1,-10.8],[1429,2,6.2],[1495,3,-13.2]]

func carro_de_cena(p:Vector2,id:int,w:float,dir:float,distancia:float)->void:
	var uv:Rect2=TRANSITO[id]
	var h:=w/uv.size.aspect()
	var esc:=Vector2(w*dir,h)
	var t:=rel+id
	var lampada:Vector2=p+(EIXOS_FROTA[id][2]-NO_CHAO)*esc
	var tom:=Color("b3add3")
	var alvo:=Vector2(lampada.x+dir*1.22*w,p.y-2.)
	if id!=4:
		holofote(lampada,alvo,h*.22,MEL,.34)
		luz(p+Vector2(dir*w*.55,0),w*.54,MEL,.23,.11)
	else:
		rastro(p-Vector2(dir*w*.349,h*.777),dir,25.,ROXO,9)
	if id==0:
		espirito(p+Vector2(dir*w*(.99+.064*sin(4.*t)),-h*.913),0,h*.54,dir<0,t)
	if id==1:
		espirito(p+Vector2(-dir*w*.66,-1.02*h),1,h*.65,dir<0,t)
	if id==3:
		bicho(p-Vector2(dir*(w*.99+sin(3.*t)*8.),0),1,h*1.86,rel*12.,dir<0,NOITE)
	if id==5 or id==2:
		for j in 8:
			var u:=fposmod(1.74*t+.125*j,1.)
			var a:=Vector2(.676,.119) if id==5 else Vector2(.103,.814)
			var q:=p+(a-NO_CHAO)*esc+Vector2(-dir*u*w*.66,-u*h*(.48+.22*cos(j)))
			luz(q,h*(.16+u*.31),Color("bbacd7"),.32*(1.-u))
	sombra_piso(p,w*.93)
	peca("garagens",uv,p,h,0.,dir<0,tom,NO_CHAO)
	for j in 2:
		var v:Vector3=EIXOS_FROTA[id][j]
		var centro:=p+(Vector2(v.x,v.y)-NO_CHAO)*esc
		var raio:=h*v.z
		var giro:=distancia/raio
		for k in (6 if id==4 else 3):
			var a:=Vector2.from_angle(giro+PI*k/(6. if id==4 else 3.))*raio
			linha(centro-a,centro+a,Color("dec1b2",.39),.89)
		disco(centro,h*.018,Color("d8b897",.66))
		luz(centro+Vector2(0.,p.y-centro.y),raio*1.29,BREU,.82,.16)
	if id==0:
		var farol:=p+Vector2(.195,-.641)*esc
		var pulso:=sin(rel*13.7)
		estrela(farol,h*.36,AZUL if pulso>0 else RUBI,.39+.56*absf(pulso))
		luz(Vector2(farol.x,p.y),w*.52,AZUL if pulso>0 else RUBI,.24,.112)
	elif id==1:
		luz(p+Vector2(-.24,-.55)*esc,h*.47,ROXO,.37+.15*cos(t*5.1))
	elif id==2:
		rastro(p-Vector2(dir*w*.32,.18*h),dir,h*.43,MEL,9)
	elif id==3:
		for j in 3:
			var q:=p+Vector2(-.3+j*.177,-.573)*esc
			luz(q,h*.188,MEL,.36+.27*sin(j*2.+rel*7.8))
	if id!=4:estrela(lampada,h*.225,MEL,.92)

func desfile(area:Rect2,u:float,piso:float,volta:int)->void:
	for entrada in DESFILE:
		var id:int=posmod(entrada[1]+(3 if volta%2==0 else 0),6)
		var v:float=entrada[2]
		var dx:float=u-entrada[0]
		var x:=dx*v
		var w:float=[136.,142.,89.,147.,65.,128.][id]
		if absf(x)>area.size.x*.5+2.23*w:continue
		var p:=Vector2(area.get_center().x+x,piso)
		carro_de_cena(p,id,w,signf(v),dx*(v+7.72))



# Linhas de beiral medidas no casario e nas oficinas. De uma borda à outra,
# o caminho é um arco curto com decolagem e pouso separados.
const BEIRAIS=[
	[Vector2(212,116),Vector2(337,116),Vector2(394,126),Vector2(454,126),
	Vector2(491,150),Vector2(536,150),Vector2(560,139),Vector2(608,139),
	Vector2(686,79),Vector2(750,79),Vector2(823,157),Vector2(910,157)],
	[Vector2(1108,479),Vector2(1206,479),Vector2(1261,479),Vector2(1285,479),
	Vector2(1328,484),Vector2(1411,484),Vector2(1446,484),Vector2(1525,484),
	Vector2(1590,511),Vector2(1664,511),Vector2(1783,558),Vector2(1850,558)]]

static func beiral(caminho:Array,x:float)->Vector2:
	for i in range(1,caminho.size()):
		var b:Vector2=caminho[i]
		if x>b.x:continue
		var a:Vector2=caminho[i-1]
		var f:=clampf((x-a.x)/(b.x-a.x),0.,1.)
		var ponto:=a.lerp(b,f)
		if i%2==0:ponto.y-=f*(1.-f)*(193.+absf(b.y-a.y)*1.67)
		return ponto
	return caminho.back()

func saltos(area:Rect2,pos:Vector2,uv:Rect2,esc:float,virar:bool,fabril:bool,i:int)->void:
	var caminho:Array=BEIRAIS[int(fabril)]
	var inicio:float=caminho[0].x
	var fim:float=caminho.back().x
	for j in 3:
		var x:=inicio+fposmod(rel*228.+i*349.+322.-j*106.,fim-inicio)
		var a:=beiral(caminho,x)
		var p:=ponto_bairro(pos,uv,esc,virar,a)
		if absf(p.x-area.get_center().x)>area.size.x*.5+28.:continue
		var op:=smoothstep(0.,69.,minf(x-inicio,fim-x))
		var tom:=Color("b8b6d9",op)
		if j!=2:pedestre(p,posmod(i+j+1,3),esc*59.,rel*13.+j*2.88,virar,tom)
		else:bicho(p,posmod(i,3),esc*121.,rel*11.1,virar,tom)

# Uma corrida na borda da calçada. Os intervalos coincidem com os vãos
# entre as fachadas maiores, sem tomar o lugar das cenas da cabana e do posto.
const EVACUACAO=[7.,121.,202.,335.,425.,513.,714.,922.,1006.,1096.,1246.,1442.]
func evacuacao(area:Rect2,u:float,piso:float,volta:int)->void:
	for j in EVACUACAO.size():
		var x:float=area.get_center().x+(u-EVACUACAO[j])*(-8.95-.33*(j%3))
		if x<area.position.x-312. or x>area.end.x+63.:continue
		var quem:=posmod(j+volta,3)
		for k in 3:
			var p:=Vector2(x+58.*k+3.*sin(rel*2.+k),piso-(k%2)*3.)
			pedestre(p,posmod(quem+k,3),52.-2.*k,rel*(12.8-.48*k)+j*3.22+k*1.27,true,Color("c0b8d6"))
		var q:=Vector2(x+226.+cos(3.2*rel)*8.,piso)
		if j%4==2:espirito(q-Vector2(0,46),3,50.,true,rel)
		else:bicho(q,quem,102.,rel*12.2,true,NOITE)

# A caixa entra no arco âmbar e sai do azul. O impulso vertical desenha
# uma parábola. Os dois pontos viajam juntos, mesmo no salto da câmera.
func atalho(p:Vector2,t:float,s:float)->void:
	var u:=fposmod(t*.794,1.)
	for j in 2:
		var q:=p+Vector2(-47.+j*94.,0.)*s
		var cor:=AZUL if j==0 else Color("ff9853")
		var pulso:=pow(1.-u if j==0 else u,5.)
		luz(q,19.*s,cor,.36+.44*pulso,.41)
		c.draw_set_transform(q,0.,Vector2(s,s*.29))
		arco(Vector2.ZERO,15.,0,TAU,Color(cor,.81),1.95)
		arco(Vector2.ZERO,12.2,t*4.,t*4.+PI,Color(NEVE,.81),1.54)
		c.draw_set_transform(Vector2.ZERO)
	var caixa:=p+Vector2((u-.5)*94.,-214.*u*(1.-u))*s
	var k:=s*smoothstep(.0,.094,minf(u,1.-u))
	if k<.008:return
	luz(caixa,21.*k,MUSGO,.32)
	c.draw_set_transform(caixa,u*TAU*1.5,Vector2.ONE*k)
	c.draw_rect(Rect2(-7.,-7.,14.,14.),Color("303861"))
	c.draw_rect(Rect2(-7.,-7.,14.,14.),Color("b1d3f8"),false,1.34)
	disco(Vector2.ZERO,4.,Color("8071b8"))
	disco(Vector2.ZERO,2.,MUSGO)
	c.draw_set_transform(Vector2.ZERO)

const PECAS_ARCADE=[
	[Vector2(0,0),Vector2(1,0),Vector2(-1,0),Vector2(0,-1)],
	[Vector2(0,0),Vector2(1,0),Vector2(0,-1),Vector2(-1,-1)],
	[Vector2(0,0),Vector2(1,0),Vector2(-1,0),Vector2(1,-1)],
	[Vector2(0,0),Vector2(1,0),Vector2(-1,0),Vector2(-2,0)]]
func blocos(p:Vector2,t:float,s:float)->void:
	for j in 4:
		var u:=fposmod(t*.39+.317*j,1.)
		var q:=p+Vector2(j*27.-42.,u*86.)*s
		var cor:Color=[ROXO,MUSGO,MEL,AZUL][j]
		var op:=.88*smoothstep(.0,.18,minf(u,1.-u))
		var fase:=minf(2.,u*3.)
		var r:=(floorf(fase)+smoothstep(.72,1.,fposmod(fase,1.)))*PI*.5
		luz(q,24.*s,cor,op*.34)
		c.draw_set_transform(q,r,Vector2.ONE*s)
		for b in PECAS_ARCADE[j]:
			var a:Vector2=b*7.-Vector2(3.,3.)
			c.draw_rect(Rect2(a,Vector2(6.,6.)),Color(cor,op))
			c.draw_rect(Rect2(a,Vector2(5.,1.)),Color(NEVE,op))
		c.draw_set_transform(Vector2.ZERO)



# Nos planos próximos, cada vulto é recortado pela própria janela iluminada.
const VAOS_HOTEL=[
	Vector3(196,125,51),Vector3(378,118,60),Vector3(558,125,51),
	Vector3(139,225,67),Vector3(246,225,67),Vector3(377,225,67),Vector3(505,225,67),Vector3(613,225,67),
	Vector3(134,364,69),Vector3(229,364,69),Vector3(522,364,69),Vector3(621,364,69)]
const VAOS_CASA=[
	Vector3(249,156,38),Vector3(399,104,57),Vector3(548,156,38),
	Vector3(248,245,55),Vector3(400,209,84),Vector3(550,245,55),
	Vector3(239,365,87),Vector3(560,365,87)]

func luzes_casa(base:Vector2,h:float,hotel:bool)->void:
	var vaos:Array=VAOS_HOTEL if hotel else VAOS_CASA
	var tamanho:=Vector2(751,459) if hotel else Vector2(780,471)
	var s:=h/tamanho.y
	for j in vaos.size():
		var a:Vector3=vaos[j]
		var p:=base+Vector2(a.x-tamanho.x*.5,a.y-tamanho.y)*s
		var comp:=s*a.z
		var t:=rel*.69-j*.219-(1.6 if hotel else .0)
		var op:=smoothstep(.0,.13,fposmod(t,2.))*smoothstep(.0,.13,.8-fposmod(t,2.))
		if op<.01:continue
		var k:=posmod(floori(t*.5)+j,4)
		peca("vigias",SILHUETAS[k],p,comp*1.06,0.,j%2==0,Color("d3b2aa",op*.94))
		luz(p,comp*1.27,MEL,op*(.33+.15*cos(16.*rel+j)))
		if k==1:
			for dx in [-.058,.036]:
				disco(p+Vector2(dx+.133*(1. if j%2 else -1.),-.031)*comp,.8,Color(MUSGO,op))

func sombras_oficina(base:Vector2,h:float)->void:
	var t:=fposmod(rel*.46,1.)
	var s:=h/534.
	for j in 3:
		var op:=smoothstep(.0,.16,minf(t,1.-t))
		var x:=514.-j*75.+150.*t
		var q:=base+Vector2(x-793.5,-45.)*s
		var p:=q+Vector2(0.,-48.*s)
		if j==0:
			bicho(q,0,93.*s,rel*9.,false,Color("92789c",op))
		else:
			pedestre(q,j,77.*s,rel*11.7+j,false,Color("ad97bd",op))
		if j==1:estrela(p,s*17.,AZUL,.67*op)

# As duas passarelas já pertencem ao mural. As suas cotas usam a mesma
# altura do desenho de fundo para que os pés não escorreguem nos saltos.
func passarelas(area:Rect2,d:float,tipo:int,h:float,topo:float)->void:
	for j in 2:
		var y:=topo+h*((.449 if tipo==1 else .479) if j==0 else .718)
		var desloc:=d*(-.196 if j==0 else -.027)
		var passo:=638.+j*144.
		var primeiro:=floori((area.position.x-desloc)/passo)-1
		var fim:=ceili((area.end.x-desloc)/passo)+1
		var tam:=h*(.057+.009*j)
		for n in range(primeiro,fim+1):
			var x:=passo*n+desloc+j*476.+tipo*282.
			if x<area.position.x-207. or x>area.end.x+207.:continue
			var tom:=Color("806d93") if tipo==1 else Color("838db9")
			var dir:=1. if j==1 else -1.
			for k in 3:
				var id:=posmod(k+n+j,3)
				pedestre(Vector2(x+dir*k*30.,y),id,tam-k*.7,rel*(10.+k*.814)+n+k*2.21,j==0,tom)
			var q:=Vector2(x-dir*67.,y)
			if posmod(n+tipo,2)==1:
				bicho(q,posmod(n+j,3),tam*2.03,rel*9.8,j==0,tom)
			else:
				espirito(q-Vector2(0,tam*1.27),posmod(n+j,4),tam*1.05,j==0,rel+n+j,.68)

