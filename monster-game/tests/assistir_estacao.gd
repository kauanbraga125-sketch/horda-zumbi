extends "res://scripts/estacao_final.gd"
## F6 • Mesmo epílogo da campanha, em isolamento. Nunca abre o save.
## Espaço pausa, ← e → saltam cinco segundos, R reinicia, Esc sai.
func _ready() -> void:
	var art = ARTE.new()
	var cenario = preload("res://scripts/cemetery_scenery.gd").new()
	for id in ["reacao","boia","apito","postes","destroco","pecas-vigia"]:
		art.tex[id] = ARTE.picture(id)
	art.tex["esteira-de-espuma"] = cenario.landscape(ARTE.CST+"esteira-de-espuma")
	art.van.chassis = cenario.landscape(ARTE.TRUCK.ART+"caminhonete-carroceria")
	art.van.wheel = cenario.landscape(ARTE.TRUCK.ART+"caminhonete-roda")
	art.van.lights = cenario.landscape(ARTE.TRUCK.ART+"farol-na-chuva")
	art.van.exhaust = cenario.landscape(ARTE.TRUCK.ART+"vapor-da-arrancada")
	art.van.midnight_art.clock = cenario.landscape("historia/ultima-badalada/relogio-de-painel")
	_preparar(art)
	clip = Clip.ESTACAO
	area = get_viewport_rect().grow(2048)
	musica = AudioStreamPlayer.new()
	add_child(musica)
	musica.stream = trilha()
	musica.play()
	relogio_audio = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func _process(delta:float) -> void:
	if advance(delta): get_tree().quit()

func _unhandled_key_input(e:InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo: return
	match e.keycode:
		KEY_ESCAPE:
			get_tree().quit()
			return
		KEY_SPACE:
			pausado = not pausado
			musica.stream_paused = pausado
			return
		KEY_LEFT: t = maxf(0,t-5)
		KEY_RIGHT: t = minf(DURACAO,t+5)
		KEY_R: t = 0
		_: return
	musica.play(t)
	musica.stream_paused = pausado
	queue_redraw()
