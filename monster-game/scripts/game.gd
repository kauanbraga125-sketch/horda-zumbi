extends Node2D

const ForegroundOutline = preload("res://scripts/foreground_outline.gd")

const SAVE_PATH = "user://noite-da-horda.json"
const CREAM = Color("fff1d3")
const GOLD = Color("ffc66a")
const MINT = Color("9ce4c7")
const PLUM = Color("35213f")
const CORAL = Color("ee917e")
const CAMERA_BASE_ZOOM = 1.32 / 0.95
const CAMERA_TRANSFORM_ZOOM = 1.42 / 0.95
const CAMERA_ANCHOR = Vector2(360, 610)
const CAMERA_MIN_ZOOM = 0.9 / 0.95


const MOTORCYCLE_RIDER_SEAT_OFFSET = Vector2(9.0, -18.0)
const BillVaultArt = preload("res://scripts/bill_cofre_arte.gd")
const BillScenes = preload("res://scripts/bill_aparicoes.gd")
const BaraoPurchaseArt = preload("res://scripts/barao_suborno_arte.gd")
const CityStoryArt = preload("res://scripts/city_story_art.gd")

var industria = preload("res://scripts/industria/arte.gd").new()
var hub = HordeHub.new()
var prepare_ui = preload("res://scripts/prepare_ui.gd").new()
var awakening_view := preload("res://scripts/awakening_visual.gd").new()
var scrap_view := preload("res://scripts/scrap_jackpot_view.gd").new()
var bone_view := preload("res://scripts/bone_spring_view.gd").new()
var titan_view := preload("res://scripts/patchwork_titan_view.gd").new()
var gravewing_view := preload("res://scripts/gravewing_view.gd").new()
var webbound_view := preload("res://scripts/webbound_view.gd").new()
var underbite_view := preload("res://scripts/underbite_view.gd").new()
var grinder_view := preload("res://scripts/grave_grinder_view.gd").new()
var unleashed_view := preload("res://scripts/horde_unleashed_view.gd").new()
var reliquary_view := preload("res://scripts/mystery_reliquary_view.gd").new()
var pit_view := preload("res://scripts/pit_view.gd").new()
const StoryCampaign = preload("res://scripts/story_campaign.gd")
const CampaignEconomy = preload("res://scripts/campaign_economy.gd")
var vigia_diaria:=preload("res://scripts/vigia_diaria.gd").new()
var story := StoryCampaign.new()
var story_view := preload("res://scripts/story_view.gd").new()
var story_map := preload("res://scripts/story_map.gd").new()
const CemeteryMission = preload("res://scripts/cemetery_mission.gd")
var cemetery_view := preload("res://scripts/cemetery_mission_view.gd").new()
var cemetery_tomb_scene := preload("res://scripts/cemetery_rescue.gd").new()
var cemetery_coveiro_scene := preload("res://scripts/cemetery_coveiro_scene.gd").new()
var cemetery_victory_scene := preload("res://scripts/cemetery_victory_scene.gd").new()
var city_arrival := preload("res://scripts/city_arrival.gd").new()
var city_chase := preload("res://scripts/city_chase.gd").new()
const AvenueScene := preload("res://scripts/avenue_scene.gd")
var avenue_scene: AvenueScene
var revisitando_portao:=false
var city_tunnel_scene := preload("res://scripts/city_tunnel_scene.gd").new()
var coveiro_battle := preload("res://scripts/coveiro_battle.gd").new()
var cemetery_save_pending := false
var cemetery_reward := Vector2i.ZERO
var codex = HordeCodex.new()
var revive_used = false
var revive_offered = false
var art = HordeArt.new()
var actor = HordeActor.new(art)
var scenery = HordeScene.new(art, actor)
var effects = HordeEffects.new()
var shield_art = preload("res://scripts/run_shield_art.gd").new()
var passenger_captures = HordeVehicleCaptures.new()
var panel_styles: Dictionary = {}
var market_layout_size = Vector2(-1, -1)
var last_stats: Dictionary = {}
var mission_born_stats: Dictionary = {}
var trail_tick = 0.0
var voice_tick = 0.0
var reward_rng = RandomNumberGenerator.new()
var run_settled = false
var run_report: Dictionary = {}
var run_mission_report: Dictionary = {"points":0,"coins":0,"bonuses":0,"eyes":0}
var run_ritual_reports: Array[Dictionary] = []
var result_time = 0.0
var result_level = 1
var ritual_view: Dictionary = {}
var ritual_time = 4.0
var ritual_particle_tick = 0.0
var ritual_reward_played = false
var coin_pulse = 0.0
var perfect_left = 0.0
var intro_left = 0.0
var intro_canvas: Node2D
var shop_canvas: Node2D
var shop_dialog = preload("res://scripts/shop_dialog.gd").new()
var run_intro = preload("res://scripts/run_intro.gd").new()
var adventure_art = preload("res://scripts/adventure_art.gd").new()
var sound: HordeSound
var runner = preload("res://scripts/rabisco/corrida_tita.gd").new()
var special_birds = preload("res://scripts/special_birds.gd").new()
var data: Dictionary = MonsterCatalog.defaults()
var screen = "home"
var ui_time = 0.0
var buttons: Array[Dictionary] = []
var jump_held = false
var jump_touches: Dictionary = {}
var fly_panic_until: float = -1.0
var toast = ""
var toast_left = 0.0
var shake = 0.0
var quake_left = 0.0
var backup_preview: Dictionary = {}
var flash = 0.0
var end_delay = -1.0
var last_save = 0.0
var run_challenges: Array[String] = []
var previous_page = "home"
var test_mode = false
var capture_mode = false
var capture_freeze = false
var pressed_button = ""
var paint_target: Node2D
var world_canvas: Node2D
var cemetery_arrival_layer: CanvasGroup
var cemetery_arrival_canvas: Node2D
var goteira_view = preload("res://scripts/goteira_view.gd").new()
var cinema_view = preload("res://scripts/cinema_view.gd").new()
var layout_origin = Vector2.ZERO
var camera_zoom = CAMERA_BASE_ZOOM
var ui_effects = HordeEffects.new()
var selected_power = 3
var home_menu = HordeHomeMenu.new()
var market = HordeMarket.new()
var settings_from = "home"
var slider_channel = ""
var camera_focus = 0.0
var camera_ground_shift = 0.0
var camera_sewer_pan = 0.0
var frozen_world_time = 0.0
var foreground_canvas: Node2D
var sewer_background_canvas: Node2D
var gallery_canvas: Node2D
var sewer_street_canvas: Node2D
var sewer_street_clip: Control
var market_clip: Control
var market_canvas: Node2D
var views = HordeViews.new()
var gameplay_ui = HordeGameplayUI.new()
var torre := preload("res://scripts/torre.gd").new()
var paisagem_livre := preload("res://scripts/cidade_paisagem.gd").new()
var telhados := preload("res://scripts/sinal_arte.gd").new()
var analytics = HordeAnalytics.new()
var pages = HordePages.new()
var credits_from = "help"
var result_full_flash = 0.0
var market_touch = -999
var market_touch_start = Vector2.ZERO
var market_touch_last = Vector2.ZERO
var market_touch_moved = false
var market_touch_action = ""
var lab_delay = HordeTuning.FOLLOWER_DELAY_STEP
var lab_hitboxes = false
var sprite_subject = 0
var sprite_state = 0
var sprite_npcs = false
var sprite_clock = 0.0
var sprite_paused = false
var sprite_preview_from_state: String = ""
var sprite_preview_from_clock: float = 0.0
var item_lab = preload("res://scripts/item_lab.gd").new()
var birds_ui = preload("res://scripts/birds_ui.gd").new()

var fly_visual_states: Dictionary = {}
var crowd_drawn = 0
var lab_active = false
var lab_count = 36
var lab_sky_count = 6
var lab_stage = 3
var lab_kind = "bomb"
var lab_data: Dictionary = {}
var lab_context: Dictionary = {}
var lab_saved_runner: HordeRun
const LAB_KINDS = ["sky", "sewer", "harvester", "spectral", "bomb", "air_bomb", "mixed", "gap", "collapse", "car", "helicopter", "tank", "convoy", "vehicles", "combined", "collision", "sprites", "npcs", "powers"]
const LAB_LABELS = ["SUBIDA • CÉU SOMBRIO", "ESGOTO • FUGA DE JET SKI", "CAÇADOR NOTURNO", "MANTO ESPECTRAL", "BOMBAS TERRESTRES", "BOMBAS AÉREAS", "BOMBAS MISTAS", "BURACOS EM SEQUÊNCIA", "CHÃO QUE CAI", "TRÂNSITO HOSTIL", "HELICÓPTEROS", "TANQUES DO EXÉRCITO", "VEÍCULOS + HELICÓPTERO", "INFECÇÃO NOS VEÍCULOS", "DESAFIOS COMBINADOS", "COLISÕES E SUPERFÍCIES", "SPRITES DOS MONSTROS", "SPRITES DOS NPCs", "PODERES E PROTEÇÃO"]

func _ready() -> void :
	home_menu.attach(self)
	market.ambience.attach(self)
	market.accessories_view.attach(self)
	story_map.attach(self)
	Engine.max_fps = 60
	paint_target = self
	world_canvas = Node2D.new();world_canvas.z_index = -1
	add_child(world_canvas);world_canvas.draw.connect(paint_world)
	cemetery_arrival_layer = CanvasGroup.new()
	cemetery_arrival_layer.z_index = 2
	cemetery_arrival_layer.hide()
	add_child(cemetery_arrival_layer)
	cemetery_arrival_canvas = Node2D.new()
	cemetery_arrival_layer.add_child(cemetery_arrival_canvas)
	cemetery_arrival_canvas.draw.connect(paint_cemetery_arrival)
	sewer_background_canvas = Node2D.new();sewer_background_canvas.z_index = -1;world_canvas.add_child(sewer_background_canvas)
	var sewer_material = ShaderMaterial.new();sewer_material.shader = preload("res://scripts/sewer_bridge.gdshader");sewer_background_canvas.material = sewer_material
	sewer_background_canvas.draw.connect(paint_sewer_background);sewer_background_canvas.visible = false
	# A parede, o cabo e os encontros de fundo saem juntos na subida.
	gallery_canvas = Node2D.new()
	gallery_canvas.z_index = -1
	world_canvas.add_child(gallery_canvas)
	gallery_canvas.draw.connect(paint_gallery)
	gallery_canvas.hide()
	sewer_street_clip = Control.new();sewer_street_clip.z_index = -2;sewer_street_clip.clip_contents = true;sewer_street_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE;world_canvas.add_child(sewer_street_clip)
	sewer_street_canvas = Node2D.new();sewer_street_clip.add_child(sewer_street_canvas);sewer_street_canvas.draw.connect(paint_sewer_street)
	awakening_view.attach(self)
	foreground_canvas = Node2D.new();world_canvas.add_child(foreground_canvas);foreground_canvas.draw.connect(paint_foreground)
	var foreground_material := ShaderMaterial.new()
	foreground_material.shader = preload("res://scripts/foreground.gdshader")
	foreground_canvas.material = foreground_material
	foreground_canvas.set_meta(ForegroundOutline.ENABLED, true)
	pit_view.attach(self)
	city_arrival.attach(self)
	goteira_view.attach(self)
	market_clip = Control.new();market_clip.z_index = 3;market_clip.position = Vector2(339, 179);market_clip.size = Vector2(853, 435)
	market_clip.clip_contents = true;market_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE;market_clip.visible = false;add_child(market_clip)
	market_canvas = Node2D.new();market_canvas.position = - market_clip.position;market_clip.add_child(market_canvas)
	market_canvas.draw.connect(paint_market_rows)
	birds_ui.attach(self)
	item_lab.attach(self)
	configure_layout()
	reward_rng.randomize()
	test_mode = "--self-test" in OS.get_cmdline_user_args()
	capture_mode = "--space-test" in OS.get_cmdline_user_args() or "--sprite-preview" in OS.get_cmdline_user_args() or "--rig-preview" in OS.get_cmdline_user_args() or "--v7-preview" in OS.get_cmdline_user_args() or "--capture" in OS.get_cmdline_user_args() or "--motion-preview" in OS.get_cmdline_user_args() or "--menu-preview" in OS.get_cmdline_user_args()
	if not test_mode and not capture_mode:
		data = read_save()
	sound = HordeSound.new()
	add_child(sound)
	sound.set_mix(data.audio_levels)
	sound.set_enabled(bool(data.audio))
	sound.set_music("moon_menu");sound.set_menu(true)
	intro_canvas = Node2D.new();world_canvas.add_child(intro_canvas);intro_canvas.z_index = 2
	run_intro.attach(self,intro_canvas)
	shop_canvas = Node2D.new();shop_canvas.z_index = 90;add_child(shop_canvas)
	shop_canvas.draw.connect(func():
		var old = paint_target
		paint_target = shop_canvas
		shop_dialog.paint(self)
		market.paint_discovery(self)
		paint_target = old)
	if not test_mode and not capture_mode and int(data.active_souls) > 0:
		HordeProgress.settle(data, int(data.active_souls), reward_rng);save_game()
	if not test_mode and not capture_mode: begin_ritual()
	if test_mode: call_deferred("run_tests")
	elif "--sprite-preview" in OS.get_cmdline_user_args(): call_deferred("preview_sprite")
	elif "--rig-preview" in OS.get_cmdline_user_args(): call_deferred("preview_rig")
	elif "--v7-preview" in OS.get_cmdline_user_args(): call_deferred("preview_v7")
	elif "--menu-preview" in OS.get_cmdline_user_args(): call_deferred("capture_menu_preview")
	elif "--motion-preview" in OS.get_cmdline_user_args(): call_deferred("motion_preview")
	elif "--space-test" in OS.get_cmdline_user_args(): pass
	elif capture_mode: call_deferred("capture_preview")
	if not test_mode and not capture_mode and not data.get("bird_pending",{}).is_empty(): call_deferred("resume_bird_receipt")

func resume_bird_receipt() -> void:
	if screen=="home": birds_ui.open(self)

func _process(dt: float) -> void :
	shop_dialog.update(dt)
	if is_instance_valid(shop_canvas):shop_canvas.queue_redraw()
	if not capture_freeze: birds_ui.update(self,dt)
	if screen == "sprite_lab" and not sprite_paused: sprite_clock += dt
	if screen == "item_lab": item_lab.update(dt)
	if screen == "prepare" and not capture_freeze: prepare_ui.update(self, dt)
	home_menu.set_visible(screen == "home")
	configure_layout()
	run_intro.sync(self)
	world_canvas.queue_redraw();foreground_canvas.queue_redraw()
	awakening_view.sync(self)
	if capture_freeze:
		goteira_view.sync(self)
		cinema_view.sync(self)
		queue_redraw()
		return
	if not capture_freeze: ui_time += dt
	story_view.update_result(self, dt)
	if screen in ["story_map", "story_opening", "cemetery_tomb_intro"]: story_map.update(self, dt)
	if screen == "cemetery_tomb_scene" and cemetery_tomb_scene.update(dt):
		complete_cemetery_tomb_scene()
	if screen == "cemetery_coveiro_scene":
		if cemetery_coveiro_scene.update(self, dt):
			complete_cemetery_coveiro_scene()
		else:
			scenery.update(dt, runner)
			effects.update(dt, runner.speed)
	elif screen == "cemetery_victory_scene":
		if cemetery_victory_scene.update(self, dt):
			complete_cemetery_victory_scene()
		else:
			scenery.update(dt, runner)
			effects.update(dt, 0.0)
	elif screen == "city_arrival_scene" and city_arrival.update(self, dt):
		complete_city_arrival()
	elif screen == "avenue_scene" and avenue_scene.advance(dt):
		if avenue_scene.clip==AvenueScene.Clip.PORTAO:
			var dest:="story_map" if revisitando_portao else "story_result"
			revisitando_portao=false
			change_screen(dest)
			return
		var closing := avenue_scene.clip == AvenueScene.Clip.ESTACAO
		if closing: sound.play("challenge")
		change_screen("story_result" if closing else "run")
	elif screen == city_tunnel_scene.SCREEN and city_tunnel_scene.update(self, dt):
		if city_tunnel_scene.revealing:
			sound.play("challenge")
			change_screen("story_result")
		else:
			change_screen("run")
	elif screen == city_chase.SCREEN and city_chase.update(self, dt):
		data.story.city_chase_seen = true
		data.story.city_chase_revision = city_chase.REVISION
		save_game()
		camera_zoom = minf(camera_zoom, city_chase.road_zoom_limit(full_rect().end.x - CAMERA_ANCHOR.x))
		change_screen("run")
	codex.update(self,dt)
	hub.update(self, dt)
	market_clip.visible = screen == "market" and market.category < 3
	market.sync_backdrop(self)
	if market_clip.visible: market_canvas.queue_redraw()
	toast_left = maxf(0, toast_left - dt)
	shake = maxf(0, shake - dt * 20)
	if screen == "run" and quake_left > 0.0:
		quake_left = maxf(0.0, quake_left - dt)
		shake = maxf(shake, 2.8)
	flash = maxf(0, flash - dt * 1.7)
	coin_pulse = maxf(0, coin_pulse - dt * 4)
	if screen == "run": perfect_left = maxf(0,perfect_left-dt)
	position = layout_origin + (Vector2(sin(ui_time * 83), cos(ui_time * 71)) * shake * 0.45 if screen == "run" else Vector2.ZERO)
	if screen == "run" and not capture_freeze and intro_left <= 0 and not torre.ativo():
		shield_art.update(runner,dt)
		update_run_visuals(dt)
	if screen == "home": update_rewards(dt)
	if end_delay >= 0:
		end_delay -= dt
		if end_delay < 0: change_screen("developer" if lab_active else "results")
	goteira_view.sync(self)
	cinema_view.sync(self)
	queue_redraw()

func _physics_process(dt: float) -> void :
	if screen != "run": return
	if runner.fabrica.cena != 0:
		if not capture_freeze: runner.fabrica.cinema(self, dt)
		return
	if capture_freeze:
		special_birds.tick_frozen_rabisco(dt)
		return
	if torre.ativo():
		torre.avancar(self,dt)
		return
	if torre.ligada:
		torre.total+=dt
		torre.t+=dt
		torre.tempo+=dt
		torre.dano=maxf(.0,torre.dano-dt)
	if runner.sinal.abertura>0.:
		telhados.avancar_intro(self,dt)
		return
	if intro_left > 0.0:
		run_intro.advance(self,minf(intro_left,dt))
		intro_left = maxf(0.0,intro_left-dt)
		if intro_left < .00001:
			intro_left = 0.0
			run_intro.sync(self)
		return
	if run_intro.active:
		run_intro.sync(self)
	var held: bool = special_birds.before_step(dt,jump_held)
	var world_step: float = special_birds.rabisco_track_step(dt)
	if world_step > 0.0:
		var before: float = runner.elapsed
		var before_world: float = runner.world_px
		runner.advance(world_step, held)
		if vigia_diaria.ativa:vigia_diaria.passo(self)
		if runner.is_story_course() and runner.area() == MonsterCatalog.VALE_ANOMALIAS:
			art.vale.play_story_cues(sound, before_world, runner)
		if fighting_coveiro() and not runner.dead and runner.elapsed > before:
			coveiro_battle.advance(self, runner.elapsed - before)
	update_camera(dt)
	special_birds.after_step(dt)
	bone_view.track_steps(runner, sound)
	if runner.is_story_course(): story.observe(self)
	elif not lab_active and not runner.cemetery_mission.active(): analytics.sample(runner)
	consume_run_events()
	var p = runner.pursuit
	if screen=="run" and p.active and not p.roadblock_shown and runner.world_px>=p.first_drop-125.0 and not runner.dead:
		p.roadblock_shown = true
		show_avenue(AvenueScene.Clip.BLOQUEIO)
	if not runner.cemetery_mission.active() and not runner.is_story_course(): check_challenges()
	last_save += dt
	if last_save > 12:
		last_save = 0
		save_game()

func liquidar_portao(vitoria:bool, acertos:int)->void:
	if revisitando_portao or not story.active() or story.attempt!=story.GATE_CHAPTER:return
	story.reached_goal=vitoria
	run_report=HordeProgress.settle(data,runner.souls,reward_rng,false)
	story.settle(self)
	story.outcome["golpes_portao"]=acertos

func rever_portao()->void:
	if screen!="story_map" or int(data.story.cleared)<=story.GATE_CHAPTER:return
	revisitando_portao=true
	story_map.notice=story_map.Notice.NONE
	show_avenue(AvenueScene.Clip.PORTAO)

func show_avenue(part: int) -> void:
	match part:
		AvenueScene.Clip.PORTAO: avenue_scene=preload("res://scripts/portao_final.gd").new()
		AvenueScene.Clip.ESTACAO: avenue_scene = preload("res://scripts/estacao_final.gd").new()
		AvenueScene.Clip.BADALADA: avenue_scene = preload("res://scripts/badalada_abertura.gd").new()
		_: avenue_scene = AvenueScene.new()
	add_child(avenue_scene)
	avenue_scene.begin(self,part)
	change_screen("avenue_scene")

func change_screen(next: String) -> void :
	if screen=="avenue_scene" and next!="avenue_scene" and is_instance_valid(avenue_scene):
		avenue_scene.hide()
		avenue_scene.queue_free()
		avenue_scene = null
	if screen == "results" and next != "results": hub.result_ui.leave(self, next != "graves")
	if next == "prepare": prepare_ui.enter(self, screen == "market")
	if next in ["home", "results", "developer"]: passenger_captures.clear()
	market_touch = -999
	market_touch_action = ""
	if next in ["pause", "results", "story_result", "cemetery_result"] and screen == "run": frozen_world_time = ui_time
	if next in ["home", "missions", "results"]: begin_ritual()
	if next == "results":
		result_time = 0;result_full_flash = 0;result_level = int(run_report.get("old_level", data.player_level))
	sound.set_jar(false)
	torre.soltar()
	screen = next
	if next in ["story", "story_result", "cemetery_result"]:
		story_view.enter(self)
	if next != "birds": birds_ui.hide_collection()
	story_map.set_screen(self)
	special_birds.sync_visibility(next)
	cinema_view.sync(self)
	if next == "results": hub.result_ui.enter(self)
	home_menu.set_visible(next == "home")
	market_clip.visible = next == "market" and market.category < 3
	item_lab.set_visible(next == "item_lab")
	buttons.clear()
	pressed_button = ""
	jump_touches.clear()
	jump_held = false
	if next == "story_opening":
		sound.set_music(story_map.opening.MUSIC)
	elif next == "cemetery_tomb_intro":
		sound.set_music(story_map.tomb_intro.MUSIC)
	elif next == "cemetery_tomb_scene":
		sound.set_music(cemetery_tomb_scene.music_key)
	elif next == "cemetery_coveiro_scene":
		sound.set_music(cemetery_coveiro_scene.MUSIC)
	elif next == "cemetery_victory_scene":
		sound.set_music(cemetery_victory_scene.MUSIC)
	elif next == "city_arrival_scene":
		sound.set_music(city_arrival.MUSIC)
	elif next == "avenue_scene":
		avenue_scene.music(sound)
	elif next in ["run","pause"] and torre.ativo():
		sound.set_music(torre.trilha)
	elif next == city_chase.SCREEN:
		sound.set_music(city_chase.MUSIC)
	elif next == city_tunnel_scene.SCREEN:
		sound.set_music(city_tunnel_scene.MUSIC)
	else:
		sound.set_music(sound.course_music(runner) if next in ["run", "pause"] or (next == "settings" and settings_from == "pause") else "moon_menu")
	sound.set_menu(next == "home")
	sound.set_area(runner.area(), next == "run" and not runner.dead and not torre.ativo())
	sound.update_course(runner, next == "run" and not runner.dead and not torre.ativo())
	configure_layout();world_canvas.queue_redraw()
	market.sync_backdrop(self)
	queue_redraw()

func start_run(starting_area: int = 0, cemetery_story := false, chapter: Dictionary = {},
		arriving_horde: Array[int] = [], city_opening := false, desafio_diario:=false) -> void :
	vigia_diaria.limpar()
	paisagem_livre.liberar()
	industria.limpar()
	var story_run := not chapter.is_empty()
	var cemetery_act := int(chapter.get("cemetery_mission", -1))
	var prepared_items: Array = data.prepared_items.duplicate()
	var active_items: Dictionary = {} if story_run or desafio_diario else HordeMeta.take_prepared_inventory(data)
	if cemetery_story and active_items.erase("double_horde"):
		data.prepared_items.append("double_horde")
	# Activation already paid for these items. Persist their handoff before play.
	if not active_items.is_empty() and not save_game():
		data.prepared_items.assign(prepared_items)
		show_toast("NÃO FOI POSSÍVEL SALVAR. TENTE COMEÇAR NOVAMENTE.")
		return
	if not story_run: story.clear_attempt()
	special_birds.close()
	passenger_captures.clear()
	reliquary_view.reset()
	fly_visual_states.clear()
	fly_panic_until = -1.0
	camera_focus = 0;camera_zoom = CAMERA_BASE_ZOOM;camera_ground_shift = 0;camera_sewer_pan = 0
	revive_used = false;revive_offered = false
	run_settled = false;run_report = {};data.active_souls = 0
	run_mission_report = {"points":0,"coins":0,"bonuses":0,"eyes":0}
	run_ritual_reports.clear();hub.result_ui.reset()
	var upgrades: Dictionary = data.levels
	if cemetery_story:
		upgrades = upgrades.duplicate()
		upgrades.horde = 2 if cemetery_act >= 0 else 0
	elif story_run:
		upgrades = upgrades.duplicate()
		upgrades.horde = arriving_horde.size() - 1 if not arriving_horde.is_empty() else maxi(2, int(upgrades.horde))
	var course := chapter.duplicate()
	if desafio_diario:course.vigia_diaria=true
	if cemetery_story:
		course.cemetery_layout = true
	elif not story_run and not data.cemetery_scenarios.is_empty():
		course.cemetery_scenarios = data.cemetery_scenarios
	if not story_run and not cemetery_story and MonsterCatalog.CITY_AREA in data.areas:
		course.city_scenarios = data.get("city_scenarios", [])
	if not story_run and not cemetery_story and 2 in data.areas:
		course.industrial_scenarios = data.get("industrial_scenarios", [])
	var travel_with_skeleton := cemetery_story and cemetery_act in [CemeteryMission.Act.ESCAPE, CemeteryMission.Act.COVEIRO, CemeteryMission.Act.TUNNEL]
	var starter := 0 if cemetery_story else int(data.get("skin", 0))
	if not arriving_horde.is_empty():
		starter = arriving_horde[0]
	runner.start(upgrades, int(course.get("seed", 0)), starter, data.areas, data.owned, data.power_owned,
		data.power_levels, starting_area, course)
	# Só limita ofertas aleatórias. A missão do trampolim ensina o voo antes da liberação.
	runner.sewer.encounter.voo_livre = story_run or StoryCampaign.Fabrica.pode_voar(data)
	if runner.is_story_course() and runner.area() == MonsterCatalog.VALE_ANOMALIAS:
		art.vale.prepare_story()
	if travel_with_skeleton and not runner.members.is_empty():
		runner.members[0].kind = 1
	for index in arriving_horde.size():
		runner.members[index].kind = arriving_horde[index]
	shield_art.reset()
	runner.active_cosmetics = data.get("active_cosmetics", []).duplicate()
	runner.bird.configure(data)
	runner.configure_items(active_items, not desafio_diario and reward_rng.randf() < HordeMeta.EYE_RUN_CHANCE)
	runner.tutorial_enabled = not story_run and not bool(data.tutorial_complete) and int(data.runs) == 0
	if not story_run:
		if not lab_active and not test_mode and not capture_mode: analytics.begin_run(runner, upgrades)
		data.tutorial_complete = true
		save_game()
	effects.clear();ui_effects.clear()
	scrap_view.reset()
	bone_view.reset()
	titan_view.reset()
	scenery.reset();voice_tick = 1.8
	run_challenges.clear()
	last_stats = {};mission_born_stats.clear()
	trail_tick = 0
	end_delay = -1
	toast_left = 0
	last_save = 0
	perfect_left = 0
	city_tunnel_scene.reset()
	var opens_city := city_chase.prepare(self, city_opening)
	intro_left = 0.0 if cemetery_story or not arriving_horde.is_empty() or opens_city else run_intro.DURATION
	if runner.fabrica.ativo: intro_left = 0.0
	if runner.pursuit.active:
		intro_left = 0.0
		city_chase.rear_pan = 218.0
		camera_zoom = 1.04
	torre.preparar(self,chapter)
	if runner.sinal.ativo:
		intro_left=0.
		telhados.preparar(self)
	if fighting_coveiro():
		coveiro_battle.load_art(scenery.cemetery_art)
		cemetery_victory_scene.load_art(self)
		coveiro_battle.start(self, bool(chapter.get("coveiro_retry", false)))
	change_screen(city_chase.SCREEN if opens_city else "run")
	special_birds.begin(self)
	if runner.pursuit.active: show_avenue(AvenueScene.Clip.APITO)
	elif chapter.get("badalada",false):
		intro_left = 0.
		show_avenue(AvenueScene.Clip.BADALADA)
	if opens_city:
		special_birds.sync_visibility(screen)
	if intro_left > 0.0:
		run_intro.begin(self)

func consume_run_events() -> void :
	var save_after_events = false
	var soul_sound_played = false
	for e in runner.drain_events():
		if not runner.is_story_course() and not runner.cemetery_mission.active() and not lab_active and not test_mode and not capture_mode: analytics.record_event(runner, e)
		var point = Vector2(float(e.get("x", HordeRun.ANCHOR)), float(e.get("y", HordeRun.FLOOR)))
		match e.type:
			"industrial_alert": sound.play("tunnel",-17)
			"industrial_ready": sound.play("guard",-13)
			"industrial_hit":
				sound.play("challenge",-10)
				if e.get("gaiola",false):
					sound.play("metal_push",-13)
				else:
					effects.ring(point, MINT)
					effects.spark(point, GOLD, 16)
			"industrial_miss": sound.play("ui_denied", -13)
			"avenue":
				match e.cue:
					"tropeco":
						sound.play("car_crash",-16)
						shake = 4.0
					"freio": sound.play("metal_push",-17)
					"soltou": sound.play("metal_push",-10)
					"quique": sound.play("car_crash",-21)
					"limpo": sound.play("coin",-16)
					"impulso": sound.play("perk",-13)
					"volta","buzina": sound.play("car_horn",-6)
					"perto": sound.play("car_horn",-16)
			"telhado_som":
				sound.play(e.clip if e.clip=="metal_push" else "sinal_"+str(e.clip),-9.)
			"city_signal":
				effects.spark(point, runner.story_course.tint, 22)
				effects.ring(point, runner.story_course.tint)
				sound.play("space_energy", -12)
			"city_cargo_launch":
				sound.play("metal_push", -18)
			"city_cargo_bounce":
				var heavy: bool = e.item == "heavy"
				effects.dust(point, 13 if heavy else 7)
				sound.play("metal_push" if heavy else "bone_clack", -15 if heavy else -17)
				if heavy:
					shake = maxf(shake, 2.2)
			"city_cargo_break":
				effects.cargo_debris(point, float(e.size), float(e.angle), float(e.floor_y))
				sound.play("smash", -17)
				shake = maxf(shake, 1.6)
			"city_cargo_bomb_land":
				effects.dust(point, 6)
				sound.play("metal_push", -17)
			"city_cargo_explode":
				effects.explosion(point, float(e.radius) * 1.9)
				effects.ring(point, Color("ffa45d"))
				sound.play("explosion", -11)
				shake = maxf(shake, 4.6)
			"city_cargo_item_bounce":
				match e.item:
					"duck": sound.play("bird_pipoco", -16)
					"spring": sound.play("bone_rattle", -17)
					"alarm": sound.play("chapel_bell", -20)
			"city_midnight_bell":
				sound.play("chapel_bell", -13)
				if e.opening:
					show_toast("VIGIA DA MEIA-NOITE", 2.15)
			"city_midnight_tick":
				sound.play("bone_clack", -12)
			"city_midnight_hatch":
				effects.dust(point, 10)
				sound.play("metal_push", -15)
			"city_hound_release":
				sound.play("metal_push", -6)
				effects.spark(point - Vector2(0.0, 35.0), Color("ffc07d"), 11)
				shake = maxf(shake, 2.8)
			"city_hound_paw":
				effects.dust(point, 4)
			"city_hound_bite":
				effects.spark(point, Color("f0a275"), 12)
				shake = maxf(shake, 3.4)
			"city_midnight_line":
				show_toast("VIGIA • Eu devia ter trazido a coleira!", 2.4)
			"chapter_key_found", "chapter_seal_open":
				var palette: Array = cemetery_view.COLORS if e.type == "chapter_key_found" else cemetery_view.SEAL_COLORS
				var color: Color = palette[int(e.index)]
				effects.spark(point, color, 22)
				sound.play("guard" if e.type == "chapter_key_found" else "space_energy", -13)
				shake = maxf(shake, 1.4)
				if e.type == "chapter_key_found" and runner.cemetery_mission.heading_to_tomb() and cemetery_progress() == CemeteryMission.Act.KEYS:
					data.cemetery_keys_ready = true
					save_after_events = true
				if e.type == "chapter_seal_open" and int(e.count) == CemeteryMission.KEY_COUNT: sound.play("chapel_bell", -15)
			"chapter_lock_start":
				sound.play("metal_push", -23)
				var previous := cemetery_seals()
				data.cemetery_seals = previous | CemeteryMission.seal_mask(e.seal_mask)
				if int(data.cemetery_seals) != previous and not save_game():
					show_toast("Não foi possível gravar o selo. Tentando de novo.")
			"chapter_final_stretch":
				sound.play("power_warning", -14)
			"chapter_gate_ready":
				cemetery_coveiro_scene.load_art(self)
				coveiro_battle.load_art(scenery.cemetery_art)
				sound.play("guard", -12)
			"chapter_escaped":
				sound.play("creeper_wing", -22)
			"bird_chirp": sound.play("bird_"+str(e.get("bird",runner.bird.id)),-24)
			"bird_spit": sound.play("bird_pipoco",-20)
			"bird_fetch": sound.play("bird_fiapo",-22)
			"bird_fetch_grab": sound.play("creeper_wing",-27)
			"bird_warn": sound.play("bird_fiapo",-20)
			"toc_toc_dash": sound.play("creeper_wing",-21)
			"fuba_ready":
				sound.play("guard",-20)
				effects.spark(point,Color("ffe397"),7)
				show_toast("FUBÁ • PULO NO SUSTO PRONTO",2.0)
			"fuba_dive": sound.play("space_dash",-24)
			"apito_whistle": sound.play("apito_sopro",-8)
			"apito_rally":
				sound.play_priority("apito_grito",-10)
				var force = int(e.force)
				show_toast("BORA, TROPA!  ·  FORÇA %d → %d" % [force,force*2],1.7)
				effects.spark(point,Color("ffcc62"),8)
			"goteira_pulse":
				sound.play("space_energy",-20)
				show_toast("GOTEIRA • CÂMERA LENTA",1.55)
			"fuba_rescue":
				sound.play("creeper_wing",-16)
				effects.fuba_gust(point)
				show_toast("FUBÁ • RAJADA DE RESGATE",1.55)
			"toc_toc_wake": effects.peck_wake(point,e.direction)
			"toc_toc_peck":
				effects.peck_impact(point,e.result)
				sound.play("hit" if e.result=="miss" else "guard",-19)
				if e.result=="bomb":
					effects.explosion(e.center)
					sound.play("explosion",-16)
					shake = maxf(shake,4)
			"barao_double":
				sound.play("bird_barao",-17);sound.play("space_energy",-22)
				show_toast("BARÃO GOELA • MOEDAS ×2",2.5)
			"barao_trail":
				sound.play("bird_barao",-17);show_toast("BARÃO GOELA • CHUVA DE MOEDAS",2.5)
			"barao_bombs":
				sound.play("bird_barao",-17);sound.play("space_energy",-27)
				show_toast("BARÃO GOELA • BOMBAS EM MOEDAS",2.5)
			"barao_gold_hit": sound.play("guard",-20)
			"barao_drop": sound.play("creeper_wing",-25)
			"barao_vault_ready":
				sound.play("buy", -16)
				show_toast("COFRE CHEIO • TOQUE NO BARÃO", 2.15)
			"barao_buy_street":
				sound.play("bird_barao", -12)
				sound.play("space_energy", -19)
				effects.spark(point + Vector2(40, -14), GOLD, 17)
				show_toast("BARÃO GOELA • COMPRA A RUA", 2.05)
			"barao_commission":
				effects.spark(point, GOLD, 10)
				sound.play("perk", -24)
			"barao_payment":
				effects.spark(point, GOLD, 12)
				effects.ring(point, GOLD)
				sound.play("guard", -24)
			"barao_ally_shot":
				effects.spark(point, GOLD, 5)
				sound.play("gunshot", -23)
			"ferrugem_charge": sound.play("space_energy",-23);sound.play("bird_ferrugem",-24)
			"ferrugem_fire":
				sound.play("space_dash",-18);effects.ring(point,MINT);effects.spark(point,MINT,8)
				effects.explosion(point);shake = maxf(shake,3)
			"agourinho_begin": sound.play("bird_agourinho",-20);sound.duck_left = maxf(sound.duck_left,3.9);show_toast("AGOURINHO • ÚLTIMA CHANCE...",2.8)
			"agourinho_gather": sound.play("ritual_fill",-20);sound.play("creeper_wing",-30)
			"agourinho_portal": sound.play("space_energy",-18);sound.play("space_return",-25)
			"bird_rescue":
				sound.play("revive", -11)
				var count := int(e.get("count", 1))
				show_toast("%d MONSTROS DE VOLTA À VIDA!" % count if count > 1 else "DE VOLTA À VIDA!", 1.8)
			"sewer_dock": show_toast("ENTRADA DO ESGOTO", 1.7)
			"sewer_begin": passenger_captures.clear();effects.clear();sound.play("sewer_splash",-16)
			"sewer_encounter":
				runner.sewer.visual.notify(str(e.title))
				if "COMPORTA" in str(e.title) or "CANO" in str(e.title) or e.get("kind","")=="medusas": sound.play("sewer_gate",-20)
				elif e.get("kind","") in ["polvo","piranhas"]:sound.play("sewer_splash",-19)
			"sewer_hit": sound.play("sewer_splash",-15);shake = 3
			"sewer_blast": effects.explosion(point);sound.play("explosion",-15);shake = 4
			"sewer_collapse": sound.play("sewer_gate",-20)
			"sewer_fugitives": runner.sewer.visual.notify("JET-SKI ALCANÇADO • +%d ALMAS" % int(e.count))
			"sewer_exit": sound.play("space_boost",-14);runner.sewer.visual.notify("RAMPA À FRENTE • DE VOLTA À CORRIDA!")
			"sewer_land":
				effects.clear();sound.play("heavy_land",-12);shake = 4;show_toast("SAÍDA PERFEITA!" if e.clean else "ESCAPAMOS! • TÚNEL %d" % e.to_tunnel,2.3)
			"perfect":
				perfect_left = 1.8;sound.play("perfect",-13);effects.spark(point,GOLD,18)
				if runner.space.active: runner.space.visual.notify("PERFECT!",2,1.5)
				elif runner.sewer.active: runner.sewer.reward_line();runner.sewer.visual.notify("PERFECT! • DISTÂNCIA DA ONDA +")
			"field_power": sound.play("perk",-14);show_toast(str(e.title),2.1)
			"awakening_start":
				jump_touches.clear()
				jump_held = false
				sound.play("ritual_fill", -16)
			"awakening_seal_break":
				sound.play("glass_break", -18)
				sound.play("perk", -17)
				shake = maxf(shake, 2.1)
			"awakening_land":
				sound.play("heavy_land", -15)
				sound.play("space_dash", -24)
				shake = maxf(shake, 3.1)
			"awakening_hit":
				sound.play("guard", -22)
				effects.spark(point - Vector2(0, 19), Color("82ffc2"), 21)
			"awakening_end":
				sound.play("power_end", -18)
			"scrap_start":
				jump_touches.clear()
				jump_held = false
				sound.play("ritual_fill", -17)
			"scrap_stamp":
				sound.play("metal_push", -13)
				sound.play("perk", -17)
				shake = maxf(shake, 3.0)
			"scrap_on":
				sound.play("guard", -23)
			"scrap_hit":
				scrap_view.add_impact(runner, e)
				sound.play("glass_break" if e.jackpot else "buy", -16 if e.jackpot else -20)
				if e.jackpot:
					shake = maxf(shake, 5.0)
					show_toast("JACKPOT!  +%d MOEDAS" % int(e.amount), 1.35)
				elif e.charged:
					sound.play("guard", -16)
			"scrap_end":
				sound.play("power_end", -20)
			"bone_start":
				jump_touches.clear()
				jump_held = false
				sound.play("ritual_fill", -18)
			"bone_reveal":
				sound.play("bone_rattle", -5)
				sound.play("perk", -18)
				shake = maxf(shake, 2.6)
			"bone_on": sound.play_monster(1)
			"bone_kick":
				sound.play("bone_clack", -9)
				sound.play("space_dash", -24)
				effects.spark(point, bone_view.LILAC, 13)
			"bone_tick":
				sound.play("bone_clack", -21)
				effects.spark(point, bone_view.LILAC, 5)
			"bone_bomb":
				sound.play("bone_clack", -7)
				sound.play("explosion", -17)
				effects.explosion(point)
				effects.ring(point, bone_view.PINK)
				effects.spark(point, bone_view.LILAC, 16)
				shake = maxf(shake, 3.8)
			"bone_bite":
				bone_view.note_bite(runner, point)
				sound.play("bone_rattle", -4)
				effects.ring(point, bone_view.PINK)
				effects.spark(point, bone_view.IVORY, 19)
				shake = maxf(shake, 5.3)
			"bone_end":
				sound.play("power_end", -18)
				if not runner.dead and not runner.space.active and not runner.sky.active and not runner.sewer.active:
					for i in range(mini(5, runner.members.size())):
						var member: Dictionary = runner.members[i]
						if not member.falling:
							effects.spark(Vector2(member.x, member.y - 66.0), bone_view.LILAC, 5)
			"titan_start":
				jump_touches.clear()
				jump_held = false
				sound.play("ritual_fill", -14)
			"titan_reveal":
				sound.play("metal_push", -9)
				sound.play("perk", -20)
				shake = maxf(shake, 3.8)
			"titan_on":
				sound.play("space_beam" if runner.titan.lens_count() > 0 else "guard", -16)
			"titan_step", "titan_stomp":
				var strong := str(e.type) == "titan_stomp"
				titan_view.note_step(runner, point, strong)
				effects.dust(point, 18 if strong else 6, 1.7 if strong else 0.86)
				effects.spark(point + Vector2(0, -7), titan_view.AMBER, 14 if strong else 4)
				sound.play("heavy_land" if strong else "land", -10 if strong else -23)
				shake = maxf(shake, 5.2 if strong else 1.1)
			"titan_guard":
				sound.play("metal_push", -15)
				effects.spark(point, titan_view.AMBER, 17)
				effects.ring(point, titan_view.LILAC)
			"titan_end":
				sound.play("power_end", -20)
			"gravewing_start":
				jump_touches.clear()
				jump_held = false
				gravewing_view.wakes.clear()
				sound.play("ritual_fill", -12)
			"gravewing_reveal":
				sound.play("perk", -16)
				sound.play("space_energy", -18)
				shake = maxf(shake, 3.8)
			"gravewing_on":
				sound.play("heavy_land", -16)
			"gravewing_breath":
				sound.play("space_boost", -17)
				effects.spark(point, gravewing_view.GOLD, 13)
			"gravewing_thermal":
				sound.play_extra("trampoline", -15)
				effects.ring(point - Vector2(0, 17), gravewing_view.GOLD)
				effects.spark(point - Vector2(0, 18), gravewing_view.ORANGE, 17)
			"gravewing_wave":
				sound.play("heavy_land", -8)
				effects.dust(point, 14, 1.26)
				shake = maxf(shake, 6.0)
			"gravewing_end":
				sound.play("power_end", -19)
			"webbound_start":
				jump_touches.clear()
				jump_held = false
				sound.play("ritual_fill", -12)
			"webbound_on":
				sound.play("perk", -12)
			"webbound_swing":
				sound.play("space_energy", -17)
			"webbound_swing_release":
				sound.play("space_boost", -17)
				effects.spark(point - Vector2(12, 67), webbound_view.VIOLET, 9)
			"webbound_save":
				sound.play("space_boost", -15)
				effects.spark(point - Vector2(0, 4.0), webbound_view.VIOLET, 20)
				show_toast("TEIA DE RESGATE!", 1.25)
			"webbound_land":
				sound.play("land", -13)
				effects.dust(point, 10, 0.95)
				effects.spark(point, webbound_view.HOT, 11)
			"webbound_reel":
				sound.play("space_energy", -15)
				effects.spark(point, webbound_view.HOT, 11)
			"webbound_recruit":
				effects.ring(point, webbound_view.VIOLET)
				effects.spark(point, webbound_view.HOT, 17)
				show_toast("+1 RECRUTA DA TEIA" if bool(e.joined) else "+1 ALMA DA TEIA", 1.10)
			"webbound_ready":
				sound.play("perk", -25)
				show_toast("BROOD BREAKER CARREGADO" if bool(e.brood) else "TEIA DE RESGATE RECARREGADA", 1.22)
			"webbound_tug":
				sound.play("metal_push", -12)
				show_toast("BROOD BREAKER" if bool(e.charged) else "WEB YANK", 0.97)
				if bool(e.charged): shake = maxf(shake, 3.4)
			"webbound_cocoon":
				effects.spark(point, webbound_view.VIOLET, 12)
			"webbound_end":
				sound.play("power_end", -19)
			"underbite_start":
				jump_touches.clear()
				jump_held = false
				underbite_view.reset_effects()
				sound.play("ritual_fill", -12)
			"underbite_on":
				sound.play("perk", -13)
			"underbite_dig":
				var rescue := bool(e.rescue)
				sound.play("heavy_land" if rescue else "smash", -15)
				shake = maxf(shake, 5.0 if rescue else 3.0)
				if rescue: show_toast("FUGA PROFUNDA!", 1.6)
			"underbite_entry":
				underbite_view.note(runner, point, 0.74)
			"underbite_exit":
				underbite_view.note(runner, point, 1.14)
				sound.play("land", -20)
			"reliquary_open":
				reliquary_view.open_at(runner, point, str(e.reward), bool(e.get("space", false)), ui_time)
				sound.play("glass_break", -22)
				effects.spark(point, reliquary_view.JADE, 16)
				effects.ring(point, reliquary_view.BRASS)
			"unleashed_prepare":
				jump_touches.clear()
				jump_held = false
				sound.play("chapel_bell", -12)
				effects.ring(point, unleashed_view.GOLD)
			"unleashed_on":
				sound.play("perk", -14)
				effects.dust(point, 21, 1.55)
				effects.spark(point - Vector2(65, 32), unleashed_view.LIME, 21)
			"unleashed_reach":
				sound.play("pit_fall", -20)
				effects.spark(point, unleashed_view.GREEN, 8)
			"unleashed_grip":
				sound.play("metal_push", -16)
				effects.dust(point, 11, 1.1)
				effects.spark(point, unleashed_view.GOLD, 11)
				shake = maxf(shake, 2.2)
			"unleashed_recover":
				sound.play("creeper_wing", -21)
				effects.spark(point, unleashed_view.LIME, 12)
			"unleashed_slam":
				sound.play("heavy_land", -10)
				var weight := 1.65 if e.fast else 1.30
				effects.dust(point, 18, weight)
				effects.spark(point, unleashed_view.LIME, 24)
				effects.ring(point - Vector2(0.0, 9.0), unleashed_view.GOLD)
				for i in range(10):
					var launch := Vector2(randf_range(-240, 270), randf_range(-340, -110))
					effects.add("chip", point + Vector2(randf_range(-100.0, 120.0), -8.0),
						launch * weight, Color("8f7594"), randf_range(4.5, 12.0), 0.56, 900.0)
				shake = maxf(shake, 6.5 if e.fast else 4.5)
			"unleashed_break":
				if e.object == "bomb":
					effects.explosion(point)
					sound.play("explosion", -19)
				else:
					effects.smash(point, e.object)
					sound.play("smash", -18)
			"unleashed_end":
				sound.play("chapel_bell", -17)
				effects.dust(point, 14, 1.15)
			"grinder_on":
				sound.play("perk", -14)
				effects.ring(point, grinder_view.VIOLET)
				effects.spark(point, grinder_view.AMBER, 26)
				show_toast(MonsterCatalog.GRAVE_GRINDER_NAME, 1.18)
			"grinder_windup":
				sound.play("metal_push", -23)
			"grinder_launch":
				sound.play("space_beam", -19)
				effects.ring(point, grinder_view.VIOLET)
				effects.spark(point, grinder_view.WHITE_HOT, 12)
			"grinder_cut":
				var aerial: bool = bool(e.aerial)
				if aerial or e.object == "bomb":
					effects.explosion(point)
					sound.play("explosion", -19 if aerial else -17)
				elif MonsterCatalog.VEHICLES.has(e.object):
					sound.play("metal_push", -14)
					var slash := effects.add("peck_streak", point, Vector2(54.0, -120.0),
						grinder_view.WHITE_HOT, 64.0, 0.22)
					slash.angle = -0.88
				else:
					effects.dust(point, 13, 1.05)
					sound.play("smash", -15)
				effects.spark(point, grinder_view.AMBER, 25 if aerial else 17)
				effects.ring(point, grinder_view.VIOLET if aerial else grinder_view.AMBER)
				shake = maxf(shake, 3.7 if aerial else 2.5)
			"grinder_dock":
				sound.play("guard", -18)
				effects.spark(point, grinder_view.WHITE_HOT, 9)
			"grinder_ignite":
				effects.ring(point, grinder_view.VIOLET)
				effects.spark(point, grinder_view.WHITE_HOT, 13)
				if e.leading:
					sound.play("space_boost", -14)
					shake = maxf(shake, 2.5)
			"grinder_exhaust":
				var axis := Vector2.from_angle(float(e.angle))
				effects.add("dust", point + axis * 24, axis * 131.0, Color("a981bb"), 14.0, 0.49)
				effects.add("dust", point + axis * 37, axis * 183.0, Color("68506d"), 10.0, 0.60)
				var flame := effects.add("peck_streak", point + axis * 24, axis * 230.0, grinder_view.AMBER, 24.0, 0.16)
				flame.angle = axis.angle()
			"grinder_touchdown":
				effects.dust(point, 12, 1.08)
				effects.spark(point - Vector2(2.0, 7.0), grinder_view.AMBER, 7)
				if e.leading:
					sound.play("heavy_land", -20)
					shake = maxf(shake, 2.0)
			"grinder_end":
				sound.play("power_end", -19)
			"underbite_end":
				sound.play("power_end", -19)
			"civil_drop": sound.play("creeper_wing",-13)
			"bird_windup": sound.play("creeper_wing", -16)
			"tranco_store": sound.play("guard", -21)
			"cinema_on": sound.play("perk", -16)
			"spectral_guard": sound.play("guard",-13);effects.ring(point,MINT)
			"sky_launch":
				effects.clear();sound.play_extra("trampoline", -7);effects.spark(point, MINT, 18)
			"sky_boost": sound.play("space_boost", -16)
			"sky_charge": sound.play("space_energy", -14 if e.gained > 0 else -22)
			"sky_bounce":
				if e.prop == "balloon": sound.play("glass_break", -17)
				else: sound.play("creeper_wing", -22)
			"sky_warn": sound.play("power_warning" if e.prop == "storm" else "creeper_wing", -24)
			"sky_hit": sound.play("space_hit", -14);shake = 3;effects.spark(point, CORAL, 15)
			"sky_aircraft":
				sound.play("metal_push" if e.side == "under" else "smash_plane", -16)
				shake = 2.0 if e.side == "under" else 4.0
			"sky_aircraft_warn": sound.play("power_warning", -18)
			"sky_aircraft_shot": sound.play("gunshot", -14)
			"sky_bullet_hit": sound.play("space_hit", -14);shake = 3.0
			"sky_meteor": sound.play("smash", -16);shake = 3.0
			"sky_singularity": sound.play("space_hit", -14);shake = 4.0
			"sky_cosmic_warn": sound.play("power_warning", -23);sound.play_extra("vortex", -17, 4.0)
			"sky_orbit_grab":
				if e.prop != "astronaut": sound.play("glass_break", -19)
			"sky_tardis_grab":
				sound.play("glass_break", -12);shake = 3.0
			"sky_tardis_phase":
				match e.phase:
					"rewind": sound.play("space_beam", -19)
					"repeat": sound.play("glass_break", -17);shake = 2.0
					"open": sound.play("space_discovery", -17)
			"sky_tardis_release": sound.play("space_capture", -18)
			"sky_land":
				effects.clear();sound.play("heavy_land", -13);shake = 6.0 * float(e.force)
				sound.play("explosion", -24)
				var return_label = "TÚNEL %d" % e.to_tunnel if e.to_tunnel > runner.sky.start_tunnel else "PICO %d m" % e.peak
				show_toast("DE VOLTA À CORRIDA • " + return_label, 2.5)
			"space_boost": sound.play("space_boost",-13);effects.spark(point,MINT,24)
			"space_ship_hit": sound.play("space_hit",-17);effects.spark(point,CORAL,6)
			"space_smash": sound.play("space_smash",-12);effects.spark(point,CORAL,14);shake = 3
			"space_begin":
				passenger_captures.clear();effects.clear();sound.play("space_beam",-12)
				if not bool(data.get("space_controls_seen",false)) or lab_active:
					runner.space.visual.controls_left = 7.5;data.space_controls_seen = true
			"space_zone": sound.play("space_discovery",-18)
			"space_hit": sound.play("space_hit",-13);shake = 4;effects.spark(point,CORAL,18)
			"space_capture": sound.play("space_capture",-15);effects.spark(point,MINT,14)
			"space_energy": sound.play("space_energy",-16);effects.ring(point,MINT)
			"space_warning": sound.play("space_warning",-16)
			"space_discovery": sound.play("space_discovery",-14);runner.space.visual.notify(str(e.title),2,1.8)
			"space_return": sound.play("space_return",-12);runner.space.visual.notify("REENTRADA • PREPARE A HORDA",4,1.8)
			"space_land":
				effects.clear();sound.play("heavy_land",-12);shake = 6;effects.dust(Vector2(HordeRun.ANCHOR,HordeRun.FLOOR),26,1.5)
				show_toast("DE VOLTA! +%d m • TÚNEL %d" % [e.metres,e.to_tunnel],2.5)
			"eye":
				if not lab_active:
					vigia_diaria.pegar(self,point)
					if not vigia_diaria.ativa:
						data.eyes=mini(9999999,int(data.eyes)+1)
						save_after_events=true
				sound.play("soul_capture", -12);effects.spark(point, Color("dba4ff"), 12)
			"coin":
				if runner.run_items.has("double_coins"):
					runner.coins += int(e.amount)
					if bool(e.get("physical_pickup",false)):
						runner.mission_stats.clean_coin_current=int(runner.mission_stats.get("clean_coin_current",0))+int(e.amount)
						runner.mission_stats.clean_coins=maxi(int(runner.mission_stats.get("clean_coins",0)),int(runner.mission_stats.clean_coin_current))
					if bool(e.get("frenzy_pickup",false)): runner.mission_stats.frenzy_coins=int(runner.mission_stats.get("frenzy_coins",0))+int(e.amount)
					e.amount = int(e.amount)*2
				if not lab_active: data.wallet = mini(9999999,int(data.wallet)+int(e.amount))
				coin_pulse = 1
				sound.play("coin")
				if e.has("sulco"):
					if underbite_view.note_coin(runner, point, e.sulco, int(e.stamp)):
						show_toast("SULCO DOURADO!", 1.0)
					point = e.sulco
				else:
					effects.spark(point, GOLD, 5)
				if e.get("barao_bag", false):
					effects.ring(point, GOLD)
				ui_effects.pickup(world_to_ui(point), 1, gameplay_ui.counter_target(self, 3))
			"recruit":
				sound.play("recruit")
				if not runner.members.is_empty(): sound.play_monster(int(runner.members[-1].kind))
				effects.spark(point, MINT, 18)
				effects.ring(point, MINT)
			"capture":
				sound.play_monster(int(e.kind));effects.capture(point, int(e.kind))
			"soul":
				if not soul_sound_played:
					sound.play("soul_capture", -13);sound.play("recruit", -20)
					soul_sound_played = true
				if not e.get("from_vehicle", false): effects.ring(point, MINT)
				ui_effects.soul(world_to_ui(point), gameplay_ui.counter_target(self, 2))
				if not lab_active and not runner.cemetery_mission.active() and not runner.is_story_course():
					data.active_souls = runner.souls
				save_after_events = true
			"contact": sound.play("metal_push", -19);effects.dust(point, 4, 0.7)
			"glass": sound.play("glass_break", -17);effects.spark(point, MINT, 9)
			"surge_warning":
				if runner.tutorial_hints(): show_toast("A HORDA ACELERA!", 1.0)
			"power_warning": sound.play("ending_warning", -13)
			"car_warning":
				sound.play("car_approach_" + str(randi_range(1, 2)), -15);sound.play("car_horn", -12)
			"air_warning":
				sound.play("ui_denied", -19)
				if runner.tutorial_hints(): show_toast("HELICÓPTERO À FRENTE", 1.2)
			"rush_crash":
				sound.play("car_crash", -10);shake = 7;effects.smash(point, "car", 0, e)
			"npc_voice": sound.play("police_stop" if e.npc == "police" else ("army_command" if e.npc == "soldier" else ("civil_female" if int(e.variant) == 1 else "civil_worker" if int(e.variant) == 2 else "civil_male")), -17)
			"transform":
				jump_touches.clear();jump_held = false;sound.play("transform_fly" if e.kind == 3 else "transform_mask", -12)
				effects.ring(point, MINT);effects.spark(point, Color("c39cf3"), 30)
			"revive":
				sound.play("revive", -12);effects.spark(point, MINT, 50);effects.ring(point, MINT);show_toast("ÚLTIMO SUSPIRO", 1.2)
			"weak_vehicle":
				if runner.tutorial_hints(): show_toast("FALTOU FORÇA: " + str(e.count) + " / " + str(e.need), 1.8)
			"tunnel_enter":
				sound.play("tunnel", -18)
				if runner.cemetery_mission.act == CemeteryMission.Act.TUNNEL and int(e.number) == CemeteryMission.CITY_TUNNEL:
					city_arrival.load_art(self)
				elif screen == "run" and story.active() and city_tunnel_scene.enter(self, int(e.number)):
					change_screen(city_tunnel_scene.SCREEN)
			"tunnel_exit": sound.play("tunnel", -18)
			"jump":
				sound.play("jump")
				if point.y >= HordeRun.FLOOR - 4: effects.dust(point, 10, 1.2)
				effects.ring(point, bone_view.LILAC if runner.bone_spring.active() or runner.titan.active() else MINT)
				if runner.gravewing.active(): gravewing_view.jump_wake(self, point, false)
			"step":
				if not runner.bone_spring.active() and not runner.titan.active(): effects.dust(point, 2, 0.65)
				scrap_view.footprints.step(runner, e)
			"land":
				sound.play("heavy_land" if runner.perk_kind == 2 else "land", -15)
				effects.dust(point, 8, 1.15)
				if runner.gravewing.active() and e.get("leader", false): gravewing_view.jump_wake(self, point, true)
			"wing": effects.spark(point, Color("c39cf3"), 8)
			"perk":
				sound.play("perk");flash = 0.25
				var color = Color("c39cf3") if e.kind == 3 else CORAL
				effects.spark(point, color, 35);effects.ring(point, color)
				effects.pickup(point, 0 if e.kind == 3 else 11, point + Vector2(25, -20))
				sound.play_monster(int(e.kind))

			"perk_end":
				sound.play("power_end", -12)
				effects.spark(point, Color("c39cf3"), 16)
				show_toast("Transformação terminou", 1.5)
			"boost":
				sound.play("perk");flash = 0.2
				effects.spark(point, GOLD, 30);effects.ring(point, GOLD)
				effects.pickup(point, 5, Vector2(HordeRun.ANCHOR, HordeRun.FLOOR - 70))
				show_toast("FRENESI! VELOCIDADE E MOEDAS EM DOBRO", 2.4)
			"guard":
				shield_art.note_impact(point,int(runner.shields))
				sound.play("guard")
				effects.spark(point, Color("8de5f0"), 20);effects.ring(point, Color("8de5f0"))
			"smash":
				passenger_captures.add(e)
				if e.get("scrap_minted", false): continue
				sound.play("smash_" + str(e.get("object", "")) if MonsterCatalog.VEHICLES.has(str(e.get("object", ""))) else "smash", -12);shake = 6
				var object_kind = str(e.get("object", "crate"))
				if e.get("webbound_flip", false):
					point = webbound_view.pulled_vehicle_center(Vector2(point.x, e.floor_y),
						Vector2(e.width, e.height), object_kind, float(e.tilt))
				effects.smash(point, object_kind, float(e.get("tilt", 0)), e)
				if e.get("titan_laser", false):
					sound.play("space_hit", -17)
					effects.spark(point, titan_view.PINK, 18)
				if MonsterCatalog.VEHICLES.has(object_kind):
					if runner.is_story_course():
						city_tunnel_scene.street_signal(self)
					var rescued_count = int(e.get("rescued_count", MonsterCatalog.VEHICLES[object_kind].rescues))
					var header := "FERRUGEM DESTRUIU!" if e.get("laser_destroyed", false) else "VEÍCULO VIRADO!"
					if e.get("titan_laser", false): header = "LATARIA DERRETIDA!"
					if e.get("grinder_sawn", false): header = "VEÍCULO SERRADO!"
					if e.get("unleashed_smashed", false): header = "A HORDA ESMAGOU!"
					if e.get("webbound_cocoon", false):
						header = "PASSAGEIROS NO CASULO"
						effects.spark(point, webbound_view.HOT, 18)
					if e.get("gravewing_burned", false):
						header = "FOGO SEPULCRAL!"
						effects.spark(point, gravewing_view.GOLD, 20)
					if e.get("underbite_flip", false):
						header = "MORDIDA SUBTERRÂNEA!"
						underbite_view.note(runner, Vector2(point.x, float(e.floor_y)), 1.67)
					if e.get("awakened", false):
						header = "REAÇÃO EM CADEIA!" if runner.awakening.flipped > 1 else "INVESTIDA ESPECTRAL!"
					elif e.get("bone_bitten", false):
						header = "MORDIDA DE IMPACTO!"
					if rescued_count == 1:
						header += " +1 ALMA CONVERTIDA"
					elif rescued_count > 1:
						header += " +%d ALMAS CONVERTIDAS" % rescued_count
					if not runner.pursuit.active: show_toast(header, 1.7)
			"hit":
				if e.get("cause","")=="gaiola":
					# A animação de duas almas convergindo para a trava é desenhada na gaiola.
					continue
				if e.get("cause","")=="investida":
					shake = 7.0
					sound.play("hit",-10)
					sound.play("metal_push",-16)
					sound.play("member_lost",-14)
					continue
				if e.get("cause","")=="quadro" and runner.sinal.ativo:
					shake = 3.5
					sound.play("member_lost", -16)
					continue
				if e.get("cause","")=="vigia":
					shake = 3.0
					sound.play("member_lost",-13)
					continue
				if int(e.kind) == 3 and str(e.get("cause", "")) not in ["fall", "camera"]:
					fly_panic_until = runner.elapsed + HordeFlyApprovedSprite.DAMAGE_SECONDS
				sound.play("pit_fall" if str(e.get("cause", "")) == "fall" else "member_lost", -15)
				if str(e.get("cause", "")) not in ["fall", "camera"]: sound.play("hit", -17)
				shake = 2.5 if int(e.kind) == 3 else 5.0
				var death_point: Vector2 = Vector2(float(e.get("foot_x", point.x)), float(e.get("foot_y", point.y))) if int(e.kind) in [2, 3] else point
				if bool(e.get("in_space",false)): runner.space.visual.casualty(e)
				elif not bool(e.get("in_sewer",false)) and not bool(e.get("in_sky",false)): effects.death(int(e.kind), death_point)
			"shot": sound.play("gunshot", -17)
			"explosion": sound.play("explosion", -14);effects.explosion(point);shake = 8
			"tunnel": sound.play("tunnel", -18)
			"area":
				sound.set_area(int(e.area), true)
				show_toast(MonsterCatalog.AREAS[int(e.area)].name.to_upper(), 2.0)
			"recovery":
				if runner.tutorial_hints(): show_toast("REAGRUPE A HORDA! MAIS RECRUTAS À FRENTE", 2.2)
			"collapse_warning":
				sound.play("metal_push", -14)
				quake_left = maxf(quake_left, HordeTuning.COLLAPSE_WARNING_SECONDS)
				shake = maxf(shake, 2.8)
				effects.dust(point + Vector2(0, 18), 8, 0.55)
			"collapse":
				sound.play("glass_break", -12);effects.dust(point, 20, 1.5)
				quake_left = 0.0
				shake = maxf(shake, 4.0)
			"finish": finish_run()
	if save_after_events: save_game()

func finish_run() -> void :
	if lab_active:
		if end_delay < 0: end_delay = 1.0;sound.play("finish")
		return
	if run_settled or end_delay >= 0 or screen not in ["run", "pause", "revive"]: return
	if vigia_diaria.ativa:
		vigia_diaria.fechar(self)
		return
	if runner.cemetery_mission.active():
		run_settled = true
		frozen_world_time = ui_time
		var act: int = runner.cemetery_mission.act
		if runner.cemetery_mission.won and act in [CemeteryMission.Act.KEYS, CemeteryMission.Act.SEALS]:
			if act == CemeteryMission.Act.KEYS:
				cemetery_tomb_scene.begin_key_attempt(self)
			else:
				cemetery_tomb_scene.begin(self)
			change_screen("cemetery_tomb_scene")
			return
		if runner.cemetery_mission.won and act == CemeteryMission.Act.ESCAPE:
			cemetery_coveiro_scene.begin(self)
			change_screen("cemetery_coveiro_scene")
			return
		cemetery_save_pending = not save_cemetery_mission()
		if runner.cemetery_mission.won and act == CemeteryMission.Act.COVEIRO:
			cemetery_victory_scene.begin(self)
			change_screen("cemetery_victory_scene")
			return
		if runner.cemetery_mission.won and act == CemeteryMission.Act.TUNNEL:
			city_arrival.begin(self)
			change_screen("city_arrival_scene")
			return
		sound.play("challenge" if runner.cemetery_mission.won else "finish")
		change_screen("cemetery_result")
		return
	if story.active():
		run_settled = true
		if story.attempt==story.GATE_CHAPTER and story.reached_goal:
			story.reached_goal=false
			revisitando_portao=false
			frozen_world_time=ui_time
			show_avenue(AvenueScene.Clip.PORTAO)
			return
		run_report = HordeProgress.settle(data, runner.souls, reward_rng, false)
		story.settle(self)
		if story.outcome.won and runner.pursuit.active:
			frozen_world_time = ui_time
			show_avenue(AvenueScene.Clip.ESTACAO)
			return
		if story.outcome.won and city_tunnel_scene.reveal(self):
			frozen_world_time = ui_time
			change_screen(city_tunnel_scene.SCREEN)
			return
		sound.play("challenge" if story.outcome.won else "finish")
		change_screen("story_result")
		return
	if not revive_used and not revive_offered and runner.dead and screen == "run" and analytics.end_override != "abandoned":
		revive_offered = true;jump_held = false;frozen_world_time = ui_time;change_screen("revive");return
	if not test_mode and not capture_mode: analytics.end_run(runner)
	data.best = maxi(int(data.best), runner.distance())
	data.runs += 1
	hub.settle_stats(self)
	run_settled = true
	run_report = HordeProgress.settle(data, runner.souls, reward_rng)
	begin_ritual()
	end_delay = 1.0
	jump_held = false
	sound.play("finish")
	sound.set_area(0, false)
	save_game()

func check_challenges() -> void:
	if lab_active: return
	var values = runner.stats()
	var completed = HordeMissionCatalog.advance(data,values,last_stats,mission_born_stats)
	for challenge in completed:
		HordeProgress.queue_mission(data,challenge);run_challenges.append(challenge.title)
	if not completed.is_empty():
		begin_ritual();sound.play("challenge")
		show_toast("MISSÃO CONCLUÍDA  +"+str(ritual_view.get("points",0))+" ESSÊNCIA",2.5);save_game()
	last_stats=values.duplicate()

func buy_upgrade(index: int) -> bool:
	if index < 0 or index >= MonsterCatalog.UPGRADES.size(): return false
	var item = MonsterCatalog.UPGRADES[index]
	var level = int(data.levels[item.id])
	if level >= int(item.max): sound.play("ui_denied");show_toast("Esta melhoria já está no máximo.");return false
	if market_denies(CampaignEconomy.upgrade(data, item, level)):
		return false
	var cost = MonsterCatalog.upgrade_cost(item, level)
	if int(data.wallet) < cost:
		sound.play("ui_denied");show_toast("Faltam " + str(cost - int(data.wallet)) + " moedas. Jogue mais uma corrida!")
		return false
	var before: Dictionary = data.duplicate(true)
	data.wallet -= cost
	data.levels[item.id] = level + 1
	return commit_market(before, "Melhoria comprada!")

func open_market(tab: int = 0, filter: int = -1) -> void:
	previous_page = screen if screen in ["results", "collection", "prepare", "story", "story_map", "cemetery_result"] else "home"
	market.open(tab)
	if filter >= 0:
		market.filter_by(filter)
	market.discovery_open = bool(data.story.market_intro)
	change_screen("market")

func market_denies(requirement: String) -> bool:
	if requirement.is_empty():
		return false
	sound.play("ui_denied")
	show_toast(requirement.replace("\n", "  ·  "), 3)
	return true

func commit_market(before: Dictionary, message: String = "") -> bool:
	if not save_game():
		data = before
		sound.play("ui_denied")
		show_toast("Não foi possível salvar a compra.")
		return false
	sound.play("buy")
	if not message.is_empty():
		show_toast(message, 2.4)
	return true

func cemetery_progress() -> int:
	return CemeteryMission.progress(data.get("cemetery_mission", CemeteryMission.Act.KEYS))

func cemetery_seals() -> int:
	return CemeteryMission.seal_mask(data.get("cemetery_seals", 0))

func cemetery_keys_ready() -> bool:
	return cemetery_progress() == CemeteryMission.Act.KEYS and bool(data.get("cemetery_keys_ready", false))

func fighting_coveiro() -> bool:
	return runner.cemetery_mission.act == CemeteryMission.Act.COVEIRO

func enter_cemetery_story(index: int, retry := false, opening := true) -> void:
	var current := cemetery_progress()
	if index != current or index >= CemeteryMission.Act.COMPLETE:
		return
	if not story.admit(self, "cemetery_pass", index, current):
		return
	story.refill_open = false
	sound.play("ui_confirm", -12)
	if opening and index == CemeteryMission.Act.KEYS and not cemetery_keys_ready():
		story_map._begin_opening(self, true)
	else:
		start_cemetery_mission(index, 0, retry)
		story_map.opening.reveal_run(self)

func start_cemetery_mission(index: int, seed_value: int = 0, retry_coveiro := false) -> void:
	var phase := clampi(index, CemeteryMission.Act.KEYS, mini(cemetery_progress(), CemeteryMission.Act.TUNNEL))
	cemetery_save_pending = false
	cemetery_reward = Vector2i.ZERO
	start_run(0, true, {"cemetery_mission": phase, "cemetery_seals": cemetery_seals(),
		"cemetery_keys_ready": cemetery_keys_ready(), "coveiro_retry": retry_coveiro, "seed": seed_value})

func save_cemetery_mission() -> bool:
	var mission = runner.cemetery_mission
	if not mission.won:
		return save_game() if mission.act == CemeteryMission.Act.SEALS or cemetery_keys_ready() else true
	if int(mission.act) != cemetery_progress():
		return true
	var before: Dictionary = data.duplicate(true)
	data.cemetery_mission = int(mission.act) + 1
	data.story.cemetery_pass = -1
	if mission.act == CemeteryMission.Act.KEYS:
		data.cemetery_keys_ready = false
	if mission.act == CemeteryMission.Act.SEALS:
		data.cemetery_seals = 0
	if mission.act == CemeteryMission.Act.TUNNEL:
		data.story.cleared = maxi(int(data.story.cleared), StoryCampaign.CITY_CHAPTER)
		data.story.market_intro = true
	var reward := CampaignEconomy.pay_reward(data, CampaignEconomy.CEMETERY_REWARDS[mission.act])
	if save_game():
		cemetery_reward = reward
		return true
	data = before
	return false

func complete_cemetery_tomb_scene() -> void:
	cemetery_save_pending = not save_cemetery_mission()
	if cemetery_save_pending:
		change_screen("cemetery_result")
		show_toast("Não foi possível salvar. Tente novamente.", 3.0)
		return
	change_screen("cemetery_result")

func complete_cemetery_coveiro_scene() -> void:
	cemetery_save_pending = not save_cemetery_mission()
	if cemetery_save_pending:
		change_screen("cemetery_result")
		show_toast("Não foi possível salvar. Tente novamente.", 3.0)
		return
	change_screen("cemetery_result")

func complete_cemetery_victory_scene() -> void:
	if cemetery_save_pending and not save_cemetery_mission():
		change_screen("cemetery_result")
		show_toast("Não foi possível salvar. Tente novamente.", 3.0)
		return
	cemetery_save_pending = false
	change_screen("cemetery_result")

func complete_city_arrival() -> void:
	if cemetery_save_pending and not save_cemetery_mission():
		change_screen("cemetery_result")
		show_toast("Não foi possível salvar. Tente novamente.", 3.0)
		return
	cemetery_save_pending = false
	change_screen("cemetery_result")

func perform_action(action: String) -> void :
	if action=="avenue_goals" and screen=="pause" and runner.pursuit.active:
		runner.pursuit.extra.show_goals=not runner.pursuit.extra.show_goals
		queue_redraw()
		return
	if screen=="avenue_scene":
		if action in ["avenue_skip","back"]: avenue_scene.skip()
		return
	if screen == city_tunnel_scene.SCREEN:
		if action in ["city_tunnel_skip", "back"]:
			city_tunnel_scene.skip()
		return
	if screen == city_chase.SCREEN:
		if action in ["city_chase_skip", "back"]:
			city_chase.skip()
		return
	if action == "underbite_dig":
		if screen == "run" and intro_left <= 0.0 and runner.underbite.available(runner):
			if not runner.underbite.dig(runner): show_toast("ESCAVE EM CHÃO FIRME", 0.83)
		return
	if screen == "cemetery_tomb_scene":
		if action in ["cemetery_tomb_scene_skip", "back"]:
			cemetery_tomb_scene.skip()
		return
	if screen == "cemetery_coveiro_scene":
		if action in ["cemetery_coveiro_skip", "back"]:
			cemetery_coveiro_scene.skip()
		return
	if screen == "cemetery_victory_scene":
		if action in ["cemetery_victory_skip", "back"]:
			cemetery_victory_scene.skip()
		return
	if screen == "city_arrival_scene":
		if action in ["city_arrival_skip", "back"]:
			city_arrival.skip()
		return
	if story.action(self, action):
		return
	if screen == "cemetery_result" and action in ["cemetery_continue", "cemetery_market", "story_stop", "home", "back"]:
		if cemetery_save_pending and not save_cemetery_mission():
			show_toast("Não foi possível salvar. Tente novamente.")
			return
		cemetery_save_pending = false
		if action == "cemetery_market":
			open_market(1)
		elif action == "cemetery_continue":
			if runner.cemetery_mission.act == CemeteryMission.Act.TUNNEL and runner.cemetery_mission.won:
				if StoryCampaign.city_needs_purchase(data):
					story_map.open_city_offer(self)
				else:
					story.open(self, StoryCampaign.CITY_CHAPTER)
				return
			var retry_round: bool = fighting_coveiro() and not runner.cemetery_mission.won and coveiro_battle.fight.health > 0
			enter_cemetery_story(cemetery_progress(), retry_round, false)
		else:
			story.open(self)
		return
	if screen == "pause" and action == "retry" and runner.cemetery_mission.active():
		enter_cemetery_story(int(runner.cemetery_mission.act), false, false)
		return
	if screen == "collection" and action.begins_with("collection_leader_"):
		var kind := int(action.trim_prefix("collection_leader_"))
		if kind in data.owned:
			var previous := int(data.skin)
			data.skin = kind
			if not save_game():
				data.skin = previous
				show_toast("Não foi possível salvar a escolha.")
			else:
				sound.play("ui_confirm", -12)
		return
	if vigia_diaria.ativa and screen in ["run","pause"] and action in ["retry","home","back"]:
		if not runner.dead:runner.finish()
		consume_run_events()
		if vigia_diaria.ativa:finish_run()
		return
	if runner.is_story_course() and story.active() and screen == "pause" and action in ["retry", "home"]:
		var previous := story.attempt
		runner.finish()
		consume_run_events()
		if story.active(): finish_run()
		if action == "retry": story.open(self, previous)
		else: change_screen("home")
		return
	if screen == "run" and action.begins_with("bill_"):
		special_birds.use_bill(action.trim_prefix("bill_"))
		return
	if screen == "run" and action.begins_with("rabisco_"):
		special_birds.use_rabisco(action.trim_prefix("rabisco_"))
		return
	if story_map.action(self, action): return
	if market.discovery_action(self, action): return
	if shop_dialog.action(self,action): return
	if birds_ui.action(self,action): return
	if action == "journey_sewer" and screen == "run":
		runner.sewer.encounter.select_sewer(runner)
		return
	if action=="sewer_duck" and screen=="run" and runner.sewer.active:
		jump_touches.clear();jump_held = false;runner.sewer.request_duck(runner);return
	if action in ["lab_sewer_restart","lab_sewer_wave","lab_sewer_exit"] and lab_active and lab_kind=="sewer":
		if action=="lab_sewer_restart": start_lab("sewer")
		elif action=="lab_sewer_wave": runner.sewer.pressure = minf(1,runner.sewer.pressure+.25)
		else: runner.sewer.left = .01
		return
	if action == "lab_sky_restart" and lab_active and lab_kind == "sky":
		start_lab("sky", lab_sky_count, runner.developer_stage);return
	if prepare_ui.action(self, action): return
	if codex.action(self,action): return
	if hub.action(self, action): return
	if item_lab.action(self, action): return
	if action == "space_dash" and screen == "run":
		if runner.bird.rescue_pending():return
		if runner.space.dash(): sound.play("space_dash",-15)
		return
	if action in ["lab_space_restart", "lab_space_time", "lab_space_zone", "lab_space_power", "lab_space_land"] and lab_active and lab_kind == "space":
		if action == "lab_space_time":
			var seconds = 30+((int(runner.space.duration)-30)/10+1)%4*10
			runner.space.active = false;runner.space.begin(runner,true)
			runner.space.duration = seconds;runner.space.left = seconds
		elif action == "lab_space_restart":
			runner.space.active = false;runner.space.begin(runner,true)
		elif action == "lab_space_zone":
			runner.space.altitude = [900.0,1950.0,3150.0,0.0][runner.space.zone()]
			runner.space.phase = "flight";runner.space.phase_age = 0;runner.space.left = maxf(15,runner.space.left)
		elif action == "lab_space_power":
			runner.space.battle.give_power(runner.space,runner,8 if runner.space.battle.power_kind == 7 else 7)
		elif action == "lab_space_land":
			runner.space.left = 0.01
		return
	if action == "developer_test_funds" and screen == "developer":
		if apply_test_funds(): save_game()
		show_toast("SALDO DE TESTE: 1.000.000 MOEDAS E 10.000 DIAMANTES",3.0)
		return
	if action.begins_with("lab_kind_"):
		var kind = action.trim_prefix("lab_kind_")
		if kind in ["sprites", "npcs"]:
			sprite_npcs = kind == "npcs";sprite_clock = 0;sprite_subject = 0;sprite_state = 0
			sprite_preview_from_state = ""
			change_screen("sprite_lab")
		else: start_lab(kind)
		return
	if action == "sprite_subject":
		sprite_subject = (sprite_subject + 1) % (7 if sprite_npcs else 4)
		sprite_preview_from_state = ""
		sprite_state = 0
		sprite_clock = 0.0
		sprite_paused = false
		return
	if action == "sprite_state":
		sprite_preview_from_state = str(sprite_lab_labels()[sprite_state]) if not sprite_npcs and sprite_subject == 3 else ""
		sprite_preview_from_clock = sprite_clock
		sprite_state = (sprite_state + 1) % sprite_lab_labels().size()
		sprite_clock = 0.0
		sprite_paused = false
		return
	if action == "sprite_pause": sprite_paused = not sprite_paused;return
	if action == "back" and screen == "sprite_lab": change_screen("developer");return
	if action == "lab_delay":
		var values = [0.0, 0.004, 0.008, 0.012, 0.016];lab_delay = values[(values.find(lab_delay) + 1) % values.size()];return
	if action == "lab_hitboxes": lab_hitboxes = not lab_hitboxes;return
	if lab_active and action.begins_with("lab_power_"):
		var kind = action.trim_prefix("lab_power_")
		if kind == "upgrade": runner.levels.frenzy = 1 - int(runner.levels.get("frenzy", 0))
		elif kind == "boost": runner.perk_left = 0;runner.perk_kind = -1;runner.activate_boost()
		else:
			runner.boost_left = 0;runner.activate_perk(3 if kind == "fly" else 2)
		return
	if action == "lab_count":
		var values = [1,4,8,16,20,36,56,88];lab_count = values[(values.find(lab_count) + 1) % values.size()];return
	if action == "lab_stage":
		var values = [0, 3, 6, 8, 12];lab_stage = values[(values.find(lab_stage) + 1) % values.size()];return
	if action == "backup_open":
		backup_preview.clear()
		change_screen("backup")
		return
	if action == "backup_export":
		save_game()
		DisplayServer.clipboard_set(JSON.stringify({"signature": "HORDA-BACKUP-1", "data": data}))
		show_toast("BACKUP COPIADO! Guarde o texto em uma nota.", 3.0)
		return
	if action == "backup_import":
		var package: Variant = JSON.parse_string(DisplayServer.clipboard_get())
		if package is Dictionary and str(package.get("signature", "")) == "HORDA-BACKUP-1" and package.get("data", null) is Dictionary:
			var candidate: Dictionary = package.data
			if int(candidate.get("version", -1)) in [1, 2, 3, 4, 5, 6, 7] and candidate.has("wallet") and candidate.has("levels") and candidate.has("runs") and candidate.has("owned"):
				backup_preview = candidate
				show_toast("BACKUP LIDO. CONFIRME PARA RESTAURAR.", 2.5)
				return
		backup_preview.clear()
		show_toast("BACKUP INVÁLIDO. COPIE O TEXTO COMPLETO.", 2.5)
		return
	if action == "backup_cancel":
		backup_preview.clear()
		return
	if action == "backup_confirm":
		if backup_preview.is_empty(): return
		data = validate_save(backup_preview)
		backup_preview.clear()
		sound.set_mix(data.audio_levels)
		sound.set_enabled(bool(data.audio))
		save_game()
		show_toast("PROGRESSO RESTAURADO!", 2.5)
		return
	if action == "back" and screen == "developer":
		leave_lab();change_screen("settings");return
	if lab_active and action == "retry": start_lab(lab_kind);return
	if lab_active and action == "home": end_delay = -1;change_screen("developer");return
	if action.begins_with("collection_select_"):
		views.selected = clampi(int(action.trim_prefix("collection_select_")), 0, 1);sound.play("ui_confirm");return
	if action.begins_with("industrial_area_"):
		var codigo := action.trim_prefix("industrial_area_")
		if screen == "market" and codigo.is_valid_int(): comprar_industria(int(codigo))
		return
	if action.begins_with("city_area_"):
		var sku := action.trim_prefix("city_area_")
		if screen == "market" and sku.is_valid_int(): buy_city_area(int(sku))
		return
	if action.begins_with("cemetery_area_"):
		var sector := action.trim_prefix("cemetery_area_")
		if sector.is_valid_int():
			buy_cemetery_area(int(sector))
		return
	if not action.begins_with("buy_") and not action.begins_with("skin_") and not action.begins_with("area_") and not action.begins_with("power_buy_") and not action.begins_with("power_upgrade_"):
		sound.play("ui_back" if action in ["back", "home"] else "ui_confirm")
	if action.begins_with("market_tab_"): market.open(int(action.trim_prefix("market_tab_")));return
	if action.begins_with("market_object_"):
		market.select_object(data, action.trim_prefix("market_object_"), ui_time)
		return
	if action.begins_with("market_step_"):
		market.select_upgrade(data, action, ui_time)
		return
	if action.begins_with("market_accessory_"):
		market.select_accessory(data, action.trim_prefix("market_accessory_"), ui_time)
		return
	if action.begins_with("market_filter_"): market.filter_by(int(action.trim_prefix("market_filter_")));return
	if action.begins_with("mix_plus_"): adjust_mix(action.trim_prefix("mix_plus_"), 0.1);return
	if action.begins_with("mix_minus_"): adjust_mix(action.trim_prefix("mix_minus_"), - 0.1);return
	if action.begins_with("buy_"): buy_upgrade(int(action.trim_prefix("buy_")));return
	if action.begins_with("skin_"): buy_skin(int(action.trim_prefix("skin_")));return
	if action.begins_with("power_buy_"): buy_power(int(action.trim_prefix("power_buy_")));return
	if action.begins_with("power_upgrade_"): buy_power_upgrade(int(action.trim_prefix("power_upgrade_")));return
	if action.begins_with("power_tab_"):
		selected_power = int(action.trim_prefix("power_tab_"))
		open_market(1)
		market.focus_upgrade(self, selected_power)
		return
	if action == "city_offer" and screen == "market": story_map.open_city_offer(self);return
	if action == "city_market_route" and screen == "market":
		if market_denies(HordeMarket.city_route_requirement(data)):
			return
		if StoryCampaign.city_needs_purchase(data):
			story_map.open_city_offer(self)
		else:
			story.open(self, StoryCampaign.CITY_CHAPTER, 0)
		return
	if action.begins_with("area_"): buy_area(int(action.trim_prefix("area_")));return
	match action:
		"play": change_screen("prepare")
		"market", "shop": open_market(0)
		"monsters", "market_monsters": open_market(1, market.Progression.Group.HORDE)
		"powers": open_market(1)
		"worlds": open_market(2, 2)
		"collection": change_screen("collection")
		"missions": change_screen("missions")
		"help": change_screen("help")
		"credits":
			credits_from = screen;change_screen("credits")
		"settings":
			settings_from = "pause" if screen in ["run", "pause"] else screen
			change_screen("settings")
		"analytics_open": change_screen("analytics")
		"analytics_back": change_screen("settings")
		"analytics_copy_last":
			DisplayServer.clipboard_set(analytics.export_report(1))
			show_toast("RELATÓRIO DA ÚLTIMA PARTIDA COPIADO!", 3.0)
		"analytics_copy_20":
			DisplayServer.clipboard_set(analytics.export_report(20))
			show_toast("ATÉ 20 PARTIDAS COPIADAS!", 3.0)
		"retry":
			var same_cemetery: bool = runner.cemetery.active and not runner.cemetery.mixed_route and screen in ["run", "pause", "results"]
			if screen in ["run", "pause"] and not runner.dead:
				analytics.end_override = "abandoned"
				runner.finish();consume_run_events()
			end_delay = -1
			if same_cemetery: start_run(0, true)
			else: change_screen("prepare")
		"home":
			if screen in ["run", "pause"] and not runner.dead:
				analytics.end_override = "abandoned"
				runner.finish();consume_run_events();end_delay = -1
			change_screen("home")
		"back": change_screen("settings" if screen in ["backup", "analytics"] else (settings_from if screen == "settings" else (credits_from if screen == "credits" else (previous_page if screen == "market" else "home"))))
		"pause": if screen == "run": change_screen("pause")
		"resume": if screen == "pause": change_screen("run")
		"audio":
			data.audio = not bool(data.audio);sound.set_enabled(bool(data.audio));save_game()

func press_at(point: Vector2, touch_id: int = -1) -> void :
	if screen=="run" and runner.sinal.abertura>0.:
		runner.sinal.abertura=0.
		return
	for i in range(buttons.size() - 1, -1, -1):
		var button = buttons[i]
		if button.rect.has_point(point):
			pressed_button = button.action
			if str(button.action).begins_with("mix_slider_"):
				slider_channel = str(button.action).trim_prefix("mix_slider_");update_slider(point);return
			if button.action == "jump":
				jump_touches[touch_id] = true
				jump_held = true
				runner.jump()
			else: perform_action(button.action)
			return
	if screen == "run" and not runner.dead:
		if special_birds.press_at(point):
			return
		var baron = runner.bird.barao_slot()
		if baron != null and intro_left <= 0.0 and baron.barao.street.press(self, baron, point):
			return
		var slot = runner.bird.tranco_slot()
		if slot != null and intro_left <= 0.0 and slot.tranco.press(self, point):
			return
		jump_touches[touch_id] = true
		jump_held = true
		runner.jump()

func release_touch(id: int) -> void :
	if not slider_channel.is_empty(): slider_channel = "";save_game()
	jump_touches.erase(id)
	jump_held = not jump_touches.is_empty()
	if not jump_held: runner.release_jump()
	pressed_button = ""

func begin_market_touch(point: Vector2, id: int) -> void :
	if market_touch != -999: return
	market_touch = id
	market_touch_start = point
	market_touch_last = point
	market_touch_moved = false
	market_touch_action = market.action_at(self, point)
	pressed_button = market_touch_action

func move_market_touch(point: Vector2, id: int) -> void :
	if id != market_touch: return
	if point.distance_to(market_touch_start) > 12: market_touch_moved = true
	if market_touch_moved:
		pressed_button = ""
		if not market.discovery_open and market.category < 3 and market.layout(full_rect()).grid.has_point(market_touch_start):
			market.scroll_by(market_touch_last.y - point.y)
	market_touch_last = point

func end_market_touch(point: Vector2, id: int) -> void :
	if id != market_touch: return
	var action = market_touch_action
	var activate = not market_touch_moved and not action.is_empty() and market.action_at(self, point) == action
	market_touch = -999
	market_touch_action = ""
	if activate: press_at(point, id)
	release_touch(id)

func _input(event: InputEvent) -> void :
	if screen=="avenue_scene" and avenue_scene.clip==AvenueScene.Clip.PORTAO:
		if avenue_scene.jogando():
			avenue_scene.entrada(event)
			return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE,KEY_ENTER]:
			perform_action("avenue_skip")
			return
	if screen == "run" and runner.fabrica.cena != 0:
		var toque: bool = (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed
		var tecla: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER,KEY_BACK]
		if (toque or tecla) and runner.fabrica.tempo > 0.38: runner.fabrica.cinema(self, 0.0, true)
		return
	if screen=="run" and torre.ativo() and torre.entrada(self,event):return
	if screen == "run" and special_birds.rabisco_input(event): return
	if shop_dialog.is_open():
		if event is InputEventScreenTouch and event.pressed: shop_dialog.press(self, to_local(event.position))
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT: shop_dialog.press(self, to_local(event.position))
		elif event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE,KEY_BACK]:perform_action("shop_cancel")
		return
	if screen == "run" and runner.space.active and not runner.bird.rescue_pending():
		if event is InputEventScreenDrag and jump_touches.has(event.index):
			runner.space.drag_by((to_local(event.position)-to_local(event.position-event.relative))/camera_zoom);return
		if event is InputEventMouseMotion and jump_touches.has(-1):
			runner.space.drag_by((to_local(event.position)-to_local(event.position-event.relative))/camera_zoom);return
	if codex.input(self,event): return
	if hub.input(self, event): return
	if screen == "birds" and birds_ui.input(self, event): return
	if screen == "market":
		if event is InputEventScreenDrag:
			move_market_touch(to_local(event.position), event.index);return
		if event is InputEventScreenTouch:
			if event.pressed: begin_market_touch(to_local(event.position), event.index)
			else: end_market_touch(to_local(event.position), event.index)
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed: begin_market_touch(to_local(event.position), -1)
			else: end_market_touch(to_local(event.position), -1)
			return
		if event is InputEventMouseMotion and market_touch == -1:
			move_market_touch(to_local(event.position), -1);return
	if event is InputEventScreenDrag and screen == "settings" and not slider_channel.is_empty(): update_slider(to_local(event.position));return
	if event is InputEventMouseMotion and screen == "settings" and not slider_channel.is_empty(): update_slider(to_local(event.position));return
	if event is InputEventMouseButton and screen == "market" and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if not market.discovery_open:
			market.scroll_by(92 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -92)
		return
	if event is InputEventScreenTouch:
		if event.pressed: press_at(to_local(event.position), event.index)
		else: release_touch(event.index)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed: press_at(to_local(event.position), -1)
		else: release_touch(-1)
	elif event is InputEventKey and not event.echo:
		if event.pressed and event.keycode == KEY_C and screen == "run" and intro_left <= 0.0 and special_birds.copier != null:
			special_birds.copier.press()
		elif event.keycode == KEY_SPACE:
			if event.pressed and screen == "run" and runner.sinal.abertura>0.:
				runner.sinal.abertura=0.
				return
			if event.pressed and screen == "run" and runner.transform_left <= 0: jump_touches[-2] = true;jump_held = true;runner.jump()
			elif not event.pressed: release_touch(-2)
		elif event.pressed and event.keycode == KEY_DOWN and screen == "run":
			perform_action("sewer_duck" if runner.sewer.active else ("underbite_dig" if runner.underbite.active() else "journey_sewer"))
		elif event.pressed and event.keycode in [KEY_ESCAPE, KEY_BACK]:
			if screen == "run": perform_action("pause")
			elif screen == "pause": perform_action("resume")
			elif screen != "home": perform_action("back")

func burst(pos: Vector2, color: Color, count: int, glowing: bool = true) -> void :
	effects.spark(pos, color, count)

func show_toast(message: String, duration: float = 2.8) -> void :
	if runner.space.active and screen in ["run","pause"]:
		runner.space.visual.notify(message,1,minf(duration,2.2));toast_left = 0;return
	toast = message;toast_left = duration

func text(value: String, pos: Vector2, size: int = 22, color: Color = CREAM, heading: bool = false, center: bool = false, outline: int = 0) -> void :
	var font = art.title_font if heading else art.body_font
	var point = pos
	if center: point.x -= font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
	if outline > 0: paint_target.draw_string_outline(font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color("1c112b"))
	paint_target.draw_string(font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func wrapped(value: String, pos: Vector2, width: float, size: int = 19, color: Color = CREAM, maximum: int = 4) -> void :
	var line = ""; var row = 0
	for word in value.split(" "):
		var candidate = line + word + " "
		if art.body_font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and not line.is_empty():
			text(line, pos + Vector2(0, row * (size + 9)), size, color)
			row += 1;line = ""
			if row >= maximum: return
		line += word + " "
	if not line.is_empty(): text(line, pos + Vector2(0, row * (size + 9)), size, color)

func panel(rect: Rect2, color: Color, border: Color = Color("70496f"), radius: int = 20, border_size: int = 2, shadow: bool = true) -> void :
	paint_target.draw_style_box(panel_style(color, border, radius, border_size, shadow), rect)

func panel_style(color: Color, border: Color, radius: int, border_size: int, shadow: bool) -> StyleBoxFlat:
	var key = [color, border, radius, border_size, shadow]
	if panel_styles.has(key): return panel_styles[key]
	if panel_styles.size() >= 256: panel_styles.clear()
	var box = StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(border_size)
	box.set_corner_radius_all(radius)
	if shadow:
		box.shadow_color = Color(0.04, 0.02, 0.09, 0.55)
		box.shadow_size = 4;box.shadow_offset = Vector2(0, 6)
	panel_styles[key] = box
	return box

func button(rect: Rect2, label: String, action: String, color: Color = Color("825aab"), icon: int = -2, size: int = 25) -> void :
	var pressed = pressed_button == action
	var face = rect
	if pressed: face.position.y += 3
	panel(face, color.lightened(0.06) if pressed else color, color.lightened(0.28), 18, 3)
	paint_target.draw_line(face.position + Vector2(20, 8), face.position + Vector2(face.size.x - 20, 8), Color(1, 1, 1, 0.13), 3, true)
	var offset = 18.0 if icon >= 0 else 0.0
	if icon >= 0: item_sprite(icon, Vector2(face.position.x + 36, face.get_center().y), 42)
	text(label, face.get_center() + Vector2(offset, size * 0.37), size, CREAM, true, true, 2)
	buttons.append({"rect": rect.intersection(market.layout(full_rect()).grid) if paint_target == market_canvas else rect, "action": action})

func item_sprite(index: int, centre: Vector2, height: float, modulate: Color = Color.WHITE) -> void :
	var texture = art.items[clampi(index, 0, art.items.size() - 1)]
	var size = texture.get_size()
	var draw_size = size * (height / size.y)
	ForegroundOutline.sprite(paint_target, texture, Rect2(centre - draw_size * 0.5, draw_size), modulate)

func creature(kind: int, frame: int, foot: Vector2, height: float, shadow: bool = true, modulate: Color = Color.WHITE) -> void :
	if shadow:
		paint_target.draw_set_transform(Vector2(foot.x, HordeRun.FLOOR + 4), 0, Vector2(height * 0.22, 4))
		paint_target.draw_circle(Vector2.ZERO, 1, Color(0.02, 0.01, 0.05, 0.25))
		paint_target.draw_set_transform(Vector2.ZERO)
	var state = "idle" if frame == 0 else ("rise" if frame == 5 else "run")
	actor.paint(paint_target, kind, foot, height, ui_time * 1.35, state, ui_time, 0, modulate)

func currency() -> void :
	panel(Rect2(1000, 32, 236, 62), Color(0.14, 0.09, 0.2, 0.9), Color("976b65"), 26)
	floating_item(1, Vector2(1038, 62 + sin(ui_time * 3) * 2), 38)
	text(str(data.wallet), Vector2(1070, 77), 31, GOLD, true, false, 2)

func backdrop() -> void :
	if runner.sewer.active and screen in ["run","pause","results"]:
		runner.sewer.visual.background(self,runner.sewer);return
	if runner.sewer.encounter.cutout_pending() and screen in ["run","pause","results"]:
		if runner.sky.active: runner.sky.visual.paint_background(self,runner)
		return # The same clipped street layer is used before and after the first fall.
	if runner.space.active and screen in ["run","pause","results"]:
		if runner.space.visual.ground_visible(runner.space): scenery.paint(paint_target,runner,ui_time)
		runner.space.paint_background(self)
		return
	if screen in ["run", "pause", "results", "cemetery_tomb_scene", "cemetery_coveiro_scene", "cemetery_victory_scene", "cemetery_result", "story_result", "city_arrival_scene", city_chase.SCREEN]:
		if not runner.sky.active or not runner.sky.visual.covers_background(self, runner):
			if not industria.paisagem(self) and not paisagem_livre.paint(self): scenery.paint(paint_target, runner, ui_time)
		if runner.sky.active: runner.sky.visual.paint_background(self, runner)
		if screen == "cemetery_victory_scene":
			var haze := 1.0 - smoothstep(0.46, 6.26, cemetery_victory_scene.elapsed)
			coveiro_battle.fight_view.paint_atmosphere(self, coveiro_battle.fight, haze)
		elif fighting_coveiro():
			coveiro_battle.paint_backdrop(self)
	elif screen in ["home", "market"]:
		home_menu.backdrop(self, full_rect())
	else:
		paint_target.draw_texture_rect(art.background, full_rect().grow(12), false)
	for i in range(8 if screen == "home" else 18):
		var x = fposmod(i * 83.0 + ui_time * (7 + i * 0.35) - runner.world_px * 0.1, 1340) - 30
		var y = 405 + sin(ui_time * 0.5 + i * 2.2) * 115
		paint_target.draw_circle(Vector2(x, y), 3.5, Color(0.75, 1, 0.85, 0.035))
		paint_target.draw_circle(Vector2(x, y), 1.3, Color(0.75, 1, 0.85, 0.2 + sin(ui_time * 2 + i) * 0.1))
	for i in range(0 if screen == "home" else 3):
		var pos = Vector2(fposmod(ui_time * (25 + i * 6) + i * 440, 1460) - 90, 220 + sin(ui_time * 1.1 + i) * 35)
		var flap = sin(ui_time * 13 + i) * 7
		paint_target.draw_colored_polygon(PackedVector2Array([pos + Vector2(-13, flap), pos + Vector2(-6, -3), pos, pos + Vector2(6, -3), pos + Vector2(13, flap), pos + Vector2(5, 4), pos + Vector2(-5, 4)]), Color(0.11, 0.07, 0.2, 0.55))

func ground(offset: float = 0) -> void :
	gameplay_ui.ground(self, offset)
	if fighting_coveiro(): coveiro_battle.paint_ground(self, offset)

func _draw() -> void :
	paint_target = self;buttons.clear()
	if screen == "run" and runner.fabrica.cena != 0:
		industria.filme(self)
		return
	if screen=="story_result" and story.outcome.get("resgate",false):
		torre.arte.resultado(self)
	if screen in ["run","pause"] and torre.ativo():
		torre.arte.desenhar(self,torre)
		if screen=="pause":draw_pause()
		return
	if screen == "avenue_scene":
		if avenue_scene.clip==AvenueScene.Clip.PORTAO:
			if avenue_scene.jogando():return
			var alvo:=Rect2(full_rect().end.x-141,full_rect().position.y,128,52)
			home_menu.register(self,alvo,"avenue_skip")
			home_menu.label(self,"PULAR  »",alvo.get_center()+Vector2(0,-1),16,Color("ccc5dd"),true,120)
			return
		button(Rect2(full_rect().end.x-153,full_rect().position.y+19,125,46),"PULAR","avenue_skip",Color("45344e"),-2,18)
		return
	if screen == "story_opening":
		story_map.opening.paint(self)
		return
	if screen == "cemetery_tomb_intro":
		story_map.tomb_intro.paint(self)
		return
	if screen == "cemetery_tomb_scene":
		if cemetery_arrival_layer.visible:
			draw_run_hud()
		else:
			cemetery_tomb_scene.paint(self)
		return
	if screen == "cemetery_coveiro_scene":
		cemetery_coveiro_scene.paint(self)
		return
	if screen == "cemetery_victory_scene":
		cemetery_victory_scene.paint(self)
		return
	if screen == "city_arrival_scene":
		city_arrival.paint(self)
		return
	if screen == city_chase.SCREEN:
		city_chase.paint(self)
		return
	if screen == city_tunnel_scene.SCREEN:
		city_tunnel_scene.paint(self)
		return
	if screen == "market":
		if market.category == 3:
			paint_target.draw_rect(full_rect(), Color(0.035, 0.012, 0.065, 0.1))
	elif screen not in ["run", "pause", "results", "revive", "prepare", "birds", "story_map", "story", "story_result", "cemetery_result", "graves"]:
		backdrop()
		paint_target.draw_rect(full_rect(), Color(0.035, 0.012, 0.065, 0.045 if screen == "home" else 0.18))
	match screen:
		"birds": birds_ui.paint(self)
		"home": draw_home()
		"story_map": story_map.paint(self)
		"story": story_view.paint_menu(self)
		"story_result": story_view.paint_result(self)
		"cemetery_result": cemetery_view.paint_result(self)
		"market":
			market.paint(self)
			if market.discovery_open:
				market.register_discovery(self)
		"collection": draw_collection()
		"settings": draw_settings()
		"analytics": analytics.paint(self)
		"backup": draw_backup()
		"developer": draw_developer()
		"sprite_lab": draw_sprite_lab()
		"item_lab": item_lab.paint(self)
		"shop": draw_shop()
		"powers": draw_powers()
		"monsters": draw_monsters()
		"worlds": draw_worlds()
		"missions": hub.missions(self)
		"help": draw_help()
		"credits": draw_credits()
		"run":
			if runner.sinal.abertura>0.:
				telhados.abertura(self)
				return
			draw_run_hud()
			if runner.transform_left > 0: draw_transformation_title()
		"pause": draw_pause()
		"results": hub.results(self)
		"prepare": hub.prepare(self)
		"revive": hub.revive(self)
		"graves": hub.graves(self)
		"book": hub.book(self)
		"profile": hub.profile(self)
		"evolution": hub.evolution(self)
	var story_refill_visible := screen in ["story_map", "story", "story_result", "cemetery_result"] and story.refill_open
	if story_refill_visible:
		story_view.paint_refill(self)
	elif screen in ["story_map","story","story_result","cemetery_result"]:
		story_view.voar_carga(self)
	if flash > 0: paint_target.draw_rect(full_rect(), Color(0.62, 1, 0.83, flash * 0.25))
	if screen not in ["pause","story_result"]: ui_effects.paint(paint_target, art, actor)
	if toast_left > 0 and screen!="pause" and runner.transform_left <= 0 and not story_refill_visible and not (screen=="run" and runner.pursuit.warning>=0):
		var width = clampf(art.body_font.get_string_size(toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 50, 320, 1130)
		var toast_y = full_rect().position.y + 190 if runner.space.active and screen in ["run","pause"] else 108.0
		panel(Rect2(640 - width * 0.5, toast_y, width, 48), Color(0.13, 0.08, 0.19, 0.96), Color("c2ab82"), 15)
		text(toast, Vector2(640, toast_y + 30), 19, CREAM, false, true)

func draw_home() -> void :
	home_menu.paint(self)
	hub.home(self)

func draw_shop() -> void :
	text("MELHORIAS DA HORDA", Vector2(67, 99), 39, GOLD, true, false, 5);currency()
	button(Rect2(68, 120, 218, 51), "HORDA", "shop", Color("8054a7"), -2, 21)
	button(Rect2(305, 120, 250, 51), "POWER-UPS", "powers", Color("487385"), -2, 21)
	for i in range(3):
		var item = MonsterCatalog.UPGRADES[i]; var x = 68 + i * 392; var level = int(data.levels[item.id])
		panel(Rect2(x, 197, 364, 343), Color(0.2, 0.12, 0.27, 0.94), Color("785682"), 23, 3)
		paint_target.draw_circle(Vector2(x + 182, 290), 73, Color(0.5, 0.33, 0.59, 0.32))
		if i == 0: actor.paint(paint_target, 0, Vector2(x + 180, 356), 128, ui_time * 1.3, "run", ui_time)
		else: floating_item(item.icon, Vector2(x + 182, 289), 115)
		text(item.name, Vector2(x + 182, 385), 23, CREAM, true, true, 2)
		for n in range(int(item.max)): paint_target.draw_circle(Vector2(x + 152 + n * 30, 414), 7, MINT if n < level else Color("665575"))
		wrapped(item.description, Vector2(x + 28, 459), 306, 19, Color("ded0e7"), 3)
		var full = level >= int(item.max)
		button(Rect2(x + 9, 562, 346, 67), "NO MÁXIMO" if full else str(MonsterCatalog.upgrade_cost(item, level)) + " MOEDAS", "buy_" + str(i), Color("6b7669") if full else Color("9670ba"), -2, 23)
	button(Rect2(68, 656, 218, 47), "VOLTAR", "back", Color("513c67"), -2, 20)

func draw_monsters() -> void :
	text("MONSTROS DA HORDA", Vector2(67, 99), 42, GOLD, true, false, 5);currency()
	for i in range(2):
		var x = 68 + i * 591; var owned = i in data.owned
		panel(Rect2(x, 159, 551, 454), Color(0.18, 0.11, 0.25, 0.95), MINT if owned else Color("76527d"), 22, 3)
		actor.paint(paint_target, i, Vector2(x + 145, 424), 190, ui_time * 1.25 + i * 0.4, "run" if owned else "idle", ui_time, 0, Color.WHITE if owned else Color(0.1, 0.06, 0.16, 1))
		if not owned: text("?", Vector2(x + 145, 341), 46, Color("bba4ce"), true, true, 3)
		text(MonsterCatalog.MONSTERS[i].name.to_upper(), Vector2(x + 281, 221), 29, MonsterCatalog.MONSTERS[i].color, true, true, 2)
		var note = "Seu primeiro monstro. Sempre disponível." if i == 0 else "Ao desbloquear, cada civil tem 30% de chance de virar um esqueleto."
		wrapped(note, Vector2(x + 279, 293), 240, 21, CREAM, 5)
		text("70% ZUMBI / 30% ESQUELETO" if 1 in data.owned else "CIVIS VIRAM ZUMBIS", Vector2(x + 275, 493), 19, MINT, true, true)
		button(Rect2(x + 30, 536, 491, 57), "NA HORDA" if owned else "LIBERAR • 1000 MOEDAS", "skin_" + str(i), Color("557d70") if owned else Color("8054a7"), -2, 22)
	button(Rect2(68, 647, 240, 59), "VOLTAR", "back", Color("513c67"), -2, 22)
	button(Rect2(939, 647, 270, 59), "POWER-UPS", "powers", Color("487385"), -2, 22)

func draw_help() -> void :
	pages.help(self)

func run_victory() -> bool:
	return (screen == "story_result" and bool(story.outcome.get("won", false))) \
		or (screen == "cemetery_result" and runner.cemetery_mission.won)

func draw_run() -> void :
	if runner.sewer.active:
		runner.sewer.visual.paint(self,runner.sewer);effects.paint(paint_target,art,actor);return
	if runner.space.active:
		if runner.space.visual.ground_visible(runner.space): ground(runner.world_px)
		runner.space.paint(self)
		effects.paint(paint_target,art,actor)
		reliquary_view.paint_open(self, true)
		return
	if runner.sky.active and scenery.view_bottom < runner.FLOOR - 220.0:
		runner.sky.visual.paint(self, runner)
		effects.paint(paint_target, art, actor)
		return
	var captured_by_id: Dictionary = {}
	var victory := run_victory()
	var scenery_entities: Array = [] if victory else runner.entities
	if runner.sinal.ativo: telhados.pisos(self)
	elif torre.ligada: torre.arte.passarela(self)
	elif not pit_view.active(): ground(runner.world_px)
	city_tunnel_scene.paint_passage(self)
	if runner.fabrica.ativo: industria.ataque(self)
	elif runner.is_story_course() and story.active() and not runner.sinal.ativo: story_view.paint_exit(self)
	runner.sky.visual.launcher(self, runner)
	draw_sewer_marker()
	runner.sky.visual.paint_landing(self, runner)
	effects.paint_wrecks(paint_target, art, ui_time, scenery.view_left)
	if not runner.sinal.ativo and not torre.ligada:
		if runner.fabrica.visivel(runner)>=0: industria.piso.porticos(self)
		else: scenery.paint_front(paint_target, runner)
	if runner.pursuit.active and not victory: scenery.avenue.truck(self)
	if special_birds.bill != null:
		special_birds.bill.paint_street(self)
	effects.draw_trails(paint_target, actor, runner.elapsed)
	runner.blessings.paint(self,false)

	for e in scenery_entities:
		if runner.sinal.ativo: break
		if e.taken or e.kind not in ["gap", "collapse"] or e.x + e.width < scenery.view_left or e.x > scenery.view_right: continue
		var floor_y = float(e.y)
		if e.kind == "collapse" and not e.get("collapsed", false):
			HordeTerrainArt.collapse(self, e);continue
		var gap := Rect2(e.x, floor_y, e.width, scenery.view_bottom - floor_y)
		if not art.vale.paint_bridge_gap(paint_target, runner, gap, scenery.view_right) and not pit_view.active():
			HordeTerrainArt.paint_pit(self, gap)
		if e.kind == "collapse": HordeTerrainArt.collapse(self, e)
		if e.kind == "gap" and runner.tutorial_hints() and e.x > HordeRun.ANCHOR: text("SEGURE!" if e.get("long_jump", false) else "PULO!", Vector2(e.x + e.width * 0.5, floor_y - 28), 16, CORAL, true, true, 3)
	awakening_view.paint_road(self)
	if not victory:
		scrap_view.paint_road(self)
		bone_view.paint_steps(self)
		titan_view.paint_road(self)
		gravewing_view.fire.paint_road(self)
		underbite_view.paint_road(self)
		unleashed_view.paint_road(self)
	var scrap_target: Dictionary = scrap_view.next_target(runner)
	if not victory: webbound_view.paint_reel(self)
	if runner.pursuit.active and not victory and not runner.sewer.active:
		scenery.avenue.incidents.street(self,scenery.avenue)
	for e in scenery_entities:
		if (e.taken and not e.get("barao_visible",false)) or e.x + float(e.width) * 0.5 < scenery.view_left - 100 or e.x - float(e.width) * 0.5 > scenery.view_right + 100: continue
		if runner.sinal.ativo and (e.kind in ["city_relay","fita"] or e.has("tel")):
			telhados.item(self,e)
			continue
		if e.kind in ["civilian", "soldier", "police"] and e.state == "capture":
			var id = int(e.capturer)
			if not captured_by_id.has(id): captured_by_id[id] = []
			captured_by_id[id].append(e)
			continue
		var bob = sin(ui_time * 4 + e.bob) * 5
		if e.kind == "wreck":
			scenery.avenue.wreck(self,e)
			continue
		if MonsterCatalog.VEHICLES.has(e.kind):
			if e.has("barao_park_at"):
				BaraoPurchaseArt.paint_parked(self, e)
			else:
				draw_vehicle(e)
			if e.has("city_signal"):
				CityStoryArt.cargo(self, e)
			if e == scrap_target:
				scrap_view.mark(self, e)
			continue
		if HordeBonusDirector.concealed(e.kind):
			reliquary_view.pickup(self, Vector2(e.x, e.y), ui_time + float(e.bob) * 0.16)
			continue
		if e.has("city_cargo_phase"):
			city_chase.paint_cargo(self, paint_target, e)
			continue
		match e.kind:
			"city_relay", "city_sign":
				CityStoryArt.entity(self, e)
			"chapter_key", "chapter_seal", "chapter_tomb", "chapter_exit":
				cemetery_view.paint_entity(self, e)
			"bill_selo": BillScenes.paint_seal(paint_target, Vector2(e.x, e.y), ui_time)
			"space_brain": runner.space.paint_pickup(self,Vector2(e.x,e.y + bob))
			"sewer_key":
				preload("res://scripts/bird_art.gd").prop(paint_target,"jetski",Vector2(e.x,e.y+bob),58,sin(ui_time*2)*.04)
				text("ESGOTO",Vector2(e.x,e.y-60),15,MINT,true,true,2)
			"coin":
				if e.get("dinheiro_vivo", false):
					BillVaultArt.paint_coin(self, e, bob)
				elif e.has("barao_bag"):
					BaraoPurchaseArt.paint_bag(self, e)
				else:
					floating_item(1, Vector2(e.x, e.y + bob), run_coin_height(HordeBalance.COIN_DIAMETER))
			"hump":
				var points = PackedVector2Array([Vector2(e.x - 60, HordeRun.FLOOR), Vector2(e.x - 44, HordeRun.FLOOR - 21), Vector2(e.x - 15, HordeRun.FLOOR - 61), Vector2(e.x + 20, HordeRun.FLOOR - 66), Vector2(e.x + 46, HordeRun.FLOOR - 28), Vector2(e.x + 60, HordeRun.FLOOR)])
				paint_target.draw_colored_polygon(points, Color("58465c"));paint_target.draw_polyline(points, Color("a9a38c"), 5, true)
			"civilian", "police":
				if e.state == "webbound_delivery": webbound_view.paint_delivery(self, e)
				else: draw_civilian(e)
			"crate":
				if not scenery.city_alley.paint_crate(scenery, paint_target, runner, e):
					item_sprite(6, Vector2(e.x, e.y - 36), 72)
			"spikes": item_sprite(8, Vector2(e.x, e.y - 24), 48)
			"bomb", "air_bomb":
				var aerial = e.kind == "air_bomb"
				var point = Vector2(e.x, e.y if aerial else e.y - HordeTuning.BOMB_HEIGHT * 0.5)
				var flinch = preload("res://scripts/toc_toc_art.gd").flinch(e,runner.elapsed)
				scenery.sprite(paint_target, art.ritual[3] if aerial else art.props[0], point,
					85.8 if aerial else HordeTuning.BOMB_HEIGHT, Color.WHITE,
					sin(ui_time * 7 + e.bob) * 0.07 + flinch, false, true)
				draw_fuse(point + Vector2(9, -34 if aerial else -32), ui_time + e.bob)
				if e == scrap_target:
					scrap_view.mark(self, e)
				if runner.tutorial_hints() and aerial and e.get("cluster_first", true): text("PULE" if e.y > HordeRun.FLOOR - 130 else "POR BAIXO", point + Vector2(0, -52), 15, CORAL, true, true, 2)
			"soldier": runner.soldier.paint(paint_target, e)
			"bullet", "soldier_blast", "barao_shot": runner.soldier.paint_projectile(paint_target, e)
			"eye": preload("res://scripts/reliquias_mapa.gd").gema(paint_target,Vector2(e.x,e.y+bob),37.,ui_time)
			"helicopter":
				scenery.helicopter(paint_target, Vector2(e.x, e.y), 185, ui_time, sin(ui_time * 2) * 0.06)
				if runner.tutorial_hints(): text("PULE!" if e.y > HordeRun.FLOOR - 180 else "POR BAIXO", Vector2(e.x, e.y - 125), 16, CORAL, true, true, 2)
	var visible = HordeCrowdVisibility.visible(runner)
	passenger_captures.paint(paint_target, art, runner, false)
	crowd_drawn = visible.size()
	if screen == "cemetery_victory_scene":
		cemetery_victory_scene.paint_world(self)
		effects.paint(paint_target, art, actor)
		scenery.paint_cemetery_foreground(paint_target, runner)
		return

	if runner.sky.active:
		runner.sky.visual.paint(self, runner)
		effects.paint(paint_target, art, actor)
		return
	if not victory:
		awakening_view.paint_collection(self)
		scrap_view.paint_cast(self)
		bone_view.paint_cast(self)
		titan_view.paint_cast(self)
		gravewing_view.paint_cast(self)
		webbound_view.paint_cast(self)
		webbound_view.paint_tug(self)
		underbite_view.paint_cast(self)
	var draw_order: Array = visible.keys()
	var contact_view := scenery.view_rect()
	var quake_intro: bool = runner.awakening_transforming()
	var scrap_intro: bool = runner.scrap.transforming(runner)
	var bone_intro: bool = runner.bone_spring.transforming(runner)
	var titan_intro: bool = runner.titan.transforming(runner)
	var titan_mix := 0.0 if victory else titan_view.mix(runner)
	var gravewing_intro: bool = runner.gravewing.transforming(runner)
	var gravewing_mix := 0.0 if victory else gravewing_view.mix(runner)
	var webbound_intro: bool = runner.webbound.transforming(runner)
	var webbound_mix := 0.0 if victory else webbound_view.mix(runner)
	var underbite_intro: bool = runner.underbite.transforming(runner)
	var unleashed_intro: bool = runner.unleashed.transforming(runner)
	var underbite_mix := 0.0 if victory else underbite_view.mix(runner)
	if gravewing_mix > 0.0:
		draw_order = range(runner.members.size())
		crowd_drawn = draw_order.size()
	var scrap_light := 0.0 if victory else scrap_view.charge_gleam(runner)
	var progress: float = runner.transform_progress()
	var chase_shot: bool = screen == city_chase.SCREEN
	draw_order.sort_custom(func(a, b):
		var ay = float(runner.members[a].y) - runner.member_depth(a)
		var by = float(runner.members[b].y) - runner.member_depth(b)
		if is_equal_approx(ay, by) and runner.member_lane(a) != runner.member_lane(b): return runner.member_lane(a) > runner.member_lane(b)
		return runner.member_x(a) < runner.member_x(b) if is_equal_approx(ay, by) else ay < by)
	for i in draw_order:
		var member = runner.members[i]
		if member.get("agourinho_hidden",false):continue
		if intro_left>0: continue
		for captive in captured_by_id.get(int(member.id), []): draw_civilian(captive)
		if titan_mix >= 0.999:
			continue
		var kind = int(member.get("death_kind", member.kind)) if member.falling else (runner.perk_kind if runner.perk_left > 0 else int(member.kind))
		if not member.falling and member.attack_left > 0.0: kind = int(member.get("attack_kind", kind))
		var state = animation_state(member)
		var foot = Vector2(runner.member_x(i), member.y - runner.member_depth(i))
		if state == "fly": foot.y += sin(runner.elapsed * 7 + i) * 3
		var height = 112.0 * (1.4 if runner.perk_kind == 2 and runner.perk_left > 0 and int(runner.power_levels.get("mask_size", 0)) > 0 else 1)
		var attack_duration: float = float(member.get("attack_duration", 0.62))
		var phase = (attack_duration - float(member.attack_left)) / attack_duration if state == "capture" else float(member.run_phase)
		if runner.fabrica.ativo and runner.fabrica.fase==1 and not member.falling:
			var duelo = runner.fabrica.duelo
			if member.id==duelo.portador and runner.elapsed-duelo.pegou<duelo.SOLTAR+.12:
				state="capture"
				phase=clampf((runner.elapsed-duelo.pegou)/(duelo.SOLTAR+.12),0.,1.)
		if chase_shot:
			foot.x -= city_chase.horde_entrance() * 148.0
			phase += (city_chase.elapsed - city_chase.DURATION) * 1.45
		if kind == 2 and state == "push":
			phase = 1.0 - float(member.mask_flip_left) / HordeMaskedApprovedSprite.FLIP_SECONDS if float(member.get("mask_flip_left", 0)) > 0.0 else minf(0.37, (runner.elapsed - float(member.get("mask_push_at", runner.elapsed))) / HordeMaskedApprovedSprite.FLIP_SECONDS)
		if kind == 2 and state == "panic": phase = 1.0 - float(member.get("hurt_left", 0)) / HordeMaskedApprovedSprite.DAMAGE_SECONDS
		if kind == 3 and state == "push": phase = clampf((0.42 - float(member.push_left)) / 0.42, 0.0, 1.0)
		if kind == 3 and state == "panic": phase = clampf(1.0 - (fly_panic_until - runner.elapsed) / HordeFlyApprovedSprite.DAMAGE_SECONDS, 0.0, 1.0)
		if not member.falling and underbite_mix < 0.05:
			var surface_y := float(member.get("surface_y", runner.ground_y(member.x))) - runner.member_depth(i)
			if not art.vale.paint_actor_contact(paint_target, runner, foot, surface_y, height * 0.46, contact_view):
				var shadow_size = clampf(1 - (runner.ground_y(member.x) - member.y) / 420, 0.25, 1)
				paint_target.draw_set_transform(Vector2(foot.x, surface_y + 4), 0, Vector2(23 * shadow_size, 4 * shadow_size))
				paint_target.draw_circle(Vector2.ZERO, 1, Color(0.02, 0.01, 0.05, 0.28 * shadow_size))
				paint_target.draw_set_transform(Vector2.ZERO)
		var blink = Color(1, 1, 1, 0.45) if runner.hit_grace > 0 and not member.get("agourinho_protection",false) and int(ui_time * 14) % 2 == 0 else Color.WHITE
		if runner.pursuit.active and runner.elapsed-runner.pursuit.crash_at < .1: blink = Color.WHITE
		blink.a *= 1.0 - titan_mix
		if quake_intro:
			foot.y -= sin(progress * PI) * 22.0
			awakening_view.paint_charge(paint_target, foot, height, progress)
		if scrap_light > 0.001 and not member.falling:
			var grounded: bool = absf(float(member.y) - float(runner.ground_y(member.x))) < 13.0
			scrap_view.stride(self, foot, height, phase, i, scrap_light, grounded)
			if kind == 0:
				blink = scrap_view.bronze_tint(scrap_light, blink.a)
		var bone_mix := 0.0 if victory else bone_view.strength(runner, int(member.formation_rank))
		if bone_intro and not member.falling:
			foot.y -= 18.0 * sin(PI * progress) * smoothstep(0.23, 0.58, progress)
		if not victory and runner.grave_grinder.active() and grinder_view.load_art():
			grinder_view.paint_member(self, member, foot, blink)
		elif underbite_mix > 0.0 and not member.falling:
			if underbite_mix < 0.999:
				actor.paint(paint_target, kind, foot, height, phase, state, runner.elapsed, float(member.land_left),
					Color(blink, blink.a * (1.0 - underbite_mix)))
			underbite_view.paint_member(self, member, foot, Color(blink, blink.a * underbite_mix))
		elif webbound_mix > 0.0 and not member.falling:
			if webbound_mix < 0.999:
				actor.paint(paint_target, kind, foot, height, phase, state, runner.elapsed, float(member.land_left),
					Color(blink, blink.a * (1.0 - webbound_mix)))
			webbound_view.paint_member(self, member, foot, webbound_mix)
		elif bone_mix > 0.0:
			if bone_mix < 0.999:
				actor.paint(paint_target, kind, foot, height, phase, state, runner.elapsed + i * 0.071, float(member.land_left), Color(blink, blink.a * (1.0 - bone_mix)), false, float(member.air_pose), true, float(member.air_time), float(member.vy), runner.cosmetics_for(member, kind))
			bone_view.paint_member(self, member, foot, height, phase, state, int(member.formation_rank), Color(blink, blink.a * bone_mix))
		elif runner.transform_left > 0 and not quake_intro and not scrap_intro and not bone_intro and not titan_intro and not gravewing_intro and not webbound_intro and not underbite_intro and not unleashed_intro:
			var blend = smoothstep(0.16 + i * 0.007, 0.84 + i * 0.006, progress)
			foot.y -= sin(progress * PI) * 22
			var from_kind = runner.transform_from_kind if runner.transform_from_kind >= 0 else int(member.kind)
			actor.paint(paint_target, from_kind, foot, height, phase, "run", runner.elapsed, 0, Color(1, 1, 1, 1 - blend),false,1.0,true,-1.0,0.0,runner.cosmetics_for(member,from_kind))
			actor.paint(paint_target, runner.transform_kind, foot, height * (0.9 + blend * 0.1), phase, "fly" if runner.transform_kind == 3 else "run", runner.elapsed, 0, Color(1, 1, 1, blend),false,1.0,true,-1.0,0.0,runner.cosmetics_for(member,runner.transform_kind))
			scenery.sprite(paint_target, art.power(runner.transform_kind, ui_time), foot - Vector2(0, 56), height * 1.18, Color(1, 1, 1, sin(progress * PI) * 0.48), progress * 0.15)
			for j in range(3):
				var centre = foot - Vector2(0, 51)
				var a = ui_time * 6 + j * TAU / 3
				var bolt = PackedVector2Array()
				for k in range(5):
					var angle = a + k * 0.38
					bolt.append(centre + Vector2(cos(angle), sin(angle)) * (36 + (k % 2) * 15))
				paint_target.draw_polyline(bolt, Color(0.65, 1, 0.96, sin(progress * PI) * 0.9), 2.4, true)
		else:
			if kind == 3 and actor.fly_approved.has_assets():
				paint_fly_smooth(member, foot, height, phase, state, blink, i)
			else:
				actor.paint(paint_target, kind, foot, height, phase, state, runner.elapsed + i * 0.071, float(member.land_left), blink, false, float(member.air_pose), true, float(member.air_time), float(member.vy), runner.cosmetics_for(member, kind))
	if runner.fabrica.ativo and runner.fabrica.fase==1 and not runner.inside_tunnel():
		industria.gorila.cargas.devolver(industria,self)
	titan_view.paint(self, titan_mix)
	gravewing_view.paint(self, gravewing_mix)
	webbound_view.paint_rescue(self)
	if not victory: grinder_view.paint_flight(self)
	if not victory: underbite_view.paint_debris(self)
	if not victory: unleashed_view.paint(self)
	if runner.fabrica.ativo and runner.fabrica.fase == 0: industria.resgate(self)
	shield_art.paint(paint_target)
	passenger_captures.paint(paint_target, art, runner, true)
	runner.blessings.paint(self)
	if not victory:
		effects.paint(paint_target, art, actor)
		reliquary_view.paint_open(self)
		scrap_view.paint_impacts(self)
		bone_view.paint_aftermath(self)
		if runner.pursuit.active: scenery.avenue.impact(self)
	scenery.paint_cemetery_foreground(paint_target, runner)
	if runner.is_story_course() and runner.area() == MonsterCatalog.VALE_ANOMALIAS:
		art.vale.paint_story_manifestation(paint_target, runner, scenery.view_rect())
	if screen == "cemetery_coveiro_scene":
		cemetery_coveiro_scene.paint_world(self)
	elif fighting_coveiro():
		coveiro_battle.paint_world(self)
	if lab_active and lab_hitboxes: draw_collision_guides()

func draw_run_hud() -> void :
	gameplay_ui.hud(self)
	vigia_diaria.painel(self)
	if runner.fabrica.ativo: industria.painel(self)
	elif runner.is_story_course() and story.active() and not runner.sewer.active: story_view.paint_hud(self)
	if runner.pursuit.active and not runner.sewer.active: scenery.avenue.hud(self)
	if fighting_coveiro():
		coveiro_battle.fight_view.paint_hud(self, coveiro_battle.fight)
	elif runner.cemetery_mission.active():
		cemetery_view.paint_hud(self)
	if screen == "run":
		if special_birds.bill != null: special_birds.bill.paint_controls(self)
		if special_birds.rabisco != null: special_birds.rabisco.controls(self, special_birds.rabisco_ready())
		var slot = runner.bird.tranco_slot()
		if slot != null:
			slot.tranco.paint_drawer(self)
	if not runner.space.active: hub.draw_run_notice(self)
	if perfect_left > 0 and not runner.sinal.ativo and not runner.space.active and (not runner.pursuit.active or runner.sewer.active):
		var alpha = minf(1,perfect_left*3)
		var centre = Vector2(full_rect().get_center().x,full_rect().position.y+(268 if runner.space.active else 234))
		if torre.ligada:centre.y=full_rect().position.y+148.
		text("PERFECT!",centre+Vector2(0,sin((1.8-perfect_left)*5)*4),49,Color(GOLD,alpha),true,true,6)

func draw_pause() -> void :
	views.pause(self)

func draw_sewer_marker() -> void:
	var encounter = runner.sewer.encounter
	if not encounter.cutout_pending(): return
	var x = (encounter.left(runner) + encounter.right(runner)) * .5
	if x < scenery.view_left - 130.0 or x > scenery.view_right + 130.0: return
	var floor_y = runner.FLOOR
	var rect = Rect2(x - 118.0, floor_y - 113.0, 236.0, 57.0)
	panel(rect, Color("241b32"), Color("9a785d"), 9)
	text("ESGOTO", Vector2(x, rect.position.y + 23.0), 19, MINT, true, true)
	text("SALTO LONGO: SEGURE", Vector2(x, rect.position.y + 44.0), 14, CREAM, true, true)
	paint_target.draw_line(Vector2(x,floor_y-50),Vector2(x,floor_y-18),Color("9a785d"),2.0,true)

func draw_results() -> void :
	views.results(self)

func saved_ids(value) -> Array[int]:

	var ids: Array[int] = []
	if value is Array:
		for kind in value:
			if (kind is int or kind is float) and int(kind) == kind and int(kind) not in ids:
				ids.append(int(kind))
	return ids

func validate_save(value) -> Dictionary:
	if not value is Dictionary or int(value.get("version", 0)) not in [1, 2, 3, 4, 5, 6, 7]: return MonsterCatalog.defaults()
	var result = MonsterCatalog.defaults()
	result.wallet = clampi(int(value.get("wallet", 120)), 0, 9999999)
	result.best = clampi(int(value.get("best", 0)), 0, 9999999)
	result.runs = maxi(0, int(value.get("runs", 0)))
	result.tutorial_complete = bool(value.get("tutorial_complete", result.runs > 0))
	result.audio = bool(value.get("audio", true))
	var mix = value.get("audio_levels", {})
	if mix is Dictionary:
		for channel in ["music", "effects", "voices"]: result.audio_levels[channel] = clampf(float(mix.get(channel, result.audio_levels[channel])), 0, 1)
	result.player_level = clampi(int(value.get("player_level", 1)), 1, 500)
	result.level_souls = clampi(int(value.get("level_souls", 0)), 0, HordeProgress.level_target(int(result.player_level)) - 1)
	for key in ["total_souls", "best_souls", "active_souls"]: result[key] = clampi(int(value.get(key, 0)), 0, 9999999)
	result.ritual_progress = clampi(int(value.get("ritual_progress", 0)), 0, 99)
	result.ritual_ready = bool(value.get("ritual_ready", false))
	var pending = value.get("ritual_pending", [])
	var pending_keys = {}
	if pending is Array:
		for item in pending.slice(0, 300):
			if not item is Dictionary: continue
			var key = str(item.get("key", ""))
			if key.is_empty() or key.length() > 60 or pending_keys.has(key): continue
			pending_keys[key] = true
			result.ritual_pending.append({"key": key, "title": str(item.get("title", "Missão")).left(120), "points": clampi(int(item.get("points", 0)), 1, 9000)})
	var areas = value.get("areas", [])
	if areas is Array:
		result.areas = MonsterCatalog.unlocked_route(areas)
	var raw_levels = value.get("levels", {})
	if raw_levels is Dictionary:
		for item in MonsterCatalog.UPGRADES: result.levels[item.id] = clampi(int(raw_levels.get(item.id, 0)), 0, int(item.max))
	var owned = saved_ids(value.get("owned", []))
	if owned is Array and 1 in owned: result.owned.append(1)
	result.cemetery_mission = CemeteryMission.progress(value.get("cemetery_mission", 0))
	result.cemetery_seals = CemeteryMission.seal_mask(value.get("cemetery_seals", 0))
	result.cemetery_keys_ready = int(result.cemetery_mission) == CemeteryMission.Act.KEYS and value.get("cemetery_keys_ready", false) == true
	result.skin = 1 if value.get("skin", 0) == 1 and 1 in result.owned else 0
	var power_owned = saved_ids(value.get("power_owned", []))
	if (power_owned is Array and 2 in power_owned) or (int(value.get("version", 0)) < 5 and owned is Array and 2 in owned): result.power_owned.append(2)
	var power_levels = value.get("power_levels", {})
	for item in MonsterCatalog.POWER_UPGRADES:
		var legacy = int(raw_levels.get("perk", 0)) if raw_levels is Dictionary and int(value.get("version", 0)) < 5 and item.id in ["fly_time", "mask_time"] else 0
		var extra = 1 if item.kind == 3 and owned is Array and 3 in owned and int(value.get("version", 0)) < 5 else 0
		result.power_levels[item.id] = clampi(int(power_levels.get(item.id, legacy + extra)) if power_levels is Dictionary else legacy + extra, 0, int(item.max))
	result.mission_tier = clampi(int(value.get("mission_tier", 0)), 0, 9999)
	result.missions_completed = clampi(int(value.get("missions_completed", 0)), 0, 99999)
	var claimed = value.get("claimed", [])
	if int(value.get("version", 0)) == 1:
		if claimed is Array:
			for challenge in MonsterCatalog.CHALLENGES:
				if challenge.id in claimed: result.claimed.append("0:" + str(challenge.id))
			result.missions_completed = result.claimed.size()
			if result.claimed.size() == 3: result.mission_tier = 1;result.claimed.clear()
	else:
		var progress = value.get("mission_progress", {})
		for challenge in MonsterCatalog.active_missions(result.mission_tier):
			if claimed is Array and challenge.key in claimed: result.claimed.append(challenge.key)
			if progress is Dictionary: result.mission_progress[challenge.id] = clampi(int(progress.get(challenge.id, 0)), 0, int(challenge.target))
			if challenge.key in result.claimed: result.mission_progress[challenge.id] = int(challenge.target)
	HordeMeta.migrate(result, value)
	result.merge(preload("res://scripts/bird_catalog.gd").migrate(value),true)
	result.story = StoryCampaign.restore(value.get("story"))
	StoryCampaign.Fabrica.migrar(result)
	if result.cemetery_mission == CemeteryMission.Act.COMPLETE:
		result.story.cleared = maxi(int(result.story.cleared), StoryCampaign.CITY_CHAPTER)
	result.balance_v132 = true
	result.sewer_event_v138 = true
	result.journey_events_v139 = true
	if not bool(value.get("journey_events_v139",false)) and power_levels is Dictionary:
		for level in range(clampi(int(power_levels.get("space_time",0)),0,3)):
			result.wallet = mini(9999999,int(result.wallet)+650*(level+1)*(level+1))
	if not bool(value.get("sewer_event_v138",false)) and power_levels is Dictionary:
		for level in range(clampi(int(power_levels.get("sewer_time",0)),0,3)):
			result.wallet = mini(9999999,int(result.wallet)+650*(level+1)*(level+1))
	if not bool(value.get("balance_v132",false)) and raw_levels is Dictionary:
		var refund = 0
		for key in ["jump","magnet"]:
			for n in range(clampi(int(raw_levels.get(key,0)),0,3)): refund += (420 if key == "jump" else 360)*(n+1)*(n+1)
		result.wallet = mini(9999999,int(result.wallet)+refund)
	result.levels.jump = 0;result.levels.magnet = 0
	for power in MonsterCatalog.POWERS:
		if power.kind in power_owned and power.kind not in result.power_owned: result.power_owned.append(power.kind)
	HordeMissionCatalog.migrate(result,value,MonsterCatalog.active_missions(result.mission_tier))
	return result

func apply_test_funds() -> bool:
	if not bool(ProjectSettings.get_setting("testing/catalog_funds_enabled",false)): return false
	var changed = int(data.wallet)<1000000 or int(data.eyes)<10000
	data.wallet = maxi(int(data.wallet),1000000)
	data.eyes = maxi(int(data.eyes),10000)
	return changed

func read_save(path: String = SAVE_PATH) -> Dictionary:
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate): continue
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if parsed is Dictionary and int(parsed.get("version", 0)) in [1, 2, 3, 4, 5, 6, 7]: return validate_save(parsed)
	return MonsterCatalog.defaults()

func save_game(path: String = SAVE_PATH) -> bool:
	if lab_active: return true
	if (test_mode or capture_mode) and path == SAVE_PATH: return true
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file: return false
	file.store_string(JSON.stringify(data));file.flush();file.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path + ".bak")
		if DirAccess.rename_absolute(path, path + ".bak") != OK: return false
	return DirAccess.rename_absolute(path + ".tmp", path) == OK

func _notification(what: int) -> void :
	if what == NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(sound):
		if screen=="avenue_scene" and avenue_scene.clip==AvenueScene.Clip.PORTAO and avenue_scene.jogando() and not avenue_scene.pausado:avenue_scene.pausar()
		analytics.flush()
		if screen == "run": change_screen("pause")
		save_game()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(sound):
		if screen == "run": perform_action("pause")
		elif screen == "pause": perform_action("resume")
		elif screen != "home": perform_action("back")
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(sound):
		analytics.flush();save_game()

func run_tests() -> void :
	var suite = load("res://tests/self_test.gd").new()
	add_child(suite)
	await suite.run(self)

func capture_frame(path: String) -> void :
	configure_layout();world_canvas.queue_redraw();foreground_canvas.queue_redraw();queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	if not path.contains("/frame-"): print("HORDE_CAPTURE " + path)

func preview_course(world: float = 0, count: int = 4, kind: int = 0) -> void :
	data.levels.horde = 0;data.skin = kind
	start_run();capture_freeze = true
	runner.entities.clear();runner.events.clear();runner.next_segment = 99999
	runner.world_px = world;runner.speed = 350;runner.rng.seed = 4014
	while runner.active_count() < count: runner.add_member(runner.recruit_kind(), false)
	if kind != 0:
		for member in runner.members: member.kind = kind
	runner.update_tunnels();runner.events.clear()
	scenery.update(0.1, runner)

func preview_ticks(count: int, held: bool = false) -> void :
	for i in range(count):
		runner.advance(1.0 / 60, held);consume_run_events();update_run_visuals(1.0 / 60)
		check_challenges();ui_time += 1.0 / 60
	toast_left = 0;flash = 0;shake = 0

func preview_collect_souls(count: int) -> void :
	for i in range(count):
		var person = runner.add_entity("civilian", HordeRun.ANCHOR, HordeRun.FLOOR, i % 3)
		person.vx = 0;person.pose = "run";person.group = 999
		preview_ticks(45)
	for i in range(40): runner.add_entity("coin", HordeRun.ANCHOR, HordeRun.FLOOR - 48)
	preview_ticks(2)

func capture_preview() -> void :
	capture_freeze = true
	await get_tree().create_timer(0.4).timeout
	var path = OS.get_environment("HORDE_CAPTURE_PATH")
	if path.is_empty(): path = "user://NoiteDaHorda-menu.png"
	var base = path.get_basename().trim_suffix("-menu")
	await capture_frame(base + "-menu.png")
	perform_action("shop"); await capture_frame(base + "-shop.png")
	perform_action("monsters"); await capture_frame(base + "-monsters.png")
	perform_action("worlds"); await capture_frame(base + "-worlds.png")
	selected_power = 3;perform_action("powers"); await capture_frame(base + "-powers-fly.png")
	selected_power = 2; await capture_frame(base + "-powers-locked.png")
	data.wallet = 15000;buy_power(2)
	for i in range(1, 6): buy_power_upgrade(i)
	toast_left = 0
	await capture_frame(base + "-powers-mask.png")
	data = MonsterCatalog.defaults()
	preview_course(1100, 4)
	for i in range(3): runner.add_entity("civilian", 620 + i * 110, HordeRun.FLOOR, i)
	runner.add_entity("bomb", 970);runner.add_entity("air_bomb", 1140, HordeRun.FLOOR - 190)
	for i in range(6): runner.add_entity("coin", 540 + i * 76, HordeRun.FLOOR - 155)
	runner.jump();preview_ticks(11, true)
	await capture_frame(base + "-run.png")
	perform_action("pause"); await capture_frame(base + "-pause.png")
	ui_time += 0.16; await capture_frame(base + "-pause-animated.png");perform_action("resume")
	for kind in range(4):
		preview_course(0, 1, kind)
		var npc = runner.add_entity("civilian", HordeRun.ANCHOR + 7, HordeRun.FLOOR, kind % 3);npc.vx = 0;npc.pose = "run"
		preview_ticks(14)
		await capture_frame(base + "-capture-" + ["zombie", "skeleton", "masked", "fly"][kind] + ".png")
	preview_course(22300, 4)
	runner.add_entity("police", 660);runner.add_entity("civilian", 850, HordeRun.FLOOR, 1)
	await capture_frame(base + "-police.png")
	preview_course(2000, 4)
	var car = runner.add_entity("car", HordeRun.ANCHOR + float(MonsterCatalog.VEHICLES.car.width) * 0.5 + 12)
	while car.contacts.size() < 2 and not car.taken: preview_ticks(1)
	await capture_frame(base + "-vehicle-count.png")
	preview_ticks(45); await capture_frame(base + "-passengers.png")
	for name in MonsterCatalog.VEHICLES:
		preview_course(22300, 4)
		effects.smash(Vector2(730, HordeRun.FLOOR - float(MonsterCatalog.VEHICLES[name].height) * 0.5), name, 0.62)
		effects.update(1.7, 0)
		await capture_frame(base + "-burning-" + name + ".png")
	preview_course(1100, 4)
	runner.add_entity("crystal", 660, HordeRun.FLOOR - 65);runner.add_entity("mask", 930, HordeRun.FLOOR - 65)
	await capture_frame(base + "-pickups.png")
	runner.grant_perk(3);preview_ticks(45); await capture_frame(base + "-transform-early.png")
	preview_ticks(60); await capture_frame(base + "-transform-fly.png")
	preview_ticks(125);runner.add_entity("gap", 520, HordeRun.FLOOR, 0, 310);runner.add_entity("bomb", 950)
	await capture_frame(base + "-perk.png")
	preview_course(17850, 8); await capture_frame(base + "-tunnel-entry.png")
	preview_course(19050, 8); await capture_frame(base + "-tunnel.png")
	var tunnel = runner.tunnels[0];preview_course(float(tunnel.entry) + float(tunnel.length) - 160, 8)
	await capture_frame(base + "-tunnel-exit.png")
	preview_course(22300, 8)
	runner.add_entity("bus", 970);runner.add_entity("bomb", 600)
	runner.add_entity("soldier", 760);runner.add_entity("helicopter", 770, HordeRun.FLOOR - 280)
	runner.add_entity("air_bomb", 1130, HordeRun.FLOOR - 180);scenery.crash_age = 1.45
	await capture_frame(base + "-city.png")
	preview_course(210000, 12);runner.tunnels.clear();runner.entered_tunnels = 7;runner.completed_tunnels = 7;runner.pressure = 1;runner.speed = 780
	HordeCourse.build(runner, runner.world_px + 650, 40)
	await capture_frame(base + "-late-holes.png")
	preview_course(22000, 12);runner.route.assign([0, 1, 2, 3]);runner.completed_tunnels = 2;runner.entered_tunnels = 2
	scenery.update(0.1, runner);runner.add_entity("tank", 710);runner.add_entity("truck", 1100)
	await capture_frame(base + "-industrial.png")
	preview_course(22000, 16);runner.route.assign([0, 1, 2, 3]);runner.completed_tunnels = 3;runner.entered_tunnels = 3
	scenery.update(0.1, runner);runner.add_entity("plane", 895);runner.add_entity("moto", 470)
	await capture_frame(base + "-airport.png")

	data = MonsterCatalog.defaults();data.ritual_progress = 70
	preview_course(22300, 4);preview_collect_souls(24)
	runner.entities.clear();runner.add_entity("gap", HordeRun.ANCHOR - 290, HordeRun.FLOOR, 0, 850)
	preview_ticks(90);end_delay = -1;change_screen("results")
	for i in range(135): update_rewards(1.0 / 60);ui_time += 1.0 / 60
	await capture_frame(base + "-gameover.png")
	perform_action("home")
	for i in range(108): update_rewards(1.0 / 60);ui_time += 1.0 / 60
	await capture_frame(base + "-ritual.png")
	perform_action("credits"); await capture_frame(base + "-credits.png")
	preview_course(22300, 5);runner.add_entity("police", 820);runner.add_entity("bus", 1120)
	get_window().size = Vector2i(1600, 720)
	await get_tree().create_timer(0.15).timeout
	print("HORDE_LAYOUT_WIDE window=", get_window().size, " viewport=", get_viewport_rect(), " aspect=", get_window().content_scale_aspect)
	await capture_frame(base + "-wide.png")
	var touch = InputEventScreenTouch.new();touch.index = 7;touch.pressed = true;touch.position = layout_origin + Vector2(1202, 51)
	_input(touch)
	if screen != "pause": push_error("HORDE_CAPTURE_FAIL: wide-screen touch did not hit pause");get_tree().quit(1);return
	touch.pressed = false;_input(touch)
	await capture_frame(base + "-wide-pause.png")
	get_window().size = Vector2i(1280, 960)
	await get_tree().create_timer(0.15).timeout
	print("HORDE_LAYOUT_TABLET window=", get_window().size, " viewport=", get_viewport_rect(), " aspect=", get_window().content_scale_aspect)
	perform_action("resume"); await capture_frame(base + "-tablet.png")
	print("HORDE_CAPTURE_OK: 40 real screens; close camera at 16:9, wide phone and 4:3 tablet, animated HUD/souls, power store/transformations, police, occupied/damaged/burning vehicles, chained terrain, tunnels/results/ritual")
	get_tree().quit()




func paint_fly_smooth(member: Dictionary, foot: Vector2, height: float, phase: float, state: String, tint: Color, index: int) -> void :
	var identity: int = int(member.id)
	var landing: float = float(member.land_left)
	var clip: String = HordeFlyApprovedSprite.clip_key(state)
	var old: Dictionary = fly_visual_states.get(identity, {})
	if str(old.get("clip", "")) != clip:
		old = {
			"clip": clip, 
			"entered": runner.elapsed, 
			"from_state": str(old.get("state", "")), 
			"from_phase": float(old.get("phase", phase)), 
			"from_time": float(old.get("clock", runner.elapsed)), 
		}
	var age: float = maxf(0.0, runner.elapsed - float(old.get("entered", runner.elapsed)))


	var air_clock: float = runner.elapsed + index * 0.071
	var clock: float = air_clock if clip in ["voo", "pouso"] else age
	var previous_state: String = str(old.get("from_state", ""))
	var from_clip: String = HordeFlyApprovedSprite.clip_key(previous_state)
	var duration: float = HordeFlyApprovedSprite.transition_duration(from_clip, clip)
	var blend: float = smoothstep(0.0, duration, age) if duration > 0.0 else 1.0
	if not previous_state.is_empty() and blend < 1.0:
		var previous_clock: float = air_clock if from_clip in ["voo", "pouso"] else float(old["from_time"]) + age
		var previous_phase: float = float(old["from_phase"])
		if from_clip in ["captura", "dano"]:
			previous_phase = minf(1.0, previous_phase + age / HordeFlyApprovedSprite.action_seconds(previous_state))
		var previous_tint: = Color(tint.r, tint.g, tint.b, tint.a * (1.0 - blend))
		actor.paint(paint_target, 3, foot, height, previous_phase, previous_state, 
			previous_clock, 0.0, previous_tint)
	var opacity: float = blend if not previous_state.is_empty() else 1.0
	var current_tint: = Color(tint.r, tint.g, tint.b, tint.a * opacity)
	actor.paint(paint_target, 3, foot, height, phase, state, clock, landing, 
		current_tint, false, float(member.air_pose), true, float(member.air_time), float(member.vy))
	old["state"] = state
	old["phase"] = phase
	old["clock"] = clock
	if fly_visual_states.size() > 192: fly_visual_states.clear()
	fly_visual_states[identity] = old

func animation_state(member: Dictionary) -> String:
	if member.falling: return "fall"
	if member.attack_left > 0: return "capture"
	var shown_kind: int = runner.perk_kind if runner.perk_left > 0 else int(member.kind)
	if shown_kind == 2:
		if float(member.get("hurt_left", 0)) > 0.0: return "panic"
		if float(member.get("mask_flip_left", 0)) > 0.0 and absf(float(member.vy)) < 0.1: return "push"
	if member.push_left > 0 and member.y >= runner.ground_y(member.x) - 12: return "push"

	if (int(member.get("kind", -1)) == 3 or (runner.perk_kind == 3 and runner.perk_left > 0)) and runner.elapsed < fly_panic_until and runner.transform_left <= 0.0:
		return "panic"
	if int(member.get("kind", -1)) == 1 and runner.hit_grace > 0.0 and runner.transform_left <= 0.0: return "panic"
	if runner.perk_kind == 3 and runner.perk_left > 0:

		if jump_held:
			return "run" if member.y >= runner.ground_y(member.x) - 9.0 else "fall"
		return "fly"
	if member.get("roof_id", -1) >= 0 and absf(float(member.vy)) < 0.1: return "run"
	if member.y < runner.ground_y(member.x) - 4: return "rise" if member.vy < 0 else "fall"
	return "run"

func update_run_visuals(dt: float) -> void :
	scrap_view.update(runner, sound)
	if runner.scrap.active() or runner.scrap.transforming(runner):
		var material := foreground_canvas.material as ShaderMaterial
		material.set_shader_parameter("scrap_clock", float(runner.elapsed))
	if runner.bone_spring.active() or runner.bone_spring.transforming(runner):
		var material := foreground_canvas.material as ShaderMaterial
		material.set_shader_parameter("bone_clock", float(runner.elapsed))
	if runner.bird.rescue_pending():
		effects.update(dt,0);ui_effects.update(dt,0)
		if runner.space.active:runner.space.visual.advance(dt)
		if runner.sky.active:
			for burst in runner.sky.bursts:burst.at -= dt
		if runner.sewer.active:
			for list in [runner.sewer.splashes,runner.sewer.casualties]:
				for i in range(list.size()-1,-1,-1):
					list[i].age += dt
					if list[i].age>1:list.remove_at(i)
		sound.update_course(runner,false);sound.update_scene(runner,scenery,false)
		return
	var cabin = get_node_or_null("SpaceCabin") as SubViewport
	if is_instance_valid(cabin): cabin.render_target_update_mode = SubViewport.UPDATE_ALWAYS if runner.space.active and runner.space.battle.pilot_left>0 else SubViewport.UPDATE_DISABLED
	if runner.space.active or runner.sewer.active or runner.sky.active:
		effects.update(dt, runner.speed * .65 if runner.sky.active else 0.0);ui_effects.update(dt,0)
		sound.update_course(runner,screen == "run" and not runner.dead)
		sound.update_scene(runner,scenery,screen == "run" and not runner.dead)
		return
	passenger_captures.update(dt, runner, effects)
	effects.update(dt, 0 if runner.dead else runner.speed);ui_effects.update(dt, 0)
	sound.update_course(runner, screen == "run" and not runner.dead, not effects.wrecks.is_empty())
	if not runner.dead:
		if not runner.sinal.ativo: scenery.update(dt, runner)
		for event in scenery.events:
			match event:
				"chapel_bell": sound.play("chapel_bell", -8)
				"background_scream": sound.play("city_scream", -23)
				"background_crash": sound.play("explosion", -23)
		scenery.events.clear()
		voice_tick -= dt
		if voice_tick <= 0 and runner.active_count() > 0:
			var lead = runner.leader_index()
			var voice_kind: int = 1 if runner.bone_spring.active() else int(runner.perk_kind) if runner.perk_left > 0 else int(runner.members[lead].kind)
			sound.play_monster(voice_kind)
			voice_tick = 4.5
	trail_tick += dt
	if not runner.members.is_empty() and not runner.dead and trail_tick >= 0.09:
		trail_tick = 0
		var index = runner.members.size() - 1
		var m = runner.members[index]
		if not runner.pursuit.active and not runner.underbite.active() and not runner.bone_spring.active() and not runner.titan.active() and not m.falling and (runner.boost_left > 0 or runner.speed >= 380):
			var foot = Vector2(runner.member_x(index), m.y - runner.member_depth(index))
			effects.ghost(runner.perk_kind if runner.perk_left > 0 else int(m.kind), foot, float(m.run_phase), animation_state(m), m.land_left)
			for i in range(2):
				effects.add("speed", foot + Vector2(-22, randf_range(-75, -15)), Vector2(-100, 0), MINT, randf_range(20, 43), 0.22)

func run_coin_height(height: float) -> float:
	return height*runner.bird.coin_scale()

func floating_item(index: int, centre: Vector2, height: float, modulate: Color = Color.WHITE, lantern: bool = false) -> void :
	var texture = art.items[index]
	var size = texture.get_size() * (height / texture.get_height())
	var squash = maxf(0.624, absf(cos(ui_time * 3.8 + centre.x * 0.003))) if index == 1 else 1.0
	paint_target.draw_set_transform(centre, sin(ui_time * 2.5 + centre.x * 0.003) * (0.035 if lantern else 0.09), Vector2(squash * 1.1 if index == 1 else squash, 1))
	ForegroundOutline.sprite(paint_target, texture, Rect2(-size * 0.5, size), modulate)
	paint_target.draw_set_transform(Vector2.ZERO)

func buy_skin(index: int) -> bool:
	if index not in [0, 1]: return false
	if index in data.owned: return true
	if market_denies(CampaignEconomy.skeleton(data)):
		return false
	var cost = int(MonsterCatalog.SKIN_PRICES[index])
	if int(data.wallet) < cost: sound.play("ui_denied");show_toast("Faltam " + str(cost - int(data.wallet)) + " moedas.");return false
	var before: Dictionary = data.duplicate(true)
	data.wallet -= cost
	data.owned.append(index)
	return commit_market(before, "ESQUELETO LIBERADO PARA A HORDA")

func draw_missions() -> void :
	views.missions(self)

func motion_preview() -> void :
	capture_freeze = true
	await get_tree().create_timer(0.3).timeout
	var folder = OS.get_environment("HORDE_MOTION_PATH")
	if folder.is_empty(): folder = "user://motion"
	DirAccess.make_dir_recursive_absolute(folder)
	var first_frame = maxi(0, int(OS.get_environment("HORDE_MOTION_START")))
	data = MonsterCatalog.defaults();data.ritual_progress = 70
	preview_course(22300, 4)
	for i in range(3): runner.add_entity("civilian", 460 + i * 80, HordeRun.FLOOR, i)
	runner.add_entity("car", 800)
	for frame in range(720):
		ui_time = float(frame) / 30.0
		if frame == 90:
			preview_course(22300, 5);runner.grant_perk(3)
			runner.add_entity("gap", 530, HordeRun.FLOOR, 0, 320);runner.add_entity("bomb", 960)
		if frame == 260: perform_action("pause")
		if frame == 290:
			data.power_owned = [3, 2];data.power_levels = {"mask_time": 1, "mask_force": 1, "mask_size": 1, "mask_shield": 1}
			preview_course(22300, 4);runner.grant_perk(2)
			runner.add_entity("bus", 930);runner.add_entity("police", 600)
		if frame == 450:
			preview_course(17920, 8);runner.speed = 440
		if frame == 535:
			data = MonsterCatalog.defaults();data.ritual_progress = 70
			preview_course(22300, 4);preview_collect_souls(24)
			runner.entities.clear();runner.add_entity("gap", HordeRun.ANCHOR - 250, HordeRun.FLOOR, 0, 850)
		if frame == 650: perform_action("home")
		var held = frame >= 200 and frame < 235
		if screen == "run":
			runner.advance(1.0 / 60, held);runner.advance(1.0 / 60, held)
			consume_run_events();check_challenges();update_run_visuals(1.0 / 30)
			if end_delay >= 0:
				end_delay -= 1.0 / 30
				if end_delay < 0: change_screen("developer" if lab_active else "results")
		elif screen in ["results", "home"]: update_rewards(1.0 / 30)
		toast_left = maxf(0, toast_left - 1.0 / 30)
		flash = maxf(0, flash - 1.0 / 30 * 1.7);shake = maxf(0, shake - 1.0 / 30 * 20)
		if frame >= first_frame: await capture_frame(folder + "/frame-%04d.png" % frame)
	print("HORDE_MOTION_OK: 720 real rendered frames; prepared courses and simulated touch; fluid running/capture, occupied physical vehicle flip/fire, 2.8s Fly/mask transformations, dive, animated pause missions, stronger masked bus flip, running police, tunnel, fatal pit, souls and ritual")
	get_tree().quit()

func draw_vehicle(entity: Dictionary) -> void :
	var spec = MonsterCatalog.VEHICLES[entity.kind]
	var height = float(entity.height); var width = float(entity.width)
	var angle = float(entity.tilt) + sin(ui_time * 3 + entity.bob) * 0.006 + preload("res://scripts/toc_toc_art.gd").flinch(entity,runner.elapsed)
	var point = Vector2(entity.x, entity.y - height * 0.5 - sin(angle) * height * 0.15)
	var objective := entity.has("chapter_key_index")
	if objective:
		point = CemeteryMission.vehicle_center(entity, angle)
		cemetery_view.paint_vehicle_contact(self, entity)
	elif not runner.webbound.tug.is_empty() and int(runner.webbound.tug.vehicle.id) == int(entity.id):
		point = webbound_view.pulled_vehicle_center(Vector2(entity.x, entity.y), Vector2(width, height), str(entity.kind), angle)
	var bite_beat: float = runner.underbite.bite_progress(runner)
	if bite_beat >= 0.0 and not runner.underbite.route.vehicle.is_empty() and int(runner.underbite.route.vehicle.id) == int(entity.id):
		var heave := smoothstep(0.13, 0.56, bite_beat)
		point.y -= 21.0 * heave + 4.0 * heave * absf(sin(bite_beat * 34.0))
		angle -= 0.18 * heave
	paint_target.draw_set_transform(point, angle, Vector2(-1 if spec.reverse else 1, 1))
	var tint := Color("ddd3ed") if objective else Color.WHITE
	ForegroundOutline.sprite(paint_target, art.vehicle(entity.kind), Rect2(-width * 0.5, -height * 0.5, width, height), tint)
	var deform = clampf(float(entity.damage_stage) * 0.4 + sin(ui_time * 16) * 0.03 if entity.state == "pushing" else 0, 0, 0.9)
	paint_target.draw_texture_rect(art.damaged_vehicles[int(spec.icon)], Rect2( - width * 0.5, - height * 0.5, width, height), false, Color(1, 1, 1, deform))
	paint_target.draw_set_transform(Vector2.ZERO)
	if entity.kind == "moto" and not entity.passengers.is_empty():
		var pose = posmod(int(ui_time * 4 + entity.bob), 4)
		var rider = art.passenger_frames[8 + pose]






		paint_target.draw_set_transform(point + MOTORCYCLE_RIDER_SEAT_OFFSET.rotated(angle) * float(entity.scale), angle)
		ForegroundOutline.sprite(paint_target, rider, Rect2(Vector2(-65, -80) * float(entity.scale), Vector2(130, 130) * float(entity.scale)))
		paint_target.draw_set_transform(Vector2.ZERO)
	elif entity.kind != "moto":

		paint_target.draw_set_transform(point, angle)
		for i in range(mini(spec.windows.size(), entity.passengers.size())):
			var row = 1 if int(entity.passengers[i]) == 1 else 0
			var frame = row * 4 + posmod(int(ui_time * 3.5 + i * 1.3), 4)
			var crop = Rect2(70, 35, 220, 235) if row == 1 else Rect2(95, 30, 190, 245)
			paint_target.draw_texture_rect_region(art.passenger_frames[frame], HordeBalance.passenger_rect(spec, i), crop)
		paint_target.draw_set_transform(Vector2.ZERO)

	if entity.kind == "plane":
		for x in [ - width * 0.14, width * 0.22]:
			var start = point + Vector2(x, -10 - sin(ui_time * 60) * height * 0.11).rotated(angle)
			var end = point + Vector2(x, -10 + sin(ui_time * 60) * height * 0.11).rotated(angle)
			paint_target.draw_line(start, end, Color(0.9, 0.94, 1, 0.72), 3, true)
	if objective: cemetery_view.paint_vehicle_key(self, entity)
	if entity.get("bill_scene", false) or runner.grave_grinder.active(): return
	var need = int(entity.get("required_count", spec.need))
	var count = entity.contacts.size()
	var effort = runner.vehicle_effort(entity)
	var color = MINT if effort >= need else (GOLD if count > 0 else CORAL)
	if entity.rushing and not runner.tutorial_hints(): return
	var label = "PULE!" if entity.rushing else ((str(effort) + " / " + str(need)) if count > 0 else "VIRAR: " + str(need))
	var clearance:=51.
	if entity.kind=="moto":clearance=60. if entity.get("avenue_vehicle",false) else 133.
	var top:float=entity.y-height-clearance
	panel(Rect2(entity.x - 70, top, 140, 37), Color(0.13, 0.08, 0.19, 0.96), color, 12, 2, false)
	text(label, Vector2(entity.x, top+26.), 19, color, true, true, 1)
	if count > 0: progress_bar(Rect2(entity.x - 63, entity.y - height - 10, 126, 6), float(effort) / float(need), color)

func buy_area(index: int) -> bool:
	if index < 0 or index >= MonsterCatalog.AREAS.size(): return false
	if market_denies(CampaignEconomy.area(data, index)):
		return false
	return buy_route_entry(data.areas, index, MonsterCatalog.AREAS[index])

func comprar_industria(id: int) -> bool:
	const F = StoryCampaign.Fabrica
	if id < 0 or id >= F.NOMES.size() or market_denies(F.requisito(data, id)): return false
	return buy_route_entry(data.industrial_scenarios, id, {"name":F.NOMES[id],"price":F.PRECO[id]})

func buy_city_area(index: int) -> bool:
	const Distritos = preload("res://scripts/cidade_livre.gd")
	if index < Distritos.ACESSO or index >= Distritos.BAIRROS.size():return false
	if market_denies(Distritos.requisito(data,index)):return false
	return buy_route_entry(data.city_scenarios, index, Distritos.oferta(index))

func buy_cemetery_area(index: int) -> bool:
	if index <= 0 or index >= CemeteryMission.Course.SECTORS.size():
		return false
	if market_denies(CampaignEconomy.sector(data, index)):
		return false
	return buy_route_entry(data.cemetery_scenarios, index, CemeteryMission.Course.SECTORS[index])

func buy_route_entry(owned_areas: Array, index: int, area: Dictionary) -> bool:
	if index in owned_areas:
		show_toast("Este cenário já está na sua rota.", 1.7);return true
	var cost := int(area.price)
	if int(data.wallet) < cost:
		sound.play("ui_denied");show_toast("Faltam " + str(cost - int(data.wallet)) + " moedas para este cenário.");return false
	data.wallet -= cost
	owned_areas.append(index)
	if not save_game():
		owned_areas.pop_back()
		data.wallet += cost
		sound.play("ui_denied")
		show_toast("Não foi possível salvar a compra.", 2.3)
		return false
	sound.play("buy")
	show_toast(str(area.name) + " entra na próxima fuga!", 2.3)
	return true

func draw_worlds() -> void :
	text("CENÁRIOS DA FUGA", Vector2(67, 101), 42, GOLD, true, false, 5)
	text("Cada túnel leva à próxima região. Dois cenários já vêm liberados!", Vector2(70, 144), 20, CREAM)
	currency()
	var width := 1164.0 / MonsterCatalog.AREAS.size() - 13.0
	for i in range(MonsterCatalog.AREAS.size()):
		var x := 64.0 + i * (width + 13.0)
		var area = MonsterCatalog.AREAS[i]
		var owned = i in data.areas
		panel(Rect2(x, 186, width, 430), Color(0.18, 0.11, 0.25, 0.94), area.color if owned else Color("76527d"), 22, 3)
		var preview := Rect2(x + 12, 205, width - 24, 188)
		paint_target.draw_rect(preview, Color("38264c"))
		if i == MonsterCatalog.VALE_ANOMALIAS:
			art.vale.paint_thumbnail(paint_target, preview)
		else:
			paint_target.draw_texture_rect(art.world_thumbnails[i], preview, false, Color.WHITE if owned else Color(0.55, 0.49, 0.63, 1))
		text(area.name.to_upper(), Vector2(x + width * 0.5, 434), 18, area.color, true, true, 2)
		wrapped(area.description, Vector2(x + 18, 467), width - 36, 16, Color("ded0e7"), 4)
		button(Rect2(x + 16, 551, width - 32, 52), "NA SUA ROTA" if owned else str(area.price) + " MOEDAS", "area_" + str(i), Color("557d70") if owned else Color("8054a7"), -2, 19)
	button(Rect2(68, 650, 218, 49), "VOLTAR", "back", Color("513c67"), -2, 20)
	text("A rota começa no cemitério. Novas regiões entram após a cidade.", Vector2(319, 682), 17, MINT)

func progress_bar(rect: Rect2, value: float, color: Color) -> void :
	panel(rect, Color("21152f"), Color("463154"), int(rect.size.y * 0.5), 1, false)
	if value > 0: panel(Rect2(rect.position, Vector2(maxf(5, rect.size.x * clampf(value, 0, 1)), rect.size.y)), color, color.lightened(0.12), int(rect.size.y * 0.5), 0, false)

func draw_fuse(point: Vector2, time: float) -> void :
	paint_target.draw_circle(point - Vector2(0, 11), 26, Color(1, 0.5, 0.13, 0.1 + 0.025 * sin(time * 12)))
	var texture = art.vfx[posmod(int(time * 11), 3)]
	var size = texture.get_size() * (26.0 / texture.get_height())
	paint_target.draw_texture_rect(texture, Rect2(point - Vector2(size.x * 0.5, size.y), size), false)
	for i in range(3):
		var age = fposmod(time * 1.7 + i * 0.33, 1)
		paint_target.draw_circle(point + Vector2(sin(time * 7 + i) * 11 * age, - age * 33), 1.7 * (1 - age), Color(1, 0.81, 0.3, 0.8 * (1 - age)))

func draw_civilian(entity: Dictionary) -> void :
	if entity.kind == "soldier": runner.soldier.paint(paint_target, entity);return
	if entity.get("dinheiro_sack", false): BillVaultArt.paint_sack(self, entity)
	var foot_at := Vector2(entity.x, entity.y)
	var visual_foot = foot_at
	var angle = float(entity.get("bird_angle",0.0))
	var capture_tint = Color.WHITE
	if entity.state == "normal" and entity.has("barao_exit_at"):
		var t := smoothstep(0.0, .33, runner.elapsed - float(entity.barao_exit_at))
		visual_foot += Vector2(entity.barao_exit_offset) * (1.0 - t) - Vector2(0, 18.0 * sin(t * PI))
		angle += -.27 * sin(t * PI)
		capture_tint.a = .44 + .56 * t
	if entity.state == "normal" and runner.area() == MonsterCatalog.VALE_ANOMALIAS:
		var shoe_span := 52.0 if int(entity.get("variant", 0)) == 2 else 45.0
		art.vale.paint_actor_contact(paint_target, runner, visual_foot, runner.ground_y(visual_foot.x),
			shoe_span, scenery.view_rect())
	if entity.kind in ["civilian", "police"] and entity.state == "capture":
		var civil_height = HordePoliceSprite.HEIGHT if entity.kind == "police" else float(MonsterCatalog.CIVILIANS[clampi(int(entity.variant), 0, 2)].height)
		if int(entity.get("capture_kind", -1)) == 2 and actor.masked_approved.has_assets():
			var capturer = runner.member_by_id(int(entity.capturer))
			if not capturer.is_empty():
				var index = runner.members.find(capturer)
				var progress = HordeCaptureMotion.progress(entity)
				var mask_height = 112.0 * (1.4 if runner.perk_kind == 2 and runner.perk_left > 0 and int(runner.power_levels.get("mask_size", 0)) > 0 else 1.0)
				var grip = Vector2(capturer.x, capturer.y - runner.member_depth(index)) + actor.masked_approved.capture_hand(minf(progress, 0.72), mask_height)
				var collar_ratio = 0.46 if entity.get("civil_key", "") == "civil_casaco_azul_nerd" else 0.5
				visual_foot = visual_foot.lerp(grip + Vector2(0, civil_height * collar_ratio), smoothstep(0.2, 0.39, progress))
		else: visual_foot += HordeCaptureMotion.offset(entity, civil_height)
		angle = HordeCaptureMotion.angle(entity)
		capture_tint = HordeCaptureMotion.tint(entity)
		if int(entity.get("capture_kind", -1)) == 2:
			angle = -0.1 * smoothstep(0.39, 0.61, HordeCaptureMotion.progress(entity))
			capture_tint.a *= 1.0 - smoothstep(0.61, 0.88, HordeCaptureMotion.progress(entity))
	if bool(entity.get("rescued_civil",false)):
		var frame = mini(3,int((runner.elapsed-float(entity.drop_at))*5)) if entity.get("airdrop",false) else 4+posmod(int(entity.age*7),4)
		if entity.state == "capture": frame = 8+clampi(int(HordeCaptureMotion.progress(entity)*4),0,3)
		adventure_art.sprite(paint_target, "civil", frame, visual_foot - Vector2(0, 55),
			116, angle, capture_tint, false, true)
		return
	if entity.kind == "police" and art.police_sprite.has_assets():
		art.police_sprite.paint(paint_target, entity, visual_foot, HordePoliceSprite.HEIGHT, capture_tint, angle)
		if entity.state == "normal" and float(entity.get("speech_left", 0.0)) > 0.0 and float(entity.x) > HordeRun.ANCHOR + 50:
			draw_speech(entity, float(entity.y) - HordePoliceSprite.HEIGHT - 20.0)
		return
	if entity.kind == "civilian" and int(entity.variant) == 2 and art.worker.has_assets():
		art.worker.paint(paint_target, entity, visual_foot, 110.0, capture_tint, angle)
		return
	if entity.kind == "civilian" and int(entity.variant) == 1 and art.woman.has_assets():
		art.woman.paint(paint_target, entity, visual_foot, 119.0 if entity.has("singer_look") else 104.0, capture_tint, angle)
		if entity.state == "normal" and float(entity.get("speech_left", 0.0)) > 0.0 and float(entity.x) > HordeRun.ANCHOR + 50:
			draw_speech(entity, float(entity.y) - 124.0)
		return
	if entity.get("civil_key", "") == "civil_casaco_azul_nerd":
		art.civil.paint(paint_target, entity, visual_foot, 112.0, capture_tint, angle)
		return
	var spec = MonsterCatalog.CIVILIANS[clampi(int(entity.variant), 0, 2)]
	var rig = 5 if entity.kind == "soldier" else (8 if entity.kind == "police" else int(spec.rig))
	var state = "police_run" if entity.kind == "police" else ("panic_run" if entity.pose == "panic" else "run")
	var height = float(spec.height)
	var foot = foot_at
	var tint = Color.WHITE
	if entity.state == "capture":
		var progress = clampf(1 - float(entity.capture_left) / float(entity.get("capture_duration", 0.62)), 0.0, 1.0)
		state = "panic";foot.x -= progress * 16;foot.y -= sin(progress * PI) * 12
		height *= 1 - maxf(0, progress - 0.6) * 1.5;tint.a = 1 - maxf(0, progress - 0.72) * 2.5
		if progress > 0.35:
			var texture = art.vfx[3 + mini(2, int(progress * 3))]
			var size = texture.get_size() * (80.0 / texture.get_height())
			paint_target.draw_texture_rect(texture, Rect2(foot - Vector2(size.x * 0.5, 73), size), false, Color(1, 1, 1, progress * 0.8))
	elif entity.pose == "hop" and entity.y < runner.ground_y(entity.x) - 10: state = "rise"
	actor.paint(paint_target, rig, foot, height, entity.age * 1.45 + entity.bob, state, ui_time, 0, tint, entity.vx < 0)
	if entity.state == "normal" and entity.speech_left > 0 and entity.x > HordeRun.ANCHOR + 50: draw_speech(entity, foot.y - height - 20)

func begin_ritual() -> void :
	if not data.ritual_ready: return
	if data.ritual_pending.is_empty(): data.ritual_ready = false;return
	ritual_view = HordeProgress.ritual(data, reward_rng);ritual_time = 0;ritual_particle_tick = 0;ritual_reward_played = false
	# Rewards are committed now, while their presentation belongs to the results.
	if screen in ["run", "pause", "revive"]:
		if int(ritual_view.points) > 0:
			run_ritual_reports.append(ritual_view.duplicate(true))
			for key in run_mission_report: run_mission_report[key] += int(ritual_view.get(key, 0))
		hub.presentation.reset(int(data.player_level), float(data.level_souls))
		hub.progress_notice_left = 0.0
	else:
		hub.presentation.enqueue(ritual_view)
	save_game()

func update_rewards(dt: float) -> void :
	effects.update(dt, 0)
	ritual_time+=dt

func draw_ritual_panel() -> void :
	panel(Rect2(78, 349, 650, 146), Color(0.12, 0.07, 0.2, 0.96), Color("8da690"), 22, 2)
	scenery.sprite(paint_target, art.ritual[1], Vector2(173, 431), 114, Color.WHITE, sin(ui_time * 2) * 0.014)
	for i in range(3):
		var angle = ui_time * 1.6 + i * TAU / 3
		animated_soul(Vector2(173 + cos(angle) * 43, 390 + sin(angle) * 16), 28, ui_time + i * 0.3, Color(1, 1, 1, 0.8))
	text("RITUAL DA MADRUGADA", Vector2(272, 385), 20, MINT, true)
	var amount = float(data.ritual_progress)
	if not ritual_view.is_empty() and ritual_time < 2.5:
		var value = float(ritual_view.old_progress) + float(ritual_view.points) * clampf(ritual_time / 2.1, 0, 1)
		amount = fposmod(value, 100)
	progress_bar(Rect2(272, 410, 427, 15), amount / 100, MINT)
	text(str(int(amount)) + " / 100", Vector2(272, 451), 18, CREAM, true)
	if not ritual_view.is_empty() and int(ritual_view.coins) > 0 and ritual_time > 1.7:
		text("BÔNUS: +" + str(ritual_view.coins) + " MOEDAS", Vector2(416, 451), 18, GOLD, true, false, 2)

func draw_soul_grid(rect: Rect2, progress: int, target: int) -> void :
	var cells = mini(120, target)
	var cols = 5 if cells <= 25 else (6 if cells <= 42 else (10 if cells <= 60 else 12))
	var rows = ceili(float(cells) / cols)
	var cell = Vector2((rect.size.x - (cols - 1) * 6) / cols, (rect.size.y - (rows - 1) * 6) / rows)
	var filled = float(progress) / maxi(1, target) * cells
	for i in range(cells):
		var point = rect.position + Vector2(i % cols, int(i / cols)) * (cell + Vector2(6, 6))
		var active = float(i) < filled
		panel(Rect2(point, cell), Color("31444c") if active else Color("251a32"), Color("7ac5b3") if active else Color("4b355e"), 8, 1, false)
		var centre = point + cell * 0.5 + Vector2(0, sin(ui_time * 3 + i) * (0.8 if active else 0))
		var size = minf(cell.y * 0.76, cell.x * 0.73)
		animated_soul(centre, size, ui_time + i * 0.11, Color.WHITE if active else Color(0.17, 0.13, 0.24, 0.8))

func draw_credits() -> void :
	text("CRÉDITOS E FONTES", Vector2(69, 107), 42, GOLD, true, false, 5)
	panel(Rect2(69, 158, 1142, 452), Color(0.16, 0.1, 0.23, 0.96), Color("785682"), 24, 2)
	var lines = ["Arte gerada com imagegen integrado; animações, música e efeitos adicionais criados para Noite da Horda.", "Ki Ki Ki Ma Ma Ma: alexander / Orange Free Sounds — CC BY 4.0. Conversão e normalização.", "orangefreesounds.com/ki-ki-ki-ma-ma-ma/ • creativecommons.org/licenses/by/4.0/", "Zumbis/ossos/gritos: artisticdude, congusbongus/blukotek, pauliuw, qubodup — CC0, OpenGameArt.", "Colisões: qubodup; helicóptero: WuxiaScrub; hélice: Mish7913 — CC0, OpenGameArt.", "Gritos civis: JohnsonBrandEditing e tcrocker68 — CC0, via congusbongus / OpenGameArt.", "Vozes policiais/militares sintetizadas com flite. Fontes: Luckiest Guy (Apache 2.0), Lilita One e Bungee (OFL), DejaVu Sans. Godot (MIT).", "URLs, licenças, modificações e prompts: repositório, monster-game/ASSETS.md e assets/audio/."]
	for i in range(lines.size()): wrapped(lines[i], Vector2(94, 190 + i * 51), 1092, 17, CREAM, 2)
	button(Rect2(69, 641, 240, 61), "VOLTAR", "back", Color("513c67"), -2, 23)

func pan_sewer_camera(left: float,right: float,dt: float) -> void:
	var frame = full_rect()
	var projected_left = CAMERA_ANCHOR.x + (left-runner.ANCHOR)*camera_zoom
	var projected_right = CAMERA_ANCHOR.x + (right-runner.ANCHOR)*camera_zoom
	var minimum = frame.position.x+74.0-projected_left
	var maximum = frame.end.x-74.0-projected_right
	var target = clampf(0.0,minf(minimum,maximum),maxf(minimum,maximum))
	if runner.pursuit.active and runner.sewer.phase=="ride":
		target = clampf(minimum+188.0, minimum, maxf(minimum,maximum))
	camera_sewer_pan = lerpf(camera_sewer_pan,target,1-exp(-dt*6.0))
	camera_sewer_pan = clampf(camera_sewer_pan,minimum-66.0,maximum+66.0)

func update_camera(dt: float) -> void :
	if runner.bird.rescue_pending():return
	if runner.sewer.active and not runner.sewer.boats.is_empty():
		var fleet = runner.sewer.fleet_size()
		var safe_top = -layout_origin.y+155.0;var safe_bottom = 720.0+layout_origin.y-30.0
		var fleet_zoom = minf(1.0,minf((full_rect().size.x-180.0)/fleet.x,(safe_bottom-safe_top)/fleet.y))
		if runner.pursuit.active:
			fleet_zoom = minf(1.07,minf((safe_bottom-safe_top)/fleet.y,maxf(360.0,full_rect().size.x-535.0)/fleet.x))
		var required_right = runner.sewer.boat_x(runner,0)+runner.sewer.HULL_HALF_WIDTH
		var required_left = runner.sewer.boat_x(runner,runner.sewer.boats.size()-1)-runner.sewer.HULL_HALF_WIDTH
		var sewer_zoom = fleet_zoom
		if runner.sewer.phase=="entry":
			if runner.members.is_empty(): return
			var falling = maxf(0,runner.sewer.fall_age(runner))
			var all_onboard = runner.members.all(func(m):return bool(m.get("sewer_onboard",false)))
			var anchored_zoom = fleet_zoom
			if required_right>runner.ANCHOR:
				anchored_zoom = minf(anchored_zoom,(full_rect().end.x-CAMERA_ANCHOR.x-24)/(required_right-runner.ANCHOR))
			if required_left<runner.ANCHOR:
				anchored_zoom = minf(anchored_zoom,(CAMERA_ANCHOR.x-full_rect().position.x-24)/(runner.ANCHOR-required_left))
			sewer_zoom = lerpf(CAMERA_BASE_ZOOM,.82,smoothstep(.10,1.75,falling))
			sewer_zoom = lerpf(sewer_zoom,1.0,smoothstep(3.85,runner.sewer.ENTRY_SECONDS,runner.sewer.phase_age))
			sewer_zoom = minf(sewer_zoom,lerpf(CAMERA_BASE_ZOOM,anchored_zoom,smoothstep(.15,1.5,falling)))
			if all_onboard: sewer_zoom = fleet_zoom
			var highest = INF;var lowest = -INF
			var falling_left = required_left;var falling_right = required_right
			for member in runner.members:
				highest = minf(highest,float(member.y)-118);lowest = maxf(lowest,float(member.y)+8)
				falling_left = minf(falling_left,float(member.x)-65.0)
				falling_right = maxf(falling_right,float(member.x)+65.0)
			var fit = (safe_bottom-safe_top)/maxf(1,lowest-highest)
			fit = minf(fit,(full_rect().size.x-150.0)/maxf(1.0,falling_right-falling_left))
			sewer_zoom = minf(sewer_zoom,fit)
			camera_zoom = minf(fit,lerpf(camera_zoom,sewer_zoom,1-exp(-dt*6.0)))
			var lower = safe_top-(CAMERA_ANCHOR.y+(highest-runner.FLOOR)*camera_zoom)
			var upper = safe_bottom-(CAMERA_ANCHOR.y+(lowest-runner.FLOOR)*camera_zoom)
			var shift = clampf(0,minf(lower,upper),upper)
			if all_onboard:
				var gallery_top = runner.sewer.visual.shaft.geometry(self,runner.sewer).gallery_top+30.0
				shift = minf(shift,(runner.FLOOR-gallery_top)*camera_zoom-CAMERA_ANCHOR.y-layout_origin.y)
			camera_ground_shift = lerpf(camera_ground_shift,shift,1-exp(-dt*9.0))
			camera_ground_shift = clampf(camera_ground_shift,minf(lower,upper),maxf(lower,upper))
			pan_sewer_camera(falling_left,falling_right,dt)
			return
		var target_shift = 0.0
		if runner.sewer.phase=="exit":
			sewer_zoom = lerpf(fleet_zoom,CAMERA_BASE_ZOOM,smoothstep(.38,1,runner.sewer.phase_age/runner.sewer.EXIT_SECONDS))
			var highest = INF;var lowest = -INF;var leftmost = INF;var rightmost = -INF
			for member in runner.members:
				highest = minf(highest,float(member.y)-118);lowest = maxf(lowest,float(member.y)+24)
				leftmost = minf(leftmost,float(member.x)-68);rightmost = maxf(rightmost,float(member.x)+90)
			var fit = (safe_bottom-safe_top)/maxf(1,lowest-highest)
			fit = minf(fit,(full_rect().size.x-150.0)/maxf(1.0,rightmost-leftmost))
			camera_zoom = minf(fit,lerpf(camera_zoom,minf(sewer_zoom,fit),1-exp(-dt*6.0)))
			var lower = safe_top-(CAMERA_ANCHOR.y+(highest-runner.FLOOR)*camera_zoom)
			var upper = safe_bottom-(CAMERA_ANCHOR.y+(lowest-runner.FLOOR)*camera_zoom)
			target_shift = clampf(0,minf(lower,upper),upper)
			camera_ground_shift = clampf(lerpf(camera_ground_shift,target_shift,1-exp(-dt*9.0)),minf(lower,upper),maxf(lower,upper))
			pan_sewer_camera(leftmost,rightmost,dt)
			return
		if runner.sewer.phase=="ride":
			var low = runner.sewer.WATER-24+(runner.sewer.lanes()-1)*runner.sewer.lane_space()+runner.sewer.HULL_HEIGHT*.5
			var high = runner.sewer.WATER-24-114.0
			var lower = safe_top-(CAMERA_ANCHOR.y+(high-runner.FLOOR)*camera_zoom)
			var upper = safe_bottom-(CAMERA_ANCHOR.y+(low-runner.FLOOR)*camera_zoom)
			target_shift = clampf(0,minf(lower,upper),upper)
			var gallery_top = runner.sewer.visual.shaft.geometry(self,runner.sewer).gallery_top+30.0
			target_shift = minf(target_shift,(runner.FLOOR-gallery_top)*camera_zoom-CAMERA_ANCHOR.y-layout_origin.y)
		camera_zoom = minf(move_toward(camera_zoom,sewer_zoom,dt*1.1),(full_rect().size.x-40.0)/fleet.x)
		camera_ground_shift = move_toward(camera_ground_shift,target_shift,dt*600)
		pan_sewer_camera(required_left,required_right,dt)
		return
	camera_sewer_pan = move_toward(camera_sewer_pan,0.0,dt*290.0)
	if runner.sky.active:
		var height: float = runner.sky.altitude
		camera_zoom = lerpf(CAMERA_BASE_ZOOM, 1.0, smoothstep(80.0, 500.0, height))
		var lift = maxf(0.0, height * camera_zoom - 150.0)
		var easing = minf(lift, 140.0)
		camera_ground_shift = easing * easing / 280.0 + maxf(0.0, lift - 140.0)
		if runner.fabrica.ativo: camera_ground_shift = runner.fabrica.rele.enquadramento(runner.sky,camera_zoom,camera_ground_shift)
		return
	if runner.space.active:
		var s = runner.space
		var transition = s.visual.transition_progress(s)
		var target = lerpf(CAMERA_BASE_ZOOM,1.02,smoothstep(0,1,transition))
		if s.phase=="boost": target -= .07*sin(clampf(s.phase_age/s.BOOST_SECONDS,0,1)*PI)
		camera_zoom = move_toward(camera_zoom,target,dt*.9)
		if s.phase=="ascent": camera_ground_shift = s.visual.takeoff_shift(s)*camera_zoom
		else: camera_ground_shift = move_toward(camera_ground_shift,sin(transition*PI)*80 if s.phase=="return" else 0,dt*900)
		return
	camera_focus = move_toward(camera_focus, 1.0 if runner.transform_left > 0 else 0.0, dt * (1.8 if runner.transform_left > 0 else 1.2))
	var desired = lerpf(CAMERA_BASE_ZOOM, CAMERA_TRANSFORM_ZOOM, smoothstep(0, 1, camera_focus))
	if runner.pursuit.active:
		desired = minf(desired,1.04)
		city_chase.rear_pan = move_toward(city_chase.rear_pan,218.0 if runner.pursuit.exposed(runner) else 0.0,dt*370.0)
	if city_chase.active:
		var framing: float = city_chase.road_framing(runner)
		var truck_fit: float = city_chase.road_zoom_limit(full_rect().end.x - CAMERA_ANCHOR.x)
		desired = lerpf(desired, minf(desired, truck_fit), framing)
		var rear: float = runner.city_cargo.rear_framing()
		city_chase.rear_pan = move_toward(city_chase.rear_pan, rear * 251.0, dt * (630.0 if rear > 0.0 else 440.0))
		desired = lerpf(desired, minf(desired, 1.04), rear)
	if runner.underbite.active(): desired = minf(desired, 1.29)
	if runner.grave_grinder.active(): desired = minf(desired, 1.28)
	if runner.unleashed.active(): desired = lerpf(1.16, 1.03, runner.unleashed.raised)
	var extent = 124.0
	var titan_height := lerpf(124.0, HordeRun.PatchworkTitan.Rig.HEIGHT, titan_view.mix(runner))
	for i in range(runner.members.size()):
		var member = runner.members[i]
		if member.falling: continue
		var height = 124.0 * (1.4 if runner.perk_kind == 2 and runner.perk_left > 0 and int(runner.power_levels.get("mask_size", 0)) > 0 else 1.0)
		height = maxf(maxf(height, titan_height), lerpf(124.0, HordeRun.Gravewing.HEIGHT, gravewing_view.mix(runner)))
		if runner.grave_grinder.active(): height = maxf(height, 162.0)
		var anticipation = maxf(0, - float(member.vy)) * 0.1
		extent = maxf(extent, HordeRun.FLOOR - float(member.y) + height + runner.member_depth(i) + anticipation)
	if runner.unleashed.active():
		extent = maxf(extent, 118.0 + runner.unleashed.raised * 259.0)


	var safe_top = - (get_viewport_rect().size.y - 720) * 0.5 + 140
	var lift = clampf(safe_top + extent * desired - CAMERA_ANCHOR.y, 0, 48)
	if not runner.webbound.rescuer.is_empty():
		var rescue_phase := clampf((float(runner.elapsed) - float(runner.webbound.rescuer.start)) / HordeRun.Webbound.RESCUE_TIME, 0, 1)
		lift -= (1.0 - smoothstep(0.5, 0.89, rescue_phase)) * 73.0
	if runner.underbite.busy() and runner.underbite.route.rescue:
		lift -= 57.0
	var fit_zoom = (CAMERA_ANCHOR.y + 48 - safe_top) / extent
	var target_zoom = clampf(minf(desired, fit_zoom), CAMERA_MIN_ZOOM, CAMERA_TRANSFORM_ZOOM)
	camera_zoom = move_toward(camera_zoom, target_zoom, dt * (0.85 if target_zoom < camera_zoom else 0.35))
	camera_ground_shift = move_toward(camera_ground_shift, lift, dt * (180 if lift > camera_ground_shift else 120))

func configure_layout() -> void :
	if not is_instance_valid(world_canvas): return
	var size = get_viewport_rect().size
	layout_origin = (size - Vector2(1280, 720)) * 0.5
	position = layout_origin
	if is_instance_valid(market_clip) and market.category < 3:
		var grid: Rect2 = market.layout(full_rect()).grid
		if size != market_layout_size or market_clip.position != grid.position or market_clip.size != grid.size:
			market_layout_size = size
			market_clip.position = grid.position
			market_clip.size = grid.size
			market_canvas.position = - grid.position
	var zoom = prepare_ui.camera_zoom(self) if screen == "prepare" else camera_zoom
	var formation_pan := 0.0
	if screen in ["run", "pause"] and not runner.sewer.active and not runner.space.active and not runner.sky.active:
		formation_pan = 168.0 * gravewing_view.mix(runner) + 115.0 * underbite_view.mix(runner) + city_chase.rear_pan
	var camera_offset = Vector2.ZERO if screen == "prepare" else Vector2(camera_sewer_pan + formation_pan, camera_ground_shift)
	var origin: Vector2 = CAMERA_ANCHOR + camera_offset - Vector2(HordeRun.ANCHOR, HordeRun.FLOOR) * zoom
	var mixing := screen == "cemetery_tomb_scene" and cemetery_tomb_scene.arrival_alpha() < 1.0
	if screen in ["run", "pause"] or mixing:
		var approach := cemetery_arrival_camera(origin, zoom, mixing)
		origin = approach.origin
		zoom = approach.x.length()
	elif screen == "cemetery_coveiro_scene":
		var base := Transform2D(0.0, Vector2.ONE * zoom, 0.0, origin)
		var shot := cemetery_coveiro_scene.camera(base, full_rect(), HordeRun.ANCHOR, HordeRun.FLOOR)
		origin = shot.origin
		zoom = shot.x.length()
	elif screen == "cemetery_victory_scene":
		var base := Transform2D(0.0, Vector2.ONE * zoom, 0.0, origin)
		var shot := cemetery_victory_scene.camera(base, full_rect())
		origin = shot.origin
		zoom = shot.x.length()
	elif screen == city_chase.SCREEN:
		var base := Transform2D(0.0, Vector2.ONE * zoom, 0.0, origin)
		var shot := city_chase.camera(base, full_rect())
		origin = shot.origin
		zoom = shot.x.length()
	world_canvas.scale = Vector2.ONE * zoom
	world_canvas.position = origin
	var leaving_tunnel := screen == "city_arrival_scene" and city_arrival.tunnel_visible()
	var chase_street := screen == city_chase.SCREEN and city_chase.sees_live_street()
	world_canvas.visible = mixing or leaving_tunnel or chase_street or screen in ["run", "pause", "results", "revive", "prepare", "story_result", "cemetery_result", "cemetery_coveiro_scene", "cemetery_victory_scene"]
	city_arrival.sync(self)
	cemetery_arrival_layer.visible = mixing
	if mixing:
		cemetery_arrival_layer.self_modulate = Color(1.0, 1.0, 1.0, cemetery_tomb_scene.arrival_alpha())
		cemetery_arrival_canvas.queue_redraw()
	scenery.view_left = ( - layout_origin.x - world_canvas.position.x) / zoom
	scenery.view_right = (1280 + layout_origin.x - world_canvas.position.x) / zoom
	scenery.view_top = ( - layout_origin.y - world_canvas.position.y) / zoom
	scenery.view_bottom = (720 + layout_origin.y - world_canvas.position.y) / zoom
	pit_view.sync(self)
	if is_instance_valid(sewer_street_canvas):
		var entrance_open: bool = runner.sewer.encounter.cutout_pending()
		var entering: bool = entrance_open or (runner.sewer.active and runner.sewer.phase=="entry")
		var visible_street: bool = entrance_open or (runner.sewer.active and runner.sewer.phase in ["entry","exit"])
		var drop: float = runner.sewer.entry_drop() if entering else 0.0
		var cover: float = runner.sewer.visual.shaft.throat_depth+224.0
		var bottom = minf(scenery.view_bottom,runner.FLOOR-drop+cover) if entering else scenery.view_bottom
		sewer_street_clip.position = Vector2(scenery.view_left,scenery.view_top)
		sewer_street_clip.size = Vector2(scenery.view_right-scenery.view_left,maxf(0,bottom-scenery.view_top))
		sewer_street_clip.visible = visible_street and sewer_street_clip.size.y>0
		sewer_street_canvas.visible = visible_street
		# A pista, o bloqueio e a borda do buraco devem subir juntos.
		var street_shift = -drop if runner.pursuit.active else -drop*.40
		if runner.sewer.active and runner.sewer.phase=="exit":
			street_shift = runner.sewer.exit_rise(runner)-runner.sewer.EXIT_ELEVATION
		sewer_street_canvas.position = -sewer_street_clip.position+Vector2(0,street_shift)
		sewer_street_canvas.modulate.a = 1.0
		if visible_street: sewer_street_canvas.queue_redraw()
	runner.sewer.visual.shaft.configure(self,runner.sewer)
	gallery_canvas.visible = runner.pursuit.active and runner.sewer.active and sewer_background_canvas.visible
	if gallery_canvas.visible:
		var reveal := 0.0
		if runner.sewer.phase=="exit": reveal = runner.sewer.exit_opening()
		gallery_canvas.modulate.a = 1.-smoothstep(.04,.8,reveal)
		gallery_canvas.queue_redraw()
	if screen != "prepare":
		runner.view_left = scenery.view_left
		runner.view_top = scenery.view_top
		runner.view_right = scenery.view_right
		runner.planning_right = maxf(scenery.view_right, HordeRun.ANCHOR + (1280 + layout_origin.x - CAMERA_ANCHOR.x) / CAMERA_MIN_ZOOM)
	prepare_ui.configure_layers(self)

func cemetery_arrival_camera(origin: Vector2, zoom: float, mixing: bool) -> Transform2D:
	var tomb: Dictionary = runner.cemetery_mission.scene_target
	var base := Transform2D(0.0, Vector2.ONE * zoom, 0.0, origin)
	if tomb.get("kind", "") != "chapter_tomb":
		return base
	var leader := runner.leader_index()
	if leader < 0:
		return base
	var gap := float(tomb.x) - float(runner.members[leader].x)
	var focus := 1.0 if mixing else 1.0 - smoothstep(CemeteryMission.TOMB_TRIGGER_DISTANCE, 680.0, gap)
	if focus <= 0.0:
		return base
	var foot := Vector2(tomb.x, tomb.y)
	var shot := cemetery_tomb_scene.arrival_projection(full_rect())
	var matched_zoom := shot.x.length() * cemetery_tomb_scene.TOMB_WIDTH / cemetery_view.TOMB_WIDTH
	var scale := lerpf(zoom, matched_zoom, focus)
	var anchor := (base * foot).lerp(shot * cemetery_tomb_scene.TOMB, focus)
	return Transform2D(0.0, Vector2.ONE * scale, 0.0, anchor - foot * scale)

func paint_cemetery_arrival() -> void:
	var previous := paint_target
	paint_target = cemetery_arrival_canvas
	cemetery_tomb_scene.paint(self)
	paint_target = previous

func full_rect() -> Rect2:
	return Rect2( - layout_origin, Vector2(1280, 720) + layout_origin * 2)

func world_to_ui(point: Vector2) -> Vector2:
	return world_canvas.transform * point

func paint_gallery() -> void:
	if not runner.pursuit.active or not runner.sewer.active: return
	var old:=paint_target
	paint_target=gallery_canvas
	scenery.avenue.pipes(self,runner.sewer)
	paint_target=old

func paint_sewer_background() -> void:
	var view = Rect2(scenery.view_left,scenery.view_top,scenery.view_right-scenery.view_left,scenery.view_bottom-scenery.view_top)
	sewer_background_canvas.draw_rect(view.grow(8),Color.WHITE)

func paint_sewer_street() -> void:
	if not runner.sewer.encounter.cutout_pending() and (not runner.sewer.active or runner.sewer.phase not in ["entry","exit"]): return
	var target = paint_target;paint_target = sewer_street_canvas
	var top = scenery.view_top;var bottom = scenery.view_bottom
	var street_shift = sewer_street_canvas.position.y+sewer_street_clip.position.y
	scenery.view_top -= street_shift;scenery.view_bottom -= street_shift
	scenery.paint(paint_target,runner,frozen_world_time if screen=="pause" else ui_time)
	scenery.view_top = top;scenery.view_bottom = bottom
	paint_target = target

func paint_world() -> void :
	if screen == "run" and runner.fabrica.cena != 0: return
	if torre.ativo() and screen in ["run","pause"]:return
	var interface_time = ui_time
	if screen in ["pause", "results", "revive", "story_result", "cemetery_result"]: ui_time = frozen_world_time
	paint_target = world_canvas
	if screen == "prepare": prepare_ui.paint_world(self)
	elif runner.sinal.ativo:
		telhados.fundo(self)
	elif torre.ligada and runner.story_course.get("badalada",false):
		torre.arte.rua(self)
	else:
		backdrop()
		CityStoryArt.atmosphere(self)
		if special_birds.bill != null: special_birds.bill.paint_background(self)
	world_canvas.draw_rect(Rect2(scenery.view_left, scenery.view_top, scenery.view_right - scenery.view_left, scenery.view_bottom - scenery.view_top), Color(0.045, 0.018, 0.09, 0.12))
	awakening_view.graves(self, world_canvas)
	paint_target = self;ui_time = interface_time

func paint_foreground() -> void :
	if screen == "run" and runner.fabrica.cena != 0: return
	if torre.ativo() and screen in ["run","pause"]:return
	var interface_time = ui_time
	if screen in ["pause", "results", "revive", "story_result", "cemetery_result"]: ui_time = frozen_world_time
	paint_target = foreground_canvas
	if screen == "prepare": prepare_ui.paint_foreground(self)
	else:
		draw_run()
		if runner.sinal.ativo: telhados.frente(self)
		city_chase.paint_road(self, paint_target)
		if runner.bird.rescue_pending():
			paint_target.draw_rect(Rect2(scenery.view_left,scenery.view_top,scenery.view_right-scenery.view_left,scenery.view_bottom-scenery.view_top),Color(.035,.015,.09,.13))
		if intro_left <= 0.0 and screen in ["run","pause","results","revive"]: runner.bird.paint(self)
	paint_target = self;ui_time = interface_time

func animated_soul(point: Vector2, height: float, time: float, tint: Color = Color.WHITE) -> void :
	var frame = fposmod(time * 8, 6)
	var texture = art.soul_frames[int(frame)]
	var next = art.soul_frames[(int(frame) + 1) % 6]
	var size = Vector2.ONE * height
	var blend = smoothstep(0, 1, frame - floor(frame))
	paint_target.draw_set_transform(point, sin(time * 2) * 0.035)
	paint_target.draw_texture_rect(texture, Rect2( - size * 0.5, size), false, tint * Color(1, 1, 1, 1 - blend))
	paint_target.draw_texture_rect(next, Rect2( - size * 0.5, size), false, tint * Color(1, 1, 1, blend))
	paint_target.draw_set_transform(Vector2.ZERO)

func draw_speech(_entity: Dictionary, _y: float) -> void :
	pass

func draw_transformation_title() -> void :
	var progress: float = runner.transform_progress()
	var alpha = smoothstep(0, 0.2, progress) * (1 - smoothstep(0.88, 1, progress))
	var title = "SUPER FLY" if runner.transform_kind == 3 else "MASCARADO"
	var color = MINT if runner.transform_kind == 3 else CORAL
	var center := Vector2(640, 242)
	if runner.awakening_transforming():
		var cue := HordeRun.Awakening.SEAL_BREAK_PROGRESS
		alpha *= smoothstep(cue, cue + 0.10, progress)
		if alpha <= 0.0: return
		title = MonsterCatalog.AWAKENING_NAME + "!"
		color = awakening_view.TEAL.lerp(awakening_view.MINT, 0.46)
	elif runner.scrap.transforming(runner):
		title = MonsterCatalog.SCRAP_JACKPOT_NAME + "!"
		color = scrap_view.IVORY
		alpha *= smoothstep(0.36, HordeRun.ScrapJackpot.STAMP_PROGRESS, progress)
		if alpha <= 0.0: return
	elif runner.bone_spring.transforming(runner):
		var cue := HordeRun.BoneSpring.REVEAL_PROGRESS
		alpha *= smoothstep(cue, cue + 0.11, progress)
		if alpha <= 0.0: return
		title = MonsterCatalog.BONE_SPRING_NAME + "!"
		color = bone_view.LILAC
	elif runner.titan.transforming(runner):
		var cue := HordeRun.PatchworkTitan.REVEAL_PROGRESS
		alpha *= smoothstep(cue, cue + 0.12, progress)
		if alpha <= 0.0: return
		title = MonsterCatalog.PATCHWORK_TITAN_NAME + "!"
		color = titan_view.AMBER
		center = Vector2(912, 228)
	elif runner.gravewing.transforming(runner):
		var cue := HordeRun.Gravewing.REVEAL_PROGRESS
		alpha *= smoothstep(cue, cue + 0.12, progress)
		if alpha <= 0.0: return
		title = MonsterCatalog.GRAVEWING_NAME + "!"
		color = gravewing_view.GOLD
		center = Vector2(893, 222)
	elif runner.webbound.transforming(runner):
		alpha *= smoothstep(0.43, 0.57, progress)
		if alpha <= 0.0: return
		title = "WEBBOUND!"
		color = webbound_view.VIOLET
		center = Vector2(897, 220)
	elif runner.underbite.transforming(runner):
		alpha *= smoothstep(0.39, 0.57, progress)
		title = MonsterCatalog.UNDERBITE_NAME + "!"
		color = underbite_view.AMBER
		center = Vector2(897, 220)
	elif runner.unleashed.transforming(runner):
		alpha *= smoothstep(0.43, 0.57, progress)
		if alpha <= 0.01: return
		title = MonsterCatalog.HORDE_UNLEASHED_NAME + "!"
		color = unleashed_view.LIME
		center = Vector2(780, 202)
	for i in range(9):
		var a = i * TAU / 9 + ui_time * 0.35
		paint_target.draw_colored_polygon(PackedVector2Array([center, center + Vector2(cos(a), sin(a)) * 260, center + Vector2(cos(a + 0.13), sin(a + 0.13)) * 280]), Color(color.r, color.g, color.b, 0.045 * alpha))
	panel(Rect2(center - Vector2(287, 73), Vector2(574, 119)), Color(0.08, 0.035, 0.13, 0.88 * alpha), Color(color.r, color.g, color.b, alpha), 29, 3)
	text(title, center + Vector2(0, 4 + sin(progress * PI) * 5), 53, Color(color.r, color.g, color.b, alpha), true, true, 8)

func buy_power(kind: int) -> bool:
	var entry: Dictionary = {}
	for power in MonsterCatalog.POWERS:
		if int(power.kind)==kind: entry = power;break
	if entry.is_empty(): return false
	if kind in data.power_owned: return true
	if market_denies(CampaignEconomy.power(data, kind)):
		return false
	var cost = int(entry.price)
	if int(data.wallet)<cost: sound.play("ui_denied");show_toast("Faltam " + str(cost-int(data.wallet)) + " moedas.");return false
	var before: Dictionary = data.duplicate(true)
	data.wallet -= cost
	data.power_owned.append(kind)
	return commit_market(before, str(entry.name) + " LIBERADO!")

func buy_power_upgrade(index: int) -> bool:
	if index < 0 or index >= MonsterCatalog.POWER_UPGRADES.size(): return false
	var item = MonsterCatalog.POWER_UPGRADES[index]
	if item.kind not in data.power_owned: show_toast("Libere este poder primeiro.", 1.7);return false
	var level = int(data.power_levels[item.id])
	if level >= int(item.max): return false
	if market_denies(CampaignEconomy.upgrade(data, item, level)):
		return false
	var cost = MonsterCatalog.upgrade_cost(item, level)
	if int(data.wallet) < cost: sound.play("ui_denied");show_toast("Faltam " + str(cost - int(data.wallet)) + " moedas.");return false
	var before: Dictionary = data.duplicate(true)
	data.wallet -= cost
	data.power_levels[item.id] = level + 1
	return commit_market(before)

func draw_powers() -> void :
	text("POWER-UPS", Vector2(68, 99), 44, GOLD, true, false, 5);currency()
	button(Rect2(68, 120, 230, 51), "SUPER FLY", "power_tab_3", Color("617e78") if selected_power == 3 else Color("513c67"), -2, 22)
	button(Rect2(317, 120, 250, 51), "MASCARADO", "power_tab_2", Color("965d65") if selected_power == 2 else Color("513c67"), -2, 22)
	var unlocked = selected_power in data.power_owned
	panel(Rect2(68, 201, 301, 414), Color(0.16, 0.1, 0.23, 0.96), Color("9576b0"), 24, 3)
	actor.paint(paint_target, selected_power, Vector2(218, 416 + sin(ui_time * 2) * 5), 166, ui_time * 1.3, "fly" if selected_power == 3 else "run", ui_time, 0, Color.WHITE if unlocked else Color(0.12, 0.08, 0.19, 1))
	scenery.sprite(paint_target, art.power(selected_power, ui_time), Vector2(215, 486), 88)
	if unlocked: text("LIBERADO", Vector2(218, 575), 24, MINT, true, true, 2)
	else: button(Rect2(83, 553, 271, 48), "LIBERAR • 2800", "power_buy_2", Color("965d65"), -2, 20)
	var row = 0
	for i in range(MonsterCatalog.POWER_UPGRADES.size()):
		var item = MonsterCatalog.POWER_UPGRADES[i]
		if item.kind != selected_power: continue
		var col = row % 2; var line = int(row / 2);row += 1
		var rect = Rect2(395 + col * 409, 201 + line * 142, 383, 128)
		panel(rect, Color(0.18, 0.11, 0.26, 0.97), MINT if unlocked else Color("61516c"), 18, 2)
		text(item.name, rect.position + Vector2(17, 30), 18, GOLD, true, false, 2)
		wrapped(item.description, rect.position + Vector2(17, 59), 347, 15, CREAM, 2)
		var level = int(data.power_levels[item.id]); var cost = MonsterCatalog.upgrade_cost(item, level)
		var full = level >= int(item.max)
		text(str(level) + " / " + str(item.max), rect.position + Vector2(18, 111), 17, MINT, true)
		button(Rect2(rect.position + Vector2(107, 90), Vector2(258, 30)), "BLOQUEADO" if not unlocked else ("NO MÁXIMO" if full else str(cost) + " MOEDAS"), "power_upgrade_" + str(i), Color("5c4d69") if not unlocked else Color("8054a7"), -2, 15)
	if selected_power == 3:
		text("VOE POR CIMA. MERGULHE PARA COLETAR.", Vector2(406, 430), 24, MINT, true)
		wrapped("Segure a tela para descer. Solte para subir. O tempo do bônus começa depois da transformação.", Vector2(407, 483), 747, 22, CREAM, 3)
	button(Rect2(68, 648, 240, 59), "VOLTAR", "back", Color("513c67"), -2, 22)
	button(Rect2(957, 648, 247, 59), "MELHORIAS", "shop", Color("487385"), -2, 21)

func capture_menu_preview() -> void :
	var suite = load("res://tests/menu_ui_test.gd").new()
	add_child(suite)
	await suite.run(self)

func adjust_mix(channel: String, delta: float) -> void :
	if not data.audio_levels.has(channel): return
	data.audio_levels[channel] = clampf(float(data.audio_levels[channel]) + delta, 0, 1)
	data.audio = true;sound.set_enabled(true);sound.set_mix(data.audio_levels);save_game()
	if channel == "voices": sound.play("zombie_chuckle_1", -17)
	elif channel == "effects": sound.play("coin", -12)

func update_slider(point: Vector2) -> void :
	if slider_channel.is_empty(): return
	var value = clampf((point.x - 411) / 492.0, 0, 1)
	data.audio_levels[slider_channel] = value;data.audio = true
	sound.set_enabled(true);sound.set_mix(data.audio_levels)

func draw_settings() -> void :
	home_menu.label(self, "CONFIGURAÇÕES", Vector2(69, 109), 45, GOLD, false, -1, true, 5)
	home_menu.gear(self, Vector2(1162, 87), 30, ui_time * 0.4)
	button(Rect2(550, 93, 250, 48), "PERFIL E ESTATÍSTICAS", "profile_open", Color("735a92"), -2, 17)
	if settings_from != "pause": button(Rect2(842, 93, 250, 48), "BACKUP DO PROGRESSO", "backup_open", Color("426e72"), -2, 17)
	var channels = ["music", "effects", "voices"]
	var titles = ["MÚSICA", "EFEITOS", "VOZES"]
	for i in range(3):
		var y = 185 + i * 137
		var channel = channels[i]
		panel(Rect2(146, y, 989, 113), Color("2b203c"), Color("826b87"), 23, 2)
		home_menu.label(self, titles[i], Vector2(179, y + 41), 26, GOLD, false)
		home_menu.label(self, str(roundi(float(data.audio_levels[channel]) * 100)) + "%", Vector2(1033, y + 69), 28, MINT, true)
		button(Rect2(326, y + 32, 55, 51), "−", "mix_minus_" + channel, Color("513c67"), -2, 27)
		button(Rect2(929, y + 32, 55, 51), "+", "mix_plus_" + channel, Color("513c67"), -2, 27)
		var bar = Rect2(411, y + 49, 492, 17)
		progress_bar(bar, float(data.audio_levels[channel]), MINT)
		draw_circle(Vector2(bar.position.x + bar.size.x * float(data.audio_levels[channel]), bar.get_center().y), 14, GOLD)
		buttons.append({"rect": Rect2(394, y + 22, 527, 73), "action": "mix_slider_" + channel})
	button(Rect2(69, 642, 245, 57), "VOLTAR", "back", Color("513c67"), -2, 23)
	button(Rect2(330, 642, 256, 57), "DIÁRIO DE PARTIDAS", "analytics_open", Color("427a72"), -2, 17)
	if not data.audio: button(Rect2(878, 642, 258, 57), "ATIVAR SOM", "audio", Color("4c786a"), -2, 23)

func draw_backup() -> void :
	text("SALVAR E RECUPERAR PROGRESSO", Vector2(65, 115), 39, GOLD, true, false, 4)
	panel(Rect2(68, 166, 1142, 402), Color("2c203a"), Color("826b87"), 24, 3)
	wrapped("COPIAR BACKUP: copie seu progresso e cole em uma nota, mensagem ou arquivo. Depois, instale o novo APK, copie o texto de volta e toque em LER BACKUP.", Vector2(101, 218), 1060, 23, CREAM, 3)
	wrapped("IMPORTANTE: a versão antiga deve continuar instalada até o backup ser copiado. A reinstalação pode apagar os dados internos do Android.", Vector2(101, 320), 1060, 21, CORAL, 3)
	if backup_preview.is_empty():
		text("Nenhum backup aguardando confirmação.", Vector2(103, 489), 19, MINT)
	else:
		text("RESTAURAR: %d moedas / %d corridas / recorde %d" % [int(backup_preview.get("wallet", 0)), int(backup_preview.get("runs", 0)), int(backup_preview.get("best", 0))], Vector2(103, 465), 23, MINT)
		button(Rect2(743, 483, 420, 61), "CONFIRMAR RESTAURAÇÃO", "backup_confirm", Color("527967"), -2, 19)
	button(Rect2(68, 607, 320, 66), "COPIAR BACKUP", "backup_export", Color("427a72"), -2, 21)
	button(Rect2(412, 607, 450, 66), "LER BACKUP COPIADO", "backup_import", Color("735a92"), -2, 21)
	button(Rect2(883, 607, 324, 66), "VOLTAR", "back", Color("513c67"), -2, 21)

func draw_collection() -> void :
	codex.paint(self)

func animated_result_souls() -> int:
	var duration = clampf(float(runner.souls) * 0.055, 1.4, 4.2)
	return mini(runner.souls, int(float(runner.souls) * clampf((result_time - 0.25) / duration, 0, 1)))

func paint_market_rows() -> void :
	if screen != "market": return
	paint_target = market_canvas
	market.paint_rows(self)
	paint_target = self

func preview_v7() -> void :
	var suite = load("res://tests/visual_v7.gd").new();add_child(suite)
	await suite.run(self)

func preview_rig() -> void :
	var suite = load("res://tests/rig_game_preview.gd").new()
	add_child(suite)
	await suite.run(self)

func preview_sprite() -> void :
	var suite = load("res://tests/whole_sprite_preview.gd").new()
	add_child(suite)
	await suite.run(self)

func start_lab(kind: String, count: int = -1, stage: int = -1) -> void :
	passenger_captures.clear()
	if not lab_active:
		lab_saved_runner = runner;lab_data = data.duplicate(true);lab_active = true
		lab_context = {"settings_from": settings_from, "stats": last_stats.duplicate(true), "challenges": run_challenges.duplicate(), "settled": run_settled, "report": run_report.duplicate(true)}
	lab_kind = kind;runner = HordeRun.new()
	runner.start_developer(kind, lab_count if count < 1 else count, lab_stage if stage < 0 else stage)
	runner.bird.configure(data)
	runner.jump_delay_step = lab_delay;lab_hitboxes = kind == "collision"
	if kind == "powers": runner.power_owned = [2,3,4,5,6];runner.levels.frenzy = 1
	if kind in ["harvester","spectral"]:
		runner.developer_kind = "";runner.power_owned = [3,4,5,6];runner.blessings.begin(runner,5 if kind == "harvester" else 6)
	if kind == "sky":
		lab_sky_count = runner.active_count()
		runner.active_cosmetics = data.get("active_cosmetics", []).duplicate()
		for i in range(runner.members.size()): runner.members[i].kind = 1 if i % 2 == 1 else 0
		runner.sewer.encounter.offer(runner, true, "space")
	if kind == "space":
		runner.developer_kind = "";runner.active_cosmetics = []
		for item in HordeMeta.COSMETICS: runner.active_cosmetics.append(item.id)
		for i in range(runner.members.size()): runner.members[i].kind = 1 if i % 3 == 1 else 0
		runner.ensure_tunnels(350000)
		if lab_stage > 0 and runner.tunnels.size() >= lab_stage: runner.world_px = float(runner.tunnels[lab_stage - 1].entry) + float(runner.tunnels[lab_stage - 1].length) + 700
		for i in range(lab_stage + 2): runner.update_tunnels()
		runner.power_owned = [3,4,7,8]
		runner.entities.clear();runner.events.clear();runner.space.begin(runner,true)
	if kind == "sewer":
		runner.developer_kind = "";runner.power_owned = [3,4];runner.active_cosmetics = data.get("active_cosmetics",[]).duplicate()
		for i in range(runner.members.size()): runner.members[i].kind = 1 if i%3==1 else 0
		runner.entities.clear();runner.events.clear();runner.sewer.encounter.offer(runner,true,"both")
	camera_focus = 0;camera_zoom = CAMERA_BASE_ZOOM;camera_ground_shift = 0;camera_sewer_pan = 0;perfect_left = 0
	effects.clear();ui_effects.clear();scenery.reset();end_delay = -1
	last_save = 0;last_stats.clear();run_challenges.clear();trail_tick = 0
	change_screen("run")
	if kind not in ["sewer", "sky", "space"]: show_toast("TESTE: " + LAB_LABELS[LAB_KINDS.find(kind)], 2.5)

func leave_lab() -> void :
	if not lab_active: return
	data = lab_data;runner = lab_saved_runner;lab_active = false
	settings_from = lab_context.settings_from;last_stats = lab_context.stats;run_challenges.assign(lab_context.challenges)
	run_settled = lab_context.settled;run_report = lab_context.report
	end_delay = -1;effects.clear();ui_effects.clear();scenery.reset()

func draw_developer() -> void :
	home_menu.label(self, "DESENVOLVEDOR TESTE", Vector2(69, 102), 38, GOLD, false, -1, true, 4)
	text("Versão " + str(ProjectSettings.get_setting("application/config/version")) + " • Escolha uma família para testar.", Vector2(70, 143), 20, CREAM)
	for i in range(LAB_KINDS.size()):
		button(Rect2(70 + (i % 4) * 289, 175 + int(i / 4) * 62, 274, 50), LAB_LABELS[i], "lab_kind_" + LAB_KINDS[i], Color("513c67"), -2, 16)
	button(Rect2(70,492,369,43),"NINHO DAS AVES MALDITAS","birds_open",Color("4c786a"),-2,19)
	button(Rect2(70, 548, 369, 49), "HORDA: " + str(lab_count), "lab_count", Color("4c786a"), -2, 21)
	button(Rect2(456, 548, 369, 49), "TÚNEL: " + str(lab_stage), "lab_stage", Color("4c786a"), -2, 21)
	button(Rect2(842, 548, 369, 49), "ATRASO: " + str(snappedf(lab_delay * 1000, 0.1)) + " ms / zumbi", "lab_delay", Color("4c786a"), -2, 19)
	button(Rect2(70, 642, 245, 57), "VOLTAR", "back", Color("513c67"), -2, 23)
	button(Rect2(330, 642, 300, 57), "BANCADA DE ITENS", "item_lab_open", Color("4c786a"), -2, 21)
	if bool(ProjectSettings.get_setting("testing/catalog_funds_enabled",false)):
		button(Rect2(650,642,560,57),"REPOR MOEDAS E DIAMANTES DE TESTE","developer_test_funds",Color("4c786a"),-2,21)
	text("Testes da bancada preservam sua coleção e seu progresso.", Vector2(70,627), 18, MINT)

func draw_collision_guides() -> void :
	for e in runner.entities:
		if e.taken: continue
		if MonsterCatalog.VEHICLES.has(e.kind) or e.kind == "helicopter":
			var body = HordeBalance.surface(e)
			paint_target.draw_rect(body, Color(0.5, 1, 0.8, 0.13))
			paint_target.draw_line(body.position, Vector2(body.end.x, body.position.y), MINT, 3, true)
			if e.kind == "helicopter":
				paint_target.draw_line(Vector2(body.position.x, body.end.y), body.end, GOLD, 3, true)
				paint_target.draw_rect(Rect2(e.x - 121, body.position.y, 60, body.size.y), Color(1, 0.2, 0.3, 0.3))
		elif e.kind in ["gap", "collapse"]:
			paint_target.draw_rect(Rect2(e.x, e.y, e.width, 100), Color(1, 0.3, 0.2, 0.18), false, 2)

func sprite_lab_labels() -> Array:
	if sprite_npcs and sprite_subject >= 5: return art.woman.singer.LABELS
	if sprite_npcs and sprite_subject == 3: return HordePoliceSprite.LAB_LABELS
	if sprite_npcs and sprite_subject == 2: return HordeWorkerSprite.LAB_LABELS

	if sprite_npcs and sprite_subject == 1:
		return HordeCivilWomanSprite.LAB_LABELS
	return ["idle", "run", "rise", "fall", "capture", "push", "panic"]

func draw_sprite_lab() -> void :
	var names = ["Civil de casaco azul", "Civil mulher", "Trabalhador", "Policial", "Soldado", "Cantora • Prata", "Cantora • Ônix"] if sprite_npcs else ["Zumbi", "Esqueleto", "Mascarado", "Mosca Mutante"]
	var states = sprite_lab_labels()
	home_menu.label(self, "TESTE DE SPRITES", Vector2(70, 102), 38, GOLD, false, -1, true, 4)
	text(names[sprite_subject] + "  •  " + states[sprite_state], Vector2(70, 146), 23, CREAM)
	panel(Rect2(70, 180, 1140, 375), Color("20182f"), Color("785b83"))
	var foot = Vector2(640, 520)
	paint_target.draw_line(Vector2(300, 521), Vector2(980, 521), MINT, 2, true)
	if sprite_npcs and sprite_subject == 0:
		var clips = ["parado_nervoso", "corrida", "susto_inicio_fuga", "transicao_susto_corrida", "captura", "transicao_corrida_captura", "parado_nervoso"]
		var clip: String = clips[sprite_state]
		var length = 3.2 if clip == "parado_nervoso" else (0.96 if clip == "corrida" else (1.08 if clip == "susto_inicio_fuga" else (1.7 if clip == "captura" else 0.12)))
		var clock = fposmod(sprite_clock, length + (0.3 if clip not in ["parado_nervoso", "corrida"] else 0.0))
		var flipped = clip in ["parado_nervoso", "captura", "transicao_corrida_captura"] or (clip == "susto_inicio_fuga" and HordeCivilSprite.sample(clip, clock) < 6)
		art.civil.paint(paint_target, {"state": "normal", "civil_clip": clip, "civil_time": clock, "civil_flip": flipped}, foot, 300)
		text(clip + "  •  quadro " + str(HordeCivilSprite.sample(clip, clock) + 1), Vector2(640, 222), 18, GOLD, false, true)
	elif sprite_npcs and sprite_subject == 1:

		var girl_clips: Array = HordeCivilWomanSprite.LAB_CLIPS
		var clip: String = girl_clips[clampi(sprite_state, 0, girl_clips.size() - 1)]
		var spec: Dictionary = HordeCivilWomanSprite.CLIPS[clip]
		var duration: float = float(spec["frames"]) / float(spec["fps"])
		var rest: float = 0.55 if clip in ["startle", "capture"] else 0.0
		var preview_age: float = minf(fposmod(sprite_clock, duration + rest), duration - 0.0001)
		var preview_entity: Dictionary = {
			"woman_clip": clip, 
			"woman_time": preview_age, 
			"woman_reverse": false, 
			"state": "capture" if clip == "capture" else "normal", 
			"capture_left": maxf(0.0, 0.62 - preview_age)
		}
		if art.woman.has_assets():
			art.woman.paint(paint_target, preview_entity, foot, 300.0)
			text("NOVA ARTE  •  quadro " + str(HordeCivilWomanSprite.sample(clip, preview_age) + 1) + " / " + str(spec["frames"]), Vector2(640, 222), 18, GOLD, false, true)
		else:
			text("Sprites da civil feminina ainda nao carregados", Vector2(640, 355), 21, CORAL, false, true)
	elif sprite_npcs and sprite_subject == 2:
		var preview: Dictionary = {"worker_time": sprite_clock, "worker_clip": "desastrado", "state": "normal"}
		if sprite_state == 1: preview.worker_clip = "defesa"
		elif sprite_state == 2:
			preview.worker_clip = "recover";preview.worker_time = minf(fposmod(sprite_clock, 0.8), 0.239)
		elif sprite_state == 3:
			var u = minf(fposmod(sprite_clock, 1.1) / 0.62, 1.0)
			preview.state = "capture";preview.capture_duration = 0.62;preview.capture_left = (1.0 - u) * 0.62
		var selected = HordeWorkerSprite.pose(preview)
		art.worker.paint(paint_target, preview, foot, 300.0)
		text(str(selected[0]) + "  •  quadro " + str(int(selected[1]) + 1), Vector2(640, 222), 18, GOLD, false, true)
	elif sprite_npcs and sprite_subject == 3:
		var preview: Dictionary = {"age": sprite_clock, "bob": 0.0, "vx": -135.0, "state": "normal"}
		if sprite_state == 1: preview.police_clip = "defesa"
		elif sprite_state == 2:
			var u = minf(fposmod(sprite_clock, 1.07) / 0.62, 1.0)
			preview.state = "capture";preview.capture_duration = 0.62;preview.capture_left = (1.0 - u) * 0.62
		elif sprite_state == 3: preview.police_clip = "suspenso"
		elif sprite_state == 4:
			var clock = fposmod(sprite_clock, 1.67)
			preview.age = clock
			if clock >= 0.65:
				preview.state = "capture";preview.capture_duration = 0.62;preview.capture_left = maxf(0.0, 1.27 - clock)
		var selected = HordePoliceSprite.pose(preview)
		art.police_sprite.paint(paint_target, preview, foot, 250.0)
		text(str(selected[0]) + "  •  quadro " + str(int(selected[1]) + 1), Vector2(640, 222), 18, GOLD, false, true)
	elif sprite_npcs and sprite_subject >= 5:
		var look := "prata" if sprite_subject == 5 else "onix"
		var model: Dictionary = art.woman.singer.preview(look, sprite_state, sprite_clock)
		art.woman.paint(paint_target, model, foot, 250.0)
		var frame: int = art.woman.singer.sample(model)
		text("Quadro %02d / 20" % (frame + 1), Vector2(640, 216), 18, GOLD, false, true)
	else:
		var kind = [4, 6, 7, 8, 5][sprite_subject] if sprite_npcs else sprite_subject
		var preview_state: String = str(states[sprite_state])
		var preview_phase: float = sprite_clock * 1.4
		if kind == 3 and preview_state in ["capture", "panic"]:

			var preview_duration: float = HordeFlyApprovedSprite.action_seconds(preview_state)
			preview_phase = minf(fposmod(sprite_clock, preview_duration + 0.35) / preview_duration, 1.0)
		if kind == 3 and not sprite_preview_from_state.is_empty():
			var from_clip: String = HordeFlyApprovedSprite.animation_for(sprite_preview_from_state, 0.0)
			var to_clip: String = HordeFlyApprovedSprite.animation_for(preview_state, 0.0)
			var duration: float = HordeFlyApprovedSprite.transition_duration(from_clip, to_clip)
			var blend: float = smoothstep(0.0, duration, sprite_clock)
			if blend < 1.0:
				actor.paint(paint_target, kind, foot, 300, sprite_preview_from_clock * 1.4, sprite_preview_from_state, sprite_preview_from_clock + sprite_clock, 0.0, Color(1.0, 1.0, 1.0, 1.0 - blend))
				actor.paint(paint_target, kind, foot, 300, preview_phase, preview_state, sprite_clock, 0.0, Color(1.0, 1.0, 1.0, blend))
			else:
				actor.paint(paint_target, kind, foot, 300, preview_phase, preview_state, sprite_clock)
		else:
			actor.paint(paint_target, kind, foot, 300, preview_phase, preview_state, sprite_clock)
	button(Rect2(70, 580, 365, 54), "PRÓXIMO PERSONAGEM", "sprite_subject", Color("513c67"), -2, 20)
	button(Rect2(457, 580, 365, 54), "PRÓXIMA ANIMAÇÃO", "sprite_state", Color("513c67"), -2, 20)
	button(Rect2(844, 580, 365, 54), "CONTINUAR" if sprite_paused else "PAUSAR", "sprite_pause", Color("4c786a"), -2, 20)
	button(Rect2(70, 652, 245, 49), "VOLTAR", "back", Color("513c67"), -2, 22)
