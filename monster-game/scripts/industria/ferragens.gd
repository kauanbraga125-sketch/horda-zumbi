extends RefCounted
## As peças usam o mesmo pivô, a mesma escala e o mesmo tempo das portas.
const Tipo = preload("desafio.gd").Tipo
const FERRO := Rect2(58,11,197,270)
const RAIO := Rect2(360,12,216,275)
const ISOLADOR := Rect2(93,324,126,294)
const ELOS := Rect2(432,324,76,295)
const VIVO := Color("ff4067")
const GELO := Color("8dfaff")
const LIVRE := Color("5affa9")
const CUSTO := Color("ffac46")
const TINTA := Color("201026")
const BRANCO := Color("fff5c8")

static func peca(c, tex, de: Rect2, centro: Vector2, altura: float, ang: float, op := 1.) -> void:
	var tam := de.size*altura/de.size.y
	c.draw_set_transform(centro,ang)
	c.draw_texture_rect_region(tex,Rect2(-tam*.5,tam),de,Color(Color.WHITE,op))
	c.draw_set_transform(Vector2.ZERO)

static func elo(c, tex, a: Vector2, b: Vector2, op: float) -> void:
	var d := b-a
	peca(c,tex,ELOS,(a+b)*.5,d.length()*1.12,d.angle()-PI*.5,op)

static func reforco(c, tex, tr: Transform2D, t: float, idade: float) -> void:
	var s := tr.get_scale().x
	var solto := maxf(0.,idade)
	var op := 1.-smoothstep(.26,.59,solto)
	if op<=0.: return
	for lado in [-1.,1.]:
		# Duas amarras frouxas passam abaixo do peito da ave. As pontas soltas
		# giram para fora após o impacto e caem sob a ação da gravidade.
		var base := Vector2(lado*300.,-47.)
		var final := Vector2(47.*lado,301.)
		var meio := base.lerp(final,.49)+Vector2(lado*(39.+sin(5.3*t+lado)*7.),34.)
		var u := smoothstep(0.,.29,solto)
		var ponta := base+(meio-base).rotated(-lado*u*1.81)
		var queda := Vector2(lado*610.*solto,2870.*solto*solto-545.*solto)
		var v := (final-meio).rotated(lado*7.8*solto)
		elo(c,tex,tr*base,tr*ponta,op)
		elo(c,tex,tr*(meio+queda),tr*(meio+queda+v),op)
		var p := tr*base
		c.draw_circle(p,37.*s,Color(TINTA,op))
		c.draw_circle(p,29.*s,Color("ae6933",op))
		c.draw_circle(p,20.*s,Color("ffd58c",op))
		c.draw_circle(p,13.*s,Color("402433",op))

static func arco(c, a: Vector2, b: Vector2, t: float, s: float, tom: Color, op: float, desvio: float) -> void:
	var caminho := PackedVector2Array([a])
	var normal := (b-a).normalized().orthogonal()
	var instante := floorf(t*15.)
	for j in range(1,17):
		var u := float(j)/17.
		var pulso := sin(instante*14.+j*8.61)+.48*sin(instante*1.75+j*5.22)
		caminho.append(a.lerp(b,u)+normal*s*(desvio+pulso*39.)*sin(u*PI))
	caminho.append(b)
	c.draw_polyline(caminho,Color(tom,.18*op),s*51.,true)
	c.draw_polyline(caminho,Color(tom,.7*op),s*21.,true)
	c.draw_polyline(caminho,Color("fff8fe",op),maxf(1.,s*7.),true)
	if sin(instante*3.73)>-.15:
		var ponta := caminho[6]+normal*s*76.
		c.draw_polyline(PackedVector2Array([caminho[6],ponta,ponta+(b-a)*.09,ponta+normal*s*46.]),Color(tom,.84*op),maxf(.9,s*6.),true)

static func bobinas(g, c, tex, tr: Transform2D, t: float, idade: float, livre: bool) -> void:
	var s := tr.get_scale().x
	var ligada := not livre and idade<0.
	var tom := VIVO if ligada else LIVRE
	var pulso := .5+.5*sin(t*12.)
	var saida := 1.-smoothstep(.0,.65,idade)
	for lado in [-1.,1.]:
		var poste := tr*Vector2(393.*lado,-71.)
		var polo := tr*Vector2(393.*lado,-193.)
		var base := tr*Vector2(393.*lado,35.)
		var suporte := tr*Vector2(295.*lado,35.)
		c.draw_line(suporte,base,TINTA,46.*s)
		c.draw_line(suporte,base,Color("ad6352"),31.*s)
		c.draw_line(suporte,base,Color("ffce85"),11.*s)
		peca(c,tex,ISOLADOR,poste,285.*s,tr.get_rotation())
		g.halo(c,polo,156.*s,tom,saida*(.83+.4*pulso))
		c.draw_circle(polo,22.*s,tom)
		c.draw_circle(polo,13.*s,BRANCO)
		if ligada:
			arco(c,polo,tr*Vector2(0,-339),t+lado*.03,s,GELO,.87,-lado*70.)
			arco(c,base,tr*Vector2(lado*96.,299.),t+lado*.13,s,VIVO,.96,lado*123.)
			for j in 3:
				var u := fposmod(t*(1.9+.18*j)+j*.37,1.)
				var p := polo+Vector2(lado*(21.+j*57.)*u,-179.*u+152.*u*u)*s
				g.brilho(c,p,(1.-u)*25.*s,Color(GELO,1.-u),t+j)
		elif saida>0.:
			g.brilho(c,polo,s*(32.+25.*pulso),Color(BRANCO,saida),t*.8)

static func trava(g,c,tex,tr: Transform2D, t: float, idade: float, tipo: int, livre: bool) -> void:
	var s := tr.get_scale().x
	var eletrica := tipo==Tipo.ELETRICA
	var atlas := RAIO if eletrica else FERRO
	var tom := (LIVRE if livre else VIVO) if eletrica else CUSTO
	var p: Vector2 = tr*g.FECHO
	var ang := tr.get_rotation()+.037*sin(t*3.5)
	var pulse := .5+.5*sin(t*6.5)
	var a := maxf(idade,0.)
	var op := 1.-smoothstep(.33,.64,a)
	if op<=0.: return
	g.halo(c,p,s*355.,tom,op*(.67+.34*pulse))
	var h := (305.+pulse*7.)*s
	if idade<0.:
		peca(c,tex,atlas,p,h,ang)
		var centro := p+Vector2(0,.145*h).rotated(ang)
		if eletrica:
			if livre:
				c.draw_circle(centro,s*61.,Color("082631"))
				c.draw_circle(centro,s*59.,LIVRE,false,s*8.,true)
				c.draw_polyline(PackedVector2Array([centro+Vector2(-38,0)*s,centro+Vector2(-9,28)*s,centro+Vector2(37,-28)*s]),LIVRE,s*16.,true)
				g.halo(c,centro,245.*s,LIVRE,.6)
			else:
				g.halo(c,centro,176.*s,VIVO,.44+.35*pulse)
		else:
			for lado in [-1.,1.]:
				var olho := centro+Vector2(24.*lado,4.).rotated(ang)*s
				g.halo(c,olho,67.*s,CUSTO,.86+.28*pulse)
				c.draw_circle(olho,(5.+pulse*5.)*s,BRANCO)
		var reflexo := p+Vector2(-56,-121).rotated(ang)*s
		g.brilho(c,reflexo,pow(pulse,4.)*54.*s,BRANCO,.3)
	else:
		# A carcaça se parte no centro e o arco metálico salta acima da fechadura.
		var f := h/atlas.size.y
		var dy := 84. if eletrica else 95.
		for lado in [-1.,1.]:
			var metade := Rect2(atlas.position+Vector2(atlas.size.x*(lado+1.)*.25,dy),Vector2(atlas.size.x*.5,atlas.size.y-dy))
			var d := Vector2(lado*atlas.size.x*.25,dy*.5)*f + Vector2(lado*810.*a,-610.*a+2480.*a*a)*s
			peca(c,tex,metade,p+d,metade.size.y*f,ang+lado*8.*a,op)
		var salto := Vector2(-311.*a,-1290.*a+3230.*a*a)*s
		peca(c,tex,Rect2(atlas.position,Vector2(atlas.size.x,dy)),p+salto+Vector2(0.,(dy-atlas.size.y)*.5*f),dy*f,ang-9.*a,op)

