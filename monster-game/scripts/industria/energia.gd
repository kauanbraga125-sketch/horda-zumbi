extends RefCounted
## Atlas único. A esfera e a coroa têm eixos independentes.
const ORBE := Rect2(43,31,224,226)
const COROA := Rect2(326,0,289,287)
const RELES := [Rect2(9,316,295,286),Rect2(319,297,305,310)]
const CORES := [Color("56ffed"),Color("ff548e")]
const COBRE := Color("a96a49")
const OURO := Color("ffe39b")
const CLARO := Color("fffae1")
const VIOLETA := Color("21152e")

func estrela(c, p: Vector2, h: float, cor: Color) -> void:
	var x := Vector2(h*.73,0)
	var y := Vector2(0,h)
	c.draw_line(p-x,p+x,cor,1.45,true)
	c.draw_line(p-y,p+y,cor,1.45,true)
	c.draw_circle(p,1.6,cor)

func centro(i: int, t: float, base: float) -> Vector2:
	var fase := t * 1.45 + i * 2.41
	var ang := sin(fase) * .16 + .04*cos(fase*.5)
	var haste := 330.0 + sin(i*2.61)*43.0
	return Vector2(base + sin(ang)*haste, -72.0+cos(ang)*haste)

func luminarias(a, c, v: Rect2, id: int, t: float, d: float, cor: Color) -> void:
	if v.end.y < 95.0: return
	# O índice de cada ponto de fixação acompanha o mundo, inclusive nas emendas.
	var off := d*.42-28.
	for i in range(floori((v.position.x+off-155.)/776.),ceili((v.end.x+off+155.)/776.)):
		var base := i*776.-off
		var p := centro(i,t,base)
		if p.x < v.position.x-122. or p.x > v.end.x+122.: continue
		var eixo := Vector2(base,-72.)
		var k := t*1.7 + i*2.3
		var pulso := .5+.5*sin(k*2.65)
		var halo := cor.lerp(CORES[0], .24+.22*sin(k))
		var h := 50. + 6.*pulso
		c.draw_line(eixo,p,Color("130e20"),5.4,true)
		c.draw_line(eixo+Vector2(1,0),p,Color("93624c"),1.5,true)
		var vetor := (eixo-p).normalized()
		for j in 5:
			var no := p+vetor*(29.+j*9.)
			c.draw_circle(no,4.2 if j<2 else 3.,Color("351929"))
			c.draw_circle(no,2.5 if j<2 else 1.5,COBRE)
			c.draw_circle(no-Vector2(1,1),1.,OURO)
		a.piso.nuvem(c,p,Vector2(183,193),Color(halo,.26+pulso*.18))
		# Faíscas que se desprendem do vidro, sem depender da taxa de quadros.
		for j in 10:
			var u := fposmod(t*.83+i*.13+j*.618,1.)
			var q := centro(i,t-u*.68,base)+Vector2(24.*sin(j*2.4+k+u*1.3),13.+u*(32.+j*3.))
			var vis := sin(PI*u)
			c.draw_circle(q,1.3+vis,Color(halo,.83*vis))
			if j%4==0: estrela(c,q,vis*4.1,Color(CLARO,.84*vis))
		a.foto(c,"energia",p,h*.86,Color.WHITE,-k*.94,false,ORBE)
		a.foto(c,"energia",p,h*1.36,Color.WHITE,k*.64,false,COROA)
		a.piso.nuvem(c,p,Vector2(43,42),Color(halo,.25+pulso*.32))
		estrela(c,p+Vector2.from_angle(k*.64)*h*.45,3.+pulso*3.,CLARO)
		if id in [4,6] and fposmod(k,6.2) < .37:
			a.faisca(c,p+vetor*23,p+vetor*66,t,halo,7.,1.05)

func mola(a, g, r, p: Vector2) -> void:
	var c = g.paint_target
	var s = r.sky
	var t: float = r.elapsed
	var tom: Color = CORES[mini(1, r.fabrica.pontos[1])]
	var k := 1.-smoothstep(.0,.46,s.age) if s.active else 0.
	var luz := .62+.25*sin(t*6.)
	a.piso.nuvem(c,p,Vector2(304,82),Color(tom,.24*luz+.4*k))
	for i in 12:
		var u := fposmod(t*1.24+i*.738,1.)
		var q := p+Vector2(sin(i*43.)*(94.+u*6.),-13.-u*(56.+k*108.))
		c.draw_line(q,q+Vector2(0,5.+u*6.),Color(tom,sin(u*PI)*.7),1.5,true)
		if i%4==0: estrela(c,q,3.7,Color(CLARO,sin(PI*u)*.93))
	if k>0.:
		c.draw_set_transform(p,0.,Vector2(1,.17))
		c.draw_arc(Vector2.ZERO,75.+92.*(1.-k),0,TAU,54,Color(tom,k),6.,true)
		c.draw_set_transform(Vector2.ZERO)
	if s.pending:
		for i in 2:
			var y := p.y-51.+4.*sin(6.*t)-i*15.
			var pts := PackedVector2Array([Vector2(p.x-17,y+9),Vector2(p.x,y),Vector2(p.x+17,y+9)])
			c.draw_polyline(pts,VIOLETA,8.,true)
			c.draw_polyline(pts,CLARO.lerp(tom,.55+sin(t*6.-i)*.4),4.2,true)

func alado(a, c, p: Vector2, id: int, h: float, t: float, alpha := 1.) -> void:
	var tex: Texture2D = a.textura("energia")
	var foto: Rect2 = RELES[id]
	var fator := h/foto.size.y
	var meio := foto.get_center()
	var balanco := .054*sin(t*4.7)
	var cor := Color(Color.WHITE,alpha)
	# Recortar apenas as asas e girar cada uma em torno do seu rebite.
	var ini := 103. if id==0 else 411.
	var fim := 209. if id==0 else 529.
	var bater := sin(t*10.7)*.22-.035
	for lado in [-1,1]:
		var x: float = ini if lado<0 else fim
		var eixo := Vector2(x,452 if id==0 else 445)
		var asa := Rect2(foto.position.x if lado<0 else fim,foto.position.y,ini-foto.position.x if lado<0 else foto.end.x-fim,foto.size.y)
		var pos := p + ((eixo-meio)*fator).rotated(balanco)
		c.draw_set_transform(pos,balanco+lado*bater,Vector2.ONE*fator)
		c.draw_texture_rect_region(tex,Rect2(asa.position-eixo,asa.size),asa,cor)
	var corpo := Rect2(ini-2,foto.position.y,fim-ini+4,foto.size.y)
	c.draw_set_transform(p,balanco,Vector2.ONE*fator)
	c.draw_texture_rect_region(tex,Rect2(corpo.position-meio,corpo.size),corpo,cor)
	c.draw_set_transform(Vector2.ZERO)
	estrela(c,p+Vector2(4,-6)*h/122.,(.047+.028*sin(t*9.))*h,Color(CLARO,.85*alpha))

func objetivo(a, g, r) -> void:
	var alvo = r.fabrica.rele
	if alvo.estado == alvo.Estado.INATIVO or alvo.estado == alvo.Estado.PERDIDO: return
	var c = g.paint_target
	var t: float = r.sky.age
	var tom: Color = CORES[alvo.indice]
	if alvo.estado == alvo.Estado.CAPTURADO:
		var u := clampf((t-alvo.inicio)/.68,0.,1.)
		if u>=1.: return
		var p: Vector2 = alvo.toque + Vector2(-95.*u,-240.*u)
		var expande := 1.-pow(1.-u,3.)
		a.piso.nuvem(c,p,Vector2.ONE*255,Color(tom,.82*(1.-u)))
		c.draw_arc(p,31.+86.*expande,0,TAU,52,Color(tom,.96*(1.-u)),5.-4.*u,true)
		c.draw_arc(p,21.+74.*expande,0,TAU,52,Color(CLARO,.75*(1.-u)),2.,true)
		for j in 18:
			var q := p+Vector2.from_angle(j*TAU/18.+u*.32)*(27.+(84.+34.*sin(3.6*j))*expande)
			estrela(c,q,6.-4.*u,Color(tom if j%2 else CLARO,1.-u))
		if u<.48: alado(a,c,p,alvo.indice,106.*(1.-u*1.75),t,1.-u*2.)
		return
	var p: Vector2 = alvo.posicao(r,t)
	var v: Rect2 = g.scenery.view_rect()
	if not v.grow(124.).has_point(p): return
	var brilho := .5+.5*sin(t*7.4)
	a.piso.nuvem(c,p,Vector2(233,225),Color(VIOLETA,.64))
	a.piso.nuvem(c,p,Vector2(198,177),Color(tom,.28+.26*brilho))
	for j in 3:
		var phi := t*1.82+j*TAU/3.
		c.draw_arc(p,67.+brilho*4.,phi,phi+1.13,20,Color(tom,.75),2.,true)
		estrela(c,p+Vector2.from_angle(phi)*(67.+brilho*4.),4.+3.*brilho,CLARO)
	for j in 11:
		var u := fposmod(t*.93+j*.731,1.)
		var q := p+Vector2(32.+u*95.,sin(j*3.61+u*3.)*(25.+32.*u))
		c.draw_circle(q,2.-u,Color(CLARO if j%3==0 else tom,.9*sin(u*PI)))
	alado(a,c,p,alvo.indice,112.+brilho*3.,t)

func bruma(a, g, r, motion, orbita: float) -> float:
	var s = r.sky
	var c = g.paint_target
	var v: Rect2 = g.scenery.view_rect()
	var k := smoothstep(83.,460.,s.altitude)
	if k<=0.: return 0.
	var t: float = s.age
	var dx: float = r.world_px-s.start_world
	# A paisagem acompanha a subida. A deriva horizontal nunca volta ao início.
	var textura: Texture2D = a.textura("fuligem")
	var tamanho := maxf(v.size.x*1.09,v.size.y*1.68)
	var u := (tamanho-v.size.x)*(.12+.83*(1.-exp(-dx*.00043)))
	var y := (tamanho-v.size.y)*(1.-smoothstep(135.,2930.,s.altitude))
	var uv := Rect2(Vector2(u,y)/tamanho*textura.get_size(),v.size/tamanho*textura.get_size())
	c.draw_texture_rect_region(textura,v,uv,Color(Color("d7cbf4"),k))
	# Luzes de balizamento ancoradas na silhueta das torres.
	if y+v.size.y > tamanho*.73:
		for p in [Vector2(160,931),Vector2(324,1014),Vector2(514,1089),Vector2(713,1102),Vector2(891,999),Vector2(1041,1060)]:
			var q: Vector2 = v.position + p*tamanho/1254.-Vector2(u,y)
			var acende := pow(.5+.5*sin(t*3.6+p.x),4.)
			a.piso.nuvem(c,q,Vector2.ONE*23.,Color(1.,.17,.27,k*.6*acende))
			c.draw_circle(q,1.8,Color(1.,.58,.48,k*acende))
	a.movimento.altitude(a,c,v,s.altitude,t,dx,k*(1.-orbita))
	# Pequenos bandos no plano intermediário, além da rota de coleta.
	if orbita < .9:
		for i in 7:
			var fase := t*1.44+i*.78
			var grupo := v.position+Vector2(v.size.x*.87-dx*.126-t*47.+i*32.,tamanho*.616-y)
			var q := grupo+Vector2(sin(fase)*6.,absf(i-3.)*13.+sin(fase)*8.)
			var asa := sin(t*10.+i*1.47)*5.
			c.draw_polyline(PackedVector2Array([q+Vector2(-8,asa),q+Vector2(-4,-1),q+Vector2(0,2),q+Vector2(4,-1),q+Vector2(8,asa)]),Color(VIOLETA,k*.73*(1.-orbita)),2.1,true)
	var peso := 4.*k*(1.-k)
	if peso > .001:
		a.piso.nuvem(c,v.get_center(),v.size*1.74,Color("a69ad0",.3*peso))
		for camada in 2:
			var passo := 458.-camada*89.
			var deslize := dx*(.19+camada*.25)+t*24.
			var arte := "mist_far" if camada == 0 else "mist_front"
			for i in range(floori((v.position.x+deslize)/passo)-1,ceili((v.end.x+deslize)/passo)+2):
				var centro_nuvem := Vector2(i*passo-deslize,52.+camada*171.+67.*sin(i*4.7+t*.57))
				var escala := 745.+135.*cos(i*.91)
				motion.sprite(c,arte,centro_nuvem,escala,Color(.82,.76,1.,.61*peso),sin(i*5.)*.12)
	return k

func painel(a, g, r, esquerda: float, direita: float, y: float) -> void:
	var alvo = r.fabrica.rele
	var largura := minf(282.,direita-esquerda-20.)
	if largura < 197.: return
	var painel_alvo := Rect2((esquerda+direita-largura)*.5,y,largura,76.)
	var ui = g.home_menu
	var cor: Color = CORES[alvo.indice]
	var titulo := "RELÉ  %d / 2" % (alvo.indice+1)
	var status := "%d m" % alvo.metros
	if alvo.estado == alvo.Estado.CAPTURADO:
		titulo = "CAPTURADO"
	elif alvo.estado == alvo.Estado.PERDIDO:
		titulo = "PERDIDO"
		cor = Color("ff9e78")
	ui.slab(g,painel_alvo,Color("21132f"),cor,12,2)
	var pos := painel_alvo.position
	alado(a,g.paint_target,pos+Vector2(44,38),alvo.indice,59.,r.sky.age)
	ui.label(g,titulo,pos+Vector2(87,24),16,cor,false,largura-94.)
	ui.label(g,status,pos+Vector2(87,59),29,CLARO,false,largura-94.)

func dica(r) -> String:
	var alvo = r.fabrica.rele
	if alvo.estado == alvo.Estado.CAPTURADO:
		return "Dois relés! Procure o laboratório." if alvo.indice else "Relé a bordo! Falta o rubi."
	if alvo.estado == alvo.Estado.PERDIDO: return "Você mantém os relés já coletados"
	return "Encoste no relé a %d m" % alvo.metros

