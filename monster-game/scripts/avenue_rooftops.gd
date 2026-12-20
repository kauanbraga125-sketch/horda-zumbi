extends RefCounted
## Cenas da Rua do Cinema. A distância das fachadas conduz as ações grandes
## e o relógio só move os detalhes cíclicos. Não há objetos de colisão aqui.

# A aranha desce dois vãos depois da freada do coelho.
const SPAN := 6
const KNOT := 16.0 / 24.0
const PACE := 261.0
const PAPER := Color("f0e3de")
const SHADOW := Color("211322")
const GOLD := Color("fbc367")
const MINT := Color("6dffde")

# Os pivôs estão em coordenadas da própria folha. O desenho de cada pose
# pode assim mudar de tamanho sem afastar mãos, cordas ou patas do apoio.
const SPIDER := [Rect2(44,0,268,340),Rect2(369,0,346,360),Rect2(736,0,340,374),Rect2(1091,0,357,376)]
const BURGLAR := [Rect2(3,412,355,229),Rect2(365,404,357,312),Rect2(725,405,356,298),Rect2(1092,379,346,309)]
const BELLHOP := [Rect2(46,721,201,365),Rect2(416,720,270,345),Rect2(743,720,324,350),Rect2(1176,723,210,323)]
const BROOM := [Rect2(15,39,346,275),Rect2(367,12,345,303),Rect2(714,27,373,285),Rect2(1103,0,345,360)]
const RUG := [Rect2(1,378,357,309),Rect2(364,373,356,315),Rect2(729,382,354,298),Rect2(1089,365,359,324)]
const PARASOL := [Rect2(5,711,338,371),Rect2(383,719,315,367),Rect2(731,718,338,368),Rect2(1117,708,303,375)]
const DISC := [Rect2(5,24,351,302),Rect2(365,18,354,308),Rect2(727,18,355,308),Rect2(1088,10,356,316)]
const COW := [Rect2(10,413,342,292),Rect2(397,386,315,321),Rect2(769,368,286,312),Rect2(1103,352,335,311)]
const PUG := [Rect2(1,787,357,248),Rect2(364,786,353,249),Rect2(725,770,360,270),Rect2(1087,773,361,277)]
const HANDS := [Vector2(184,746),Vector2(539,747),Vector2(889,748),Vector2(1241,748)]
const HARNESS := [Vector2(182,477),Vector2(543,481),Vector2(906,478),Vector2(1252,482)]
const TIE := [Vector2(181,10),Vector2(544,10),Vector2(908,10),Vector2(1269,10)]

func pose(c:Node2D,atlas:Texture2D,rect:Rect2,pivot:Vector2,at:Vector2,k:float,angle:=0.,tint:=PAPER) -> void:
	c.draw_set_transform(at,angle)
	c.draw_texture_rect_region(atlas,Rect2((rect.position-pivot)*k,rect.size*k),rect,tint)
	c.draw_set_transform(Vector2.ZERO)

func gleam(a,c:Node2D,p:Vector2,size:float,hue:Color) -> void:
	if size<.5:return
	a.glow(c,p,size*5,size*4,hue,.53)
	var corners:=PackedVector2Array()
	for i in 8:
		corners.append(p+Vector2.from_angle(i*PI/4.)*size*(.26 if i%2 else 1.))
	c.draw_colored_polygon(corners,hue.lightened(.41))

func haze(art,c:Node2D,view:Rect2,d:float,t:float) -> void:
	# A mesma textura contínua da capela, em três planos atrás dos atores.
	# A faixa mais baixa termina na sarjeta, antes do trânsito e da horda.
	var clip:=Vector2(view.position.x,view.end.x)
	var fog=art.chapel_fog
	fog.paint_cloud(art,c,clip,14.+8.*sin(.39*t),Vector2(1690,305),
		d*.80+t*11.,Color("92abe2",.135))
	fog.paint_cloud(art,c,clip,251.+8.*sin(.55*t),Vector2(1372,183),
		d*.94-9.*t+251.,Color("9d94cc",.15))
	fog.paint_cloud(art,c,clip,352.+4.*sin(t*.68),Vector2(925,104),
		d+14.*t,Color("a1cfde",.21))

func paint(a,c:Node2D,view:Rect2,d:float,w:float,t:float) -> void:
	var left:=view.position.x-240.
	var right:=view.end.x+240.
	var clock_x:=w+1475.-d
	if clock_x>left and clock_x<right: big_clock(a,c,Vector2(clock_x,143.),t)
	var display_x:=4.*w+443.-d
	if display_x>left and display_x<right: museum(a,c,display_x,t)
	var cafe_x:=6.*w+171.-d
	if cafe_x>left-550. and cafe_x<right+550.: visitors(a,c,cafe_x,t)
	# Cada passagem fica em uma única quadra, mesmo quando a fachada se repete.
	carpet(a,c,d,t,left,right)
	wizard(a,c,d,t,left,right)
	goose(a,c,d,t,left,right)
	rescue(a,c,7.*w+787.-d,t,left,right)

func spider(a,c:Node2D,knot:Vector2,t:float) -> void:
	var u:=(994.-knot.x)/456.
	var drop:=smoothstep(-.04,.58,u)*(1.-smoothstep(1.98,2.56,u))
	var stretch:=12.+drop*57.+sin(13.*u)*exp(-3.6*absf(u-.6))*11.
	var tilt:=.15*sin(6.*u+.4)+.03*cos(3.2*t)
	var end:=knot+Vector2(0,stretch).rotated(tilt)
	var frame:=0 if u<.56 or u>2.21 else (1 if u<.98 else (2 if u<1.51 else 3))
	c.draw_line(knot,end,SHADOW,3.,true)
	c.draw_line(knot,end,Color("e8e1ff"),1.3,true)
	c.draw_circle(knot,4.,SHADOW,true,-1,true)
	c.draw_circle(knot,2.45,Color("eed9d1"),true,-1,true)
	var dew:=end.lerp(knot,.43+.20*sin(4.*t))
	gleam(a,c,dew,3.+sin(t*4.3),Color("d6efff"))
	a.glow(c,end+Vector2(0,60),140,114,Color("f8ac79"),.20)
	pose(c,a.tex.fios,SPIDER[frame],TIE[frame],end,.30,tilt*.61,Color("f8dedd"))
	for i in 3:
		var v:=(u-1.02-i*.13)/.77
		if v<0. or v>=1.:continue
		var p:=end+Vector2(9.+v*(43.+14.*i),69.-70.*v+sin(v*6+i)*7.)
		var size:=6.6*sin(PI*v)
		if size<.6:continue
		a.glow(c,p,size*5.,size*5.,Color("ff326c"),.7)
		c.draw_set_transform(p,.19-.5*v,Vector2.ONE*size)
		c.draw_colored_polygon(PackedVector2Array([Vector2(-1,0),Vector2(-1,-.62),
			Vector2(-.52,-.91),Vector2(0,-.52),Vector2(.55,-.91),Vector2(1,-.62),
			Vector2(1,0),Vector2(0,1)]),Color("ff6c91"))
		c.draw_set_transform(Vector2.ZERO)

func big_clock(a,c:Node2D,p:Vector2,t:float) -> void:
	var u:=(952.-p.x)/PACE
	# Engaste de latão preso à fachada da relojoaria.
	a.glow(c,p,256,242,Color("f4994c"),.31)
	for side in [-1.,1.]:
		var bracket:=p+Vector2(side*58.,0.)
		c.draw_line(bracket,bracket-Vector2(0,80),SHADOW,8.)
		c.draw_line(bracket,bracket-Vector2(0,80),Color("8c5840"),2.)
		c.draw_circle(bracket-Vector2(0,80),5.,GOLD)
	for i in 5:
		c.draw_circle(p,67.-i*3.,[SHADOW,Color("956041"),GOLD,Color("603727"),Color("f4d696")][i],true,-1,true)
	for i in 60:
		var axis:=Vector2.from_angle(i*TAU/60.)
		c.draw_line(p+axis*52.,p+axis*(43. if i%5==0 else 49.),SHADOW,3.1 if i%5==0 else 1.1,true)
	c.draw_arc(p,37.,0.,TAU,48,Color("a55d35"),1.4,true)
	c.draw_line(p,p+Vector2(-19,-27),SHADOW,6.,true)
	var slip:=smoothstep(.92,1.36,u)
	var give:=smoothstep(2.37,2.76,u)
	var angle:=-.72+.14*u+.76*slip+.67*give+.15*sin(14.*u)*exp(-2.9*absf(u-1.36))
	var tip:=p+Vector2.from_angle(angle)*52.
	c.draw_line(p-(tip-p)*.27,tip,SHADOW,6.4,true)
	c.draw_line(p,tip,Color("805040"),2.,true)
	c.draw_circle(p,7.8,SHADOW,true,-1,true)
	c.draw_circle(p,4.5,GOLD,true,-1,true)
	var k:=posmod(floori(u*2.3),2) if u<1.08 else (2 if u<2.52 else 3)
	var sway:=.14*sin(7.2*u)+.32*sin(7.*(u-1.1))*exp(-1.4*absf(u-1.26))
	pose(c,a.tex.fios,BELLHOP[k],HANDS[k],tip,.322,sway,Color("e9d6d4"))
	gleam(a,c,p+Vector2(-44,-43),5.+4.*sin(3.*t),GOLD)

# Cada voo tem sua própria velocidade em relação à fachada. As janelas de
# desenho incluem as extremidades das asas, dos rastros e das capas.
func carpet(a,c:Node2D,d:float,t:float,left:float,right:float) -> void:
	var u:=(d-3275.)/PACE
	var x:=411.-435.*u
	if x<left or x>right:return
	var kick:=smoothstep(.29,.77,u)
	var surge:=sin(PI*kick)
	var at:=Vector2(x,154.+10.*sin(3.75*u)-19.*surge+5.*kick)
	var k:=0 if u<-.78 else (1 if u<-.04 else (2 if u<.47 else 3))
	var pitch:=.065*sin(u*3.75)-.095*surge
	for i in 10:
		var v:=fposmod(t*1.48+i*.227,1.)
		var p:=at+Vector2(61.+133.*v,44.+(i%4-2)*10.*v+8.*sin(5.*v-u*3.))
		gleam(a,c,p,4.2*(1.-v),GOLD if i%2==0 else MINT)
	if k>=2:
		var smoke:=at+Vector2(-47.,-14.-kick*42.)
		a.glow(c,smoke,161,119,MINT,.42*(1.-kick))
		for i in 6:
			var v:=clampf(u*1.3-i*.06,0.,1.)
			var dot:=smoke+Vector2((41.+8.*i)*v+13.*sin(6.*v+i),-36.*v)
			gleam(a,c,dot,6.*sin(v*PI),MINT)
	pose(c,a.tex.voos,RUG[k],RUG[k].get_center(),at,.397,pitch,Color("e8d9dc"))

func wizard(a,c:Node2D,d:float,t:float,left:float,right:float) -> void:
	var u:=(d-5112.)/PACE
	var x:=452.-444.*u
	if x<left or x>right+100.:return
	var dive:=smoothstep(.23,.88,u)
	var center:=Vector2(x,159.+10.*cos(4.3*u)+25.*dive)
	var k:=0 if u<-.68 else (1 if u<-.05 else (2 if u<.43 else 3))
	var chase:=smoothstep(-1.44,.21,u)
	var escape:=smoothstep(.19,.82,u)
	var orb:=center+Vector2(-151.+78.*chase-128.*escape,-7.-19.*chase-48.*escape+7.*sin(8.*u))
	a.glow(c,orb,82,67,Color("ffb32e"),.69)
	for side in [-1.,1.]:
		c.draw_set_transform(orb+Vector2(6.*side,-1.),side*(-.57+.59*sin(t*29.)),Vector2(side,1.))
		for feather in 3:
			var end:=Vector2(23.-feather*4,-6.+feather*5)
			c.draw_line(Vector2.ZERO,end,SHADOW,5.,true)
			c.draw_line(Vector2.ZERO,end,Color("f4edcf"),2.8,true)
		c.draw_set_transform(Vector2.ZERO)
	c.draw_circle(orb,10.,SHADOW,true,-1,true)
	c.draw_circle(orb,8.,Color("c07a22"),true,-1,true)
	c.draw_circle(orb-Vector2(1.6,1.5),6.4,Color("ffde6f"),true,-1,true)
	gleam(a,c,orb-Vector2(3,3),4.+1.7*cos(16.*t),Color("fff6c1"))
	for i in 9:
		var v:=fposmod(t*2.25+i*.33,1.)
		var trail:=center+Vector2(59.+101.*v,43.+(i%3-1)*13.*v-20.*v*dive)
		gleam(a,c,trail,4.*(1.-v),Color("a5cefe"))
	var broom_pivot:=[Vector2(185,225),Vector2(535,228),Vector2(892,224),Vector2(1262,237)]
	pose(c,a.tex.voos,BROOM[k],broom_pivot[k],center+Vector2(0,28),.414,.077*sin(3.6*u)-.28*dive)

func goose(a,c:Node2D,d:float,t:float,left:float,right:float) -> void:
	var u:=(d-7516.)/PACE
	var gust:=smoothstep(-.43,.38,u)
	var x:=331.-394.*u+207.*gust
	if x<left or x>right:return
	var k:=0 if u<-.61 else (1 if u<-.12 else (2 if u<.46 else 3))
	var at:=Vector2(x,155.+7.*sin(3.1*u)-26.*sin(gust*PI)+138.*smoothstep(.38,1.98,u))
	var angle:=.105*sin(u*5.)+.35*sin(gust*PI)-gust*.18
	for i in 8:
		var v:=(u+.09-.064*i)/1.22
		if v<0. or v>1.:continue
		var p:=Vector2(x+26.+v*(98.+i*13.),171.+v*(49.+i*6.)+12.*sin(i+v*10.))
		var dir:=Vector2.from_angle(12.*v+i)
		c.draw_line(p-dir*6.,p+dir*6.,Color("efecd8",1.-v),3.3,true)
	pose(c,a.tex.voos,PARASOL[k],PARASOL[k].get_center(),at,.335,angle)

func museum(a,c:Node2D,x:float,t:float) -> void:
	# A garra e a pedra se encontram no mesmo ponto antes do disparo do alarme.
	var u:=(971.-x)/PACE
	var descend:=smoothstep(.16,1.54,u)
	var panic:=smoothstep(2.34,2.78,u)
	var lift:=smoothstep(2.49,3.74,u)
	var grab:=u>=1.94
	var k:=0 if u<1.14 else (1 if not grab else (2 if u<2.44 else 3))
	var swing:=(1.-descend)*17.*sin(u*4.1)+22.*sin(8.*u)*lift
	var ring:=Vector2(x-28.,26.)
	var clip:=ring+Vector2(swing,48.+172.*descend-346.*lift)
	var gem:=Vector2(x,312.)
	var signal_light:=Color("ff4633") if grab else MINT
	var alarm:=.6+.3*cos(21.*t) if grab else .27
	var shelf:=Vector2(x,327.)
	# Vitrine sobre o vão escuro da loja, com dois suportes e luminária.
	c.draw_rect(Rect2(x-71,327,142,12),SHADOW)
	c.draw_rect(Rect2(x-68,327,136,4),Color("c1915c"))
	c.draw_rect(Rect2(x-47,319,94,8),Color("6e2440"))
	for side in [-1.,1.]:
		var wall:=shelf+Vector2(side*62.,3.)
		c.draw_line(wall,wall+Vector2(-19.*side,31.),SHADOW,6.)
		c.draw_line(wall,wall+Vector2(-19.*side,31.),Color("bc8447"),2.)
		c.draw_circle(wall,5.,Color("e6ae62"))
		a.glow(c,wall,95.,83.,signal_light,alarm)
		c.draw_circle(wall,3.,signal_light)
	if not grab:
		a.glow(c,gem,98,63,MINT,.44)
		c.draw_colored_polygon(PackedVector2Array([gem+Vector2(-16,-4),gem+Vector2(-8,-11),
			gem+Vector2(9,-11),gem+Vector2(16,-4),gem+Vector2(0,10)]),Color("0fc6b5"))
		c.draw_line(gem-Vector2(15,4),gem+Vector2(15,-4),Color("c5fff7"),2.3)
		c.draw_line(gem-Vector2(7,4),gem+Vector2(0,10),Color("9bfff7"),1.6)
		gleam(a,c,gem+Vector2(7,-8),5.+3.*sin(t*9.),MINT)
	if clip.y< -112.:return
	c.draw_line(ring,clip,Color("0f0d19"),4.2,true)
	c.draw_line(ring+Vector2(1,0),clip+Vector2(1,0),Color("a6b4bf"),1.35,true)
	c.draw_circle(ring,6.,SHADOW)
	c.draw_circle(ring,3.5,GOLD)
	pose(c,a.tex.fios,BURGLAR[k],HARNESS[k],clip,.392,.17*panic*sin(u*11.)+.002*swing)


func visitors(a,c:Node2D,x:float,t:float) -> void:
	var u:=(966.-x)/PACE
	var arrive:=smoothstep(-.85,.72,u)
	var light:=smoothstep(1.,1.36,u)*(1.-smoothstep(2.88,3.26,u))
	var lift:=smoothstep(1.42,2.78,u)
	var end:=smoothstep(3.02,4.09,u)
	var board:=smoothstep(2.57,3.04,u)
	var panic:=u>2.47
	# A nave passa por baixo do cabo e foge pela lateral, livre das falas.
	var nozzle:=Vector2(x+441.*(1.-arrive)-1192.*end,
		331.+3.*sin(6.4*t)-182.*(1.-arrive)-18.*lift-27.*end)
	var spot:=Vector2(x,428.)
	if u>4.09:return
	var k:=0 if u<.53 else (1 if u<1.18 else (2 if not panic else 3))
	var cow_frame:=0 if u<.68 else (1 if u<1.58 else (2 if u<2.04 else 3))
	var hue:=MINT if not panic else Color("ff7554")
	var width:=70.*light
	if light>0.:
		c.draw_polygon(PackedVector2Array([nozzle+Vector2(-12,-7),nozzle+Vector2(12,-7),
			spot+Vector2(width,0),spot+Vector2(-width,0)]),
			PackedColorArray([Color(MINT,.56*light),Color(MINT,.56*light),Color(MINT,.05*light),Color(MINT,.05*light)]))
		a.glow(c,spot,192.,41.,MINT,.78*light)
		for i in 9:
			var v:=fposmod(t*1.14+i*.213,1.)
			var p:=spot.lerp(nozzle,v)+Vector2(sin(i*31.+t*3.)*width*(1.-v)*.78,0)
			gleam(a,c,p,3.8*sin(v*PI)*light,MINT)
	if board<1.:
		a.street.under(a,c,spot,91.-45.*lift,.74*(1.-board))
		var center:=spot-Vector2(0,37.)
		var body:=center.lerp(nozzle,.56*lift+.44*board)+Vector2(sin(t*7.)*lift*7.,0.)
		var scale:=.283*(1.-lift*.33)*(1.-board*.90)
		pose(c,a.tex.resgate,COW[cow_frame],COW[cow_frame].get_center(),body,scale,
			lift*(u*2.95-5.8),Color("efdfda",1.-board))
	a.glow(c,nozzle,174.,56.,hue,.63)
	var tilt:=.046*sin(6.*t)+.22*(1.-arrive)-.45*end
	pose(c,a.tex.resgate,DISC[k],DISC[k].get_center()+Vector2(0,142),nozzle,.317,tilt)
	for j in 3:
		var glow_at:=nozzle+Vector2((j-1)*35.,-16.).rotated(tilt)
		a.glow(c,glow_at,37.,31.,hue,.4+.33*sin(t*12.+j*2.))

# Usamos o contorno do próprio gato da terceira pose para que o resgate
# termine exatamente com o mesmo desenho no colo do cachorro.
const KITTEN := [
	Vector2(962,915),Vector2(971,909),Vector2(988,911),Vector2(985,894),
	Vector2(996,878),Vector2(1005,855),Vector2(1026,867),Vector2(1042,875),
	Vector2(1079,879),Vector2(1075,902),Vector2(1062,915),Vector2(1055,929),
	Vector2(1041,937),Vector2(1042,974),Vector2(1050,995),Vector2(1024,1014),
	Vector2(1008,1011),Vector2(1009,998),Vector2(976,996),Vector2(964,979),
	Vector2(972,970),Vector2(994,966),Vector2(1007,953),Vector2(1001,938),
	Vector2(978,924),Vector2(963,928)]
const CATCH := Vector2(1019,930)

func clothesline(c:Node2D,x:float,u:float,t:float) -> Vector2:
	# Os ganchos ficam nos dois lados da viela ao lado do cinema.
	var v:=maxf(0.,u+.84)
	var sag:=9.+10.*(1.-smoothstep(0.,.17,v))-6.*sin(23.*v)*exp(-5.*v)
	var pin:=Vector2(x-19.,130.+sag)
	for side in [-1.,1.]:
		var hook:=Vector2(x-10.+side*74.,130.)
		var rope:=PackedVector2Array()
		for j in 13:
			var fraction:=j/12.
			rope.append(pin.lerp(hook,fraction)+Vector2(0,sag*fraction*(1.-fraction)*.65))
		c.draw_polyline(rope,SHADOW,3.7,true)
		c.draw_polyline(rope,Color("cca785"),1.4,true)
		c.draw_circle(hook,4.,SHADOW)
		c.draw_circle(hook,2.,GOLD)
		for j in 2:
			var pivot:=rope[7+3*j]
			c.draw_set_transform(pivot,.23*sin(3.9*t+side+j)+.27*exp(-4.*v)*sin(19.*v))
			var cloth:=Color("a6536e") if side<0. else Color("8187af")
			c.draw_rect(Rect2(-6,0,12,20),SHADOW)
			c.draw_rect(Rect2(-6,14,17,8),SHADOW)
			c.draw_rect(Rect2(-5,0,10,19),cloth)
			c.draw_rect(Rect2(-5,15,15,6),cloth)
			c.draw_rect(Rect2(-5,3,10,3),Color("ded5b9"))
			c.draw_rect(Rect2(-1,-4,3,7),Color("db9850"))
			c.draw_set_transform(Vector2.ZERO)
	return pin

func rescue(a,c:Node2D,ledge:float,t:float,left:float,right:float) -> void:
	var u:=(431.-ledge)/PACE
	if ledge>right or (ledge<left and u>2.9):return
	var fall:=clampf((u+.84)/.84,0.,1.)
	var pin:=Vector2(ledge-19,149)
	if ledge>left:pin=clothesline(c,ledge,u,t)
	var tilt:=-.46*sin(PI*fall)+.125*cos(t*9.)*(1.-fall)
	var kitten:=pin.lerp(Vector2(ledge-19,149),smoothstep(0.,.17,fall))
	kitten+=Vector2(19.,7.).rotated(tilt)+Vector2(0,126.*fall*fall)
	if u<0. and ledge>left and ledge<right:
		var uv:=PackedVector2Array()
		var shape:=PackedVector2Array()
		var size:Vector2=a.tex.resgate.get_size()
		for point:Vector2 in KITTEN:
			uv.append(point/size)
			shape.append((point-CATCH)*.448)
		c.draw_set_transform(kitten,tilt)
		c.draw_polygon(shape,PackedColorArray([PAPER]),uv,a.tex.resgate)
		c.draw_set_transform(Vector2.ZERO)
	var center:=Vector2(382.+521.*u,293.-126.*pow(minf(1.,absf(u*.87)),2.))
	if center.x<left or center.x>right:return
	var k:=0 if u<-.42 else (1 if u<0. else (2 if u<.51 else 3))
	var pitch:=clampf(-.45*u,-.44,.41)
	var pivot:=[Vector2(182,906),Vector2(542,907),Vector2(910,906),Vector2(1260,911)]
	for j in 7:
		var v:=fposmod(t*2.1+.143*j,1.)
		var at:=center+Vector2(-67.-v*119.,-24.+5.*j+22.*v*u).rotated(pitch)
		a.glow(c,at,63.+v*57.,11.+9.*v,Color("ab84e5"),.33*(1.-v))
	if absf(u)<.22:
		for i in 7:
			gleam(a,c,center+Vector2(51,1)+Vector2.from_angle(i*TAU/7.)*(29.+absf(u)*142.),7.*(1.-absf(u)/.22),GOLD)
	pose(c,a.tex.resgate,PUG[k],pivot[k],center,.448,pitch)
