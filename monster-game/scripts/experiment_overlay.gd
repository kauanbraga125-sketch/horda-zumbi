class_name HordeExperimentOverlay
extends Node2D
var game
var source := Rect2()
var wallet_target = Vector2.ZERO
var diamond_target := Vector2.ZERO
func _init() -> void: z_index=10
func _draw() -> void:
	if game==null or not visible: return
	if game.screen == "results":
		game.hub.result_ui.paint_overlay(game,self);return
	var p: HordeExperimentPresentation=game.hub.presentation
	var before=game.paint_target;game.paint_target=self
	game.hub.vessel.burst(self, p)
	if p.stage()=="fill":
		var phase=p.portion()
		for i in range(8):
			var t=fposmod(phase*1.4-i*0.11,1.0)
			var inlet: Vector2 = game.hub.vessel.inlet()
			var point = inlet + Vector2(sin(t * PI) * 44.0, -source.size.y * 0.35 * (1.0 - t))
			draw_circle(point,2.0+sin(t*PI)*2.2,Color(0.65,1.0,0.8,sin(t*PI)*0.7))
	if p.stage()=="award":
		var compact := source.size.y < 180.0
		var point := source.get_center() + (Vector2(-112, -source.size.y * 0.25) if compact else Vector2(0, -source.size.y * 0.16))
		game.home_menu.label(game, "NÍVEL %d!" % int(p.current.new_level), point, 25 if compact else 37, game.GOLD, true, 300, true, 3)
		var lines := 0
		for key in ["coins", "eyes"]:
			if int(p.current.get(key, 0)) <= 0:
				continue
			var diamond: bool = key == "eyes"
			var label_text: String = "+" + game.hub.result_ui.amount_text(p.shown_prize(key), diamond)
			var color: Color = Color("dda7ff") if diamond else game.GOLD
			game.home_menu.label(game, label_text, point + Vector2(0, 31 + 24 * lines), 18 if compact else 25, color, true, 300, true, 2)
			lines += 1
		game.hub.result_ui.paint_prize_flight(game, self, p, game.hub.vessel.award_origin(), wallet_target, diamond_target)
	game.paint_target=before
