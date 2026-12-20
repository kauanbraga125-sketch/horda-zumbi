extends RefCounted
const DISPARADA := [
	Rect2(15,114,318,167), Rect2(364,110,329,176), Rect2(710,122,351,156), Rect2(1071,92,371,160),
	Rect2(13,450,346,188), Rect2(374,439,344,199), Rect2(733,453,330,177), Rect2(1106,456,336,175),
	Rect2(6,899,346,122), Rect2(371,853,347,170), Rect2(731,745,338,281), Rect2(1085,802,358,221),
]
const ESPUMAS := [
	Rect2(10,9,495,234), Rect2(522,24,492,219), Rect2(1031,38,495,205),
	Rect2(8,303,498,194), Rect2(521,312,494,185), Rect2(1032,281,495,216),
	Rect2(9,521,497,228), Rect2(522,518,493,231), Rect2(1031,519,497,232),
	Rect2(9,772,496,238), Rect2(521,773,492,238), Rect2(1030,775,498,237),
]
const CARGA28 := [
	Rect2(14,1,830,353), Rect2(1014,29,320,321),
	Rect2(18,400,788,271), Rect2(839,464,687,144),
	Rect2(16,727,791,285), Rect2(1004,675,335,331),
]
const FERROVIA := [
	Rect2(12,30,681,309), Rect2(754,39,682,300),
	Rect2(24,424,661,277), Rect2(787,372,613,334),
	Rect2(9,817,688,228), Rect2(755,780,669,254),
]
const HONEY:=Color("ffd476")
const RED:=Color("ff4d3d")
const MINT:=Color("75ffe0")
const INK:=Color("140e1c")

# Posição na base do recorte. O mesmo eixo serve ao deck e às rodas.
func tile(c:Node2D,tex:Texture2D,src:Rect2,p:Vector2,w:float,rot:=0.,mod:=Color.WHITE) -> void:
	var sz:=Vector2(w,w/src.size.aspect())
	var center:=p-Vector2(0,sz.y*.5)
	c.draw_set_transform(center,rot)
	c.draw_texture_rect_region(tex,Rect2(-sz*.5,sz),src,mod)
	c.draw_set_transform(Vector2.ZERO)

func metal(a,c:Node2D,n:int,p:Vector2,w:float,rot:=0.,col:=Color.WHITE) -> void:
	tile(c,a.tex.ferrovia,FERROVIA[n],p,w,rot,col)

func car(g,id:String,p:Vector2,w:float,h:float,tilt:=0.,col:=Color.WHITE) -> void:
	var c:Node2D=g.paint_target
	var sz:=Vector2(w,h)
	c.draw_set_transform(p-Vector2(0,h*.5),tilt,Vector2(-1. if MonsterCatalog.VEHICLES[id].reverse else 1.,1.))
	c.draw_texture_rect(g.art.vehicle(id),Rect2(-sz*.5,sz),false,col)
	c.draw_set_transform(Vector2.ZERO)

func flare(a,c:Node2D,p:Vector2,col:Color,t:float,strength:=1.) -> void:
	a.glow(c,p,76,70,col,(.61+.19*sin(t*12))*strength)
	c.draw_circle(p,4.,col)
	c.draw_circle(p+Vector2(-1,-1),2.,Color("fff7df"))

func sparks(a,c:Node2D,p:Vector2,t:float,n:=10) -> void:
	for i in n:
		var f:=fposmod(i*.319+t*(1.4+.04*i),1.)
		var pt:=p+Vector2(-f*(53.+i*6.),-sin(PI*f)*(4.+i*3.))
		c.draw_line(pt,pt+Vector2(7-5*f,cos(PI*f)*3),Color(HONEY,1.-f),2.,true)
	a.glow(c,p,75,35,RED,.44+.17*sin(33.*t))

func train(g,a,p:Vector2,t:float) -> void:
	var c:Node2D=g.paint_target
	for i in 3:
		var loc:=p+Vector2(i*359.,sin(t*22.+float(i))*.8)
		a.shadow(c,loc,352.)
		metal(a,c,mini(1,i),loc,363.)
		if i>0:
			a.glow(c,loc-Vector2(0,77),310,94,MINT,.13+.07*sin(t*3+i))
			continue
		for j in 5:
			var f:=fposmod(t*1.35+j*.2,1.)
			a.smoke(c,loc+Vector2(-75.+f*212.,-154.-98.*f),94.+f*108.,t+float(j),Color("c5ceec"),.72*(1.-f))
		flare(a,c,loc-Vector2(134,90),HONEY,t)
		a.glow(c,loc-Vector2(243,89),246,66,HONEY,.39)
		var axle:=loc+Vector2(24,-36.)
		var crank:=Vector2.from_angle(-t*19.)*13.
		c.draw_line(axle+crank-Vector2(66,0),axle+crank+Vector2(66,0),Color("e8b572"),4.,true)
		sparks(a,c,loc+Vector2(137,-5),t,8)

func signal_light(a,c:Node2D,foot:Vector2,eta:float,t:float) -> void:
	var pos:=foot-Vector2(0,207)
	c.draw_line(foot,pos,INK,12)
	c.draw_line(foot-Vector2(3,0),pos-Vector2(3,0),Color("9d7959"),2)
	c.draw_rect(Rect2(pos-Vector2(19,45),Vector2(38,90)),Color("120f20"))
	c.draw_rect(Rect2(pos-Vector2(19,45),Vector2(38,90)),Color("9d7859"),false,2.)
	var k:=2 if eta>1.7 else (1 if eta>.84 else 0)
	for i in 3:
		var q:=pos+Vector2(0,(i-1)*26)
		var col:Color=[RED,HONEY,MINT][i]
		c.draw_circle(q,11.,Color("362838"))
		c.draw_circle(q,8.,col if k==i else col.darkened(.78))
		if i==k:flare(a,c,q,col,t)

func traffic(g,a,at:Vector2,eta:float,t:float) -> void:
	var c:Node2D=g.paint_target
	signal_light(a,c,at+Vector2(-219,0),eta,t)
	for i in 3:
		var u:=clampf((1.9-eta)-i*.52,0.,1.25)/1.25
		if u<=.0 or u>=1.:continue
		var x:=at.x+814.-u*1820.
		var pt:=Vector2(x,463+float(i)*22.)
		var width:=138.+i*16.
		a.shadow(c,pt,width)
		a.at_ground(c,"seda-antigo",Rect2(25,12,478,212),pt,Vector2(width,width*.45),Color("bcc5df"))
		a.glow(c,pt-Vector2(width*.45,31),95,39,HONEY,.57)
	a.shadow(c,at,218)
	car(g,"car",at,224.,101.)
	flare(a,c,at+Vector2(98,-33),RED,t)

# As animações têm o pé no nível da colisão. No voo, as patas se recolhem.
func rats(a,c:Node2D,at:Vector2,t:float) -> void:
	for i in [1,2,0]:
		var stride:float=t*(2.19+i*.086)+i*.31
		var k:=floori(fposmod(stride*8.,8.))
		var hop:float=[0.,0.,4.,11.,6.,0.,0.,0.][k]
		var x:float=(i-1)*117.+6.*sin(t*5.1+i*2.)
		var foot:=at+Vector2(x,1.)
		var w:float=DISPARADA[k].size.x*(.405-.011*float(i%2))
		a.shadow(c,foot-Vector2(14.,1.),97.-2.6*hop)
		if k in [1,2,3,6]:
			for n in 4:
				var u:=fposmod(stride*2.+n*.176,1.)
				var point:=foot+Vector2(7.+u*(41.+n*6.),-2.-sin(u*PI)*(3.+3*n))
				c.draw_line(point,point+Vector2(3.,-1.),Color("cbdfef",.64*(1.-u)),2.)
		tile(c,a.tex.disparada,DISPARADA[k],foot-Vector2(0,hop),w)

# Cada crista conserva seu desenho original. A transparência acompanha a
# profundidade da espuma e dissolve a emenda do fundo antes da borda do recorte.
func surf_strip(c:Node2D,tex:Texture2D,src:Rect2,box:Rect2,t:float,layer:int,gain:float) -> void:
	var dim:=Vector2(tex.get_size())
	var rows:=[0.,.52,.82,.925,1.] if layer==0 else [0.,.37,.71,1.]
	for j in range(rows.size()-1):
		var u0:float=rows[j]
		var u1:float=rows[j+1]
		var last:=Vector2.ZERO
		var a0:=Vector2.ZERO
		var a1:=Vector2.ZERO
		var al:=Color.WHITE
		var bl:=Color.WHITE
		for k in 13:
			var f:=k/12.
			var edge:=sin(t*6.+k*1.8)*.025
			var lo:=1.
			var hi:=1.
			if layer==0:
				lo=1.-smoothstep(.50+.21*u0,.77+.205*u0,f)
				hi=1.-smoothstep(.50+.21*u1,.77+.205*u1,f)
				lo*=1.-smoothstep(.881,1.,u0+edge)
				hi*=1.-smoothstep(.881,1.,u1+edge)
			else:
				var fade:=smoothstep(0.,.24,f)*(1.-smoothstep(.57,1.,f))
				lo=fade*sin(u0*PI)
				hi=fade*sin(u1*PI)
			var uv0:=(src.position+Vector2(f,u0)*src.size)/dim
			var uv1:=(src.position+Vector2(f,u1)*src.size)/dim
			var top:=Color(1.,1.,1.,maxf(0.,lo)*gain)
			var bottom:=Color(1.,1.,1.,maxf(0.,hi)*gain)
			var pos:=box.position+box.size*Vector2(f,u0)
			var depth:=Vector2(0.,box.size.y*(u1-u0))
			if k>0:
				var verts:=PackedVector2Array([last,pos,pos+depth,last+depth])
				c.draw_polygon(verts,PackedColorArray([al,top,bottom,bl]),PackedVector2Array([a0,uv0,uv1,a1]),tex)
			a0=uv0
			a1=uv1
			al=top
			bl=bottom
			last=pos

func roller(a,c:Node2D,p:Vector2,t:float,w:float,reverse:=false) -> void:
	var n:=posmod(floori(t*10.5),6)
	var src:Rect2=ESPUMAS[n]
	var h:=w/src.size.aspect()
	var tint:=Color("37e8de")
	a.glow(c,p-Vector2(0,15.),w*1.57,69.,Color("061721"),.81)
	a.glow(c,p-Vector2(8,29.),w*1.32,98.,tint,.27)
	c.draw_set_transform(p,0.,Vector2(-1. if reverse else 1.,1.))
	# Agua rasa atrás da crista, projetada sobre a calçada molhada.
	for i in 28:
		var u:=fposmod(.33*t+.319*i,1.)
		var y:float=-1.-float(i%7)*1.18
		var x:=w*lerpf(-.52,.79,u)
		var gleam:=Color("55d7d1",sin(PI*u)*(.25+.24*sin(i+6.*t)))
		c.draw_line(Vector2(x,y),Vector2(x+16.+i%14,y),gleam,1.9,true)
	surf_strip(c,a.tex.carga28,CARGA28[3],Rect2(-w*.18,-w*.124,w*1.1,w*.16),t,1,.77)
	surf_strip(c,a.tex.espumas,src,Rect2(-w*.5,-h+2.,w,h),t,0,1.)
	# Línguas de espuma independentes, sem a quina reta do atlas.
	for i in 5:
		var u:=fposmod(.87*t+i*.211,1.)
		var sz:=w*(.46+.17*u)
		var base:=w*(-.73+u*1.06)
		var thickness:float=(.12-.077*u)*w
		surf_strip(c,a.tex.carga28,CARGA28[3],Rect2(base,-thickness*.84,sz,thickness),t,1,.81*sin(PI*u))
	for i in 41:
		var u:=fposmod(.317*i+t*(1.48+.13*(i%6)),1.)
		var drift:=.12+.07*(i%5)
		var pt:=Vector2(w*(-.21+.14*cos(i*2.9)-u*drift),-h*(.65+.18*sin(i*1.73)+.83*u-1.44*u*u))
		if i>=19:
			pt=Vector2(w*(-.51+.08*sin(i*1.4)+u*(.3+.063*(i%6))),-4.-sin(PI*u)*(8.+4.1*(i%6)))
		if pt.y<0.:
			c.draw_line(pt,pt+Vector2(-4.,u*8.-3.),Color("befff6",.87-.72*u),1.55+(i%4)*.52,true)
	c.draw_set_transform(Vector2.ZERO)



func masonry(g,a,p:Vector2,t:float,eta:float) -> void:
	var c:Node2D=g.paint_target
	var u:=clampf((1.81-eta)/1.11,0.,1.)
	var after:=maxf(0.,.70-eta)
	var height:=755.*(1.-u*u)+absf(sin(after*17.))*maxf(0.,24.-after*71.)
	var loc:=p+Vector2(-38.*(1.-u),1.-height)
	a.shadow(c,p,399.)
	if u<1.:
		for i in [-1,1]:
			flare(a,c,p+Vector2(157.*i,-6.),RED,t)
			for j in 5:
				var f:=fposmod(t*1.6+.2*j,1.)
				var fall:=p+Vector2(i*(90.+59.*sin(4.*j)),-630.*(1.-f*f))
				c.draw_rect(Rect2(fall,Vector2(7+j,6+j)),Color("857989"))
		a.smoke(c,loc-Vector2(0,56),236.,t,Color("867c88"),.77)
	tile(c,a.tex.carga28,CARGA28[0],loc,403.,(u-1.)*.14+.023*sin(23.*after)*exp(-after*8.))
	if u<1.:return
	for i in 20:
		var duration:=.42+.097*(i%6)
		var f:=clampf(after/duration,0.,1.)
		if f>=1.:continue
		var dir:=1. if i%2==0 else -1.
		var stone:=p+Vector2(dir*(112.+f*(68.+i*5.)),-4.-(59.+9.*(i%9))*4.*f*(1.-f))
		c.draw_set_transform(stone,f*(i+3.)*dir)
		var sz:=float(6+i%9)
		c.draw_rect(Rect2(-sz,-sz*.68,sz*2.,sz*1.36),Color("241a30",1.-f*f))
		c.draw_rect(Rect2(2.-sz,1.-sz*.68,sz*1.48,sz*.88),Color("8c7980",1.-f*f))
		c.draw_set_transform(Vector2.ZERO)
	for i in [-1,1]:
		a.smoke(c,p+Vector2(i*(94.+87.*minf(1.,after*3.)),2.),174.,t+i,Color("e0c4ac"),.9*exp(-after*1.78))

func cargo(g,a,p:Vector2,t:float,eta:float) -> void:
	var c:Node2D=g.paint_target
	var elapsed:=1.92-eta
	var truck:=p+Vector2(97.-maxf(0.,elapsed)*445.,-60.)
	a.shadow(c,truck,262.)
	car(g,"truck",truck,291.,139.,.009*sin(t*15),Color("9088a6"))
	for i in 3:
		var time:=elapsed-.101*i
		var f:=clampf(time/.71,0.,1.)
		var v:=clampf((time-.71)/.36,0.,1.)
		var end:=p+Vector2((i-1)*84.,1.)
		var pt:Vector2=(truck+Vector2(93,-90)).lerp(end,f)
		pt.y-=sin(f*PI)*(109.+i*12.)+sin(v*PI)*(22.+i*3.)
		a.shadow(c,end,80.)
		var spin:float=(1. if i%2 else -1.)*(TAU*f+.085*sin(v*TAU))
		tile(c,a.tex.carga28,CARGA28[1],pt,82.,spin)
		if v>0. and v<1.:sparks(a,c,end-Vector2(13,4),t,4)

# A descarga termina na carroceria e percorre a faixa que machuca a horda.
func arc(c:Node2D,p:Vector2,q:Vector2,t:float,amp:float,gain:float) -> void:
	var path:=PackedVector2Array()
	var ortho:=(q-p).normalized().orthogonal()
	var seed:=floorf(t*16.)
	for i in 13:
		var u:=i/12.
		path.append(p.lerp(q,u)+ortho*(sin(i*77.7+seed*61.2)*amp*sin(u*PI)))
	c.draw_polyline(path,Color("366aff",.52*gain),amp*.30+6.,true)
	c.draw_polyline(path,Color("78cfff",gain),4.,true)
	c.draw_polyline(path,Color("f8ffff",gain),1.85,true)

func lightning(g,a,at:Vector2,t:float,eta:float) -> void:
	var c:Node2D=g.paint_target
	var power:=smoothstep(-1.45,-.6,eta)*(1.-smoothstep(1.4,2.18,eta))
	var peak:=clampf(1.-absf(eta-1.14)*6.,0.,1.)
	c.draw_rect(g.scenery.view_rect(),Color("050823",power*.57))
	if peak>.0:c.draw_rect(g.scenery.view_rect(),Color("b5d4ff",.19*peak))
	var pole:=at-Vector2(7.,72.)
	var hit:=smoothstep(1.43,1.12,eta)*smoothstep(-1.34,-.74,eta)
	if hit>0.:
		var flash:=hit*(.32+.27*maxf(0.,sin(t*22.)))+.43*peak
		arc(c,pole-Vector2(69.,714.),pole,t,45.,flash)
		arc(c,pole-Vector2(21.,267.),pole+Vector2(168.,-503.),t+.25,32.,flash)
		arc(c,pole-Vector2(8.,147.),pole-Vector2(166.,283.),t+.1,28.,.9*flash)
		a.glow(c,pole,393,324,Color("688eff"),flash*.76)
	metal(a,c,5,at+Vector2(0,1.),253.)
	flare(a,c,at-Vector2(110,41),RED,t)
	if hit>0.:
		a.glow(c,at-Vector2(0,8),392,47,Color("69d6ff"),hit*.9)
		for k in [-1,1]:
			var contact:=at+Vector2(162*k,-3.)
			arc(c,pole+Vector2(k*56.,2.),contact,t*.94,15.,hit)
			arc(c,at-Vector2(0,10),contact,t+k*.04,9.,hit)
			for i in 4:
				var f:=fposmod(t*2.+i*.25,1.)
				var tip:=contact+Vector2((19.-7.*i)*k*f,-f*(22.+6*i))
				c.draw_line(tip,tip+Vector2(3,-6),Color("dcfcff",(1.-f)*hit),2.,true)

func roof(g,a,c:Node2D,e:Dictionary,at:Vector2,eta:float,t:float) -> void:
	var bus:bool=e.car_type=="bus"
	var w:float=e.width
	var h:float=e.high
	var ix:int=e.order
	var approach:=clampf((eta-.74)/.72,0.,1.)
	var shift:=approach*approach*55.
	var pos:=at+Vector2(shift,1.)
	var paint:Color=[Color("fff9ea"),Color("a8c7ff"),Color("fcceb9"),Color("d9e6ff"),Color("bbe4ec"),Color("ffe8bd")][ix]
	a.shadow(c,pos,w)
	car(g,e.car_type,pos,w+6.,h+5.,.029*sin(approach*PI),paint)
	var rear:=pos+Vector2(w*.455,-h*.29)
	flare(a,c,rear,RED,t+ix*.18,.87)
	if ix in [1,3,5]:
		a.smoke(c,pos-Vector2(w*.32,h*.52),97,t+ix,Color("cdd9e6"),.42)
	if ix in [2,3]:
		var side:=1. if ix==2 else -1.
		var edge:=pos+Vector2(side*(w*.5-22.),-h*(.85 if bus else .65))
		flare(a,c,edge,HONEY,t,1.2)
	if approach>.0 and approach<1.:sparks(a,c,pos+Vector2(w*.34,-3.),t,6)

const Debris:=preload("res://scripts/avenue_breakdown.gd")
const Part:=Debris.Bit
const Mode:=Debris.PathKind
const PARTS:=[
	Rect2(53,43,322,331),Rect2(421,142,410,137),Rect2(839,154,403,115),
	Rect2(54,443,321,351),Rect2(410,502,418,238),Rect2(847,444,389,351),
	Rect2(67,824,294,409),Rect2(436,844,372,380),Rect2(831,914,414,241)]
const AIR:=Color("7fe5fe")
const FLOOR_ALERT:=Color("ffad65")

func component(a,c:Node2D,id:int,pose:Transform2D,w:float,col:=Color.WHITE) -> void:
	c.draw_set_transform_matrix(pose)
	if id==Part.TIRE:
		c.draw_texture_rect(a.van.wheel,Rect2(-.5*w,-.5*w,w,w),false,col)
		for j in 4:
			c.draw_arc(Vector2.ZERO,w*.42,j*PI*.5,j*PI*.5+.55,10,Color(HONEY,col.a),3.,true)
	else:
		var src:Rect2=PARTS[id]
		var size:=Vector2(w,w/src.size.aspect())
		c.draw_texture_rect_region(a.tex["pecas-vigia"],Rect2(-size*.5,size),src,col)
	c.draw_set_transform(Vector2.ZERO)

func smoke_trail(a,c:Node2D,point:Vector2,t:float,heat:float) -> void:
	for j in 9:
		var f:=fposmod(t*1.22+j/9.,1.)
		var pos:=point+Vector2(-f*(32.+116.*heat)+8.*sin(j+t*9.),-(f*f*86.+45.*f))
		var tint:=Color("dfc299").lerp(Color("4b4250"),smoothstep(.08,.49,f))
		a.sprite(c,"fumaca-da-galeria",pos,22.+f*(34.+70.*heat),Color(tint,(1.-f)*(.42+.38*heat)))

# As peças presas e as soltas partem do mesmo ponto local da caminhonete.
func battered_truck(g,a,mat:Transform2D,t:float,roll:float,light:float,drive:float) -> void:
	var c:Node2D=g.paint_target
	var r=g.runner
	var p=r.pursuit
	var bits:Debris=p.parts
	var tire:=bits.gone(Part.TIRE)
	var dark:=bits.gone(Part.LAMP)
	var hood:=bits.gone(Part.HOOD)
	var shake:=sin(t*27.)+sin(t*43.)*.5
	if tire:
		mat=mat*Transform2D(.067+.008*shake,Vector2(0.,6.9+shake*.84))
	if dark: light=0.
	elif bits.gone(Part.PIPE):light*=.59+.41*signf(sin(t*27.)+.66)
	if not bits.gone(Part.PIPE):
		component(a,c,Part.PIPE,mat*Transform2D(.03,Debris.PINS[Part.PIPE]),94.,Color("bcabb7"))
	a.van.paint(g,c,mat,Vector2.ZERO,t,roll,light,drive,0.,0.,true,-1,54.,"",true,0.,a.guard.bind(r),tire)
	c.draw_set_transform(Vector2.ZERO)
	var cab:=mat*Transform2D(-sin(t*13.5)*drive*.012,Vector2(0.,sin(t*29.)*drive*1.4))
	var metal_tone:=Color("c8b9b4")
	if not bits.gone(Part.HUB):
		component(a,c,Part.HUB,mat*Transform2D(roll/31.,Debris.PINS[Part.HUB]),40.,metal_tone)
	if not bits.gone(Part.SPARE):
		component(a,c,Part.SPARE,cab*Transform2D(.23,Debris.PINS[Part.SPARE]),66.,metal_tone)
	if bits.gone(Part.PIPE):
		component(a,c,Part.DOOR,cab*Transform2D(0.,Vector2(16.,-89.)),67.,Color("b6b2b3"))
		var leak:=mat*Vector2(-160.,-27.)
		a.smoke(c,leak,55.,t,Color("a69e9b"),.68)
		sparks(a,c,leak,t,4)
	if not hood:
		component(a,c,Part.HOOD,cab*Transform2D((-.094+.045*shake) if tire else 0.,Debris.PINS[Part.HOOD]-Vector2(0,7. if tire else 0.)),91.,metal_tone)
	else:
		component(a,c,Part.ENGINE,cab*Transform2D(.04*shake,Vector2(88.,-104.+shake*1.7)),88.,Color("e3d1bb"))
	if not dark:
		component(a,c,Part.LAMP,cab*Transform2D(0.,Debris.PINS[Part.LAMP]),32.,Color("ffdeae"))
	else:
		c.draw_set_transform_matrix(cab)
		c.draw_circle(Vector2(146,-86),11.,Color("574b4a"))
		c.draw_circle(Vector2(146,-86),8.,INK)
		var wire:=Vector2(159.+3.*sin(t*14.),-66.+3.*cos(t*12.))
		c.draw_polyline(PackedVector2Array([Vector2(145,-86),Vector2(156,-81),wire]),Color("da7b46"),2.4,true)
		c.draw_set_transform(Vector2.ZERO)
		if cos(t*27.)>.15:a.glow(c,cab*wire,34,37,HONEY,.79)
		smoke_trail(a,c,cab*Vector2(108.,-124.),t,1. if hood else (.78 if tire else .4))
	if tire:
		var axle:=mat*Debris.PINS[Part.TIRE]
		c.draw_set_transform_matrix(mat*Transform2D(roll/17.,Debris.PINS[Part.TIRE]))
		c.draw_circle(Vector2.ZERO,19.,INK)
		c.draw_circle(Vector2.ZERO,16.,Color("847175"))
		c.draw_circle(Vector2.ZERO,13.,Color("47292f"))
		for j in 6:c.draw_circle(Vector2.from_angle(j*TAU/6.)*10.,2.3,Color("ffae50"))
		c.draw_circle(Vector2.ZERO,5.,Color("ffe694"))
		c.draw_set_transform(Vector2.ZERO)
		sparks(a,c,axle+Vector2(0,16.),t,16)
		a.glow(c,axle,78.,48.,RED,.52+.21*sin(23.*t))
	if p.phase in ["charge","brake"] and p.clock>.05 and p.clock<Debris.RELEASE and p.attempts>0:
		var next:int=Debris.ITEMS[p.attempts-1]
		a.glow(c,cab*Debris.PINS[next],76.,74.,HONEY,.47+.22*sin(37.*t))

func debris_angle(b:Debris) -> float:
	if b.item in [Part.SPARE,Part.TIRE,Part.HUB]:return -b.elapsed*14.2
	var f:=clampf(b.elapsed/(Debris.REBOUND-Debris.RELEASE),0.,1.)
	if b.high:return -f*TAU-maxf(0.,b.elapsed-.61)*6.
	if b.flight==Mode.DROP:
		var k:=clampf((b.elapsed-.61)/.39,0.,1.)
		return TAU*(f+k)+.08*sin(26.*b.elapsed)*k
	return TAU*f+.09*sin(b.elapsed*32.)*f

func loose_part(g,a,b:Debris,t:float) -> void:
	var c:Node2D=g.paint_target
	var r=g.runner
	var at:Vector2=b.point
	var w:float=Debris.SIZE[b.item]
	var col:=AIR if b.high else FLOOR_ALERT
	if b.touched:
		var age:=b.elapsed-b.hit_at
		if age>.45:return
		at=b.impact+Vector2(372.*age,1130.*age*age-415.*age)
		var u:=clampf(age/.45,0.,1.)
		component(a,c,b.item,Transform2D(11.*age,at),w*(1.-.44*u),Color(Color.WHITE,1.-u))
		sparks(a,c,b.impact,t,15)
		return
	if b.flash>0.:sparks(a,c,b.impact,t,10)
	var travel:=clampf(b.elapsed/.61,0.,1.)
	var attached:float=[40.,94.,93.,32.,91.,86.,68.,66.,112.,62.][b.item]
	w=lerpf(attached,w,smoothstep(0.,.85,travel))
	a.shadow(c,Vector2(at.x,r.FLOOR+1.),w*.92)
	var velocity:Vector2=at-b.previous
	var tail:Vector2=-velocity.normalized()
	if travel>.15:
		for i in [-1.,0.,1.]:
			var start:Vector2=at+tail*(w*.29)+tail.orthogonal()*i*12.
			var end:Vector2=start+tail*(36.+cos(i*7.+t*12.)*18.)
			c.draw_line(start,end,Color(col,.56-.1*absf(i)),3.2,true)
	a.glow(c,at,w*1.86,w*1.86,col,.52+.1*cos(16.*t))
	component(a,c,b.item,Transform2D(debris_angle(b),at),w,Color(1.26,1.26,1.26,1.))
	if b.elapsed<.17:
		sparks(a,c,b.pin,t,9)
	if not b.high and at.y>r.FLOOR-b.ground_clearance()-10. and travel>=.99:
		sparks(a,c,Vector2(at.x+w*.33,r.FLOOR-3.),t,6)

func part_warning(g,a,center:Vector2) -> bool:
	var b:Debris=g.runner.pursuit.parts
	if not b.active or b.touched or b.eta<-.02:return false
	var c:Node2D=g.paint_target
	var first:=b.feint() and b.elapsed<.39
	var go:=b.eta<.68 and not b.high
	var col:=HONEY if first else (AIR if b.high else (MINT if go else FLOOR_ALERT))
	var tip:="FIQUE NO CHÃO" if b.high else ("PULE AGORA!" if go else "VEM POR BAIXO")
	if first:tip="VAI QUICAR!" if b.flight==Mode.LIFT else "VAI CAIR!"
	var title:String=Debris.NAMES[b.item]+"  •  "+tip
	var plate:=Rect2(center-Vector2(246.,35.),Vector2(492.,69.))
	g.panel(plate,Color("111125f4"),col,10,2,false)
	component(a,c,b.item,Transform2D(0.,plate.position+Vector2(40.,33.)),44.)
	g.home_menu.label(g,title,center+Vector2(26.,5.),22,col,true,393.,true,2)
	g.progress_bar(Rect2(plate.position+Vector2(78,52),Vector2(390,5)),clampf(1.-b.eta/1.65,0.,1.),col)
	return true


func special(g,a,e:Dictionary,key:String,at:Vector2,eta:float,t:float) -> void:
	var c:Node2D=g.paint_target
	if e.get("surprise",false):
		g.runner.pursuit.extra.mix.street_art(a,c,e,at,eta,t)
		return
	match key:
		"blecaute":
			lightning(g,a,at,t,eta)
			if e.has("shock") and t-e.shock<.44:
				var point:=Vector2(g.runner.ANCHOR-14.,at.y-59.)
				var gain:float=1.-(t-e.shock)/.44
				arc(c,at-Vector2(0,32),point,t,16.,gain)
				a.glow(c,point,186.,168.,Color("90f8ff"),gain*.87)
				for i in 6:
					arc(c,point,point+Vector2.from_angle(i*PI/3.+t)*77.,t,11.,gain)
		"ratos":rats(a,c,at,t)
		"trem":train(g,a,at,t)
		"enchente":roller(a,c,at+Vector2(0,1.),t,354.)
		"terremoto":masonry(g,a,at,t,eta)
		"carga":cargo(g,a,at,t,eta)
		"cruzamento":traffic(g,a,at,eta,t)
		"contramao","coletivo":
			a.shadow(c,at,333.)
			car(g,"bus",at,348.,161.,sin(t*14)*.006)
			flare(a,c,at+Vector2(-157,-39),HONEY,t)
			if key=="contramao":a.smoke(c,at+Vector2(147,-14),74,t,Color("cce4ff"),.77)
		"sedan":
			a.shadow(c,at,261)
			metal(a,c,5,at,268.)
			sparks(a,c,at+Vector2(107,-6),t,6)
		"engavetamento","fila":roof(g,a,c,e,at,eta,t)

func bridge(g,a,p,t:float) -> void:
	var r=g.runner
	var c:Node2D=g.paint_target
	var left:float=g.scenery.view_left
	var tail:int=p.tail_index(r)
	if tail<0:return
	var edge:float=minf(r.members[tail].x-88.,left+310.) - (1.-p.extra.bridge)*450.
	if edge<=left-20:return
	var y:float=r.FLOOR
	var interval:=127.
	var stop:=floori((r.world_px+edge)/interval)
	var start:=floori((r.world_px+left-240.)/interval)
	var line:float=stop*interval-r.world_px
	c.draw_rect(Rect2(left,y,maxf(0.,line-left),maxf(0.,g.scenery.view_bottom-y)),Color("090815"))
	for k in range(start,stop+1):
		var x:float=k*interval-r.world_px
		var u:=maxf(0.,(edge-x-interval)/380.)
		var drop:=600.*u*u
		var pos:=Vector2(x+interval*.5,y+drop+43.)
		metal(a,c,4,pos,132.,u*1.48)
		for j in 4:
			var v:=maxf(0.,u+.053*j)
			c.draw_circle(Vector2(x+12+31*j,y+16+540*v*v),4.+j,Color("5c546b"),true,-1,true)
	a.smoke(c,Vector2(line+36,y+37),135,t,Color("b8acb6"),.60)
	sparks(a,c,Vector2(line+4,y+2),t,9)

func last_truck(g,a,at:Vector2,t:float) -> void:
	# O chassi trava na viga. A chapa da caçamba cai sobre o vão.
	var r=g.runner
	var c:Node2D=g.paint_target
	var rem:float=r.pursuit.end-r.world_px
	var travel:=smoothstep(2570.,1940.,rem)
	var settle:=smoothstep(1940.,1740.,rem)
	var foot:=Vector2(lerpf(g.scenery.view_left-320.,at.x,travel),at.y-67.*(1.-travel)+39.*settle)
	var angle:float=-.17*settle+.14*sin(PI*travel)
	var k:float=.77+.08*travel
	var mat:=Transform2D(angle,Vector2(k,k),0.,foot)
	a.shadow(c,foot,314.)
	battered_truck(g,a,mat,t,minf(2580.,(2570.-rem)*2.5),.97,.85-.73*settle)
	c.draw_set_transform(Vector2.ZERO)
	if travel>.85:
		sparks(a,c,foot+Vector2(114,-31.),t,13)
		a.smoke(c,foot+Vector2(124,-67),89,t,Color("e5baa5"),.82)
	if settle>0.:
		var u:=smoothstep(0.,1.,settle)
		metal(a,c,2,at+Vector2(-34.*(1-u),20.-71.*(1.-u)),308.,.65*(1.-u),Color(Color.WHITE,u))
		if u>.93:a.glow(c,at+Vector2(76,-34),112,57,MINT,.36+.21*sin(t*9.))

func street(g,a) -> void:
	var r=g.runner
	var c:Node2D=g.paint_target
	var p=r.pursuit
	var t:float=r.elapsed
	var view:Rect2=g.scenery.view_rect()
	if not p.exposed(r):return
	if p.extra.bridge>.0:bridge(g,a,p,t)
	for e in p.extra.cues:
		if e.taken or e.x<view.position.x-(1250. if e.beat=="trem" else 776.):continue
		var key:String=e.beat
		var at:=Vector2(e.x,r.FLOOR)
		var eta:float=(e.x-r.ANCHOR)/maxf(1.,r.speed-e.vx)
		if key=="salto" and e.get("ramp",false):
			if p.end-r.world_px<2580.:last_truck(g,a,at,t)
			continue
		if e.x>view.end.x+400.:continue
		if key=="vao":
			var edge:=at+Vector2(e.width,0)
			if e.shut:
				var top:=edge-Vector2(0,137)
				var hinge:=at+Vector2(e.plate_begin,0.)
				for span in [[at,hinge],[hinge,top]]:
					var start:Vector2=span[0]
					var end:Vector2=span[1]
					var length:=start.distance_to(end)
					c.draw_set_transform(start,(end-start).angle())
					c.draw_rect(Rect2(0,0,length+2,22),Color("353140"))
					for j in range(0,int(length)-8,17):
						c.draw_line(Vector2(j,3),Vector2(j+10,18),Color("d99643"),6.,true)
					c.draw_line(Vector2.ZERO,Vector2(length+2,0),Color("eace95"),4.)
					c.draw_line(Vector2(0,22),Vector2(length,22),INK,4.)
					c.draw_set_transform(Vector2.ZERO)
				flare(a,c,hinge,HONEY,t)
				flare(a,c,top,HONEY,t)
			else:
				for lip in [at,edge]:
					flare(a,c,lip-Vector2(0,6),RED,t)
					sparks(a,c,lip,t,4)
			continue
		if e.kind in ["gap","collapse"]:
			if eta>-.12:
				var edge:=at-Vector2(5.,2.)
				var end:=edge+Vector2(e.width+9.,0.)
				for i in 7:
					var pos:=edge.lerp(end,i/6.)
					c.draw_line(pos,pos+Vector2(5,5),Color("ffe695"),2.)
					if e.kind=="collapse":
						var f:=smoothstep(1.42,.1,eta)
						c.draw_polyline(PackedVector2Array([pos,pos+Vector2(10,16*f),pos+Vector2(-4,26*f),pos+Vector2(4,53*f)]),INK,4.,true)
				flare(a,c,edge,HONEY,t)
				flare(a,c,end,HONEY,t)
			continue
		special(g,a,e,key,at,eta,t)
	if p.parts.active:loose_part(g,a,p.parts,t)
	

func warning(g,a,center:Vector2) -> bool:
	var c:Node2D=g.paint_target
	var act=g.runner.pursuit.extra
	if part_warning(g,a,center):return true
	if act.hint.is_empty():return false
	var before:float=act.lead_time
	var lead:=.77 if act.hint in ["terremoto","trem","engavetamento"] else (.5 if act.hint=="vao" else .65)
	var special_event:bool=act.hint in act.mix.STREET
	if special_event:lead=act.mix.NOW[act.hint]
	var now:bool=before<=lead and before>=.0 and act.hint!="multidao"
	var col:Color=MINT if act.hint=="multidao" or now else HONEY
	var title:String=act.WARN.get(act.hint,"")
	if special_event:
		title=act.mix.TITLE[act.hint]+"  •  "+act.mix.ACTION[act.hint]
		if not now:col=Color("ffae74")
	elif now:title="SEGURE O PULO!" if act.hint in ["salto","asfalto","sedan","coletivo","contramao","trem","terremoto","enchente","vao","engavetamento"] else "PULE AGORA!"
	var w:=clampf(120.+title.length()*14.5,340.,652.)
	var box:=Rect2(center-Vector2(w*.5,31),Vector2(w,65))
	g.panel(box,Color("171323f0"),col,10,2,false)
	g.home_menu.label(g,title,center+Vector2(0,7),24,col,true,w-51.,true,2)
	g.progress_bar(Rect2(box.position+Vector2(20,48),Vector2(w-40.,5.)),clampf(1.-before/1.78,0.,1.),col)
	return true


func gate(g,a,c:Node2D,s,e:Dictionary,dx:float,t:float) -> void:
	var low:=smoothstep(638.,231.,dx)*(1.-smoothstep(47.,371.,s.tail_x()-e.x))
	var p:=Vector2(e.x,e.y-176.*(1.-low))
	var col:=RED if low>.68 else HONEY
	for sign_x in [-1.,1.]:
		var hanger:=p+Vector2(sign_x*72.,-95.)
		c.draw_line(hanger,Vector2(hanger.x,-70),INK,6)
		for j in range(0,ceili(hanger.y)+78,14):
			var loop:=hanger-Vector2(0,j)
			c.draw_rect(Rect2(loop-Vector2(3,6),Vector2(6,11)),Color("aa8558"),false,1.7,true)
		flare(a,c,p+Vector2(sign_x*99.,-81.),col,t)
	metal(a,c,3,p,224.)
	for sign_x in [-1.,1.]:
		flare(a,c,p+Vector2(sign_x*99.,-81.),col,t,.72)
	if low>.93:
		for i in 5:
			var f:=fposmod(t*1.86+i*.233,1.)
			c.draw_line(p+Vector2(-88+i*44,8.+f*f*68.),p+Vector2(-88+i*44,12.+f*f*68.),Color("c2fffa",.63*(1.-f)),2.)

func maelstrom(a,c:Node2D,p:Vector2,t:float,fx) -> void:
	var mid:=p+Vector2(0,8.+sin(t*7)*4.)
	var w:=377.+sin(t*6.1)*19.
	fx.ripple(c,mid,w*1.18,t,.92)
	a.glow(c,mid,w*.93,116.,Color("00111f"),1.)
	var src:Rect2=ESPUMAS[6+posmod(floori(t*12.),6)]
	c.draw_texture_rect_region(a.tex.espumas,Rect2(mid-Vector2(w*.5,77.),Vector2(w,139.)),src)
	# As bolhas convergem para o centro da corrente.
	for i in 31:
		var u:=fposmod(i*.472+t*(.64+.047*(i%4)),1.)
		var angle:=t*5.8+u*u*4.+i*2.44
		var radius:=(.54-.49*u)*w
		var spot:=mid+Vector2(radius*cos(angle),radius*.31*sin(angle)+u*12.)
		var tangent:=Vector2(-sin(angle),cos(angle)*.31)
		var opacity:=sin(PI*u)
		c.draw_line(spot,spot+tangent*(5.+(i%4)*4.),Color("a5ffff",.84*opacity),1.6+i%3,true)
		if i%5==1:fx.droplet(c,spot-Vector2(0,33.*(1.-u)),5.,angle,opacity)
	for i in 10:
		var f:=fposmod(t*1.41+i*.27,1.)
		var pt:=mid+Vector2(cos(i+t*3.)*83.*f,-72.+f*74.)
		c.draw_circle(pt,2.+i%4,Color("a0fffa",sin(PI*f)*.76),false,1.35,true)

func crocodile(a,c:Node2D,p:Vector2,t:float,dx:float,fx) -> void:
	var attack:=smoothstep(562.,168.,dx)*(1.-smoothstep(52.,292.,-dx))
	var k:=0 if dx>544. or dx< -270. else (1 if dx>306. else (2 if dx> -28. else 3))
	var w:=249.+attack*34.
	var muzzle:=p+Vector2(16.-attack*24.,17.-14.*attack+sin(t*6.7)*3.)
	fx.ripple(c,p,331.,t,1.)
	if attack>.0:
		a.glow(c,p-Vector2(0,79.),297.,236.,Color("fa4121"),.34*attack)
		fx.crown(c,fx.Cel.IMPACT_PEAK,p,347.,134.,attack*.82,Color("70e8e0"))
	tile(c,a.tex.disparada,DISPARADA[k+8],muzzle,w,-.033*sin(attack*PI))
	var eye:Vector2=[Vector2(9,-59),Vector2(14,-85),Vector2(37,-162),Vector2(45,-103)][k]
	a.glow(c,muzzle+eye,49.,35.,Color("ff561a"),.43+.15*sin(18.*t))
	fx.contact(c,p+Vector2(0,7),314.,t,.82)
	for i in 21:
		var u:=fposmod(t*1.89+.153*i,1.)
		var dir:=1. if i%2 else -1.
		var q:=p+Vector2(dir*(66.+(53.+i*3.)*u),-sin(PI*u)*(66.+i*6.))
		fx.droplet(c,q,4.+i%6,u*3.,attack*(1.-u))
	if k==3:
		var snap:=clampf((-dx-28.)/165.,0.,1.)
		fx.crown(c,fx.Cel.IMPACT_PEAK,p-Vector2(72.,0),240.,120.,sin(snap*PI),Color("e9fff5"))

func water(g,s,e:Dictionary,pt:Vector2,fx) -> void:
	var a=g.scenery.avenue
	var c:Node2D=g.paint_target
	var dx:float=e.x-(s.boats.front().x if not s.boats.is_empty() else s.LEAD)
	var t:float=s.age
	if e.get("surprise",false):
		g.runner.pursuit.extra.mix.marine_art(a,c,s,e,pt,dx,fx)
		return
	match e.kind:
		"jacare":crocodile(a,c,pt,t,dx,fx)
		"redemoinho":maelstrom(a,c,pt,t,fx)
		"gate":gate(g,a,c,s,e,dx,t)
		"boia_vigia":
			var center:Vector2=s.ring_pos(e,pt)
			if e.age>=s.RING_AIR:
				fx.ripple(c,pt,180.,t,1.)
				fx.contact(c,pt,156.,t,.8)
			a.glow(c,center,159.,152.,RED,.36+.1*sin(t*19.))
			tile(c,a.tex.carga28,CARGA28[5],center+Vector2(0,55.),111.,e.age*(7. if e.age<s.RING_AIR else -6.)+(.0 if e.age<s.RING_AIR else 13.*s.RING_AIR))
		"marola_vigia":
			var grow:=smoothstep(.15,s.CRASH_AT,e.age)
			var toe:=pt+Vector2(-73.*(1.-grow),13.)
			if grow>.01:
				roller(a,c,toe-Vector2(0,7.),t,76.+237.*grow,true)
				fx.contact(c,toe,311.*grow,t,.92)
		"galeria":
			if not e.passed:
				a.glow(c,pt+Vector2(171.,-31.),111.,78.,MINT,.42+.13*sin(t*9.))

# O leito acompanha a mesma curva da física. O movimento da textura é
# independente do deslocamento da câmera e as costuras ficam na borda do atlas.
func channel_point(s,origin:float,along:float) -> Vector2:
	var x:=origin+along
	var h:=186.*smoothstep(-80.,235.,along)*(1.-smoothstep(1310.,1810.,along))
	return Vector2(x,s.water_y(x)+17.-h)

func channel(a,c:Node2D,s,origin:float,t:float,opacity:float) -> void:
	var src:Rect2=CARGA28[3]
	var dim:Vector2=a.tex.carga28.get_size()
	var idx:float=-84.
	var clock:=fposmod(t*159.,309.)
	var tint:=PackedColorArray([Color(1.,1.,1.,opacity)])
	while idx<1808.:
		var k:=fposmod(idx+clock,309.)
		if k>308.999:k=0.
		var step:=minf(15.5,309.-k)
		var p:=channel_point(s,origin,idx)
		var q:=channel_point(s,origin,idx+step)
		var u0:float=(src.position.x+k*src.size.x/309.)/dim.x
		var u1:float=(src.position.x+(k+step)*src.size.x/309.)/dim.x
		var v0:=src.position.y/dim.y
		var v1:=src.end.y/dim.y
		var top:=Vector2(0,-14.)
		var bottom:=Vector2(0,46.)
		var points:=PackedVector2Array([p+top,q+top,q+bottom,p+bottom])
		var uv:=PackedVector2Array([Vector2(u0,v0),Vector2(u1,v0),Vector2(u1,v1),Vector2(u0,v1)])
		c.draw_polygon(points,tint,uv,a.tex.carga28)
		idx+=step

func gallery(g,s) -> void:
	var origin:float=s.LEAD+s.gallery_start-s.scroll
	var incoming:=false
	if s.gallery_start<0.:
		for e in s.objects:
			if e.kind=="galeria":
				origin=e.x
				incoming=true
				break
		if not incoming:return
	var view:Rect2=g.scenery.view_rect()
	if origin+1936.<view.position.x or origin>view.end.x+360.:return
	var c:Node2D=g.paint_target
	var a=g.scenery.avenue
	var t:float=s.age
	var fx=s.visual.water_fx
	var width:=570.
	# Galeria da Estação. A saída e a entrada encontram a superfície do canal.
	for j in 2:
		var foot:=Vector2(origin+476.+j*557.,s.WATER+28.)
		tile(c,a.tex.carga28,CARGA28[2],foot,width,0.,Color("bbd6e3"))
		fx.contact(c,foot-Vector2(0,8),width,t,.57)
		for i in 3:
			var lamp:=foot+Vector2(-194.+i*179.,-149.)
			flare(a,c,lamp,HONEY,t+.33*i,.8)
	for side in [-1.,1.]:
		var start:bool=side<0.
		var cx:=origin+(74. if start else 1550.)
		var w:=407. if start else 525.
		c.draw_set_transform(Vector2(cx,s.WATER+28.),0.,Vector2(-side,1.))
		c.draw_texture_rect_region(a.tex.carga28,Rect2(-w*.5,-184.,w,184.),CARGA28[4],Color("b4cad4"))
		c.draw_set_transform(Vector2.ZERO)
		fx.contact(c,Vector2(cx,s.WATER+22.),w,t,.7)
	channel(a,c,s,origin,t,1.)
	for j in 32:
		var along:=fposmod(j*127.81-t*260.,1885.)-79.
		var spot:=channel_point(s,origin,along)
		var u:=fposmod(t*1.75+j*.77,1.)
		fx.droplet(c,spot-Vector2(0,6.+sin(PI*u)*(11.+j%8)),3.+j%4,u,1.-u)
	for x in [origin-60.,origin+1798.]:
		fx.crown(c,fx.Cel.IMPACT_PEAK,Vector2(x,s.water_y(x)+23.),262.,69.+sin(t*9.)*12.,.85,Color("a1ebd7"))

