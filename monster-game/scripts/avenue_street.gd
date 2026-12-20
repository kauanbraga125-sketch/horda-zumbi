extends RefCounted
## Rua do Cinema. Os desenhos ficam na camada do cenário e não criam colisões.
const HORIZON := 446.
const NEAR := 575.
const EDGE := .57
const PIVOT := 640.
const TILE := 946.
const WALK := 433.
const TRACKS := 8
const PARCHMENT := Color("ede0d5")
const NIGHT := Color("c8c6de")
const GROUND := Color("0d0819")
const HARE := [Rect2(34,47,296,279),Rect2(394,82,294,244),Rect2(756,55,296,269),Rect2(1105,32,313,265)]
const RIDER := [Rect2(34,386,310,302),Rect2(383,380,327,313),Rect2(723,377,364,297),Rect2(1119,380,310,312)]
const HEIST := [Rect2(14,736,316,306),Rect2(376,763,313,283),Rect2(739,738,319,310),Rect2(1104,736,329,310)]
const TV := [Rect2(28,19,303,332),Rect2(391,19,303,332),Rect2(752,19,303,332),Rect2(1105,19,332,352)]
const BOOK := [Rect2(30,429,306,258),Rect2(391,398,305,289),Rect2(732,398,333,289),Rect2(1073,386,375,301)]
const OWL := [Rect2(4,718,339,346),Rect2(346,793,378,261),Rect2(724,798,346,278),Rect2(1084,772,364,282)]
const COUNT := [Rect2(27,29,316,326),Rect2(366,26,351,329),Rect2(720,23,368,332),Rect2(1089,22,346,333)]
const BOX := [Rect2(12,410,338,283),Rect2(374,401,326,292),Rect2(717,370,336,323),Rect2(1072,412,367,281)]
const POP := [Rect2(34,733,312,331),Rect2(376,710,292,354),Rect2(691,697,362,367),Rect2(1071,763,356,301)]

static func depth(y:float) -> float:
	return lerpf(EDGE,1.,clampf((y-HORIZON)/(NEAR-HORIZON),0,1))

# A borda oposta acompanha as lojas. O primeiro plano acompanha a horda.
static func project(x:float,y:float) -> Vector2:
	return Vector2(PIVOT+(x-PIVOT)*depth(y),y)

func road(a,c:Node2D,view:Rect2,d:float,freeway:bool) -> void:
	var far:float=(view.position.x-PIVOT)/EDGE+PIVOT+d
	var end:float=(view.end.x-PIVOT)/EDGE+PIVOT+d
	var first:=floori(far/TILE)
	var last:=floori(end/TILE)
	var base:=Color("d4d8f1") if freeway else Color("e0ddef")
	var road_tex:Texture2D=a.tex.asfalto
	c.draw_rect(Rect2(view.position.x-4,HORIZON-1,view.size.x+8,NEAR-HORIZON+6),Color("171725"))
	for j in TRACKS:
		var u:=float(j)/TRACKS
		var v:=float(j+1)/TRACKS
		var y:=lerpf(HORIZON,NEAR,u)
		var z:=lerpf(HORIZON,NEAR,v)
		var t1:=u/(.82+.18*u)
		var t2:=v/(.82+.18*v)
		var coords:=PackedVector2Array([Vector2(.09,t1),Vector2(.91,t1),Vector2(.91,t2),Vector2(.09,t2)])
		var tone:=PackedColorArray([base.lerp(Color("c0b9d1"),v*.58)])
		for i in range(first,last+1):
			var x:=i*TILE-d
			var poly:=PackedVector2Array([project(x,y),project(x+TILE,y),project(x+TILE,z),project(x,z)])
			c.draw_polygon(poly,tone,coords,road_tex)
	# A tinta das faixas usa a mesma projeção do asfalto.
	for i in range(floori((far-526.)/4340.),ceili((end+180.-526.)/4340.)):
		var center:=526+i*4340.-d
		if center<far-200 or center>end+200:continue
		for j in 5:
			var y:=469.+j*14.+.57*j*j
			var z:=y+6.6+j*.34
			var paint:=Color("bcb0a1",.18+j*.014)
			for part:Vector2 in [Vector2(-130.,-24.+j*7.),Vector2(-20.+j*7.,125.)]:
				var l:=center+part.x
				var r:=center+part.y
				c.draw_colored_polygon(PackedVector2Array([project(l,y),project(r,y),project(r-2,z),project(l+2,z)]),paint)
	c.draw_rect(Rect2(view.position.x-2,570,view.size.x+4,5),Color("0a081735"))

func pose(c:Node2D,texture:Texture2D,src:Rect2,foot:Vector2,k:float,angle:=0.,tint:=NIGHT,part:=1.,stretch:=Vector2.ONE) -> void:
	if part<=0.:return
	var area:=Rect2(src.position,Vector2(src.size.x,src.size.y*part))
	var extent:=area.size*k
	c.draw_set_transform(foot,angle,stretch)
	c.draw_texture_rect_region(texture,Rect2(Vector2(-extent.x*.5,-extent.y),extent),area,tint)
	c.draw_set_transform(Vector2.ZERO)

func under(a,c:Node2D,p:Vector2,w:float,alpha:=1.) -> void:
	a.glow(c,p,w*1.55,21,GROUND,.93*alpha)
	c.draw_set_transform(p,0,Vector2(1,.074))
	c.draw_circle(Vector2.ZERO,w*.46,Color(GROUND,.88*alpha),true,-1,true)
	c.draw_set_transform(Vector2.ZERO)

func paint(a,c:Node2D,view:Rect2,d:float,w:float,t:float) -> void:
	# A posição é absoluta mesmo quando a fachada volta a aparecer.
	var ahead:=d+view.end.x+430.
	var behind:=d+view.position.x-430.
	if view.grow(160.).has_point(Vector2(hare_x(d),416.)): rabbit(a,c,d,t)
	if behind<2810. and ahead>w+950.: popcorn(a,c,Vector2(w+1074.-d,414),t)
	if behind<3900. and ahead>2*w+327.: blocks(a,c,Vector2(2*w+441.-d,404),t)
	if behind<4610. and ahead>2*w+965.: count(a,c,Vector2(2*w+1182.-d,360),t)
	if d>2960. and d<6100.: post(a,c,d,t)
	if behind<3*w+1360. and ahead>3*w+1060.: tv(a,c,Vector2(3*w+1215.-d,425),t)
	if behind<4*w+807. and ahead>4*w+557.: mimic(a,c,Vector2(4*w+731.-d,427),t)
	if behind<4*w+1630. and ahead>4*w+1140.: portals(a,c,Vector2(4*w+1460.-d,406),t)
	if behind<5*w+802. and ahead>5*w+502.: grimoire(a,c,Vector2(5*w+635.-d,411),t)
	if behind<6*w+75. and ahead>5*w+1260.: invaders(a,c,Vector2(5*w+1476.-d,392),t)
	if view.grow(194.).has_point(Vector2(heist_x(d,w),426.)): robbery(a,c,d,t,w)
	if behind<7*w+784. and ahead>7*w+285.: neon(a,c,Vector2(7*w+433.-d,335),t)
	if d>10230. and d<13780.: horseman(a,c,d,t)

# Integral da velocidade na freada. A posição e a velocidade no mundo são
# contínuas quando a animação troca de lado. Não há corte por cronômetro.
const HARE_TURN := 1030.
const HEIST_TURN := 966.
const BRAKE := 52.

static func distance_from_turn(offset:float) -> float:
	var f:=absf(offset)
	return f-BRAKE*.5 if f>BRAKE else .5*f*f/BRAKE

static func hare_x(d:float) -> float:
	var offset:=d-HARE_TURN
	return 1858.-d-distance_from_turn(offset)*(1.12 if offset<0. else 1.28)

static func heist_x(d:float,w:float) -> float:
	var s:=d-6.*w-731.+1056.
	var advance:=maxf(0.,s)
	var offset:=advance-HEIST_TURN
	return 1056.-s+.69*(HEIST_TURN-BRAKE*.5)-distance_from_turn(offset)*(.69 if offset<0. else 1.08)

func running_pose(a,c:Node2D,p:Vector2,diff:float,loop:float,t:float,hare:bool) -> void:
	var turn:=1.-smoothstep(0.,BRAKE,absf(diff))
	var sign_x:=1. if diff<0. else -1.
	var cycle:=fposmod(loop,1.)
	var leg:=posmod(floori(4.*loop),4)
	if turn>.3:leg=1
	var hop:=sin(cycle*PI)*(1.-turn)
	var foot:=p+Vector2(0,2.-hop*(14. if hare else 7.)+cos(t*12.))
	var tilt:=sign_x*(.047*sin(TAU*cycle)+.12*turn)
	var scale:=Vector2(sign_x*(1.-.31*turn),1.-.1*turn)
	var rect:Rect2=HARE[leg] if hare else HEIST[leg]
	under(a,c,p,97.-14.*hop)
	if hare:a.glow(c,foot+Vector2(31.*sign_x,-45),35,35,Color("ffc060"),.19)
	pose(c,a.tex.contos,rect,foot,.35 if hare else .346,tilt,PARCHMENT if hare else Color("e1d2cd"),1.,scale)
	# Pegadas de poeira lançadas na direção anterior à freada.
	for i in 5:
		var u:=clampf((diff+38.-4.*i)/145.,0.,1.)
		if u<=0. or u>=1.:continue
		var dust:=p+Vector2(u*(51.+i*15.),-3.-u*(1.-u)*(28.+6.*i))
		a.glow(c,dust,18.+46.*u,12.+16.*u,Color("acc9dd"),.42*(1.-u))
	if not hare:
		for j in 8:
			var v:=fposmod(t*1.95+j*.29,1.)
			var side:=clampf(-diff/78.,-1.,1.)
			var b:=foot+Vector2(side*(18.-55.*v)+10*sin(j+v*5.),-83.-75.*v)
			c.draw_circle(b,1.6+j%4,Color("a3e5f5",.63*(1.-v)),false,1.2,true)

func rabbit(a,c:Node2D,d:float,t:float) -> void:
	var offset:=d-HARE_TURN
	var p:=Vector2(hare_x(d),420.+12.*sin(clampf(d/1460.,0.,1.)*PI))
	running_pose(a,c,p,offset,.28+offset/100.,t,true)

func popcorn(a,c:Node2D,p:Vector2,t:float) -> void:
	var v:=(807.-p.x)/263.
	var frame:=0 if v<0 else (1 if v<.34 else (2 if v<.82 else 3))
	var leap:=clampf((v-.22)/.84,0,1)
	var jump:=166*leap*(1.-leap)
	var off:=smoothstep(1.04,2.2,v)
	var foot:=p+Vector2(54*off,3*sin(4.4*t)-19-jump-39*off)
	under(a,c,p,89,.68)
	a.glow(c,foot-Vector2(0,58),165,175,Color("48decb"),.24)
	a.glow(c,p,103,21,Color("7fffef"),.26)
	pose(c,a.tex.plateia,POP[frame],foot,.342,.066*sin(4.4*t)+.29*off,Color("deeded"))
	for j in 14:
		var u:=v-.31-.019*(j%6)
		if u<0. or u>1.47:continue
		var h:=143.+(53.+(j%5)*42.)*u-340.*u*u
		if h<0.:h=absf(sin((u-.03*j)*10.))*11.*(1.47-u)
		var bit:=p+Vector2(29.+(j-6)*26.*u,-h)
		var alpha:=1.-smoothstep(1.04,1.47,u)
		c.draw_circle(bit,4.8,Color("703b19",alpha),true,-1,true)
		c.draw_circle(bit,3.4,Color("ffe9a4",alpha),true,-1,true)
		c.draw_circle(bit+Vector2(2,-2),2.8,Color("fff2c7",alpha),true,-1,true)

func cabinet(a,c:Node2D,center:Vector2,w:float,h:float,light:Color,t:float) -> void:
	var outer:=Rect2(center-Vector2(w*.5,h),Vector2(w,h))
	under(a,c,center,w)
	c.draw_rect(outer,Color("19131d"))
	c.draw_rect(outer.grow(-2.),Color("987451"),false,1.6)
	c.draw_rect(outer.grow(-5.),Color("403346"),false,4.)
	c.draw_rect(outer.grow(-9.),Color("101025"))
	for k in [-1.,1.]:
		var leg:=center+Vector2(k*(w*.5-5),0)
		c.draw_rect(Rect2(leg-Vector2(5,18),Vector2(10,18)),Color("443037"))
		c.draw_line(leg-Vector2(5,17),leg+Vector2(5,-17),Color("cf9056"),1.8)
		c.draw_line(leg-Vector2(5,h-14),leg+Vector2(5, -h+14),Color("bf7f45"),2.)
	for j in 11:
		var lamp:=center+Vector2((j-5)*(w-21)/10.,-h+5.)
		var lit:=.68+.32*cos(j*1.3-t*9.)
		a.glow(c,lamp,19,18,light,lit*.52)
		c.draw_circle(lamp,1.75,Color("ffe9be",lit),true,-1,true)

func brick(c:Node2D,p:Vector2,hue:Color) -> void:
	c.draw_rect(Rect2(p,Vector2(11,11)),hue.darkened(.4))
	c.draw_rect(Rect2(p+Vector2(1,1),Vector2(9,8)),hue)
	c.draw_line(p+Vector2(1,1),p+Vector2(10,1),hue.lightened(.51),1.4)

func blocks(a,c:Node2D,p:Vector2,t:float) -> void:
	var v:=(897.-p.x)/244.
	var hue:=Color("56edef")
	cabinet(a,c,p,140,174,hue,t)
	var at:=p-Vector2(59,20)
	var shape:=[6,4,4,0,4,5,4,5,5,7]
	var colors:=[Color("7c58e2"),Color("db5d61"),Color("5eba8d"),Color("ec974f")]
	var cleared:=smoothstep(1.27,1.52,v)
	for i in 10:
		for j in shape[i]:
			if j<4 and v>=1.26:continue
			var color:Color=colors[posmod(floori(i*.55)+floori(j*.6),4)]
			if v>1.03 and j<4:color=Color("fff9d8")
			brick(c,at+Vector2(i*12,-j*12+48.*cleared),color)
	if v<1.26:
		var down:=smoothstep(-.2,1.03,v)
		for j in 4:
			brick(c,at+Vector2(36.,-j*12-78.*(1.-down)),hue if v<1.03 else Color("fff9d8"))
	var flash:=maxf(0.,1.-absf(v-1.22)*3.5)
	a.glow(c,p-Vector2(0,34),208,111,hue,.78*flash)
	a.glow(c,p,139,24,hue,.12+.24*flash)
	if v>1.56:
		var tile:=at+Vector2(72,-113.+83.*smoothstep(1.56,2.7,v))
		for i in 4:brick(c,tile+Vector2(i%2*12,-floori(i*.5)*12),Color("ffb431"))

func count(a,c:Node2D,p:Vector2,t:float) -> void:
	var v:=(909.-p.x)/261.
	var open:=smoothstep(-.25,.35,v)*(1.-smoothstep(2.36,2.95,v))
	var k:=0 if v<.38 else (1 if v<.86 else (2 if v<1.51 else 3))
	var flinch:=clampf((v-1.51)/.53,0,1)
	var recoil:=sin(flinch*PI)
	var rail:=p+Vector2(0,-2)
	a.glow(c,p-Vector2(0,55),158,199,GROUND,.97)
	c.draw_rect(Rect2(p-Vector2(55,111),Vector2(110,116)),Color("1c1121"))
	c.draw_rect(Rect2(p-Vector2(48,108),Vector2(96,107)),Color("420e29"))
	for i in 11:
		var line:=p+Vector2(-45+i*9,0)
		c.draw_line(line,line-Vector2(0,108),Color("8a2747",.38),3.)
		c.draw_line(line+Vector2(3,0),line+Vector2(3,-108),Color("221322",.63),2.)
	var eye:=p-Vector2(0,57)
	a.glow(c,eye,127,135,Color("ca222c"),.49*open)
	if open>0.:
		pose(c,a.tex.plateia,COUNT[k],p+Vector2(-12*recoil,3),.337,-.085*recoil,Color("e6d3ca"),open)
	for dir in [-1.,1.]:
		var edge:=p+Vector2(dir*61,0)
		c.draw_rect(Rect2(edge-Vector2(6,112),Vector2(12,115)),Color("382336"))
		c.draw_rect(Rect2(edge-Vector2(3,110),Vector2(3,108)),Color("816053"))
		c.draw_line(edge-Vector2(9,109),edge+Vector2(9,-109),Color("d2985b"),2.4)
	for i in 13:
		var pin:=rail+Vector2(-68+i*11.3,0)
		c.draw_line(pin,pin+Vector2(0,24),Color("1d1725"),4.1)
		c.draw_line(pin+Vector2(0,1),pin+Vector2(0,13),Color("916345"),1.7)
	for offset in [0,22]:
		var bar:=rail+Vector2(0,offset)
		c.draw_rect(Rect2(bar-Vector2(74,3),Vector2(148,8)),Color("1a1220"))
		c.draw_rect(Rect2(bar-Vector2(74,2),Vector2(148,2)),Color("b37a4b"))
	var u:=(v-.79)/.72
	if u>0 and u<1.:
		var garlic:=p+Vector2(252.-242.*u,52.-118.*u-314.*u*(1-u))
		a.glow(c,garlic,38,41,Color("ffdda0"),.65)
		c.draw_set_transform(garlic,(u-1)*6.)
		c.draw_colored_polygon(PackedVector2Array([Vector2(0,-4),Vector2(-2,-15),Vector2(5,-6)]),Color("eab380"))
		for j in [-1.,0.,1.]:
			c.draw_circle(Vector2(j*5,absf(j)),6.,Color("fff0ca"),true,-1,true)
		c.draw_set_transform(Vector2.ZERO)
	if recoil>0.:a.glow(c,eye,147,116,Color("ffeabf"),.5*recoil)

func post(a,c:Node2D,d:float,t:float) -> void:
	var u:=(d-4530.)/255.
	var x:=764.-395.*u
	var y:=314.-32.*cos(u*2.4)+9.*sin(8.*u)
	for i in 9:
		var born:=-.85+i*.21
		var v:=u-born
		if v<0 or v>1.99:continue
		var origin:=314.-32.*cos(born*2.4)+9.*sin(8.*born)
		var at:=Vector2(x+38+v*(124+i*7)+17*sin(i+9*v),minf(425.,origin+17+v*v*118.-34*v))
		var tilt:=(.61*sin(i+v*8.)-.15)*(1.-smoothstep(393.,425.,at.y))
		c.draw_set_transform(at,tilt)
		c.draw_rect(Rect2(-14,-9,28,18),Color("391c29"))
		c.draw_rect(Rect2(-13,-8,26,16),Color("f0d6b2"))
		c.draw_polyline(PackedVector2Array([Vector2(-12,-7),Vector2(0,2),Vector2(12,-7)]),Color("9b5848"),1.6,true)
		c.draw_circle(Vector2(0,1),3.1,Color("c92d2d"),true,-1,true)
		c.draw_set_transform(Vector2.ZERO)
	var k:=posmod(floori(t*10.),4)
	var p:=Vector2(x,y+45)
	under(a,c,Vector2(x,WALK),100,.41)
	pose(c,a.tex.arrepio,OWL[k],p,.43,-.11*sin(u*2.4),Color("ead7c8"))

func tv(a,c:Node2D,p:Vector2,t:float) -> void:
	var v:=(866.-p.x)/261.
	var frame:=0 if v<0. else (1 if v<.56 else (2 if v<.96 else 3))
	var jitter:=exp(-absf(v-.94)*5.)
	var foot:=p+Vector2(2.*jitter*sin(82*t),float(frame==3)*8.)
	var face:=p-Vector2(0,62)
	under(a,c,p,131)
	a.glow(c,face,195,195,Color("787dfc"),.41+.18*sin(31*t))
	a.glow(c,p,170,24,Color("8f99ff"),.34+.23*jitter)
	pose(c,a.tex.arrepio,TV[frame],foot,.386,jitter*.043*sin(t*39.),Color("e9e5ee"))
	if frame<2:
		for i in 7:
			var scan:=foot+Vector2(-33,-86.+fposmod(12.*i+t*149.,52.))
			c.draw_rect(Rect2(scan,Vector2(66,1.35)),Color("dedbff",.29))
	else:
		a.glow(c,face+Vector2(8,-7),84,60,Color("dfc9ff"),jitter*.59)
		for i in 6:
			var u:=fposmod(1.4*t+i*.17,1.)
			var drip:=foot+Vector2(i*12-31,-48.*(1.-u*u))
			c.draw_line(drip,drip+Vector2(0,5),Color("282138"),2.6)

func mimic(a,c:Node2D,p:Vector2,t:float) -> void:
	var v:=(956.-p.x)/259.
	var blink:=smoothstep(-.29,0.,v)*(1.-smoothstep(.30,.47,v))
	var k:=0 if v<0 else (1 if v<.62 else (2 if v<1.27 else 3))
	var u:=clampf((v-.64)/.67,0,1)
	var kick:=sin(PI*clampf((v-1.27)/.38,0,1))
	var foot:=p+Vector2(0,-113.*u*(1.-u)-8*kick)
	under(a,c,p,118)
	a.glow(c,p-Vector2(0,51),168,138,Color("fb8722"),.13+blink*.37)
	pose(c,a.tex.plateia,BOX[k],foot,.333,blink*.026*sin(t*43.)-.11*kick,Color("ebd8c5"))
	if u>0 and u<1.:
		var at:=foot+Vector2(41+49*(1.-u),-54-390*u*(1-u))
		c.draw_set_transform(at,(u-1.)*5.-.57)
		c.draw_colored_polygon(PackedVector2Array([Vector2(-11,-18),Vector2(4,-18),Vector2(4,0),Vector2(16,1),Vector2(21,12),Vector2(-12,12)]),Color("5c3021"))
		c.draw_rect(Rect2(-12,9,34,5),Color("241926"))
		c.draw_rect(Rect2(-10,-7,14,5),Color("c3854d"))
		c.draw_set_transform(Vector2.ZERO)
	a.glow(c,foot-Vector2(-31,36),83,54,Color("ffdb72"),kick*.84)

func portals(a,c:Node2D,p:Vector2,t:float) -> void:
	var v:=(1090.-p.x)/261.
	var colors:=[Color("48defe"),Color("ff7925")]
	for i in 2:
		var loc:=p+Vector2(i*201-147,13)
		var hue:Color=colors[i]
		a.glow(c,loc,164,52,hue,.5+.18*cos(t*6.+i))
		c.draw_set_transform(loc,0.,Vector2(1.,.19))
		c.draw_circle(Vector2.ZERO,59.,Color("0f071e"),true,-1,true)
		c.draw_arc(Vector2.ZERO,58,0,TAU,53,hue,6.,true)
		for j in 3:
			var rot:=t*5.+TAU*j/3.
			c.draw_arc(Vector2.ZERO,61,rot,rot+1.17,16,Color("ffe6c5"),3.,true)
		c.draw_set_transform(Vector2.ZERO)
		for j in 11:
			var u:=fposmod(t*1.78+j*.33+i*.2,1.)
			var speck:=loc+Vector2(sin(j*7.2+u*.4)*63,-u*(18.+(j%6)*6))
			c.draw_circle(speck,1.8,Color(hue,1.-u),true,-1,true)
	if v<0. or v>3.28:return
	var toss:=clampf(v/1.65,0,2)
	var u:=fposmod(toss,1.)
	var hop:=4.*u*(1.-u)
	var alpha:=smoothstep(0.,.23,hop)
	var item:=p+Vector2(54.-201.*smoothstep(.0,1.,u),11-175*hop)
	c.draw_set_transform(item,(u-.5)*3.3,Vector2(1.,.56+.44*alpha))
	c.draw_rect(Rect2(-12,-39,24,14),Color("d79946",alpha),false,5.)
	c.draw_rect(Rect2(-34,-30,68,48),Color("160e20",alpha))
	c.draw_rect(Rect2(-31,-27,62,42),Color("9b4c2a",alpha))
	for j in [-1.,1.]:
		c.draw_rect(Rect2(j*22-3,-28,6,44),Color("df9e44",alpha))
		c.draw_rect(Rect2(j*22-4,-13,8,9),Color("5f3828",alpha))
	c.draw_rect(Rect2(-5,-10,10,6),Color("f5cb67",alpha))
	c.draw_set_transform(Vector2.ZERO)

func grimoire(a,c:Node2D,p:Vector2,t:float) -> void:
	var v:=(879.-p.x)/261.
	var open:=smoothstep(.08,1.12,v)
	var k:=0 if v<0 else (1 if v<.48 else (2 if v<1.01 else 3))
	var at:=p-Vector2(0,39.+open*(20.+7.*sin(6.*t)))
	under(a,c,p,119)
	for dx in [-47,47]:
		c.draw_rect(Rect2(p+Vector2(dx-6,-44),Vector2(12,46)),Color("342033"))
		c.draw_rect(Rect2(p+Vector2(dx-4,-42),Vector2(3,43)),Color("82523b"))
	c.draw_rect(Rect2(p+Vector2(-67,-49),Vector2(134,12)),Color("2a1522"))
	c.draw_rect(Rect2(p+Vector2(-66,-48),Vector2(132,3)),Color("be7e42"))
	a.glow(c,at-Vector2(0,36),192,168,Color("25e9be"),.49*open)
	pose(c,a.tex.arrepio,BOOK[k],at,.395,.064*open*cos(t*6),Color("e6e3da"))
	for i in 16:
		var u:=fposmod(t*.78+i*.37,1.)
		var q:=at+Vector2((49.+33.*u)*sin(3.*u+i*4.1),-144.*u)
		a.glow(c,q,12,14,Color("7dffbb"),open*(1.-u))
		c.draw_rect(Rect2(q,Vector2(2,3)),Color("b2ffe3",open*(1.-u)))

func invaders(a,c:Node2D,p:Vector2,t:float) -> void:
	p+=Vector2(0,16)
	var v:=(1040.-p.x)/261.
	var hue:=Color("81f2d1")
	cabinet(a,c,p,183,157,hue,t)
	var flash:=fposmod(1.78*maxf(0.,v),1.)
	var aim:=clampi(floori(v*1.78),0,5)
	var move:=sin(4.*v)*11.
	var target:=p+Vector2((aim%3-1)*45.+move,-76.-floori(aim/3.)*37.)
	var ship:=p+Vector2(target.x-p.x,-26.)
	for i in 6:
		var pos:=p+Vector2((i%3-1)*45.+move,-76.-floori(i/3.)*37.)
		var eyes:=i%2==floori(t*5.)%2
		var tint:=Color("eb709f") if i<3 else hue
		if i<aim or (i==aim and flash>.72):
			if i==aim:
				for k in 7:
					var star:=pos+Vector2.from_angle(TAU*k/7.)*((flash-.7)*83.)
					c.draw_rect(Rect2(star,Vector2(4,4)),Color("ffe6ac"))
				a.glow(c,pos,63,57,tint,(1.-flash)*3.)
			continue
		a.glow(c,pos,48,43,tint,.25)
		for side in [-1,1]:
			c.draw_rect(Rect2(pos+Vector2(side*7-2,-14),Vector2(4,5)),tint)
			c.draw_rect(Rect2(pos+Vector2(side*12-2,-6 if eyes else 1),Vector2(4,8)),tint)
			c.draw_rect(Rect2(pos+Vector2(side*7-2,5),Vector2(5,5)),tint)
		c.draw_rect(Rect2(pos-Vector2(10,9),Vector2(20,15)),tint)
		for side in [-1,1]:c.draw_rect(Rect2(pos+Vector2(side*5-2,-5),Vector2(4,5)),GROUND)
	if flash<.72:
		c.draw_rect(Rect2(ship.lerp(target,flash/.72)-Vector2(1,7),Vector2(2,7)),Color("ffe088"))
	c.draw_rect(Rect2(ship-Vector2(14,4),Vector2(28,8)),Color("ffcb72"))
	c.draw_rect(Rect2(ship-Vector2(4,10),Vector2(8,9)),Color("ffe39a"))
	a.glow(c,ship,40,28,Color("ff8b29"),.65)

func robbery(a,c:Node2D,d:float,t:float,w:float) -> void:
	var entry:=6.*w+731.
	var s:=d-entry+1056.
	var alarm:=Vector2(entry-d,259.)
	var pulse:=(.5+.48*sin(t*23.))*smoothstep(-33.,20.,s)
	a.glow(c,alarm,259,145,Color("ff1831"),pulse*.81)
	a.glow(c,alarm+Vector2(0,177),184,22,Color("fa3337"),pulse*.41)
	var pos:=Vector2(heist_x(d,w),417.+18.*sin(clampf(s/1500.,0.,1.)*PI))
	var offset:=s-HEIST_TURN
	running_pose(a,c,pos,offset,.34+offset/86.,t,false)

func neon(a,c:Node2D,p:Vector2,t:float) -> void:
	var v:=(1015.-p.x)/261.
	var led:=Color("8aec73")
	var panel:=Rect2(p-Vector2(100,57),Vector2(200,114))
	c.draw_rect(panel,Color("0f0b1cec"))
	c.draw_rect(panel.grow(-2),Color("997256"),false,2.6)
	c.draw_rect(panel.grow(-6),Color("4e4956"),false,1.9)
	var pos:=clampi(floori((v+.63)*9.1),0,41)
	var apples:Array[Vector2]=[Vector2(3,2),Vector2(12,2),Vector2(10,6)]
	for i in 3:
		if pos>=[8,17,29][i]:continue
		var bit:=p-Vector2(80,40)+apples[i]*10.
		a.glow(c,bit,31,29,Color("ff212b"),.74)
		c.draw_circle(bit,5.7,Color("ff5155"),true,-1.,true)
		c.draw_line(bit-Vector2(0,5),bit+Vector2(4,-9),Color("8ad761"),2.3)
	for k in range(maxi(-5,pos-10-mini(9,pos/3)),pos+1):
		var u:=posmod(k-6,36)
		var spot:=Vector2.ZERO
		if u<14:spot=Vector2(u,0)
		elif u<18:spot=Vector2(14,u-14)
		elif u<32:spot=Vector2(32-u,4)
		else:spot=Vector2(0,36-u)
		var point:=p+Vector2(-70,-20)+spot*10.
		a.glow(c,point,27,25,led,.46)
		c.draw_rect(Rect2(point-Vector2(4,4),Vector2(8,8)),led)
		if k==pos:
			c.draw_rect(Rect2(point-Vector2(6,6),Vector2(12,12)),Color("cdfc86"))
			for j in [-3,3]:c.draw_rect(Rect2(point+Vector2(j-1,-3),Vector2(2,3)),GROUND)
	c.draw_line(p-Vector2(81,44),p-Vector2(42,-43),Color("9ce4fb",.08),9.)

func horseman(a,c:Node2D,d:float,t:float) -> void:
	var u:=(d-12150.)/262.
	var step:=u*2.72
	var cycle:=fposmod(step,1.)
	var idx:=posmod(floori(step*4.),4)
	var p:=Vector2(809.-492.*u,440.)
	if p.x < -1100. or p.x>2990.:return
	var leap:=maxf(0.,sin(cycle*PI))
	var feet:=p-Vector2(0,11.*leap)
	var lamp:=feet-Vector2(44,142)
	under(a,c,p,172.-17.*leap)
	a.glow(c,lamp,138,142,Color("ff620f"),.51+.16*sin(27.*t))
	a.glow(c,p-Vector2(44,0),144,29,Color("ff500a"),.33)
	for i in 13:
		var v:=fposmod(1.92*t+i*.273,1.)
		var ember:=lamp+Vector2(165.*v,-12.+v*(i*6.-54.)-21*sin(v*PI))
		a.glow(c,ember,19,16,Color("fb3e13"),.55*(1.-v))
		c.draw_circle(ember,2.2*(1.-v),Color("ffbe5b",1.-v),true,-1,true)
	pose(c,a.tex.contos,RIDER[idx],feet,.551,-.025*sin(cycle*TAU),Color("ebdfed"))
	for i in 6:
		var v:=fposmod(step+i*.176,1.)
		var at:=p+Vector2(42+119*v,-5.-24*v)
		a.glow(c,at,35.+44.*v,19.+25.*v,Color("9886c4"),.43*(1.-v))
