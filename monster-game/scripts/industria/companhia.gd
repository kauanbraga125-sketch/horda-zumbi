extends "res://scripts/industria/elenco.gd"
## O ponto dos aéreos é o centro. Para veículos e vitrines, é a base.
## O relógio e o deslocamento vêm do jogo. Nenhum sorteio afeta a pista.
enum Ator {
	DISCO, PIRATA, LIVRO, CARRUAGEM, CARRO, TV, CASA, BIPLANO,
	POLVO, OLHO, DRAGAO, GALEAO, PLANETAS, NAVE, BALEIA, ONIBUS,
	BOMBEIRO, EMPILHADEIRA, CHA, COZINHEIRO, KART, ROBO, TREM, CAVEIRA,
	POCAO, CACADOR, VAGONETE, ESPINHOS, SONDA, MOTO, TEATRO, BAU,
	VACA, ESCAFANDRO, RELOGIO, ROSA, FLIPERAMA, URSO, PROJETOR, GATO,
	CAPSULA, FANTASMA, ESPADA, MARTELO, ASTRONAUTA, SATELITE, ANCORA, LAMPIAO
}
const MEL := Color("ffbe57")
const GELO := Color("64f5ff")
const FOGO := Color("ff6f32")
const UVA := Color("ec77ff")
const VERDE := Color("83ffb5")

static func grupo(id:int) -> Array[int]:
	return [2*id,2*id+1,16+2*id,17+2*id,32+2*id,33+2*id]

static func altura(id:int,w:float) -> float:
	var r:Rect2 = REGIOES[id]
	return w*r.size.y/r.size.x

func ator(a,c,id:int,p:Vector2,w:float,tom:Color,ang:=0.) -> void:
	a.foto(c,"companhia",p,altura(id,w),tom,ang,false,REGIOES[id])

func brilho(a,c,p:Vector2,raio:float,cor:Color,op:float) -> void:
	a.piso.nuvem(c,p,Vector2.ONE*raio,Color(cor,op))

func facho(c,p:Vector2,q:Vector2,meia:float,cor:Color,op:float) -> void:
	var n := (q-p).normalized().orthogonal()*meia
	for i in 4:
		var u := i*.25
		var v := u+.25
		var b := p.lerp(q,u)
		var e := p.lerp(q,v)
		c.draw_colored_polygon(PackedVector2Array([b-n*(u+.07),e-n*(v+.07),e+n*(v+.07),b+n*(u+.07)]),Color(cor,op*(1.-u)))

func cabo(c,p:Vector2,q:Vector2) -> void:
	c.draw_line(p,q,Color("170c21eb"),2.9,true)
	c.draw_line(p+Vector2.RIGHT,q+Vector2.RIGHT,Color("c88d589c"),.92,true)

func vapor(a,c,p:Vector2,t:float,tam:float,cor:Color,op:float) -> void:
	for j in 6:
		var u := fposmod(t*1.19+j/6.,1.)
		var q := p+Vector2(u*(.61+sin(t*3.6+j)*.12),-sqrt(u)*.8)*tam
		brilho(a,c,q,tam*(.32+.53*u),cor,(1.-u)*op)

func bolhas(c,p:Vector2,t:float,tam:float,cor:Color,op:float) -> void:
	for j in 7:
		var u := fposmod(t*(.52+.07*(j%3))+j*.36,1.)
		var q := p+Vector2(sin(j*2.1+t*4.)*.14,-u)*tam
		c.draw_circle(q,1.2+j%3,Color(cor,op*(1.-u)),false,1.,true)

func rastro(a,c,p:Vector2,t:float,tam:float,cor:Color,op:float,dir:=Vector2.RIGHT) -> void:
	brilho(a,c,p,tam*.97,cor,.52*op)
	for j in 7:
		var u := fposmod(t*1.76+j*.571,1.)
		var q := p+(dir*u+dir.orthogonal()*sin(t*7.+j*8.)*u*.23)*tam
		c.draw_line(q,q+dir*tam*.14,Color(cor.lerp(Color.WHITE,.66*(1.-u)),(1.-u)*op),2.7-1.7*u,true)

func pulsos(c,p:Vector2,t:float,w:float,ang:float,cor:Color,op:float) -> void:
	for j in 3:
		var u := fposmod(t+j/3.,1.)
		c.draw_arc(p,3.+w*u,ang-.58,ang+.58,13,Color(cor,op*(1.-u)),1.27,true)

func voar(a,c,id:int,p:Vector2,w:float,t:float,tom:Color) -> void:
	var h := altura(id,w)
	var inclina := sin(t*2.3)*.082
	brilho(a,c,p,w*1.84,Color("ffa85f") if id%2 else Color("68c3ff"),.14*tom.a)
	var op := tom.a
	var pulso := .5+.5*sin(t*4.5)
	match id:
		Ator.DISCO:
			var vaca := p+Vector2(.13*sin(t*1.94),.59+.53*(.5+.5*cos(t*2.34)))*w
			facho(c,p+Vector2(0,h*.2),vaca+Vector2.DOWN*17.,w*.32,VERDE,.41*op)
			brilho(a,c,vaca,w*.9,VERDE,.29*op)
			ator(a,c,Ator.VACA,vaca,w*.41,tom,.32*sin(t*3.4))
		Ator.PIRATA:
			var gancho := p+Vector2(0,h*.4)
			var ang := .41*sin(t*2.7)
			var q := gancho+Vector2(0,.56*w).rotated(ang)
			cabo(c,gancho,q)
			ator(a,c,Ator.ANCORA,q,.34*w,tom,ang)
		Ator.CARRUAGEM, Ator.LIVRO:
			for i in 9:
				var u := fposmod(t*.82+i*.3336,1.)
				var q := p+Vector2(.3+u*1.23,u*.72*sin(t*2.3+i*14.))*w
				a.energia.estrela(c,q,4.*(1.-u),Color(MEL,op*(1.-u)))
		Ator.CARRO, Ator.NAVE, Ator.ONIBUS:
			rastro(a,c,p+Vector2(.44*w,h*.18),t,w*.79,GELO,op)
		Ator.CASA:
			vapor(a,c,p+Vector2(.17*w,-h*.08),t,43.,Color("ded4fc"),.62*op)
		Ator.OLHO:
			facho(c,p+Vector2(-.23*w,0),p+Vector2(-1.76,.94+sin(t*1.95)*.88)*w,.5*w,VERDE,.31*op)
		Ator.DRAGAO:
			var ardor := smoothstep(.14,.89,sin(t*2.1))
			if ardor>0.:
				var boca := p+Vector2(-w*.44,h*.16)
				var dir := Vector2(-1.,.33+.17*sin(t*5.))
				facho(c,boca,boca+dir*w*ardor,w*.16,FOGO,.65*op)
				rastro(a,c,boca,t,w*ardor,MEL,op,dir)
		Ator.GALEAO:
			vapor(a,c,p+Vector2(.36*w,h*.23),t,69.,GELO,.74*op)
		Ator.BALEIA:
			for j in 11:
				var u := fposmod(t+j/11.,1.)
				var q := p+Vector2((1.-(j%2)*2.)*u*.26-.08,-.16-1.62*u*(1.-u))*w
				c.draw_circle(q,2.6-u,Color(GELO,(1.-u)*op))
	ator(a,c,id,p,w,tom,inclina)
	match id:
		Ator.DISCO:
			for k in 5:
				var q := p+Vector2((k-2)*.145*w,h*.19).rotated(inclina)
				brilho(a,c,q,15.,GELO,(.56+.43*sin(8.*t+k*1.25))*op)
		Ator.PIRATA, Ator.CARRUAGEM, Ator.GALEAO:
			brilho(a,c,p+Vector2(0,h*.26),w*.87,GELO if id==Ator.GALEAO else MEL,(.21+.34*pulso)*op)
		Ator.LIVRO:
			var origen := p+Vector2(0,h*.08)
			var u := fposmod(t*1.93,1.)
			var pagina := Vector2(cos(PI*u)*.24,-.06-.16*sin(PI*u))*w
			c.draw_colored_polygon(PackedVector2Array([origen,origen+pagina,origen+pagina+Vector2(-3.,-9.),origen+Vector2(-3.,-7.)]),Color("ffedae",op*.76))
		Ator.TV:
			var q := p+Vector2(-.16*w,(pulso-.36)*h*.24)
			c.draw_line(q-Vector2(9.,0),q+Vector2(9.,0),Color(GELO,.67*op),1.2,true)
			pulsos(c,p+Vector2(.17,-.39)*w,t,23.,-1.,GELO,op)
		Ator.BIPLANO, Ator.POLVO:
			var plano := id==Ator.BIPLANO
			var eje := p+Vector2(-.424*w,.05*h) if plano else p-Vector2(0,h*.404)
			var pala := Vector2(.34*w*cos(t*29.),3.*sin(t*29.)).rotated(inclina+(PI/2. if plano else 0.))
			c.draw_line(eje-pala,eje+pala,Color(MEL,op*.89),2.,true)
			if not plano: bolhas(c,p+Vector2(-.04*w,.26*h),t,h*.5,GELO,op)
		Ator.OLHO:
			brilho(a,c,p-Vector2(.23*w,0),w*.55,VERDE,(.28+.5*pulso)*op)
			a.engrenagem(c,p+Vector2(w*.26,-.025*h),w*.095,t*3.,Color(MEL,op*.8))
		Ator.PLANETAS:
			for j in 3:
				var q := p+Vector2(.46*w*cos(t*2.+j*2.1),.17*h*sin(t*2.+j*2.1)).rotated(.79*j)
				brilho(a,c,q,22.,UVA,op*.87)
				a.energia.estrela(c,q,4.,Color("fffbc3",op))

func veiculo(a,c,id:int,pe:Vector2,w:float,t:float,viagem:float,tom:Color) -> void:
	var h := altura(id,w)
	var p := pe-Vector2(0,h*.5-.5)
	var op := tom.a
	var l := p+Vector2(-w*.39,h*.06)
	var sirene := .5+.5*sin(11.*t)
	a.piso.nuvem(c,pe,Vector2(w*1.36,9.),Color("0b071991"))
	if id in [Ator.KART,Ator.CAVEIRA,Ator.ESPINHOS,Ator.MOTO]:
		var cor := UVA if id==Ator.MOTO else FOGO
		rastro(a,c,p+Vector2(w*.38,h*.08),t,w*.7,cor,op)
		if id==Ator.MOTO:
			for j in 3:
				c.draw_line(pe+Vector2(0,-8.-j*4.),pe+Vector2(w*(.87+j*.26),-8.-j*4.),Color(cor,op*.29),1.4,true)
	elif id in [Ator.CHA,Ator.COZINHEIRO,Ator.POCAO,Ator.TREM]:
		var cor := VERDE if id==Ator.POCAO else Color("f2d9ee")
		var topo := p+Vector2(-w*.25,-h*.31)
		if id==Ator.CHA: topo += Vector2(-.18*w,.035*h)
		vapor(a,c,topo,t,w*.77,cor,.51*op)
	else:
		facho(c,l,l+Vector2(-w*.91,h*.28),.25*h,MEL,.26*op)
	ator(a,c,id,p,w,tom)
	for roda in RODAS[id-16]:
		var q := p+Vector2(roda.x,roda.y)*w
		var r:float = w*roda.z
		var ang:float = -viagem/r
		for passo in [0.,2.094,4.189]:
			var v := Vector2.from_angle(ang+passo)*r
			c.draw_line(q+v*.23,q+v*.84,Color(UVA if id==Ator.MOTO else MEL,.6*op),.94,true)
	match id:
		Ator.BOMBEIRO, Ator.CACADOR:
			var farol := p+Vector2(-w*.21,-h*.31)
			brilho(a,c,farol,w*.69,FOGO,op*sirene)
			brilho(a,c,farol+Vector2(w*.31,0),w*.64,GELO,op*(1.-sirene))
		Ator.ROBO:
			var q := p+Vector2(.258*w,-.196*h)
			var v := Vector2.from_angle(t*5.)*9.
			for lado in [-1.,1.]:
				c.draw_circle(q+v*lado,4.,Color(MEL,op),false,1.7,true)
		Ator.TREM:
			var manivela := p+Vector2(-.14*w,.24*w)+Vector2.from_angle(-viagem/(.1156*w))*4.
			c.draw_line(manivela,manivela+Vector2(.39*w,-.04*w),Color("edbe86",op),2.3,true)
		Ator.POCAO:
			var q := p+Vector2(-.24*w,h*.16)
			brilho(a,c,q,.55*w,VERDE,op*(.41+.22*sirene))
			bolhas(c,q,t,h*.34,VERDE,op)
		Ator.EMPILHADEIRA:
			brilho(a,c,p+Vector2(.13*w,-.34*h),.56*w,MEL,op*sirene)
		Ator.SONDA:
			pulsos(c,p+Vector2(w*.26,-h*.35),t,.5*w,-.91,MEL,op)
		Ator.VAGONETE, Ator.BAU:
			var q := p+Vector2(.21*w*cos(t*3.),-.25*h)
			brilho(a,c,q,w*.56,FOGO,.54*op)
			a.energia.estrela(c,q,5.+sirene*3.,Color(MEL,op))
		Ator.TEATRO:
			facho(c,p,p-Vector2(sin(t*4.)*w,h),26.,MEL,.48)
		_:
			brilho(a,c,l,w*.33,MEL,.43*op)

func atracao(a,c,id:int,pe:Vector2,w:float,t:float,trilho:float,tom:Color) -> void:
	var h := altura(id,w)
	var p := pe-Vector2(0,h*.5)
	var pulso := .5+.5*sin(t*4.6)
	var ang := 0.
	var op := tom.a
	match id:
		Ator.ESCAFANDRO, Ator.RELOGIO, Ator.URSO:
			var eixo := Vector2(pe.x,trilho+4.)
			ang = .19*sin(t*2.36)
			p = eixo+(p-eixo).rotated(ang)
			cabo(c,eixo,p)
			if id==Ator.URSO:
				var gancho := p-Vector2(0,h*.51)
				c.draw_arc(gancho,13.,.51,PI-.51,12,Color("74424a"),3.1,true)
				c.draw_circle(gancho,4.,Color("b67e52"))
			elif id==Ator.ESCAFANDRO:
				facho(c,p,p+Vector2(-132.,sin(t*2.1)*33.),37.,MEL,.28*op)
		Ator.PROJETOR:
			facho(c,p-Vector2(w*.37,0),p-Vector2(w*3.1,h*.4),41.,MEL,op*(.23+.1*sin(28.*t)))
		Ator.GATO:
			p += Vector2(sin(t*1.45)*26.,cos(t*2.14)*15.)
			ang = sin(t*1.45)*.23
		Ator.FANTASMA:
			p += Vector2(cos(t*1.84)*29.,sin(t*3.24)*10.)
			ang = .17*sin(t*2.)
			vapor(a,c,p,t,42.,GELO,op*.64)
		Ator.MARTELO:
			var u := fposmod(t*.82,1.)
			ang = -1.49*(smoothstep(.13,.32,u)-smoothstep(.4,.96,u))
			p = pe+Vector2(0,-.46*h).rotated(ang)
			if u>.31 and u<.74: a.gorila.fagulhas(c,pe-Vector2(.8*h,0),(u-.31)/.43,MEL,29.,9)
		Ator.ASTRONAUTA:
			p += Vector2(sin(t*1.74)*18.,cos(t*2.1)*9.)
			ang = .28*sin(t*1.32)
			var antes := p
			for j in range(1,11):
				var q := p+Vector2(6.*j,sin(j*.68+t*2.)*7.+j*j*.59)
				cabo(c,antes,q)
				antes = q
		Ator.SATELITE:
			p.y += 9.*sin(t*1.7)
			ang = t*.78
			pulsos(c,p+Vector2.UP.rotated(ang)*h*.43,t*.93,w*.6,ang-PI*.5,GELO,op)
	ator(a,c,id,p,w,tom,ang)
	match id:
		Ator.ESCAFANDRO:
			bolhas(c,p+Vector2(-.31*w,0),t,w,GELO,op)
			brilho(a,c,p,45.,MEL,(.24+.38*pulso)*op)
		Ator.RELOGIO:
			var q := p+Vector2(0,h*.11).rotated(ang)
			c.draw_line(q,q+Vector2.from_angle(t*4.7)*w*.34,Color("4e1d2a"),1.5,true)
			c.draw_line(q,q+Vector2.from_angle(t*.52)*w*.21,Color("492035"),1.8,true)
		Ator.ROSA:
			brilho(a,c,p,w*1.3,Color("fe455f"),op*(.28+.38*pulso))
			for j in 4:
				var u := fposmod(t*.44+j*.25,1.)
				var q := p+Vector2(w*.21*sin(t*3.+j),h*(u*.57-.27))
				c.draw_line(q,q+Vector2(2.,1.),Color("ff7787",op),1.8,true)
		Ator.FLIPERAMA:
			var q := p+Vector2(-w*.273,-h*.32)
			for j in 4:
				var z := q+Vector2(3.6*j,3.*posmod(floori(t*6.)+j*3,5))
				c.draw_rect(Rect2(z,Vector2(3.,3.)),Color([GELO,MEL,UVA,VERDE][j],op))
			brilho(a,c,q+Vector2(7.,5.),w*.73,UVA,.37*op)
		Ator.PROJETOR:
			for lado in [-1.,1.]:
				var q := p+Vector2((.098+.166*lado)*w,-h*.344)
				var v := Vector2.from_angle(t*6.)*w*.117
				c.draw_line(q-v,q+v,Color(MEL,op*.88),1.34,true)
		Ator.CAPSULA:
			bolhas(c,p+Vector2(0,h*.31),t,h*.62,VERDE,op)
			brilho(a,c,p,w*1.44,VERDE,(.26+.22*pulso)*op)
		Ator.ESPADA:
			var q := p+Vector2(0,h*(.12-pulso*.38))
			brilho(a,c,q,36.,GELO,op*.69)
			a.energia.estrela(c,q,6.,Color("fcffe0",op))
