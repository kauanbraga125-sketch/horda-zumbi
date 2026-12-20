extends "res://scripts/badalada_abertura.gd"
## F6 • Mesma abertura da campanha, em isolamento. Nunca abre o save.
## Espaço pausa, ← e → saltam cinco segundos, R reinicia, Esc sai.
func _ready() -> void:
	montar()
	clip = Clip.BADALADA
	centralizar()
	get_viewport().size_changed.connect(centralizar)
	musica = AudioStreamPlayer.new()
	add_child(musica)
	musica.stream = trilha()
	musica.play()
	relogio_audio = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func centralizar() -> void:
	var tamanho := get_viewport_rect().size
	position = (tamanho - SIZE) * .5
	area = Rect2(-position,tamanho)
	queue_redraw()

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
		KEY_RIGHT: t = minf(TOTAL,t+5)
		KEY_R: t = 0
		_: return
	musica.play(t)
	musica.stream_paused = pausado
	queue_redraw()
