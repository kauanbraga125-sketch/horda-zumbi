extends SceneTree
## Ensaia a versão F6 sem carregar progresso de campanha.
var falha := false

func _initialize() -> void:
	call_deferred("validar")

func conferir(ok:bool, detalhe:String) -> void:
	if not ok:
		push_error(detalhe)
		falha = true

func tecla(cena, codigo:Key) -> void:
	var e := InputEventKey.new()
	e.keycode = codigo
	e.pressed = true
	cena._unhandled_key_input(e)

func validar() -> void:
	var cena = load("res://tests/assistir_badalada.tscn").instantiate()
	root.add_child(cena)
	cena.set_process(false)
	cena.relogio_audio = false
	conferir(cena.musica.stream.get_length() >= cena.TOTAL + 1, "Margem de áudio")
	conferir(cena.TOTAL == 164.0 and cena.FALAS_TORRE.size() == 51, "Cortes e duração")
	conferir(cena.aviso_lido(86.7)=="" and cena.aviso_lido(91.64)=="BADALO", "Segunda mensagem recebida após o chamado")
	conferir(cena.aviso_lido(95.57)=="BADALO PRES" and cena.aviso_lido(95.61)=="BADALO PRESO", "Letra final antes da fala do Vigia")
	conferir(cena.aviso_lido(81.)=="" and cena.aviso_lido(89.15)=="BAD", "Retorno no tempo durante o código")
	var regra_original: String = ""
	for linha in cena.FALAS:
		if linha[2]=="LIA" and "Quando o sino toca" in linha[3]:
			regra_original = linha[3]
	conferir(regra_original!="" and cena.FALAS_TORRE.any(func(f):return f[2]=="LIA" and f[3]==regra_original), "Mesma regra da estação")
	var fim := 0.
	for fala in cena.FALAS_TORRE:
		conferir(fala[0] >= fim and fala[0] < fala[1] and fala[1] <= cena.TOTAL, "Intervalo de fala")
		conferir(fala[2] in cena.LETRAS, "Cor do nome")
		var linhas := str(fala[3]).split("\n")
		conferir(linhas.size() <= 2, "Máximo de linhas")
		for linha in linhas:
			conferir(cena.fala.get_string_size(linha,HORIZONTAL_ALIGNMENT_LEFT,-1,36 if linhas.size()>1 else 38).x <= 1170, "Largura da legenda "+linha)
		fim = fala[1]
	for k in range(0,12,3):
		var s = cena.SINAIS
		conferir(abs(s[k+1]-s[k]-.41)<.03 and abs(s[k+2]-s[k]-.83)<.03, "Ritmo da engrenagem")
	for nome in cena.sprites:
		conferir(cena.sprites[nome] is Texture2D and cena.sprites[nome].get_width() > 1, "Textura "+nome)
	tecla(cena,KEY_RIGHT)
	tecla(cena,KEY_SPACE)
	conferir(cena.pausado and cena.musica.stream_paused and not cena.advance(8) and cena.t==5, "Pausa")
	tecla(cena,KEY_LEFT)
	tecla(cena,KEY_LEFT)
	conferir(cena.t==0 and cena.musica.stream_paused, "Recuo em pausa")
	tecla(cena,KEY_SPACE)
	tecla(cena,KEY_RIGHT)
	tecla(cena,KEY_R)
	conferir(cena.t==0 and not cena.pausado, "Reinício")
	conferir(not cena.advance(cena.TOTAL-.02) and cena.advance(.03), "Última cartela")
	tecla(cena,KEY_R)
	cena.skip()
	conferir(cena.advance(0) and not cena.musica.playing, "Saída antecipada")
	if not falha:
		print("ABERTURA_F4_OK tempo=",cena.TOTAL," falas=",cena.FALAS_TORRE.size()," texturas=",cena.sprites.size())
	cena.queue_free()
	for i in 4: await process_frame
	quit(1 if falha else 0)
