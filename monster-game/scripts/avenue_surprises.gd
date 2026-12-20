extends RefCounted
## Duas duplas ordenadas e independentes. O sorteio não altera a sequência
## do Vigia, os civis, a recompensa nem a posição dos túneis.
const STREET:=["matilha","revoada","cortejo"]
const CANAL:=["polvo","medusas","piranhas"]
const TITLE:={"matilha":"MATILHA A VAPOR","revoada":"REVOADA","cortejo":"CORTEJO FÚNEBRE",
	"polvo":"TENTÁCULOS","medusas":"ÁGUAS-VIVAS","piranhas":"PIRANHAS"}
const ACTION:={"matilha":"PULE!","revoada":"TOQUE CURTO!","cortejo":"SEGURE O PULO!",
	"polvo":"SALTO ALTO!","medusas":"ABAIXE!","piranhas":"PULE!"}
const NOW:={"matilha":.70,"revoada":.48,"cortejo":.79,"polvo":.69,"medusas":.78,"piranhas":.67}
const COUNT:=36
var number:=0
var road:Array[String]=[]
var water:Array[String]=[]
var losses:=0
var completed:Array[String]=[]

static func pair(pool:Array,index:int) -> Array[String]:
	var first:=floori(index/2.)
	var second:=(first+1+index%2)%3
	return [pool[first],pool[second]]

func deal(forced:int=0) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.randomize()
	number=forced if forced>=1 and forced<=COUNT else rng.randi_range(1,COUNT)
	road=pair(STREET,(number-1)%6)
	water=pair(CANAL,floori((number-1)/6.))
	completed.clear()
	losses=0

func encounters() -> Array:
	# Separar duas ordens de abaixar. O resgate continua junto à primeira grade.
	var seq:=["rubble","gate",water[0],"jacare","boia_vigia","pipe",water[1],"redemoinho",
		"galeria","marola_vigia","collapse","fugitive"]
	for i in [2,6]:
		if seq[i]=="medusas":
			seq[i]=seq[i+1]
			seq[i+1]="medusas"
	return seq

func interval(kind:String,difficulty:int,duration:float) -> float:
	# A folga da galeria é necessária para a última moto descer do canal.
	if kind=="galeria": return 4.98
	if kind in ["jacare","medusas","polvo","piranhas"]:return 2.08
	var beat:float=[1.91,1.87,1.83][difficulty]
	return minf(beat,maxf(1.81,(duration-15.96)/6.))

func place(route,r,position:float,section:int) -> void:
	var kind:=road[section]
	var widths:=[294.,115.,184.]
	var heights:=[103.,48.,167.]
	var id:=STREET.find(kind)
	var cue:Dictionary=route.add(r,kind,position,widths[id],heights[id])
	cue.surprise=true
	cue.run_speed=float([174.,122.,88.][id])+24.*float(r.pursuit.difficulty-1)

func approach(r,p,e:Dictionary,dx:float) -> void:
	if dx<1060. and e.vx==0.:
		e.vx=-float(e.run_speed)
		p.emit(r,"freio" if e.beat=="cortejo" else "soltou")
	if e.beat=="cortejo" and dx<528. and not e.has("open"):
		e.open=r.elapsed
		p.emit(r,"quique")

func cross(r,p,e:Dictionary,front:int,dx:float) -> void:
	var key:String=e.beat
	var span:float=e.width*.45
	if dx>span:return
	var lift:float=r.FLOOR-r.members[front].y
	var low:float=e.high
	if key=="cortejo":low-=48.*smoothstep(37.,span,absf(dx))
	if key=="matilha":low-=19.*smoothstep(86.,span,absf(dx))
	# Uma janela real entre o morcego rasteiro e a fileira de cima.
	var high:bool=key=="revoada" and lift>154.
	if dx>=-span and (lift<low or high):
		e.done=true
		e.bumped=true
		completed.append(key)
		var before:int=r.losses
		if not r.boost_protected(): r.damage(front,key)
		if r.losses>before:
			losses+=1
			p.stumble_on(r)
			p.note("PULO ALTO DEMAIS!" if high else TITLE[key]+"  •  −1",Color("ff967c"),.82)
		else:p.note("BLOQUEADO!",Color("86ffdc"),.65)
	elif dx< -span:
		e.done=true
		completed.append(key)
		if r.clean_air:p.cleared_id=int(e.id)

static func water_limit(kind:String,dist:float) -> float:
	match kind:
		"polvo":return lerpf(213.,84.,smoothstep(30.,145.,dist))
		"piranhas":return lerpf(138.,73.,smoothstep(67.,164.,dist))
	return 0.

# Recortes da folha transparente plantao.webp. As duas poses de cada inimigo
# usam a mesma âncora, mesmo quando cabeça e patas mudam de lugar.
const CELLS:=[
	Rect2(10,74,371,244),Rect2(385,85,310,250),Rect2(727,36,345,275),Rect2(1092,86,338,258),
	Rect2(11,477,351,211),Rect2(378,370,332,316),Rect2(726,448,331,253),Rect2(1143,358,230,344),
	Rect2(0,734,359,327),Rect2(364,768,348,273),Rect2(719,739,352,307),Rect2(1085,743,352,303)]
const COLD:=Color("62efef")
const PINK:=Color("ff67cc")
const AMBER:=Color("ffaf52")
func sprite(a,c:Node2D,n:int,at:Vector2,w:float,angle:=0.,foot:=false,tint:=Color.WHITE,show:=1.) -> void:
	var src:Rect2=CELLS[n]
	var height:=w/src.size.aspect()
	if show<=.005:return
	if show<1.:
		src.size.y*=show
		height*=show
	var pivot:=Vector2(-w*.5,-height*(1. if foot else .5))
	c.draw_set_transform(at,angle)
	c.draw_texture_rect_region(a.tex.plantao,Rect2(pivot,Vector2(w,height)),src,tint)
	c.draw_set_transform(Vector2.ZERO)


func street_art(a,c:Node2D,e:Dictionary,pt:Vector2,eta:float,t:float) -> void:
	match e.beat:
		"matilha":
			for i in [1,0]:
				var run:=fposmod(t*(3.75+float(e.run_speed)/410.)+.43*i,1.)
				var lift:=maxf(0.,sin(PI*run*1.38))*16.
				var foot:=pt+Vector2(-70.+143.*i,-2.-6.*i)
				var wide:=run<.59
				var body:=foot-Vector2(0.,lift)
				a.shadow(c,foot,167.-lift*2.)
				a.glow(c,body-Vector2(47.,60.),102.,76.,AMBER,.21)
				sprite(a,c,0 if wide else 1,body,174. if wide else 141.,.072*sin(TAU*run),true,
					Color("c9bec5") if i==1 else Color.WHITE)
				a.glow(c,body-Vector2(45.,66.+(4. if not wide else 0.)),32.,32.,AMBER,.77)
				a.smoke(c,body+Vector2(74.,-35.),38.,t+.11*i,Color("ecc692"),.6)
				if not wide:a.incidents.sparks(a,c,foot+Vector2(38,-1),t,6)
		"revoada":
			# A separação vertical sinaliza o espaço de um salto curto.
			for i in 4:
				var u:=t*8.8+i*.34
				var pos:=pt+Vector2((i-1.4)*82.,-308.-sin(i*3.7+t*7.)*11.-absf(i-1.5)*18.)
				a.glow(c,pos,134.,100.,PINK,.31)
				sprite(a,c,2+posmod(int(u),2),pos,115. if i in [1,2] else 97.,.13*sin(u))
			var bat:=pt+Vector2(0.,-34.+sin(t*13.)*4.)
			a.shadow(c,pt,124.)
			a.glow(c,bat,124.,94.,PINK,.52)
			sprite(a,c,2+posmod(int(t*11.4),2),bat,86.,-.11*cos(t*12.))
			for i in 12:
				var f:=fposmod(float(i)*.153+t*1.3,1.)
				var pos:=bat+Vector2(48.+f*117.,sin(t*13.+i)*14.-f*19.)
				c.draw_circle(pos,1.+i%3,Color(PINK,(1.-f)*.81))
		"cortejo":
			var open:=e.has("open")
			var age:float=maxf(0.,t-float(e.get("open",t)))
			var kick:=sin(PI*minf(1.,age/.28))
			var chassis:=pt-Vector2(0.,1.+absf(sin(t*19.))*2.6+kick*15.)
			var tilt:=.018*sin(t*19.)+.115*kick
			a.shadow(c,pt,243.)
			a.glow(c,chassis-Vector2(6.,113.),237.,193.,COLD,.11+kick*.55)
			sprite(a,c,5 if open else 4,chassis,195. if open else 204.,tilt,true)
			for side in [-1,1]:
				var wheel:=chassis+Vector2((47. if open else 52.)*side,-21.).rotated(tilt)
				for i in 4:
					var v:=Vector2.from_angle(-34.*t+i*PI*.5)
					c.draw_line(wheel+v*5.,wheel+v*12.,Color("e7a446"),2.5,true)
				c.draw_circle(wheel,3.7,Color("ffdf81"))
			if open:
				for i in 8:
					var u:=fposmod(t*.93+.234*i,1.)
					var dot:=chassis+Vector2(24.+i*7.+u*82.,-70.-110.*u-24.*sin(i+t*5.))
					c.draw_circle(dot,3.-u*1.7,Color(COLD,1.-u))
			a.incidents.sparks(a,c,pt+Vector2(73.,-3.),t,9)

func marine_art(a,c:Node2D,s,e:Dictionary,pt:Vector2,dx:float,fx) -> void:
	var t:float=s.age
	var born:=smoothstep(755.,240.,dx)
	var gone:=smoothstep(0.,274.,s.tail_x()-e.x)
	var gain:=born*(1.-gone)
	match e.kind:
		"polvo":
			fx.ripple(c,pt,288.,t,.9)
			var flash:=sin(PI*born)
			for i in [1,0]:
				var tip:=pt+Vector2((1. if i else -1.)*(62.+6.*cos(t*5.)),5.-8.*i)
				var phase:float=t*5.+PI*i
				var height:=clampf(.07+gain*.92+.045*sin(phase),0.,1.)
				var tall:bool=i==0
				var size:=161. if tall else 169.
				a.glow(c,tip-Vector2(0,87.*height),size*1.4,213.*height,PINK,.38*gain)
				sprite(a,c,7 if tall else 6,tip,size,sin(phase)*.11-.045*flash,true,
					Color.WHITE if tall else Color("d2c4e4"),height)
				fx.contact(c,tip,183.,t+i,.89)
			fx.crown(c,fx.Cel.IMPACT_PEAK,pt,343.,147.,flash*.92,Color("c4ffff"))
			for i in 16:
				var u:=fposmod(1.74*t+i*.19,1.)
				var offset:=Vector2((1. if i%2 else -1.)*(49.+u*137.),-sin(PI*u)*(44.+i*5.))
				fx.droplet(c,pt+offset,4.+i%6,u*2.3,gain*(1.-u))
		"medusas":
			var bottom:=pt-Vector2(0.,99.+(1.-gain)*143.)
			for i in [1,0]:
				var alpha:=sin(t*5.3+i*2.)
				var base:=bottom+Vector2(-49.+103.*i,-24.*i+alpha*7.)
				var size:float=159.-i*19.
				a.glow(c,base-Vector2(0.,66.),size*1.67,228.,PINK,.46+.12*alpha)
				sprite(a,c,8 if alpha>0. else 9,base,size,.05*alpha,true,Color.WHITE if i==0 else Color("d7c8f5"))
				fx.falling_drops(c,base-Vector2(7.,14.),maxf(23.,pt.y-base.y+12.),t+i,4,.74)
				fx.ripple(c,Vector2(base.x,pt.y),137.,t,.86)
			a.glow(c,pt,247.,46.,PINK,.33*gain)
			if gain>.78:a.incidents.arc(c,bottom-Vector2(92.,11.),bottom+Vector2(101.,-13.),t,7.,.68)
		"piranhas":
			fx.ripple(c,pt,357.,t,.86)
			for i in [2,1,0]:
				var u:=fposmod(t*1.53+i*.29,1.)
				var jump:=sin(PI*u)
				var base:=pt+Vector2((i-1)*91.+34.*(1.-2.*u),2.-float(i%2)*7.)
				var y:=jump*(67.+(1.-absf(i-1))*20.)*gain
				var bite:=u>.16 and u<.72
				var size:=111. if i==1 else 95.
				var anchor:=base-Vector2(0,y)
				a.glow(c,anchor-Vector2(0,14.),size*1.48,112.,AMBER,.24)
				sprite(a,c,11 if bite else 10,anchor,size,cos(PI*u)*.55,true,Color.WHITE,
					minf(1.,.19+gain*(.55+jump)))
				fx.contact(c,base,135.,t+.25*i,.77)
				fx.crown(c,fx.Cel.IMPACT_START,base,123.,64.,gain*(1.-jump)*.88,Color("a9fff9"))

