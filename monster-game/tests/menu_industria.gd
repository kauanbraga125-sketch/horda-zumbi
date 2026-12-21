extends Node2D
## Entrada exclusiva da prévia. O jogo normal continua usando boot.tscn e main.tscn.
const Teste := preload("res://tests/jogar_industria.tscn")
const Livro := preload("res://scripts/industria/roteiro.gd")
const Arte := preload("res://scripts/industria/arte.gd")
const FONTE := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const TITULO := preload("res://assets/fonts/LuckiestGuy-Regular.ttf")
const CREME := Color("fff2d4")
const TONS := [Color("ffbb63"),Color("84efd3"),Color("ff9175")]
const FUNDOS := [0,4,6]
const PISTAS := ["Abra as três gaiolas", "Voe e liberte o gorila", "Derrote o Fundidor"]
const LAB := Rect2(834.,553.,260.,54.)
const MODOS := ["LEVE","NORMAL","DIFÍCIL"]
var arte := Arte.new()
var jogo
var tempo := 0.
var nivel := 1
var volta := Button.new()
var mostrar := true
var carregando := false

func _ready() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 30
	add_child(camada)
	camada.add_child(volta)
	volta.text = "  ‹  ESCOLHER FASE  "
	volta.add_theme_font_override("font",FONTE)
	volta.add_theme_font_size_override("font_size",22)
	volta.focus_mode = Control.FOCUS_NONE
	volta.size = Vector2(228,55)
	volta.visible = false
	volta.pressed.connect(retornar)

func _process(dt: float) -> void:
	tempo += dt
	volta.position = Vector2(18,19)
	if mostrar:
		position = (get_viewport_rect().size - Vector2(1280,720))*.5
		queue_redraw()
	elif is_instance_valid(jogo):
		volta.visible = jogo.screen in ["pause","story_result","story","home","results"]

func caixa(i: int) -> Rect2:
	return Rect2(87.+i*377.,203.,352.,313.)

func modo(i: int) -> Rect2:
	return Rect2(188.+i*208.,553.,192.,54.)

func texto(s: String,p: Vector2,tamanho:int,cor:Color,grande:=false) -> void:
	var fonte: Font = TITULO if grande else FONTE
	var inicio := p-Vector2(fonte.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,tamanho).x*.5,0)
	draw_string_outline(fonte,inicio,s,HORIZONTAL_ALIGNMENT_LEFT,-1,tamanho,5,Arte.FUNDO)
	draw_string(fonte,inicio,s,HORIZONTAL_ALIGNMENT_LEFT,-1,tamanho,cor)

func _draw() -> void:
	if not mostrar:return
	var v := Rect2(-position,get_viewport_rect().size)
	arte.foto(self,"trecho6",Vector2(640,360),maxf(v.size.y+35.,v.size.x*.51),Color("554566"))
	draw_rect(v,Color("0c081c71"))
	arte.particulas(self,v,5,tempo,0.)
	texto("HORDA ZUMBI     /     CAPÍTULO 3",Vector2(640,61),21,Arte.MENTA)
	texto("O SEGUNDO TURNO",Vector2(640,137),71,Arte.OURO,true)
	texto("Escolha onde começar",Vector2(640,174),23,CREME)
	for i in 3:
		var r := caixa(i)
		var cor:Color=TONS[i]
		draw_rect(r.grow(4),Color("100b1f"))
		draw_rect(r,Color("191225"))
		var capa := arte.textura("trecho%d"%FUNDOS[i])
		draw_texture_rect(capa,Rect2(r.position,Vector2(352,175)),false,Color("e2cdda"))
		var p := r.get_center()
		if i==0:
			arte.ave(self,Vector2(p.x,291.+sin(tempo*2.)*9.),149.,tempo)
		elif i==1:
			var pe := arte.gorila.esteira(arte,self,Vector2(p.x,376.),168.,tempo*74.,tempo,0.)
			arte.gorila.monstro(arte,self,pe,132.,tempo,.11+.1*sin(tempo*3.),0.,99.,.5,0.,sin(3.*tempo)>.67)
		else: arte.fundidor(self,Vector2(p.x,373.),149.,tempo,.17+.12*sin(tempo),-1.)
		draw_rect(Rect2(r.position.x,377,352,3),cor)
		draw_rect(r,cor,false,2)
		texto("FASE   0%d" % (i+1),Vector2(p.x,409),19,cor)
		texto(Livro.TITULOS[i],Vector2(p.x,450),30,CREME)
		texto(PISTAS[i],Vector2(p.x,485),21,cor)
	for i in 3:
		var b := modo(i)
		draw_rect(b,Arte.OURO if i==nivel else Arte.FUNDO)
		draw_rect(b,Arte.OURO if i==nivel else Color("887194"),false,2)
		texto(MODOS[i],b.get_center()+Vector2(0,8),22,CREME if i!=nivel else Arte.FUNDO)
	draw_rect(LAB,Arte.FUNDO)
	draw_rect(LAB,Arte.MENTA,false,2)
	texto("TESTAR GORILA  [G]",LAB.get_center()+Vector2(0,8),22,Arte.MENTA)
	texto("Prévia independente    •    Pausar permite trocar de fase    •    Progresso temporário",Vector2(640,666),19,CREME)

func _input(ev: InputEvent) -> void:
	if not mostrar and volta.visible and ev is InputEventScreenTouch and ev.pressed and volta.get_rect().has_point(ev.position):
		get_viewport().set_input_as_handled()
		retornar()
		return
	if not mostrar or carregando: return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode in [KEY_1,KEY_2,KEY_3]:
			iniciar(ev.keycode-KEY_1)
		if ev.keycode==KEY_G: iniciar(1,true)
		if ev.keycode in [KEY_ENTER,KEY_SPACE]: iniciar(0)
		return
	if ev is InputEventMouseButton and ev.button_index!=MOUSE_BUTTON_LEFT:return
	if not (ev is InputEventScreenTouch or ev is InputEventMouseButton) or not ev.pressed:return
	var p:Vector2=ev.position-position
	if LAB.has_point(p):
		get_viewport().set_input_as_handled()
		iniciar(1,true)
		return
	for i in 3:
		if modo(i).has_point(p):
			nivel=i
			return
		if caixa(i).has_point(p):
			get_viewport().set_input_as_handled()
			iniciar(i)
			return

func iniciar(indice:int, laboratorio:=false) -> void:
	if carregando or not mostrar:return
	carregando=true
	abrir.call_deferred(indice,laboratorio)

func abrir(indice:int, laboratorio:=false) -> void:
	position=Vector2.ZERO
	arte.limpar()
	mostrar=false
	queue_redraw()
	jogo=Teste.instantiate()
	jogo.set_meta("previa_cap3",true)
	jogo.iniciar_fase=indice+1
	jogo.nivel=nivel
	jogo.teste_gorila=laboratorio and indice==1
	add_child(jogo)
	carregando=false

func retornar() -> void:
	if is_instance_valid(jogo):
		jogo.queue_free()
		jogo=null
	volta.visible=false
	mostrar=true
	queue_redraw()

