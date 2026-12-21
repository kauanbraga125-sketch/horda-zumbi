extends "res://scripts/game.gd"
## F6 nesta cena testa a fábrica sem carregar o save do jogador.
@export_range(1,3) var iniciar_fase := 1
@export_enum("Leve","Normal","Difícil") var nivel := 1
@export var pular_dialogo := false
@export var teste_gorila := false
func read_save(_path: String = SAVE_PATH) -> Dictionary:
	var perfil := MonsterCatalog.defaults()
	perfil.audio = DisplayServer.get_name() != "headless"
	return perfil
func save_game(_path: String = SAVE_PATH) -> bool:
	return true
func _ready() -> void:
	super._ready()
	test_mode = true
	data.areas = [0,1]
	data.owned = [0,1]
	data.story.cleared = 2
	data.story.city_cleared = 4
	data.cemetery_mission = CemeteryMission.Act.COMPLETE
	if teste_gorila:
		iniciar_fase = 2
		data.story.industrial_tunnel = 4
	data.story.industrial_done = iniciar_fase - 1
	data.story.energy = 6
	data.tutorial_complete = true
	StoryCampaign.Fabrica.migrar(data)
	story.open(self,2)
	story.difficulty = nivel
	story.start_chapter(self,2)
	if teste_gorila:
		# Apenas na cena de teste. O gerador de obstáculos e a velocidade
		# continuam usando o túnel 05 da campanha.
		var f = runner.fabrica
		f.pontos[1] = 2
		f.fundo = 4
		f.visitados = 5
		f._anterior = 3
		f.cortar(f.Tomada.MACACO)
	if pular_dialogo: runner.fabrica.cinema(self,0,true)
	if DisplayServer.get_name() == "headless":
		for p in sound.get_children():
			if p is AudioStreamPlayer: p.stop()

func perform_action(action: String) -> void:
	if has_meta("previa_cap3"):
		var menu := action in ["story_stop", "home", "story_open", "story_free_play"]
		var fim: bool = screen == "story_result" and (action == "back" or (action == "story_continue" and story.outcome.get("won",false)))
		if menu or fim:
			get_parent().call_deferred("retornar")
			return
	super.perform_action(action)

