extends RefCounted
## A passarela e as máquinas usam a distância da pista. Os efeitos só dependem
## do relógio de cena e do índice absoluto do módulo, sem alterar o sorteio do jogo.

const PASSO := 320.0
const ALTURA := 49.0
const PERFIL := 28.0
const LATAO := Rect2(0, 7, 274, 288)
const ACO := Rect2(277, 46, 230, 237)
const CHAMINE := Rect2(508, 47, 104, 214)
const VIGA := Rect2(7, 327, 611, 81)
const CAIXA := Rect2(6, 448, 613, 162)
const FERRO := Color("100e21")
const COBRE := Color("b1754b")
const QUENTE := Color("ffae56")
const FACHADA := Rect2(0, 0, 750, 740)
const ESCALA := .61
const EIXO := 128.0
const CENTRO_PLACA := Vector2(137, 239)
const LANTERNAS := [Vector2(52,481), Vector2(381,202), Vector2(524,179), Vector2(631,163)]
var halo: GradientTexture2D

func nuvem(c, centro: Vector2, tamanho: Vector2, cor: Color) -> void:
	if halo == null:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0,.36,.72,1.0])
		grad.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.62),Color(1,1,1,.18),Color(1,1,1,0)])
		halo = GradientTexture2D.new()
		halo.width = 64
		halo.height = 64
		halo.gradient = grad
		halo.fill = GradientTexture2D.FILL_RADIAL
		halo.fill_from = Vector2(.5,.5)
		halo.fill_to = Vector2(1,.5)
	c.draw_texture_rect(halo, Rect2(centro-tamanho*.5,tamanho), false, cor)

# A borda de pedra do túnel comum se mantém quando só uma ponta é da fábrica.
static func misto(f, numero: int) -> bool:
	if f.ativo or f.livre.is_empty(): return false
	var n: int = f.livre.size()
	return (f.livre[posmod(numero-1,n)] < 0) != (f.livre[posmod(numero,n)] < 0)

static func limite(r, ini: float, fim: float) -> Vector2:
	var f = r.fabrica
	if f.ativo: return Vector2(ini,fim)
	if f.visivel(r)<0: return Vector2(ini,ini)
	for q in r.tunnels:
		var a: float = r.ANCHOR+q.entry-r.world_px
		var b: float = a+q.length
		if b <= ini or a >= fim or not misto(f,q.number): continue
		if f.livre[posmod(q.number, f.livre.size())]<0: fim = maxf(ini,a)
		else: ini = minf(fim,b)
	return Vector2(ini,fim)

static func painel(i: int, d: float, y: float) -> Rect2:
	return Rect2(i*PASSO-d,y,PASSO,PERFIL)

# Amostra só a parte sólida da laje. O recorte também vale nas plataformas
# elevadas, na câmera do buraco e quando houver apenas um pixel de apoio.
func plataforma(c, tex: Texture2D, d: float, ini: float, fim: float, y: float, fundo: float) -> void:
	if fim<=ini or fundo<=y: return
	c.draw_rect(Rect2(ini,y,fim-ini,fundo-y),FERRO)
	for i in range(floori((ini+d)/PASSO),ceili((fim+d)/PASSO)):
		var faixa := painel(i,d,y)
		var l := maxf(ini,faixa.position.x)
		var u := minf(fim,faixa.end.x)
		if u<=l: continue
		var src := VIGA
		var altura := minf(PERFIL,fundo-y)
		src.position.x += (l-faixa.position.x)*VIGA.size.x/PASSO
		src.size *= Vector2((u-l)/PASSO,altura/PERFIL)
		c.draw_texture_rect_region(tex,Rect2(l,y,u-l,altura),src,Color("dad6e5"))
		var base := y+PERFIL
		while base < fundo:
			var h := minf(fundo-base,74.)
			var p := CAIXA
			p.position.x += (l-faixa.position.x)*CAIXA.size.x/PASSO
			p.size *= Vector2((u-l)/PASSO,h/74.)
			c.draw_texture_rect_region(tex,Rect2(l,base,u-l,h),p,Color("5b5167"))
			base+=74.
	# Superfície única até nos encontros entre dois módulos.
	c.draw_rect(Rect2(ini,y,fim-ini,minf(1.3,fundo-y)),Color("c9c2cd"))

# Chapa de acabamento nas duas extremidades do vão, só no lado com colisão.
func borda(c, tex: Texture2D, x: float, y: float, direita: bool, largura: float) -> void:
	var w := minf(17.,largura)
	if w<=0.: return
	var de := x if direita else x-w
	c.draw_texture_rect_region(tex,Rect2(de,y+1,w,PERFIL-1),Rect2(6,327,22,81),Color("ded6e0"))
	c.draw_texture_rect_region(tex,Rect2(de,y+PERFIL,w,34.),Rect2(7,449,30,61),Color("998298"))

func roda(c, tex: Texture2D, p: Vector2, bronze: bool, giro: float) -> void:
	c.draw_circle(p+Vector2(0,1.5),21.,Color("080714c9"))
	c.draw_set_transform(p,giro)
	c.draw_texture_rect_region(tex,Rect2(-22,-22,44,44),LATAO if bronze else ACO,Color("b99c96") if bronze else Color("9894aa"))
	c.draw_set_transform(Vector2.ZERO)
	c.draw_circle(p,2.4,Color("402230"))
	c.draw_circle(p+Vector2(-.4,-.5),1.5,Color("d19359"))

# A biela conserva seu comprimento enquanto empurra o êmbolo pelo eixo.
static func manivela(giro: float) -> Vector2:
	return Vector2.UP.rotated(giro)*12.

static func embolo(pin: Vector2) -> float:
	return pin.x + sqrt(48.*48.-pin.y*pin.y)

func biela(c, tex: Texture2D, p: Vector2, giro: float, sentido: float) -> void:
	var pin := manivela(giro)
	var encaixe := p+Vector2(embolo(pin)*sentido,0)
	var b := p+Vector2(pin.x*sentido,pin.y)
	var cil := p+Vector2(sentido*101.,0)
	# O tubo termina dentro do bocal, que permanece fixo na estrutura.
	c.draw_set_transform(cil,-PI*.5*sentido)
	c.draw_texture_rect_region(tex,Rect2(-11,-31,22,62),CHAMINE,Color("a48b96"))
	c.draw_set_transform(Vector2.ZERO)
	var flange := cil-Vector2(26.5*sentido,0)
	var ini := minf(encaixe.x,flange.x)
	var w := absf(encaixe.x-flange.x)
	c.draw_rect(Rect2(ini,p.y-4,w,8),FERRO)
	c.draw_texture_rect_region(tex,Rect2(ini,p.y-3,w,6),Rect2(41,328,85,17),Color("a5a2bd"))
	c.draw_set_transform(b,(encaixe-b).angle())
	c.draw_rect(Rect2(0,-3.5,48.,7.),FERRO)
	c.draw_texture_rect_region(tex,Rect2(0,-2.6,48.,5.2),Rect2(94,388,130,10),Color("c4ae9d"))
	c.draw_set_transform(Vector2.ZERO)
	for ponta in [b,encaixe]:
		c.draw_circle(ponta,4.5,FERRO)
		c.draw_texture_rect_region(tex,Rect2(ponta-Vector2(4,4),Vector2(8,8)),Rect2(108,123,57,57),Color("c0a8a1"))
		c.draw_circle(ponta,4.35,FERRO,false,1.15,true)

func vapor(c, boca: Vector2, idade: float, vento: float) -> void:
	if idade>1.23: return
	for k in 7:
		var u := (idade-.059*k)/.82
		if u<0.0 or u>1.: continue
		var altura := (1.-(1.-u)*(1.-u))*(61.+7.*cos(k*4.1))
		var centro := boca+Vector2(vento*u*u+u*9.*sin(7.*u+k*2.35),-altura)
		var escala := Vector2(9.+u*43.,16.+u*28.)
		nuvem(c,centro,escala,Color(.70,.82,.94,.63*(1.-u)))

func brasas(c, p: Vector2, idade: float, sinal: float) -> void:
	if idade>.62: return
	nuvem(c,p,Vector2(50,42),Color(1.,.41,.11,.65*maxf(0.,1.-idade*6.)))
	for j in 8:
		var u := idade-.013*j
		var vida := .29+.21*absf(cos(j*4.3))
		if u<0. or u>vida: continue
		var v := Vector2(sinal*(27.+68.*sin(j*7.52)),-96.-97.*absf(sin(j*4.3)))
		var alvo := p+v*u+Vector2(0,274.*u*u)
		if alvo.y>p.y+8.: continue
		var cauda := alvo-(v+Vector2(0,548.*u))*.032
		c.draw_line(cauda,alvo,Color(1.,.42,.1,.96*(1.-u/vida)),1.3,true)
		c.draw_circle(alvo,.98,Color(1.,.9,.42,1.-u/vida))

func corrimao(a, c, v: Rect2, d: float, t: float, cor: Color) -> void:
	if v.end.y<456.: return
	var tex: Texture2D = a.textura("maquinas")
	if not tex: return
	var dist := d*.52
	var passo := 155.
	for i in range(floori((v.position.x+dist-7.)/passo),ceili((v.end.x+dist+7.)/passo)):
		var x := i*passo-dist
		for dy in [486.,499.]:
			c.draw_texture_rect_region(tex,Rect2(x,dy-2,passo+.5,4),Rect2(44,468,125,15),Color("594260"))
		c.draw_texture_rect_region(tex,Rect2(x-4,480,8,46),CHAMINE,Color("684c6e"))
		c.draw_texture_rect_region(tex,Rect2(x-4,516,8,10),Rect2(8,450,26,42),Color("705068"))
		if posmod(i,4)==0:
			nuvem(c,Vector2(x,481),Vector2(53,53),Color(cor,.56+.16*sin(t*3.+i)))
			c.draw_circle(Vector2(x,481),2.6,cor)
			c.draw_circle(Vector2(x-.6,480),1.0,Color("ffeccb"))

func maquinas(a, c, v: Rect2, y: float, d: float, t: float, tom: Color) -> void:
	if v.end.y < y-ALTURA-100. or v.position.y>=y: return
	var tex: Texture2D = a.textura("maquinas")
	if not tex: return
	var sup := y-ALTURA
	c.draw_rect(Rect2(v.position.x,sup,v.size.x,ALTURA),FERRO)
	for i in range(floori((v.position.x+d)/PASSO),ceili((v.end.x+d)/PASSO)):
		var x := i*PASSO-d
		var s := 1. if posmod(i,3)!=1 else -1.
		var p := Vector2(x+PASSO*.5,sup+25.)
		c.draw_texture_rect_region(tex,Rect2(x,sup,PASSO+.4,ALTURA),CAIXA,Color("8b7888"))
		var angulo := t*2.75+i*.79
		var eixo := p-Vector2(s*79.,0)
		# Duas rodas de 15 dentes engrenam em sentidos contrários.
		roda(c,tex,eixo-Vector2(s*39.8,0),false,-angulo*s)
		roda(c,tex,eixo,true,angulo*s)
		biela(c,tex,eixo,angulo,s)
		var boca := p+Vector2(s*71.,-19.)
		c.draw_texture_rect_region(tex,Rect2(boca.x-9.,boca.y-3.,18,38),CHAMINE,Color("ac8894"))
		var luz := p+Vector2(s*110.,0)
		c.draw_rect(Rect2(luz-Vector2(22,9),Vector2(44,18)),FERRO)
		c.draw_texture_rect_region(tex,Rect2(luz-Vector2(22,9),Vector2(44,18)),Rect2(183,348,90,38),Color("887480"))
		for k in 3:
			var pos := luz+Vector2(s*(k-1)*12.,0.)
			var brilho := .16+.76*pow(.5+.5*sin(angulo*2.-k*1.21),3.)
			c.draw_rect(Rect2(pos-Vector2(4,5),Vector2(8,10)),FERRO)
			c.draw_rect(Rect2(pos-Vector2(3.,4.),Vector2(6.,8.)),Color(tom,brilho))
			c.draw_line(pos-Vector2(2,2),pos+Vector2(2,-2),Color(1.,.93,.73,.44*brilho),1.)
			if brilho>.55: nuvem(c,pos,Vector2(22,24),Color(tom,brilho*.36))
		vapor(c,boca,fposmod(t+i*.84,2.56),-24.)
		brasas(c,eixo-Vector2(s*20.,14.),fposmod(t+i*1.19,2.08),-s)


static func marco(x: float, pe: float, lado: int) -> Transform2D:
	var sentido := 1. if lado==0 else -1.
	return Transform2D(Vector2(ESCALA*sentido,0),Vector2(0,ESCALA),
		Vector2(x-EIXO*ESCALA*sentido,pe-FACHADA.size.y*ESCALA))

static func placa(numero: int) -> String:
	return "TÚNEL %02d" % numero

func porticos(g) -> void:
	var r = g.runner
	var c = g.paint_target
	var v: Rect2 = g.scenery.view_rect()
	for q in r.tunnels:
		for lado in 2:
			var x: float = r.ANCHOR+q.entry+lado*q.length-r.world_px
			if x+460.<v.position.x or x-460.>v.end.x: continue
			var pe: float = r.terrain.floor_at(x+r.world_px)
			var tr := marco(x,pe,lado)
			var tex: Texture2D = g.industria.textura("portico")
			if not tex: continue
			var sinal := 1. if lado==0 else -1.
			# O último pixel opaco da sapata coincide com a superfície.
			c.draw_set_transform(tr.origin,0,Vector2(sinal,1.))
			c.draw_texture_rect_region(tex,Rect2(Vector2.ZERO,FACHADA.size*ESCALA),FACHADA)
			c.draw_set_transform(Vector2.ZERO)
			var centro := tr*CENTRO_PLACA
			var txt := placa(q.number)
			var fonte: Font = g.art.title_font
			var px := 16
			var largura := fonte.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
			while largura>72. and px>9:
				px-=1
				largura = fonte.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
			c.draw_string(fonte,centro+Vector2(-largura*.5,px*.34),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("ffdf92"))
			for ponto in LANTERNAS:
				var aceso := .37+.07*sin(g.ui_time*6.4+ponto.x)+.03*cos(g.ui_time*9.+ponto.y)
				nuvem(c,tr*ponto,Vector2(76,76),Color(QUENTE,aceso))
			nuvem(c,Vector2(x,pe-2),Vector2(170,15),Color(.05,.02,.12,.48))


# A parede termina na grelha. Só as duas bocas usam o arco completo.
# O vão central repete o friso superior do mesmo sprite, sem esticar as colunas.
func galeria(g, x: float, largura: float, l: float, u: float) -> void:
	var t: Texture2D = g.art.tunnel
	var topo: float = g.runner.FLOOR-(FACHADA.size.y-22.)*ESCALA
	var base: float = g.runner.FLOOR-ALTURA+1.
	var c = g.paint_target
	var n := maxi(1,roundi(largura/(720.*t.get_width()/t.get_height())))
	var w := largura/n
	for i in range(maxi(0,floori((l-x)/w)),mini(n,ceili((u-x)/w))):
		var de := x+i*w
		c.draw_texture_rect_region(t,Rect2(de,topo,w+.55,base-topo),
			Rect2(0.,topo*t.get_height()/720.,t.get_width(),(base-topo)*t.get_height()/720.))
	var teto: Texture2D = g.industria.textura("portico")
	if not teto: return
	# Fechar o teto mesmo quando um salto longo faz a câmera subir.
	var alto: float = g.scenery.view_top
	if alto<topo:
		c.draw_rect(Rect2(l,alto,u-l,topo-alto),FERRO)
	var friso := Rect2(459,21,186,91)
	var vigas := maxi(1,roundi(largura/(friso.size.x*ESCALA)))
	w = largura/vigas
	for i in range(maxi(0,floori((l-x)/w)),mini(vigas,ceili((u-x)/w))):
		c.draw_texture_rect_region(teto,Rect2(x+w*i,topo-1,w+.5,friso.size.y*ESCALA),friso,Color("b6a1bd"))

