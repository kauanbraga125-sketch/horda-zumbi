extends RefCounted
## Cenários, atores e sinalização do nível. Nenhuma colisão depende do desenho.
const TRUCK := preload("res://scripts/city_chase_truck.gd")
const V := Color("ff5837")
const G := Color("ffca6d")
const A := Color("7edbff")
const WHITE := Color.WHITE
const PATH := "res://assets/art/avenida/"
const CST := "historia/avenida-travada/"
const VOICES := [
	[0,1.0,3.62,"RÁDIO","Pai! Mais rápido! Eles estão fugindo!", "ff9880"],
	[0,3.72,5.15,"VIGIA","Aguenta firme, Lia!", "ffcd87"],
	[0,30.2,34.3,"ESQUELETO","Alguém explica pra ele que a gente quer ajudar?!","ecb6ff"],
	[0,34.45,36.44,"ZUMBI","Explica você!","c3ef8d"],
	[0,36.58,37.86,"ESQUELETO","EU TÔ OCUPADO CORRENDO!","ecb6ff"],
	[2,0.7,2.64,"VIGIA","Nem pensem em chegar à estação!", "ffcd87"],
	[2,2.7,4.74,"ZUMBI","Estação? Então é pra lá que o fio vai!", "c3ef8d"],
	[2,39.0,42.0,"ESQUELETO","Olha! A antena vermelha!","ecb6ff"],
]
const FACE := [Vector2(279,550),Vector2(290,550),Vector2(256,548),Vector2(254,551)]
var rooftops := preload("res://scripts/avenue_rooftops.gd").new()
var midnight := preload("res://scripts/avenue_midnight.gd").new()
var street := preload("res://scripts/avenue_street.gd").new()
var encounters := preload("res://scripts/avenue_sewer.gd").new()
var incidents := preload("res://scripts/avenue_incidents.gd").new()
var tex := {}
var mist: Texture2D
var van := TRUCK.new()
var cop: HordePoliceSprite

static func picture(id:String) -> Texture2D:
	var img := Image.new()
	if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(PATH+id+".webp")) != OK:
		push_error("Avenida • Falha na imagem "+id)
		return null
	if id in ["contos","coro","cena-passos","cena-mudanca","cena-atores","cena-vigia","cena-ponte","cena-captura","cena-maos"]:
		# Em coro, o fundo do atlas chega a 61/255. Zere o véu antes de
		# gerar os mipmaps e preserve a transição suave nos fios de cabelo.
		var fundo := 64.0 if id=="coro" else 66.0
		var opaco := 210.0 if id=="coro" else 190.0
		# A caminhada tem uma base clara semitransparente. Separe o
		# contorno da camisa e dos sapatos antes de reduzir a textura.
		if id=="cena-passos":
			fundo = 219.
			opaco = 242.
		elif id.begins_with("cena-"):
			fundo = 37.
			opaco = 226.
		var data:=img.get_data()
		var mask:=PackedByteArray()
		for i in 256:mask.append(roundi(255.*smoothstep(fundo,opaco,i)))
		if id=="cena-passos":
			# Parte do branco já está misturada ao RGB da borda. Limite
			# só a franja à tinta do desenho, preservando o interior.
			var teto := PackedByteArray()
			for a in 256: teto.append(roundi(37.+218.*smoothstep(238.,245.,a)))
			for i in range(3,data.size(),4):
				var alfa := data[i]
				data[i] = mask[alfa]
				if alfa<=219 or alfa>=245: continue
				var limite := teto[alfa]
				data[i-3] = mini(data[i-3],limite+5)
				data[i-2] = mini(data[i-2],limite-14)
				data[i-1] = mini(data[i-1],limite)
		else:
			for i in range(3,data.size(),4):data[i]=mask[data[i]]
		img.set_data(img.get_width(),img.get_height(),false,Image.FORMAT_RGBA8,data)
	if id=="cena-captura":
		# O último tranco anima o tronco sem trocar a base dos pés.
		# Monte a pose a partir das pernas do terceiro quadro do atlas.
		img.blit_rect(img,Rect2i(40,850,396,124),Vector2i(786,850))
	img.fix_alpha_edges()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func setup(scene) -> void:
	if mist!=null: return
	var art = scene.cemetery_art
	mist = art.mist_texture()
	if scene.art != null:
		scene.art.woman.singer.prepare("prata")
		scene.art.woman.singer.prepare("onix")
	for id in ["plantao","pecas-vigia","disparada","espumas","carga28","ferrovia","fauna","street","bairro","expressa","reacao","boia","bloqueio","destroco","valvula","apito","postes","onda","bichos","galeria","jacare","asfalto","contos","arrepio","plateia","fios","voos","resgate","apoios"]:
		tex[id] = picture(id)
	for id in midnight.SHEETS:
		tex[id] = picture(id)
	for id in ["onibus-antigo","seda-antigo","esteira-de-espuma","agua-dos-trilhos","fumaca-da-galeria"]:
		tex[id] = art.landscape(CST+id)
	tex.quarry = art.landscape("historia/beco-das-oficinas/explorador-e-rocha")
	tex.eclipse = art.landscape("historia/coveiro-movimento/lua-do-eclipse")
	cop = HordePoliceSprite.new()
	van.chassis = art.landscape(TRUCK.ART+"caminhonete-carroceria")
	van.wheel = art.landscape(TRUCK.ART+"caminhonete-roda")
	van.lights = art.landscape(TRUCK.ART+"farol-na-chuva")
	van.exhaust = art.landscape(TRUCK.ART+"vapor-da-arrancada")
	van.midnight_art.clock = art.landscape("historia/ultima-badalada/relogio-de-painel")

func glow(c:Node2D,p:Vector2,w:float,h:float,color:Color,a:float) -> void:
	var size := Vector2(w,h)
	c.draw_texture_rect(mist,Rect2(p-size*.5,size),false,Color(color,a))

func sprite(c:Node2D,id:String,p:Vector2,w:float,col:=WHITE) -> void:
	var size := Vector2(w,w/(tex[id] as Texture2D).get_size().aspect())
	c.draw_texture_rect(tex[id],Rect2(p-size*.5,size),false,col)

func smoke(c:Node2D,source:Vector2,h:float,clock:float,tint:Color,opacity:float) -> void:
	for i in 5:
		var u := fposmod(clock*1.22+i*.192,1.)
		var p := source+Vector2(-u*.23+.089*sin(5*u+i)*u,-u)*h
		sprite(c,"fumaca-da-galeria",p,h*(.22+.66*u),Color(tint,opacity*(1-u)))

func rain(c:Node2D,view:Rect2,time:float,flow:float,r,shift:float) -> void:
	for i in 124:
		var v := 450.0+i*37%452
		var p := view.position+Vector2(fposmod(i*173-(flow+time*v*.26),view.size.x+70),fposmod(i*89+v*time,view.size.y+32)-27)
		var covered := false
		for tunnel in r.tunnels:
			var dx:float = p.x-shift-tunnel.entry
			if dx>=0 and dx<tunnel.length: covered=true
		if covered: continue
		c.draw_line(p,p+Vector2(-.53,1)*(7+i%11),Color("bdddfa",.086+i%5*.022),1.05,true)

func paint(scene,c:Node2D,r,time:float,livre:=-1) -> void:
	setup(scene)
	var view:Rect2 = scene.view_rect()
	var d := float(r.world_px)
	var shift := float(r.ANCHOR)-d
	var freeway:bool = livre==6 or r.pursuit.sewer_landed or r.sewer.active and r.sewer.phase=="exit"
	var city_h := 698.0 if not freeway else 622.0
	var city_w := city_h*1914/822.0
	var y := 454-city_h*(.811 if not freeway else .756)
	c.draw_rect(view.grow(10),Color("081327"))
	# A projeção da fachada permanece fixa mesmo durante o zoom de um salto.
	var delta := d*(.57 if not freeway else .141)
	if freeway:
		delta = (d-(r.city_span().x if livre>=0 else float(r.tunnels[1].entry)))*.132+470
	var first := floori((view.position.x+delta-145)/city_w)
	for i in range(first,ceili((view.end.x+delta+145)/city_w)):
		var x := i*city_w-delta
		var id := "expressa" if freeway else ("street" if i%2==0 else "bairro")
		var rect := Rect2(x,y,city_w+1,city_h)
		if y>view.position.y:
			var sky:Texture2D=tex[id]
			c.draw_texture_rect_region(sky,Rect2(x,view.position.y-2,city_w+1,y-view.position.y+3),Rect2(0,0,sky.get_width(),5),Color("9fabcf"))
		c.draw_texture_rect(tex[id],rect,false,Color("c6cdea") if not freeway else Color("cddcff"))
		if not freeway:
			c.draw_rect(Rect2(x-7,y,14,453-y),Color("151427"))
			c.draw_line(Vector2(x+4,y+12),Vector2(x+4,451),Color("4e5061"),2.1)
			var neon := V if i%2==0 else Color("2ff8cc")
			var lamp := rect.position+rect.size*(Vector2(.816,.29) if i%2==0 else Vector2(.66,.425))
			var pulse := .25+.047*sin(time*18)+.031*sin(time*55)
			glow(c,lamp,263,352,neon,pulse)
			glow(c,Vector2(x+city_w*.113,417),288,211,G,.22)
		else:
			for uv in [Vector2(.778,.028),Vector2(.894,.042)]:
				var p:Vector2=rect.position+rect.size*uv
				glow(c,p,172,163,V,.32+.30*sin(time*6+uv.x*3))
	street.road(self,c,view,d,freeway)
	if not freeway:
		rooftops.haze(scene.cemetery_art,c,view,delta,time)
		street.paint(self,c,view,delta,city_w,time)
		rooftops.paint(self,c,view,delta,city_w,time)
	else:
		midnight.paint(self,scene.cemetery_art,c,view,r,delta,city_w,time)
	var pace := street.depth(496.)
	var pitch := 1472.0 if freeway else 1910.0
	var possessed := midnight.car_index(r,pitch) if freeway else -1
	var chase := midnight.traffic_index(r,pitch,midnight.MARKS[6]) if freeway else -1
	var drift := d*(midnight.TRAFFIC if freeway else pace)
	for i in range(floori((view.position.x+drift-560)/pitch),ceili((view.end.x+drift+414)/pitch)):
		var cx := i*pitch-drift+252
		var bus := posmod(i,3)==2
		var w := 285.0 if bus else 181.0
		var foot := Vector2(cx,496)
		if freeway and i==chase:
			midnight.mine(self,c,foot)
			continue
		if freeway and i==possessed:
			midnight.car(self,c,foot,time)
			continue
		shadow(c,foot,w)
		var src := Rect2(13,14,492,201) if bus else Rect2(25,12,478,212)
		at_ground(c,"onibus-antigo" if bus else "seda-antigo",src,foot,Vector2(w,w/src.size.aspect()),Color("8791ad"))
		var head := foot-Vector2(w*.43,w*.188)
		if not freeway and i%3==1: smoke(c,head,99,time,Color("b9cdea"),.48)
		else:
			glow(c,head,78,66,G,.66)
			glow(c,foot+Vector2(w*.46,-w*.14),50,44,V,.63)
			glow(c,Vector2(head.x-21,496),93,12,G,.41)
	if livre<0:posts(c,r,view,time,shift)
	var to_block := float(r.pursuit.first_drop)-d
	if livre<0 and to_block<view.end.x+480 and (not r.sewer.active and to_block>0 or r.sewer.active and r.sewer.phase=="entry"):
		# A borda oposta do asfalto continua sendo o apoio durante a queda.
		var edge:float = r.sewer.far_edge(r) if r.sewer.active else to_block+r.sewer.LEAD-r.sewer.DOCK_TO_EDGE+200.0
		barricade(c,Vector2(edge+360.0,r.FLOOR),time)
	# As bocas do túnel recortam o cenário, inclusive enquanto a câmera atravessa.
	for tunnel in r.tunnels:
		var l := maxf(view.position.x,shift+float(tunnel.entry))
		var z := minf(view.end.x,shift+float(tunnel.entry)+float(tunnel.length))
		if z>l: scene.paint_tunnel(c,r,time,l,z)
	rain(c,view,time,d*.47,r,shift)

func shadow(c:Node2D,p:Vector2,w:float) -> void:
	glow(c,p,w*1.27,29,Color("060513"),.95)
	c.draw_set_transform(p,0,Vector2(1,.055))
	c.draw_circle(Vector2.ZERO,w*.478,Color("040613ac"),true,-1,true)
	c.draw_set_transform(Vector2.ZERO)

func at_ground(c:Node2D,id:String,source:Rect2,p:Vector2,size:Vector2,tint:=WHITE) -> void:
	c.draw_texture_rect_region(tex[id],Rect2(p-Vector2(size.x*.5,size.y),size),source,tint)

static func cable_point(a:Vector2,b:Vector2,sag:float,u:float) -> Vector2:
	return a.lerp(b,u)+Vector2(0,sag*4*u*(1-u))

func cable(c:Node2D,a:Vector2,b:Vector2,sag:float,t:float,signal_on:bool) -> void:
	var span := PackedVector2Array()
	for j in 25:
		var u := j/24.0
		span.append(cable_point(a,b,sag,u))
	c.draw_polyline(span,Color("190f21"),6.2,true)
	c.draw_polyline(span,Color("9e2032"),3.55,true)
	var shine := Transform2D(0,Vector2(0,-1))*span
	c.draw_polyline(shine,Color("fa5f52"),1.05,true)
	if signal_on:
		var u := fposmod(t*.78,1.)
		var p := cable_point(a,b,sag,u)
		glow(c,p,62,26,Color("ff331f"),.65)
		c.draw_circle(p,2.6,Color("ffb669"),true,-1,true)

func posts(c:Node2D,r,view:Rect2,t:float,shift:float) -> void:
	# Cada vão começa e termina num isolador. Sem teste da posição do jogador
	# dentro do túnel, para que as duas bocas mantenham o mesmo enquadramento.
	var a := -1270.0
	for j in r.tunnels.size():
		var tunnel:Dictionary = r.tunnels[j]
		var b := float(tunnel.entry)-351.0
		var origin := a+shift
		if origin < view.end.x+400 and b+shift>view.position.x-400:
			var n := maxi(1,roundi((b-a)/647.))
			var step := (b-a)/n
			var first := maxi(0,floori((view.position.x-origin-110)/step))
			var last := mini(n,ceili((view.end.x-origin+110)/step))
			for i in range(first,last):
				var top := Vector2(origin+i*step,206)
				var other:=top+Vector2(step,0)
				cable(c,top,other,26,t,r.pursuit.blocked>=2)
				if j==0 and i==rooftops.SPAN:
					rooftops.spider(self,c,cable_point(top,other,26,rooftops.KNOT),t)
			for i in range(first,last+1):
				var x := origin+i*step
				if x<view.position.x-110 or x>view.end.x+110: continue
				pole(c,Vector2(x,r.FLOOR+1),t,i,i%3==1 and j==0)
		a = float(tunnel.entry)+float(tunnel.length)+349
		# A queda tem um único vão pequeno. A rede termina no bloqueio.
		if j==0: a = r.pursuit.first_drop+4800.0

func pole(c:Node2D,foot:Vector2,t:float,index:int,signal_post:bool) -> void:
	# Chumbador no passeio e isolador na altura exata da fiação.
	var cx := 736 if signal_post else 289
	var src := Rect2(cx-188,0,376,1525)
	var scale := (foot.y-206.)/(1524.-82)
	shadow(c,foot-Vector2(0,2),75)
	var tint := Color("bdbed0") if signal_post else Color("d4c6bb")
	c.draw_texture_rect_region(tex["postes"],Rect2(foot-Vector2(188,1524)*scale,src.size*scale),src,tint)
	if signal_post:
		var red := index%2==1
		var lamp := foot-Vector2(0,(1524.-(235 if red else 425))*scale)
		var hue := V if red else Color("3bf4b5")
		glow(c,lamp,76,76,hue,.58)
		c.draw_circle(lamp,7.8,hue,true,-1,true)
		c.draw_circle(lamp-Vector2(2,2),3,Color(WHITE,.48),true,-1,true)
	else:
		var lamp := foot-Vector2(0,(1524.-265)*scale)
		glow(c,lamp,146,158,Color("ff9936"),.44+.042*sin(5*t+index))
		glow(c,lamp,39,57,Color("ffe889"),.59+.058*sin(11*t))

func barricade(c:Node2D,p:Vector2,t:float) -> void:
	var origin := p+Vector2(0,1)
	shadow(c,origin,693)
	at_ground(c,"bloqueio",Rect2(22,41,2129,625),origin,Vector2(693,204),Color("e4dae4"))
	var a := .1+.82*pow(.5+.5*sin(t*7),3)
	glow(c,origin+Vector2(192,-184),187,124,V,a)
	glow(c,origin+Vector2(192,-184),289,24,V,a*.88)
	glow(c,origin+Vector2(49,-101),108,81,G,.67)
	glow(c,origin+Vector2(195,1),143,18,V,a*.5)
	if cop.has_assets():
		var boots := p-Vector2(97,0)
		shadow(c,boots,131)
		cop.paint_frame(c,"reacao",4+int(t*4)%5,boots+Vector2(0,2),145,Color("d4d7eb"),0.0,false)

func wreck(g,e:Dictionary) -> void:
	var c:Node2D = g.paint_target
	var p := Vector2(e.x,e.y)
	var t := float(g.runner.elapsed)
	shadow(c,p,248)
	at_ground(c,"destroco",Rect2(80,64,1806,679),p,Vector2(262,262.0*679/1806),Color("fff3eb"))
	smoke(c,p-Vector2(89,73),83,t,Color("e3e8ff"),.48)
	glow(c,p-Vector2(117,34),76,52,G,.56+.27*sin(11*t))
	for i in 5:
		var u := fposmod(2.91*t+i*.23,1.)
		var at := p+Vector2(-94-42*u,-19-(28+i%3*5)*4*u*(1-u))
		c.draw_line(at,at+Vector2(-3,5*u-2),Color(G,.97-u),1.7,true)
	if not e.get("bumped",false) and e.x>g.runner.ANCHOR-75:
		g.text("PULE",p-Vector2(0,141+sin(6*t)*5),19,Color("ffde92"),true,true,4)

func guard(c:Node2D,cab:Transform2D,rail:Rect2,r) -> void:
	var s = r.pursuit
	var t := float(s.clock)
	var f := 3 if s.phase=="charge" else (2 if s.phase=="brake" or s.retreat<.54 else (1 if s.retreat<1.47 else 0))
	var pivot:Vector2 = FACE[f]
	var src := Rect2(Vector2(f%2,floori(f/2.))*627,Vector2(627,627))
	if f%2==1:
		src.position.x-=20
		src.size.x+=20
		pivot.x+=20
	else: src.size.x-=20
	var tilt := .019*sin(t*8.4)
	if s.phase=="brake": tilt+=.133*sin(PI*(t-s.brake_at)/s.BRAKING)
	if s.phase=="charge": tilt-=.063
	var bump := clampf((float(r.elapsed)-s.crash_at)/.36,0,1)
	tilt -= .24*sin(2*PI*bump)*(1-bump)
	var waist := rail.position+Vector2(55.5,5+1.43*sin(t*9))
	c.draw_set_transform_matrix(cab*Transform2D(tilt,Vector2.ONE*.194,0,waist))
	c.draw_texture_rect_region(tex["reacao"],Rect2(-pivot,src.size),src,Color("fff0df"))

func truck(g) -> void:
	var r:HordeRun=g.runner
	var s=r.pursuit
	if not s.exposed(r) or s.phase in ["hidden","warn"]: return
	var c:Node2D=g.paint_target
	var view:Rect2=g.scenery.view_rect()
	if s.truck_x<view.position.x-520: return
	var time := float(r.elapsed)
	# Só a suspensão recebe a vibração da carroceria. As rodas nunca saem do chão.
	var foot := Vector2(s.truck_x,r.FLOOR+1)
	var shot := Transform2D(0.0,foot)
	var heat := float(s.heat)
	shadow(c,foot,342)
	for axle in [-101,104]:
		if axle>0 and s.parts.gone(s.parts.Bit.TIRE):continue
		shadow(c,foot+Vector2(axle,-1),71)
		if s.phase!="return":
			sprite(c,"esteira-de-espuma",foot+Vector2(axle-45,-1),95+8*sin(37*time),Color("c6eaff",.55))
	incidents.battered_truck(g,self,shot,time,s.wheel,.37+.6*heat,.14+.85*heat)
	c.draw_set_transform(Vector2.ZERO)
	if not s.parts.gone(s.parts.Bit.LAMP):glow(c,foot+Vector2(263,-3),296,22,G,.16+.27*heat)
	if s.phase=="brake" or (s.phase=="return" and s.retreat<.45):
		var k:float=1.0 if s.phase=="brake" else 1-s.retreat/.45
		glow(c,foot+Vector2(-160,-48),81,51,V,k*.91)
		for axle in [-103,104]:
			if axle>0 and s.parts.gone(s.parts.Bit.TIRE):continue
			smoke(c,foot+Vector2(axle-31,-6),54+32*k,time,Color("cedcef"),.57*k)

func pipes(g,s) -> void:
	var r = g.runner
	if not r.pursuit.active: return
	setup(g.scenery)
	var c:Node2D=g.paint_target
	var rect:Rect2=g.scenery.view_rect()
	# Mesmas coordenadas e emenda de 140 px da textura da galeria.
	var left:float = float(r.world_px)*s.GALLERY_PARALLAX
	var wall := float(s.visual.shaft.geometry(g,s).gallery_top)
	var floor_y:float = wall+s.visual.shaft.GALLERY_HEIGHT*.708+9
	var top := wall+279
	var t := float(s.age)
	var stride := encounters.STRIDE
	for i in range(floori((rect.position.x+left-504)/stride),ceili((rect.end.x+left+370)/stride)):
		var base:float = i*stride-left
		var post := Vector2(base+155,top)
		var middle := post+Vector2(510,0)
		var following := post+Vector2(stride,0)
		cable(c,post,middle,13.0,t,true)
		cable(c,middle,following,18.0,t,true)
		for p:Vector2 in [post,middle]:
			encounters.anchor(self,c,p,t)
		var mount := middle+Vector2(7,0)
		var valve := mount+Vector2(167,0)
		var inlet := mount+Vector2(0,76)
		# A flange veda a ponta esquerda do cano contra a pedra.
		var flange := Rect2(inlet-Vector2(19,26),Vector2(38,52))
		c.draw_rect(flange.grow(2),Color("110f16"))
		c.draw_rect(flange,Color("43454a"))
		c.draw_rect(flange.grow(-3),Color("252630"))
		c.draw_circle(inlet,19,Color("906643"),true,-1,true)
		c.draw_circle(inlet,15,Color("101620"),true,-1,true)
		for j in 4: c.draw_circle(inlet+Vector2(14*(1-2*(j%2)),20*(1-2*floori(j/2.))),2.,Color("cd9663"))
		c.draw_rect(Rect2(inlet+Vector2(0,-12),Vector2(80,25)),Color("121821"))
		c.draw_rect(Rect2(inlet+Vector2(0,-10),Vector2(80,19)),Color("193537"))
		c.draw_rect(Rect2(inlet+Vector2(1,-8),Vector2(79,3)),Color("4f726b"))
		for dx in [6,34]:
			c.draw_rect(Rect2(inlet+Vector2(dx,-14),Vector2(7,29)),Color("93693e"))
			c.draw_rect(Rect2(inlet+Vector2(dx+1,-11),Vector2(4,5)),Color("d0af75"))
		# A união usa o mesmo metal e os mesmos reflexos do cotovelo.
		c.draw_texture_rect_region(tex["valvula"],Rect2(inlet+Vector2(2,-14),Vector2(75,28)),Rect2(257,430,336,185))
		# Isolador e abraçadeira da lâmpada até a arcada.
		c.draw_line(valve-Vector2(0,4),valve+Vector2(0,25),Color("16131a"),11)
		c.draw_line(valve-Vector2(2,3),valve+Vector2(-2,25),Color("665948"),2)
		for dy in [-1,12]:
			c.draw_rect(Rect2(valve+Vector2(-11,dy-4),Vector2(22,8)),Color("766043"))
			c.draw_circle(valve+Vector2(-6,dy),2,Color("d0b277"))
		sprite(c,"valvula",valve+Vector2(3,64),258,Color("bfd5e1"))
		glow(c,valve+Vector2(3,33),110,83,V,.42+.29*sin(7*t))
		var flow := smoothstep(-.42,.72,sin(t*1.84+i*1.71))
		var nozzle := valve+Vector2(101,116)
		var water := Vector2(nozzle.x,floor_y+2*sin(t*4+i))
		if flow>.04:
			for j in 3:
				var jet := PackedVector2Array()
				for k in 19:
					var u:=k/18.
					jet.append(nozzle.lerp(water,u)+Vector2((j-1)*(4+4*u)+u*2*sin(t*14-21*u+j),0))
				c.draw_polyline(jet,Color("8eb7c9",flow*(.25 if j==1 else .15)),4.2,true)
		s.visual.water_fx.falling_drops(c,nozzle,water.y-nozzle.y,t,7,.25+.53*flow)
		s.visual.water_fx.ripple(c,water,69,t,.35+.5*flow)
		s.visual.water_fx.contact(c,water,45,t,.24+.42*flow)
		glow(c,water,62,12,A,flow*.37)
	encounters.paint(self,g,s,rect,left,wall)

func surf(g,s,foot:Vector2,strength:float) -> void:
	setup(g.scenery)
	var c:Node2D=g.paint_target
	var view:Rect2=g.scenery.view_rect()
	var t:=float(s.ride_age)
	var slip:float=s.current(g.runner)
	var fx=s.visual.water_fx
	# A prancha da onda contém seis desenhos consecutivos. A pressão
	# vem da física do esgoto e nunca altera o limite da colisão.
	var clock:=float(s.age)
	var phase:=fposmod(clock*6.+1.4*s.pressure,6.)
	var curl:=int(phase)
	var crest:=.5-.5*cos(phase*TAU/6)
	var swell:=sin(3.3*clock)
	var width:=402.+swell*7.+slip*18.
	var height:float=(321+26*s.pressure+swell*9+slip*41)*strength
	var toe:=foot+Vector2(28+4*swell,-2)
	var source:=Rect2((curl%3)*512+9,floori(curl/3.)*512+64,495,381)
	var ocean:=Rect2(toe-Vector2(width,height),Vector2(width,height))
	c.draw_texture_rect_region(tex["onda"],ocean,source,Color(Color("d3f4ef"),strength))
	fx.wave_base(c,toe,width*.87,clock,strength)
	# A crista solta uma cortina de gotas em direção à corrente.
	for i in 14:
		var u:=fposmod(clock*1.55+i*.321,1.)
		var lip:=Vector2(-.41+.09*crest,-.78-.014*(i%5))
		var drop:=toe+(lip+Vector2((.26+.018*(i%7))*u,-.38*u+.92*u*u))*ocean.size
		fx.droplet(c,drop,4.+i%5,1.6+u*1.3,strength*(1.-u*u)*(.65+slip*.32))
	if strength<.015: return
	var oar:=fposmod(t*1.45,1.)
	var f:int=[0,1,2,1,0][int(oar*5)]
	if slip>.52: f=3
	var swing:=0.
	for obj in s.objects:
		if obj.kind in ["boia_vigia","marola_vigia"]:
			var start:float=obj.age if obj.kind=="boia_vigia" else obj.age-s.CRASH_AT
			swing=smoothstep(-.37,.0,start)*(1.-smoothstep(.0,.54,start))
			if swing>.19:f=2 if start<.07 else 3
			if swing>0.:break
	# O eixo é o fundo da boia. A crista, o mergulho e a espuma frontal
	# seguem o mesmo referencial, inclusive na entrada e na rampa.
	var x:float =toe.x-127+12*sin(t*1.55)+7*crest+slip*10-(1.-strength)*355.
	var y:float =toe.y-height*(.185+.017*crest+.045*slip)+5.5*swell-3.6*sin(oar*TAU)
	var at:=Vector2(x,y)
	var angle:float =.088*sin(3.3*clock)+.039*cos(oar*TAU)-.185*slip-.24*swing
	glow(c,at-Vector2(0,10),188,41,Color("04252c"),.8)
	var src:Rect2=[Rect2(35,17,564,591),Rect2(655,16,552,613),Rect2(29,633,568,614),Rect2(640,628,571,607)][f]
	var pivot:Vector2=[Vector2(312,567),Vector2(931,568),Vector2(312,1190),Vector2(943,1191)][f]
	c.draw_set_transform(at,angle,Vector2.ONE*.242)
	c.draw_texture_rect_region(tex["boia"],Rect2(src.position-pivot,src.size),src,Color("f5e5d9"))
	c.draw_set_transform(Vector2.ZERO)
	# Espuma curva em três tons, com a borda mais alta nas laterais.
	var water:=PackedVector2Array()
	for i in 41:
		var u:=i*.05-1.
		var p:=Vector2(u*61,1.-9*u*u+1.9*sin(i*1.14+clock*14.)+2.2*cos(i*.63-clock*10.))
		water.append(at+p.rotated(angle))
	for i in 4:
		var foam:Color=[Color("033637",.86),Color("12817d",.85),Color("78dbbd",.9),Color("efffbf",.83)][i]
		var path:=Transform2D(0,Vector2(0,11.-i*3.))*water
		c.draw_polyline(path,foam,10.-i*2.5,true)
	fx.contact(c,at+Vector2(3,7),132,t,1.1)
	for i in 2:
		var side:=float(i*2-1)
		var wake:=at+Vector2(side*53,-4+side*angle*51.)
		fx.crown(c,fx.Cel.IMPACT_FALL,wake,62+9*sin(t*7.),17+6.*cos(t*7.+i),.96,Color("c4ffcc"))
	if f==1 or f==2:
		fx.contact(c,at+Vector2(-39,3),48,t,.96)
		for i in 5:
			var h:=fposmod(oar*2.1+i*.17,1.)
			var spray:=at+Vector2(-29-(31+7*i)*h,-h*(1-h)*(48+8*i))
			fx.droplet(c,spray,6+i*.6,1.35+h,1-h)
	if f==3:
		glow(c,at+Vector2(53,-114),42,67,G,.32)
		g.text("!",at+Vector2(53,-110),31,G,true,true,4)
	if t>9.38 and t<10.05:
		g.text("QUÁ!",at+Vector2(96,-80),21,Color("fff4c8"),true,true,4)
	if t>1.81 and t<4.32 or t>10.22 and t<13 or t>17 and t<19.15:
		var words := "VOLTA AQUI!" if t<6 else ("NEM UM PIO!" if t<15 else "MEU REINO POR UM MOTOR!")
		var label := Vector2(maxf(view.position.x+168,at.x-10),at.y-172)
		g.text(words,label,20,Color("ffdf92"),true,true,4)

func hud(g) -> void:
	var p = g.runner.pursuit
	if not p.exposed(g.runner): return
	var view:Rect2 = g.full_rect()
	var pos := view.end-Vector2(270,75)
	var hue := Color("83ffe3") if p.rush>0 else G
	g.panel(Rect2(pos,Vector2(243,51)),Color("0e1020e8"),Color(hue,.65),12,2,false)
	g.text("IMPULSO",pos+Vector2(19,33),18,hue,true,false,2)
	for i in 3:
		var pt := pos+Vector2(136+i*39,26)
		var fill := hue if p.streak>i or p.rush>0 else Color("565365")
		g.draw_colored_polygon(PackedVector2Array([pt+Vector2(-10,0),pt+Vector2(0,-12),pt+Vector2(10,0),pt+Vector2(0,12)]),fill)
	var center := Vector2(view.get_center().x,view.position.y+169)
	if p.warning>0:
		var pulse := .5+.5*cos(14.5*p.clock)
		var jump:bool=p.warning<=p.JUMP_NOW
		var alert := Color("ffe99a") if jump else Color("ff7950").lerp(Color("ffda78"),pulse)
		var panel := Rect2(center-Vector2(194,34),Vector2(388,75))
		g.panel(panel,Color("220f1b",.88+.11*pulse),alert,13,3,false)
		var lead:="ÚLTIMA CARGA!" if p.attempts==6 else "ARRANCADA!"
		g.text("PULE AGORA!" if jump else lead,center+Vector2(0,11),28,alert,true,true,3)
		for side in [-1,1]:
			for j in 2:
				var tip := center+Vector2(side*(162+13*j-8*pulse),-2)
				g.draw_polyline(PackedVector2Array([tip+Vector2(-8,-10),tip,tip+Vector2(-8,10)]),alert,4.0,true)
		g.progress_bar(Rect2(center+Vector2(-163,24),Vector2(326,6)),1-p.warning/p.warning_span,alert)
		return
	if incidents.warning(g,self,center):return
	for cue in VOICES:
		if p.section!=cue[0] or p.age<cue[1] or p.age>cue[2] or p.phase=="charge": continue
		var col := Color(cue[5])
		var panel := Rect2(view.get_center().x-380,view.position.y+143,760,55)
		g.panel(panel,Color("0d1120ed"),Color(col,.69),14,2,false)
		g.text(cue[3],panel.position+Vector2(84,35),19,col,true,true,2)
		g.draw_line(panel.position+Vector2(166,11),panel.position+Vector2(166,44),Color(col,.6),1.6,true)
		g.text(cue[4],panel.position+Vector2(185,35),21,Color("fff1da"),false,false,2)
		return
	if p.notice_left>0:
		g.text(p.notice,center+Vector2(0,10),25,p.notice_tint,true,true,5)

func burst(c:Node2D,center:Vector2,radius:float,count:int,turn:float,tint:Color) -> void:
	var points:=PackedVector2Array()
	for i in count*2:
		var ray := Vector2.from_angle(turn+PI*i/count)
		var size := radius*(.43 if i%2 else (.82+.18*cos(i*2.4) if count>5 else 1.))
		points.append(center+ray*size)
	c.draw_colored_polygon(points,tint)

func impact(g) -> void:
	var r:HordeRun = g.runner
	var p = r.pursuit
	var t := float(r.elapsed-p.crash_at)
	if t<0 or t>1.34: return
	var c:Node2D = g.paint_target
	var src:Vector2 = p.crash_origin-Vector2(0,48)
	if t<.25:
		var u := t/.25
		var radius := 41.+72.*(1.-pow(1.-u,3))
		var opacity := 1.-smoothstep(.08,.25,t)
		glow(c,src,305,256,G,opacity*.77)
		burst(c,src,radius*1.09,12,-.53,Color("401732",opacity))
		burst(c,src,radius,12,-.53,Color("ff5a32",opacity))
		burst(c,src,radius*.83,12,-.53,Color("ffc947",opacity))
		burst(c,src,radius*.56,10,.7,Color("fffcda",opacity))
	for i in 15:
		var u := t/(.32+.047*(i%6))
		if u>=1: continue
		var ray := Vector2.from_angle(-PI+.225*i)
		var at := src+ray*(30+(100+15*(i%4))*u*(2-u))+Vector2(0,66*u*u-48*u)
		var col := Color("fff6ab" if i%3 else "ff8841",1-u*u)
		c.draw_line(at-ray*(1-u)*32,at,col,3*(1-u)+1,true)
		if i%3==1: burst(c,at,(1-u)*15+2,4,i+u*3,col)
	# A trajetória parte do para-choque. O giro é em torno do tronco.
	var flight := .86
	var u := minf(1,t/flight)
	var contact := maxf(0,t-flight)
	var bounce := minf(1,contact/.36)
	var landing := Vector2(p.crash_origin.x-210,HordeRun.FLOOR-48)
	var center := src.lerp(landing,u)+Vector2(580,-835)*u*(1-u)
	center += Vector2(-contact*900,-207*bounce*(1-bounce))
	var size := 109.-17.*u
	var opacity := 1.-smoothstep(1.03,1.29,t)
	var angle := -.21+u*(TAU+.24)-bounce*PI*.68
	var squash := .28*exp(-pow((t-flight)/.047,2))+.17*exp(-pow(t/.06,2))
	var stretch := Vector2(1+squash,1-squash)
	var foot := center+Vector2(0,size*.47*stretch.y).rotated(angle)
	var tint := Color(WHITE,opacity)
	if not g.actor.cosmetics.paint(c,p.crash_kind,foot,size,u,"fall",t,0,tint,false,t,1800*t-825,p.crash_wear,true,angle,stretch):
		g.actor.paint_space(c,p.crash_kind,foot,size,t*3,"ejected",1800*t-825,p.crash_wear,tint)
	if t<.8:
		for i in 3:
			var phase := i*TAU/3+t*9
			var pt:=center+Vector2(46*cos(phase),15*sin(phase)-66)
			burst(c,pt,12,5,t*8,Color("44192c"))
			burst(c,pt,9,5,t*8,Color("ffdc52"))
	if contact>0:
		for i in 5:
			var v:=minf(1,contact/(.31+i*.04))
			var puff:=landing+Vector2((i-2)*53*v,46.-(14+5*i)*v)
			sprite(c,"fumaca-da-galeria",puff,24+74*v,Color("dfcab4",.72*(1.-v)))
