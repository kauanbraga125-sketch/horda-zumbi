extends "res://scripts/torre_trajeto.gd"

func desenhar(g,b)->void:
	usar(g,g,b.tempo)
	c.draw_rect(g.full_rect(),BREU)
	var t:float=b.t
	match b.fase:
		b.Parte.PAINEL:painel(t)
		b.Parte.SALTO:salto_ilha(g,b)
		b.Parte.ENTRADA,b.Parte.DUELO,b.Parte.QUEDA:torre(g,b)
		b.Parte.PORTA,b.Parte.ABRACO,b.Parte.INDUSTRIA:final(g,b)
	if b.dano>.0:
		var f:float=b.dano
		c.draw_rect(TELA,Color(RUBI,.19*f))
		luz(Vector2(0,355),224.,RUBI,f,3.)
		luz(Vector2(1280,355),224.,RUBI,f,3.)
	if b.fase<b.Parte.ABRACO:
		var p:=Vector2(1227,47)
		disco(p,26,Color(BREU,.86))
		arco(p,26,0,TAU,Color(MEL,.84),1.7)
		for x in [-6,6]:linha(p+Vector2(x,-10),p+Vector2(x,10),NEVE,5.)
	else:texto("PULAR   ›",Vector2(1206,80),19,MEL)
	var fade:=0. if b.fase==b.Parte.SALTO else 1.-smoothstep(.0,.18,t)
	if b.fase==b.Parte.INDUSTRIA:fade+=smoothstep(4.64,5.27,t)
	if fade>0.:c.draw_rect(g.full_rect(),Color(BREU,fade))

func painel(t:float)->void:
	# Todos os elementos da tomada usam as coordenadas da mesma imagem do painel.
	var k:=1.075-.052*smoothstep(.0,3.24,t)
	var fator:float=720./(tex.circuito.get_height()*.5-8.)*k
	var z:float=fator*tex.circuito.get_width()/800.
	var meio:=Vector2(640,360)
	var centro:=Vector2(400.,200.)
	fundo("circuito",k,Vector2(.5,.5),Color("c3bcd6"),1)
	for j in 2:
		var tempo:=.83+.69*j
		var u:=smoothstep(tempo-.72,tempo,t)
		var x:float=CENTROS[j].x
		var p:Vector2=meio+(CENTROS[j]-centro)*z
		var q:=p+Vector2((-350.+700.*j)*(1.-u),-142.*sin(PI*u)-35.*(1.-u))
		luz(q,134.,AZUL,.38)
		peca("relogio",FUS,q,189.*z,(j*2.-1.)*(1.-u))
		if u>.985:
			for pos in [Vector2(x-30,132),Vector2(x+12,132),Vector2(x-30,285),Vector2(x+12,285)]:
				var reg:=Rect2((pos+Vector2(0,400))*tex.circuito.get_width()/800.,Vector2(18.,38.)*tex.circuito.get_width()/800.)
				c.draw_texture_rect_region(tex.circuito,Rect2(meio+(pos-centro)*z,Vector2(18.,38.)*z),reg,Color("e5d9e3"))
			var led:=meio+(Vector2(x,104.)-centro)*z
			disco(led,11.*z,Color("147681"))
			estrela(led,26.,MUSGO)
			for lado in [-1.,1.]:
				var ponta:=p+Vector2(0,lado*74.*z)
				estrela(ponta,26.,AZUL,.75)
				faiscas(ponta,t-tempo,MEL,132.,17)
			raio(p-Vector2(0,42.*z),p+Vector2(0,42.*z),AZUL,.87,6.)
	if t>1.54:
		for lado in [-1.,1.]:
			var a:=meio+(Vector2(400.+lado*65.,104.)-centro)*z
			var b:=meio+(Vector2(400.,78.)-centro)*z
			var u:=smoothstep(1.54,2.16,t)
			raio(a,a.lerp(b,u),AZUL,1.,9.)
			estrela(a.lerp(b,u),32.,NEVE)
		var timbre:=meio+(Vector2(400.,58.)-centro)*z
		for j in 3:
			var u:=clampf((t-2.1-.19*j)/1.23,0.,1.)
			arco(timbre,61.+u*333.,0.,TAU,Color(MEL,sin(PI*u)*.83),3.)
		luz(timbre,257.,MEL,.77*sin(PI*smoothstep(2.1,3.86,t)))
	legenda("VIGIA","Sigam o eco! Cada desvio aproxima a torre.")
	if t>3.61:c.draw_rect(TELA,Color(BREU,smoothstep(3.61,3.92,t)))

func topo(nome:String,sub:String,b)->void:
	faixa(Vector2(185,52),316,67,MEL)
	texto(nome,Vector2(185,50),23,MEL)
	texto(sub,Vector2(185,74),15,NEVE,1,2)
	var n:int=b.nomes.size()
	var maximo:int=maxi(1,b.reserva.size())
	var cor:=MUSGO if n>3 else RUBI
	faixa(Vector2(1024,52),289.,67.,cor)
	texto("HORDA",Vector2(956.,49.),19,NEVE)
	texto("%02d / %02d"%[n,maximo],Vector2(1096.,50.),22,cor)
	var p:=Vector2(901,60)
	c.draw_rect(Rect2(p,Vector2(246.,10)),Color("573547"))
	c.draw_rect(Rect2(p,Vector2(246.*n/maximo,10)),cor)
	if maximo<=30:
		for j in range(1,maximo):
			var a:=p+Vector2(246.*j/maximo,0.)
			linha(a,a+Vector2(0,10.),BREU,1.8)

func corrente(a:Vector2,b:Vector2,tempo:float,queda:=0.,barriga:=15.,f:=1.)->void:
	var n:=maxi(2,roundi(a.distance_to(b)/(14.*f)))
	var p:=a
	for i in range(1,n+1):
		var u:=float(i)/n
		var q:=a.lerp(b,u)+Vector2(0.,sin(PI*u)*(barriga+1.3*sin(tempo*5.+u*PI))+queda*u*u)
		if q.y>794 and p.y>794:break
		var v:=q-p
		var meio:=(p+q)*.5
		var largura:=minf(29.,v.length()+8.*f)
		var altura:=(13.3 if i%2==0 else 7.8)*f
		linha(p,q,Color("1a101b"),3.5*f)
		c.draw_set_transform(meio,v.angle())
		c.draw_texture_rect_region(tex.usina,Rect2(-largura*.5,-altura*.5,largura,altura),ELO,Color("ffe6af") if i%2==0 else Color("caa482"))
		c.draw_set_transform(Vector2.ZERO)
		p=q

func amarras(b,entrada:bool,queda:bool)->void:
	# A coroa pivota sob o travessão. As voltas contornam a boca do sino.
	var livre:bool=b.trancas==3
	var tempo:float=b.t+1.77 if queda else b.idade
	var fim:=smoothstep(2.28,5.24,b.t) if entrada else 1.
	var h:=lerpf(249.,163.,fim)
	var piv:=Vector2(lerpf(441.,622.,fim),lerpf(23.,17.,fim))
	var giro:=.18*sin(tempo*6.) if livre else .007*sin(4.*rel)
	linha(piv-Vector2(0,72.),piv,Color("2b1830"),19.)
	linha(piv-Vector2(0,73.),piv,Color("c58055"),7.)
	luz(piv+Vector2(0,h*.48),h,Color("ff9a32"),.19)
	peca("mar",SINO,piv,h,giro,false,Color("ffefce"),Vector2(.5,.082))
	disco(piv,9.,Color("3f2730"))
	disco(piv,5.,MEL)
	var preso:=mini(3,b.trancas)
	for i in 3:
		var caindo:bool=not queda and b.golpe==b.Golpe.IMPACTO and i==preso-1 and tempo<.81
		if i<preso and not caindo:continue
		var alt:float=[.66,.35,.498][i]
		var raio_lado:float=[.369,.252,.299][i]
		var dir:float=[1.,1.,-1.][i]
		var a:=piv+Vector2(-h*raio_lado,(alt-.078*dir)*h)
		var e:=piv+Vector2(h*raio_lado,(alt+.031*dir)*h)
		var soltar:=tempo*tempo*1170. if caindo else 0.
		var desce:=Vector2(0,soltar)
		corrente(a+desce*.66,e+desce,rel,0.,h*.056,.95)
		var polia:=Vector2(728.+i*12.,152.-18.*i)
		corrente(e+desce,polia+desce*.73,rel,0.,15.+i*4.,.85)
		corrente(polia+desce*.73,ferrolho(i)+desce*.4,rel,0.,4.,.79)
		peca("relogio",RODA,polia,27.,0.,false,Color("ad7b62"))
		if caindo:faiscas(e,tempo,MEL,133.,12)
	if livre:
		var p:=piv+Vector2(0,h*.84).rotated(giro)
		estrela(p,43.,MEL,.83)
		for k in 3:
			var s:=fposmod(.72*tempo+k*.333,1.)
			arco(p,45.+s*218.,0.,TAU,Color(MEL,(1.-s)*.53),2.4)

func ritmo(b)->void:
	var p:=Vector2(656.,52.)
	var f:float=clampf(b.idade/b.tempo_raio(),0.,1.)
	var zona:float=b.janela_defesa()/b.tempo_raio()
	var tom:=RUBI if b.tentou and not b.bloqueou else (MUSGO if b.na_batida() else MEL)
	var a:=p+Vector2(-149.,5.)
	var marco:=a+Vector2(298.*(1.-zona),0)
	faixa(p,345.,69.,tom,.97)
	texto("BLOQUEIO" if not b.tentou else ("DEFENDEU!" if b.bloqueou else "FORA DO TEMPO"),p-Vector2(0,5),18,tom)
	c.draw_rect(Rect2(a,Vector2(298.,12.)),Color("503649"))
	c.draw_rect(Rect2(marco,Vector2(298.*zona,12.)),MUSGO)
	var q:=a+Vector2(298.*f,6.)
	linha(q-Vector2(0,12),q+Vector2(0,12),NEVE,5.)
	estrela(q,14.,tom)
	var ponta:Vector2=b.ponta(b.frente)
	arco(ponta,25.+b.resta()*52.,0.,TAU,tom,3.1)
	if b.bloqueou:
		arco(ponta,38.,0.,TAU,MUSGO,5.)
		estrela(ponta,54.,MUSGO)

func baixa(g,b)->void:
	var u:float=clampf(b.idade/.88,0.,1.)
	if b.perdido<0 or u>=1.:return
	var rumo:=Vector2(344.-258.*u,601.-162.*4.*u*(1.-u)+98.*u*u)
	var p:=Vector2(421,558)
	if u<.5:
		raio(b.ponta(b.angulo),p,RUBI,1.33,20.)
		estrela(p,88.,RUBI,1.-u*2.)
	faiscas(p,b.idade,RUBI,199.,36)
	g.actor.paint(c,b.perdido,rumo,107.,rel,"fall",rel,0.,Color("ffb4b6",1.-smoothstep(.55,1.,u)))
	texto("−1",p-Vector2(27,70.+53.*u),32,RUBI)


func cadeado(p:Vector2,on:bool,pronto:bool)->void:
	var cor:=MUSGO if pronto else (MEL if on else Color("a780cd"))
	if on:luz(p,108.,cor,.68+.12*sin(8.*rel))
	peca("relogio",RODA,p,103. if on else 77.,rel*(.46 if on else -.17),false,cor if not on else NEVE)
	disco(p,35. if on else 27.,Color("160f27"))
	arco(p,32. if on else 25.,0.,TAU,cor,2.)
	if on:
		for i in 4:
			var a:=PI*i*.5+.55*rel
			arco(p,55.+sin(6.*rel)*3.,a,a+.73,cor,3.)
			disco(p+Vector2.from_angle(a)*55.,2.8,NEVE)
		estrela(p,33.,cor,.65)
	peca("usina",TRAVA,p,65. if on else 53.,0.,false,Color("ffedc2") if on else Color("bfa6d2"))
	estrela(p+Vector2(0,5),17. if on else 10.,cor,.94)

func orbe(p:Vector2,r:float,cor:Color)->void:
	luz(p,r*3.4,cor,.78)
	luz(p,r*4.5,cor,.66,.12)
	disco(p,r*.91,Color(BREU,.81))
	luz(p,r*1.65,cor,1.)
	for i in 3:
		var a:=rel*(3.6 if i%2==0 else -4.)+i*TAU/3.
		arco(p,r*(1.+.2*i),a,a+2.55,cor,2.4)
		estrela(p+Vector2.from_angle(a)*r*(1.+.2*i),r*.45,cor)
		var pontos:=PackedVector2Array()
		for j in 18:
			var u:=j/17.
			var v:=a+u*PI+.21*sin(u*TAU*2.+rel*6.)
			pontos.append(p+Vector2.from_angle(v)*r*(1.-u))
		c.draw_polyline(pontos,NEVE,1.75,true)
	estrela(p,r*.95,NEVE)
	disco(p,r*.22,NEVE)

func mostrador(b)->void:
	var p:Vector2=b.EIXO
	var a:float=b.angulo
	var u:=Vector2.from_angle(a)
	var fim:Vector2=b.ponta(a)
	var pegou:bool=b.golpe==b.Golpe.CARGA
	var livre:bool=b.golpe in [b.Golpe.AVISO,b.Golpe.VINDO]
	var certo:bool=pegou and b.pronto()
	var cor:=MUSGO if certo else (MEL if pegou else AZUL)
	var giro:float=b.giro()
	var aviso:=RUBI if b.fingindo() else AZUL
	luz(p,349.,Color("050718"),.99)
	peca("relogio",RODA,p,478.,giro-.065*rel,false,Color("c99063"))
	disco(p,195.,Color("130d22"))
	arco(p,196.,0,TAU,MEL,2.)
	disco(p,182.,Color("181735"))
	peca("relogio",RODA,p,318.,giro+.14*rel,false,Color("815c5f",.45))
	peca("relogio",RODA,p,189.,giro-.23*rel,false,Color("bb8362",.35))
	luz(p,172.,Color("0d0422"),.83)
	for radio in [178.,155.,128.,97.]:
		arco(p,radio,0.,TAU,Color("f3b772",.6 if radio>160 else .4),1.6)
	for i in 60:
		var v:=Vector2.from_angle(i*TAU/60.-PI*.5+giro)
		linha(p+v*(158. if i%5==0 else 170.),p+v*180.,MEL if i%5==0 else Color("b48578"),3.2 if i%5==0 else 1.6)
		if i%5==0:
			var num:String=["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"][i/5]
			texto(num,p+v*140.+Vector2(0,8),20,Color("ffd79d"),2,2)
	if livre:
		var centro:Vector2=b.ponta(b.frente)
		var meio:float=b.largura_arco()
		var tempo:float=(b.idade/b.espera if b.golpe==b.Golpe.AVISO else 1.+b.idade/b.tempo_raio())*.5
		arco(p,180.,b.frente-meio,b.frente+meio,Color(aviso,.25),28.)
		arco(p,180.,b.frente-meio,b.frente+meio,aviso,6.)
		arco(p,194.,b.frente-meio,b.frente-meio+meio*2.*tempo,NEVE,4.)
		for x in [-1.,1.]:
			estrela(b.ponta(b.frente+meio*x),18.,aviso)
		luz(centro,72.,aviso,.65)
		arco(centro,24.+6.*sin(rel*8.),0.,TAU,aviso,2.6)
		disco(centro,5.,NEVE)
		if b.fingindo():
			for lado in [-1.,1.]:linha(centro+Vector2(-11,11*lado),centro+Vector2(11,-11*lado),RUBI,3.8)
		elif b.trancas==1 and b.golpe==b.Golpe.AVISO:
			faiscas(b.ponta(b.isca),b.idade-1.03,RUBI,120.,25)
	elif pegou:
		var delta:float=1.-b.idade/b.limite()
		arco(p,195.,-PI*.5,TAU*delta-PI*.5,MEL if delta>.27 else RUBI,6.)
		var q:Vector2=b.fenda(b.trancas)
		var linha_mira:Vector2=p+u*minf(1120.,(q.x-p.x)/maxf(.2,u.x))
		if certo:linha_mira=q
		if b.na_mira() and not certo:
			arco(q,49.,-PI*.5,-PI*.5+TAU*clampf(b.firmou/.095,0.,1.),MUSGO,4.)
		for j in range(12):
			var f:=fposmod(.08333*j+rel*.39,1.)
			disco(fim.lerp(linha_mira,f),2.65,Color(cor,.95))
		arco(linha_mira,21.,0.,TAU,cor,2.)
		if certo:
			linha(fim,q,Color(MUSGO,.33),5.)
	var area:=PackedVector2Array()
	for xy in [Vector2(-64,0),Vector2(-24,-13),Vector2(88,-7),Vector2(135,-13),Vector2(171,0),Vector2(135,13),Vector2(88,7),Vector2(-24,13)]:
		area.append(p+xy.rotated(a))
	c.draw_colored_polygon(area,Color("8f4929"))
	area.append(area[0])
	c.draw_polyline(area,MEL,2.3,true)
	linha(p-55.*u,p+152.*u,cor,4.)
	for r in [8.,18.,28.]:
		disco(p,31.-r,Color("251225"))
		arco(p,31.-r,0,TAU,MEL,3.)
	disco(p,8,cor)
	luz(p,30,cor,.64)
	if pegou:orbe(fim,28.,cor)
	else:
		disco(fim,13.,BREU)
		arco(fim,13.,0,TAU,cor,3.)
		estrela(fim,20.,cor)
		arco(p,b.RAIO,a-.146,a+.146,NEVE,5.)
		if livre and b.alinhado():estrela(fim,31.,NEVE)

# A saída é vista em profundidade por trás do relógio. As três correntes
# têm uma extremidade física na porta e outra na couraça do Carrilhoneiro.
func ferrolho(i:int)->Vector2:
	return [Vector2(702,453),Vector2(702,248),Vector2(702,349)][i]

func porta_torre(b,entrada:bool,queda:bool)->void:
	var impacto:bool=b.golpe==b.Golpe.IMPACTO and not queda
	var livres:float=b.trancas
	if impacto:livres-=1.-smoothstep(.1,.87,b.idade)
	var quanto:=livres*2.+(smoothstep(.0,1.8,b.t)*9. if queda else 0.)
	var centro:=Vector2(621,353)
	luz(centro,253.,Color("4faae9"),.14+livres*.075,1.53)
	peca("relogio",RODA,Vector2(621,221),222.,rel*.14,false,Color("a78265"))
	c.draw_rect(Rect2(522,204,198,337),BREU)
	c.draw_texture_rect_region(tex.patio,Rect2(555,206,132,329),Rect2(617,338,264,658),Color("799cd2"))
	c.draw_rect(Rect2(555,206,132,329),Color(AZUL,.17+.31*livres/3.))
	for lado in [-1.,1.]:
		var x:float=621.+(0. if lado>0. else -98.)+lado*quanto
		var uv:=Rect2(836. if lado>0. else 556.,0,280,941)
		c.draw_texture_rect_region(tex.fecho,Rect2(x,204,98.,330.),uv,Color("aca3b8"))
		var p:=Vector2(621.+lado*99.,195)
		for w in [17,11,6,2]:
			var tom:Color={17:Color("100c20"),11:Color("916034"),6:Color("492734"),2:Color("d8a668")}[w]
			linha(p,p+Vector2(0,351),tom,w)
		for k in 4:peca("relogio",RODA,p+Vector2(0,109.*k+9.),26.,0.,false,Color("b69774"))
	linha(Vector2(510,196),Vector2(732,196),BREU,21.)
	linha(Vector2(510,192),Vector2(732,192),Color("c59152"),3.2)
	for j in 3:
		var a:=Vector2(509.-j*11.,534.+j*10.)
		linha(a,a+Vector2(224.+22.*j,0),Color("211b30"),11.)
		linha(a-Vector2(0,4),a+Vector2(224.+22.*j,-4),Color("8a7080"),2.)
	if livres>0.:
		luz(Vector2(621,366),39.+quanto*2.,AZUL,.14*livres,2.1)
		estrela(Vector2(621,308),10.+6.*livres,NEVE,.24*livres)
	var topo_porta:=Vector2(621,183)
	peca("relogio",RODA,topo_porta,69.,-rel*.18,false,Color("ddb178"))
	disco(topo_porta,19.,BREU)
	var lado_luz:=AZUL if b.trancas==3 else MEL
	arco(topo_porta,15.,-PI*.5,-PI*.5+TAU*livres/3.,lado_luz,3.7)
	estrela(topo_porta,11.+livres*2.,lado_luz,.9)
	for i in 3:
		var p:=ferrolho(i)
		var solto:bool=i<b.trancas
		peca("relogio",RODA,p,42.,.3*rel if solto else 0.,false,AZUL if solto else Color("efbd85"))
		disco(p,9.,MUSGO if solto else BREU)
		if impacto and i==b.trancas-1:
			estrela(p,61.,NEVE,1.-smoothstep(0.,.64,b.idade))
			faiscas(p,b.idade,AZUL,122.,21)
	if not entrada and not queda:
		var pe:=Vector2(586.-4.*livres,588.)
		luz(pe,89.,BREU,.79,.19)
		var rosto:=1 if b.golpe==b.Golpe.FALHA else (0 if b.trancas==3 else 3)
		peca("cena-ponte",PONTE[rosto],pe,133.+2.*sin(rel*3.),.01*cos(rel*3.),false,Color("e7dee6"),Vector2(.5,1.))

func reforcos(g,b)->void:
	# O grupo trava o pinhão no pé do mostrador. Recuo a cada impacto.
	var n:=mini(7,b.nomes.size())
	var empuxo:=.5+.5*sin(rel*6.)
	var recuo:float=b.dano*44.
	var eixo:=Vector2(421.-recuo,555.+2.*empuxo)
	var angulo:float=.15*empuxo+recuo*.029-b.giro()*2.52
	c.draw_texture_rect_region(tex["sinal-pisos"],Rect2(0,610,502,51),Rect2(58,487,1414,140),Color("847d90"))
	linha(Vector2(0,610),Vector2(502,610),Color("cf9850"),2.)
	luz(eixo,142.,MEL,.32)
	peca("relogio",RODA,eixo+Vector2(62,7),76.,-angulo*1.4,false,Color("917058"))
	disco(eixo,51.,BREU)
	peca("relogio",RODA,eixo,124.,angulo)
	for i in range(n-1,-1,-1):
		var h:=105.-3.2*i
		var base:=Vector2(334.-i*43.+4.*sin(rel*6.-i*.51)-recuo,611.-float(i%2)*3.5)
		luz(base,70.,BREU,.74,.16)
		g.actor.paint(c,b.nomes[i],base,h,rel*1.14+i*.18,"push",rel,0.,Color("ffc7cd") if b.dano>.05 else Color.WHITE,false,1.,false)
	var cor:=RUBI if b.nomes.size()<=3 else AZUL
	disco(eixo,13.,BREU)
	estrela(eixo,22.+empuxo*6.,cor)
	if b.dano>.0:faiscas(eixo,.70-b.dano,RUBI,109.,22)
	elif b.golpe==b.Golpe.CARGA:faiscas(eixo,b.idade,MEL,74.,11)

func escudo(p:Vector2,b)->void:
	var abertura:=smoothstep(.0,.21,absf(sin(b.fase_elo()))-b.limiar_escudo()+.06)
	var tom:=MEL if b.exposta() else RUBI
	for i in [-1.,1.]:
		var a:=PI if i<0. else 0.
		var q:=p+Vector2(i*abertura*21.,0)
		arco(q,41.,a-1.23,a+1.23,Color("231529"),14.)
		arco(q,40.,a-1.23,a+1.23,tom,4.)
		for v in [-1.,1.]:
			disco(q+Vector2.from_angle(a+1.23*v)*41.,4.,tom)
	if not b.exposta():
		disco(p,30.,Color("281527"))
		for lado in [-1.,1.]:
			linha(p+Vector2(-12,12*lado),p+Vector2(12,-12*lado),RUBI,5.7)


func torre(g,b)->void:
	var t:float=b.t
	var iniciou:bool=b.fase==b.Parte.ENTRADA
	var caiu:bool=b.fase==b.Parte.QUEDA
	var fase:int=b.golpe
	var acerto:bool=not iniciou and not caiu and fase==b.Golpe.IMPACTO
	var s:float=b.idade
	var abalo:=sin(PI*clampf(s/.9,0.,1.)) if acerto else 0.
	c.draw_texture_rect_region(tex.torre,TELA,Rect2(644,104,1026,807),Color("767298"))
	luz(Vector2(1000,240),533.,Color("285691"),.44)
	for i in 5:
		var y:=74.+142.*(i%2)
		var x:=479.*i-253.
		peca("relogio",RODA,Vector2(x,y),235.,.21*rel*(-1 if i%2==0 else 1),false,Color("664560",.7))
	for i in 62:
		var q:=Vector2(fposmod(i*177.83+rel*16.,1280.),720.-fposmod(i*241.21+rel*(15.+i%17),745.))
		disco(q,1.+.46*(i%5),Color(MEL,.28+.2*sin(rel*3.+i)))
	porta_torre(b,iniciou,caiu)
	amarras(b,iniciou,caiu)
	var recuo:float=smoothstep(0.,1.26,t) if caiu else 0.
	var h:=492.+6.*sin(rel*3.)-recuo*142.
	var pose:=1
	if (iniciou and t<1.) or caiu and t>.26:pose=0
	elif (not iniciou and not caiu and fase in [b.Golpe.AVISO,b.Golpe.VINDO,b.Golpe.BOTE]) or (iniciou and t>2.21):pose=2
	var pe:=Vector2(981.+40.*abalo+6.*sin(rel*3.),602.)
	if pose==2:pe.x-=11.
	luz(pe-Vector2(0,7),356.,BREU,.88,.146)
	luz(pe-Vector2(0,297),373.,Color("b63553"),.3*(1.-recuo))
	peca("guarda",GUARDIAO[pose],pe,h,-.068*abalo+.012*cos(3.*rel),true,BRANCO.lerp(Color("777190"),recuo),Vector2(.5,1.))
	var peito:=pe+Vector2(-12.,-h*.59)
	if pose==0:peito+=Vector2(4.,94.)
	if pose==2:peito+=Vector2(-2.,-14.)
	if pose>0:
		luz(peito,97.,Color("ff7518"),.35+.14*sin(rel*7.))
		estrela(peito,30.,MEL,.62)
	if pose==2:
		var rosto:=pe+Vector2(-11.,-h*.812)
		var roda:=pe+Vector2(71.,-h*.76)
		peca("relogio",RODA,roda,58.,rel*(1.2+b.trancas*.65),false,Color("cfa075"))
		estrela(rosto,13.+5.*cos(7.*rel),RUBI,.82)
	if acerto:
		faiscas(b.alvo,s,MEL,304.,54)
		faiscas(peito,s-.11,AZUL)
		if s<.33:estrela(b.alvo,206.*(1.-s/.34),NEVE)
	if caiu:
		faiscas(peito,t,MEL,359.,67)
		faiscas(peito+Vector2(-90,78),t-.38,AZUL)
		luz(peito,420.,NEVE,.81*(1.-smoothstep(0.,.66,t)))
	if caiu and t>.29:luz(pe+Vector2(-17.,-61.),194.,MEL,.33*(1.-recuo),.38)
	var lado:Vector2=b.EIXO
	if not caiu:
		for i in 3:
			var p:Vector2=b.fenda(i)
			if i>=b.trancas:
				corrente(ferrolho(i),p,rel)
				corrente(peito,p,rel)
				var marcar:bool=i==b.trancas and fase in [b.Golpe.CARGA,b.Golpe.VOLTA] and not iniciou
				var coberta:bool=i==2 and fase==b.Golpe.CARGA and b.trancas==2 and not b.exposta()
				cadeado(p,marcar and not coberta,marcar and (b.pronto() or (fase==b.Golpe.VOLTA and b.acertou)))
				if i==2 and b.trancas==2 and fase==b.Golpe.CARGA:escudo(p,b)
			elif i==b.trancas-1 and acerto and s<.83:
				corrente(peito,b.alvo,rel,s*s*1720.)
				corrente(ferrolho(i)+Vector2(0,s*s*1210.),b.alvo+Vector2(0,s*s*1540.),rel,190.*s)
	if iniciou or caiu:
		var ator:=0 if caiu else (1 if t<1.1 else 3)
		peca("cena-ponte",PONTE[ator],Vector2(172,603),278.+4.*sin(3.*rel),0.,false,NEVE,Vector2(.5,1.))
		peca("cena-ponte",PONTE[4],Vector2(396,606),217.,-.045*cos(3.*rel),false,BRANCO,Vector2(.5,1.))
		peca("cena-ponte",PONTE[7],Vector2(534,606),232.,.023*cos(5.*rel),false,BRANCO,Vector2(.5,1.))
		vinheta()
		if iniciou:
			if t<2.72:legenda("LIA","As correntes prendem o sino e a porta do túnel!",AZUL)
			else:legenda("ZUMBI","Segurem a roda! Vou devolver a descarga!",MUSGO)
		else:dica("TRÊS TRANCAS ABERTAS","Levem a Lia ao túnel!",MEL)
		return
	mostrador(b)
	reforcos(g,b)
	if fase in [b.Golpe.FALHA,b.Golpe.PAROU]:baixa(g,b)
	var cap:bool=fase in [b.Golpe.AVISO,b.Golpe.VINDO]
	if fase==b.Golpe.AVISO:
		var v:float=clampf(s/b.espera,0.,1.)
		var dest:Vector2=b.ponta(b.frente)
		var a:Vector2=b.mao()
		orbe(a,13.+24.*v,RUBI if b.fingindo() else ROXO)
		for i in 3:
			var direcao:=Vector2.from_angle(i*TAU/3.-rel*4.)
			raio(a+direcao*(44.+32.*(1.-v)),a,ROXO,.6)
		for j in 16:
			var q:=fposmod(float(j)/16.+rel*.27,1.)
			disco(a.lerp(dest,q),2.6,Color(RUBI if b.fingindo() else AZUL,.72))
	elif fase in [b.Golpe.VINDO,b.Golpe.VOLTA]:
		var u:float=clampf(s/(b.tempo_raio() if cap else .57),0.,1.)
		var cor:=ROXO if cap else MEL
		for j in range(13,0,-1):
			var q:Vector2=b.local_raio(maxf(0.,u-.019*j))
			luz(q,46.,cor,.68*(1.-j/14.))
		var ponto:Vector2=b.local_raio(u)
		raio(b.local_raio(maxf(0.,u-.17)),ponto,cor,1.04)
		orbe(ponto,27. if cap else 33.,cor)
	elif fase==b.Golpe.CARGA:
		faiscas(b.ponta(b.frente),s,AZUL,104.)
	elif fase==b.Golpe.FALHA:
		faiscas(lado,s,RUBI,166.)
	vinheta()
	topo("CARRILHONEIRO","03   /   Interior da torre",b)
	if fase==b.Golpe.VINDO:ritmo(b)
	else:
		faixa(Vector2(644,45),215.,42.,MEL)
		texto("TRANCAS   %d / 3"%b.trancas,Vector2(644,52),20,MEL)
	if fase==b.Golpe.BOTE:
		var u:float=clampf(s/b.duracao_bote(),0.,1.)
		var p:=Vector2(422.,551.)
		var onde:Vector2=b.mao().lerp(p,u*u)+Vector2(0,-125.*sin(PI*u))
		var cor:=MUSGO if b.defesa_bote() or b.aparou else RUBI
		if u<1.:
			orbe(onde,28.+6.*cos(rel*14.),RUBI)
			for j in 6:
				var f:=clampf(u-.023*(j+1),0.,1.)
				var q:Vector2=b.mao().lerp(p,f*f)+Vector2(0,-125.*sin(PI*f))
				luz(q,41.,RUBI,.51-.065*j)
		arco(p,46.+(1.-u)*152.,0.,TAU,cor,4.)
		arco(p,55.,0.,TAU,cor,3.)
		if b.aparou:
			luz(p,122.,AZUL,.85)
			faiscas(p,s-b.duracao_bote(),MUSGO,202.,27)
			dica("RODA PROTEGIDA","Prepare o ponteiro.",MUSGO)
		elif b.tentou:dica("CEDO DEMAIS!","Espere o anel ficar verde.",RUBI)
		elif b.defesa_bote():dica("TOQUE AGORA!","Proteja a roda!",MUSGO)
		else:dica("CONTRA-ATAQUE!","Quando o anel ficar verde, toque ou aperte espaço.",RUBI)
	elif cap:
		if fase==b.Golpe.VINDO:
			if b.bloqueou:dica("BLOQUEOU!","Prepare a devolução.",MUSGO)
			elif b.tentou:dica("GUARDA ABERTA",b.motivo,RUBI)
			elif b.na_batida():dica("SOLTE AGORA!","Solte o dedo ou aperte espaço.",MUSGO)
			else:dica("ESPERE O VERDE","Solte o dedo ou aperte espaço na faixa verde.",MEL)
		elif b.fingindo():dica("É UMA FINTA!","Ignore o vermelho. Procure o azul.",RUBI)
		elif b.trancas==2:dica("SIGA O ARCO AZUL","Acompanhe o giro. Solte no verde!",AZUL)
		elif b.alinhado():dica("SEGURE AÍ","Solte na faixa verde para bloquear.",AZUL)
		elif b.trancas==1:dica("MUDOU DE LADO!","Gire até o arco azul. Solte no verde.",AZUL)
		else:dica("GIRE ATÉ O ARCO AZUL","Arraste ou use as setas. Solte no verde.",AZUL)
	elif fase==b.Golpe.CARGA:
		if b.pronto():dica("SOLTE AGORA!","Solte o dedo ou aperte espaço para devolver a carga.",MUSGO)
		elif not b.exposta():dica("TRANCA PROTEGIDA","Siga a tranca. A couraça abre nos extremos.",RUBI)
		else:dica("DEVOLVA A DESCARGA","Arraste até a tranca. Solte quando ficar verde.",MEL)
	elif fase==b.Golpe.FALHA:dica("−1 NA HORDA",b.motivo,RUBI)
	elif fase==b.Golpe.PAROU:
		c.draw_rect(TELA,Color(BREU,.63))
		texto("A HORDA CAIU",Vector2(640,329),57,MEL)
		texto("Toque para voltar à torre com a horda que chegou.",Vector2(640,392),28,NEVE,1)
	elif fase==b.Golpe.IMPACTO:
		dica("CORRENTE ROMPIDA",["","Cuidado com a finta do Carrilhoneiro!","A última tranca só abre nos extremos.","A porta do túnel está livre!"][b.trancas],MEL)


func final(g,b)->void:
	var t:float=b.t
	match b.fase:
		b.Parte.PORTA:
			var u:=smoothstep(1.06,2.73,t)
			var abertura:=541.*u
			fundo("patio",1.45-.31*u,Vector2(.48,.45),Color("918fcb"))
			luz(Vector2(640,338),644.,AZUL,.46)
			for dir in [-1.,1.]:
				c.draw_texture_rect_region(tex.fecho,Rect2((640. if dir>0 else 0.)+dir*abertura,0,640,720),Rect2(836. if dir>0 else 0.,0,836,941))
			# A cremalheira recolhe a barra no encaixe à direita, antes de separar as folhas.
			var liberar:=smoothstep(.21,1.02,t)
			var ponta:=168.+517.*liberar
			if liberar>.0:
				for lado in [-1.,1.]:
					var x:=168. if lado<0. else 640.
					var ate:=minf(ponta,640. if lado<0. else 692.)
					if ate<=x:continue
					x+=lado*abertura
					ate+=lado*abertura
					var meio:=Vector2(x,381)
					var tamanho:float=ate-x
					c.draw_texture_rect_region(tex["sinal-pisos"],Rect2(x,346,tamanho,72),Rect2(62.,517.,tamanho*1.8,106.),Color("afa5b4"))
					for sinal in [-1.,1.]:
						var borda:=meio+Vector2(0,sinal*35.)
						linha(borda,borda+Vector2(tamanho,0),BREU,6.)
						linha(borda,borda+Vector2(tamanho,0),Color("b0814b"),1.8)
					for j in range(1,int(tamanho/58.)):
						peca("relogio",RODA,Vector2(x+j*58.,381),49.,liberar*TAU*(1. if j%2 else -1.),false,Color("84645a"))
					if lado<0.:
						c.draw_texture_rect_region(tex.fecho,Rect2(199.-abertura,294,55,185),Rect2(260,384,72,242))
				var corrida:=Vector2(ponta+abertura,381.)
				linha(corrida-Vector2(0,38),corrida+Vector2(0,38),Color("f5c870"),6.)
				estrela(corrida,40.,MEL,1.-u)
			# Manivela ao alcance das mãos. Ela se afasta com a folha direita da porta.
			var roda:=Vector2(680.+76.*liberar+abertura,539.)
			var apoio:=Vector2(787.+abertura,412.)
			linha(roda,apoio,Color("1d1222"),21.)
			linha(roda,apoio,Color("a86b42"),13.)
			linha(roda,apoio,Color("5b3842"),8.)
			peca("relogio",RODA,apoio,43.,-liberar*TAU)
			luz(roda,96.,MEL,.49)
			disco(roda,43.,BREU)
			peca("relogio",RODA,roda,121.,liberar*2.7)
			estrela(roda,23.,AZUL,.84)
			faiscas(roda,t-.68,AZUL,79.,18)
			for lado in [-1.,1.]:
				var eixo:=Vector2(983.+abertura if lado>0. else 225.-abertura,380.)
				peca("relogio",RODA,eixo,74.,-liberar*PI*1.6)
				estrela(eixo,20.,AZUL,sin(PI*liberar))
			faiscas(Vector2(653,348),t-.90,MEL,186.)
			luz(Vector2(640,355),14.+u*655.,NEVE,.85*(1.-u),12.-11.*u)
			# A travessia do túnel termina no cais do Vigia.
			for j in 3:
				var x:=650.+(j-1)*207.+(j-1)*u*139.
				var p:=Vector2(x-196.+237.*u,642.+sin(t*9.+j)*5.+j*3.)
				if j==2:p.x-=76.*(1.-liberar)
				luz(p,141.,BREU,.87,.11)
				if j==1:
					peca("cena-ponte",PONTE[0 if t>1.02 else 3],p,314.,-.036*sin(t*6.),false,BRANCO,Vector2(.5,1.))
				else:g.actor.paint(c,0 if j==2 else 1,p,212.,t*1.71,"push" if t<1.02 else "run",t)
			vinheta()
			if t<1.94:
				faixa(Vector2(640,89),390.,96.,MEL,.84)
				texto("TÚNEL %d · CANAL"%(g.runner.completed_tunnels+1),Vector2(640,88),27,MEL,2)
				texto("Saída para a subestação",Vector2(640,122),21,NEVE,1)
			c.draw_rect(TELA,Color(NEVE,smoothstep(2.61,3.34,t)))
		b.Parte.ABRACO:
			fundo("abraco",1.04+.155*smoothstep(0.,4.7,t),Vector2(.466,.42),BRANCO,0)
			chuva(93,TELA,.17)
			luz(Vector2(91,152),237.,MEL,.28+.063*sin(rel*7.))
			if t<2.22:legenda("VIGIA","Dois curtos e um longo.")
			else:legenda("LIA","Você ainda lembra.",AZUL)
			c.draw_rect(TELA,Color(NEVE,1.-smoothstep(0.,.46,t)))
		b.Parte.INDUSTRIA:
			fundo("abraco",1.01+.28*smoothstep(0.,5.28,t),Vector2(.61,.49),Color("d8d5ff"),1)
			chuva(106,TELA,.21)
			var u:=smoothstep(.0,1.9,t)
			var p:=Vector2(0,130).lerp(Vector2(752,322),u)-Vector2(0.,59.*sin(PI*u))
			if u<1.:
				raio(p-Vector2(76,19),p,ROXO,.83)
				orbe(p,13.,ROXO)
			else:
				luz(Vector2(764,322),301.,Color("fb26ff"),.25+.19*cos(t*6.),.63)
				faiscas(Vector2(792,324),t-1.91,ROXO)
			vinheta()
			if t<3.1:legenda("LIA","Pai… a fábrica tá desligada há anos.",AZUL)
			else:
				texto("CAPÍTULO  3",Vector2(640,546),24,NEVE,2)
				texto("INDÚSTRIA",Vector2(640,626),73,MEL,2,9)
				linha(Vector2(400,651),Vector2(880,651),MEL,2.)
				estrela(Vector2(400+480.*smoothstep(3.,4.82,t),651),34.,MEL)


func painel_rua(g,p:Vector2,pronto:bool)->void:
	usar(g,g.paint_target,g.runner.elapsed)
	painel_montado(p+Vector2(256,-6))
	if pronto:
		peca("cena-vigia",Rect2(978,456,287,418),p+Vector2(479.,1.),176.,.017*sin(rel*5.),true,BRANCO,Vector2(.5,1.))

func resultado(g)->void:
	usar(g,g,g.ui_time)
	c.draw_rect(g.full_rect(),BREU)
	fundo("abraco",1.08,Vector2(.6,.53),Color("dcd1ec"),1)
	chuva(120)
	luz(Vector2(768,301),240.,ROXO,.42+.16*sin(rel*4.),.47)
	vinheta()

