extends HordeGameplayUI

var channel


func ground(g, offset: float, terrain_run: HordeRun = null) -> void:
	if channel == null or terrain_run != null or channel.deck_visibility <= .001:
		super.ground(g,offset,terrain_run)
		return
	if channel.deck_visibility < .97:
		super.ground(g,offset,terrain_run)
	channel.paint_bridge(g.paint_target,offset)
