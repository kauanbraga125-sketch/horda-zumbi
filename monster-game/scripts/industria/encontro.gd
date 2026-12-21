extends RefCounted
## Dois encontros com o mesmo gorila articulado da pista. Os movimentos,
## cortes e sons seguem o relógio da campanha, inclusive ao pular a cena.
const D := preload("duelo.gd")
const Metal := preload("ferragens.gd")
const OURO := Color("ffc979")
const MAR := Color("87dcff")
const MENTA := Color("81ffe5")
const VERMELHO := Color("ff3259")
const MARFIM := Color("fff4d9")
const NOITE := Color("0d0a1d")
const ROSTOS := [Rect2(3,1,581,537), Rect2(590,1,582,537), Rect2(3,561,581,542), Rect2(590,561,582,542)]
const SOM_CEU := [[.39,"thunder",-15], [1.12,"metal_push",-17], [1.59,"ape",-17], [2.54,"tunnel",-14],
	[3.35,"space_dash",-15],[3.92,"heavy_land",-12],[4.02,"explosion",-13],[4.51,"guard",-15],
	[5.62,"breath",-15],[6.69,"space_boost",-15],[7.02,"ape",-13],[7.53,"impact",-17]]
const SOM_LAB := [[.34,"metal_push",-17],[.85,"space_boost",-16],[1.04,"ape",-13],[2.46,"guard",-14],
	[3.15,"tunnel",-14],[3.84,"heavy_land",-15],[4.53,"metal_push",-13],[5.02,"space_dash",-12],
	[5.61,"explosion",-13],[6.15,"guard",-15],[7.05,"jump",-13],[8.07,"explosion",-16],
	[8.56,"space_boost",-14],[10.25,"space_smash",-14],[10.91,"guard",-14],[11.70,"jump",-11],[12.47,"glass_break",-16]]

func som(g,antes:float,t:float,ceu:bool) -> void:
	for marca in (SOM_CEU if ceu else SOM_LAB):
		if antes<marca[0] and t>=marca[0]:
			if marca[1] in ["thunder","ape","breath","impact"]: g.sound.play_extra(marca[1],marca[2])
			else: g.sound.play(marca[1],marca[2])

func impulso(t:float,inicio:float,meio:float,fim:float) -> float:
	return smoothstep(inicio,meio,t)*(1.-smoothstep(meio,fim,t))

func tranco(t:float,bate:float,tam:float) -> Vector2:
	var dt := t-bate
	if dt<0. or dt>.36: return Vector2.ZERO
	return Vector2(sin(dt*91.),sin(dt*72.))*tam*(1.-smoothstep(.0,.36,dt))

func fundo(a,c,v:Rect2,id:int,t:float,pos:Vector2,altura:float) -> float:
	var h := maxf(altura,1.016*v.size.x/2.+absf(pos.x-640.))
	a.foto(c,"trecho%d"%id,pos,h,Color("ccb9e4") if id==3 else Color("afa0cb"))
	a.particulas(c,v,id,t,0.)
	for lado in [-1,1]:
		a.piso.nuvem(c,Vector2(v.position.x if lado<0 else v.end.x,361.),Vector2(545,1160),Color("0f0824a9"))
	return h

func passarela(a,c,v:Rect2,y:float,d:float,dist:=1.) -> void:
	var l := 682.*dist
	var tex:Texture2D=a.textura("sinal-pisos")
	for j in range(floori((v.position.x+d)/l),ceili((v.end.x+d)/l)):
		var x:=j*l-d
		c.draw_texture_rect_region(tex,Rect2(x,y,l+.5,74.*dist),Rect2(58,765,1420,151),Color("eed3cf"))
		c.draw_texture_rect_region(tex,Rect2(x,y+73.*dist,l+.5,75.*dist),Rect2(58,487,1420,140),Color("8a7c92"))
	c.draw_line(Vector2(v.position.x,y+1.),Vector2(v.end.x,y+1.),Color("edd7ac"),2.1,true)

func chuva(c,v:Rect2,t:float,vento:float) -> void:
	for i in 68:
		var p:=Vector2(v.position.x+fposmod(i*281.-t*240.*vento,v.size.x+45.),fposmod(i*151.+t*(720.+i%5*55.),710.))
		c.draw_line(p,p+Vector2(-13.*vento,31.),Color("c8b5ff42"),1.1+(i%2)*.65,true)

func fumaca(a,c,p:Vector2,t:float,d:float,l:float,tom:Color) -> void:
	for j in 6:
		var k:=fposmod(t*.63+j*.167,1.)
		var q:=p+Vector2(d*k*l,-k*l*.31+sin(j+t*2.)*l*.06)
		a.gorila.cargas.sprite(a,c,4,q,l*(.37+.64*k),.34*sin(j)+k*.71,Color(tom,tom.a*sin(k*PI)))

func heroi(a,c,indice:int,x:float,h:float,t:float,ang:=0.) -> Vector2:
	var p:=Vector2(x,605.-h*.5+sin(t*3.)*3.5)
	a.piso.nuvem(c,p+Vector2(40,75),Vector2(h*1.7,h*1.83),Color("100824e8"))
	a.foto(c,"vigias_do_ceu",p,h,Color.WHITE,ang,false,ROSTOS[indice])
	return p

func mar(a,g,c,v:Rect2,t:float) -> void:
	var b=a.gorila
	var f=g.runner.fabrica
	if t<2.6:
		var impacto:=tranco(t,.42,6.)+tranco(t,1.61,4.)
		var cam:=Vector2(600.+42.*t,359.)+impacto
		fundo(a,c,v,3,t,cam,762.+19.*t)
		var trovoada:=impulso(t,.27,.42,.74)
		if trovoada>.01:
			b.raio(a,c,Vector2(783.,10.),Vector2(477.,343.),t,MAR,1.64,trovoada)
			c.draw_rect(v,Color(MAR,.13*trovoada))
		passarela(a,c,v,508.+impacto.y,-243.*t,.88)
		var x:=1618.-364.*t+impacto.x
		var pe:Vector2=b.esteira(a,c,Vector2(x,509.+impacto.y),412.,t*270.,t,0.)
		var corpo:Dictionary=b.monstro(a,c,pe,300.,t,.12,0.,99.,.66,0.,t>1.6,Color("65517e"))
		a.piso.nuvem(c,corpo.olho,Vector2(117,55),Color("ff267bb9"))
		fumaca(a,c,Vector2(x+118.,462.),t,1.69,184.,Color("9885cc91"))
		for i in 3:
			var id:String=f.bando[i] if i else "ferrugem"
			var p:=Vector2(917.+i*183.-235.*t,225.+i*49.+sin(t*3.3+i*1.8)*39.)
			a.ave(c,p,110.-i*13.,t+i*.42,true,Color.WHITE,id)
		chuva(c,v,t,1.25)
		heroi(a,c,1,184.+96.*smoothstep(.02,.93,t),373.+t*19.,t,-.04+trovoada*.034)
		# A torre passa diante da câmera no corte para o punho.
		if t>1.89:
			a.foto(c,"sinal-pecas",Vector2(-430.+1430.*(t-1.89),382.),937.,Color("3b2a52"),0.,false,Rect2(1209,35,298,415))
	elif t<5.67:
		var u:=t-2.6
		var impacto:=tranco(t,4.02,10.)
		fundo(a,c,v,3,t,Vector2(688.-u*46.,409.)+impacto,941.+45.*u)
		passarela(a,c,v,531.+impacto.y,-t*244.,1.31)
		var pe:Vector2=b.esteira(a,c,Vector2(1001.-66.*smoothstep(0.,1.37,u),533.)+impacto,576.,270.*t,t,.6)
		var escudo:=smoothstep(2.81,3.99,t)*(1.-smoothstep(4.32,5.48,t))
		var corpo:Dictionary=b.monstro(a,c,pe,412.,t,.0,0.,99.,.47,0.,t>3.68 and t<4.57,Color("e2cce7"),0,escudo,0.,.39*escudo)
		var ponto:=Vector2(741.,191.)
		var vinda:=clampf((t-2.68)/1.34,0.,1.)
		if t<4.02:
			ponto=Vector2(21.,-39.).lerp(ponto,vinda)+Vector2(0.,54.*sin(PI*vinda))
			b.cargas.fogo(a,c,ponto,t,-1.,1.25)
			b.cargas.caixa(a,c,0,ponto,83.,t,-3.+vinda*3.,1.)
		else:
			b.cargas.detonar(a,c,0,ponto,t-4.02,265.)
			b.engrenagens_soltas(a,c,ponto,t-3.96,Color.WHITE)
		var asa:=smoothstep(3.01,3.86,t)
		var sair:=smoothstep(4.66,5.67,t)
		var ave:=Vector2(663.+asa*21.-sair*195.,177.+asa*108.+sin(t*5.)*14.+sair*16.)
		a.ave(c,ave,123.,t,t<3.92 or t>4.78,Color.WHITE,"ferrugem")
		if t>=4.02:
			a.piso.nuvem(c,corpo.mao,Vector2.ONE*171.,Color(OURO,.74*(1.-smoothstep(4.05,4.56,t))))
		chuva(c,v,t,1.)
		heroi(a,c,0,204.+52.*smoothstep(2.68,4.42,t),332.+u*22.,t,.015)
	else:
		var u:=t-5.67
		var choque:=impulso(t,6.51,6.97,8.5)
		var impacto:=tranco(t,6.96,9.)
		fundo(a,c,v,3,t,Vector2(481.+u*46.,407.)+impacto,1113.+37.*u)
		c.draw_rect(v,Color(NOITE,.31))
		var h:=745.+68.*smoothstep(0.,2.75,u)
		var pe:=Vector2(943.-48.*u,330.+h*.501)+impacto
		var corpo:Dictionary=b.monstro(a,c,pe,h,t,0.,0.,t-6.96 if t>6.96 else 99.,.78,0.,choque>.29,Color.WHITE,0,0.,.22*choque,.47*(1.-choque))
		var foco:Vector2=corpo.fecho
		a.piso.nuvem(c,foco,Vector2(315.,227.),Color(VERMELHO,.36+choque*.41))
		b.corrente(a,c,corpo,t,.1+choque*.87)
		if choque>.03: b.raio(a,c,Vector2(v.end.x,65.),foco,t,VERMELHO,1.42,choque)
		a.ave(c,Vector2(372.-u*93.,330.+34.*sin(t*3.)+u*16.),175.,t,false,Color.WHITE,"ferrugem")
		chuva(c,v,t,.7)

func laboratorio(a,g,c,v:Rect2,t:float) -> void:
	var b=a.gorila
	if t<3.2:
		var choque:=impulso(t,.39,1.12,1.83)+impulso(t,2.12,2.47,3.08)
		var impacto:=tranco(t,1.08,7.)+tranco(t,2.46,5.)
		var cam:=Vector2(689.-t*37.,366.)+impacto
		var h:=fundo(a,c,v,4,t,cam,787.+42.*t)
		var tex:Texture2D=a.textura("trecho4")
		var tam:=tex.get_size()*h/tex.get_height()
		var pe:=Vector2(882.-32.*t,651.+14.*t)+impacto
		var escala:=589.+t*36.
		# A corrente passa por trás da cabeça, presa às válvulas da mochila.
		for i in 2:
			var de:=Vector2(745.+i*400.,-25.)
			var para:=pe+Vector2(19.+i*124.,-791.)*escala/938.
			Metal.elo(c,a.textura("travas"),de,para,.9)
		var corpo:Dictionary=b.monstro(a,c,pe,escala,t,0.,0.,t-1.08 if t>=1.08 else 99.,.85,0.,choque>.33,Color.WHITE,0,0.,.69*choque,.6-.55*choque)
		b.corrente(a,c,corpo,t,.29+.71*choque)
		for k in [.691,.887]:
			var origem:=cam+tam*Vector2(k-.5,-.304)
			b.raio(a,c,origem,corpo.fecho,t+k,MAR,1.36,choque)
		b.fagulhas(c,corpo.fecho,fposmod(t*1.6,1.),MAR,153.,15)
		var alvo:Vector2=corpo.fecho
		a.piso.nuvem(c,alvo,Vector2.ONE*206.,Color(VERMELHO,.49+.38*sin(7.*t)))
		heroi(a,c,2,216.+43.*smoothstep(0.,.96,t),438.+18.*t,t,-.045+.018*sin(t*4.))
	elif t<6.:
		var u:=t-3.2
		var cam:=Vector2(547.+u*61.,418.)+tranco(t,5.61,8.)
		fundo(a,c,v,4,t,cam,838.)
		passarela(a,c,v,527.,t*94.)
		var pe:Vector2=b.esteira(a,c,Vector2(989.-19.*u,527.),468.,188.*t,t,.42)
		var elevar:=impulso(t,3.2,3.56,3.84)
		var soco:=smoothstep(3.51,3.84,t)*(1.-smoothstep(3.95,4.42,t))
		var choque:=t-5.61
		var corpo:Dictionary=b.monstro(a,c,pe,352.,t,elevar,soco,choque if choque>0. else 99.,.7,0.,t>5.61)
		b.corrente(a,c,corpo,t,.5)
		var vigia:=heroi(a,c,3,215.+49.*smoothstep(3.2,4.43,t),407.+18.*u,t)
		var ima:=vigia+Vector2(143.,-87.)
		var p:Vector2=corpo.mao+Vector2(-42.,-24.)
		if t>3.84:
			var k:=smoothstep(3.84,4.57,t)
			p=Vector2(761.,281.).lerp(ima+Vector2(104.,-13.),k)-Vector2(0.,108.*sin(PI*k))
		var atrair:=impulso(t,3.82,4.62,5.19)
		a.piso.nuvem(c,ima,Vector2.ONE*(79.+111.*atrair),Color(MAR,.27+.66*atrair))
		if t>4.98:
			var k:=clampf((t-4.98)/.63,0.,1.)
			p=p.lerp(corpo.fecho,k)-Vector2(0.,103.*sin(PI*k))
			if t<5.61: b.cargas.fogo(a,c,p,t,-1.,1.28)
		if t<5.61:
			b.raio(a,c,ima,p,t,MAR,1.1,atrair)
			b.cargas.caixa(a,c,0,p,89.*smoothstep(3.2,3.49,t),t,.13*sin(13.*t),atrair)
		else: b.cargas.detonar(a,c,0,corpo.fecho,choque,182.)
	else:
		demonstrar(a,g,c,v,t)

func demonstrar(a,g,c,v:Rect2,t:float) -> void:
	# Um movimento por plano. A parábola do exemplo vem da física do salto real.
	var n:=mini(2,floori((t-6.)/2.2))
	var u:=t-6.-2.2*n
	var b=a.gorila
	var cor:Color=D.COR[n]
	fundo(a,c,v,4,t,Vector2(658.-u*37.,382.),871.)
	c.draw_rect(v,Color(NOITE,.34))
	passarela(a,c,v,523.,t*257.)
	var base:=Vector2(1034.-u*29.,523.)
	var pe:Vector2=b.esteira(a,c,base,411.,t*263.,t,.65)
	var curva:=impulso(u,-.11,.24,.53)
	var soco:=impulso(u,.25,.53,1.08)
	var corpo:Dictionary=b.monstro(a,c,pe,317.,u,curva,soco,99.,.56,0.,soco>.47,Color("cdbcd6"),n)
	var caixa:Vector2=corpo.mao-Vector2(33.,21.)
	var inicio:=Vector2(1020.,461.)+Vector2(-190.,[-162.,-262.,-206.][n])
	var k:=clampf((u-.53)/.97,0.,1.)
	var chao:=523.
	var x:=364.
	var meio:=Vector2(x,chao-[36.,D.ALTA,D.CENTRO][n])
	var salto:float=u-[.61,99.,1.16][n]
	var perfil:=HordeBalance.jump_profile(.77 if n==0 else .065)
	var amostras:Array=perfil.samples
	var i:=clampi(roundi(salto*120.),0,amostras.size()-1)
	var y:float=chao+amostras[i].y
	var ar:bool=i>0 and i<amostras.size()-1
	var velocidade:float=(amostras[i].y-amostras[maxi(i-1,0)].y)*120.
	var estado:=("rise" if velocidade<0. else "fall") if ar else "run"
	var acao:=smoothstep(1.5,1.87,u)
	a.piso.nuvem(c,Vector2(x,chao),Vector2(149.,27.),Color("0b0519ee"))
	if ar:
		for j in range(0,amostras.size(),6):
			var vj:Vector2=amostras[j]
			var pos:=Vector2(x+(vj.x-salto)*248.,chao+vj.y-5.)
			c.draw_circle(pos,2.75,Color(cor,.7))
	g.actor.paint(c,0,Vector2(x,y),119.,acao if u>1.5 else t*1.65,"capture" if u>1.5 and u<1.89 else estado,t,0.,Color.WHITE,false,1.,true,maxf(salto,0.),velocidade)
	if u<.53:
		b.cargas.caixa(a,c,n,caixa,65.*smoothstep(.0,.18,u),t,.2*curva,.67)
	elif u<1.5:
		caixa=inicio.lerp(meio,k)-Vector2(0.,sin(PI*k)*[51.,13.,10.][n])
		b.cargas.campo(a,c,n,caixa,t,k,0.,k>.41,smoothstep(.08,.44,k))
	elif u<2.03:
		var lancar:=smoothstep(1.69,2.03,u)
		caixa=meio.lerp(Vector2(x+82.,y-48.),smoothstep(1.50,1.67,u))
		caixa=caixa.lerp(corpo.fecho,lancar)-Vector2(0.,sin(PI*lancar)*101.)
		b.raio(a,c,Vector2(x+52.,y-51.),caixa,t,cor,.77,1.-lancar)
		if n==2 and u<1.66:
			for lado in [-1.,1.]: b.cargas.caixa(a,c,n,caixa+Vector2(0,lado*116.*(1.-smoothstep(1.5,1.66,u))),61.,t)
		else: b.cargas.caixa(a,c,n,caixa,63.,t,lancar*PI*2.,1.)
	else: b.cargas.detonar(a,c,n,corpo.fecho,u-2.03,145.)
	# Marca o tipo de caixa mesmo antes do primeiro disparo.
	a.piso.nuvem(c,Vector2(151,184),Vector2(270,242),Color("110a24fa"))
	var miolo:=Vector2(158.,182.+3.*sin(t*6.))
	c.draw_circle(miolo,76.,Color("160f24ed"))
	c.draw_arc(miolo,77.,0.,TAU,48,Color("7f5347"),3.,true)
	c.draw_arc(miolo,74.,-PI*.5,TAU*clampf(u/2.2,0.,1.)-PI*.5,48,cor,3.7,true)
	for lado in [-1.,1.]:
		var q:=miolo+Vector2(79.*lado,0)
		c.draw_circle(q,5.,OURO)
		c.draw_circle(q,2.,NOITE)
	b.cargas.caixa(a,c,n,miolo,95.,t,0.,.2)

func legenda(a,g,c,v:Rect2,t:float,dur:float,ceu:bool) -> void:
	var trecho:=[0.,2.6,4.12,5.86] if ceu else [0.,3.2,6.,8.2,10.4]
	var indice:=0
	for j in trecho.size():
		if t>=trecho[j]: indice=j
	var cor:Color=MAR if ceu else MENTA
	var quem:String
	var fala:String
	if ceu:
		quem=["VIGIA","LIA","LIA","VIGIA"][indice]
		fala=["Saiam dos trilhos! Ele vem na nossa direção!","Ferrugem, cuidado!","Ele salvou o Ferrugem!","Aquela luz vermelha… É uma coleira?"][indice]
	else:
		quem=["LIA","VIGIA","FOGO","PLASMA","CAMPO MAGNÉTICO"][indice]
		fala=["É a coleira, pai! O choque força ele a atacar!","Três desvios, uma caixa de volta! Quatro golpes soltam a coleira!","Pule e segure para passar por cima.","A roxa passa por cima. Fique no chão!","Toque rápido e solte para passar pelo meio."][indice]
		if indice>1: cor=D.COR[indice-2]
	var titulo: String = "MAR DE CHAMINÉS" if ceu else "LABORATÓRIO DOS ESQUECIDOS"
	moldura(a,g,c,v,t,dur,trecho,titulo,quem,fala,cor)

func moldura(a,g,c,v:Rect2,t:float,dur:float,trecho:Array,titulo:String,quem:String,fala:String,cor:Color) -> void:
	var ui=g.home_menu
	c.draw_rect(Rect2(v.position.x,v.position.y,v.size.x,68.-v.position.y),NOITE)
	c.draw_rect(Rect2(v.position.x,582,v.size.x,v.end.y-582),NOITE)
	for y in [67.,583.]:
		c.draw_line(Vector2(v.position.x,y),Vector2(v.end.x,y),Color("85574e"),3.)
		c.draw_line(Vector2(v.position.x,y-1),Vector2(v.end.x,y-1),Color(OURO,.69),1.)
	# Moldura de latão, carretel e indicadores de plano.
	a.gorila.peca(a,c,a.gorila.RODA,Vector2(64.,34.),43.,t*.36)
	ui.label(g,titulo,Vector2(101.,44.),26,cor,false,800)
	ui.label(g,"TOQUE PARA PULAR A CENA",Vector2(1126.,41.),16,Color("dbcee7"),true,227)
	var distancia:=minf(167.,28.+quem.length()*7.2)
	for lado in [-1.,1.]:
		var p:=Vector2(640.+lado*distancia,614.)
		c.draw_line(p,p+Vector2(103.*lado,0),Color("936052"),1.6,true)
		c.draw_colored_polygon(PackedVector2Array([p+Vector2(-5,0),p+Vector2(0,-4),p+Vector2(5,0),p+Vector2(0,4)]),OURO)
	ui.label(g,quem,Vector2(640,622),22,cor,true,350)
	ui.label(g,fala,Vector2(640,666),31,MARFIM,true,1130)
	for n in trecho.size():
		var l:float=trecho[n]/dur
		var fim:float=(trecho[n+1] if n+1<trecho.size() else dur)/dur
		var ini:=317.+646.*l
		var tam:=646.*(fim-l)-8.
		c.draw_rect(Rect2(ini,695.,tam,3.),Color("47324b"))
		if t>trecho[n]:
			c.draw_rect(Rect2(ini,695.,tam*clampf((t/dur-l)/(fim-l),0.,1.),3.),cor)
	c.draw_rect(v,Color(NOITE,1.-smoothstep(0.,.23,minf(t,dur-t))))

func filme(a,g,c,v:Rect2,t:float,dur:float,ceu:bool) -> void:
	c.draw_rect(v,NOITE)
	if ceu: mar(a,g,c,v,t)
	else: laboratorio(a,g,c,v,t)
	legenda(a,g,c,v,t,dur,ceu)

