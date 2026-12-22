extends "res://scripts/estacao_final.gd"
const AVES=preload("res://scripts/industria/aves.gd")
const VIOLETA:=Color("c46fff")
const CARVAO:=Color("040311")
const RUBRO:=Color("ff385c")
const CELESTE:=Color("75faff")
const ELENCO:=[Rect2(8,20,488,480),Rect2(528,10,480,489),Rect2(1068,9,459,491),Rect2(29,519,441,482),Rect2(528,544,463,466),Rect2(1059,518,440,499)]
const PARTES:=[Rect2(42,41,417,449),Rect2(484,7,469,501),Rect2(966,4,568,506),Rect2(39,524,416,485),Rect2(497,520,503,464),Rect2(1049,539,443,429)]
const FRAMES:=[Rect2(8,84,304,152),Rect2(386,8,187,304)]
func preparar_palco(g,part:int)->void:
	clip=part
	t=0.
	area=g.full_rect()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	show_behind_parent=true
	for id in ["hero","ossos","coro","lia","encontro","reacao","cena-atores","vulto","zumbi","esqueleto","bairro"]:
		sprites[id]=ARTE.picture(id)
	for id in ["limiar","aliados","colosso","revelacao","orbita"]:
		var im:=Image.new()
		var src:="res://assets/art/portao/"+str(id)+".png" if id!="orbita" else "res://assets/art/space_v130/orbit.webp"
		var b:=FileAccess.get_file_as_bytes(src)
		var err:=im.load_png_from_buffer(b) if id!="orbita" else im.load_webp_from_buffer(b)
		if err!=OK:push_error(src);continue
		im.generate_mipmaps()
		sprites[id]=ImageTexture.create_from_image(im)
		sprites[id].set_meta("src",src)
	sprites["ferro"]=g.industria.textura("trecho7")
	sprites["ave"]=g.industria.textura("ferrugem")
	sprites["capela"]=g.scenery.cemetery_art.landscape("capela")
	sprites["piso"]=g.scenery.cemetery_art.landscape("ossuario-piso")
	sprites["fundicao"]=g.industria.textura("trecho5")
	sprites["lanternas"]=g.scenery.cemetery_art.landscape("historia/coveiro-movimento/lanterna-e-sino").diffuse_texture
	sprites["magma"]=g.industria.textura("magma")
	sprites["aereo"]=preload("res://assets/art/v153/sky.webp")
	sprites["molas"]=preload("res://assets/art/v153/props.webp")
	_tipografia()

func _bird(p:Vector2,h:float,flip:=false,r:=0.,op:=1.)->void:
	em(p+Vector2(0,h*.032*cos(t*12.)),h/384.,r+.053*sin(9.*t))
	if flip:_espelhar()
	faixa("ave",Rect2(-192,-192,384,384),AVES.recorte("ferrugem",AVES.bater("ferrugem",t)),Color(BRANCO,op))
	luz(Vector2(69,-12),33.,DOURADO,op*.35)
	volta()

func _vento(y:float,cor:Color,op:float,v:=1.)->void:
	for i in 15:
		var x:=fposmod(i*361.+t*(41.+i*5.)*v,1970.)-321.
		luz(Vector2(x,y+42.*sin(t*.86+i*3.)),389.,cor,op*.5,.13+.07*(i%3))

func _ceu(k:=1.,foco:=Vector2(640,360))->void:
	camera(foco,k)
	imagem("limiar",CENTRO,SIZE)
	for p in [Vector2(60,458),Vector2(1224,458)]:luz(p,114.,CELESTE,.6+.14*sin(6.*t+p.x))
	luz(Vector2(640,361),281.,Color("ff9782"),.31+.19*cos(t*1.94),.25)
	_estrelas(.68)
	_vento(474,GELO,.12)
	volta()

func _parte_abissal(i:int,p:Vector2,h:float,r:=0.,cor:=BRANCO,flip:=false)->void:
	var uv:Rect2=PARTES[i]
	var v:=uv.size*h/uv.size.y
	em(p,1.,r)
	if flip:_espelhar()
	faixa("revelacao",Rect2(-v*.5,v),uv,cor)
	volta()

func _runa(p:Vector2,r:float,op:float,cor:Color)->void:
	luz(p,r*1.36,cor,.38*op)
	for k in 2:
		for i in 9:
			var a:float=t*(.31 if k==0 else -.16)+TAU*i/9.
			var raio:=r*(1.-.11*k)
			draw_arc(p,raio,a,a+.58,15,Color(cor,.69*op),3.2 if k==0 else 1.5,true)
			centelha(p+Vector2.from_angle(a-.06)*raio,8.+4.*sin(3.*t+i),op,cor,a)
	for i in 33:
		var dir:=Vector2.from_angle(TAU*i/33.+t*.17)
		draw_line(p+dir*r*.81,p+dir*r*(.88 if i%3==0 else .84),Color(cor,op*.69),2.,true)

func _corrompido(f:int,p:Vector2,h:float,raiva:float,acende:=0.,op:=1.)->Vector2:
	var olho:Vector2=p+[Vector2(-.144,-.29),Vector2(-.042,-.239),Vector2(.016,-.347)][f]*h
	_runa(p-Vector2(0,h*.07),h*.56,.48*op,VIOLETA.lerp(RUBRO,raiva))
	_parte_abissal(f,p,h,.022*sin(3.*t),Color(BRANCO,op))
	if f==0:
		for a in [-1.,1.]:luz(olho+Vector2(a*.033*h,0),h*.067,RUBRO,op*(.61+acende*.38))
	else:
		luz(olho,h*.22,RUBRO,op*(.55+acende*.31))
		centelha(olho,h*.103,acende*op,DOURADO,t*.23)
	luz(p,h*.72,Color("ff9684"),op*.56*acende)
	return olho

func _colossal(p:Vector2,h:float,ira:float,fogo:float,op:=1.)->Vector2:
	var olho:=p+Vector2(-.163,-.231)*h
	_runa(p+Vector2(-.06,-.06)*h,h*.49,.66*op,Color("ff348c"))
	luz(p,h,Color("780bad"),.38*op)
	for i in 2:
		var lado:float=-1. if i==0 else 1.
		var base:=p+Vector2(lado*(.55+.047*sin(t*2.3+i)),.24+.054*cos(t*2.63+i*3.))*h
		_parte_abissal(3,base,h*.61,.64*lado+.24*sin(t*1.74+i*3.),Color("bc96e7",op),i==1)
	imagem("colosso",p,Vector2(h*1.5,h),Color(BRANCO,op))
	for j in 2:luz(p+Vector2(-.236+.188*j,-.108-.061*j)*h,.065*h,RUBRO,.74*op)
	luz(olho,h*(.22+.14*ira),RUBRO,op*(.36+.3*fogo))
	luz(olho,h*.26,Color("ff2032"),op*(.38+.3*fogo),.09)
	centelha(olho,h*(.038+.102*fogo),op*(.5+.35*fogo),DOURADO,t*.92)
	luz(p+Vector2(-.164,.068)*h,h*.172,RUBRO,op*(.23+.19*cos(t*3.9)))
	return olho

func _pluma(p:Vector2,h:float)->void:
	luz(p,h*1.29,CELESTE,.62)
	luz(p,h*.82,Color("ffc428"),.59)
	_parte_abissal(5,p,h,.1*sin(t*3.))
	centelha(p+Vector2(.12,-.24)*h,h*.22,.91,BRANCO,t*3.)

func _amigo(i:int,p:Vector2,h:float,salto:=0.,flip:=false,giro:=0.)->void:
	var uv:Rect2=ELENCO[i]
	sombra(p,h*.56,.8)
	em(p+Vector2(0,salto),h/uv.size.y,giro)
	if flip:_espelhar()
	faixa("aliados",Rect2(-uv.size.x*.5,-uv.size.y,uv.size.x,uv.size.y),uv)
	volta()

func _ferrolho(f:float,quente:=false)->void:
	var largura:=f*171.
	var cor:=DOURADO if quente else VIOLETA
	imagem("ferro",Vector2(627,311.5),Vector2(1254,623),Color("ddd7f5"))
	if largura>.1:faixa("limiar",Rect2(627.-largura-1.,176,2.*largura+2.,342.),Rect2(836.-largura*1.35,312.,2.*largura*1.35,465.),Color("fee7d8") if quente else Color("655883"))
	for lado in [-1.,1.]:
		var w:=178.-largura
		var x:float=627.+largura*lado
		faixa("ferro",Rect2(x if lado>0. else 449.,176,w,342),Rect2(627. if lado>0. else 627.-w,176,w,342),Color("ddd7f5"))
		luz(Vector2(x,351),42.,cor,.55,5.)
		draw_line(Vector2(x,178),Vector2(x,517),Color(cor,.81),3.6,true)
		luz(Vector2(x,521),94.,cor,.7,.26)
		for j in 6:
			var a:=fposmod(j*.16+.39*t,1.)
			draw_circle(Vector2(x+lado*11.*sin(a*11+j),508.-a*334.),2.,Color(BRANCO,sin(a*PI)))
	for q in [Vector2(402,84),Vector2(852,84),Vector2(253,176),Vector2(1000,176)]:luz(q,117.,CELESTE,.47+.19*sin(10.*t+q.x))
	if quente:
		luz(Vector2(627,422),231*f,DOURADO,.48*f,1.55)
		luz(Vector2(625,542),415*f,DOURADO,.51*f,.21)
		for i in 11:
			var p:=Vector2(627,358)
			var dir:=Vector2.from_angle(.39+.233*i+.03*sin(t*3.4+i))
			var q:=p+dir*(471.+119.*cos(4.17*i))
			draw_colored_polygon(PackedVector2Array([p,q-42*dir.orthogonal(),q+42*dir.orthogonal()]),Color(DOURADO,(.056+.029*cos(i+3*t))*f))

func _fresta()->void:
	var u:=smoothstep(.24,2.61,t)
	var zoom:=1.11+.44*smoothstep(0.,3.32,t)
	var foco:=Vector2(627,301)
	if t>=3.36:
		zoom=1.49+.28*smoothstep(3.36,4.94,t)
		foco=Vector2(457+36*smoothstep(3.36,4.95,t),337)
	if t>=5.03:
		zoom=1.29+.2*smoothstep(5.,7.74,t)
		foco=Vector2(543.+84.*smoothstep(5.02,6.81,t),373.)
	camera(foco,zoom,choque(7.08,.52,11.)+choque(.68,.38,5.),.008*sin(t*1.2))
	_ferrolho(.46*(1.-smoothstep(6.56,7.08,t)))
	if t<3.36:
		var p:=Vector2(627.+36.*sin(u*PI),296.+40.*u-63.*sin(u*PI))
		var op:=1.-smoothstep(2.05,2.67,t)
		em(p,.341-.314*u,.06*sin(t*4.)-.6*u)
		imagem("vulto",Vector2.ZERO,Vector2(1672,941),Color(BRANCO,op))
		for lado in [-1,1]:luz(Vector2(-12+lado*29,-181),49,RUBRO,op*.9,.69)
		volta()
		_particulas(p,t-1.82,36,VIOLETA,29,206)
		var voo:=smoothstep(1.04,3.49,t)
		_bird(Vector2(26.+526.*voo,446.-146.*voo-184.*sin(PI*voo)),182.-85.*voo,false,.39*sin(4.*voo))
	elif t<5.03:
		var k:=smoothstep(3.36,5.2,t)
		_bird(Vector2(498+137*k,311+59*k-47*sin(PI*k)),127.-78.*k,false,.24)
	else:
		var k:=clampf((t-5.03)/1.69,0.,1.)
		var salto:=smoothstep(5.62,6.64,t)
		var pe:=Vector2(44.+587.*k,587.-86.*salto)
		if t<5.6:_bird(Vector2(620+19.*k,337.-49.*k),52.-99.*k,false,.12,1.-smoothstep(5.03,5.55,t))
		if k<.988:
			var h:=169.-99.*salto
			sombra(pe,h*.62,.56*(1.-salto))
			ator("esqueleto",pe-Vector2(0,139.*sin(PI*salto)),h,fposmod(57*k,36.),Color(BRANCO,1.-smoothstep(.87,.99,k)),.09-.3*sin(PI*salto))
		_particulas(Vector2(626,411),t-7.08,64,DOURADO,310,346)
		_onda_luz(Vector2(627,362),t-7.08,VIOLETA,1.11,.78)
	volta()
	if t>=3.36 and t<5.03:_ator("lia",3,236.+75.*smoothstep(3.36,4.19,t),584.,711.,-.025)
	chuva(90,1.55,.32,.21)
	_clarear(.68,.46,.085)
	_clarear(7.08,.63,.1,Color("ffdcff"))

func _trio()->void:
	var k:=smoothstep(10.47,15.25,t)
	camera(Vector2(580.,331.),2.01+k*.47)
	imagem("ferro",Vector2(627,311.5),Vector2(1254,623),Color("896aa2"))
	volta()
	if t<10.47:
		_ator("coro",2,519.+68.*smoothstep(7.79,10.37,t),599.+35.*(t-7.79),716.,-.025)
		chuva(76,1.31,.17,.13)
	elif t<15.25:
		draw_rect(TELA,Color("13042a",.49))
		var p:=Vector2(868.-43.*k,314.+52.*cos(t*3.41))
		luz(p,239.,CELESTE,.41)
		_bird(p,233.-23.*k,true,.076*sin(t*3.))
		_ator("ossos",3 if t<12.92 else 0,456.-34.*k,537.+99.*k,689.,.031,false,Color("baa9ea"))
	else:
		k=smoothstep(15.25,18.09,t)
		_ator("coro",2 if t<16.2 else 0,592.+243.*k,682.-194.*k,718.-23.*k,.009,true)
		for i in 3:
			var u:=smoothstep(16.03+.28*i,16.92+.28*i,t)
			_amigo(i,Vector2(-231.+(678.-173.*i)*u,592.-26.*i),178.+28.*i,-12.*sin(PI*u))
		chuva(51,1.1,.17,.14)

func _mutirao()->void:
	var u:=smoothstep(18.09,20.41,t)
	var abre:=.11*smoothstep(20.41,20.79,t)+.89*smoothstep(20.85,23.27,t)
	var f:=Vector2(571.+18.*cos(t*1.3),401.-29.*abre)
	var k:=1.26+.21*u-.34*abre
	if t<20.41:
		f=Vector2(460.+203.*u,423.)
		k=1.78
	camera(f,k,choque(18.74,.33,4.)+choque(19.55,.31,6.)+choque(20.41,.46,12.)+choque(23.01,.5,9.))
	_ferrolho(abre,true)
	for lado in [-1.,1.]:
		var x:float=627.+lado*(96.+171.*abre)
		var ponta:=Vector2(x+lado*(174. if lado<0 else 59.),440.)
		for i in 3:draw_polyline(PackedVector2Array([Vector2(x,340),Vector2(x,440),ponta]),[CARVAO,Color("ac6a43"),DOURADO][i],[22.,16.,3.][i],true)
		draw_circle(Vector2(x,340),24.,CARVAO)
		draw_circle(Vector2(x,340),18.,Color("bd7849"))
		centelha(Vector2(x,340),16.,1.,DOURADO,t*.54)
	for j in 3:
		var dir:=1. if j==1 else -1.
		var x:float=627.+[-147.,153.,-260.][j]+dir*171.*abre
		var y:=440.+(10 if j==2 else -6)
		draw_rect(Rect2(x-9,y-63,18,126),Color("1b0a21"))
		draw_rect(Rect2(x-6,y-60,12,120),Color("c58355"))
		for lado in [-1,1]:
			var q:=Vector2(x,y+lado*55.)
			draw_circle(q,11.,Color("af6743"))
			draw_circle(q,6.,DOURADO)
			luz(q,41.,DOURADO,u*.78)
		var pe:=Vector2(627+dir*(171.*abre+70.+(120 if j==2 else 0)),529.+11.*j)
		var passo:=sin(9.*PI*abre+j*.34)*sin(PI*abre)
		_amigo(j,pe+Vector2(3.*passo,0),156. if j!=1 else 171.,-5.*absf(passo),dir<0.,dir*(.044*u*(1.-abre)+.009*cos(t*7.)))
		_particulas(pe,t-20.45-j*.13,18,DOURADO,441.,216.)
	volta()
	chuva(67,1.29,.23,.14*(1.-abre))
	_clarear(20.41,.39,.1,DOURADO)
	draw_rect(TELA,Color("ffffec",smoothstep(22.83,23.43,t)))

func _abraco(k:float)->void:
	_ceu(1.47-.21*k,Vector2(672.-54.*k,351))
	draw_rect(TELA,Color("150c3f",.25))
	luz(Vector2(603,336),477.,DOURADO,.49)
	_amigo(5,Vector2(641.+27.*sin(t*1.64),674.+7.*sin(t*3.7)),576.-110.*k,0.,false,.041*sin(t*1.64))
	var a:=smoothstep(.02,.71,k)
	_bird(Vector2(1166.-976.*a,213.-86.*sin(a*PI)+26.*cos(t*3.3)),185.-52.*a,a<.997)
	_estrelas(.57,true)

func _encontro_portao()->void:
	var u:=clampf((t-23.43)/2.21,0.,1.)
	var s:=smoothstep(23.43,26.46,t)
	camera(Vector2(640,362.+68.*s),1.+s*.27)
	_ceu()
	_bird(Vector2(756.+225.*sin(t*1.56),246.+53.*cos(t*2.1)),177.,cos(t*1.56)<0.)
	var dist:=474.*u
	for i in 2:
		var xy:=Vector2(81+dist if i==0 else 1199-dist,610.-14.*u)
		if t<25.07:
			em(xy,1.)
			if i==1:_espelhar()
			_anda_horda(i==1,Vector2.ZERO,184.,true,dist)
			volta()
		elif t<25.63:
			var j:=sin(PI*smoothstep(25.07,25.63,t))
			_amigo(3+i,xy,202.+19.*j,-73.*j)
	if t>=25.63:
		_amigo(5,Vector2(640,596),238.-23.*sin(PI*smoothstep(25.63,25.98,t)))
		_pouso(Vector2(640,594),25.63)
		_particulas(Vector2(633,450),t-25.63,46,DOURADO,123.,237.)
	volta()
	_clarear(23.43,1.,.37,Color("ffffec"))
