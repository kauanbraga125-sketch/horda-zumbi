extends RefCounted
## Acontecimentos no plano da galeria. Nada aqui altera a colisão do percurso.
## Os apoios estão marcados na textura v136 da parede, desenhada a 1330 × 760.
const STRIDE := 1190.
const FIRST := 7. * STRIDE
const BANK := 760.*.708
const LEDGE := 760.*.588
const LIT := Color("d1cede")
const DARK := Color("9da1b9")
const FOAM := Color("b7ebdd")
const FIGURES := [
	Rect2(20,74,322,266), Rect2(382,74,322,266), Rect2(730,74,350,266), Rect2(1106,74,325,266),
	Rect2(98,531,177,116), Rect2(370,468,346,202), Rect2(745,434,334,256), Rect2(1120,397,289,291),
	Rect2(45,728,274,329), Rect2(407,728,274,329), Rect2(769,728,274,329), Rect2(1131,728,274,329)
]
const PROPS := [
	Rect2(51,26,270,305), Rect2(394,34,298,292), Rect2(739,76,321,248), Rect2(1092,35,348,254),
	Rect2(34,422,279,274), Rect2(388,375,262,321), Rect2(742,366,303,334), Rect2(1098,386,327,314),
	Rect2(61,739,240,314), Rect2(375,751,336,301), Rect2(784,756,229,287), Rect2(1092,748,346,309)
]
# Posiciona pela base de cada quadro. As poses mudam de altura sem escorregar.
func pose(c:Node2D,tex:Texture2D,src:Rect2,p:Vector2,k:float,angle:=0.,tint:=LIT,hinge:=.5) -> void:
	var extent := src.size*k
	c.draw_set_transform(p,angle)
	c.draw_texture_rect_region(tex,Rect2(Vector2(-extent.x*hinge,-extent.y),extent),src,tint)
	c.draw_set_transform(Vector2.ZERO)

func anchor(a,c:Node2D,p:Vector2,t:float) -> void:
	# Os dois bocais têm centro em (543,936) na folha.
	var k:=.164
	var src:Rect2=PROPS[9]
	var dst:=Rect2(p-Vector2(168,185)*k,src.size*k)
	a.glow(c,p,72,58,Color("090713"),.97)
	c.draw_texture_rect_region(a.tex.galeria,dst,src,Color("b9b7b9"))
	var pulse:=.27+.16*cos(5*t)
	a.glow(c,p,43,41,Color("ff4021"),pulse)

func paint(a,g,s,view:Rect2,travel:float,wall:float) -> void:
	# Só o fundo se repete. Cada ação ocupa um endereço único, inclusive
	# durante a queda e a subida. A câmera só decide o que precisa ser desenhado.
	var c:Node2D=g.paint_target
	var x:=FIRST-travel
	var ground:=wall+LEDGE
	var level:=wall+BANK
	var t:=float(s.ride_age)
	if s.phase=="entry": t=s.phase_age-s.ENTRY_SECONDS
	if s.phase=="exit": t+=float(s.phase_age)
	var visible:=view.grow(210.)
	var fx=s.visual.water_fx
	if t<12.: paper_boat(a,c,fx,x,level,t)
	var egg:=Vector2(x+STRIDE+405,ground)
	if visible.has_point(egg): hatch(a,c,egg,t)
	var outlet:=Vector2(x+STRIDE+1028,level)
	if visible.has_point(outlet): balloon(a,c,fx,outlet,t)
	var frog:=Vector2(x+STRIDE*2+438,ground)
	if visible.grow(265).has_point(frog): dodge(a,c,fx,frog,level,t)
	var pot:=Vector2(x+STRIDE*2+1045,ground)
	if visible.has_point(pot): sprout(a,c,pot,t)
	var grate:=Vector2(x+STRIDE*3+365,ground)
	if visible.has_point(grate): midnight_snack(a,c,grate,t)
	if t>18.: runaway(a,g,c,x,ground,t,view)

# A linha de água cobre o casco e o reflexo se desfaz em pequenas faixas.
func skim(c:Node2D,tex:Texture2D,src:Rect2,p:Vector2,w:float,shown:float,t:float,angle:float,tint:Color) -> void:
	var size:=Vector2(w,w/src.size.aspect())
	var h:=clampf(shown,0.,size.y)
	if h<.5: return
	var clip:=Rect2(src.position,Vector2(src.size.x,src.size.y*h/size.y))
	c.draw_set_transform(p,angle)
	c.draw_texture_rect_region(tex,Rect2(-w*.5,-h,w,h),clip,tint)
	c.draw_set_transform(Vector2.ZERO)
	for i in 6:
		var f:=float(i)/6
		var sample_y:=clip.end.y-clip.size.y*(f*.83+.14)
		var s:=Rect2(clip.position.x,sample_y,clip.size.x,maxf(1,clip.size.y*.10))
		var strip:=Rect2(p.x-w*.5+4.*sin(i*3.7+t*8.),p.y+3+i*4,w,3.)
		c.draw_texture_rect_region(tex,strip,s,Color("589098",.32*(1-f)))

func spray(c:Node2D,fx,p:Vector2,u:float,w:float) -> void:
	if u<0. or u>=1.:return
	var frame:int=fx.Cel.IMPACT_START if u<.2 else (fx.Cel.IMPACT_PEAK if u<.57 else fx.Cel.IMPACT_FALL)
	fx.crown(c,frame,p,w*(.5+u),w*(.12+.26*sin(PI*u)),.95*(1-u*u),FOAM)
	for i in 17:
		var dx:float=(.28+.042*(i%7))*(1 if i%2 else -1)
		var dz:=.98+.26*(i%6)
		var drop:=p+w*Vector2((.34+u)*dx,-dz*u*(1.-u))
		fx.droplet(c,drop,4+i%6,dx*2.4+u,1.-u*u)

func paper_boat(a,c:Node2D,fx,x:float,level:float,t:float) -> void:
	# A barbatana cruza o canal. O casal se abaixa e o barco foge na marola.
	var surge:=smoothstep(3.16,4.51,t)
	var lift:=clampf((t-3.34)/.87,0,1)
	var bob:=sin(4.7*t)*2.3
	# Antes de a câmera fechar o plano da queda, o barco ainda vem de fora.
	var arrival:=160*pow(maxf(0.,.38-t),1.35)
	var p:=Vector2(x+1073+arrival+106*t-620*surge-98*maxf(0.,t-4.1),level+42+bob)
	var at:=p-Vector2(0,193*lift*(1.-lift))
	var k:=0 if t<.63 else (1 if t<1.26 else (2 if t<2.93 else 3))
	var roll:=.044*sin(t*3.5)-.13*sin(lift*TAU)
	var size:float=FIGURES[k].size.x*.465
	a.glow(c,p,196,20,Color("001217"),.88)
	fx.trail(c,p-Vector2(49,1),121,t,.84)
	skim(c,a.tex.bichos,FIGURES[k],at,size,111+sin(t*5.)*2,t,roll,Color("e6ded4"))
	fx.contact(c,p,164,t,1.)
	fx.crown(c,fx.Cel.STERN_SPRAY,p+Vector2(49,0),58,9+surge*9,.79,FOAM)
	spray(c,fx,p,(t-4.08)/.47,103.)
	if t<1.25 or t>=5.7:return
	var leap:=clampf((t-3.16)/1.26,0,1)
	var arc:=4*leap*(1.-leap)
	var jaw:=Vector2(x+2233-t*194,level+59+1.64*sin(5*t))
	var fin:=smoothstep(1.25,2.11,t)*(1.-smoothstep(3.13,3.39,t))
	a.glow(c,jaw,342,43,Color("00121b"),.88*minf(1.,fin+arc))
	if fin>0:
		skim(c,a.tex.bichos,FIGURES[4],jaw,94,49*fin,t,0,LIT)
		fx.ripple(c,jaw,124,t,fin)
		fx.contact(c,jaw,112,t,fin)
		fx.trail(c,jaw+Vector2(105,0),176,t,fin)
	if arc>0:
		var frame:=5 if arc<.28 else (6 if arc<.73 else 7)
		var reach:=arc*191.
		var centre:=jaw+Vector2((.5-leap)*18,0)
		skim(c,a.tex.bichos,FIGURES[frame],centre,243,reach,t,0.,Color("d3e2ef"))
		fx.contact(c,jaw,262,t,.9)
	spray(c,fx,jaw,(t-3.13)/.64,198.)
	spray(c,fx,jaw,(t-4.19)/.71,249.)
	if t>4.19:fx.ripple(c,jaw,279,t,1.-smoothstep(4.3,5.7,t))

func hatch(a,c:Node2D,p:Vector2,t:float) -> void:
	# O ninho ocupa o degrau de pedra ao lado da primeira grade.
	var v:=t-5.68
	var egg:=p+Vector2(-4,2)
	var warm:=smoothstep(-1.18,-.22,v)*(1.-smoothstep(.44,1.1,v))
	var angle:=.065*sin(18*v)*warm+.023*sin(t*5.)*smoothstep(.4,1.2,v)
	var frame:=8 if v<0 else (9 if v<.61 else (10 if v<1.02 or v>1.96 else 11))
	a.glow(c,p,131,24,Color("050610"),.95)
	a.glow(c,p-Vector2(0,47),147,176,Color("ca7429"),.11+.22*warm)
	for i in 7:
		var root:=p+Vector2(-47+16*i,0)
		c.draw_line(root,root+Vector2(-18+6*i,-8-i%3*7),Color("635232"),3.,true)
	pose(c,a.tex.bichos,FIGURES[frame],egg,.377,angle,Color("d9cebf"))
	for i in 5:
		var u:=clampf((v-i*.04)/.75,0,1)
		var flake:=p+Vector2((1 if i%2 else -1)*(19+i*3+33*u),-57*(1-u)-u*(1-u)*(264+i*21))
		if u>0 and u<1.:
			c.draw_set_transform(flake,u*8+i)
			c.draw_colored_polygon(PackedVector2Array([Vector2(-5,-3),Vector2(1,5),Vector2(6,-5)]),Color("d19783"))
			c.draw_set_transform(Vector2.ZERO)
	for i in 9:
		var moss:=p+Vector2(-44+i*11,-1.0)
		c.draw_line(moss,moss+Vector2(i-4,-4-i%4*2),Color("414d29"),3,true)
		c.draw_line(moss,moss+Vector2(5-i,-3-i%3*2),Color("8d8448"),1.5,true)

func balloon(a,c:Node2D,fx,p:Vector2,t:float) -> void:
	# Os olhos ficam dentro do bueiro. O fio escorrega e o balão sobe.
	var v:=t-9.86
	var eyes:=smoothstep(-2.6,-1.9,v)*(1.-smoothstep(.15,.63,v))
	var blink:=1.-.92*exp(-pow((v+.86)*13.,2))
	var at:=p-Vector2(1,25)
	a.glow(c,at,105,85,Color("13091e"),.82*eyes)
	for side in [-1.,1.]:
		var pupil:=at+Vector2(side*14,sin(v*2.)*1.6)
		a.glow(c,pupil,32,25,Color("ff3415"),.64*eyes*blink)
		c.draw_set_transform(pupil,-.28*side,Vector2(1,.58*blink))
		c.draw_circle(Vector2.ZERO,7.,Color("ff9932",eyes),true,-1,true)
		c.draw_circle(Vector2(-1,-1),3.,Color("fff78d",eyes),true,-1,true)
	c.draw_set_transform(Vector2.ZERO)
	if v>2.65:return
	var release:=maxf(v,0.)
	var climb:=release*108+release*release*103
	var start:=p+Vector2(31,-8-climb)
	var end:=p+Vector2(45+14.*sin(t*2.2)+release*18.,-118+6.*cos(t*3.2)-climb)
	var path:=PackedVector2Array()
	for i in 19:
		var u:=i/18.
		path.append(start.lerp(end,u)+Vector2(6*sin(u*PI)*sin(t*3.+u*6.),0))
	c.draw_polyline(path,Color("1a121e"),2.4,true)
	c.draw_polyline(path,Color("dbbd98"),.94,true)
	a.glow(c,end-Vector2(0,39),93,119,Color("be1d32"),.28)
	pose(c,a.tex.galeria,PROPS[10],end,.269,.085*sin(2.2*t),Color("fcdeeb"))
	fx.ripple(c,p+Vector2(0,7),85,t,eyes)

func dodge(a,c:Node2D,fx,p:Vector2,level:float,t:float) -> void:
	# Um vazamento projeta três gotas. O sapo se abaixa, salta e mergulha.
	var v:=t-13.25
	var launch:=clampf((v-2.0)/.98,0,1)
	var drift:=p+Vector2(322,level+17-p.y)
	var metal:=p+Vector2(331,-90)
	var tail:=p+Vector2(6,2)
	var at:=tail.lerp(drift,launch)-Vector2(0,280*launch*(1.-launch))
	var frame:=0 if v<.35 else (1 if v<.58 else (2 if v<1.68 else (1 if v<2. else 3)))
	var landing:=1.-smoothstep(.86,1.,launch)
	var tint:=Color("f5ffed",landing)
	if v<2.98:
		a.glow(c,tail,139,19,Color("080615"),.93*(1.-launch))
		a.glow(c,at-Vector2(0,54),155,160,Color("5fc846"),(.1+.07*sin(t*4))*landing)
		pose(c,a.tex.galeria,PROPS[frame],at,.408,.06*sin(v*4.) if frame<2 else (0. if frame==2 else .97*launch-.25),tint,.60 if frame==2 else .5)
	for j in 3:
		var u:float=(v-j*.19)/1.28
		if u<=0 or u>=1.:continue
		var pos:=metal+Vector2(-479*u,-41*u+48*u*u)
		var alpha:=smoothstep(.0,.045,u)*(1.-smoothstep(.89,1.,u))
		for k in 4:
			fx.droplet(c,pos+Vector2(k*7.,k*.32),14-k*2,-1.56,alpha*(1.-k*.23))
		a.glow(c,pos,48,31,Color("87fbbc"),.63*alpha)
		c.draw_circle(pos,4.2,Color("ceffeb",alpha),true,-1,true)
	if v>2.77:
		spray(c,fx,drift,(v-2.77)/.64,147)
		fx.ripple(c,drift,151,t,1.-smoothstep(3.,4.4,v))

func sprout(a,c:Node2D,p:Vector2,t:float) -> void:
	var v:=t-16.
	var opening:=smoothstep(.0,.76,v)*(1.-smoothstep(2.52,3.35,v))
	var top:=p+Vector2(-9,-51)
	var pipe:Rect2=PROPS[8]
	var k:=.215
	var lip:=p-Vector2(pipe.size.x*.5*k,pipe.size.y*k)
	a.glow(c,p,97,22,Color("041019"),.94)
	c.draw_texture_rect_region(a.tex.galeria,Rect2(lip,pipe.size*k),pipe,DARK)
	if opening<=0:return
	var frame:=4 if v<.81 else (5 if v<1.27 else (6 if v<1.74 else 7))
	var src:Rect2=PROPS[frame]
	var size:=src.size*.34
	var visible:=size.y*opening
	var root:float=[.50,.50,.43,.37][frame-4]
	var start:=top+Vector2(4*sin(v*4.),0)
	c.draw_texture_rect_region(a.tex.galeria,Rect2(start-Vector2(root*size.x,visible-3.),Vector2(size.x,visible)),
		Rect2(src.position,Vector2(src.size.x,src.size.y*opening)),LIT)
	c.draw_texture_rect_region(a.tex.galeria,Rect2(lip+Vector2(0,52*k),Vector2(pipe.size.x,pipe.size.y-52)*k),
		Rect2(pipe.position+Vector2(0,52),Vector2(pipe.size.x,pipe.size.y-52)),DARK)
	if v>=.74 and v<1.74:
		# A mesma bota que fica presa nos dentes cai do alto da galeria.
		var f:=v-.74
		var catch_at:=start+Vector2(46,-44)
		var shoe:=catch_at+Vector2(106*(1.-f),-433*(1.-f*f))
		var cut:=PackedVector2Array([Vector2(39,58),Vector2(59,49),Vector2(95,60),Vector2(110,35),Vector2(131,30),Vector2(161,47),Vector2(156,78),Vector2(109,130),Vector2(87,127),Vector2(59,101),Vector2(38,93)])
		var uv:=PackedVector2Array()
		for i in cut.size():
			uv.append((Vector2(1256,448)+cut[i])/a.tex.galeria.get_size())
			cut[i]=(cut[i]-Vector2(97,78))*.34
		c.draw_set_transform(shoe,(f-1.)*4.7)
		c.draw_polygon(cut,PackedColorArray([LIT]),uv,a.tex.galeria)
		c.draw_set_transform(Vector2.ZERO)
	if v>1.74:spray_slime(c,start+Vector2(46,-61),v-1.74)

func spray_slime(c:Node2D,p:Vector2,t:float) -> void:
	for i in 8:
		var u:=t*1.55-i*.02
		if u<=0 or u>=1.:continue
		var q:=p+Vector2((i*13-38)*u,-82*u+138*u*u)
		c.draw_circle(q,1.7+i%3,Color("c4ef73",1.-u*u),true,-1,true)

func midnight_snack(a,c:Node2D,p:Vector2,t:float) -> void:
	# Quatro espiões no escuro. Quem deixou pizza na porta?
	var v:=t-20.92
	var pull:=smoothstep(.10,.66,v)
	var inside:=p+Vector2(-8,-34)
	var hues:=[Color("77bfff"),Color("e38aff"),Color("ff754e"),Color("ffb642")]
	var light:=smoothstep(-2.4,-1.4,v)*(1.-smoothstep(.63,1.4,v))
	a.glow(c,inside,120,86,Color("060518"),.88)
	for i in 4:
		var pos:=inside+Vector2(34*(i%2)-17,22*floori(i/2.)-13+1.5*sin(3*t+i*4))
		var focus:=light*smoothstep(-2.37+i*.29,-1.91+i*.29,v)
		var color:Color=hues[i]
		var blink:=1.-.95*exp(-pow(12*(v+.8-i*.31),2.))
		a.glow(c,pos,40,23,color,.58*focus)
		c.draw_set_transform(pos,cos(t*3+i*2)*.09,Vector2(1,.55*blink))
		for j in [-1.,1.]:
			c.draw_circle(Vector2(j*5.6,0),5.,Color(color,focus),true,-1,true)
			c.draw_circle(Vector2(j*5.6,0),3.8,Color("ffe1a4",focus),true,-1,true)
			c.draw_circle(Vector2(j*5.6+1,1),1.9,Color("160d19",focus),true,-1,true)
		c.draw_set_transform(Vector2.ZERO)
	if pull>=1.:return
	var near:=p+Vector2(41-42*pull,4-10*pull)
	a.glow(c,near,95,13,Color("080917"),.8*(1.-pull))
	var reach:=smoothstep(-.41,-.13,v)*(1.-pull)
	if reach>0.:
		var hand:=p+Vector2(-21+57*reach,-9)
		c.draw_line(p-Vector2(22,12),hand,Color("12121e"),13,true)
		c.draw_line(p-Vector2(22,12),hand,Color("47642c"),8,true)
		for j in 3: c.draw_circle(hand+Vector2(3+j*2,3-j*5),3.7,Color("a3be47"),true,-1,true)
	var col:=Color("e9c59e").lerp(Color("150e20"),pull)
	col.a=1.-pull
	pose(c,a.tex.galeria,PROPS[11],near,.225*(1.-.58*pull),-.13*sin(pull*PI),col)

func runaway(a,g,c:Node2D,x:float,ground:float,t:float,view:Rect2) -> void:
	# O jacaré e o corredor entram e saem pelas bordas da passarela.
	var v:=t-24.23
	var lead:=Vector2(x+5190.-v*218.,ground)
	if lead.x>view.end.x+104 or lead.x<view.position.x-520:return
	var body:=lead+Vector2(248.-21.*sin(2.5*v),0)
	var shadow:=Vector2(0,-1)
	a.glow(c,lead+shadow,79,15,Color("060413"),.8)
	var human:={"state":"normal","civil_clip":"corrida","civil_time":t*1.27,"civil_flip":true}
	g.art.civil.paint(c,human,lead,97.,Color("ded9e1"),-.09)
	var stride:=fposmod(t*1.77,1.)
	var paw:=int(stride*6.)
	var src:=Rect2((paw%2)*768,floori(paw/2.)*341+18,768,309)
	var up:=7.*maxf(0.,sin(stride*TAU-PI*.43))
	a.glow(c,body+shadow,248,24,Color("080715"),.97)
	var animal:=body+Vector2(0,8.-up)
	pose(c,a.tex.jacare,src,animal,.4,.017*sin(stride*TAU),Color("ccc7ce"))
	for i in 4:
		var u:=fposmod(3.6*t+.25*i,1.)
		var pt:=body+Vector2(50+91*u,-6-49*u*(1.-u))
		a.glow(c,pt,32,12,Color("d6c29a"),.4*(1.-u))
