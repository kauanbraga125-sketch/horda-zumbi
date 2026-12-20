class_name HordeSound
extends Node
signal result_cue(name: String, pitch: float, volume: float)
signal scene_cue(name: String, volume: float, pan: float)

const Score = preload("res://scripts/course_score.gd")
var score = Score.new()
var soundscape = preload("res://scripts/course_soundscape.gd").new()
var distant_players: Array[AudioStreamPlayer] = []
var distant_panners: Array[AudioEffectPanner] = []
var extra_cooldowns: Dictionary = {}
var distant_fixed: Array[bool] = []
var distant_points: Array[Vector2] = []
var distant_base: Array[float] = []

var coin_players: Array[AudioStreamPlayer] = []
var voice_players: Array[AudioStreamPlayer] = []
var ui_player: AudioStreamPlayer
var coin_index = 0
var coin_step = 0
var coin_at = -10000
var perfect_index = -1
var voice_index = 0
var enabled = true
var music: AudioStreamPlayer
var music_players: Array[AudioStreamPlayer] = []
var music_weights = [1.0, 0.0]
var music_targets = [1.0, 0.0]
var music_index = 0
var ambience: AudioStreamPlayer
var players: Array[AudioStreamPlayer] = []
var clips: Dictionary = {}
var track = ""
var last_played: Dictionary = {}
var last_voice = -5000
var rotor: AudioStreamPlayer
var engine: AudioStreamPlayer
var fire: AudioStreamPlayer
var wings: AudioStreamPlayer
var cauldron: AudioStreamPlayer
var footsteps: AudioStreamPlayer
var heavy_steps: AudioStreamPlayer
var jar_loop: AudioStreamPlayer
var result_liquid: AudioStreamPlayer
var result_fill_target = -80.0
var atmosphere: Array[AudioStreamPlayer] = []
var atmosphere_key = ""
var atmosphere_index = 0
var atmosphere_weights = [0.0, 0.0]
var atmosphere_targets = [0.0, 0.0]
var variants: Dictionary = {}
var variant_next: Dictionary = {}
var group_last: Dictionary = {}
var loop_choices: Dictionary = {}
var duck_left = 0.0
var duck_db = 0.0
var mix_levels = {"music": 0.75, "effects": 0.85, "voices": 1.0}

func _ready() -> void :
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter = AudioEffectHardLimiter.new();limiter.ceiling_db = - 0.8;limiter.release = 0.08
		AudioServer.add_bus_effect(0, limiter)
	for bus in ["HordeMusic", "HordeEffects", "HordeVoices"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus();AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in range(6):
		var bus = "HordeDistant"+str(i)
		if AudioServer.get_bus_index(bus)<0:
			AudioServer.add_bus();AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
		var index = AudioServer.get_bus_index(bus)
		AudioServer.set_bus_send(index,"HordeEffects")
		if AudioServer.get_bus_effect_count(index)==0:AudioServer.add_bus_effect(index,AudioEffectPanner.new())
		distant_panners.append(AudioServer.get_bus_effect(index,0))
		var distant = AudioStreamPlayer.new();distant.bus = bus;add_child(distant);distant_players.append(distant)
		distant_fixed.append(false);distant_points.append(Vector2.ZERO);distant_base.append(-20.0)
	for i in range(2):
		var player = AudioStreamPlayer.new();player.bus = "HordeMusic";add_child(player);music_players.append(player)
	music = music_players[0]
	ambience = loop_player();rotor = loop_player();engine = loop_player();fire = loop_player();wings = loop_player();cauldron = loop_player()
	for i in range(10):
		var player = AudioStreamPlayer.new();add_child(player);players.append(player)
	for name in ["coin", "jump", "land", "recruit", "hit", "smash", "perk", "guard", "buy", "challenge", "finish", "voice_zombie", "voice_zombie_alt", "voice_skeleton", "voice_masked", "voice_fly", "death_zombie", "death_skeleton", "death_masked", "death_fly", "city_scream", "gunshot", "explosion", "tunnel", "soul_capture", "level_up", "ritual_fill", "metal_push", "glass_break", "civil_male", "civil_worker", "civil_female", "police_stop", "army_command", "transform_fly", "transform_mask", "revive", "car_crash", "car_horn", "car_approach_1", "car_approach_2"]:
		clips[name] = load("res://assets/audio/" + name + ".ogg")
	clips.power_warning = load("res://assets/audio/power-warning-v089.ogg")
	for name in ["bone_clack", "bone_rattle"]:
		clips[name] = AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://assets/audio/bone_spring/" + name + ".bin"))
	clips.voice_masked = load("res://assets/audio/voice_masked_v4.ogg")
	for i in range(1, 5):
		for prefix in ["civil_new_", "zombie_chuckle_"]: clips[prefix + str(i)] = load("res://assets/audio/" + prefix + str(i) + ".ogg")
	for kind in MonsterCatalog.VEHICLES: clips["smash_" + kind] = load("res://assets/audio/smash_" + kind + ".ogg")
	for name in ["city_ambience", "helicopter_loop", "plane_loop", "engine_loop", "fire_loop", "fly_wings_loop", "cauldron_loop", "music_menu_v6", "music_early_v6", "music_late_v6"]:
		var stream = load("res://assets/audio/" + name + ".ogg") as AudioStreamOggVorbis
		stream.loop = true;clips[name] = stream
	clips.moon_menu = clips.music_menu_v6;clips.midnight_run = clips.music_early_v6;clips.midnight_late = clips.music_late_v6
	footsteps = loop_player();heavy_steps = loop_player();jar_loop = loop_player()
	for i in range(2): atmosphere.append(loop_player())
	var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/v7/manifest.json"))
	for file in manifest.files:
		var key = str(file.event)
		if not variants.has(key): variants[key] = []
		var name = str(file.output).trim_suffix(".ogg")
		var stream = load("res://assets/audio/v7/" + str(file.output)) as AudioStreamOggVorbis
		stream.loop = bool(file.loop);clips[name] = stream;variants[key].append(name)
	result_liquid=loop_player()
	for name in ["soul","fill","full","coin","reward"]:
		var stream=AudioStreamWAV.new();stream.format=AudioStreamWAV.FORMAT_16_BITS;stream.mix_rate=32000;stream.stereo=false
		stream.data=FileAccess.get_file_as_bytes("res://assets/audio/results_v110/"+name+".pcm")
		if name=="fill": stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_begin=0;stream.loop_end=stream.data.size()/2
		clips["result_"+name]=stream
	for name in ["beam","hit","capture","energy","warning","return","discovery","music"]:
		var stream = AudioStreamWAV.new();stream.format = AudioStreamWAV.FORMAT_16_BITS;stream.mix_rate = 32000;stream.stereo = false
		stream.data = FileAccess.get_file_as_bytes("res://assets/audio/space_v130/" + name + ".pcm")
		if name == "music": stream.loop_mode = AudioStreamWAV.LOOP_FORWARD;stream.loop_begin = 0;stream.loop_end = stream.data.size() / 2
		clips["space_" + name] = stream
	for name in ["perfect","space_dash","space_boost","space_smash","creeper_wing"]:
		var stream = AudioStreamWAV.new();stream.format = AudioStreamWAV.FORMAT_16_BITS;stream.mix_rate = 32000;stream.stereo = false
		stream.data = FileAccess.get_file_as_bytes("res://assets/audio/adventure_v132/"+name+".pcm");clips[name] = stream
	for i in range(4):
		var p = AudioStreamPlayer.new();p.bus = "HordeEffects";add_child(p);coin_players.append(p)
	for i in range(2):
		var p = AudioStreamPlayer.new();p.bus = "HordeVoices";add_child(p);voice_players.append(p)
	ui_player = AudioStreamPlayer.new();ui_player.bus = "HordeEffects";add_child(ui_player)
	var hazard_warning = clips.power_warning
	for key in ["perfect_1","perfect_2","perfect_3","perfect_4","transform_fly","transform_mask","power_warning","egg_crack","egg_hatch"]:
		clips[key] = AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://assets/audio/v169/"+key+".bin"))
	clips.ending_warning = clips.power_warning;clips.power_warning = hazard_warning
	var piano = AudioStreamWAV.new();piano.format = AudioStreamWAV.FORMAT_16_BITS;piano.mix_rate = 32000;piano.stereo = false
	piano.data = FileAccess.get_file_as_bytes("res://assets/audio/v169/coin.pcm");clips.coin_piano = piano
	set_mix(mix_levels)
	for name in ["bird_pipoco","bird_fiapo","bird_ferrugem","bird_agourinho","bird_barao","sewer_water","sewer_splash","egg_crack","egg_hatch"]:
		var stream = AudioStreamWAV.new();stream.format = AudioStreamWAV.FORMAT_16_BITS;stream.mix_rate = 32000;stream.stereo = false
		stream.data = FileAccess.get_file_as_bytes("res://assets/audio/v136/"+name+".pcm")
		if name=="sewer_water": stream.loop_mode = AudioStreamWAV.LOOP_FORWARD;stream.loop_end = stream.data.size()/2
		clips[name] = stream
	for name in ["sopro","grito"]:
		var stream = AudioStreamWAV.new();stream.format = AudioStreamWAV.FORMAT_16_BITS;stream.mix_rate = 32000;stream.stereo = false
		stream.data = FileAccess.get_file_as_bytes("res://assets/audio/apito/"+name+".pcm");clips["apito_"+name] = stream
	for name in ["sewer_rush","sewer_gate"]:
		var stream = AudioStreamWAV.new();stream.format = AudioStreamWAV.FORMAT_16_BITS;stream.mix_rate = 32000;stream.stereo = false
		stream.data = FileAccess.get_file_as_bytes("res://assets/audio/v137/"+name+".pcm")
		if name=="sewer_rush": stream.loop_mode = AudioStreamWAV.LOOP_FORWARD;stream.loop_end = stream.data.size()/2
		clips[name] = stream

	for key in ["egg_crack","egg_hatch"]:
		clips[key] = AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://assets/audio/v169/"+key+".bin"))
	clips.chapel_bell = AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://assets/audio/cemiterio/capela-sino.bin"))

func loop_player() -> AudioStreamPlayer:
	var player = AudioStreamPlayer.new();player.bus = "HordeEffects";add_child(player);return player

func set_mix(value: Dictionary) -> void :
	for channel in ["music", "effects", "voices"]:
		mix_levels[channel] = clampf(float(value.get(channel, mix_levels[channel])), 0, 1)
		var bus = "HordeMusic" if channel == "music" else ("HordeVoices" if channel == "voices" else "HordeEffects")
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), linear_to_db(maxf(0.0001, mix_levels[channel])))

func _process(dt: float) -> void :
	for key in extra_cooldowns:extra_cooldowns[key] = maxf(0.0,float(extra_cooldowns[key])-dt)
	if is_instance_valid(result_liquid): result_liquid.volume_db=move_toward(result_liquid.volume_db,result_fill_target,dt*100)
	duck_left = maxf(0, duck_left - dt)
	for i in range(2):
		atmosphere_weights[i] = move_toward(atmosphere_weights[i], atmosphere_targets[i], dt / 1.1)
		atmosphere[i].volume_db = -13 + linear_to_db(maxf(0.0001, atmosphere_weights[i]))
		if atmosphere_weights[i] <= 0.001 and atmosphere_targets[i] == 0 and atmosphere[i].playing: atmosphere[i].stop()
	var voice_active = false
	for p in players+voice_players:
		if p.playing and p.bus == "HordeVoices" and mix_levels.voices > 0.001: voice_active = true;break
	duck_db = move_toward(duck_db, -2.5 if voice_active or duck_left > 0 else 0.0, dt * (65 if voice_active or duck_left > 0 else 11))
	if music.playing and music.stream.get_length() - music.get_playback_position() < 1.1 and music_targets[music_index] == 1:
		var same = track;track = "";set_music(same)
	for i in range(2):
		music_weights[i] = move_toward(music_weights[i], music_targets[i], dt / 0.95)
		music_players[i].volume_db = -6 + duck_db + linear_to_db(maxf(0.0001, music_weights[i]))
		if music_weights[i] <= 0.001 and music_targets[i] == 0 and music_players[i].playing: music_players[i].stop()

func set_enabled(value: bool) -> void :
	enabled = value
	for player in music_players + atmosphere + distant_players + [ambience, rotor, engine, fire, wings, cauldron, footsteps, heavy_steps, jar_loop, result_liquid]: player.stream_paused = not value
	if not value:
		for player in players + distant_players + coin_players + voice_players + [ui_player]: player.stop()

func set_music(name: String) -> void :
	if track == name: return
	track = name
	music_targets[music_index] = 0
	music_index = 1 - music_index;music = music_players[music_index]
	music.stream = clips[name] if clips.has(name) else score.music(name);music.volume_db = -80;music.play();music.stream_paused = not enabled
	music_weights[music_index] = 0;music_targets[music_index] = 1

func set_area(area: int, running: bool) -> void :
	set_atmosphere("AMB_00" if area == 1 and running else "")

func set_menu(active: bool) -> void :
	set_loop(cauldron, "cauldron_loop", active, -19)

func play_monster(kind: int, death: bool = false) -> void :
	if not death:
		var now = Time.get_ticks_msec()
		if now - last_voice < 1300: return
		last_voice = now
	var names = ["zombie", "skeleton", "masked", "fly"]
	var name = ("death_" if death else "voice_") + names[clampi(kind, 0, 3)]
	if kind == 0 and not death: name = "zombie_chuckle_" + str(randi_range(1, 4)) if randf() < 0.7 else "voice_zombie_alt"
	play(name, -13 if death else -17)

func voice_clip(name: String) -> bool:
	return name.begins_with("voice_") or name.begins_with("death_") or name.begins_with("civil_") or name.begins_with("zombie_chuckle_") or name in ["police_stop", "army_command", "city_scream"]

func play(name: String, volume: float = -12) -> void :
	if not enabled: return
	if name=="coin": play_coin();return
	if name=="perfect": play_perfect();return
	if name=="egg_crack": play_ui_restart(name);return
	if name in ["transform_fly","transform_mask","egg_hatch","ending_warning"]: play_priority(name,volume);return
	var groups = {"jump": "MOV_02", "land": "MOV_03", "heavy_land": "MOV_05", "ui_confirm": "UI_01", "ui_back": "UI_02", "buy": "UI_03", "ui_denied": "UI_04", "coin": "REC_01", "jar_full": "RIT_02", "finish": "DER_01", "recruit": "MON_01", "member_lost": "MON_02", "pit_fall": "MON_03", "hit": "COL_01", "perk": "POW_01", "soul_capture": "REC_02", "power_end": "POW_02"}
	if groups.has(name):
		play_group(groups[name], volume);return
	if name in ["civil_male", "civil_worker", "civil_female"]: name = "civil_new_" + str(randi_range(1, 4))
	if not clips.has(name): return
	var now = Time.get_ticks_msec()
	if now - int(last_played.get(name, -1000)) < (1400 if voice_clip(name) and name not in ["death_zombie", "voice_fly"] else 140 if name == "metal_push" else 90): return
	last_played[name] = now
	var voice = voice_clip(name)
	if mix_levels.effects > 0.001 and name in ["car_crash", "explosion", "transform_fly", "transform_mask", "smash_car"]: duck_left = maxf(duck_left, 0.65)
	if voice:
		var active: Array = players.filter(func(p): return p.playing and p.bus=="HordeVoices")
		var capacity = 2-voice_players.filter(func(p):return p.playing and p.bus=="HordeVoices").size()
		if capacity<=0:return
		if active.size()>=capacity: active[0].stop()
	var chosen: AudioStreamPlayer
	for player in players:
		if not player.playing: chosen = player;break
	if chosen == null and voice:
		for player in players:
			if player.bus != "HordeVoices": chosen = player;break
	if chosen == null: return
	chosen.bus = "HordeVoices" if voice else "HordeEffects"
	chosen.stream = clips[name]
	chosen.volume_db = clampf((-6 if voice else -10) + (volume + 17 if voice else volume + 12), -29, 0)
	chosen.pitch_scale = 1.0 if name in ["perk", "finish", "challenge", "tunnel", "transform_fly", "transform_mask", "car_crash", "chapel_bell"] else randf_range(0.985, 1.025)
	chosen.play()

func course_music(run) -> String:
	return score.choose(run)

func update_course(run: HordeRun, running: bool, burning: bool = false) -> void :
	if not running:
		for p in [rotor, engine, fire, wings, footsteps, heavy_steps] + distant_players:
			if p.playing:p.stop()
		set_atmosphere("")
		return
	var previous_mode = score.mode
	set_music(course_music(run))
	if score.mode!=previous_mode:
		for p in distant_players:p.stop()
	if run.sewer.active:
		for p in [fire,wings,footsteps,heavy_steps]:
			if p.playing:p.stop()
		if run.pursuit.active and not clips.has("subsolo"):
			var motor := AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://assets/audio/avenida/subsolo.bin"))
			motor.loop = true
			clips["subsolo"] = motor
		set_loop(rotor,"subsolo",run.pursuit.active,-18+4*sin(run.elapsed*1.7))
		set_atmosphere("");set_loop(engine,"sewer_rush",true,-20+run.sewer.pressure*8);return
	if run.space.active or run.sky.active:
		for p in [rotor,engine,fire,wings,footsteps,heavy_steps]:
			if p.playing:p.stop()
		set_atmosphere(score.ambient())
		return
	var heli_distance = 2000.0; var engine_distance = 2000.0; var aircraft = false; var motorcycle = false
	for entity in run.entities:
		if entity.taken: continue
		if entity.kind == "helicopter": heli_distance = minf(heli_distance, absf(entity.x - HordeRun.ANCHOR))
		elif MonsterCatalog.VEHICLES.has(entity.kind) and absf(entity.x - HordeRun.ANCHOR) < engine_distance:
			engine_distance = absf(entity.x - HordeRun.ANCHOR);aircraft = entity.kind == "plane";motorcycle = entity.kind == "moto"
	set_loop(rotor, "helicopter_loop", heli_distance < 1050, -24 - clampf(heli_distance / 1050, 0, 1) * 10)
	if run.pursuit.exposed(run):
		set_loop(engine,"engine_loop",run.pursuit.phase!="hidden",-27+11*run.pursuit.heat)
	else:
		set_loop(engine, loop_variant("VEI_01") if motorcycle else ("plane_loop" if aircraft else "engine_loop"), engine_distance < 1050, -25 - clampf(engine_distance / 1050, 0, 1) * 10)
	set_loop(fire, "fire_loop", burning, -27)
	set_loop(wings, "fly_wings_loop", run.perk_kind == 3 and run.perk_left > 0, -19)
	var grounded = 0
	for m in run.members:
		if not m.falling and m.y >= run.ground_y(m.x) - 0.1 and m.vy == 0 and m.push_left <= 0: grounded += 1
	var on_ground = grounded > 0 and run.transform_left <= 0 and run.perk_kind != 3
	set_loop(footsteps, loop_variant("MOV_01"), on_ground and run.perk_kind != 2, -13)
	set_loop(heavy_steps, loop_variant("MOV_04"), on_ground and run.perk_kind == 2, -14)
	set_atmosphere("AMB_04" if run.inside_tunnel() else ("AMB_00" if run.area() == 1 else ""))

func set_loop(player: AudioStreamPlayer, name: String, active: bool, volume: float) -> void :
	if not active:
		if player.playing:player.stop()
		return
	if not player.playing or player.stream != clips[name]: player.stream = clips[name];player.play()
	if absf(player.volume_db-volume)>.05:player.volume_db = volume
	if player.stream_paused==enabled:player.stream_paused = not enabled

func choose_variant(group: String) -> String:
	if not variants.has(group): return ""
	var options: Array = variants[group]
	var index = int(variant_next.get(group, randi_range(0, options.size() - 1))) % options.size()
	variant_next[group] = (index + 1) % options.size()
	return str(options[index])

func loop_variant(group: String) -> String:
	if not loop_choices.has(group): loop_choices[group] = choose_variant(group)
	return str(loop_choices[group])

func play_group(group: String, volume: float = -12, voice: bool = false) -> void :
	if not enabled or not variants.has(group): return
	var now = Time.get_ticks_msec()
	var interval = 180 if group in ["MOV_03", "MOV_05", "MON_02", "MON_03"] else (90 if group == "REC_01" else 70)
	if now - int(group_last.get(group, -10000)) < interval: return
	group_last[group] = now
	var key = choose_variant(group)
	if group.begins_with("UI_") and players.all(func(p):return p.playing):players[-1].stop()
	for p in players:
		if p.playing: continue
		p.stream = clips[key];p.bus = "HordeVoices" if voice else "HordeEffects"
		p.volume_db = clampf(volume + (4 if group=="UI_03" else 1), -29, -7)
		p.pitch_scale = randf_range(0.98, 1.025) if group in ["REC_01", "MOV_02", "MOV_03"] else 1.0
		p.play();return

func celebrate() -> void :

	play_group("VIT_01", -11);play_group("VIT_02", -17, true);duck_left = 0.9

func set_jar(active: bool) -> void :
	set_loop(jar_loop, loop_variant("RIT_01"), active, -9)

func set_atmosphere(group: String) -> void :
	if group == atmosphere_key: return
	atmosphere_key = group
	atmosphere_targets[atmosphere_index] = 0
	if group.is_empty(): return
	atmosphere_index = 1 - atmosphere_index
	var p = atmosphere[atmosphere_index]
	p.stream = score.effect(group.trim_prefix("NEW_")) if group.begins_with("NEW_") else clips[choose_variant(group)];p.volume_db = -70;p.play();p.stream_paused = not enabled
	atmosphere_weights[atmosphere_index] = 0;atmosphere_targets[atmosphere_index] = 1

func results_one_shot(name: String, pitch: float = 1.0, volume: float = -14) -> void:
	if not enabled or not clips.has(name): return
	if name in ["result_full","result_reward"]: duck_left=maxf(duck_left,0.55)
	for player in players:
		if player.playing: continue
		player.bus="HordeEffects";player.stream=clips[name];player.volume_db=volume
		player.pitch_scale=pitch;player.play();result_cue.emit(name,pitch,volume);return

func results_soul(index: int) -> void:
	results_one_shot("result_soul",0.94+float(index%10)*0.022,-11)

func results_fill(active: bool, portion: float = 0.0) -> void:
	if not is_instance_valid(result_liquid): return
	if not active:
		if result_liquid.playing: result_cue.emit("result_fill_stop",1.0,-80)
		result_liquid.stop();result_fill_target=-80;return
	result_liquid.pitch_scale=0.94+portion*0.10
	if not result_liquid.playing:
		result_liquid.stream=clips.result_fill;result_liquid.volume_db=-24;result_liquid.play()
		if enabled: result_cue.emit("result_fill",result_liquid.pitch_scale,-9)
	result_fill_target=-9+sin(portion*PI)*2;duck_left=maxf(duck_left,0.15)
	result_liquid.stream_paused=not enabled


func update_scene(run, scenery, running: bool) -> void:
	if not running:return
	var view = Rect2(Vector2(scenery.view_left,scenery.view_top),Vector2(scenery.view_right-scenery.view_left,scenery.view_bottom-scenery.view_top))
	var camera = Vector2(run.world_px-run.sky.start_world+view.position.x,view.position.y)
	if run.sky.active:
		for i in range(distant_players.size()):
			if distant_players[i].playing and distant_fixed[i]:update_distant(i,view)
	elif not run.sewer.active:
		for player in distant_players:player.stop()
	soundscape.advance(self,run,view,camera)

func play_extra(key: String, volume: float = -10.0, cooldown: float = .10) -> void:
	if not enabled or float(extra_cooldowns.get(key,0.0))>0:return
	for player in players:
		if player.playing:continue
		player.bus = "HordeEffects";player.stream = score.effect(key)
		player.pitch_scale = 1.0;player.volume_db = minf(volume,-12.0);player.play()
		extra_cooldowns[key] = cooldown;scene_cue.emit(key,volume,0.0);return

func play_distant(key: String, volume: float, pan: float, pitch: float = 1.0) -> void:
	if not enabled:return
	for i in range(distant_players.size()):
		var player = distant_players[i]
		if player.playing:continue
		distant_fixed[i] = false
		player.stream = score.effect(key);player.volume_db = volume;player.pitch_scale = pitch
		distant_panners[i].pan = clampf(pan,-.75,.75);player.play();scene_cue.emit(key,volume,pan);return

func play_energy_fallback(volume: float, pan: float) -> void:
	if not enabled:return
	for i in range(distant_players.size()):
		var player = distant_players[i]
		if player.playing:continue
		distant_fixed[i] = false
		player.stream = clips.space_dash;player.volume_db = volume;player.pitch_scale = 1.18
		distant_panners[i].pan = clampf(pan,-.75,.75);player.play();scene_cue.emit("plasma_existing",volume,pan);return


func play_distant_at(key: String, volume: float, point: Vector2, view: Rect2, pitch: float = 1.0, offset: float = 0.0) -> void:
	if not enabled:return
	var chosen = -1
	for i in range(distant_players.size()):
		if not distant_players[i].playing: chosen = i;break
	if chosen<0:
		var quietest = 0
		for i in range(1,distant_players.size()):
			if distant_players[i].volume_db<distant_players[quietest].volume_db: quietest = i
		if volume<=distant_players[quietest].volume_db+2.0: return
		chosen = quietest
	for i in [chosen]:
		var player = distant_players[i]
		player.stop();player.stream = score.effect(key);player.pitch_scale = pitch
		distant_fixed[i] = true;distant_points[i] = point;distant_base[i] = volume
		update_distant(i,view)
		player.play(offset);scene_cue.emit(key,player.volume_db,distant_panners[i].pan);return

func update_distant(index: int, view: Rect2) -> void:
	var point = distant_points[index]
	var mix = soundscape.spatial(point,view)
	var edge = Vector2(clampf(point.x,view.position.x,view.end.x),clampf(point.y,view.position.y,view.end.y))
	var retreat = minf(24.0,point.distance_to(edge)*.018)
	distant_players[index].volume_db = distant_base[index]-mix.y*.55-retreat
	distant_panners[index].pan = mix.x

func play_coin() -> void:
	if not enabled:return
	var now = Time.get_ticks_msec()
	if now-coin_at>900: coin_step = 0
	coin_at = now
	var notes = [0,2,4,5,7,9,11,12]
	var p = coin_players[coin_index];coin_index = (coin_index+1)%coin_players.size()
	p.stop();p.stream = clips.coin_piano;p.pitch_scale = pow(2.0,float(notes[mini(coin_step,7)])/12.0);p.volume_db = -13;p.play()
	coin_step = mini(7,coin_step+1)

func play_perfect() -> void:
	if not enabled:return
	perfect_index = (perfect_index+1)%4
	play_priority("perfect_"+str(perfect_index+1),-11)

func play_priority(key: String,volume: float = -14) -> void:
	if not enabled:return
	if key=="ending_warning":
		for p in voice_players:
			if p.playing and p.stream==clips[key]:return
	if key not in ["ending_warning","egg_hatch"]:
		for normal in players:
			if normal.bus=="HordeVoices":normal.stop()
	var p = voice_players[voice_index];voice_index = (voice_index+1)%2
	p.stop();p.bus = "HordeEffects" if key in ["ending_warning","egg_hatch"] else "HordeVoices"
	p.stream = clips[key];p.volume_db = clampf(volume,-22,-10);p.pitch_scale = 1;p.play()

func play_ui_restart(key: String) -> void:
	if not enabled:return
	ui_player.stop();ui_player.stream = clips[key];ui_player.volume_db = -10;ui_player.pitch_scale = 1;ui_player.play()
