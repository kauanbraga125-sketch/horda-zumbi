extends RefCounted
## As coordenadas dos pivôs seguem a folha de desenho em resolução de trabalho.
const D := preload("duelo.gd")
const PE := Vector2(444,974)
const ROSTO := [Rect2(825,20,337,377),Rect2(1177,22,352,390)]
const OLHOS := [Vector2(1062,193),Vector2(1415,183)]
const BRACO := Rect2(880,414,314,470)
const ANTEBRACO := Rect2(1196,414,339,549)
const OMBRO := Vector2(992,592)
const EIXO := Vector2(971,830)
const JUNTA := Vector2(1274,476)
const PUNHO := Vector2(1370,932)
const CARRO := Rect2(8,106,1519,278)
var cargas := preload("cargas.gd").new()
const RODA := Rect2(512,473,489,480)
const JOIA := Rect2(1021,475,495,480)
const VIOLETA := Color("821aec")
const AZUL := Color("47f5ff")
const OURO := Color("ffbc59")
const VERMELHO := Color("ff2847")
const INK := Color("150e27")
const CLARO := Color("fffcce")

func parte(a,c,rec:Rect2,pivo:Vector2,p:Vector2,s:Vector2,ang:float,tinta:Color) -> void:
	var tex: Texture2D = a.textura("gorila")
	c.draw_set_transform(p,ang,Vector2(-s.x,s.y))
	c.draw_texture_rect_region(tex,Rect2(rec.position-pivo,rec.size),Rect2(rec.position*.75,rec.size*.75),tinta)
	c.draw_set_transform(Vector2.ZERO)

func peca(a,c,rec:Rect2,p:Vector2,w:float,giro:=0.,tom:=Color.WHITE) -> void:
	a.foto(c,"esteira",p,w*rec.size.y/rec.size.x,tom,giro,false,Rect2(rec.position*.5,rec.size*.5))

func raio(a,c,de:Vector2,ate:Vector2,t:float,cor:Color,escala:=1.,intensidade:=1.) -> void:
	var distancia := de.distance_to(ate)
	if distancia < 3. or intensidade<.02: return
	var normal := (ate-de).normalized().orthogonal()
	var onda := floorf(t*24.)
	var amp := minf(18.,distancia*.125)
	var fio := PackedVector2Array()
	for i in 17:
		var u := i/16.
		var caos := sin(onda*2.23+i*21.453)+.56*sin(i*4.8-onda*7.7)
		fio.append(de.lerp(ate,u)+normal*amp*caos*sin(u*PI))
	for n in [4,11]:
		var ponta: Vector2 = fio[n]+normal*(1 if n==4 else -1)*amp*1.8+(ate-de)*.11
		var meio: Vector2 = fio[n].lerp(ponta,.46)+Vector2(amp*.34,-amp*.31)
		c.draw_polyline(PackedVector2Array([fio[n],meio,ponta]),Color(cor,.72*intensidade),1.65*escala,true)
	c.draw_polyline(fio,Color(cor,.14*intensidade),13.*escala,true)
	c.draw_polyline(fio,Color(cor,.69*intensidade),4.6*escala,true)
	c.draw_polyline(fio,Color(Color.WHITE,.96*intensidade),1.64*escala,true)
	a.piso.nuvem(c,de,Vector2.ONE*49.*escala,Color(cor,.72*intensidade))
	a.piso.nuvem(c,ate,Vector2.ONE*45.*escala,Color(cor,.56*intensidade))

func fagulhas(c,p:Vector2,t:float,cor:Color,r:float,n:int) -> void:
	if t<0. or t>=1.: return
	for i in n:
		var v := Vector2.from_angle(i*2.399-.7)*(r*(.45+.61*absf(sin(i*73.))))
		var q := p+v*t+Vector2(0,r*(.95*t*t-.48*t))
		var luz := Color(CLARO if i%3==0 else cor,1.-t*t)
		c.draw_line(q,q-(v+Vector2(0,r*(1.9*t-.48)))*.072,luz,2.2-t,true)
		c.draw_circle(q,1.7-t,luz)

func esteira(a,c,solo:Vector2,l:float,d:float,t:float,peso:float,livre:=false) -> Vector2:
	var escala := l/CARRO.size.x
	var centro := solo-Vector2(0,132.*escala)
	var topo := solo-Vector2(0,l*.151)
	var cor := AZUL if livre else OURO
	a.piso.nuvem(c,solo,Vector2(l*1.36,37),Color("0b0719e0"))
	peca(a,c,CARRO,centro,l)
	# A velocidade angular de cada roda acompanha o deslocamento na correia.
	for x in [138.,317.,603.,925.,1217.,1395.]:
		var ponta: bool = x==138. or x==1395.
		var q := centro+Vector2(x-767.,35. if ponta else 45.)*escala
		var r := (52. if ponta else 73.)*escala
		c.draw_circle(q,r,Color("231627"))
		peca(a,c,RODA,q,r*1.96,d/r,Color("c9a091"))
		c.draw_circle(q,r*.22,Color("3b2231"))
		c.draw_circle(q,r*.12,cor)
	# Sapatas em movimento no trecho reto, sem deslocar a superfície de apoio.
	for j in 27:
		var x := fposmod(j*42.+d/escala,1134.)-567.
		var q := centro+Vector2(x-19.,120.)*escala
		c.draw_texture_rect_region(a.textura("esteira"), Rect2(q,Vector2(40,22)*escala),Rect2(164,177,20,11))
	for lado in [-1,1]:
		var p := centro+Vector2(lado*686.,-105.)*escala
		a.piso.nuvem(c,p,Vector2.ONE*(45.+peso*32.),Color(cor,.56+.18*sin(t*7.+lado)))
		c.draw_circle(p,9.*escala,CLARO)
		for i in 4:
			var k := fposmod(t*2.15+i*.23+lado*.32,1.)
			var q := solo+Vector2(lado*l*.36-47.*k,-sin(k*PI)*(7.+3.*i))
			c.draw_line(q,q+Vector2(4,1),Color(OURO,(1.-k)*.69),1.6,true)
	return topo

func global_local(base:Vector2,x:float,y:float,s:Vector2) -> Vector2:
	return base+Vector2((PE.x-x)*s.x,(y-PE.y)*s.y)

func braco(a,c,ombro:Vector2,escala:float,t:float,elevar:float,golpe:float,livre:float,tinta:Color,tipo:int,bater:float,guarda:float) -> Vector2:
	# Cinemática inversa de dois segmentos. O cotovelo permanece do lado externo.
	var recolher: Vector2 = [Vector2(335.,-124.),Vector2(66.,-364.),Vector2(196.,173.)][tipo]
	var soltar: Vector2 = [Vector2(617.,122.),Vector2(550.,-192.),Vector2(585.,-28.)][tipo]
	var destino := Vector2(92.,554.).lerp(recolher,elevar)
	destino = destino.lerp(soltar,golpe)
	# Fecha a guarda, bate no peito e recolhe o braço depois do impacto.
	destino = destino.lerp(Vector2(246.,129.),bater)
	destino = destino.lerp(Vector2(597.,-26.),guarda)
	destino = destino.lerp(Vector2(428.,-421.),livre)
	var superior := EIXO-OMBRO
	var inferior := PUNHO-JUNTA
	var l1 := superior.length()*.96
	var l2 := inferior.length()*.87
	var d := clampf(destino.length(),l2-l1+3.,l2+l1-1.)
	var ang := destino.angle()+acos(clampf((l1*l1+d*d-l2*l2)/(2.*l1*d),-1.,1.))
	var elo := Vector2.from_angle(ang)*l1
	var fim := destino.normalized()*d
	var flexao := (fim-elo).angle()
	var junta := ombro+Vector2(-elo.x,elo.y)*escala
	var punho := ombro+Vector2(-fim.x,fim.y)*escala
	parte(a,c,BRACO,OMBRO,ombro,Vector2.ONE*escala*.96,superior.angle()-ang,tinta)
	parte(a,c,ANTEBRACO,JUNTA,junta,Vector2.ONE*escala*.87,inferior.angle()-flexao,tinta)
	peca(a,c,RODA,ombro,escala*123.,-ang+t*1.85,tinta)
	a.piso.nuvem(c,ombro,Vector2.ONE*escala*86.,Color(OURO,.32+elevar*.52))
	if elevar+golpe>.22:
		raio(a,c,junta,punho,t,D.COR[tipo],.85,minf(1.,(elevar+golpe)*.78))
	return punho

func monstro(a,c,pe:Vector2,h:float,t:float,elevar:float,golpe:float,dano:float,furia:float,solto:float,grito:bool,tinta:=Color.WHITE,tipo:=0,guarda:=0.,bater:=0.,abaixar:=0.) -> Dictionary:
	var q := h/938.
	var pulso := sin(t*(3.5+furia*1.9))
	var tranco := maxf(0.,1.-dano/.62)
	var coice := sin(clampf(dano/.5,0.,1.)*PI)
	var recuo := maxf(bater,smoothstep(.03,.21,dano)*(1.-smoothstep(.24,.64,dano)))
	var aperto := .014*pulso - .048*golpe -.076*coice + .034*elevar-.119*abaixar-.028*recuo
	var escala := Vector2(q,q*(1.+aperto))
	var cor := tinta.lerp(Color(1.8,1.28,1.24,tinta.a),maxf(0.,1.-dano/.17))
	var ombro := global_local(pe,289.-coice*39.,395.+pulso*10.+golpe*31.,escala)
	var pescoco := global_local(pe,621.+golpe*55.-coice*91.,288.+sin(t*4.2)*15.+golpe*38.-elevar*48.,escala)
	pescoco += Vector2(-68.*abaixar,47.*abaixar-29.*guarda+14.*recuo)*q
	pescoco += Vector2(sin(84.*t)*6.,cos(67.*t)*3.)*tranco
	var joia := global_local(pe,530.,528.,escala)
	var ang := .056*sin(t*3.2)-.21*golpe+.23*elevar+.32*coice+.12*solto-.29*abaixar+.14*guarda
	var pose := int(grito or elevar>.55 or golpe>.45 or tranco>.19 or solto>.05 or recuo>.8)
	var olhar := pescoco + Vector2(-76,0).rotated(ang)*q*1.05
	var valvula := global_local(pe,302.,96.,escala)
	# Vapor por trás do animal. A válvula e o ombro seguem o mesmo tronco.
	for j in 7:
		var u := fposmod(t*(.8+.5*furia)+j*.143,1.)
		var p := valvula+Vector2(u*122.,-u*139.+sin(j*4.+t*3.)*9.)*q
		a.piso.nuvem(c,p,Vector2.ONE*q*(46.+149.*u),Color("cfadfc",.27*(1.-u)*tinta.a))
	a.piso.nuvem(c,pe,Vector2(h*.99,h*.085),Color("130c1ee8"))
	parte(a,c,Rect2(8,57,806,360),PE,pe,escala,0.,cor)
	parte(a,c,Rect2(8,417,871,587),PE,pe,escala,0.,cor)
	# O fecho fica por cima da correia, abaixo da mandíbula.
	if solto<=0.:
		for lado in [-1,1]:
			var fim := joia+Vector2(124*lado,-52 if lado<0 else -109)*q
			c.draw_line(joia,fim,INK,31.*q,true)
			c.draw_line(joia,fim,Color("8c4e2a"),18.*q,true)
			for n in 5:
				c.draw_circle(joia.lerp(fim,.2+n*.19),5.*q,OURO)
	parte(a,c,ROSTO[pose],OLHOS[pose]-Vector2(76,0),pescoco,Vector2.ONE*q*1.05,ang,cor)
	var luz := AZUL if solto>0. else VERMELHO
	for i in 2:
		var p := olhar+Vector2(-60*i,4.*i).rotated(ang)*q*1.05
		a.piso.nuvem(c,p,Vector2.ONE*(53.+furia*35.)*q,Color(luz,.8))
		c.draw_circle(p,(5.+2.*furia)*q,Color("ffffd6"))
	if solto<=0.:
		peca(a,c,JOIA,joia,174.*q,-.035+sin(t*4.)*.024,cor)
		a.piso.nuvem(c,joia,Vector2.ONE*q*(156.+43.*pulso),Color(VERMELHO,.4+.25*furia))
	var mao := braco(a,c,ombro,q,t,elevar,golpe,solto,cor,tipo,recuo,guarda)
	if recuo>.32 or grito:
		var u := fposmod(t*2.3,1.)
		var foco := valvula+Vector2(82.*u,-132.*u)*q
		cargas.sprite(a,c,4,foco,121.*q*(1.+u),-.31*u,Color("c5bddd",.42*sin(PI*u)))
	return {"fecho":joia,"mao":mao,"ombro":ombro,"olho":olhar,"valvula":valvula}


func engrenagens_soltas(a,c,p:Vector2,t:float,cor:Color) -> void:
	if t<0. or t>=1.25: return
	for j in 9:
		var v := Vector2.from_angle(j*2.399)*(.6+absf(sin(j*5.3))*.55)
		var q := p+v*28.+Vector2(v.x*240.,v.y*135.-180.)*t+Vector2(0,445*t*t)
		peca(a,c,RODA,q,11.+(j%4)*5.,t*v.x*9.,Color(cor,1.-smoothstep(.71,1.15,t)))

func estalo(a,c,p:Vector2,t:float,quebrou:bool) -> void:
	if t<0. or t>1.26: return
	var u := clampf(t/.58,0,1)
	var cor := AZUL if quebrou else OURO
	if u<1.:
		a.piso.nuvem(c,p,Vector2.ONE*(83.+236.*u),Color(cor,.84*(1.-u)))
		var r := 19.+(141. if quebrou else 86.)*(1.-pow(1.-u,2.))
		c.draw_arc(p,r,0.,TAU,48,Color(cor,1.-u),6.-5.*u,true)
		c.draw_arc(p,r*.78,0.,TAU,48,Color(CLARO,.87*(1.-u)),2.55,true)
		for j in 7:
			var dir := Vector2.from_angle(.4+j*TAU/7.)
			raio(a,c,p+dir*r*.31,p+dir*r*(1.14+.23*sin(j*2.3)),t+j,cor,.62,1.-u)
	fagulhas(c,p,t/.85,cor,214. if quebrou else 136.,28)
	if quebrou: engrenagens_soltas(a,c,p,t,Color.WHITE)

func corrente(a,c,p:Dictionary,t:float,k:float) -> void:
	var fecho: Vector2 = p.fecho
	raio(a,c,fecho,p.ombro,t,VIOLETA,.91,k)
	raio(a,c,fecho,p.valvula,t+.5,AZUL,.86,k*.86)
	if k>.61:
		raio(a,c,p.ombro,p.mao,t+.32,AZUL,.79,k)
		fagulhas(c,fecho,fposmod(t*2.3,1.),OURO,77.,8)

func pista(a,g) -> void:
	var c = g.paint_target
	var r = g.runner
	var f = r.fabrica
	var d = f.duelo
	var t: float = r.elapsed
	var k: float = d.fracao(r)
	var bateu: bool = d.estado==D.Etapa.ACERTO
	var tempo: float = d.idade(r) if bateu else 99.
	var venceu: bool = f.falta()==0
	if venceu and tempo>3.15: return
	var dor := tempo if bateu else 99.
	var livre := smoothstep(.38,.64,tempo) if venceu else 0.
	var salto := smoothstep(.93,2.03,tempo) if venceu else 0.
	var furia := clampf(float(f.devolvidos)/f.resistencia(),0.,1.)
	var curva := smoothstep(.0,.15,k)*(1.-smoothstep(.15,D.SAIDA,k))
	var espera: float = d.idade(r)
	var peito := 0.
	if not venceu and espera<2.:
		var fase := (espera-.74)*2.31
		if fase>0. and fase<2.: peito=sin(fase*PI)*sin(fase*PI)
	var baixo := smoothstep(.0,.12,k)*(1.-smoothstep(.12,.23,k)) if d.tipo!=D.Carga.PLASMA else 0.
	if venceu: baixo = smoothstep(.55,.85,tempo)*(1.-smoothstep(.85,1.09,tempo))
	var soco := smoothstep(.15,D.SAIDA,k)*(1.-smoothstep(.32,.59,k))
	var base: Vector2 = d.posicao(r)
	var trilho := base
	if venceu: trilho.x -= 1370.*smoothstep(1.27,3.25,tempo)
	var topo := esteira(a,c,trilho,D.LARGURA,r.world_px*.65+trilho.x-865.,t,soco,livre>0.)
	if venceu:
		topo = d.apoio(r)
		topo += Vector2(560.*salto,-690.*salto-192.*sin(PI*salto))
		topo.y += 8.*sin(smoothstep(.62,.94,tempo)*PI)
	if venceu and tempo>=.93:
		var idade:=tempo-.93
		var sai:Vector2=d.apoio(r)
		if idade<1.:
			for j in 4:
				var vapor:=sai+Vector2((j-1.5)*(42.+idade*95.),-52.*idade)
				cargas.sprite(a,c,4,vapor,45.+idade*93.,j*.66+idade,Color("87c8ff",.68*(1.-idade)))
			fagulhas(c,sai,idade,AZUL,177.,17)
	if salto < .99:
		var rugir: bool = d.estado==D.Etapa.ERRO and d.idade(r)<.67 or fposmod(t,4.45)<.38
		var p := monstro(a,c,topo,D.ALTURA,t,curva,soco,dor,furia,livre,rugir,Color("f0daf3"),d.tipo,0.,peito,baixo)
		if peito>.75:
			a.piso.nuvem(c,p.mao,Vector2.ONE*105.,Color(d.cor(),(peito-.75)*2.8))
			fagulhas(c,p.mao,fposmod((espera-.74)*2.31,1.),OURO,54.,8)
		if livre<=0.:
			var forca := maxf(curva,maxf(.27+.18*sin(t*5.),1.-smoothstep(.0,.57,tempo)))
			corrente(a,c,p,t,forca)
			# Marcas no próprio fecho indicam quantos acertos faltam.
			for j in f.resistencia():
				var pos: Vector2 = p.fecho+Vector2((j-(f.resistencia()-1)*.5)*14.,33.)
				c.draw_circle(pos,6.2,INK)
				c.draw_circle(pos,4.3,AZUL if j<f.devolvidos else VERMELHO)
		if d.estado==D.Etapa.ARMAR:
			var origem: Vector2 = p.mao + Vector2(-35.,-22.)
			var aum := smoothstep(0.,.11,k)
			if aum>.02: cargas.caixa(a,c,d.tipo,origem,64.*aum,t,-.2+curva*.39,aum*.76)
			if k>.04: raio(a,c,p.fecho,origem,t,d.cor(),.92,aum)
		if venceu:
			var quebra := tempo-.38
			if quebra>0. and quebra<.72:
				for lado in [-1,1]:
					var v := Vector2(lado*(13.+179.*quebra),-132.*quebra+407.*quebra*quebra)
					var metade := Rect2(JOIA.position+Vector2(247.5 if lado>0 else 0.,0.),Vector2(247.5,480.))
					peca(a,c,metade,d.toque+v,27.,quebra*lado*7.,Color(Color.WHITE,1.-smoothstep(.37,.72,quebra)))
					raio(a,c,p.ombro,d.toque+v,t,AZUL,.62,1.-smoothstep(.0,.32,quebra))
			fagulhas(c,topo,(tempo-.87)/.59,OURO,165.,21)
	if bateu:
		cargas.detonar(a,c,d.tipo,d.toque,tempo,189. if venceu else 147.)
		if venceu: estalo(a,c,d.toque,tempo,true)

