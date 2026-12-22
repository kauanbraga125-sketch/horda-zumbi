extends "res://scripts/game.gd"
@export_range(0,4) var capitulos:=3
var grava:=true
func read_save(_path:String=SAVE_PATH)->Dictionary:return MonsterCatalog.defaults()
func save_game(_path:String=SAVE_PATH)->bool:return grava
func _ready()->void:
	super._ready()
	test_mode=true
	data.areas=[0,1,2] if capitulos>=3 else [0]
	data.owned=[0,1]
	data.cemetery_mission=CemeteryMission.Act.COMPLETE if capitulos>=1 else 0
	data.story.cleared=capitulos
	data.story.energy=2
	data.eyes=18
	data.tutorial_complete=true
	data.levels.horde=2
	story.clear_attempt()
	change_screen("story_map")
