extends RefCounted
## O roteiro decide só o fundo. Distância, perigo e recompensa pertencem a HordeRun.
const Lugar=preload("res://scripts/cidade_livre.gd")
const Oficina=preload("res://scripts/torre_arte.gd")
const Altos=preload("res://scripts/sinal_arte.gd")
var oficina
var altos
var parede:Texture2D
var avenida_aberta:=false

# As cenas da torre compartilham atlas. Em uma corrida sem confronto,
# decodificar só os que entraram em quadro no trecho atual.
class Acervo:
	var imagens:={}
	var ultima:={}
	var tempo_uso:=0.
	var revisao:=0.
	var origem:WeakRef

	func _init(arte)->void:
		origem=weakref(arte)

	func _get(chave:StringName)->Variant:
		var nome:=String(chave)
		if not imagens.has(nome):
			if nome=="escadaria":
				imagens[nome]=origem.get_ref().carregar_fachada()
			else:
				var id:=nome if nome.begins_with("sinal-") or nome.begins_with("cena-") else "badalada-"+nome
				imagens[nome]=preload("res://scripts/avenue_art.gd").picture(id)
		ultima[nome]=tempo_uso
		return imagens[nome]

	func avancar(t:float)->void:
		tempo_uso=t
		if t<revisao:return
		revisao=t+2.
		for nome in ultima.keys():
			if t-ultima[nome]>8.:
				imagens.erase(nome)
				ultima.erase(nome)

func liberar()->void:
	avenida_aberta=false
	oficina=null
	altos=null
	parede=null

func paint(g)->bool:
	var r=g.runner
	var id:int=r.visible_district()
	if id<Lugar.PATIO:oficina=null
	if id in [Lugar.CINEMA,Lugar.GALERIAS,Lugar.EXPRESSA]:avenida_aberta=true
	elif avenida_aberta and not r.is_story_course():
		g.scenery.avenue=preload("res://scripts/avenue_art.gd").new()
		avenida_aberta=false
	if id<Lugar.TELHADOS or id>Lugar.TORRES:altos=null
	if id!=Lugar.GALERIAS:parede=null
	if id<=0:return false
	var s=g.scenery
	var c:Node2D=g.paint_target
	var rect:Rect2=s.view_rect()
	var span:Vector2=r.city_span()
	var l:=maxf(span.y-span.x,1.)
	var d:float=r.world_px-span.x
	var t:float=r.elapsed
	var u:=clampf(d/l,0.,1.)
	match id:
		Lugar.BECO:s.city_alley.paint_alley(s,c,r,rect,rect.position.x,rect.end.x,clampf(d,0.,l),l,t)
		Lugar.AVENIDA:s.city_avenue.paint(s,c,r,rect,rect,clampf(d,0.,l),l,t)
		Lugar.ACESSO:
			s.city_avenue.paint_roof_access(s.cemetery_art,c,rect,rect,96.-304.*u,t)
			s.city_avenue.paint_rain(c,rect,d,t)
		Lugar.CINEMA,Lugar.EXPRESSA:
			s.avenue.paint(s,c,r,t,id)
			return true
		Lugar.GALERIAS:
			if not parede:parede=preload("res://scripts/bird_art.gd").texture("sewer")
			s.avenue.setup(s)
			var wall:float=r.FLOOR-535.
			var travel:=6800.+u*7270.
			var x:=floorf((rect.position.x+travel)/1190.)*1190.-travel
			c.draw_rect(rect,Color("151225"))
			while x<rect.end.x:
				c.draw_texture_rect(parede,Rect2(x,wall,1330,760),false,Color("c6c6e2"))
				s.avenue.encounters.anchor(s.avenue,c,Vector2(x+155,wall+279),t)
				x+=1190.
			s.avenue.encounters.paint(s.avenue,g,{"ride_age":u*28.,"phase":"ride","visual":r.sewer.visual},rect,travel,wall)
		Lugar.TELHADOS,Lugar.OBRAS,Lugar.TORRES:
			if not altos:
				altos=Altos.new()
				altos.preparar(g,true)
			altos.fundo(g,id-Lugar.TELHADOS,u)
		_:
			if not oficina:
				oficina=Oficina.new()
				oficina.tex=Acervo.new(oficina)
				oficina.halo=oficina.gradiente(true)
				oficina.sombra=oficina.gradiente(false)
				oficina.serifa=load("res://assets/fonts/Cinzel-Variable.ttf")
			oficina.tex.avancar(t)
			oficina.usar(g,c,t)
			var pe:float=r.FLOOR
			if id<=Lugar.RELES:
				var volta:=1+floori(float(r.completed_tunnels)/maxi(1,r.route.size()))
				oficina.bairro_livre(rect,d,l,pe,id-Lugar.PATIO,volta,r.world_px)
			elif id==Lugar.SUBESTACAO:
				oficina.panorama(rect,1,d,l)
				var x:=rect.position.x-fposmod(rect.position.x+d*.63+545.,1130.)+545.
				while x<rect.end.x+545.:
					oficina.painel_montado(Vector2(x,pe-26.))
					oficina.lampada_local(Vector2(x-453.,pe-32.),259.,oficina.MEL)
					x+=1130.
			elif id==Lugar.CANAL:
				oficina.panorama(rect,3,d,l)
				oficina.canal_vivo(rect,d,oficina.nivel_agua(rect,3),pe)
				oficina.guarda_corpo_eco(rect,d,{"origem":0.,"porticos":[0,9,22,35,48,61,74]},pe,rect.end.x+1120.)
				oficina.chuva(201,rect,.29)
			else:campanario(c,rect,d,t,pe)

	# Troca no meio do túnel, com ambos os portais fora do campo de visão.
	for tt in r.tunnels:
		var x:float=r.ANCHOR+tt.entry-r.world_px
		var left:=maxf(rect.position.x,x)
		var right:=minf(rect.end.x,x+tt.length)
		if right>left:
			c.draw_rect(Rect2(left,rect.position.y,right-left,rect.size.y),Color("171421"))
			s.paint_tunnel(c,r,t,left,right)
	return true

func campanario(c:Node2D,rect:Rect2,d:float,t:float,pe:float)->void:
	var h:=maxf(rect.size.y,740.)
	var w:=h*1.31
	var idx:=floori((rect.position.x+d*.29)/w)
	var x:=idx*w-d*.29
	while x<rect.end.x:
		c.draw_texture_rect_region(oficina.tex.torre,Rect2(x,rect.position.y,w+1,h),Rect2(644,104,1026,807),Color("83759b"))
		for j in 2:
			var centro:=Vector2(x+w*(.21+.48*j),pe-345.-125.*j)
			oficina.peca("relogio",oficina.RODA,centro,365.-j*81.,t*(.41 if j==0 else -.52),false,Color("986680"))
		x+=w
	x=rect.position.x-fposmod(rect.position.x+182.+d*.64,760.)+182.
	while x<rect.end.x+182.:
		oficina.lampada_local(Vector2(x,pe-39.),265.,oficina.MEL)
		x+=760.
	for i in 54:
		var q:=Vector2(rect.position.x+fposmod(i*173.3-d*.37,rect.size.x),pe-fposmod(i*237.7+t*(15.+i%17),h))
		oficina.disco(q,1.+.42*(i%4),Color(oficina.MEL,.34+.2*sin(t*3.+i)))
