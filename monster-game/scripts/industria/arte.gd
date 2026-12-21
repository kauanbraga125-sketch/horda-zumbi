extends RefCounted
const T = preload("turno.gd")
const LIVRO = T.Livro
const Aves = T.Aves
const Tipo = T.Desafio.Tipo
const TONS := ["ffc064","69f4c1","fd87e1","84dcff","c1ff66","ff8440","5bebff","d09cff"]
const COBRE := Color("ac7155")
const OURO := Color("ffd187")
const MENTA := Color("81ffe5")
const FUNDO := Color("100e21")
const ESCURO := Color("161123")
const BRASA := Color("ff6442")
const PECA := Color("39283c")
var movimento := preload("movimento.gd").new()
var energia := preload("energia.gd").new()
var desfecho := preload("desfecho.gd").new()
var fornalha := preload("fundidor.gd").new()
var encontro := preload("encontro.gd").new()
var gorila := preload("gorila.gd").new()
var piso := preload("piso.gd").new()
var gaiola := preload("gaiola.gd").new()
var acervo := {}
var ordem: Array[String] = []
var texturas_aves: Array[String] = []

func limpar() -> void:
	acervo.clear()
	ordem.clear()
	texturas_aves.clear()

func textura(chave: String) -> Texture2D:
	if acervo.has(chave):
		if Aves.FICHAS.has(chave) and texturas_aves.back()!=chave:
			texturas_aves.erase(chave)
			texturas_aves.append(chave)
		return acervo[chave]
	var fonte := "industria/" + chave
	if Aves.FICHAS.has(chave): fonte = Aves.FICHAS[chave].arte
	if chave in ["vulto","sinal-pecas","sinal-pisos"]: fonte = "avenida/"+chave
	var caminho := "res://assets/art/" + fonte + ".webp"
	var img := Image.new()
	if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(caminho)) != OK:
		push_error("Falha na arte da Indústria " + caminho)
		return null
	# As rodas são reduzidas e giram ao mesmo tempo. Filtrar os detalhes finos
	# evita a cintilação dos dentes durante a corrida.
	if chave in ["companhia","maquinas","energia","esteira","gorila","cargas","fundidor","magma","vigias_do_ceu"]: img.generate_mipmaps()
	var tx := ImageTexture.create_from_image(img)
	tx.set_meta("origem",caminho)
	if chave.begins_with("trecho"):
		ordem.append(chave)
		if ordem.size() > 3: acervo.erase(ordem.pop_front())
	if Aves.FICHAS.has(chave):
		texturas_aves.append(chave)
		if texturas_aves.size()>3: acervo.erase(texturas_aves.pop_front())
	acervo[chave] = tx
	return tx

func foto(c, chave: String, centro: Vector2, altura: float, cor := Color.WHITE, giro := 0.0, virar := false, recorte := Rect2()) -> void:
	var tex := textura(chave)
	if tex == null: return
	if recorte.size.x <= 0: recorte = Rect2(Vector2.ZERO,tex.get_size())
	var tam := recorte.size * altura / recorte.size.y
	c.draw_set_transform(centro,giro,Vector2(-1.0 if virar else 1.0,1.0))
	c.draw_texture_rect_region(tex,Rect2(-tam*.5,tam),recorte,cor)
	c.draw_set_transform(Vector2.ZERO)

func luz(c, p: Vector2, raio: float, matiz: Color, op: float) -> void:
	for i in range(6,0,-1):
		var s := i / 6.0
		c.draw_circle(p,raio*s,Color(matiz,op*(.03 + .33*pow(1.0-s,2.0))))

func faisca(c, a: Vector2, b: Vector2, t: float, cor: Color, amp := 8.0, peso := 1.8) -> void:
	var pts := PackedVector2Array([a])
	var direcao := (b-a).normalized().orthogonal()
	for i in range(1,15):
		var oscilacao := sin(i*13.92 + floor(t*14.)*2.93) * sin(i*19.0 + floor(t*18.0))
		pts.append(a.lerp(b,i/15.0) + direcao * oscilacao * amp)
	pts.append(b)
	for j in [6,3]: c.draw_polyline(pts, Color(cor,.09*j), peso*j, true)
	c.draw_polyline(pts, Color("fff2da"),peso,true)

func engrenagem(c, p: Vector2, r: float, t: float, cor: Color) -> void:
	for i in 12:
		var d := Vector2.RIGHT.rotated(i*PI/6.0+t)
		c.draw_line(p+d*r*.74,p+d*r,cor,r*.23)
		if i % 2 == 0: c.draw_line(p+d*r*.21,p+d*r*.79,cor,r*.1)
	c.draw_circle(p,r*.78,cor,false,r*.14,true)
	c.draw_circle(p,r*.28,cor)
	c.draw_circle(p,r*.12,ESCURO)

func ave(c, p: Vector2, tam: float, t: float, virar := false, cor := Color.WHITE, id := "ferrugem") -> void:
	var f: Dictionary = Aves.FICHAS[id]
	var tempo := t*float(f.ritmo)
	var i := Aves.bater(id,t)
	var altura := tam*float(f.tam)/535.
	var ang := sin(tempo*3.2)*.08
	foto(c,id,p+Vector2(0,sin(tempo*6.)*tam*.04),altura,cor,ang,virar,Aves.recorte(id,i))

func passaros(c, v: Rect2, d: float, t: float, id: int) -> void:
	for i in 10:
		var p := Vector2(v.position.x-95+fposmod(1907.+i*44.+sin(i*2.4)*25.-d*.087-t*53.0,v.size.x+240.0),200.0+sin(2.2*i+t*1.5)*16.+(i%3)*18.)
		var a := sin(t*12.0 + i*.87)*6.0
		var tom := Color("1b132ad4")
		c.draw_polyline(PackedVector2Array([p+Vector2(-10,a), p+Vector2(-4,-2),p+Vector2(0,2),p+Vector2(5,-2),p+Vector2(11,a)]),tom,2.4)
		if id==1: c.draw_circle(p,1.8,OURO)

func particulas(c, v: Rect2, id: int, t: float, d: float) -> void:
	var chuva := id in [0,3,7]
	var cor := Color(TONS[id])
	for i in (54 if chuva else 36):
		var x := v.position.x-50.0+fposmod(i*357.31-d*(.22+0.04*(i%4))+sin(t+i)*13.0,v.size.x+100.0)
		var y := 570.0-fposmod(i*173.5+t*((-465.-(i%4)*72.) if chuva else (31.+(i%6)*12.)),720.0)
		var p := Vector2(x,y)
		if chuva:
			c.draw_line(p,p+Vector2(-4,18+i%5),Color("bcc4ff30"),1.1)
		elif id == 4:
			c.draw_circle(p,1.3+i%4,Color(cor,.36),false,1.2,true)
		else:
			c.draw_line(p,p+Vector2(1,2.0+i%4),Color(cor,.28+.22*sin(t*3.0+i)),1.4+i%3)
	if chuva and fposmod(t,13.0)<.24:
		c.draw_rect(v,Color(.52,.69,1.0,.085+sin(t*53.0)*.069))

func ambiente(c, v: Rect2, id: int, d: float, t: float) -> void:
	var tex := textura("trecho%d"%id)
	if tex == null: return
	var cor := Color(TONS[id])
	var h := 616.0
	var w := h*tex.get_width()/tex.get_height()
	var off := fposmod(d * movimento.PARALAXE[id],w*2.0)
	var y := 569.0-h
	c.draw_rect(v,Color("120f22"))
	for i in range(floori((v.position.x+off)/w),ceili((v.end.x+off)/w)):
		var x := i*w-off
		c.draw_set_transform(Vector2(x+w if posmod(i,2)==1 else x,y),0,Vector2(-1 if posmod(i,2) else 1,1))
		c.draw_texture_rect(tex,Rect2(0,0,w+1,h),false,Color("9992b1"))
		c.draw_set_transform(Vector2.ZERO)
		# O montante cobre a emenda e sustenta as lâmpadas de manutenção.
		for j in [-6,0,6]:
			c.draw_rect(Rect2(x+j,y,5,h),Color("211629") if j else Color("382333"))
		for k in 10: c.draw_circle(Vector2(x+2,y+24+k*54),2.6,COBRE)
		if id in [4,6]:
			luz(c,Vector2(x+w/2,269),155,cor,.58+.28*sin(t*4.))
		movimento.azulejo(self,c,v,id,x,w,posmod(i,2)==1,t)


func fundidor(c, pe: Vector2, h: float, t: float, carga: float, dano: float, cor := Color.WHITE) -> void:
	fornalha.corpo(self,c,pe,h,t,0,carga,.31,dano if dano>=0. else 99.,false,cor)

func paisagem(g) -> bool:
	var r = g.runner
	var f = r.fabrica
	var id: int = f.visivel(r)
	if id < 0: return false
	if r.sky.pending: textura("fuligem")
	var c: Node2D = g.paint_target
	var v: Rect2 = g.scenery.view_rect()
	var t: float = g.ui_time
	var coberto := false
	if r.inside_tunnel():
		var atual: Dictionary = r.current_tunnel()
		if not atual.is_empty():
			var inicio: float = r.ANCHOR + atual.entry-r.world_px
			coberto = inicio<=v.position.x and inicio+atual.length>=v.end.x
	if not coberto:
		ambiente(c,v,id,r.world_px,t)
		movimento.camadas(self,g,c,v,id,t,r.world_px)
	var boss: int = f.chefe()
	if boss == 0 and not r.inside_tunnel() and not r.sky.active:
		gorila.pista(self,g)
	elif boss == 1 and not r.inside_tunnel() and not r.sky.active:
		fornalha.pista(self,g)
	# Em rotas mistas, a parede mecânica termina debaixo da coluna do lado
	# industrial. A galeria comum é a mesma antes e depois da troca de fundo.
	var misto := false
	var cor := Color(TONS[id])
	for q in r.tunnels:
		var a: float = r.ANCHOR + q.entry - r.world_px
		var b: float = a + q.length
		var l := maxf(a,v.position.x)
		var u := minf(b,v.end.x)
		if u>l:
			misto = piso.misto(f,q.number)
			if misto:
				piso.maquinas(self,c,v,r.FLOOR,r.world_px,t,cor)
				c.draw_rect(Rect2(l,v.position.y,u-l,v.size.y),Color("130f20"))
				g.scenery.paint_tunnel(c,r,t,l,u)
			else:
				var recuo := minf(v.position.x-a,b-v.end.x)
				cor = cor.lerp(OURO,smoothstep(-230.,120.,recuo))
				piso.galeria(g,a,q.length,l,u)
				movimento.subsolo(self,c,a,q.length,l,u,t)
	if not misto: piso.maquinas(self,c,v,r.FLOOR,r.world_px,t,cor)
	return true

func resgate(g) -> void:
	var r = g.runner
	var f = r.fabrica
	if f.trilho_x < 0. or f.ave_gaiola.is_empty() or r.inside_tunnel() or r.sky.active: return
	var c = g.paint_target
	var esperando: bool = f.acao == T.Evento.GAIOLA
	var t: float = r.elapsed
	var idade: float = -1. if esperando or not f.acerto else t-f.golpe
	var p: Vector2 = Vector2(f.trilho_x-r.world_px,f.centro_y)
	if p.x < g.scenery.view_left-152. and (idade < 0. or idade >= gaiola.FIM): return
	# O guindaste traz a gaiola da borda. O deslocamento acaba antes do salto.
	var entrada := clampf(1.-(t-f.entrada_gaiola)/.63,0.,1.)
	p.x += maxf(0.,g.scenery.view_right+110.-(f.trilho_x-f.inicio))*entrada*entrada
	p.y -= entrada*entrada*54.
	var fase: float = f.total*1.93+f.tunel*.6
	var trava = f.trava
	var tipo: int = Tipo.COMUM if trava.alternativa else trava.tipo
	var gancho := gaiola.desenhar(self,c,p,166.,t,fase,g.scenery.view_top,false,idade,r.world_px-f.mundo_no_toque,false,0.,f.ave_gaiola,tipo,trava.livre())
	if not esperando:
		var apos: float = t-f.golpe
		if tipo==Tipo.ELETRICA and not f.acerto and trava.adiantado and apos<.22:
			var origem := gaiola.pose(p,166.,t,fase,-1.,false)*gaiola.FECHO
			faisca(c,origem,f.ponto,t,Color("ff6689"),15.,1.15)
			gaiola.halo(c,f.ponto,59.,Color("ff4166"),.85*(1.-apos/.22))
		if idade>=0. and idade<.48 and trava.pago>0:
			var fecho := gaiola.pose(p,166.,t,fase,idade,false)*gaiola.FECHO
			almas(g,fecho,trava.origens,idade)
		return
	if trava.tipo!=Tipo.COMUM:
		sinal(g,gancho,trava,t)
		return
	var dica := gancho-Vector2(0,28.+sin(7.*t)*3.)
	for i in 2:
		var v := dica-Vector2(0,i*15.)
		var pts := PackedVector2Array([v+Vector2(-14,8),v+Vector2(0,-1),v+Vector2(14,8)])
		c.draw_polyline(pts,ESCURO,9.,true)
		c.draw_polyline(pts,OURO,4.5,true)

# Dois rastros seguem as posições reais dos membros que abriram a trava.
func almas(g, alvo: Vector2, origens: Array[Vector2], idade: float) -> void:
	var c = g.paint_target
	for i in origens.size():
		var u := clampf((idade-i*.033)/.39,0.,1.)
		var op := 1.-smoothstep(.77,1.,u)
		if op<=0.: continue
		var o := origens[i]
		var v := Vector2(45.-90.*i,-105.-i*59.)
		var caminho := PackedVector2Array()
		for j in 9:
			var k := maxf(0.,u-(8.-j)*.029)
			caminho.append(o.lerp(alvo,k)+v*sin(PI*k))
		var p := caminho[-1]
		if u>.01:
			c.draw_polyline(caminho,Color(MENTA,.36*op),7.,true)
			c.draw_polyline(caminho,Color("fff8ca",.93*op),1.6,true)
		gaiola.halo(c,p,41.,MENTA,.95*op)
		g.animated_soul(p,43.-19.*u,idade+i*.53,Color(Color.WHITE,op))

func sinal(g, gancho: Vector2, trava, t: float) -> void:
	var c = g.paint_target
	var cor := OURO
	var texto := "−2 ZUMBIS"
	var eletrica: bool = trava.tipo==Tipo.ELETRICA
	if trava.alternativa:
		cor=MENTA
		texto="SEM CUSTO"
	elif eletrica:
		cor = MENTA if trava.livre() else Color("ff7694")
		texto = ("CERTO!" if trava.salto_valido else "SALTE!") if trava.livre() else "ESPERE"
		if trava.adiantado:
			texto="CEDO!"
			cor=Color("ffac68")
		elif trava.encerrado_em>=0. and not trava.salto_valido: texto="TARDE!"
	var p := gancho-Vector2(0,37.+1.8*sin(t*6.))
	var largura := 94. if eletrica else 114.
	g.home_menu.slab(g,Rect2(p.x-largura*.5,p.y-14.,largura,30.),Color("211327"),cor,7.,2.)
	g.home_menu.label(g,texto,p+Vector2(0.,7.),18,cor,true,largura-13.)
	if eletrica:
		var resto: float = clampf((trava.segundos-trava.antes)/.94,0.,1.)
		if trava.livre():
			resto=1. if trava.salto_valido else clampf((trava.segundos-trava.fim)/(trava.antes-trava.fim),0.,1.)
		for j in 5:
			var z := p+Vector2((j-2)*14.,21.)
			c.draw_line(z-Vector2(6,0),z+Vector2(6,0),ESCURO,7.)
			c.draw_line(z-Vector2(5,0),z+Vector2(5,0),cor if resto>j*.2 else Color("563451"),3.)
	else:
		var seta := p+Vector2(0,22.)
		var pts := PackedVector2Array([seta+Vector2(-8,4),seta+Vector2(0,-1),seta+Vector2(8,4)])
		c.draw_polyline(pts,ESCURO,6.,true)
		c.draw_polyline(pts,cor,3.,true)

func ataque(g) -> void:
	var r = g.runner
	var f = r.fabrica
	if r.inside_tunnel() or r.sky.active:return
	if f.acao==T.Evento.TONEL:gorila.cargas.vindo(self,g)
	if f.fase==2:fornalha.ataque(self,g)

func painel(g) -> void:
	var r = g.runner
	var f = r.fabrica
	var c = g.paint_target
	var ui = g.home_menu
	var y: float = g.full_rect().end.y-9.
	var numero: int = f.fase
	var tom := Color(TONS[f.fundo])
	var texto: String = f.aviso if r.elapsed < f.ate and f.acao == 0 else f.dica()
	if r.sky.active and f.rele.estado != f.rele.Estado.INATIVO:
		texto = energia.dica(r)
	elif r.sky.pending and f.em_missao_aerea():
		texto = "Caia no trampolim para decolar!"
	var chamada: bool = f.acao != 0 or r.sky.pending or r.sky.active
	var tinta := (MENTA if f.acao == T.Evento.ARCO else OURO) if chamada else Color("fff3da")
	if f.fase==2 and f.acao:tinta=f.reator.CORES[f.reator.poder] if f.reator.agir() else Color("fff3da")
	if f.acao==T.Evento.TONEL: tinta=f.duelo.cor() if f.duelo.agir() else Color("fff3da")
	if f.acao==T.Evento.GAIOLA:
		if f.trava.tipo==Tipo.ELETRICA: tinta=MENTA if f.trava.livre() and not f.trava.adiantado else Color("ff849d")
		elif f.trava.alternativa: tinta=MENTA
	g.panel(Rect2(233,y-61,814,59),Color("130e20f2"),tom,10,2,false)
	c.draw_line(Vector2(523,y-51),Vector2(523,y-12),Color(tom,.52),1.5)
	ui.label(g,"FASE %d    /    TÚNEL %02d" % [numero+1, f.tunel+1],Vector2(256,y-37),16,tom,false,245)
	ui.label(g,LIVRO.NOMES[f.fundo],Vector2(256,y-14),21,Color("fff3da"),false,252)
	if f.chefe()==1 or (f.chefe()==0 and f.pontos[1]>=2):
		ui.label(g,texto,Vector2(681,y-23),23,tinta,true,296)
		fornalha.medidor(self,g,y)
		return
	ui.label(g,texto,Vector2(729,y-23),24,tinta,true,375)
	for i in 3:
		var p := Vector2(953+i*30,y-31)
		var feito: bool = i < f.pontos[numero]
		c.draw_circle(p,10,COBRE if feito else Color("55405b"))
		c.draw_circle(p,8,MENTA if feito else FUNDO)
		if feito:
			luz(c,p,19,MENTA,.56)
			c.draw_polyline(PackedVector2Array([p+Vector2(-4,0),p+Vector2(-1,3),p+Vector2(4,-3)]),ESCURO,2.4,true)

func filme(g) -> void:
	var c = g.paint_target
	var f = g.runner.fabrica
	var v: Rect2 = g.full_rect()
	var t: float = f.tempo
	var qual: int = f.cena
	var dur: float = T.TEMPOS[qual]
	if qual in [T.Tomada.CHAMINES,T.Tomada.MACACO]:
		encontro.filme(self,g,c,v,t,dur,qual==T.Tomada.CHAMINES)
		return
	if qual in [T.Tomada.REATOR,T.Tomada.VALE]:
		desfecho.filme(self,g,c,v,t,dur,qual==T.Tomada.VALE)
		return
	var id:int=f.fundo
	var cor:=Color(TONS[id])
	var h:=maxf(v.size.y+14.,v.size.x*.505)+minf(t,6.)*6.
	c.draw_rect(v,FUNDO)
	foto(c,"trecho%d"%id,Vector2(640,360),h,Color("a598be"))
	particulas(c,v,id,t,0.)
	var local:String="ZONA INDUSTRIAL   /   "+LIVRO.NOMES[id].to_upper()
	if qual == T.Tomada.ENTRADA: local = "CAPÍTULO 3   /   O SEGUNDO TURNO"
	var quem := "LIA"
	var fala := ""
	match qual:
		T.Tomada.ENTRADA:
			fala = "Pai, elas estão presas! Cada gaiola tem uma trava diferente."
			var foco := smoothstep(2.85,5.95,t)
			var aproxima := smoothstep(0.,6.85,t)
			for lado in [-1,1,0]:
				var centro: bool = lado==0
				var pos := Vector2(640.+lado*(293.+aproxima*59.),(285.+foco*32.) if centro else 365.+lado*16.)
				var tam := (264.+aproxima*74.) if centro else (205.+aproxima*23.)
				gaiola.desenhar(self,c,pos,tam,t,1.72+lado*1.16,v.position.y,true,-1.,0.,lado>0,foco if centro else 0.,f.bando[2 if centro else (0 if lado<0 else 1)],Tipo.ELETRICA if centro else (Tipo.COMUM if lado<0 else Tipo.REFORCADA),centro and t>=5.67)
			if t>=3.55:
				quem = "VIGIA"
				fala = "A caveira pode custar dois zumbis. No raio, saltem no verde!"
		T.Tomada.ASAS:
			fala = "Ferrugem! Você voltou… e trouxe a turma toda!"
			for i in 2:
				var lado := -1. if i==0 else 1.
				var chegada := smoothstep(.0,1.46+i*.2,t)
				var x := lerpf(640.+lado*815.,640.+lado*315.,chegada)+sin(t*2.1+i)*31.
				var y := 259.+sin(t*3.2+i*4.)*27.+i*8.
				ave(c,Vector2(x,y),175.,t+i*.38,i==1,Color.WHITE,f.bando[i])
			ave(c,Vector2(627.+sin(t*1.24)*74.,368.+sin(t*2.4)*29.),301.,t)
			if t>=2.8:
				quem = "VIGIA"
				fala = "Pousem na mola! Lá em cima, encostem nos dois relés!"
	var ui = g.home_menu
	c.draw_rect(Rect2(v.position.x,v.position.y,v.size.x,75.-v.position.y),FUNDO)
	c.draw_rect(Rect2(v.position.x,581,v.size.x,v.end.y-581),FUNDO)
	c.draw_line(Vector2(v.position.x,581),Vector2(v.end.x,581),cor,2)
	ui.label(g,local,Vector2(53,49),24,cor,false,901)
	ui.label(g,"TOQUE PARA PULAR A CENA",Vector2(1115,47),16,Color("cebfdb"),true,236)
	ui.label(g,quem,Vector2(640,618),23,cor,true,560)
	ui.label(g,fala,Vector2(640,667),31,Color("fff1d9"),true,1175)
	c.draw_rect(Rect2(200,694,880,3),Color("413752"))
	c.draw_rect(Rect2(200,694,880*minf(1.,t/dur),3),cor)
	c.draw_rect(v,Color(FUNDO,1.-smoothstep(0.,.24,minf(t,dur-t))))

func pausa(g, linhas: Array) -> void:
	var f = g.runner.fabrica
	for i in 3:
		var r: Rect2 = linhas[i]
		var cor := MENTA if f.pontos[i] == 3 else OURO if i == f.fase else Color("b19ab9")
		g.views.card(g,r,f.pontos[i] == 3)
		engrenagem(g.paint_target,r.position+Vector2(48,r.size.y*.5),26,.18,cor)
		g.home_menu.label(g,LIVRO.TITULOS[i],r.position+Vector2(94,32),24,cor,false,r.size.x-210.)
		g.home_menu.label(g,"%d / 3"%f.pontos[i],Vector2(r.end.x-69,r.position.y+32),22,cor)
		var detalhe: String = f.dica() if i == f.fase else LIVRO.MISSOES[i]
		g.home_menu.label(g,detalhe,r.position+Vector2(94,61),20,Color("fff4d8"),false,r.size.x-129.)
		g.progress_bar(Rect2(r.position+Vector2(94,r.size.y-24),Vector2(r.size.x-140,9)),f.pontos[i]/3.,cor)

