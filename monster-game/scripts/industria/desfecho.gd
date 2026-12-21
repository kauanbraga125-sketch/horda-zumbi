extends RefCounted
## A câmara usa os mesmos marcos para o áudio, os cortes e as legendas.
const R := preload("reator.gd")
const CALOR := Color("ffac56")
const GELO := Color("8fffee")
const ARCO := Color("86d8ff")
const VIOLETA := Color("d6a2ff")
const NOITE := Color("100a20")
const SOM_FORJA := [[.26,"metal_push",-13],[.9,"heavy_land",-12],[1.28,"explosion",-16],[2.11,"guard",-14],
	[2.88,"space_boost",-16],[3.43,"heavy_land",-13],[4.15,"explosion",-14],[5.1,"challenge",-16],
	[6.52,"space_dash",-15],[7.48,"guard",-15],[8.38,"space_smash",-14],[9.16,"metal_push",-15]]
const SOM_FUGA := [[.28,"space_smash",-13],[.88,"glass_break",-13],[1.53,"breath",-11],[2.53,"thunder",-14],
	[2.86,"explosion",-10],[3.19,"heavy_land",-14],[3.78,"space_boost",-16],[4.94,"tunnel",-13],[5.87,"space_dash",-10],
	[6.51,"breath",-14],[7.54,"thunder",-15],[8.52,"space_dash",-15],[9.49,"tunnel",-12],[10.27,"metal_push",-13],
	[10.77,"space_boost",-13],[11.39,"glass_break",-13],[12.11,"heavy_land",-10],[12.83,"thunder",-12],[14.19,"space_smash",-14]]
const FORJA := [0.,2.78,5.04,7.49]
const FUGA := [0.,2.78,6.27,9.32,12.64]

func som(g,antes:float,t:float,fim:bool) -> void:
	for marca in (SOM_FUGA if fim else SOM_FORJA):
		if antes<marca[0] and t>=marca[0]:
			if marca[1] in ["thunder","breath"]:g.sound.play_extra(marca[1],marca[2])
			else:g.sound.play(marca[1],marca[2])

func brasas(c,v:Rect2,t:float,cor:Color,vento:float) -> void:
	for j in 52:
		var k:=fposmod(t*(.42+.05*(j%7))+j*.3819,1.)
		var p:=Vector2(v.position.x+fposmod(j*151.+k*vento,v.size.x),620.-k*573.+sin(j+t*3.)*13.)
		c.draw_line(p,p+Vector2(vento*.022,-7.-j%9)*(.43+(j%3)*.33),Color(cor,sin(k*PI)*.84),1.2+j%3*.54,true)

func forja(a,g,c,v:Rect2,t:float) -> void:
	var m=a.fornalha
	var e=a.encontro
	if t<2.78:
		# O metal assenta na passarela antes que o crânio levante.
		var queda:=smoothstep(.08,.9,t)
		var choque:Vector2=e.tranco(t,.9,13.)
		e.fundo(a,c,v,5,t,Vector2(617.+t*9.,358.)+choque,756.+t*31.)
		e.passarela(a,c,v,557.+choque.y,60.)
		var pe:=Vector2(661.,557.-638.*(1.-queda))+choque
		var pose:Dictionary=m.corpo(a,c,pe,442.+13.*t,t,0,.112*e.impulso(t,1.02,1.84,2.78),.41,99.)
		for lado in [-1.,1.]:
			var q:=pe+Vector2(lado*95.,-4.)
			if t>.9:
				a.gorila.cargas.detonar(a,c,0,q,t-.9,177.)
				e.fumaca(a,c,q,t-.9,lado,237.,Color("b88196b5"))
		a.piso.nuvem(c,pose.peito,Vector2.ONE*346.,Color(CALOR,.47*e.impulso(t,1.04,1.37,2.27)))
	elif t<5.04:
		var k:=smoothstep(2.78,5.04,t)
		var tranco:Vector2=e.tranco(t,4.12,7.)
		e.fundo(a,c,v,5,t,Vector2(611.,365.)+tranco,906.)
		var pose:Dictionary=m.corpo(a,c,Vector2(797.-91.*k,996.+159.*k)+tranco,861.+182.*k,t,0,smoothstep(2.78,4.35,t)*.46,1.,99.)
		a.gorila.raio(a,c,pose.peito,Vector2(70,392),t,CALOR,.88,e.impulso(t,3.52,4.14,4.68))
		a.gorila.cargas.detonar(a,c,0,Vector2(178.,384.),t-4.1,352.)
	else:
		var perto:=t>=7.49
		var u:=t-(7.49 if perto else 5.04)
		e.fundo(a,c,v,5,t,Vector2(673.-33.*u,365.),790.)
		e.passarela(a,c,v,535.,t*121.)
		var pe:=Vector2(877.-u*25.,535.)
		var golpe:=R.Golpe.ONDA if perto else R.Golpe.RAIO
		var pose:Dictionary=m.corpo(a,c,pe,388.,t,golpe,.09+.106*e.impulso(t,7.65,8.21,9.64),.68,99.)
		var ponto:Vector2=e.heroi(a,c,3 if perto else 2,247.+29.*u,416.+u*19.,t,-.025*sin(t*3.))
		if perto:
			var ima:=ponto+Vector2(139.,-84.)
			var brilho:float=e.impulso(t,7.63,8.33,9.66)
			a.gorila.raio(a,c,ima,pose.peito,t,GELO,1.2,brilho)
			for j in 3:
				var q:Vector2=ima.lerp(pose.peito,.19+j*.29)-Vector2(0.,sin(t*6.+j)*15.)
				m.bola(a,c,[0,1,3][j],q,59.*smoothstep(7.54+j*.15,7.91+j*.15,t),t,t*(j+2.))
	brasas(c,v,t,CALOR,177.)

func vulto(a,c,p:Vector2,h:float,t:float,ang:float,op:=1.,forca:=.0) -> void:
	if h<1.:return
	var s:=h/941.
	var cor:=Color(VIOLETA,op*.47)
	a.piso.nuvem(c,p,Vector2(1.84,1.37)*h,cor)
	for lado in [-1,1]:
		var q:=p+Vector2(lado*417.,209.).rotated(ang)*s
		a.encontro.fumaca(a,c,q,t+.31*lado,-.54*lado,h*.64,Color("76119e",.62*op))
	a.foto(c,"vulto",p,h,Color(Color.WHITE,op),ang)
	for lado in [-1,1]:
		var olho:=p+Vector2(lado*30.-12.,-181.).rotated(ang)*s
		a.piso.nuvem(c,olho,Vector2(126.,79.)*s,Color("ff2653",op*(.69+.21*sin(5.*t))))
		c.draw_line(olho-Vector2(10.,4.*lado)*s,olho+Vector2(9.,-6.*lado)*s,Color("ffedbc",op),maxf(1.,s*5.),true)
		if forca>.02:
			var mao:=p+Vector2(lado*687.,214.).rotated(ang)*s
			a.piso.nuvem(c,mao,Vector2.ONE*241.*s,Color(VIOLETA,op*forca))
			for j in 3:
				var q:=mao+Vector2.from_angle(t*3.+j*TAU/3.)*107.*s
				a.gorila.raio(a,c,mao,q,t+j,VIOLETA,.9,forca*op)

func ruptura(a,c,v:Rect2,t:float) -> void:
	var e=a.encontro
	var tranco:Vector2=e.tranco(t,.29,7.)+e.tranco(t,2.54,15.)
	var p:=Vector2(719.-24.*t,342.)+tranco
	var h:=maxf(759.+63.*t,.51*v.size.x+107.)
	e.fundo(a,c,v,6,t,p,h)
	var nucleo:=p-Vector2(0,.116*h)
	var brecha:=smoothstep(.47,2.58,t)
	a.piso.nuvem(c,nucleo,Vector2.ONE*(265.+346.*brecha),Color("9320fa",.93*brecha))
	for j in 8:
		var q:=nucleo+Vector2.from_angle(j*TAU/8.+t*.45)*h*.21
		a.gorila.raio(a,c,q,nucleo,t+j,VIOLETA,.85,brecha)
	a.gorila.cargas.detonar(a,c,2,nucleo,t-.21,305.)
	a.gorila.cargas.detonar(a,c,1,nucleo,t-.86,347.)
	vulto(a,c,nucleo+Vector2(0,50.-46.*brecha),274.*brecha,t,.08*sin(5.*t),brecha,.5)
	e.heroi(a,c,0,201.+38.*t,366.+33.*t,t)
	a.gorila.engrenagens_soltas(a,c,nucleo,t-.92,CALOR)
	c.draw_rect(v,Color("ffedff",.82*smoothstep(2.52,2.78,t)))

func exterior(a,c,v:Rect2,t:float) -> void:
	var e=a.encontro
	var u:=t-2.78
	var k:=smoothstep(.0,3.48,u)
	var h:=maxf(603.-56.*k,(v.size.x+330.)/3.)
	var cam:Vector2=Vector2(747.-219.*k,323.)+e.tranco(t,2.88,14.)+e.tranco(t,3.27,6.)
	a.foto(c,"travessia",cam,h,Color.WHITE,0.,false,Rect2(0,1,1536,510))
	var origem:=cam+Vector2(-273.,-43.)*h/510.
	a.gorila.cargas.detonar(a,c,0,origem,u-.07,448.)
	a.gorila.engrenagens_soltas(a,c,origem,u-.34,CALOR)
	e.fumaca(a,c,origem+Vector2(0,44.),u,.65,341.,Color("5a294ec7"))
	a.piso.nuvem(c,origem,Vector2.ONE*448.,Color(CALOR,.44+.14*sin(t*11.)))
	var escala:=smoothstep(.28,2.76,u)
	var fuga:=smoothstep(2.87,3.58,u)
	var p:=origem+Vector2(379.*escala+913.*fuga,41.-89.*sin(PI*escala)+63.*escala-168.*fuga)
	for j in 5:
		var z:=p-Vector2(j*(43.+71.*fuga),j*8.+sin(t*8.+j)*27.)
		e.fumaca(a,c,z,u+j*.08,-1.,158.*escala,Color("58268eb2"))
	vulto(a,c,p,43.+361.*escala,u,-.24+.23*escala+.34*fuga,1.,escala)
	brasas(c,v,t,CALOR,347.)
	c.draw_rect(v,Color("fffade",.89*(1.-smoothstep(.0,.49,u))))

func vale(a,c,v:Rect2,t:float) -> void:
	var u:=t-6.27
	var k:=smoothstep(0.,3.05,u)
	var h:=maxf(547.+96.*k,(v.size.x+458.)/3.)
	var cam:Vector2=Vector2(765.-346.*k,326.+29.*k)
	a.foto(c,"travessia",cam,h,Color.WHITE,0.,false,Rect2(0,513,1536,510))
	var porta:=cam+Vector2(577.,-136.)*h/510.
	var p:=Vector2(v.position.x-176.,362.).lerp(porta,k)-Vector2(0,sin(k*PI)*69.)
	a.piso.nuvem(c,porta,Vector2.ONE*205.,Color("b261ff",.47+.29*sin(t*6.)))
	for i in 6:
		var q:=p+Vector2(-(23.+26.*i)*(1.-k),13.*sin(t*7.+i))
		a.encontro.fumaca(a,c,q,t+.19*i,-.89,137.*(1.-k)+21.,Color("8223a4b5"))
	vulto(a,c,p,241.-198.*k,t,.21*sin(k*PI))
	a.encontro.chuva(c,v,t,1.)
	c.draw_rect(v,Color("ffdafa",.19*a.encontro.impulso(t,7.46,7.55,7.82)))


func portao(a,c,v:Rect2,t:float) -> void:
	var e=a.encontro
	var u:=t-9.32
	var perto:=smoothstep(0.,6.27,u)
	var k:=.34*smoothstep(1.,2.08,u)+.66*smoothstep(2.49,4.89,u)
	var h:=maxf(682.+171.*perto,v.size.x*.506+32.)
	var s:=h/623.
	var cam:Vector2=Vector2(640.,325.+21.*perto)+e.tranco(u,1.43,6.)+e.tranco(u,2.79,12.)
	a.foto(c,"trecho7",cam,h,Color("cac2f0"))
	# Apenas as folhas abrem. As torres continuam no lugar e o clarão
	# surge no vão antes de o Vulto alcançar a fechadura.
	var cima:=cam-Vector2(0,135.*s)
	var baixo:=cam+Vector2(0.,212.*s)
	var dx:=k*79.*s
	var miolo:=cima.lerp(baixo,.52)
	c.draw_rect(Rect2(cima.x-dx-1.,cima.y,dx*2.+2.,347.*s),Color("0c0420"))
	a.piso.nuvem(c,miolo,Vector2(2.*dx,508.*s),Color("6029bf",.92))
	for j in 23:
		var alvo:=miolo+Vector2(sin(j*6.7+t)*dx*.92,(j%7-3.)*47.*s+21.*sin(5.*t+j))
		c.draw_circle(alvo,2.*k,GELO)
	for lado in [-1,1]:
		var rec:=Rect2(627 if lado==1 else 448,176,179,347)
		var p:=cam+Vector2(lado*(89.5*s+dx),38.*s)
		a.foto(c,"trecho7",p,347.*s,Color("cac2f0"),0.,false,rec)
		var passo:=Vector2(dx*lado,0.)
		a.gorila.raio(a,c,cima+passo,baixo+passo,t+lado,VIOLETA,1.+k)
		a.piso.nuvem(c,baixo+passo,Vector2.ONE*138.,Color(VIOLETA,.81))
		if u>2.74:
			a.gorila.fagulhas(c,baixo+passo,(u-2.74)/.83,CALOR,149.,17)
	var energia:=smoothstep(.28,1.35,u)
	var altura:=136.+121.*energia+88.*perto
	var centro:=cam+Vector2(0,54.-67.*energia+13.*sin(u*2.37))
	var ang:=sin(t*2.5)*.035
	vulto(a,c,centro,altura,t,ang,1.,energia)
	for lado in [-1,1]:
		var mao:=centro+Vector2(lado*687.,214.).rotated(ang)*altura/941.
		var fecho:=miolo+Vector2(lado*(62.*s+dx),7.)
		a.gorila.raio(a,c,mao,fecho,t+lado,VIOLETA,1.34,energia)
		a.gorila.raio(a,c,mao,baixo+Vector2(dx*lado,0.),t+lado*2.,VIOLETA,.88,energia)
		a.piso.nuvem(c,fecho,Vector2.ONE*89.,Color(CALOR,.76*energia))
		if u>1.35:a.gorila.cargas.detonar(a,c,1,fecho,u-1.35,132.)
		e.fumaca(a,c,baixo+Vector2(dx*lado,0.),t+lado,lado*1.1,263.*energia,Color("9f75e58f"))
	a.particulas(c,v,7,t,0.)
	if u>3.32:
		e.heroi(a,c,2,83.+86.*smoothstep(3.32,4.23,u),295.+13.*u,t)
		var voo:=smoothstep(3.95,6.29,u)
		var ave:=Vector2(-115.+692.*voo,302.-121.*sin(voo*PI)+21.*sin(t*8.))
		a.ave(c,ave,142.-82.*voo,t,false,Color.WHITE,"ferrugem")
	c.draw_rect(v,Color("edcdff",.33*e.impulso(u,2.64,2.79,3.09)))

func filme(a,g,c,v:Rect2,t:float,dur:float,fim:bool) -> void:
	var marcos:=FUGA if fim else FORJA
	var i:=0
	for j in marcos.size():
		if t>=marcos[j]:i=j
	var titulo:="FUNDIÇÃO INFERNAL"
	var falas:=["Pai… aquela fornalha tem olhos!","O Vulto pediu uma faísca. Dei a ele uma cidade inteira!","Desviem da sequência toda! O último golpe volta pro peito dele!","No raio, fique no chão. Entre as serras, toque rápido!"]
	var nomes:=["LIA","FUNDIDOR","LIA","VIGIA"]
	var cor:Color=[CALOR,CALOR,GELO,ARCO][i%4]
	c.draw_rect(v,NOITE)
	if fim:
		nomes=["LIA","VIGIA","LIA","O VULTO","LIA"]
		falas=["O Núcleo apagou… Pai, tem alguém lá dentro!","É o Vulto! Ele escapou pelo teto!","Ele está cruzando a ponte. Vai pro Vale!","Uma fresta. Era só disso que eu precisava.","Ele ainda está abrindo o portão! Ferrugem, vamos!"]
		cor=[ARCO,CALOR,GELO,VIOLETA,GELO][i]
		titulo=["O NÚCLEO","A FUGA","VALE DAS ANOMALIAS","VALE DAS ANOMALIAS   /   PORTÃO DO CHEFE","VALE DAS ANOMALIAS   /   PORTÃO DO CHEFE"][i]
		match i:
			0:ruptura(a,c,v,t)
			1:exterior(a,c,v,t)
			2:vale(a,c,v,t)
			_:portao(a,c,v,t)
	else:forja(a,g,c,v,t)
	a.encontro.moldura(a,g,c,v,t,dur,marcos,titulo,nomes[i],falas[i],cor)

