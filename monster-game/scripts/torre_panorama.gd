extends "res://scripts/torre_figuracao.gd"
## Horizonte, bairro, máquinas e faixa de serviço. O referencial é sempre a
## distância efetivamente percorrida, nas unidades do corredor, antes da câmera.
const LONGE=[.094,.122,.110,.079]
const BAIRRO=[.214,.243,.228,.158]
const REDE=.686
const CALCADA=.905
const MEIO=[Rect2(3,80,403,303),Rect2(426,0,405,383),Rect2(931,0,239,389),
	Rect2(7,418,390,364),Rect2(419,423,417,359),Rect2(858,425,390,357),
	Rect2(6,804,391,405),Rect2(416,895,419,314),Rect2(847,841,402,368)]
const LOCAIS=[Rect2(12,132,744,346),Rect2(774,19,751,459),Rect2(9,505,739,498),Rect2(753,499,780,471)]
const SALAS=[Rect2(7,57,754,421),Rect2(774,56,755,422),Rect2(7,545,754,434),Rect2(774,544,757,435)]
const ANEXOS=[Rect2(1,0,626,402),Rect2(630,5,619,397),Rect2(1,417,625,376),
	Rect2(629,417,624,376),Rect2(2,834,624,403),Rect2(627,816,626,422)]
const GRADE=Rect2(11,6,1514,234)
const MURO=Rect2(14,281,1508,191)
const VIGA=Rect2(16,516,1504,146)
const TUBOS=Rect2(15,703,1505,139)
const PEDRA=Rect2(20,891,1496,117)
const VIA=Rect2(24,894,1482,79)
const CENTRO_MAPA=HordeRun.ANCHOR+215.
const CORES=[Color("9d9cce"),Color("c58f89"),Color("8e99c9"),Color("8c9cce")]

static func projetar(origem:float,distancia:float,vel:float)->float:
	return CENTRO_MAPA+(origem-distancia)*vel

func trecho_cais(r:Rect2,x:float,y:float,w:float,h:float,tom:Color)->void:
	# Recortar trechos curtos mantém o tamanho dos tijolos e a espessura dos canos.
	if r==MURO or r==VIGA or r==TUBOS:
		var largura:=minf(r.size.x,r.size.y*w/h)
		r.position.x+=(r.size.x-largura)*.5
		r.size.x=largura
	if r==GRADE and w/h<4.:
		r.position.x=496.
		r.size.x=545.
	c.draw_texture_rect_region(tex.cais,Rect2(x,y,w,h),r,tom)

func piso_continuo(area:Rect2,d:float,vel:float,rec:Rect2,y:float,w:float,h:float,tom:Color)->void:
	var inicio:=area.position.x-fposmod(area.position.x+d*vel,w)
	while inicio<area.end.x+1.:
		trecho_cais(rec,inicio,y,w+.6,h,tom)
		inicio+=w

func estrutura(id:int,p:Vector2,h:float,tom:Color,espelho:=false)->void:
	peca("estruturas",MEIO[id],p,h,0.,espelho,tom,Vector2(.5,1.))

# As nuvens usam uma escala visual constante. O deslocamento vertical da
# horda não entra na largura de repetição nem na fase horizontal.
const CEU_CIDADE=Rect2(2.,4.,2168.,579.)
const CEU_BAIA=Rect2(2.,3.,2168.,541.)
const FUSAO_CEU=72.
const ESCALA_CEU=1.3894736842

static func dimensoes_ceu(tipo:int,altura_tela:float)->Vector2:
	var h:=maxf(altura_tela*.59,420.) if tipo==0 else maxf(altura_tela*.66,474.)
	return Vector2(h*(CEU_CIDADE if tipo==0 else CEU_BAIA).size.aspect(),h)

static func fase_ceu(tipo:int,d:float)->float:
	return (d*float(LONGE[tipo])+(107. if tipo==0 else 752.))*ESCALA_CEU

static func ponto_ceu(centro:Vector2,escala:float,altura:float,tipo:int,d:float,i:int)->Vector2:
	var largura:=dimensoes_ceu(tipo,altura).x-FUSAO_CEU
	return centro+Vector2(i*largura-fase_ceu(tipo,d)-640.,-altura*.5-3.)/escala

func luar(area:Rect2,d:float,z:float)->void:
	# O disco está além das nuvens e cruza o limite somente fora da tela.
	var periodo:=maxf(2890.,area.size.x*z+641.)
	var dx:=fposmod(376.-.012*d*ESCALA_CEU+periodo*.5,periodo)-periodo*.5
	var pos:=Vector2(area.get_center().x+dx/z,area.position.y+141./z)
	if absf(dx)>area.size.x*z*.5+182.:return
	luz(pos,178./z,Color("638cff"),.53)
	luz(pos,84./z,AZUL,.53)
	var pol:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	for i in 48:
		var n:=Vector2.from_angle(i*TAU/48.)
		pol.append(pos+n*(40./z))
		uvs.append((Vector2(1057.,99.)+n*39.1)/tex.patio.get_size())
	c.draw_colored_polygon(pol,Color("d5e5ff"),uvs,tex.patio)
	luz(pos,62./z,NEVE,.25)

func horizonte(area:Rect2,tipo:int,d:float)->void:
	var z:=maxf(.1,c.scale.x)
	var tela:=area.size*z
	var canal:=tipo==3
	var uv:=CEU_BAIA if canal else CEU_CIDADE
	var pano:Texture2D=tex.enseada if canal else tex.cidade
	var tom:=Color("acb6de") if canal else Color("b1a8cc")
	var tam:=dimensoes_ceu(tipo,tela.y)
	var passo:=tam.x-FUSAO_CEU
	var dx:=fase_ceu(tipo,d)+640.
	var ini:=floori((dx-tela.x*.5-FUSAO_CEU)/passo)
	var fim:=floori((dx+tela.x*.5)/passo)
	var u:=uv.position/pano.get_size()
	var m:=Vector2(FUSAO_CEU/tam.x*uv.size.x,0.)/pano.get_size()
	var n:=Vector2(0.,uv.size.y)/pano.get_size()
	var vazio:=Color(tom,0.)
	var resto:=Rect2(uv.position.x+m.x*pano.get_width(),uv.position.y,uv.size.x*(1.-FUSAO_CEU/tam.x),uv.size.y)
	for j in range(ini,fim+1):
		var origem:=ponto_ceu(area.get_center(),z,tela.y,tipo,d,j)
		c.draw_set_transform(origem,0.,Vector2.ONE/z)
		c.draw_texture_rect_region(pano,Rect2(FUSAO_CEU-.38,0.,passo+.76,tam.y),resto,tom)
		c.draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(FUSAO_CEU,0),Vector2(FUSAO_CEU,tam.y),Vector2(0,tam.y)]),
			PackedColorArray([vazio,tom,tom,vazio]),PackedVector2Array([u,u+m,u+m+n,u+n]),pano)
	c.draw_set_transform(Vector2.ZERO)
	if not canal:luar(area,d,z)

func panorama(area:Rect2,tipo:int,d:float,tamanho:=22691.,volta:=1)->void:
	var aberto:=tipo==0 or tipo==3
	var pe:=HordeRun.FLOOR
	var nivel:=nivel_agua(area,tipo)
	if aberto:
		c.draw_rect(area.grow(3.),Color("101227"))
		horizonte(area,tipo,d)
		ceus(area,d,tipo,tamanho,volta)
		if tipo==0:
			c.draw_rect(Rect2(area.position.x-1.,nivel-.6,area.size.x+2.,pe-nivel+5.),Color("13112a"))
		else:
			# A água também continua sob a extremidade da passarela no salto.
			superficie(area,d,nivel,maxf(TELA.end.y,area.end.y))
		orla(area,tipo,d,nivel)
		if tipo==0:terreno(area,d,nivel)
	else:
		var uv:=Rect2(3.,3.+(tipo-1)*512.,1530.,506.)
		var h:=pe-area.position.y+6.
		var largura:=h*uv.size.aspect()
		var dx:float=d*LONGE[tipo]+(181. if tipo==1 else 264.)
		var tom:=Color("ae8896") if tipo==1 else Color("878cc0")
		for j in range(floori((area.position.x+dx)/largura),floori((area.end.x+dx)/largura)+1):
			var x:=j*largura-dx
			var inverter:=posmod(j,2)==1
			c.draw_set_transform(Vector2(x+(largura if inverter else 0.),pe-h+3.),0.,Vector2(-1 if inverter else 1,1))
			c.draw_texture_rect_region(tex.saloes,Rect2(-.6,0,largura+1.2,h),uv,tom)
			if tipo==1:luz(Vector2(largura*.61,h*.82),139.,Color("ff681a"),.25+.13*cos(rel*5.2))
			else:luz(Vector2(largura*.86,h*.24),89.,AZUL,.29+.13*sin(2.4*rel))
		c.draw_set_transform(Vector2.ZERO)
		passarelas(area,d,tipo,h,pe-h+3.)
		naves(area,tipo,d,pe)
	for i in 6:
		var x:=area.position.x-252.+fposmod(272.*i-d*.185-rel*18.,area.size.x+504.)
		var y:float=(nivel+7. if aberto else pe-112.)+17.*cos(rel*.37+i*4.)
		luz(Vector2(x,y),246.,[Color("775baa"),Color("e28070"),Color("596cf2"),Color("79ade0")][tipo],.21,.265)

static func nivel_agua(_area:Rect2,tipo:int)->float:
	# O litoral e os prédios são fixos no mundo, inclusive durante os saltos.
	return HordeRun.FLOOR-106. if tipo==3 else HordeRun.FLOOR-143.

func superficie(area:Rect2,d:float,nivel:float,pe:float)->void:
	# A textura do mar se move continuamente, com correntes um pouco
	# mais rápidas perto da passarela. Onda e reflexo usam fases distintas.
	var w:=1390.
	var n:=36
	var dy:=(pe-nivel+6.)/n
	var cor_base:=Color("a0b9d5")
	for k in n:
		var u:=float(k)/n
		var vento:=sin(1.79*k+1.73*rel)+.49*sin(3.*k-rel*2.53)
		var dx:=d*(.083+.037*u*u)+rel*(2.+8.*u)+(2.+3.*u)*vento
		var x:=area.position.x-fposmod(area.position.x+dx,w)
		var h:=maxf(tex.enseada.get_height()-561.,25.)
		var uv:=Rect2(6.,551.+u*h+1.8*vento,2160.,h/n+.77)
		var tom:=cor_base*(.79+.11*sin(rel*2.8+1.84*k)+.10*u)
		tom.a=1.
		while x<area.end.x+1.:
			c.draw_texture_rect_region(tex.enseada,Rect2(x,nivel+k*dy,w+.7,dy+.78),uv,tom)
			x+=w


# Três máquinas. Os pontos de conexão estão nas coordenadas da ilustração.
const ELETRICA=[Rect2(4,0,790,752),Rect2(852,50,533,702),Rect2(1471,20,590,732)]
const VIOLETA_PATIO=Color("ae84ff")

func descarga(a:Vector2,b:Vector2,t:float,cor:Color,f:float)->void:
	var u:=fposmod(t*.57,1.)
	var pulso:=smoothstep(.14,.35,u)*(1.-smoothstep(.64,.89,u))
	var carga:=.24+.72*pulso
	for p in [a,b]:
		luz(p,39.*f,cor,carga*.79)
		estrela(p,f*(8.+11.*pulso),cor,.74)
	if pulso>.05 and (u<.67 or u>.72):
		arco_vivo(a,b,cor,f*(.18+.27*pulso),(.4+.68*pulso)*11.*f)
		for j in 7:
			var r:=fposmod(j*.376+t*2.3,1.)
			var q:Vector2=(a if j%2 else b)+Vector2((10.+j*3.)*r*(-1 if j%2 else 1),r*(42.*r-26.-j*2.))*f
			disco(q,.86*f,Color(NEVE,pulso*(1.-r)))

func subestacao(p:Vector2,h:float,modelo:int,fase:float,longe:bool)->void:
	var uv:Rect2=ELETRICA[modelo]
	var tom:=Color("7472a2") if longe else Color("afa6ce")
	if not longe:sombra_piso(p,h*uv.size.aspect())
	peca("tesla",uv,p,h,0.,false,tom,Vector2(.5,1.))
	var t:=rel+fase
	var f:=h/211.
	if modelo==0:
		var a:=contato_uv(uv,p,h,Vector2(213,65))
		var b:=contato_uv(uv,p,h,Vector2(391,12))
		var d:=contato_uv(uv,p,h,Vector2(566,65))
		descarga(a,b,t,AZUL,.56*f)
		descarga(b,d,t+.23,AZUL,.56*f)
		luz(contato_uv(uv,p,h,Vector2(388,329)),21.*f,MEL,.26+.17*sin(t*7.))
	elif modelo==1:
		var a:=contato_uv(uv,p,h,Vector2(999,120))
		var b:=contato_uv(uv,p,h,Vector2(1235,120))
		descarga(a,b,t,VIOLETA_PATIO,1.06*f)
		for lado in [-1,1]:
			for j in 3:
				var carga:=fposmod(t*.81+j*.333,1.)
				var centro:Vector2=(a if lado==-1 else b)+Vector2(0,(124.-82.*carga)*f)
				luz(centro,f*24.,VIOLETA_PATIO,.65*sin(carga*PI),.32)
	else:
		for j in 3:
			var a:=contato_uv(uv,p,h,Vector2(1662.+106.*j,319))
			var b:=contato_uv(uv,p,h,Vector2(1662.+117.*j,386))
			descarga(a,b,t-j*.19,Color("67dcf1"),.54*f)
			var q:=contato_uv(uv,p,h,Vector2(1524.+437.*j,53.))
			if j!=1:estrela(q,9.*f,AZUL,.57+.26*sin(t*5.))

func patio_lateral(area:Rect2,d:float,tamanho:float,volta:int)->void:
	# Intervalos livres entre as atrações. As bases seguem a velocidade
	# da faixa de terra que as sustenta. O cabo de serviço passa atrás.
	var impares:=posmod(volta,2)==1
	var locais:=[.106,.474,.628,.693,.828] if impares else [.115,.36,.485,.643,.868]
	for i in locais.size():
		var x:=projetar(tamanho*float(locais[i]),d,.312)
		if x<area.position.x-321. or x>area.end.x+321.:continue
		var q:=Vector2(x,MEIO_FIO-26.)
		var dupla:=i==2
		var aux:=q+Vector2(172.,0.)
		if dupla:
			for altura in [7.,13.]:
				fio(q+Vector2(34.,-138.+altura),aux+Vector2(-54.,-154.+altura),23.,i,Color("9a83e9"),.47)
			subestacao(aux,161.,2,4.1,false)
		var modelo:=1 if i in [0,2,4] else 2
		var h:=191. if dupla else 156.+11.*(i%2)
		subestacao(q,h,modelo,i*3.41,false)
		for lado in [-1,1]:
			pedras(MOITA,q+Vector2(lado*h*.31,2.),17.,Color("79769b"),lado==1)


# As quatro silhuetas incluem o próprio terreno. A última linha opaca das
# pedras define a interface com o rio, inclusive nos vãos sob os trilhos.
const CASARIO=Rect2(4,48,2053,349)
const ARMAZENS=Rect2(4,421,2053,311)
const FERROVIA=Rect2(2,14,2057,704)
const DRENO=Rect2(2,26,2058,717)
const TALUDE=Rect2(14,16,1746,183)
const JUNCO=Rect2(26,235,514,176)
const AMARRA=Rect2(565,230,605,181)
const MOITA=Rect2(1190,250,566,161)
const COMBOIO=Rect2(59,433,1655,216)
const BEXIGA=Rect2(158,684,135,159)
const BARQUINHO=Rect2(446,729,214,97)
const HERA=Rect2(765,667,526,213)
const PILASTRA=Rect2(1389,670,192,197)
const ESCALA_ORLA=[.363,0.,0.,.216]
const VELOCIDADE_TORRES=.18

static func cota_margem(tipo:int,nivel:float)->float:
	return nivel+54.*float(ESCALA_ORLA[tipo])

static func extensao_bairro(tipo:int)->float:
	return (CASARIO.size.x-149.)*float(ESCALA_ORLA[tipo])

func pedras(uv:Rect2,p:Vector2,h:float,tom:Color,virar:=false)->void:
	peca("ribanceira",uv,p,h,0.,virar,tom,Vector2(.5,1.))

func margem_refletida(atlas:String,regiao:Rect2,p:Vector2,h:float,prof:float,tom:Color,virar:=false)->void:
	# A reflexão tem a mesma largura e o mesmo eixo da estrutura. A corrente
	# só desloca os filetes abaixo da linha de contato. Vãos continuam vazados.
	if prof<1.:return
	var w:=regiao.size.x*h/regiao.size.y
	var n:=clampi(roundi(prof/2.),6,15)
	var inc:=prof/n
	var passo:=minf(regiao.size.y,regiao.size.y*prof/h*2.35)/n
	c.draw_set_transform(p,0.,Vector2(-1 if virar else 1,-1))
	for j in n:
		var u:=float(j)/n
		var des:=u*(6.5*sin(j*2.3+rel*3.1)+2.9*cos(j*1.3-rel*4.2))
		var alvo:=Rect2(-w*.5+des,-(j+1)*inc,w,inc+.36)
		var uv:=Rect2(regiao.position.x,regiao.end.y-passo*(j+1),regiao.size.x,passo)
		var cor:=tom*Color("7479a4")
		cor.a=(.84+.12*cos(j*3.-rel*4.))*(1.-smoothstep(.06,1.,u))
		c.draw_texture_rect_region(tex[atlas],alvo,uv,cor)
	c.draw_set_transform(Vector2.ZERO)

func brilho_rio(p:Vector2,l:float,prof:float,tom:Color,fase:float)->void:
	for i in 10:
		var u:=i*.10
		var a:=fase+u*25.
		var v:=sin(rel*2.9+a)
		var q:=p+Vector2(l*.4*v,u*prof+.6*sin(3.5*rel+a))
		var eixo:=Vector2(l*(.19+.14*cos(2.*rel+a*.8))*(1.-.54*u),.16)
		linha(q-eixo,q+eixo,Color(tom,.43*(1.-u)*(.76+.24*v)),1.35)

func torres_distantes(area:Rect2,d:float,nivel:float)->void:
	# O terreno contínuo passa à frente das duas sapatas. Nenhuma torre
	# recebe uma plataforma particular sobre o espelho de água.
	var dx:=d*VELOCIDADE_TORRES
	var passo:=1110.
	var inicio:=floori((area.position.x+dx-153.)/passo)-1
	var fim:=ceili((area.end.x+dx-153.)/passo)+1
	for i in range(inicio,fim):
		var a:=Vector2(i*passo-dx+153.,nivel-15.)
		var b:=a+Vector2(passo,0.)
		var h:=205.+16.*sin(i*3.82+2.6)
		var prox:=205.+16.*sin((i+1)*3.82+2.6)
		if a.x<area.end.x and b.x>area.position.x:
			for k in [.28,.45]:
				var corda:=PackedVector2Array()
				for j in 25:
					var t:=float(j)/24.
					corda.append((a-Vector2(-.23*h,k*h)).lerp(b-Vector2(.23*prox,k*prox),t)+Vector2(0,(55.+(k-.28)*63.)*sin(t*PI)))
				c.draw_polyline(corda,Color("171333",.8),1.28,true)
		if a.x<area.position.x-94. or a.x>area.end.x+94.:continue
		estrutura(2,a,h,Color("716b9c"))
		estrela(a-Vector2(-1.,h*.94),11.,RUBI,.12+.56*pow(maxf(0.,sin(rel*3.5+i)),4.))

func orla(area:Rect2,tipo:int,d:float,nivel:float)->void:
	var canal:=tipo==3
	var esc:float=ESCALA_ORLA[tipo]
	var agua:=cota_margem(tipo,nivel)
	if not canal:torres_distantes(area,d,nivel)
	var passo:=extensao_bairro(tipo)
	var dx:=d*float(BAIRRO[tipo])+(183. if canal else 68.)
	var tinta:=Color("616d9e") if canal else Color("837ca9")
	var esquerda:=floori((area.position.x+dx)/passo)-1
	var direita:=ceili((area.end.x+dx)/passo)+1
	for i in range(esquerda,direita):
		var pos:=Vector2((i+.5)*passo-dx,agua)
		if pos.x+passo*.62<area.position.x or pos.x-passo*.62>area.end.x:continue
		var j:=posmod(i+(2 if canal else 0),8)
		var fabril:=j in [1,2,4,7]
		var virar:=j in [2,3,5,7]
		var uv:=ARMAZENS if fabril else CASARIO
		var h:=uv.size.y*esc
		# Os trechos vizinhos se sobrepõem nas pedras e na copa das árvores.
		if not canal:
			if j in [0,2,4,5,7]:
				subestacao(pos+Vector2(passo*(.23 if virar else -.29),-8.),195.+14.*(j%3),0,j*1.44,true)
			if j in [2,4]:
				estrutura(1,pos-Vector2(passo*.14,68.*esc),478.*esc,Color("645c8a"))
			if j in [3,5,6]:
				estrutura(8,pos-Vector2(passo*.37,56.*esc),397.*esc,Color("534f79"),virar)
		if canal:margem_refletida("margem",uv,pos,h,96.*esc,tinta,virar)
		peca("margem",uv,pos,h,0.,virar,tinta,Vector2(.5,1.))
		moradores(area,pos,uv,esc,virar,fabril,i,canal)
		# Pontos de luz medidos na textura, incluindo as cópias espelhadas.
		var focos:=[Vector2(232,603),Vector2(793,602),Vector2(1023,602),Vector2(1857,605)] if fabril else [Vector2(232,250),Vector2(778,258),Vector2(1820,257)]
		for foco in focos:
			var q:=pos+Vector2((foco.x-uv.get_center().x)*(-1 if virar else 1),foco.y-uv.end.y)*esc
			luz(q,43.*esc,MEL,.24+.08*cos(rel*3.5+q.y))
			if canal:brilho_rio(Vector2(q.x,agua+2.),41.*esc,92.*esc,Color("ceb099"),foco.x)
		if fabril and not canal:
			var ch:=pos+Vector2((697.-uv.get_center().x)*(-1 if virar else 1),428.-uv.end.y)*esc
			vapor(ch,10,.245,60.,Color("77729c"))


# A terra cobre a base do bairro inteiro. A textura do leito da rua
# passa na frente dos prédios e atrás dos pneus, na cota do meio-fio.
const CERCA=Rect2(8,20,2156,205)
const TRILHA=Rect2(4,341,2164,121)
const ASFALTO=Rect2(4,564,2164,146)
const MEIO_FIO=HordeRun.FLOOR-78.
const TRILHA_BOSQUE=MEIO_FIO-7.
const PISTA=MEIO_FIO+22.

func faixa_terreno(area:Rect2,d:float,vel:float,uv:Rect2,y:float,h:float,tom:Color)->void:
	var w:=h*uv.size.aspect()
	var x:=area.position.x-fposmod(area.position.x+d*vel,w)
	while x<area.end.x+1.:
		c.draw_texture_rect_region(tex.estrada,Rect2(x,y,w+.65,h),uv,tom)
		x+=w

func terreno(area:Rect2,d:float,nivel:float)->void:
	# Os três níveis se sobrepõem no sentido do olhar. Mesmo os vãos sob a
	# ferrovia mostram o solo e o bairro, inclusive nas transições de tela.
	var fundo:=cota_margem(0,nivel)
	faixa_terreno(area,d,.267,CERCA,fundo-45.,53.,Color("777ba2"))
	faixa_terreno(area,d,.312,TRILHA,fundo-8.,45.,Color("65658f"))
	faixa_terreno(area,d,.404,TRILHA,fundo+13.,46.,Color("9886a2"))

func avenida(area:Rect2,d:float,vel:float)->void:
	faixa_terreno(area,d,vel,ASFALTO,MEIO_FIO,49.,Color("b5aeca"))


func naves(area:Rect2,tipo:int,d:float,pe:float)->void:
	# Mezanino industrial com plataformas, montantes, ventoinhas e condensadores.
	var dx:float=d*BAIRRO[tipo]
	var chao:=pe-103.
	var cor:Color=CORES[tipo]
	var quente:=tipo==1
	var passo:=412.
	piso_continuo(area,d,BAIRRO[tipo],TUBOS,chao-1.,533.,58.,cor)
	for j in range(floori((area.position.x+dx)/passo)-1,ceili((area.end.x+dx)/passo)+1):
		var i:=posmod(j,9)
		var id:int=([4,3,-1,4,-1,3,4,4,-1] if quente else [5,-1,3,5,5,-1,3,-1,5])[i]
		var p:=Vector2(j*passo+113.-dx,chao+2.)
		if p.x<area.position.x-217. or p.x>area.end.x+217.:continue
		var alt:float=[198.,267.,0.,236.,181.,198.,248.,163.,197.][i]
		if id>=0:
			estrutura(id,p,alt,cor*Color("aeaad4"))
			if id==4:
				var q:=p-Vector2(0.,alt*.413)
				var raio:=alt*.273
				var pol:=PackedVector2Array()
				var uv:=PackedVector2Array()
				c.draw_set_transform(q,rel*(1.05+i*.097))
				for a in 42:
					var n:=Vector2.from_angle(a*TAU/42.)
					pol.append(n*raio)
					uv.append((Vector2(628,639)+n*98.)/tex.estruturas.get_size())
				c.draw_colored_polygon(pol,Color("cea484"),uv,tex.estruturas)
				c.draw_set_transform(Vector2.ZERO)
				luz(q,raio*1.6,Color("ff6714"),.33+.14*sin(rel*6.+j))
			elif id==5:
				for k in [-1,0,1]:
					var q:=p+Vector2(k*alt*.259,-alt*.51)
					luz(q,41.,AZUL,.29+.23*sin(rel*4.+k),1.9)
					if sin(k*5.+rel*3.2)>.38:arco_vivo(q-Vector2(0,alt*.13),q+Vector2(0,alt*.13),FRIO,.25,5.)
			else:
				vapor(p-Vector2(alt*.2,alt*.76),9,.41,84.,Color("a99ad4"))
		else:
			var x:=p.x-18.
			for lado in [-1,1]:
				c.draw_texture_rect_region(tex.cais,Rect2(x+lado*13.,area.position.y-6.,13.,chao-area.position.y+6.),Rect2(521,528,30,127),cor)
			peca("usina",LAMPIAO,p,143.,0.,false,cor,Vector2(.5,1.))
			luz(p-Vector2(0,113),52.,MEL if quente else AZUL,.57)
	mezanino_vivo(area,d,chao,tipo)
	piso_continuo(area,d,BAIRRO[tipo],GRADE,chao-31.,222.,32.,cor)
	piso_continuo(area,d,BAIRRO[tipo],VIGA,chao,348.,33.,cor)


# Calçada técnica e sua rede compartilham o mesmo deslocamento.
# O poste, os terminais, a caixa e as duas pontas de cada cabo pertencem à rua.
func faixa_servico(area:Rect2,local:float,tamanho:float,pe:float,tipo:int)->void:
	var base:=pe-36.
	var rua:Color=[Color("8d83bd"),Color("bb897e"),Color("7b8ac5")][tipo]
	var tom:Color=[AZUL,MEL,FRIO][tipo]
	var chapa:Color=[Color("b1a2c4"),Color("bfa3a2"),Color("939ed5")][tipo]
	var dx:=local*REDE
	var passo:=tamanho*REDE/8.
	var origem:=CENTRO_MAPA-.184*passo
	var ini:=floori((area.position.x+dx-origem)/passo)-1
	var fim:=ceili((area.end.x+dx-origem)/passo)+1
	piso_continuo(area,local,REDE,PEDRA,base-14.,625.,56.,rua)
	# A grade tem interrupções em frente às entradas de cada oficina.
	var p0:=floori((area.position.x+dx)/794.)
	for i in range(p0-1,p0+4):
		var x:=i*794.-dx
		if x>area.end.x or x+426.<area.position.x:continue
		if tipo==0:
			trecho_cais(GRADE,x,base-18.,426.,22.,rua*Color("a29fbd"))
		else:
			trecho_cais(GRADE,x,base-41.,426.,36.,rua*Color("b2b4d7"))
	for i in range(ini,fim):
		var p:=Vector2(origem+i*passo-dx,base)
		if p.x>area.end.x+390. or p.x+passo<area.position.x-390.:continue
		var grande:=posmod(i+tipo,3)==0
		var h:=altura_poste(i,tipo)
		# Os cabos de alimentação sobem pelos dois lados de cada poste.
		# Os arcos sobre os isoladores continuam visíveis ao cruzar a via.
		if p.x>area.position.x-421.:
			for k in [-1,1]:
				var q:=isolador(p,h,k,grande)
				if tipo==0:
					var suspensao:=Vector2(q.x+k*(57. if grande else 76.),area.position.y-21.)
					fio(suspensao,q,13.*k,i*.83+k*.56,AZUL if k<0 else MEL,.65)
				else:
					fio(q-Vector2(21.*k,q.y-area.position.y+60.),q,6.*k,i*.71,tom,.58)
		if p.x>area.end.x+364. or p.x<area.position.x-364.:continue
		var reg:=GERADOR if grande else POSTE
		var folha:="forca" if grande else "usina"
		var w:float=h*(.985 if grande else .31)
		var lado:float=1. if posmod(i+tipo,2) else -1.
		var cx:=p.x+lado*w*.22
		var tam:=w+103. if grande else w+135.
		# Retorno por baixo do quadro. Iluminação embutida no corpo da bancada.
		var e:=Vector2(p.x+lado*(w*.5+26.),base)
		if tipo==0:
			peca("usina",BOBINA,e,85.,0.,false,chapa,Vector2(.5,1.))
			var br:=contato_uv(BOBINA,e,85.,Vector2(1040,311))
			luz(br,37.,MEL,.26+.11*sin(rel*5.))
		else:
			e.x+=lado*45.
			maquinaria(e,1 if tipo==2 else 0,tipo,pe)
			cx+=lado*39.
			tam+=99.
		trecho_cais(TUBOS,cx-tam*.5,base-34.,tam,35.,chapa*Color("aba0be"))
		sombra_piso(Vector2(cx,base+8.),tam*.85)
		trecho_cais(MURO,cx-tam*.5-5,base+1.,tam+10.,15.,chapa)
		trecho_cais(VIGA,cx-tam*.5,base-2.,tam,15.,chapa)
		reflexo_molhado(folha,reg,p+Vector2(0,7),h,29.,.53)
		fundacao(p,w,chapa)
		peca(folha,reg,p,h,0.,false,chapa,Vector2(.5,1.))
		if grande:
			var q:=contato_uv(GERADOR,p,h,Vector2(325,1017))
			var marca:=q+Vector2.from_angle(-1.44+.91*sin(rel*3.+i))*h*.112
			luz(q,61.,AZUL,.29)
			linha(q,marca,BREU,4.)
			linha(q,marca,MEL,1.6)
			disco(q,4.,MEL)
		for k in [-1,0,1]:
			var contato:=isolador(p,h,k,grande)
			estrela(contato,9.+3.*sin(rel*6.+k),tom)
			if k!=0 and sin(rel*3.7+i*1.3+k)>.41:arco_vivo(contato,isolador(p,h,0,grande),tom,.43,7.)
	# Último nível de paralaxe antes do corredor. Luzes no parapeito, com vãos.
	for i in range(floori((area.position.x+local*CALCADA)/749.)-1,ceili((area.end.x+local*CALCADA)/749.)+1):
		var x:=i*749.-local*CALCADA+79.
		if x>area.end.x or x+172.<area.position.x:continue
		trecho_cais(VIGA,x,pe-18.,172.,20.,rua)
		for lado in [6.,166.]:
			var q:=Vector2(x+lado,pe-17.)
			disco(q,4.,BREU)
			estrela(q,8.,tom,.84)

