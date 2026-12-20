extends RefCounted
## Cenas decorativas do último trecho da Avenida. Nada aqui cria entidades de jogo.
const BOLT := [Rect2(12,61,329,295),Rect2(366,13,351,345),Rect2(717,7,370,325),Rect2(1104,27,331,310)]
const WOLF := [Rect2(50,387,268,339),Rect2(382,381,248,343),Rect2(713,422,367,309),Rect2(1083,355,329,376)]
const MUMMY := [Rect2(14,760,309,318),Rect2(360,751,331,261),Rect2(743,774,320,306),Rect2(1093,755,329,285)]
const CALL := [Rect2(16,33,325,283),Rect2(376,15,333,306),Rect2(743,25,329,287),Rect2(1102,27,332,294)]
const DOLL := [Rect2(60,335,221,360),Rect2(403,348,256,346),Rect2(742,366,319,321),Rect2(1115,400,311,288)]
const BED := [Rect2(41,715,280,349),Rect2(404,719,273,345),Rect2(744,715,345,350),Rect2(1082,716,339,354)]
const KNIGHT := [Rect2(36,28,291,319),Rect2(365,12,335,291),Rect2(722,81,360,262),Rect2(1116,43,318,292)]
const ROLL := [Rect2(11,445,359,243),Rect2(419,361,276,289),Rect2(794,432,228,225),Rect2(1155,430,228,224)]
const JACK := [Rect2(69,890,246,168),Rect2(430,831,247,227),Rect2(722,713,285,353),Rect2(1038,720,396,345)]
const BELL := [Rect2(18,23,308,320),Rect2(321,80,404,248),Rect2(762,90,303,277),Rect2(1098,111,332,218)]
const BITE := [Rect2(44,507,280,175),Rect2(394,480,291,200),Rect2(737,435,295,253),Rect2(1103,449,312,231)]
const CAR := [Rect2(11,842,333,209),Rect2(372,839,330,205),Rect2(730,785,326,259),Rect2(1084,827,358,235)]
const DEPTH := [Rect2(21,29,340,282),Rect2(376,29,343,289),Rect2(733,18,343,316),Rect2(1092,26,343,290)]
const CRAB := [Rect2(51,368,267,319),Rect2(383,368,290,318),Rect2(746,368,300,318),Rect2(1107,368,320,314)]
const CART := [Rect2(17,749,321,312),Rect2(391,749,304,313),Rect2(715,710,352,352),Rect2(1116,814,298,248)]
const BIRD := [Rect2(42,6,289,342),Rect2(388,8,278,340),Rect2(764,6,275,342),Rect2(1094,10,350,342)]
const SPORE := [Rect2(23,389,294,306),Rect2(371,386,326,310),Rect2(733,380,340,277),Rect2(1114,406,305,290)]
const SLIME := [Rect2(28,742,302,313),Rect2(371,738,342,317),Rect2(729,724,336,330),Rect2(1072,785,368,269)]
const SHEETS := {
	"classicos":[BOLT,WOLF,MUMMY],
	"panico":[CALL,DOLL,BED],
	"velozes":[KNIGHT,ROLL,JACK],
	"assombros":[BELL,BITE,CAR],
	"abismo":[DEPTH,CRAB,CART],
	"arcade":[BIRD,SPORE,SLIME],
}

# O deslocamento da fachada avança 0,132 px por pixel da corrida.
# Cada marca pertence a um ponto da viagem, sem módulo, sorteio ou temporizador.
const MARKS := [1.85,4.45,7.15,9.75,12.1,14.75,17.52,20.3,22.72,25.17,27.7,30.18,32.65,34.96,37.,39.65,42.61,46.15]
const TRAFFIC := 1.29
const LIP := 376.
# Módulo da fachada, abscissa no módulo e contato com a calçada.
const MOUNTS := {
	2: Vector3(1,322,444),
	5: Vector3(1,826,444),
	7: Vector3(1,1212,444),
	15: Vector3(2,1181,443)
}
const BOOTH := Rect2(88,4,360,624)
const THEATER := Rect2(534,61,720,564)
const TROLLEY := Rect2(0,879,587,284)
const CORNICE := Rect2(596,830,658,326)
const FIXTURES := [BOOTH,THEATER,TROLLEY,CORNICE]
const WOOD := Color("bdc1df")
const STONE := Color("a9b5d5")
const PHONE_BASE := [Vector2(290,308),Vector2(645,309),Vector2(1022,305),Vector2(1390,305)]
const BIRD_FEET := [Vector2(187,340),Vector2(532,340),Vector2(909,340),Vector2(1255,340)]
const WOLF_FEET := [Vector2(184,720),Vector2(539,720),Vector2(885,720),Vector2(1230,721)]
const BOX_FEET := [Vector2(155,1050),Vector2(516,1050),Vector2(863,1056),Vector2(1303,1056)]
const AXLES := [Vector2(207,1052),Vector2(562,1053),Vector2(912,1053),Vector2(1277,1053)]

const PACE := 530.
const PAN := PACE*.132
const RAIL := 372.
const WALK := 440.
const INK := Color("d6d8ec")
const CYAN := Color("7bfff1")
const HONEY := Color("ffc276")
const RUBY := Color("ff3653")
const VIOLET := Color("bd82ff")
const ACID := Color("b0fa45")

static func exit_of_eight(r) -> float:
	if not r.pursuit.active:return r.city_span().x
	return float(r.tunnels[1].entry)+float(r.tunnels[1].length)

static func traffic_index(r,pitch:float,mark:float) -> int:
	return roundi(((exit_of_eight(r)+mark*PACE)*TRAFFIC+400.-252.)/pitch)

static func car_index(r,pitch:float) -> int:
	return traffic_index(r,pitch,MARKS[14])

func paint(a,art,c:Node2D,view:Rect2,r,d:float,w:float,t:float) -> void:
	var s:=(float(r.world_px)-exit_of_eight(r))/PACE
	var fog=art.chapel_fog
	fog.paint_cloud(art,c,Vector2(view.position.x,view.end.x),223.+11.*sin(.42*t),
		Vector2(1180,191),d+t*11.,Color("8aace0",.16))
	# A arquitetura entra pelas margens junto da cidade. Só a ação de cada
	# personagem depende da marca correspondente na corrida.
	var bounds:=view.grow(184.)
	for j in MOUNTS:
		var foot:Vector2=mount(j,d,w)
		if foot.x<bounds.position.x or foot.x>bounds.end.x:continue
		var local:float=s-MARKS[j]
		match j:
			2: telephone(a,c,foot,local,t)
			5: howling(a,c,foot,local,t)
			7: stage(a,c,foot,local,t)
			15: surprise(a,c,foot,local,t)
	for j in MARKS.size():
		var u:float=s-MARKS[j]
		if absf(u)>3.55:continue
		var x:=405.-PAN*u
		match j:
			0: lightning(a,c,u,t,d,w)
			1: mummy(a,c,u,t)
			3: abbey(a,c,u,t)
			4: ballerina(a,c,u)
			8: nightmare(a,c,u,t)
			9: arcade(a,c,u,t)
			10: fungus(a,c,u,t)
			11: block_drop(a,c,x,u)
			12: lunch(a,c,u,t)
			13: speed(a,c,u)
			# O carrinho (6) e o carro mal-assombrado (14) usam vagas do trânsito.
			16: vacuum(a,c,u,t)
			17: abyss(a,c,x,u,t)

# Recorta no topo do guarda-corpo. As figuras sobem e descem atrás dele.
func rise(u:float,stay:float,ramp:float) -> float:
	return 1.-smoothstep(stay,stay+ramp,absf(u))

func center(a,c:Node2D,image:Texture2D,rect:Rect2,p:Vector2,k:float,angle:=0.,color:=INK) -> void:
	a.rooftops.pose(c,image,rect,rect.get_center(),p,k,angle,color)

func flash(a,c:Node2D,source:Vector2,color:Color,progress:float,radius:float,count:=10) -> void:
	if progress<=0. or progress>=1.:return
	for j in count:
		var p:=source+Vector2.from_angle(j*2.4)*radius*progress*(.53+.41*sin(j*13.))
		p.y+=progress*progress*radius*.26
		a.rooftops.gleam(a,c,p,(5.+j%4)*(1.-progress),color)

func arc_light(c:Node2D,base:Vector2,tip:Vector2,t:float,alpha:float) -> void:
	var points:=PackedVector2Array([base])
	for j in range(1,10):
		points.append(base.lerp(tip,j*.1)+Vector2(sin(floorf(t*18.)+j*47.)*12.,0))
	points.append(tip)
	c.draw_polyline(points,Color("35d5fc",alpha*.41),5.,true)
	c.draw_polyline(points,Color("d7fcff",alpha),1.6,true)

func mummy(a,c:Node2D,u:float,t:float) -> void:
	var p:=Vector2(392.-366.*u,WALK)
	var phase:=fposmod(u*2.54,1.)
	var i:=floori(phase*4.)
	var hop:=sin(PI*phase)*14.
	var roll:=p+Vector2(158.+28.*sin(t*4.),-21.-9.*absf(sin(t*9.)))
	a.street.under(a,c,p,96.)
	a.street.under(a,c,Vector2(roll.x,WALK),51.)
	var band:=PackedVector2Array()
	for j in 27:
		var v:=j/26.
		band.append((p+Vector2(19,-62.-hop)).lerp(roll,v)+Vector2(0,sin(v*PI)*(14.*sin(v*8.+t*13.)+18.)))
	c.draw_polyline(band,Color("241b2b"),8.,true)
	c.draw_polyline(band,Color("d9bea0"),5.,true)
	for j in range(8,0,-1):
		c.draw_circle(roll+Vector2(j,0),20.,Color("412b2a").lerp(Color("a47b60"),j*.088),true,-1,true)
	c.draw_circle(roll,22.,Color("211425"),true,-1,true)
	c.draw_circle(roll,19.,Color("d5bc9f"),true,-1,true)
	c.draw_circle(roll,8.,Color("675050"),true,-1,true)
	c.draw_circle(roll,6.,Color("35212a"),true,-1,true)
	for j in 3:
		c.draw_arc(roll,11.+j*3.,-u*13.+j,-u*13.+4.+j,18,Color("a98470"),1.1,true)
	c.draw_arc(roll,18.,-2.8,-.93,14,Color("f3dfb1"),2.6,true)
	a.street.pose(c,a.tex.classicos,MUMMY[i],p-Vector2(0,hop),.369,.03*sin(phase*TAU),INK)

func abbey(a,c:Node2D,u:float,t:float) -> void:
	var phase:=fposmod(t*2.63,1.)
	var i:=floori(phase*4.)
	var p:=Vector2(393.-383.*u,151.+98.*smoothstep(.22,1.32,absf(u))+9.*cos(phase*TAU))
	# O ombro, e não a ponta das asas, é o pivô do voo.
	var shoulder:Vector2=[Vector2(146,200),Vector2(493,208),Vector2(867,202),Vector2(1212,225)][i]
	var angle:=.28*sin(2.5*u)-.06*cos(TAU*phase)
	var bell:Vector2=[Vector2(127,320),Vector2(481,302),Vector2(849,310),Vector2(1193,301)][i]
	var sound:=p+(bell-shoulder).rotated(angle)*.429
	a.rooftops.pose(c,a.tex.assombros,BELL[i],shoulder,p,.429,angle,INK)
	a.glow(c,sound,57,51,HONEY,.47)
	for j in 2:
		var r:=fposmod(t*2.63+j*.5,1.)
		c.draw_arc(sound,10.+32.*r,.68,2.43,18,Color("ffe3af",.52*(1.-r)),1.35,true)

func ballerina(a,c:Node2D,u:float) -> void:
	var p:=Vector2(402.-357.*u,WALK)
	var phase:=fposmod((u+.37)*.88,1.)
	var i:=0 if phase<.17 else (1 if phase<.41 else (2 if phase<.77 else 3))
	var h:=sin(PI*clampf((phase-.18)/.27,0.,1.))
	a.street.under(a,c,p,77.-15.*h)
	a.street.pose(c,a.tex.panico,DOLL[i],p-Vector2(0,36.*h),.361,.08*sin(TAU*phase),INK)
	flash(a,c,p-Vector2(0,14),VIOLET,(phase-.745)*4.,59.,6)

func nightmare(a,c:Node2D,u:float,t:float) -> void:
	var i:=0 if u<-.93 else (1 if u<-.45 else (2 if u<.21 else 3))
	var gust:=smoothstep(.12,.39,u)
	var p:=Vector2(414.-u*373.+62.*gust,334.+25.*cos(u*3.)-54.*gust)
	var tilt:=sin(u*4.)*.084-.16*gust
	var src:Rect2=BED[i]
	a.street.under(a,c,Vector2(p.x,WALK),142.,.68)
	a.glow(c,p,192,176,ACID,.16+.08*sin(t*5.))
	center(a,c,a.tex.panico,src,p,.428,tilt)
	if i!=3:return
	for j in 15:
		var v:=clampf((u-.21-.013*j)*1.73,0.,1.)
		var q:=p+Vector2(-49.-v*(132.+j*9.),-13.-sin(j*3.7)*v*56.+v*v*48.)
		a.glow(c,q,48.,38.,ACID,.42*(1.-v))
		c.draw_circle(q,(1.-v)*(3.+j%4),Color(ACID,.86*(1.-v)),true,-1,true)

func arcade(a,c:Node2D,u:float,t:float) -> void:
	# As dentaduras soltam um dente quando mordem o quadradinho de gelo.
	var p:=Vector2(421.-371.*u,269.+21.*u+5.*sin(u*13.))
	for j in 11:
		var q:=Vector2(382.-PAN*u+49.*j,269.-3.6*j)
		if q.x>p.x-36.:continue
		var lit:=smoothstep(-1.93+j*.04,-1.61+j*.04,u)
		if lit<=0.:continue
		if j==0:
			a.glow(c,q,65,62,CYAN,.65*lit)
			c.draw_rect(Rect2(q-Vector2(9,9),Vector2(18,18)),Color("bce9ff",lit))
			c.draw_line(q+Vector2(-5,3),q+Vector2(3,-5),Color(Color.WHITE,lit),2.)
		else:
			a.rooftops.gleam(a,c,q,(5.+1.3*sin(t*7.+j))*lit,HONEY)
	var i:=floori(fposmod(10.5*u,3.)) if u<.03 else 3
	if u>0.:
		p.y-=88.*sin(PI*clampf(u/.76,0.,1.))
		flash(a,c,Vector2(377.-PAN*u,269),CYAN,u*2.3,126.)
	var r:Rect2=BITE[i]
	center(a,c,a.tex.assombros,r,p,.36,.09*cos(16.*u)+smoothstep(.03,.73,u)*TAU)
	if u>0.:
		var tooth:=Vector2(382.-PAN*u+229.*u,245.-474.*u+432.*u*u)
		a.rooftops.gleam(a,c,tooth,10.,Color("faf8dd"))

func fungus(a,c:Node2D,u:float,t:float) -> void:
	var p:=Vector2(387.-374.*u,WALK)
	var stage_pos:=fposmod(2.45*u,1.)
	var i:=floori(4.*stage_pos)
	var lift:=18.*sin(stage_pos*PI)
	for j in 26:
		var q:=fposmod(1.23*t+j*.618,1.)
		var spore:=p+Vector2(-28.+q*(152.+j*5.),-98.-lift*.37+q*(-103.+j*6.)+sin(7.*q+j)*11.)
		var shade:=HONEY.lerp(RUBY,j/26.)
		a.glow(c,spore,19,21,shade,.34*(1.-q))
		c.draw_circle(spore,(2.+j%4)*(1.-q),Color(shade,.91*(1.-q)),true,-1,true)
	a.street.under(a,c,p,105.)
	a.street.pose(c,a.tex.arcade,SPORE[i],p-Vector2(0,lift),.42,.03*cos(stage_pos*TAU),INK)

func block_drop(a,c:Node2D,x:float,u:float) -> void:
	var part:=rise(u,1.04,.63)
	if part<=0.:return
	var lift:=119.*(smoothstep(-1.,-.42,u)-pow(clampf(1.+u/.38,0.,1.),2.))
	var foot:=Vector2(x+38.,RAIL-lift)
	var i:=0 if u<-.87 else (1 if u<-.38 else (2 if u<0. else 3))
	var hit:=sin(PI*clampf(u/.38,0.,1.))
	a.street.under(a,c,Vector2(foot.x,RAIL),108.-lift*.5,part)
	a.street.pose(c,a.tex.arcade,SLIME[i],foot,.368,0.,INK,part,Vector2(1.+hit*.16,1.-hit*.21))
	flash(a,c,foot-Vector2(0,11),ACID,u*2.1,154.,15)
	if i==3:
		var star:=foot+Vector2(48.+104.*u,-62.-379.*u+402.*u*u)
		if star.y<RAIL-13.:a.rooftops.gleam(a,c,star,12.*part,ACID)

func lunch(a,c:Node2D,u:float,t:float) -> void:
	var i:=0 if u<-.93 else (1 if u<-.52 else (2 if u<-.04 else 3))
	var leap:=smoothstep(-.17,.62,u)
	var p:=Vector2(433.-u*374.,359.+7.*sin(t*6.)-193.*leap)
	a.street.under(a,c,Vector2(p.x,WALK),93.-57.*leap,1.-leap*.82)
	if i==3:
		for j in 11:
			var v:=fposmod(t*1.85+j*.43,1.)
			var bubble:=p+Vector2(33.+37.*sin(v*6.+j)*v,36.+132.*v)
			c.draw_circle(bubble,1.+j%5,Color(CYAN,.63*(1.-v)),false,1.,true)
	flash(a,c,p+Vector2(-25,-17),ACID,(u+.38)*2.82,104.)
	center(a,c,a.tex.abismo,CRAB[i],p,.407,.06*sin(u*18.)-.72*leap)

func speed(a,c:Node2D,u:float) -> void:
	var x:=408.-u*458.
	var f:=clampf((u+.66)/1.31,0.,1.)
	var h:=4.*f*(1.-f)
	var i:=0 if u<-.76 or u>.8 else (1 if u<-.59 or u>.62 else (2 if u<-.13 else 3))
	var p:=Vector2(x,WALK-46.-151.*h-6.*absf(cos(u*17.)))
	for j in 5:
		var f_ring:=.18+.155*j
		var instant:=f_ring*1.31-.66
		var ring:=Vector2(408.-instant*(458.-PAN)-u*PAN,390.-604.*f_ring*(1.-f_ring))
		var lit:=smoothstep(-1.68+j*.069,-1.41+j*.069,u)
		if lit<=0.:continue
		if u>instant:
			flash(a,c,ring,HONEY,(u-instant)*3.6,61.,6)
		else:
			a.glow(c,ring,43,43,HONEY,.44*lit)
			c.draw_arc(ring,11.,0,TAU,17,Color("ffb937",lit),3.6,true)
			c.draw_arc(ring,11.,-PI,-1.26,8,Color("fff1bf",lit),2.,true)
	a.street.under(a,c,Vector2(x,WALK),97.-55.*h,1.-.62*h)
	var angle:=-f*TAU*3. if i>=2 else .05*sin(u*10.)
	center(a,c,a.tex.velozes,ROLL[i],p,.364,angle)
	flash(a,c,Vector2(x,WALK-12.),HONEY,(u-.65)*3.,80.)

func car(a,c:Node2D,foot:Vector2,t:float) -> void:
	var x:=foot.x
	var i:=0 if x>834. else (1 if x>633. else (2 if x>321. else 3))
	var lift:=4.*absf(sin(16.*t)) if i>0 else 0.
	a.shadow(c,foot,184.)
	a.street.pose(c,a.tex.assombros,CAR[i],foot-Vector2(0,lift),.532,.016*sin(t*18.),Color("b3abc4"))
	if i>0:
		for j in 2:
			var beam:Vector2=[Vector2.ZERO,Vector2(-70.+79.*j,-55.),Vector2(-69.+80.*j,-59.),Vector2(-73.+82.*j,-92.+13.*j)][i]
			var lamp:=foot+beam-Vector2(0,lift)
			a.glow(c,lamp,88.,73.,HONEY,.81)
		a.glow(c,foot-Vector2(42,0),181,18,RUBY,.46)
	flash(a,c,foot-Vector2(38,109),HONEY,(632.-x)/211.,105.)

func vacuum(a,c:Node2D,u:float,t:float) -> void:
	var caught:=smoothstep(.08,.48,u)
	var p:=Vector2(432.-u*375.,WALK-46.-69.*caught)
	var i:=0 if u<-.97 else (1 if u<-.61 else (2 if u<.18 else 3))
	var suction:=rise(u+.19,.39,.34)
	var nozzle:=p+Vector2(-43.,-4.)
	for j in 3:
		var v:=clampf((u+.88-j*.21)*1.63,0.,1.)
		var ghost:=nozzle+Vector2(-158.+j*36.,-93.+j*38.+14.*sin(t*8.+j))*(1.-v)
		var r:=(1.-v)*18.
		if r<.4:continue
		var ribbon:=PackedVector2Array()
		for k in 12:
			var f:=k/11.
			ribbon.append(ghost.lerp(nozzle,suction*f)+Vector2(13.*sin(f*11.-t*9.)*f,r*f*2.*(1.-suction)))
		c.draw_polyline(ribbon,Color(CYAN,.62),r*.71,true)
		a.glow(c,ghost,r*5.,r*5.,CYAN,.56)
		c.draw_circle(ghost,r,Color("92fddb",.91),true,-1,true)
		for side in [-1,1]:
			c.draw_circle(ghost+Vector2((.19+.33*side)*r,0),r*.18,Color("1b485d"),true,-1,true)
	a.street.under(a,c,Vector2(p.x,WALK),93.-caught*47.)
	a.glow(c,nozzle,148.,111.,CYAN,.4*suction)
	center(a,c,a.tex.velozes,KNIGHT[i],p,.373,caught*TAU+.06*sin(14.*u))
	flash(a,c,p-Vector2(0,42),CYAN,(u-.11)*2.,122.)

func abyss(a,c:Node2D,x:float,u:float,t:float) -> void:
	var part:=rise(u,1.09,1.36)
	if part<=0.:return
	var p:=Vector2(x,RAIL+2.)
	var i:=0 if absf(u)>1.27 else (1 if u<-.42 else (2 if u<.46 else 3))
	var roar:=rise(u,.45,.28)
	a.glow(c,p-Vector2(0,105),573.,386.,Color("6d44cf"),(.45+.16*roar)*part)
	# Dois braços articulados sobem do outro lado do viaduto.
	for side in [-1,1]:
		var start:=p+Vector2(113.*side,-3.-17.*part)
		var previous:=start
		for k in 24:
			var v:=(k+1.)/24.
			var offset:=132.*v+v*42.*sin(7.*v+side*t*3.4)
			var pt:=start+Vector2(offset*side,-(154.+67.*roar)*v-36.*sin(v*5.4+t*3.)*v)*part
			var width:=(22.-20.*v)*part
			c.draw_line(previous,pt,Color("14132a",part),width*2.3,true)
			c.draw_circle(pt,width,Color("275158").lerp(Color("573468"),v),true,-1,true)
			c.draw_circle(pt-Vector2(side*width*.65,0),width*.34,Color("c0749b"),true,-1,true)
			previous=pt
	var squeeze:=.022*sin(t*4.)+.06*roar
	a.street.pose(c,a.tex.abismo,DEPTH[i],p,.867,0.,Color("c9c9e4"),part,Vector2(1.-squeeze,1.+squeeze))
	flash(a,c,p-Vector2(0,124),VIOLET,(u+.37)*1.16,247.,18)
	for j in 8:
		var fog:=p+Vector2(67.*(j-3.5)+24.*sin(t*2.+j),-9.-8.*cos(t+j))
		a.glow(c,fog,218.,62.,Color("839ee1"),.47*part)

static func mount(index:int,delta:float,w:float) -> Vector2:
	var slot:Vector3=MOUNTS[index]
	return Vector2(slot.x*w+slot.y*(w+1.)/1448.-delta,slot.z)

func lightning(a,c:Node2D,u:float,t:float,d:float,w:float) -> void:
	var part:=rise(u,1.08,.83)
	if part<=0.:return
	var p:=Vector2(.842*(w+1.)-d,LIP)
	var strike:=rise(u+.18,.19,.34)
	var idx:=0 if u<-.55 else (1 if u<.09 else (2 if u<.63 else 3))
	var rect:Rect2=BOLT[idx]
	# Linha da bancada em cada pose. Os dedos passam da borda só depois
	# que o peito está escondido atrás do ferro do guarda-corpo.
	var grip:float=[318.,318.,277.,296.][idx]
	var k:=.56
	var visible:=(grip-rect.position.y)*k*part
	var hand:=smoothstep(.90,1.,part)*maxf(0.,rect.end.y-grip)*k if idx<2 else 0.
	var top:=p-Vector2(0,visible)
	a.glow(c,p-Vector2(0,68),318,237,CYAN,part*(.19+strike*.53))
	if strike>0.:
		for j in 2:
			var rod:=Vector2((w+1.)*(.778+.116*j)-d,1.2+j*8.7)
			var bolt:=top+Vector2(-58.+j*116.,73.)
			arc_light(c,rod,bolt,t+j,strike)
			a.glow(c,rod,122,119,CYAN,.76*strike)
			a.glow(c,bolt,64,61,CYAN,.48*strike)
	a.street.under(a,c,p,173.,part*.73)
	a.street.pose(c,a.tex.classicos,rect,p+Vector2(0,hand),k,0.,Color("c2cedf"),clampf((visible+hand)/(k*rect.size.y),0.,1.))
	flash(a,c,p-Vector2(0,125),CYAN,(u+.34)*1.66,142.)
	if u>.12:a.glow(c,top+Vector2(8,114),46,41,HONEY,.42*part)

func telephone(a,c:Node2D,p:Vector2,u:float,t:float) -> void:
	var k:=.327
	a.street.under(a,c,p,117.)
	a.rooftops.pose(c,a.tex.apoios,BOOTH,Vector2(268,618),p,k,0.,WOOD)
	var counter:=p+Vector2(0.,-211.*k)
	var i:=0 if u<-.61 else (1 if u<-.14 else (2 if u<.36 else 3))
	var phone:=counter+Vector2(19.,0.)
	var ring:=rise(u+.5,.44,.46)
	var chime:=ring*(.5+.49*cos(24.*t))
	a.glow(c,counter-Vector2(0,26),87,66,Color("ffab67"),.56+.17*chime)
	a.glow(c,counter-Vector2(0,50),63,19,Color("ffe4a2"),.42+.19*chime)
	a.street.under(a,c,counter,59.,.69)
	a.glow(c,phone-Vector2(0,6),48,43,RUBY,.58*chime)
	var recoil:=.022*sin(4.8*t)+.084*chime
	var r:Rect2=CALL[i]
	c.draw_set_transform(phone,0.,Vector2(1.,1.+recoil))
	c.draw_texture_rect_region(a.tex.panico,Rect2((r.position-PHONE_BASE[i])*.161,r.size*.161),r,Color(1.18,1.16,1.22))
	c.draw_set_transform(Vector2.ZERO)
	if ring>0.:
		for j in 3:
			var v:=fposmod(t*2.46+j*.33,1.)
			c.draw_arc(phone-Vector2(0,9),10.+v*20.,-1.28,-.22,12,Color("ffcd9d",ring*(1.-v)),1.1,true)

func howling(a,c:Node2D,foot:Vector2,u:float,t:float) -> void:
	var k:=.303
	a.street.under(a,c,foot,166.)
	a.rooftops.pose(c,a.tex.apoios,CORNICE,Vector2(928,1145),foot,k,0.,STONE)
	var p:=foot+Vector2(0,-295.*k)
	var part:=rise(u,1.14,.83)
	if part<=0.:return
	# O eclipse passa por cima da lua que já existe no desenho da cidade.
	var moon:=Vector2(foot.x+45.,81.6)
	a.glow(c,moon,175,168,VIOLET,.48*part)
	c.draw_texture_rect(a.tex.eclipse,Rect2(moon-Vector2(47.,47.),Vector2(94.,94.)),false,Color(INK,part))
	var i:=0 if u<-.62 else (1 if u<-.25 else (2 if u<.15 else 3))
	var grow:=smoothstep(-.66,.25,u)
	var scale:=(.243+.057*grow)*(1.+.011*sin(t*12.))
	var src:Rect2=WOLF[i]
	var pivot:Vector2=WOLF_FEET[i]
	var height:=(pivot.y-src.position.y)*scale
	var drop:=height*(1.-part)
	var leap:=sin(PI*clampf((u-1.01)/.48,0.,1.))
	var dx:=-37.*smoothstep(1.02,1.8,u)
	var paws:=p+Vector2(dx,drop-14.*leap)
	var show:=minf(src.size.y,(p.y+2.-paws.y)/scale+pivot.y-src.position.y)
	if show<=0.:return
	a.glow(c,p-Vector2(0,56),169,143,VIOLET,.24*grow*part)
	flash(a,c,p-Vector2(0,68),HONEY,(u+.49)*1.83,97.)
	a.street.under(a,c,p+Vector2(dx,0),84.,part*.84)
	a.rooftops.pose(c,a.tex.classicos,Rect2(src.position,Vector2(src.size.x,show)),pivot,paws,scale,0.,INK)
	if i==3 and u<1.06:
		for j in 3:
			var q:=fposmod(1.65*u+j*.33,1.)
			c.draw_arc(paws-Vector2(0,100),13.+36.*q,-2.05,-1.13,16,Color("bddcff",.6*part*(1.-q)),1.56,true)

# A perseguição substitui um carro inteiro. O eixo Y vem da pista traseira.
func mine(a,c:Node2D,foot:Vector2) -> void:
	var u:=(400.-foot.x)/(PACE*TRAFFIC)
	var p:=Vector2(324.+.918*(foot.x-400.),foot.y)
	var gain:=38.*smoothstep(-.6,.91,u)
	var boulder:=p+Vector2(184.-gain,-56.-1.3*absf(sin(u*12.)))
	var contact:=Vector2(boulder.x,foot.y)
	a.shadow(c,contact,100.)
	a.glow(c,contact,148.,16.,HONEY,.15)
	for j in 7:
		var puff:=fposmod(u*2.91+j*.741,1.)
		var dust:=contact+Vector2(20.+puff*(42.+j*6.),-3.-puff*(8.+j*2.6))
		a.glow(c,dust,32.+28.*puff,17.+14.*puff,Color("acb6c5"),.52*(1.-puff))
	var travel:float=PACE*(.918*TRAFFIC-a.street.depth(foot.y))*u+gain
	a.rooftops.pose(c,a.tex.quarry,Rect2(448,448,448,448),Vector2(672,668),boulder,.277,-travel/56.,Color("bdc8df"))
	var surprise_at:=u+.323
	var i:=0 if surprise_at<-.71 else (1 if surprise_at<-.22 else (2 if surprise_at<.27 else 3))
	var jump:=sin(PI*clampf((surprise_at+.235)/.54,0.,1.))
	var axle:=p-Vector2(0,1.1*absf(cos(u*31.))+jump*19.)
	a.shadow(c,p,105.-jump*17.)
	a.glow(c,p,138,16,HONEY,.18*(1.-jump))
	a.rooftops.pose(c,a.tex.abismo,CART[i],AXLES[i],axle,.332,-.095*jump,INK)
	flash(a,c,p+Vector2(32,-6),HONEY,(surprise_at-.31)*3.36,74.)
	if i==2:a.glow(c,axle+Vector2(25,-103),63,67,HONEY,.48)

func stage(a,c:Node2D,foot:Vector2,u:float,t:float) -> void:
	var k:=.306
	a.street.under(a,c,foot,226.)
	a.rooftops.pose(c,a.tex.apoios,THEATER,Vector2(897,614),foot,k,0.,WOOD)
	var p:=foot-Vector2(0,88.*k)
	var idx:=0 if u<-.53 else (1 if u<-.22 else (2 if u<.33 else 3))
	var fault:=rise(u-.17,.44,.34)
	var power:=smoothstep(-2.,-.9,u)*(1.-smoothstep(.98,1.46,u))
	var rhythm:=sin(t*13.)
	for j in 2:
		var side:=1.-j*2.
		var spot:=p+Vector2(side*71.,0)
		var beam:=spot+Vector2(side*(-72.+28.*cos(t*3.)),-94.)
		c.draw_colored_polygon(PackedVector2Array([spot,beam+Vector2(-24,0),beam+Vector2(24,0)]),Color("ffbf7a",.16*power))
		a.glow(c,spot,51,34,HONEY,.72*power)
		if fault>0.:
			arc_light(c,spot,p+Vector2(23.*side,-51.),t+j,fault*.78)
		a.glow(c,p+Vector2(side*89.,-67.),54,77,HONEY,.22+.32*power)
	a.glow(c,p-Vector2(0,63),149,103,RUBY,fault*.6)
	a.street.under(a,c,p,81.,.68)
	var rect:Rect2=BIRD[idx]
	var bounce:=rhythm*(.012+.031*power)
	c.draw_set_transform(p,.035*cos(t*6.)*power,Vector2(1.-.35*bounce,1.+bounce))
	c.draw_texture_rect_region(a.tex.arcade,Rect2((rect.position-BIRD_FEET[idx])*.264,rect.size*.264),rect,Color("8a7e93").lerp(Color("f4decc"),power))
	c.draw_set_transform(Vector2.ZERO)
	flash(a,c,p-Vector2(0,65),RUBY,(u+.2)*1.61,108.)

func surprise(a,c:Node2D,foot:Vector2,u:float,t:float) -> void:
	a.street.under(a,c,foot,137.)
	a.rooftops.pose(c,a.tex.apoios,TROLLEY,Vector2(256,1153),foot,.257,0.,WOOD)
	var base:=foot-Vector2(0,250.*.257)
	var i:=0 if u<-.67 or u>1.25 else (1 if u<-.23 or u>1.08 else (2 if u<.24 or u>.92 else 3))
	var spring:=clampf(u+.23,0.,1.19)
	var recoil:=sin(spring*17.)*exp(-spring*3.)
	var rattle:=sin(43.*t)*rise(u+.55,.16,.31)
	var k:=.278
	a.street.under(a,c,base,58.,.73)
	var src:Rect2=JACK[i]
	var pivot:Vector2=BOX_FEET[i]
	# Só a parte acima da borda da caixa acompanha a mola.
	var seam:=pivot.y-92.
	var fixed:=Rect2(src.position.x,seam,src.size.x,src.end.y-seam)
	var upper:=Rect2(src.position.x,src.position.y,src.size.x,seam-src.position.y)
	a.rooftops.pose(c,a.tex.velozes,fixed,pivot,base,k,0.,INK)
	var rim:=base-Vector2(0,92.*k)
	c.draw_set_transform(rim+Vector2(.74*rattle,0),0.,Vector2(1.,1.+.31*recoil))
	c.draw_texture_rect_region(a.tex.velozes,Rect2(Vector2((src.position.x-pivot.x)*k,-upper.size.y*k),upper.size*k),upper,INK)
	c.draw_set_transform(Vector2.ZERO)
	flash(a,c,base-Vector2(7,48),RUBY,spring*1.4,99.,14)
	if i>=2:a.glow(c,base-Vector2(17,75),65.,61.,RUBY,.17+.12*cos(t*20.))
