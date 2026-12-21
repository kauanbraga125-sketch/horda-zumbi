extends RefCounted
## A abertura e o aviso usam os mesmos desenhos no duelo e na demonstração do Vigia.
const D := preload("duelo.gd")
const FOGO := D.Carga.FOGO
const PLASMA := D.Carga.PLASMA
const IMA := D.Carga.IMA
const PECAS := [Rect2(21,5,217,228),Rect2(261,1,247,251),Rect2(527,12,227,226),
	Rect2(1,259,253,251),Rect2(257,258,253,248),Rect2(513,257,254,254)]
const LUZ := Color("fff7cd")
const ESCURO := Color("1d092b")

func sprite(a,c,id:int,p:Vector2,h:float,ang:=0.,tom:=Color.WHITE) -> void:
	if h<.8 or tom.a<=.004: return
	a.foto(c,"cargas",p,h,tom,ang,false,PECAS[id])

func fogo(a,c,p:Vector2,t:float,dir:float,escala:float) -> void:
	# Pequenos jatos com velocidades e tempos de vida diferentes.
	for j in 11:
		var u := fposmod(t*(2.1+.18*(j%4))+j*.382,1.)
		var v := Vector2(dir*(23.+u*(51.+(j%3)*16.)),sin(j*1.73+u*5.)*(12.+10.*u)-20.*u*u)
		var q := p+v*escala
		a.piso.nuvem(c,q,Vector2(63.,32.)*(1.-u)*escala,Color("ff400e",.85*(1.-u)))
		c.draw_line(q,q+Vector2(dir*13.,-4.)*escala,Color("ffb32c",1.-u),maxf(1.,4.6*escala*(1.-u)),true)
		c.draw_circle(q,2.3*escala*(1.-u),LUZ)

func caixa(a,c,id:int,p:Vector2,h:float,t:float,ang:=0.,pulso:=0.) -> void:
	var cor: Color = D.COR[id]
	a.piso.nuvem(c,p,Vector2.ONE*h*(2.13+.2*sin(t*9.)),Color(cor,.52+.27*pulso))
	sprite(a,c,id,p,h,ang)
	a.piso.nuvem(c,p,Vector2.ONE*h*.87,Color(cor,.17+.11*sin(t*13.)))
	if pulso>0.:
		for j in 2:
			var angulo := t*5.7+PI*j
			c.draw_arc(p,h*.75,angulo,angulo+1.18,12,Color(cor,pulso),2.4,true)
			c.draw_circle(p+Vector2.from_angle(angulo)*h*.75,2.75,Color(LUZ,pulso))

func sinal(c,p:Vector2,id:int,t:float,ligado:bool) -> void:
	var cor: Color = D.COR[id] if not ligado else Color.WHITE
	for j in 2:
		var dir := Vector2.UP if id==FOGO else Vector2.DOWN if id==PLASMA else Vector2.RIGHT*(1.-2.*j)
		var q := p+dir*(63.+13.*j+3.*sin(8.*t)) if id!=IMA else p-dir*(17.-5.*sin(t*8.))
		var w := 15. if id!=IMA else 10.
		var pts := PackedVector2Array([q-dir*5.-dir.orthogonal()*w,q+dir*5.,q-dir*5.+dir.orthogonal()*w])
		c.draw_polyline(pts,ESCURO,9.,true)
		c.draw_polyline(pts,cor,4.3,true)

func campo(a,c,id:int,p:Vector2,t:float,u:float,quique:float,agir:bool,abertura:float,forte:=false) -> void:
	var cor: Color = D.COR[id]
	var pulso := .85 if agir else .16
	if forte:
		for j in 3:
			var ang:=j*TAU/3.+t*6.
			var q:=p+Vector2.from_angle(ang)*57.
			a.gorila.raio(a,c,p,q,t+j,cor,.55)
			a.gorila.peca(a,c,a.gorila.RODA,q,23.,-t*9.)
		sprite(a,c,5,p,121.+sin(t*9.)*7.,t*3.,Color(cor,.66))
	if id==FOGO:
		fogo(a,c,p,t,1.,u)
		caixa(a,c,id,p,64.+u*8.,t,-.2*(1.-u)+.12*sin(t*14.)*quique,pulso)
		if quique>0.: a.gorila.fagulhas(c,p+Vector2(0,28.),quique*1.6,cor,60.,12)
	elif id==PLASMA:
		for j in 2:
			var q := p+Vector2(84.+j*37.,sin(t*8.+j*PI)*17.)
			a.gorila.raio(a,c,p,q,t+.25*j,cor,.7,.66)
		sprite(a,c,5,p,107.,-t*3.1,Color.WHITE)
		caixa(a,c,id,p,77.,t,.1*sin(13.*t),pulso)
	else:
		# Duas travas em alturas diferentes deixam um vão real entre si.
		if abertura>.2:
			var raio := minf(63.,abertura*80.)
			a.piso.nuvem(c,p,Vector2(101,129)*abertura,Color(cor,.29))
			for lado in [-1,1]:
				var q := p+Vector2(0,lado*raio)
				c.draw_line(q-Vector2(30,0),q+Vector2(30,0),Color(cor,.79*abertura),2.,true)
				for j in 6:
					var v:=Vector2(28.*sin(t*6.+j),lado*raio*(.51+.43*cos(6.*t+j)))
					c.draw_circle(p+v,1.6,Color(cor,abertura))
		for lado in [-1,1]:
			var q := p+Vector2(0,lado*116.*abertura)
			if lado==1 and abertura<.025: continue
			a.gorila.raio(a,c,q,q+Vector2(50.+15.*sin(7.*t),lado*4.),t,cor,.58,abertura*.81)
			caixa(a,c,id,q,66.-7.*abertura,t,lado*.23*sin(PI*abertura),pulso)
	if u>.22 and (id!=IMA or abertura>.84): sinal(c,p,id,t,agir)

func vindo(a,g) -> void:
	var r=g.runner
	var c=g.paint_target
	var f=r.fabrica
	var d=f.duelo
	if d.estado!=D.Etapa.VINDO: return
	var k: float = d.fracao(r)
	var t: float = r.elapsed
	var queda: float = d.queda(r)
	var u := clampf((k-D.SAIDA)/(queda-D.SAIDA),0.,1.)
	var quique := clampf((k-queda)/(1.-queda),0.,1.)
	var p: Vector2 = d.trajetoria(r)
	var abertura := smoothstep(.12,.81,u)
	if u<.52: a.gorila.raio(a,c,d.lancamento,p,t,d.cor(),.78,1.-smoothstep(.0,.52,u))
	var chao := Vector2(p.x,r.ground_y(f.alvo-r.world_px))
	a.piso.nuvem(c,chao,Vector2(102,21),Color("09061b",.73*smoothstep(.42,1.,u)))
	if d.tipo==PLASMA:
		a.piso.nuvem(c,chao,Vector2(147,24),Color("ce87ff",.82*u))
	campo(a,c,d.tipo,p,t,u,quique,d.agir(),abertura,d.em_chamas)

func detonar(a,c,id:int,p:Vector2,dt:float,l:float) -> void:
	if dt<0. or dt>1.15:return
	var cor: Color = D.COR[id]
	var k := smoothstep(.0,.42,dt)
	var op := 1.-smoothstep(.09,.57,dt)
	var q := p+Vector2(0.,-dt*l*.18)
	if id==FOGO:
		for j in 3:
			var u := clampf((dt-.059*j)/.9,0.,1.)
			var f := q+Vector2((j-1)*.37*u,-u*(.29+.1*j))*l
			sprite(a,c,4,f,l*(.32+u*.58),.55*j+u*.48,Color("c5a7de",.63*sin(PI*u)))
		sprite(a,c,3,q,l*(.36+.64*(1.-pow(1.-k,3.))),-.04+k*.17,Color(Color.WHITE,op))
	elif id==PLASMA:
		sprite(a,c,5,q,l*(.31+.75*k),dt*3.,Color(Color.WHITE,op))
		sprite(a,c,5,q,l*(.14+.44*k),-dt*5.,Color("ffaaff",op))
		for j in 6:
			var v := Vector2.from_angle(j*TAU/6.+k)*l*.43
			a.gorila.raio(a,c,q,q+v,dt+j,cor,.78,op)
	else:
		for lado in [-1,1]:
			for i in 3:
				var u := clampf((dt-i*.06)/.53,0.,1.)
				var w := l*.53*u
				var points := PackedVector2Array()
				for j in 29:
					var ang := j*PI/28.
					points.append(p+Vector2(cos(ang)*w,lado*(.26*sin(ang)*w+w*.54)))
				c.draw_polyline(points,Color(cor,sin(PI*u)),4.3-3.*u,true)
		for j in 11:
			var alvo := q+Vector2.from_angle(j*2.399+dt*.6)*l*.41*k
			c.draw_line(q.lerp(alvo,.74),alvo,Color(LUZ,op),2.3,true)
	a.piso.nuvem(c,q,Vector2(l*1.7,l*1.2),Color(cor,.57*op))
	a.piso.nuvem(c,q,Vector2(l*1.6,l*.36),Color("fffacd",op*.62))
	a.gorila.fagulhas(c,q,dt/.76,cor,l*.65,21)

func devolver(a,g) -> void:
	var r=g.runner
	var c=g.paint_target
	var d=r.fabrica.duelo
	var t:float=r.elapsed
	var dt:float=t-d.pegou
	var cor:Color=d.cor()
	if d.estado==D.Etapa.ESQUIVA:
		var u:float=d.idade(r)
		if u<.26:
			var centro:Vector2=d.toque-Vector2(650.,0.)*u
			var h:=60.*(1.-smoothstep(.0,.26,u))
			if d.tipo==IMA:
				for lado in [-1,1]: caixa(a,c,IMA,centro+Vector2(0,lado*116.),h,t,lado*u)
			else: caixa(a,c,d.tipo,centro,h,t,u*4.)
			a.gorila.fagulhas(c,d.toque,u/.28,cor,90.,11)
		return
	if d.estado==D.Etapa.ERRO:
		var idade:float=d.idade(r)
		if idade>1.15:return
		var centro:Vector2=d.toque-Vector2(86.,0)*idade
		detonar(a,c,d.tipo,centro,idade,162.)
		if idade<.29:
			a.gorila.raio(a,c,centro,Vector2(centro.x-51.,r.FLOOR-87.),t,cor,1.,1.-idade/.29)
		return
	if d.estado not in [D.Etapa.PEGAR,D.Etapa.DEVOLVER]: return
	if d.estado==D.Etapa.PEGAR:
		var p:Vector2=d.mao(r,dt)
		var esticar := smoothstep(.04,.12,dt)*(1.-smoothstep(.21,.26,dt))+smoothstep(.385,.46,dt)
		var mao:Vector2=d.corpo(r)+Vector2(29.+25.*esticar,-41.)
		var carga:=smoothstep(.02,.28,dt)
		var giro:=.25*sin(13.*dt)*(1.-smoothstep(.32,.44,dt))
		a.gorila.fagulhas(c,d.origem,dt/.48,cor,92.,13)
		a.gorila.raio(a,c,mao,p+Vector2(-25.,5.).rotated(giro),t,cor,.69,1.)
		if d.tipo==IMA and dt<.16:
			for lado in [-1,1]:
				caixa(a,c,IMA,p+Vector2(0,lado*116.*(1.-smoothstep(.0,.16,dt))),58.,t,lado*giro,carga)
		else:
			caixa(a,c,d.tipo,p,63.,t,giro,carga)
		for i in [-1,1]:
			var contato := p+Vector2(-29.,i*16.).rotated(giro)
			a.piso.nuvem(c,contato,Vector2.ONE*27.,Color(cor,.86*carga))
			c.draw_circle(contato,2.+carga,LUZ)
		if dt>.31: a.gorila.fagulhas(c,mao,(dt-.31)/.28,cor,65.,11)
		return
	var p:Vector2=d.arco(r,dt)
	for j in 9:
		var u:=maxf(D.SOLTAR,dt-.022*(9-j))
		var q:Vector2=d.arco(r,u)
		var fim:Vector2=d.arco(r,u+.022)
		c.draw_line(q,fim,Color(cor,.078*j),j*1.91+.5,true)
		c.draw_line(q,fim,Color(LUZ,.105*j),j*.48+.4,true)
		if j%2==0:c.draw_circle(q+Vector2(0,9.*sin(37.*u)),1.9,LUZ)
	var giro:float=(dt-D.SOLTAR)*11.
	if d.tipo==FOGO:
		fogo(a,c,p,t,-1.,1.28)
	elif d.tipo==PLASMA:
		sprite(a,c,5,p,118.,-giro)
		a.gorila.raio(a,c,p,d.arco(r,maxf(dt-.19,D.SOLTAR)),t,cor,.76)
	else:
		for sentido in [-1,1]:
			var q:Vector2=p+Vector2(56.,0.).rotated(giro*2.)*sentido
			a.gorila.raio(a,c,p,q,t,cor,.67)
			a.gorila.peca(a,c,a.gorila.RODA,q,21.,-giro*2.)
	caixa(a,c,d.tipo,p,63.,t,giro,1.)
