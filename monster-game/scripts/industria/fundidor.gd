extends RefCounted
## Pivôs em pixels da folha original. O cotovelo é filho do ombro, a mão
## acompanha o antebraço e é também a origem dos efeitos de lançamento.
const R := preload("reator.gd")
const P := R.Golpe
const TRONCO := Rect2(107,2,546,464)
const PERNAS := Rect2(26,424,708,593)
const CRANIO := Rect2(748,36,401,451)
const BRACO := Rect2(1188,15,280,460)
const PUNHO := Rect2(753,500,312,484)
const GARRA := Rect2(1116,500,391,502)
const BOLAS := [Rect2(29,22,256,254),Rect2(323,0,294,288),Rect2(68,297,181,314),Rect2(327,319,289,276)]
const BRASA := Color("ff722c")
const NEVE := Color("fffadf")
const AZUL := Color("69ffff")
const ROSA := Color("ff324d")
const SOMBRA := Color("130e21")
const LARG := 343.
const ALT := 319.

func parte(a,c,rec:Rect2,pivo:Vector2,p:Vector2,s:Vector2,ang:float,tinta:Color) -> void:
	if tinta.a<.01:return
	var tex:Texture2D=a.textura("fundidor")
	c.draw_set_transform(p,ang,s)
	c.draw_texture_rect_region(tex,Rect2(rec.position-pivo,rec.size),rec,tinta)
	c.draw_set_transform(Vector2.ZERO)

func bola(a,c,id:int,p:Vector2,h:float,t:float,giro:=0.) -> void:
	if h<1.:return
	var cor:Color=R.CORES[id]
	var z:=h*(.58 if id==P.METEORO else 1.)
	a.piso.nuvem(c,p,Vector2.ONE*z*(1.91+.18*sin(t*13.)),Color(cor,.74))
	var centro:=p-Vector2(0,.286*h).rotated(giro) if id==P.METEORO else p
	a.foto(c,"magma",centro,h,Color.WHITE,giro,false,BOLAS[id])
	if id==P.RAIO:
		for i in 3:
			var ang:=t*5.+i*TAU/3.
			var v:=Vector2.from_angle(ang)*h*.48
			a.gorila.raio(a,c,p+v*.21,p+v,t+i,AZUL,.55)
	if id==P.ONDA:
		for lado in [-1,1]:
			var ang:float=giro+PI*lado*.5
			c.draw_arc(p,h*.56,ang,ang+2.,14,Color(cor,.8),2.,true)

func braco(a,c,ombro:Vector2,s:float,t:float,lado:float,id:int,arma:float,solta:float,dor:float,quebra:float,cor:Color) -> Vector2:
	var ativo:=lado<0. or id==P.ONDA or id==P.METEORO
	var puxar:=arma if ativo else arma*.2
	var agir:=solta if ativo else 0.
	var forca:=.5+.5*sin(t*3.2+lado)
	var ang:float=-lado*(.39+.1*forca+.29*puxar+.78*agir+.39*dor+quebra*2.7)
	var inclinar:float=[1.20,1.73,2.69,1.51][id]
	var ante:float=-lado*(-.19+.11*forca+2.1*puxar+inclinar*agir+.64*dor+quebra*5.)
	var ponto:=ombro+Vector2(lado*424.*quebra,quebra*(-300.+quebra*776.))*s
	var cotovelo:=ponto+Vector2(0.,263.*s).rotated(ang)
	var mao:=cotovelo+Vector2(0.,337.*s).rotated(ante)
	if c==null:return mao
	var escala:=Vector2(lado,1.)*s
	parte(a,c,BRACO,Vector2(1322,151),ponto,escala*.95,ang,cor)
	var aberta:=ativo and (puxar+agir>.12 or id==P.RAIO or id==P.METEORO)
	var rec:=GARRA if aberta else PUNHO
	parte(a,c,rec,Vector2(1310 if aberta else 917,555),cotovelo,escala*.91,ante,cor)
	var q:=cotovelo+Vector2(60.*lado,72.).rotated(ante)*s
	a.gorila.peca(a,c,a.gorila.RODA,q,s*112.,lado*t*(1.56+puxar*6.),cor)
	return mao

func corpo(a,c,pe:Vector2,h:float,t:float,id:int,k:float,furia:float,idade:float,fim:=false,tom:=Color.WHITE) -> Dictionary:
	var s:=h/1080.
	var dor:=sin(PI*clampf(idade/.56,0.,1.))
	var quebra:=clampf((idade-.25)/1.21,0.,1.) if fim else 0.
	var apagar:=1.-smoothstep(.43,.95,quebra)
	var arma:=smoothstep(0.,.16,k)*(1.-smoothstep(.16,R.SAIDA,k))
	var solta:=smoothstep(.16,R.SAIDA,k)*(1.-smoothstep(.34,.71,k))
	var vibrar:=sin(t*(3.6+furia*2.))
	var ang:=.019*vibrar-.126*solta+.086*arma+.19*dor-.39*quebra
	var eixo:=pe+Vector2(0.,-570.*(1.-.025*arma-.04*dor-.53*quebra*quebra))*s
	var esc:=Vector2.ONE*s
	var cor:=tom.lerp(Color(1.68,1.41,1.12),dor*.78)
	cor.a*=apagar
	var peito:=eixo+Vector2(0.,-134.+vibrar*6.).rotated(ang)*s
	var calor:=clampf(.12+.64*furia+.32*arma+.21*solta+.09*sin(t*6.),.0,1.)
	var luz:Color=R.CORES[id]
	var cabeca:=eixo+Vector2(-13.-26.*solta,-337.+vibrar*8.-9.*arma+11.*solta-248.*quebra).rotated(ang)*s
	var inclinacao:=ang-.12+.081*sin(t*2.7)-.11*solta+.22*dor-quebra*2.
	if c==null:
		var ombro:=eixo+Vector2(-207.,-248.).rotated(ang)*s
		return {"mao":braco(a,null,ombro,s,t,-1.,id,arma,solta,dor,quebra,cor)}
	a.piso.nuvem(c,pe,Vector2(923.,80.)*s,Color(SOMBRA,.91*apagar))
	for lado in [-1,1]:
		var bocal:=eixo+Vector2(126.*lado,-394.).rotated(ang)*s
		if h>195. and apagar>.3:
			a.encontro.fumaca(a,c,bocal,t+.27*lado,.27*lado,(182.+calor*160.)*s,Color("b985aa",.31+.23*calor))
			if calor>.38:a.gorila.fagulhas(c,bocal,fposmod(t*1.7+.23*lado,1.),BRASA,174.*s,8)
	parte(a,c,PERNAS,Vector2(380,1005),pe,Vector2(s,s*(1.-.53*quebra*quebra)),0.,cor)
	parte(a,c,TRONCO,Vector2(380,435),eixo,esc,ang,cor)
	a.piso.nuvem(c,peito,Vector2(628.,503.)*s,Color(BRASA,(.28+.5*calor)*apagar))
	for j in 6:
		var p:=peito+Vector2((j-2.5)*44.,.0).rotated(ang)*s
		a.piso.nuvem(c,p,Vector2(25.,173.)*s,Color("fff58b",(.2+calor*.67)*apagar))
	a.gorila.peca(a,c,a.gorila.RODA,eixo-Vector2(0.,10.*s),s*107.,t*(1.47+furia*1.1),cor)
	# A base da mandíbula cobre a boca do encaixe em toda a rotação.
	var cab:=esc*.576
	parte(a,c,CRANIO,Vector2(949,302),cabeca,cab,inclinacao,cor)
	for lado in [-1,1]:
		var olho:=cabeca+Vector2(41.*lado,-5.).rotated(inclinacao)*cab.x
		a.piso.nuvem(c,olho,Vector2(124.,94.)*cab,Color(AZUL.lerp(ROSA,furia),(.66+.33*arma)*apagar))
		c.draw_circle(olho,9.*cab.x,Color(NEVE,apagar))
		if calor>.62:
			c.draw_line(olho,olho+Vector2(lado*117.,-24.)*cab,Color(ROSA,(calor-.62)*apagar),3.1*s,true)
	if furia>.51 and apagar>.1:
		for lado in [-1.,1.]:
			var ponta:=eixo+Vector2(lado*171.,-193.).rotated(ang)*s
			var calor_extra:=clampf((furia-.51)*1.7,0.,1.)*apagar
			a.gorila.raio(a,c,ponta,peito+Vector2(lado*58.,108.)*s,t+lado,BRASA,s*1.93,calor_extra)
			a.piso.nuvem(c,ponta,Vector2.ONE*228.*s,Color(ROSA,calor_extra*.72))
	var mao:=Vector2.ZERO
	for lado in [1.,-1.]:
		var ombro:=eixo+Vector2(lado*207.,-248.).rotated(ang)*s
		var palma:=braco(a,c,ombro,s,t,lado,id,arma,solta,dor,quebra,cor)
		if lado<0.: mao=palma
		if k>0. and k<R.SAIDA and (lado<0. or id in [P.METEORO,P.ONDA]):
			var energia:=smoothstep(0.,.16,k)
			a.gorila.raio(a,c,peito,palma,t+lado,luz,.82,energia)
			bola(a,c,id,palma,energia*s*(264. if id==P.METEORO else 194.),t,t*3. if id!=P.METEORO else 0.)
	if idade>=0. and idade<1.7:
		a.gorila.cargas.detonar(a,c,0,peito,idade,h*(.74 if fim else .48))
		if fim:
			for lado in [-1.,1.]:
				var dt:=idade-(.29 if lado<0 else .49)
				a.gorila.cargas.detonar(a,c,0,pe+Vector2(lado*.23,-.54)*h,dt,h*.59)
			a.gorila.engrenagens_soltas(a,c,peito,idade,BRASA)
			a.gorila.cargas.detonar(a,c,2,pe-Vector2(0,.12*h),idade-.63,h*1.16)
	return {"mao":mao,"peito":peito,"face":cabeca}

func base(r) -> Vector2:
	var f=r.fabrica
	var x:=minf(862.,r.view_right-212.)
	var aparece:=1.-smoothstep(0.,2.14,(r.world_px-f.tramo_inicio)/maxf(1.,r.speed))
	return Vector2(x+sin(r.elapsed*1.4)*24.+460.*aparece,r.FLOOR-47.)

func pista(a,g) -> void:
	var r=g.runner
	var f=r.fabrica
	var b=f.reator
	var t:float=r.elapsed
	var c=g.paint_target
	var fim:bool=f.falta()==0
	var idade:float=t-b.momento-R.VOLTA if b.devolucao else 99.
	var trilho:=base(r)
	if fim: trilho.x+=635.*smoothstep(1.17,2.77,idade)
	if fim and idade>2.77:return
	var k:float=b.progresso(r)
	var pe:Vector2=a.gorila.esteira(a,c,trilho,LARG,r.world_px*.59+trilho.x,t,sin(k*PI))
	if fim and idade>1.67:return
	var furia:=minf(1.,.42*f.pontos[2]+b.elo*.05)
	var pose:=corpo(a,c,pe,ALT,t,b.poder,k,furia,idade,fim)
	if b.devolucao and idade<.0:
		var u:=clampf(1.+idade/R.VOLTA,0.,1.)
		var p:Vector2=b.origem.lerp(pose.peito,u)-Vector2(0,96.*sin(PI*u))
		a.gorila.raio(a,c,b.origem,p,t,AZUL,.93,1.-u)
		a.gorila.raio(a,c,p,pose.peito,t,AZUL,.73,u)
		bola(a,c,P.RAIO,p,47.,t,-4.*t)
	if b.elo>0 and not f.acao and t-b.momento<.34:
		a.gorila.fagulhas(c,b.origem,(t-b.momento)/.34,R.CORES[b.poder],105.,18)


func ataque(a,g) -> void:
	var r=g.runner
	var f=r.fabrica
	var b=f.reator
	var c=g.paint_target
	var t:float=r.elapsed
	var id:int=b.poder
	var cor:Color=R.CORES[id]
	var dt:float=t-b.momento
	if dt>=0. and dt<.94:
		if id==P.METEORO or not b.esquivou:
			a.gorila.cargas.detonar(a,c,0 if id==P.METEORO or id==P.LAVA else 2,b.origem,dt,177.)
		elif dt<.32:
			a.gorila.fagulhas(c,b.origem,dt/.32,cor,108.,16)
	if not f.acao:return
	var k:float=b.progresso(r)
	var op:=smoothstep(.0,.18,k)
	var sinal:Vector2=Vector2(r.ANCHOR,r.ground_y(r.ANCHOR))
	var solo:=Vector2(sinal.x,sinal.y)
	# Mesmos pivôs da animação no instante de soltar, sem depender de um
	# desenho anterior (o jogo pode descartar quadros).
	var pe:=base(r)-Vector2(0,LARG*.151)
	var saida:Vector2=corpo(a,null,pe,ALT,t,id,R.SAIDA,.42*f.pontos[2],99.).mao
	var u:=clampf((k-R.SAIDA)/(1.-R.SAIDA),0.,1.)
	var alvo:=sinal-Vector2(0,[42.,173.,50.,146.][id])
	if id==P.METEORO:
		var local:=solo-Vector2(0.,3.)
		a.piso.nuvem(c,local,Vector2(249.,54.),Color(ROSA,.87*op))
		for i in 2:
			c.draw_set_transform(local,0.,Vector2(1,.21))
			c.draw_circle(Vector2.ZERO,52.+76.*(1.-k)+i*14.,Color(ROSA,.91*op),false,5.,true)
			c.draw_set_transform(Vector2.ZERO)
		for lado in [-1,1]:
			var q:=local+Vector2(lado*(19.+74.*(1.-k)),0)
			c.draw_line(q,q-Vector2(0.,442.*k),Color(ROSA,.31*op),2.,true)
	if k<R.SAIDA:return
	var centro:=saida.lerp(alvo,u)
	var linha:=Vector2(centro.x,solo.y)
	var forte:bool=b.agir()
	var carga=a.gorila.cargas
	match id:
		P.LAVA:
			centro.y=lerpf(saida.y,alvo.y,smoothstep(.0,.46,u))-absf(sin(2.*PI*u))*32.
			carga.fogo(a,c,centro,t,1.,1.25)
			a.piso.nuvem(c,linha,Vector2(145.,30.),Color(BRASA,.84))
			bola(a,c,id,centro,81.,t,-u*9.)
			carga.sinal(c,centro,0,t,forte)
		P.RAIO:
			centro.y-=53.*sin(PI*u)
			for i in [-1,1]:
				var fim:=centro+Vector2(137.,37.*i)
				a.gorila.raio(a,c,centro,fim,t+i,AZUL,.85)
				c.draw_line(centro+Vector2(0,i*25.),fim,Color(AZUL,.31),2.,true)
			bola(a,c,id,centro,99.,t,sin(t*8.)*.18)
			a.piso.nuvem(c,linha,Vector2(172.,25.),Color(AZUL,.57))
			carga.sinal(c,centro,1,t,forte)
		P.METEORO:
			# Primeiro sai pela borda superior. O alvo no chão é o ponto
			# que o líder precisa deixar livre, inclusive em telas estreitas.
			if u<.29:
				centro=saida.lerp(Vector2(sinal.x+74.,-130.),smoothstep(0.,.29,u))
				bola(a,c,id,centro,130.,t,-2.52)
			else:
				var cai:=clampf((u-.29)/.71,0.,1.)
				centro=alvo+Vector2(83.*(1.-cai),-588.*(1.-cai*cai))
				bola(a,c,id,centro,208.,t,.135)
			carga.sinal(c,solo+Vector2(80.,-37.),0,t,forte)
		P.ONDA:
			centro.y-=sin(PI*u)*23.
			for j in [-1,1]:
				var disco:=centro+Vector2(0,j*111.*smoothstep(.0,.39,u))
				for i in 3:
					var raio:=44.+fposmod(t*108.+i*17.,53.)
					c.draw_arc(disco,raio,PI-.87,PI+.87,19,Color(cor,.97-(raio-44.)/55.),3.,true)
				bola(a,c,id,disco,71.,t,j*8.*u)
			if u>.22:carga.sinal(c,centro,2,t,forte)

func medidor(a,g,y:float) -> void:
	var f=g.runner.fabrica
	var c=g.paint_target
	var ui=g.home_menu
	var macaco:bool=f.fase==1
	var total:int=4 if macaco else 3
	var perdidos:int=f.devolvidos if macaco else f.pontos[2]
	var refletindo:bool=not macaco and f.reator.devolucao and g.runner.elapsed-f.reator.momento<R.VOLTA
	if refletindo:perdidos=maxi(0,perdidos-1)
	var exibido:=mini(perdidos,total-1)
	var cargas:int=3 if macaco else R.SERIES[exibido].size()
	var prontas:int=f.desvios if macaco else f.reator.elo
	var bate:bool=macaco and f.duelo.estado in [f.Duelo.Etapa.PEGAR,f.Duelo.Etapa.DEVOLVER]
	if bate or refletindo or perdidos==total:prontas=cargas
	var frente:=Color("ff7785") if macaco else Color("ff9f51")
	var azul:=Color("76ffe9")
	c.draw_line(Vector2(837,y-51),Vector2(837,y-12),Color("72455b"),1.5)
	ui.label(g,"COLEIRA" if macaco else "NÚCLEO",Vector2(851,y-37.),15,frente,false,67)
	ui.label(g,"DESVIOS",Vector2(851,y-15.),15,azul,false,67)
	for linha in 2:
		var n:=total if linha==0 else cargas
		var w:=106./n
		for j in n:
			var p:=Vector2(922.+w*j,y-49.+22.*linha)
			var cheio:=j<total-perdidos if linha==0 else j<prontas
			var matiz:=frente if linha==0 else azul
			c.draw_rect(Rect2(p,Vector2(w-3.,12.)),Color("6a4557"))
			c.draw_rect(Rect2(p+Vector2(1,1),Vector2(w-5.,10.)),matiz if cheio else SOMBRA)
			if cheio:c.draw_line(p+Vector2(1,2),p+Vector2(w-4.,2.),Color(NEVE,.7),1.2)

