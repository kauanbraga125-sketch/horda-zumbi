extends "res://scripts/industria/companhia.gd"
## Quatro planos de circulação sobre a arte da fábrica. Cada coordenada
## horizontal deriva da viagem completa, inclusive durante trocas de túnel.
const ALTOS := [375.,352.,364.,382.,350.,378.,363.]
const ASAS := [89.,65.,70.,54.,97.,54.,63.,98.,58.,70.,107.,85.,68.,88.]
const BAIXO := [91.,74.,91.,101.,79.,83.,77.]
const ALTO := [58.,51.,51.,62.,63.,65.,71.]
const PARALAXE := [.172,.214,.208,.139,.192,.223,.183]
const ACENTOS := [Color("ffb550"),Color("5cedba"),Color("ed87ea"),Color("77caff"),Color("c0fa68"),Color("ff6741"),Color("66dfff")]

static func ciclos(v:Rect2,deslocamento:float,passo:float,folga:float) -> Vector2i:
	return Vector2i(ceili((v.position.x+deslocamento-folga)/passo),floori((v.end.x+deslocamento+folga)/passo)+1)

static func ancora(x:float,w:float,inv:bool,px:float,py:float) -> Vector2:
	return Vector2(x+(1254.-px if inv else px)*w/1254.,-47.+py*w/1254.)

func azulejo(a,c,v:Rect2,id:int,x:float,w:float,inv:bool,t:float) -> void:
	# Os focos acompanham os pontos de fuga, inclusive na cópia espelhada.
	var sinal := -1. if inv else 1.
	var cor:Color = ACENTOS[id]
	var k := .5+.5*sin(t*4.)
	match id:
		0:
			for j in 2:
				var p := ancora(x,w,inv,184.+833.*j,198.+j*122.)
				var q := p+Vector2(279.*cos(t*.75+j*PI)*sinal,231.)
				facho(c,p,q,70.,MEL,.21)
				brilho(a,c,p,88.,MEL,.38+k*.23)
			for j in 3:
				var q := ancora(x,w,inv,[89.,723.,1124.][j],356.)
				brilho(a,c,q,114.,MEL,.33+.19*sin(t*6.+j))
		1:
			var p := ancora(x,w,inv,630.,130.)
			for j in 5:
				var q := p+Vector2(140.*(j-2)+89.*sin(t*.61+j*.4),398.)
				facho(c,p,q,48.+j*4.,VERDE,.125)
			brilho(a,c,p,282.,VERDE,.34+.17*k)
		2:
			for j in 3:
				var p := ancora(x,w,inv,[308.,612.,1080.][j],391.)
				var u := fposmod(t*.94+j*.39,1.)
				if u>.76: continue
				brilho(a,c,p,102.,UVA,(.42+.22*sin(t*19.))*(1.-u))
				a.gorila.fagulhas(c,p,u/.76,cor,49.,10)
				if u<.27: a.faisca(c,p-Vector2(9*sinal,24.),p,t,cor,3.,.82)
		3:
			for j in 3:
				var p := ancora(x,w,inv,[205.,574.,1049.][j],[109.,230.,132.][j])
				vapor(a,c,p,t*.46+j,135.,Color("cc5bc8"),.22)
				brilho(a,c,p+Vector2(0,11.),47.,FOGO,.35+.29*cos(t*4.+j*1.8))
			var u := fposmod(t,7.3)
			if u<.32:
				var p := ancora(x,w,inv,763.,69.)
				a.faisca(c,p,p+Vector2(-189.*sinal,224.),t,GELO,28.,1.15)
		4:
			for j in 3:
				var p := ancora(x,w,inv,[104.,675.,1192.][j],373.)
				bolhas(c,p,t*.74+j,135.,VERDE,.74)
				brilho(a,c,p-Vector2(0,68.),163.,VERDE,.18+.11*cos(t*3.+j))
			if sin(t*3.)>.22:
				a.faisca(c,ancora(x,w,inv,871.,132.),ancora(x,w,inv,1124.,132.),t,UVA,22.,.76)
		5:
			for j in 3:
				var p := ancora(x,w,inv,[301.,629.,932.][j],511.)
				if p.x<v.position.x-160. or p.x>v.end.x+160.: continue
				var inicio := p+Vector2([-17.*sinal,0.,28.*sinal][j],[-102.,-182.,-100.][j])
				brilho(a,c,p,184.,FOGO,.5+k*.29)
				for n in 7:
					var u := fposmod(t*1.4+n*.41,1.)
					var q := inicio.lerp(p,u*u)+Vector2(6.*sin(n*7.+t*3.),0)
					c.draw_line(q,q+Vector2(0,11.+u*16.),Color(MEL,.65*sin(PI*u)),1.5+n%3,true)
				a.gorila.fagulhas(c,p,fposmod(t*1.89+j*.39,1.),MEL,52.,15)
		6:
			var p := ancora(x,w,inv,628.,260.)
			for j in 5:
				var ang := t*1.3+j*TAU/5.
				var q := p+Vector2.from_angle(ang)*142.
				c.draw_arc(p,142.,ang-.39,ang,22,Color(GELO,.59),2.4,true)
				brilho(a,c,q,68.,GELO,.61)
				if sin(ang*2.+t*6.)>.83: a.faisca(c,q,p,t,GELO,14.,.81)

func ceu(a,c,v:Rect2,id:int,t:float,d:float,discreto:bool) -> void:
	# Um bando longe e as duas atrações do setor a velocidades independentes.
	if id in [0,1,3]: a.passaros(c,v,d,t,id)
	else:
		var dist := d*.07+t*39.
		var faixa := ciclos(v,dist,473.,247.)
		for i in range(faixa.x,faixa.y):
			for j in 4:
				var p := Vector2(473.*i-dist+j*49.,215.+27.*sin(t*1.32+j*.84+i))
				var n := sin(t*23.+j*1.2)*7.
				c.draw_line(p-Vector2(n,4.),p+Vector2(n,-4.),Color("201832db"),2.,true)
				c.draw_circle(p,3.7,Color("211833"))
				c.draw_circle(p,1.8,Color(ACENTOS[id],.72+.23*sin(t*11.+j)))
	var off:float = d*.112+t*[59.,53.,79.,74.,66.,67.,82.][id]-368.-id*43.
	var faixa := ciclos(v,off,473.,238.)
	for j in range(faixa.x,faixa.y):
		var pai := 2*id+posmod(j,2)
		var idade := t+j*1.71
		var x := 473.*j-off+sin(idade*1.18)*21.
		var y := 257.+posmod(j,2)*20.+sin(idade*1.57+j)*15.+sin(idade*.55)*9.
		if pai in [Ator.DISCO,Ator.PIRATA]: y -= 14.
		voar(a,c,pai,Vector2(x,y),ASAS[pai],idade,Color("c7b7dbb3") if discreto else Color("f5e5fff5"))

func correr(g,c,v:Rect2,pe:Vector2,h:float,t:float,tom:Color,esq:bool,tipo:int) -> void:
	if pe.x<v.position.x-h or pe.x>v.end.x+h: return
	if posmod(tipo,3)==2:
		g.art.police_sprite.paint(c,{"age":t,"vx":-130. if esq else 130.},pe,h*1.05,tom)
	elif posmod(tipo,3)==0:
		g.art.civil.paint(c,{"state":"normal","civil_clip":"corrida","civil_time":t,"civil_flip":esq},pe,h,tom)
	else:
		g.art.woman.paint(c,{"woman_clip":"run","woman_time":t,"woman_reverse":esq},pe,h,tom)

func passarela(a,g,c,v:Rect2,id:int,t:float,d:float,discreto:bool) -> void:
	var y:float = ALTOS[id]
	if v.end.y<y-128.: return
	var off := d*.285
	var passo := 183.
	var faixa := ciclos(v,off,passo,passo+5.)
	var tex:Texture2D = a.textura("maquinas")
	var cor:Color = ACENTOS[id]
	for j in range(faixa.x,faixa.y):
		var x := j*passo-off
		var no := Vector2(x,y)
		for lado in [-1.,1.]:
			c.draw_line(no+Vector2(0,29.),no+Vector2(37.*lado,6.),Color("1b142bc9"),4.6,true)
		c.draw_texture_rect_region(tex,Rect2(x-4.,y+8.,8.,150.),a.piso.CHAMINE,Color("756081c6"))
		c.draw_line(no-Vector2(0,14.),no+Vector2(passo,-14.),Color("282139b8"),2.)
		c.draw_line(no-Vector2(0,14.),no,Color("241a2cb6"),3.)
		c.draw_texture_rect_region(tex,Rect2(x,y,passo+.5,9.),a.piso.VIGA,Color("9a7fa6df"))
		if posmod(j,4)==0:
			g.art.worker.paint(c,{"worker_time":t*1.12+j*.9},Vector2(x+32.,y),37.,Color("a793c7be"))
		var q := no-Vector2(0,16.)
		c.draw_circle(q,2.,Color(cor,.69))
		brilho(a,c,q,29.,cor,.38+.17*sin(j+t*4.))
	var vel:float = [97.,112.,98.,147.,131.,144.,159.][id]
	var trafego:float = off+vel*t-262.-id*79.
	faixa = ciclos(v,trafego,721.,523.)
	for j in range(faixa.x,faixa.y):
		var x := 721.*j-trafego
		if x>v.position.x-132. and x<v.end.x+153.:
			veiculo(a,c,17+2*id,Vector2(x,y),ALTO[id],t+j,vel*t,Color("998db2ab") if discreto else Color("cbc0e2dc"))
		for i in 3:
			var p := Vector2(x+294.+i*58.+7.*sin(t*2.1+i),y)
			correr(g,c,v,p,34.+3.*i,t*(.87+i*.082)+j+i*.25,Color("ab94c6ba"),true,j+i)

func vitrines(a,c,v:Rect2,id:int,t:float,d:float,discreto:bool) -> void:
	var off := d*.395-431.-id*191.
	var faixa := ciclos(v,off,422.,205.)
	var tex:Texture2D = a.textura("maquinas")
	for i in range(faixa.x,faixa.y):
		var item := 32+id*2+posmod(i,2)
		if item==Ator.VACA: continue # Já está no facho do disco.
		var x := i*422.-off
		var w:float = [44.,39.,35.,43.,43.,39.,48.,44.,39.,53.,36.,43.,53.,55.][item-32]
		var pe := Vector2(x,457.)
		if item in [Ator.ROSA,Ator.FLIPERAMA,Ator.PROJETOR,Ator.CAPSULA,Ator.ESPADA,Ator.MARTELO]:
			var base := x-19. if item==Ator.MARTELO else x
			c.draw_texture_rect_region(tex,Rect2(base-30.,459.,60.,69.),a.piso.CAIXA,Color("a980a1"))
			c.draw_texture_rect_region(tex,Rect2(base-48.,457.,96.,10.),a.piso.VIGA,Color("c7a3ba"))
		atracao(a,c,item,pe,w,t+i*1.98,ALTOS[id],Color("b2a4bfac") if discreto else Color("e4d2f0e7"))

func rua(a,g,c,v:Rect2,id:int,t:float,d:float,discreto:bool) -> void:
	if v.end.y<361.: return
	var cor:Color = ACENTOS[id]
	var fundo := d*.52
	var off := fundo-t*91.+id*37.
	var faixa := ciclos(v,off,462.,140.)
	for i in range(faixa.x,faixa.y):
		var x := 462.*i-off
		for j in 2:
			correr(g,c,v,Vector2(x+j*47.,506.),42.-j*3.,t*1.14+i+j*.37,Color("a28cbab6"),false,i+j)
	# Passagem recuada atrás das grades. As rodas tocam o limite da pista.
	var tex:Texture2D = a.textura("maquinas")
	for j in range(floori((v.position.x+fundo)/186.),ceili((v.end.x+fundo)/186.)):
		c.draw_texture_rect_region(tex,Rect2(j*186.-fundo,506.,186.7,20.),a.piso.VIGA,Color("715875e3"))
	a.piso.corrimao(a,c,v,d,t,cor)
	var vel:float = [143.,98.,181.,135.,111.,169.,103.][id]
	off = fundo+vel*t-634.-147.*id
	faixa = ciclos(v,off,828.,615.)
	for i in range(faixa.x,faixa.y):
		var x := 828.*i-off
		if x>=v.position.x-205. and x<=v.end.x+208.:
			veiculo(a,c,16+2*id,Vector2(x,525.),BAIXO[id],t+i,vel*t,Color("bda7c8bb") if discreto else Color("eddcfaef"))
		for j in 3:
			var pe := Vector2(x+301.+j*61.+sin(t*2.11+i+j)*13.,525.)
			var tom := Color("aa96bfbe") if discreto else Color("d5bce5e3")
			correr(g,c,v,pe,54.+posmod(j+i,3)*4.,t*(1.21-j*.087)+i+j*.24,tom,true,j+i+id)
	faixa = ciclos(v,fundo,543.,104.)
	for i in range(faixa.x,faixa.y):
		var p := Vector2(i*543.-fundo,525.)
		vapor(a,c,p,t*.74+i*.41,77.,cor.lerp(Color.WHITE,.5),.23)

func camadas(a,g,c,v:Rect2,id:int,t:float,d:float) -> void:
	if id<0 or id>=7: return
	var f = g.runner.fabrica
	var discreto:bool = f.chefe()>=0 or f.acao==f.Evento.GAIOLA
	ceu(a,c,v,id,t,d,discreto)
	passarela(a,g,c,v,id,t,d,discreto)
	vitrines(a,c,v,id,t,d,discreto)
	rua(a,g,c,v,id,t,d,discreto)
	a.energia.luminarias(a,c,v,id,t,d,ACENTOS[id])
	var off := d*.76+322.
	var faixa := ciclos(v,off,848.,110.)
	for i in range(faixa.x,faixa.y):
		var p := Vector2(848.*i-off,-28.)
		var ang := .18*sin(t*1.7+i*3.8)
		var q := p+Vector2(0,218.+14.*sin(i*2.87)).rotated(ang)
		cabo(c,p,q)
		ator(a,c,Ator.LAMPIAO,q,32.,Color("d3adabdb"),ang)
		brilho(a,c,q,86.,MEL,.34+.19*sin(t*5.+i))
	a.particulas(c,v,id,t,d)

func altitude(a,c,v:Rect2,metros:float,t:float,dx:float,op:float) -> void:
	if op<.02: return
	# Rajadas mais rápidas no primeiro plano e brasas ao longe.
	for i in 22:
		var perto := i%3==0
		var z := 1. if perto else .41
		var u := fposmod(97.+i*117.61-(dx*.47+t*166.)*z,v.size.x+175.)
		var h := fposmod(i*157.37+z*(metros*.62+t*39.),v.size.y+81.)
		var origem := v.position+Vector2(u-102.,h-38.)
		if perto:
			var len_x := 62.+19.*sin(t*2.+i)
			c.draw_line(origem,origem+Vector2(len_x,-3.),Color("ffdfed",op*.23),1.26,true)
		else:
			a.energia.estrela(c,origem,2.75,Color("ffda9e",op*(.31+.29*sin(i+t*3.))))
	for j in 2:
		var p := v.position+Vector2(v.size.x*(.79+.27*j)-dx*(.14+.11*j)-t*(41.+28.*j),v.size.y*(.31+.37*j)+(metros-585.-j*386.)*.085+17.*sin(t*1.73+j))
		if not v.grow(236.).has_point(p): continue
		voar(a,c,Ator.BALEIA+j,p,144.-19.*j,t+j,Color("dfcefe",.74*op))

func subsolo(a,c,x:float,w:float,l:float,u:float,t:float) -> void:
	if w<274.: return
	var ini := x+71.
	var fim := x+w-71.
	if u<=ini or l>=fim: return
	cabo(c,Vector2(maxf(l,ini),286.),Vector2(minf(u,fim),286.))
	# Elos presos ao teto e lanternas oscilando junto do cabo do guincho.
	for i in range(ceili((l-x-130.)/376.),floori((u-x-48.)/376.)+1):
		var fixo := Vector2(x+89.+376.*i,286.)
		if fixo.x<ini or fixo.x>fim: continue
		cabo(c,fixo-Vector2(0,95.),fixo)
		var ang := .21*sin(t*2.14+i*2.)
		var lume := fixo+Vector2(0,37.).rotated(ang)
		cabo(c,fixo,lume)
		ator(a,c,Ator.LAMPIAO,lume,18.,Color("fbd0b6da"),ang)
		brilho(a,c,lume,107.,MEL,.37+.15*sin(i+t*5.))
		vapor(a,c,lume,t*.68+i,42.,MEL,.19)
	for j in 2:
		var centro := x+w*.5+sin(t*.73+j*PI)*(w*.5-103.)*.76
		if centro<l-106. or centro>u+106.: continue
		var pe := Vector2(centro,348.+j*87.)
		var ponto := Vector2(centro,286.)
		for lado in [-1.,1.]:
			cabo(c,ponto,pe+Vector2(lado*36.,0))
		c.draw_texture_rect_region(a.textura("maquinas"),Rect2(centro-45.,pe.y,90.,8.),a.piso.VIGA,Color("bf9fa9"))
		a.engrenagem(c,ponto,7.,(centro-x)*.04,Color("ce8548"))
		veiculo(a,c,Ator.TEATRO+j,pe,59.,t+j,0.,Color("e5bad6cb"))

