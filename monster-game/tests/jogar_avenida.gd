extends "res://scripts/game.gd"
## Ensaio interativo da Avenida. Abra a cena em tests/ e use F6 no Godot.
## O inspetor escolhe o incidente. Esta cena não lê nem escreve o progresso.
const RouteTrial = preload("res://scripts/avenue_gauntlet.gd")
const CourseTrial = preload("res://scripts/city_story_course.gd")
const BookTrial = preload("res://scripts/story_campaign.gd")
@export_enum("Sorteio", "Apagão", "Ratos", "Trem", "Enchente", "Multidão", "Terremoto") var evento:int = 0
@export_enum("Fácil", "Normal", "Difícil") var dificuldade:int = 1
@export_range(1,60) var tamanho_inicial:int = 15
## 0 sorteia a cada largada. De 1 a 36 repete uma combinação.
@export_range(0,36) var sorteio:int=0
@export var mostrar_abertura := false
@export var testar_maquinista := false

func read_save(_path: String = SAVE_PATH) -> Dictionary:
	return MonsterCatalog.defaults()

func save_game(_path: String = SAVE_PATH) -> bool:
	return true

func _ready() -> void:
	super._ready()
	test_mode=true
	data.areas=[0,MonsterCatalog.CITY_AREA]
	data.owned=[0,1]
	data.cemetery_mission=CemeteryMission.Act.COMPLETE
	data.story.cleared=BookTrial.CITY_CHAPTER
	data.story.energy=6
	data.story.city_cleared=CourseTrial.AVENUE
	data.story.difficulty=dificuldade
	data.story.chapter_pass=BookTrial.CITY_CHAPTER
	data.tutorial_complete=true
	testar_maquinista=testar_maquinista or "--coruja" in OS.get_cmdline_user_args()
	if testar_maquinista:
		data.bird_access=true
		data.bird_copies.maquinista=1
		data.bird_discovered.maquinista=true
		data.bird_equipped_slots=["maquinista",""]
		data.bird_equipped="maquinista"
	var chosen:String=RouteTrial.EVENTS[evento-1] if evento>0 else ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--evento="):chosen=arg.trim_prefix("--evento=")
	story.open(self,BookTrial.CITY_CHAPTER)
	story.preview_event=chosen
	story.preview_draw=sorteio
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sorteio="):story.preview_draw=int(arg.trim_prefix("--sorteio="))
	var formation:Array[int]=[]
	for n in tamanho_inicial:formation.append(n%2)
	story.start_chapter(self,BookTrial.CITY_CHAPTER,formation,CourseTrial.AVENUE)
	if not mostrar_abertura and screen=="avenue_scene":perform_action("avenue_skip")
	var mix=runner.pursuit.extra.mix
	print("SORTEIO ",mix.number," ",mix.road," ",mix.water)
	print("AVENIDA_ENSAIO  evento=",runner.pursuit.extra.choice,"  ave=",runner.bird.id,"  fase=",story.city_attempt+1,"  perfil temporário")

