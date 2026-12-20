extends "res://scripts/game.gd"
## Ensaio da terceira fase. Não carrega nem altera a campanha do jogador.
const RotaTeste = preload("res://scripts/city_story_course.gd")
const LivroTeste = preload("res://scripts/story_campaign.gd")
@export_enum("Leve","Normal","Difícil") var dificuldade:=1
@export_range(1,60) var tamanho_inicial:=10
@export var mostrar_susto:=true

func read_save(_path: String = SAVE_PATH) -> Dictionary:
	return MonsterCatalog.defaults()

func save_game(_path:String=SAVE_PATH) -> bool:
	return true

func _ready() -> void:
	super._ready()
	test_mode=true
	data.areas=[0,MonsterCatalog.CITY_AREA]
	data.owned=[0,1]
	data.cemetery_mission=CemeteryMission.Act.COMPLETE
	data.story.cleared=LivroTeste.CITY_CHAPTER
	data.story.energy=6
	data.story.city_cleared=RotaTeste.ROOFS
	data.story.chapter_pass=LivroTeste.CITY_CHAPTER
	data.story.difficulty=dificuldade
	data.tutorial_complete=true
	story.open(self,LivroTeste.CITY_CHAPTER)
	story.difficulty=dificuldade
	var horda:Array[int]=[]
	for i in tamanho_inicial:horda.append(i%2)
	story.start_chapter(self,LivroTeste.CITY_CHAPTER,horda,RotaTeste.ROOFS)
	if not mostrar_susto:runner.sinal.abertura=0.

