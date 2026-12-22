extends "res://tests/visitar_mapa.gd"
func _ready()->void:
	super._ready()
	story.start_chapter(self,story.GATE_CHAPTER)
	runner.world_px=340.*30.
	runner.recruits=3
	story.observe(self)
	consume_run_events()
	if screen=="run":finish_run()
