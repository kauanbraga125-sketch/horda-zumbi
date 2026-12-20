extends RefCounted
const Route = preload("res://scripts/avenue_gauntlet.gd")
const WINGS := [Rect2(13,761,331,283), Rect2(366,772,354,249), Rect2(734,772,330,284), Rect2(1098,772,333,263)]
const INK:=Color("181325")
const GOLD:=Color("ffd583")
const SEA:=Color("87f2d7")
const MILK:=Color("fff4d9")
static var atlas:Texture2D
static var still:AtlasTexture

static func owl_texture() -> Texture2D:
	if still==null:
		var im:=Image.new()
		if im.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/avenida/fauna.webp"))!=OK:return null
		im.fix_alpha_edges()
		im.generate_mipmaps()
		atlas=ImageTexture.create_from_image(im)
		still=AtlasTexture.new()
		still.atlas=atlas
		still.region=WINGS[0]
		still.filter_clip=true
	return still

static func owl(c:Node2D,at:Vector2,w:float,t:float,tint:=Color.WHITE) -> void:
	if owl_texture()==null:return
	var f:=posmod(int(t*10),4)
	var src:Rect2=WINGS[f]
	var sz:=src.size*w/345.
	var p:=at+Vector2(0.,w*(.04*sin(t*5.)+(.04 if f==2 else 0.)))
	c.draw_texture_rect_region(atlas,Rect2(p-sz*.5,sz),src,tint)

static func seal(c:Node2D, at:Vector2, size:float, earned:bool, color:Color) -> void:
	var rim:=color if earned else Color("867592")
	c.draw_circle(at,size+3.,Color("110d1a"),true,-1,true)
	c.draw_circle(at,size,Color("51412d") if earned else Color("322b43"),true,-1,true)
	c.draw_arc(at,size,0.,TAU,38,rim,1.8,true)
	var star:=PackedVector2Array()
	for k in 10:star.append(at+Vector2.UP.rotated(k*PI*.2)*size*(.8 if k%2==0 else .39))
	c.draw_colored_polygon(star,rim)

static func result(g, out:Dictionary) -> void:
	var c:Node2D=g.paint_target
	var view:Rect2=g.full_rect()
	var center:=view.get_center()
	var origin:=center-Vector2(489,292)
	var win:=bool(out.won)
	var pending:=bool(out.save_pending)
	var new_bits:=int(out.get("fresh",0))
	var stored:=int(g.data.story.get("avenue_medals",0))
	c.draw_rect(view,Color("0b0817dc"))
	var panel:=Rect2(origin,Vector2(978,584))
	g.home_menu.slab(g,panel,Color("211931"),Color("bf9256"),19,5)
	g.home_menu.corners(g,panel)
	var title:="AVENIDA CONCLUÍDA" if win else "TENTATIVA ENCERRADA"
	g.home_menu.label(g,title,origin+Vector2(46,64),38,GOLD,false,700,true,4)
	var extra=g.runner.pursuit.extra
	var desc:="Fase 2   •   %s   •   Horda %d   •   Esquivas %d/6"%[extra.NAMES[extra.event],g.runner.active_count(),g.runner.pursuit.dodges]
	g.home_menu.label(g,desc,origin+Vector2(48,99),19,MILK,false,747)
	owl(c,origin+Vector2(873,67),125.,g.ui_time,Color.WHITE if stored&32 else Color("a59abd"))
	for i in 6:
		var bit:=1<<i
		var earned:=bool(int(out.medals)&bit) and win
		var old:=bool(stored&bit)
		var col:=SEA if earned else (GOLD if old else Color("9e91ad"))
		var box:=Rect2(origin+Vector2(43+(i%2)*452,123+floori(i/2.)*91),Vector2(440,80))
		g.panel(box,Color("172832") if earned else INK,Color(col,.52),9,1,false)
		seal(c,box.position+Vector2(33,40),20,old or earned,col)
		g.home_menu.label(g,Route.PRIZES[i].to_upper(),box.position+Vector2(65,31),19,col,false,250)
		var flag:="NOVA" if new_bits&bit else ("FEITO" if earned else ("SALVO" if old else ""))
		g.home_menu.label(g,flag,box.position+Vector2(390,31),15,col,true,83)
		g.home_menu.label(g,Route.GOALS[i],box.position+Vector2(65,58),16,MILK,false,358)
	var bonus:=Route.prize(new_bits)
	var msg:="Conquiste as três primeiras juntas para ganhar a coruja Maquinista."
	if new_bits:msg="+%d diamantes   •   +%d de essência para a ampola"%[bonus.x,bonus.y]
	if new_bits&32:msg+="   •   Maquinista desbloqueada!"
	elif stored&32 and new_bits==0:msg="Maquinista no aviário   •   Cada fileira perfeita rende mais 3 moedas."
	if not win:msg="Atravesse os 3 túneis e vire %d veículos para concluir a fase e registrar as medalhas."%int(g.story.current_course(g.runner).target)
	if pending:msg="Salvamento pendente. Tente novamente para confirmar as conquistas."
	g.home_menu.label(g,msg,origin+Vector2(489,435),21,GOLD,true,885)
	g.home_menu.label(g,"Os prêmios são entregues na primeira conquista de cada desafio.",origin+Vector2(489,464),16,Color("bdafce"),true,850)
	g.button(Rect2(origin+Vector2(44,492),Vector2(291,58)),"MAIS TARDE","story_stop",Color("503a5b"),-2,21)
	g.button(Rect2(origin+Vector2(351,492),Vector2(582,58)),"SALVAR NOVAMENTE" if pending else ("PRÓXIMA FASE" if win else "TENTAR DE NOVO"),"story_continue",Color("427466") if win else Color("885131"),-2,22)

# O estado das metas é calculado da própria corrida. Pausar não concede prêmios.
static func progress(g,rows:Array) -> void:
	var c:Node2D=g.paint_target
	var r=g.runner
	var p=r.pursuit
	var act=p.extra
	var mask:int=act.score(r)
	var stored:=int(g.data.story.get("avenue_medals",0))
	var count:=int(bool(act.singers&1))+int(bool(act.singers&2))
	var total:=int(bool(mask&1))+int(bool(mask&2))+int(bool(mask&4))
	var statuses:=[
		"%d/30"%r.active_count(),
		"%d/6"%p.dodges if p.captured==0 and p.parts.hit_count==0 else "FALHOU",
		"SEM DANO" if act.wet_hits==0 else "FALHOU",
		"%d/2"%count,
		"ACHOU!" if act.secret else ("PASSOU" if p.sewer_landed else "OCULTA"),
		"%d/3"%total]
	for i in 6:
		var rect:Rect2=rows[i%3]
		var width:float=(rect.size.x-12.)*.5
		var box:=Rect2(rect.position+Vector2((width+12.)*floori(i/3.),0.),Vector2(width,rect.size.y))
		var bit:=1<<i
		var earned:=bool(mask&bit)
		var claimed:=bool(stored&bit)
		var col:=SEA if earned else (Color("ff9b86") if statuses[i] in ["FALHOU","PASSOU"] else GOLD)
		g.panel(box,Color("192d37") if earned else INK,Color(col,.55),11,2,false)
		var loc:=box.position
		var h:=box.size.y
		var base:=loc+Vector2(20,h*.52)
		seal(c,loc+Vector2(29,h*.24),14.,claimed or earned,col)
		g.home_menu.label(g,Route.PRIZES[i].to_upper(),loc+Vector2(54,h*.24+7),20,col,false,width-67.)
		g.home_menu.label(g,Route.GOALS[i],base+Vector2(0,5),17,MILK,false,width-34.)
		var reward:="PRÊMIO RECEBIDO" if claimed else ("CORUJA MAQUINISTA" if i==5 else "+%d DIAMANTES"%Route.GEMS[i])
		g.home_menu.label(g,statuses[i],loc+Vector2(20.,h*.82),19,col,false,98)
		g.home_menu.label(g,reward,loc+Vector2(width-115.,h*.82),15,Color("c8bcdc"),true,173)
		if i==5:owl(c,loc+Vector2(width-33.,h*.23),59.,g.ui_time,Color.WHITE)

