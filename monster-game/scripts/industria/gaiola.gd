extends RefCounted
## As partes compartilham o mesmo pivô. Unidades locais na arte de 1024 px,
## recortes no atlas de meia resolução. Sem fundo pintado entre as grades.
const CASCO := Rect2(84,0,360,512)
const ELOS := Rect2(581,239,52,180)
const TERMINAL := Rect2(581,239,52,240)
const TRINCO := Rect2(525,23,168,196)
const ARGOLA := Vector2(1,-468)
const FECHO := Vector2(0,286)
const PEDRA := Vector2(1,-336)
const TINTA := Color("241126")
const LATAO := Color("975137")
const DOURADO := Color("ffc060")
const CLARO := Color("fff5bd")
const AZUL := Color("75fff1")
const Ferragens = preload("ferragens.gd")
const Tipo = Ferragens.Tipo
const Aves = preload("aves.gd")
const SOLTURA := 0.225
const FIM := 2.25
var aviario := preload("res://scripts/aviary_art.gd").new()

# O halo radial é o mesmo do Aviário. Fica em cache e ocupa uma única textura.
func halo(c, p: Vector2, raio: float, cor: Color, intensidade: float) -> void:
	if intensidade <= 0.01: return
	aviario.portrait_light(c,p,Vector2.ONE*raio*2.,Color(cor,minf(1.,intensidade*.64)))

# Passos curtos no poleiro, uma revoada e pouso. O mesmo impulso mexe o suporte.
static func impulso(t: float) -> float:
	var u := fposmod(t,3.34)
	return smoothstep(.44,.80,u)*(1.0-smoothstep(1.55,2.12,u))

static func pose(p: Vector2, altura: float, t: float, fase: float, idade: float, cinema: bool) -> Transform2D:
	var s := altura/1024.
	var a := maxf(0.,idade)
	var choque := exp(-3.6*a)*sin(13.5*a)
	# Pêndulo de pequeno ângulo. A dobradiça do topo gira um pouco depois da corrente.
	var comprimento := maxf(150., p.y + ARGOLA.y*s + 145.)
	# Frequência constante mesmo quando a roldana desce ou a câmera muda.
	var fase_pendulo := t*sqrt(1550./(355.+fase*6. if cinema else 467.))+fase
	var vento := sin(fase_pendulo)+.12*sin(fase_pendulo*2.3+.7)
	var forca := impulso(t+fase-.1)*sin((t+fase-.1)*7.5)
	var dx := (25. if cinema else 8.)*vento + s*(12.*forca+190.*choque)
	var giro := -(dx/comprimento) + .033*sin(fase_pendulo-.65) + .027*forca - .14*choque
	var olho := p + ARGOLA*s + Vector2(dx, comprimento-sqrt(maxf(0.,comprimento*comprimento-dx*dx))-s*48.*choque)
	return Transform2D(giro,Vector2(s,s),0.,olho-(ARGOLA*s).rotated(giro))

func corrente(c, atlas: Texture2D, tr: Transform2D, x: float, topo: float, t: float) -> void:
	var fim := tr*ARGOLA
	var s := tr.get_scale().x
	# Contar a partir do gancho impede que elos mudem de tamanho durante o salto.
	var passo := s*308.
	var comp := maxf(1.,fim.y+145.)
	var n := maxi(1,ceili((fim.y-topo)/passo)+1)
	var anterior := fim
	for i in n:
		var d := (i+1.)*passo
		var u := clampf(1.-d/comp,0.,1.)
		var ponto := Vector2(lerpf(x,fim.x,u),fim.y-d)
		ponto.x += sin(PI*u)*(s*sin(t*3.+u*2.)*10.-.19*(fim.x-x))
		var vetor := anterior-ponto
		c.draw_set_transform(ponto,vetor.angle()-PI*.5)
		var pedaco := TERMINAL if i==0 else ELOS
		c.draw_texture_rect_region(atlas,Rect2(-44.*s,-1.,88.*s,vetor.length()+1.),pedaco,Color("d0a18d"))
		anterior = ponto
	c.draw_set_transform(Vector2.ZERO)

func brilho(c, p: Vector2, tamanho: float, cor: Color, giro := 0.) -> void:
	if tamanho <= .24: return
	var u := Vector2.RIGHT.rotated(giro)*tamanho
	var v := u.orthogonal()
	var pontos := PackedVector2Array([p+v,p+(v+u)*.14,p+u*.65,p+(u-v)*.14,p-v,p-(u+v)*.14,p-u*.65,p+(v-u)*.14])
	c.draw_colored_polygon(pontos,cor)
	c.draw_circle(p,tamanho*.14,Color(Color.WHITE,cor.a))

func fundo(c, tr: Transform2D, t: float) -> void:
	c.draw_set_transform_matrix(tr)
	for lado in [-1,1]:
		for x in [106,224]:
			c.draw_line(Vector2(lado*x,-176),Vector2(lado*x,315),Color("462137b0"),11.)
			c.draw_line(Vector2(lado*x-2,-176),Vector2(lado*x-2,315),Color("bf7a5a88"),4.)
	# O poleiro oscila um pouco quando a ave decola.
	var y := 226.+5.*sin(t*7.5)*impulso(t)
	c.draw_line(Vector2(-275,y),Vector2(275,y),TINTA,25.)
	c.draw_line(Vector2(-275,y-2),Vector2(275,y-2),LATAO,15.)
	c.draw_line(Vector2(-275,y-7),Vector2(275,y-7),DOURADO,5.)
	c.draw_set_transform(Vector2.ZERO)

func ave_presa(arte, c, tr: Transform2D, t: float, idade: float, virar: bool, id: String, perigo: float) -> void:
	var f: Dictionary = Aves.FICHAS[id]
	var relogio := t*float(f.ritmo)
	var asa := impulso(relogio)
	var gesto := Aves.posicao(id,relogio,asa,idade)
	# Refugiar-se no poleiro, baixar a cabeça e ter sobressaltos com os estalos.
	if perigo>0.:
		var susto := perigo*pow(maxf(0.,sin(t*5.8)),5.)
		gesto.x += (sin(t*51.)*8.-14.)*perigo
		gesto.y = lerpf(gesto.y,55.,perigo*.48)-32.*susto
		gesto.z += .092*perigo+.056*sin(23.*t)*perigo
		if susto>.64 and id in ["ferrugem","pipoco","agourinho","barao","fiapo"]: gesto.w=3.
	var arranque := smoothstep(.045,SOLTURA,idade)
	var centro := tr*Vector2(gesto.x*(-1. if virar else 1.),gesto.y).lerp(Vector2(0,-6),arranque)
	var s := tr.get_scale().x
	var ang := tr.get_rotation()*.7 + gesto.z*(1.-arranque)*(-1. if virar else 1.)
	halo(c,centro,295.*s,f.cor,.27+.09*asa)
	arte.foto(c,id,centro,float(f.tam)*s,Color.WHITE,ang,virar,Aves.recorte(id,int(gesto.w)))

func folha(c, atlas: Texture2D, lado: float, idade: float) -> void:
	# Duas folhas articuladas, em perspectiva. A borda avança e passa da dobradiça.
	var tempo := maxf(0.,idade-(.048 if lado < 0. else .071))
	var giro := 2.36*smoothstep(0.,.235,tempo)
	var retorno := maxf(0.,tempo-.235)
	giro += .30*sin(retorno*24.)*exp(-10.*retorno)
	var largura := 277.*cos(giro)
	var profundidade := sin(giro)*31.
	var topo := Vector2(lado*282,-163)
	var base := Vector2(lado*282,311)
	var ponta := topo-Vector2(lado*largura,profundidade)
	var pe := base-Vector2(lado*largura,-profundidade)
	for y in [0.,1.]:
		var a := topo.lerp(base,y)
		var b := ponta.lerp(pe,y)
		c.draw_line(a,b,TINTA,22.)
		c.draw_line(a,b,LATAO,15.)
		c.draw_line(a-Vector2(0,4),b-Vector2(0,4),DOURADO,5.)
	# O mesmo latão das colunas, em miniatura. Nervuras e fechos giram com a porta.
	var arco := PackedVector2Array()
	for k in 13:
		var u := k/12.
		var a := topo.lerp(ponta,lerpf(.25,.98,u))
		arco.append(a+Vector2(0,49.-39.*sin(u*PI)))
	c.draw_polyline(arco,TINTA,13.)
	c.draw_polyline(arco,Color("d3914e"),6.)
	for k in [.25,.98]:
		var a := topo.lerp(ponta,k)
		var b := base.lerp(pe,k)
		var l := 28. if k>.9 else 21.
		c.draw_line(a,b,TINTA,l*.81)
		c.draw_texture_rect_region(atlas,Rect2(a.x-l*.5,a.y-4.,l,b.y-a.y+8.),Rect2(109,213,24,169))
		for y in [.1,.93]:
			var rebite := a.lerp(b,y)
			c.draw_texture_rect_region(atlas,Rect2(rebite-Vector2(18,10),Vector2(36,20)),Rect2(109,230,24,15))
	# Chapa central que recebe o arco do cadeado.
	var tranca := ponta.lerp(pe,.84)
	c.draw_line(topo.lerp(base,.84),tranca,TINTA,20.)
	c.draw_line(topo.lerp(base,.84),tranca,LATAO,12.)
	c.draw_circle(tranca,19.,TINTA)
	c.draw_circle(tranca,14.,DOURADO)
	c.draw_circle(tranca,7.,TINTA)

func cadeado(c, atlas: Texture2D, tr: Transform2D, t: float, realce: float) -> void:
	var s := tr.get_scale().x
	var ponto := tr*FECHO
	var pulso := .5+.5*sin(t*4.85)
	halo(c,ponto,339.*s,DOURADO,.48+.39*pulso+.26*realce)
	var ang := tr.get_rotation()+.083*sin(t*3.2)
	var escala := s*(.61+.023*pulso+.028*realce)
	c.draw_set_transform(ponto,ang,Vector2.ONE*escala)
	c.draw_texture_rect_region(atlas,Rect2(-168,-196,336,392),TRINCO)
	c.draw_set_transform(Vector2.ZERO)
	var luz := pow(maxf(0.,sin(t*3.12)),8.)
	var reflexo := ponto+Vector2(-82.,-76.).rotated(ang)*s
	halo(c,reflexo,88.*s,CLARO,luz*.85)
	brilho(c,reflexo,(23.+51.*luz)*s,Color(CLARO,luz),.18*sin(t*3.))

func estourar(c, atlas: Texture2D, tr: Transform2D, idade: float, comum: bool) -> void:
	var s := tr.get_scale().x
	var origem := tr*FECHO
	var flash := 1.-smoothstep(.018,.28,idade)
	halo(c,origem,532.*s,DOURADO,flash*1.55)
	if idade < .28:
		c.draw_circle(origem,(94.+idade*1200.)*s,Color(CLARO,flash*.93),false,maxf(.1,(18.-idade*50.)*s),true)
		brilho(c,origem,228.*s*flash,Color(CLARO,flash),.43+idade)
	# A trava se divide pelo rasgo da chave. O arco sobe antes de cair.
	var saida := 1.-smoothstep(.43,.72,idade)
	for j in (3 if comum else 0):
		var lado := float(j*2-1)
		var trecho := Rect2(TRINCO.position+Vector2(84*j,57),Vector2(84,139))
		var partida := Vector2(lado*84,57)
		var v := Vector2(lado*(1250.+j*221.),-1030.+j*226.)
		if j == 2:
			trecho = Rect2(TRINCO.position,Vector2(168,57))
			partida = Vector2(0,-139)
			v = Vector2(-360,-1780)
		var d := partida*.63 + idade*v + Vector2(0,3650.*idade*idade)
		var ang := tr.get_rotation()+idade*(8.2 if j == 1 else -10.3)
		c.draw_set_transform(origem+d*s,ang)
		var tam := trecho.size*(1.26*s)
		c.draw_texture_rect_region(atlas,Rect2(-tam*.5,tam),trecho,Color(Color.WHITE,saida))
	c.draw_set_transform(Vector2.ZERO)
	for j in 21:
		var k := idade/(.36+.066*float(j%6))
		if k>=1.: continue
		var v := Vector2.RIGHT.rotated(j*2.39996)*(400.+j%5*115.)
		var q := origem+(v*k*(1.5-k*.68)+Vector2(0,431.*k*k))*s
		var cor := Color(AZUL if j%3 == 0 else DOURADO,1.-k*k)
		if j%3 == 0:
			brilho(c,q,s*(1.-k)*43.,cor,j+k)
		else:
			c.draw_line(q,q-v.normalized()*s*(1.-k)*101.,cor,maxf(.1,s*(1.-k)*14.),true)
			c.draw_circle(q,s*(1.-k)*7.,Color(CLARO,cor.a))

static func caminho(u: float) -> Vector2:
	# Ganha o primeiro plano, desliza por um instante e sobe além do quadro.
	return Vector2(95.*u+695.*u*u-148.*u*u*u, -117.*u-44.*sin(4.8*u)-107.*u*u*u)

func voar(arte, c, tr: Transform2D, idade: float, deslocamento: float, id: String) -> void:
	var f: Dictionary = Aves.FICHAS[id]
	var u := idade-SOLTURA
	var s := tr.get_scale().x
	var origem := tr*Vector2(0,-6)
	# Desprende-se da coordenada do trilho depois de atravessar a porta.
	var delta := Vector2(deslocamento*smoothstep(0.,.64,u),0.)
	var pos := origem+delta+caminho(u)+Aves.desvio(id,u)
	var escala := float(f.tam)*s*(1.+.53*smoothstep(.02,.56,u)-.79*smoothstep(.7,1.86,u))
	var asa := Aves.bater(id,u)
	var inclinar := lerpf(tr.get_rotation()*.7,-.19+.20*sin(3.15*u),smoothstep(0.,.23,u))
	pos.y += 5.*sin(24.*u)*smoothstep(0.,.2,u)
	# Rastro de luz no mesmo arco de voo, emitido atrás das asas.
	var cauda := PackedVector2Array()
	for i in 16:
		var atraso := i*.023+.021
		if u <= atraso: continue
		var q := origem+delta+caminho(u-atraso)+Aves.desvio(id,u-atraso)
		cauda.append(q+Vector2(-.18*escala,8.*sin(atraso*17.+u*8.)+5.))
		q += Vector2(-atraso*64.,sin(i*2.4+u*7.)*atraso*59.+atraso*57.)
		var k := 1.-atraso/.42
		if i%4 == 2:
			brilho(c,q,k*7.,Color(CLARO,k),u+i)
		else:
			c.draw_circle(q,k*(1.3+i%3),Color(f.cor if i%3 else DOURADO,k))
	if cauda.size() > 2:
		var brilho_cauda := smoothstep(0.,.4,u)
		c.draw_polyline(cauda,Color(f.cor,.12*brilho_cauda),5.,true)
		c.draw_polyline(cauda,Color(CLARO,.28*brilho_cauda),1.1,true)
	halo(c,pos,escala*.7,f.cor,.43)
	arte.foto(c,id,pos,escala,Color.WHITE,inclinar,false,Aves.recorte(id,asa))

func desenhar(arte, c, p: Vector2, altura: float, t: float, fase: float, topo: float, cinema: bool, idade := -1., percurso := 0., virar := false, realce := 0., id := "ferrugem", tipo := Tipo.COMUM, livre := false) -> Vector2:
	var atlas: Texture2D = arte.textura("gaiola")
	if atlas == null: return p
	var tr := pose(p,altura,t,fase,idade,cinema)
	var s := altura/1024.
	var relogio := t+fase
	corrente(c,atlas,tr,p.x,topo,relogio)
	fundo(c,tr,relogio)
	var perigo := 0. if idade>=0. or livre else (1. if tipo==Tipo.ELETRICA else (.54 if tipo==Tipo.REFORCADA else 0.))
	if idade < SOLTURA: ave_presa(arte,c,tr,relogio,idade,virar,id,perigo)
	c.draw_set_transform_matrix(tr)
	for lado in [-1.,1.]: folha(c,atlas,lado,idade)
	c.draw_texture_rect_region(atlas,Rect2(-360,-512,720,1024),CASCO)
	c.draw_set_transform(Vector2.ZERO)
	var joia := tr*PEDRA
	var k := .5+.5*cos(3.9*relogio)
	halo(c,joia,124.*s,Aves.FICHAS[id].cor,.44+.48*k)
	brilho(c,joia,33.*s*pow(k,6.),CLARO)
	if tipo!=Tipo.COMUM:
		var tex: Texture2D=arte.textura("travas")
		if tipo==Tipo.REFORCADA: Ferragens.reforco(c,tex,tr,relogio,idade)
		else: Ferragens.bobinas(self,c,tex,tr,relogio,idade,livre)
		Ferragens.trava(self,c,tex,tr,relogio,idade,tipo,livre)
	elif idade<0.:
		cadeado(c,atlas,tr,relogio,realce)
	if idade>=0. and idade<.73:
		estourar(c,atlas,pose(p,altura,t-idade,fase,0.,cinema),idade,tipo==Tipo.COMUM)
	if idade>=SOLTURA and idade<FIM:
		var inicio := pose(p,altura,t-idade+SOLTURA,fase,SOLTURA,cinema)
		voar(arte,c,inicio,idade,percurso,id)
	return tr*ARGOLA

