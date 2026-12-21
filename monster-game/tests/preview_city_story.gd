extends SceneTree

const Book = preload("res://scripts/story_campaign.gd")
const Course = preload("res://scripts/city_story_course.gd")
const DT := 1.0 / 60.0
const TOUCH := Vector2(710, 370)
const FINGER := 4
const KINDS := ["bomb", "crate", "spikes", "gap"]
const SHOTS := [
	[Vector2(12, 63)],
	[Vector2(25, 95)],
	[Vector2(22, 71), Vector2(90, 114)],
	[Vector2(65,95), Vector2(186,234), Vector2(307,384), Vector2(631,702),Vector2(900,1800)],
]

var piloto_torre=preload("res://tests/piloto_torre.gd").new()
var game
var movie := false
var fault_trial:=false
var miss_draw:=false
const Surprise:=preload("res://scripts/avenue_surprises.gd")
var avenue_preview := false
var difficulty := 1
var failed := false
var checks := 0
var hold_until := 0.0
var used: Dictionary = {}
var last_city_result: Dictionary = {}

func _initialize() -> void:
	call_deferred("start")

func check(ok: bool, message: String) -> bool:
	checks += 1
	if not ok:
		failed = true
		push_error("CITY_CHECK " + message)
	return ok

func wait_show(seconds: float) -> void:
	var count := roundi(seconds * 30.0) if movie else 2
	for i in count:
		await process_frame

func navigate_water(run,local_only:=false) -> void:
	var s = run.sewer
	if s.phase != "ride" or s.boats.is_empty(): return
	for e in s.objects:
		if fault_trial and e.kind in ["boia_vigia","marola_vigia","jacare","redemoinho"]:continue
		if miss_draw and e.get("surprise",false):continue
		if e.taken or (not e.get("surprise",false) and e.kind not in ["rubble","pipe","gate","collapse","rotor","barrel","jacare","redemoinho","galeria","boia_vigia","marola_vigia"]): continue
		var token := -500-int(e.encounter)
		var seconds: float = (e.x-s.boats[0].x)/s.scroll_speed(run)
		if e.kind=="marola_vigia":
			seconds=maxf(0.,s.CRASH_AT-e.age)+(s.boats.back().x-e.x)/s.REAR_SPEED
		if e.kind=="boia_vigia" and e.age>s.RING_AIR:seconds/=s.RING_SPEED
		if used.has(token) or seconds<0 or seconds>(.59 if e.kind in ["jacare","polvo"] else .52): continue
		used[token] = true
		if e.kind in ["pipe","gate","medusas"]:
			if local_only:s.request_duck(run)
			else:game.perform_action("sewer_duck")
		else:
			if local_only:s.request_jump(run)
			else:game.press_at(TOUCH,FINGER)
			hold_until = run.elapsed+(.49 if e.kind=="galeria" else .4 if e.kind in ["boia_vigia","jacare","polvo","piranhas"] else .27)
		break

func steer(run) -> void:
	if game.jump_held and float(run.elapsed) >= hold_until:
		game.release_touch(FINGER)
	if run.sewer.active:
		navigate_water(run)
		return
	var front: int = run.leader_index()
	if game.intro_left > 0.0 or front < 0 or game.jump_held:
		return
	var lead: Dictionary = run.members[front]
	var x := float(lead.x)
	if not HordeJump.grounded(run, lead):
		return
	var speed := float(run.speed)
	var hold := 0.0
	var nearest := INF
	var target := -1
	var rear := x
	for member in run.members:
		if not member.falling:
			rear = minf(rear, float(member.x))
	if run.pursuit.active:
		var part=run.pursuit.parts
		if part.active and not part.touched and part.eta>.04:
			if part.high==fault_trial and part.eta<=.515:
				game.press_at(TOUCH,FINGER)
				hold_until=run.elapsed+.66
			return
	for e in run.entities:
		if fault_trial and e.get("beat","") in ["vao","blecaute"]:continue
		if miss_draw and e.get("surprise",false):continue
		var id := int(e.id)
		if bool(e.taken) or used.has(id):
			continue
		var mode := str(e.get("city_cargo_mode", ""))
		var distance := float(e.x) - x
		if mode == "hound":
			distance = rear - float(e.x)
		elif mode == "clock":
			distance = maxf(9.0, absf(distance))
		if distance < 8 or distance >= nearest:
			continue
		var kind := str(e.kind)
		var cargo_phase := str(e.get("city_cargo_phase", ""))
		if cargo_phase == "blast" or mode == "under":
			continue
		var zone := 0.0
		var duration := 0.0
		if mode == "clock":
			if float(e.city_cargo_fuse_left) <= 0.41:
				zone = float(e.city_cargo_radius) + 80.0
				duration = 0.56
		elif mode == "hound":
			zone = maxf(0.0, float(e.vx) - speed) * 0.28 + 58.0
			duration = 0.72
		elif e.get("surprise",false):
			var tap:bool=e.beat=="revoada"
			zone=(speed-float(e.vx))*(.34 if tap else (.636 if e.beat=="cortejo" else .55))
			duration=.092 if tap else (.97 if e.beat=="cortejo" else .65)
		elif kind=="setpiece" and not e.get("platform",false) and e.beat!="multidao":
			zone = (speed-float(e.vx))*.55+6
			duration = .83
			if e.beat in ["trem","terremoto","engavetamento","enchente"]:
				zone=(speed-float(e.vx))*.64
				duration=1.10
		elif kind == "collapse" and e.has("beat"):
			zone=speed*.54
			duration=.93
		elif kind == "wreck":
			zone = speed*.48+16
			duration = .51
		elif kind == "gap":
			zone = speed * (0.57 if run.pursuit.active and run.active_count()>30 else 0.37) + 20.0
			duration = 0.87
			if e.get("bridge_gap",false):
				zone=speed*(.41 if e.beat=="salto" else .47)
				duration=1.25 if e.beat=="salto" else .81
			if e.get("beat","")=="vao":
				zone=speed*.38
				duration=1.12
		elif e.has("tel"):
			if e.tel=="alto":continue
			zone=speed*.45+24.
			duration=.60
			if e.tel=="duplo":
				zone=speed*.405
				duration=.084
			elif e.tel=="rajada":
				zone=speed*.59
				duration=.75
			elif e.tel in ["quadro","chamine"]:
				zone=speed*.56
				duration=.66
		elif kind in KINDS:
			zone = speed * 0.34 + 28.0
			duration = 0.34
			if not cargo_phase.is_empty():
				zone = (speed + maxf(0.0, -float(e.vx))) * 0.32 + float(e.width) * 0.35
				duration = 0.56 if cargo_phase == "bomb" else 0.47
		elif kind in [Course.RELAY,"fita"] and run.ground_y(float(e.x)) - float(e.y) > 120.0:
			zone = speed * 0.29 + 21.0
			duration = 0.32
		if duration > 0.0 and distance <= zone:
			nearest = distance
			target = id
			hold = duration
	for i in range(1, run.terrain.segments.size()):
		var high: Dictionary = run.terrain.segments[i]
		if float(high.height) <= float(run.terrain.segments[i - 1].height):
			continue
		var id := 10000 + i
		var distance := float(high.start) - float(run.world_px) - x
		if not used.has(id) and distance > 8 and distance < minf(nearest, (speed*.54+22. if run.sinal.ativo else speed*.42+25.)):
			target = id
			nearest = distance
			hold = 0.60
	if run.pursuit.active and run.pursuit.warning>0 and run.pursuit.warning <= .425 and target<0:
		game.press_at(TOUCH, FINGER)
		hold_until = run.elapsed+.46
		return
	if target >= 0:
		used[target] = true
		game.press_at(TOUCH, FINGER)
		hold_until = float(run.elapsed) + hold

func run_phase(phase: int) -> bool:
	var street: HordeRun = game.runner
	used.clear()
	hold_until = 0.0
	var avenue_start := 0.0
	if phase == 0 and not check_tower_schedule(street):
		return false
	if phase == 0 and not avenue_preview and not movie and not check_cargo(street):
		return false
	if avenue_preview:
		avenue_start = float(street.tunnels[1].entry) - 830.0
	print("CITY_PHASE_START ", phase + 1, " frame=", Engine.get_process_frames(),
		" horde=", street.members.size(), " stage=", street.story_course.stage)
	await wait_show(0.18)
	var shots_seen: Array[bool] = []
	var cinema = game.city_tunnel_scene
	var step_limit := maxi(39000 if phase==Course.FINAL else 9000, ceili(float(street.story_course.meters) * 30.0 / 250.0 / DT) + 1200)
	var cuts: Array[int] = []
	for i in step_limit:
		if game.screen == "avenue_scene":
			var clip: int = game.avenue_scene.clip
			if clip not in cuts:
				cuts.append(clip)
				var saved_position: float = street.world_px
				game._physics_process(DT)
				check(saved_position == street.world_px, "simulação congelada na cena da Avenida")
			if movie: await process_frame
			elif clip == game.AvenueScene.Clip.BADALADA:
				var filme = game.avenue_scene
				var inicio_px:float = street.world_px
				var equipe:Array = street.members.map(func(ator): return ator.id)
				var anterior:Dictionary = game.data.story.duplicate(true)
				check(phase == Course.FINAL and filme.get_script()==preload("res://scripts/badalada_abertura.gd"),"abertura da quarta fase")
				check(game.sound.track=="dois_curtos" and game.sound.music.stream.get_length() >= filme.TOTAL,"som da subestação")
				if "--ver-badalada" in OS.get_cmdline_user_args():
					filme.relogio_audio=false
					filme.advance(filme.TOTAL-filme.t-.027)
					game._process(.01)
					check(game.screen=="avenue_scene","não soltar a corrida antes da última cartela")
					game._process(.025)
				else:
					game.perform_action("avenue_skip")
					game._process(DT)
				check(game.avenue_scene==null and game.screen=="run","entregar o controle à fase quatro")
				check(inicio_px==street.world_px and equipe==street.members.map(func(ator):return ator.id),"preservar horda e posição")
				check(game.data.story==anterior and not game.jump_held,"não consumir energia nem pular ao sair")
				print("BADALADA_OK final_natural=", "--ver-badalada" in OS.get_cmdline_user_args(), " horda=",equipe.size())
			elif clip == game.AvenueScene.Clip.ESTACAO and "--ver-estacao" in OS.get_cmdline_user_args():
				# Final natural. A variante --vigia cobre PULAR, com o resultado já contabilizado.
				var cena = game.avenue_scene
				var report: Dictionary = game.story.outcome.duplicate(true)
				var perfil: Dictionary = game.data.story.duplicate(true)
				check(cena.get_script()==preload("res://scripts/estacao_final.gd"),"epílogo da estação na vitória")
				check(game.sound.track=="chamado" and game.sound.music.stream.get_length() >= cena.DURACAO+1.1,"trilha até o fim da cena")
				cena.relogio_audio=false
				var fim:=0.
				for fala in cena.FALAS:
					check(fala[0]>=fim and fala[1]>fala[0] and fala[1]<=cena.DURACAO,"intervalo da legenda "+fala[3])
					fim=fala[1]
				var cedo:=false
				var instant:float=street.world_px
				while cena.t<cena.DURACAO-DT*2.0:
					if cena.advance(DT):
						cedo=true
						break
				check(not cedo and game.screen=="avenue_scene","o epílogo fica em cena até a última legenda")
				for passo in 3:
					if game.screen=="avenue_scene": game._process(DT)
				check(game.screen=="story_result" and game.avenue_scene==null,"volta ao resultado depois do epílogo")
				check(game.story.outcome==report and game.data.story==perfil and street.world_px==instant,"resultado e perfil preservados durante o epílogo")
				print("ESTACAO_FIM_OK duração=",cena.DURACAO," falas=",cena.FALAS.size()," cena=",game.screen)
			else:
				game.perform_action("avenue_skip")
				game._process(DT)
			continue
		if game.screen == cinema.SCREEN:
			if not shots_seen.has(cinema.revealing):
				shots_seen.append(cinema.revealing)
				var mark := float(street.world_px)
				var members := street.active_count()
				var cast_ids: Array = cinema.cast.map(func(figure: Dictionary) -> int: return int(figure.id))
				cast_ids.sort()
				var live_ids: Array = []
				for member in street.members:
					if not member.falling and not member.get("agourinho_hidden", false):
						live_ids.append(int(member.id))
				live_ids.sort()
				game._physics_process(DT)
				check(street.world_px == mark and street.active_count() == members and cast_ids == live_ids,
					"a cena usa os membros da corrida e congela a simulação")
				var crossed := Course.tunnels_crossed(street)
				check(street.entered_tunnels == Course.TOWER_EXIT and crossed == (3 if cinema.revealing else 2),
					"grade na entrada e Torre só depois da saída do terceiro túnel")
			if movie:
				await process_frame
			else:
				game._process(DT)
			continue
		if game.screen != "run":
			break
		if game.torre.ligada:piloto_torre.jogar(game)
		else:steer(street)
		var visible := false
		if avenue_preview:
			visible = street.world_px >= avenue_start
		elif movie:
			var distance := float(street.world_px) / 30.0
			for clip in SHOTS[phase]:
				if distance >= clip.x and distance < clip.y:
					visible = true
					break
		if visible:
			await process_frame
		else:
			game._physics_process(DT)
			game._process(DT)
	game.release_touch(FINGER)
	var ok: bool = game.screen == "story_result" and bool(game.story.outcome.won)
	if phase==Course.FINAL and ok:
		check(game.torre.trancas==3 and game.story.outcome.get("resgate",false),"resgate concluído antes de vencer")
	if phase == Course.ROOFS and ok:
		check(street.active_count()>=5 and street.city_signals.size()>=3, "horda e antenas na subestação")
		check(street.sinal.passagens==2 and street.sinal.ataques==13, "duas galerias e treze ataques do Vulto")
	if phase == Course.AVENUE:
		var p = street.pursuit
		check(cuts == [0,1,2], "apito, bloqueio e estação na ordem correta")
		print("DESAFIOS ",p.extra.choice," ",p.extra.visited," medals=",p.extra.score(street)," wet=",p.extra.wet_hits," seq=",street.sewer.history)
		print("AVENIDA sec=",street.elapsed," world=",street.world_px," losses=",street.loss_causes,
			" perfect=",p.perfect," boosts=",p.boosts," blocks=",p.blocked," caught=",p.captured,
			" escapes=",p.dodges," sewer=",street.sewer.completed," hits=",street.sewer.hits)
		check(p.active and p.sewer_landed and street.sewer.completed == 1, "uma descida e uma saída no esgoto")
		check(p.section == 2 and street.completed_tunnels == Course.TOWER_EXIT, "túnel final da expressa")
		for j in street.tunnels.size():
			var ref := Course.ARRIVAL_TUNNEL+1+j
			var before := 0.0 if j==0 else float(street.tunnels[j-1].entry+street.tunnels[j-1].length)
			check(is_equal_approx(street.tunnels[j].entry-before,HordeRun.tunnel_spacing(ref)) and
				is_equal_approx(street.tunnels[j].length,HordeRun.tunnel_length(ref)), "mesmas distâncias da torre")
		check(p.boosts>0 and p.blocked>=2, "salto perfeito e veículos virados")
		check(p.attempts==6 and p.dodges==6 and p.captured==0, "três investidas evitadas em cada rua")
		check(p.phase=="hidden" and p.warning<0 and not p.parts.active, "nenhum ataque no túnel final")
		check_parts(p)
		check_draw(p)
		check(p.extra.pit.loss_count==0 and p.parts.hit_count==0,"vão e peças evitados")
		var steps:Array=street.sewer.history.map(func(v):return v.kind)
		for kind in ["boia_vigia","marola_vigia","jacare","redemoinho","galeria"]:
			check(steps.count(kind)==1,"encontro aquático único "+kind)
		check(p.extra.cues.filter(func(c):return c.has("car_type")).size()==6,"cinco carros e um ônibus no congestionamento")
		check(street.sewer.compact_fleet and street.sewer.slot_offset(street.sewer.layout_rows)<=56.,
			"a formação da Avenida permanece compacta na água")
		if not movie: check_avenue_group(street)
	if phase == 0 and ok:
		check(shots_seen == [false, true], "a cena mostra a entrada e a revelação uma vez por travessia")
		check(Course.tunnels_crossed(street) == Course.TOWER_TUNNELS and street.active_count() >= 5,
			"a fase termina no terceiro túnel com cinco membros ou mais")
		check(game.scenery.CityStreets.location(street) == "ACESSO AOS TELHADOS",
			"o terceiro túnel desemboca no acesso aos telhados")
		var avenue = game.scenery.city_avenue
		check(avenue.lights.played == avenue.Lights.POWER_MARKS.size(),
			"as duas ocorrências de luz da Avenida tocaram uma vez")
	print("CITY_PHASE_END ", phase + 1, " frame=", Engine.get_process_frames(), " ok=", ok,
		" meters=", street.distance(), " coins=", street.coins, " cars=", street.cars,
		" signals=", street.city_signals.keys(), " survivors=", street.active_count(), " losses=", street.loss_causes,
		" jumps=", used.keys())
	return ok

func check_tower_schedule(street: HordeRun) -> bool:
	if not check(street.tunnels.size() == 3 and street.completed_tunnels == Course.ARRIVAL_TUNNEL,
			"a chegada começa após o Túnel 6 e tem três túneis"):
		return false
	var previous_exit := 0.0
	var spans: Array[float] = []
	for i in street.tunnels.size():
		var tunnel := street.tunnels[i]
		var number := Course.ARRIVAL_TUNNEL + i + 1
		var pace := HordeDirector.stage_speed(number - 1)
		var projected := HordeTuning.tunnel_interval(pace)
		var spacing := float(tunnel.entry) - previous_exit
		if not check(int(tunnel.number) == number and is_equal_approx(spacing, projected)
				and is_equal_approx(float(tunnel.length), clampf(pace * 5.5, 2100.0, 4200.0)),
				"o Túnel %d segue a cadência original" % number):
			return false
		spans.append(spacing / 30.0)
		previous_exit = float(tunnel.entry) + float(tunnel.length)
	print("CITY_TOWER_ROUTE intervalos_m=", spans, " total_m=", previous_exit / 30.0)
	return check(game.scenery.city_avenue.load_art(game.scenery.cemetery_art), "a Avenida tem todos os sprites")

func check_cargo(street: HordeRun) -> bool:
	var test := HordeRun.new()
	test.start(street.levels, street.run_seed, 0, [MonsterCatalog.CITY_AREA], [0, 1],
		[], {}, MonsterCatalog.CITY_AREA, street.story_course)
	var cargo = test.city_cargo
	var truck = game.city_chase.truck
	if not check(street.city_cargo.shots.size() == 9 and cargo.prepare(test, truck.release_hand) and cargo.shots.size() == 9
			and cargo.midnight.size() == 3, "a rota prepara seis arremessos comuns e três do Vigia da Meia-Noite"):
		return false
	check(truck.throw_frames.size() == 32 and int(truck.throw_frames[truck.throw_release].rect[3]) > 475,
		"o arremesso usa o quadro original em resolução maior")
	check(truck.midnight_art.ready() and truck.midnight_art.stride_start == 10
		and truck.midnight_art.stride_loop == 19 and truck.midnight_art.bite_frames == 4,
		"o Cão de Corda carrega 33 quadros para a saída, corrida e mordida")
	var heights := {}
	for shot in cargo.shots:
		if shot.profile.get("midnight", false):
			break
		var crate: Dictionary = shot.entity
		var release := float(shot.release)
		var item := str(shot.profile.item)
		var mode := str(shot.profile.mode)
		var phase := "bomb" if mode == "fuse" else "crate"
		check(crate.city_cargo_phase == "waiting" and not HordeCourse.hazard_rect(test, crate).has_area(),
			"a carga %s fica na caçamba até a soltura" % item)
		test.world_px = release
		cargo.advance(test, 0.0, 1.0)
		var origin := Vector2(crate.x, crate.y)
		var foot := Vector2(HordeRun.ANCHOR + cargo.TRUCK_LEAD, test.ground_y(HordeRun.ANCHOR + cargo.TRUCK_LEAD))
		var hand: Vector2 = truck.release_hand(float(shot.profile.size))
		check(origin.is_equal_approx(foot + hand) and crate.city_cargo_phase == phase and float(shot.profile.size) >= 72.0,
			"a carga maior de %s parte da mão aberta do Vigia" % item)
		var member := {"x": origin.x, "y": origin.y + 45.0}
		var touches := HordeBalance.hazard_hits(crate, member)
		member.y = origin.y + 180.0
		check(touches and not HordeBalance.hazard_hits(crate, member), "a colisão acompanha a altura de %s" % item)
		var peak := origin.y
		var cues: Array[String] = []
		var item_active := false
		var ground_hit := false
		var rear_hit := false
		var jump_hit := false
		var blast_checked := false
		var pace := Course.ARRIVAL_TUNNEL
		for passage in test.tunnels:
			if release >= float(passage.entry) + float(passage.length):
				pace = int(passage.number)
		var step := HordeDirector.stage_speed(pace) * DT
		for tick in 230:
			test.world_px += step
			cargo.advance(test, DT, step)
			peak = minf(peak, float(crate.y))
			if not crate.taken and crate.city_cargo_phase == phase:
				var floor_y := test.ground_y(HordeRun.ANCHOR)
				ground_hit = ground_hit or HordeBalance.hazard_hits(crate, {"x": HordeRun.ANCHOR, "y": floor_y})
				rear_hit = rear_hit or HordeBalance.hazard_hits(crate, {"x": 58.0, "y": test.ground_y(58.0)})
				jump_hit = jump_hit or HordeBalance.hazard_hits(crate, {"x": HordeRun.ANCHOR, "y": floor_y - 155.0})
			if crate.city_cargo_phase == "blast" and not crate.taken and not blast_checked:
				var blast := Vector2(crate.x, crate.y)
				var radius := float(shot.profile.radius)
				blast_checked = (HordeBalance.hazard_hits(crate, {"x": blast.x, "y": blast.y + 35.0})
					and not HordeBalance.hazard_hits(crate, {"x": blast.x + radius + 22.0, "y": blast.y + 35.0})
					and not HordeBalance.hazard_hits(crate, {"x": blast.x, "y": blast.y - 90.0}))
			for e in test.drain_events():
				if e.get("item", "") == item:
					cues.append(str(e.type))
			for body in cargo.bodies:
				if body.entity.city_cargo_phase == "content" and body.profile.item == item and body.entity.city_cargo_box.has_area():
					item_active = true
			if cargo.bodies.is_empty():
				break
		heights[item] = origin.y - peak
		if mode == "fuse":
			check(cues == ["city_cargo_launch", "city_cargo_bomb_land", "city_cargo_explode"] and blast_checked,
				"a bomba quica, explode uma vez e tem um raio de impacto limitado")
		else:
			check(cues.slice(0, 3) == ["city_cargo_launch", "city_cargo_bounce", "city_cargo_break"],
				"a caixa de %s quica e só depois se parte" % item)
			check(item_active or mode == "under", "o conteúdo de %s ainda vira obstáculo" % item)
			if mode == "under":
				check(not ground_hit and not rear_hit and jump_hit, "a caixa alta passa também sobre a retaguarda no chão")
			else:
				check(ground_hit and not jump_hit, "a caixa de %s exige um pulo" % item)
		check(cargo.bodies.is_empty(), "a carga %s sai da rota após o encontro" % item)
	print("CITY_CARGO_HEIGHTS ", heights)
	return check(float(heights.spring) > maxf(float(heights.duck), float(heights.alarm)) + 60.0,
		"a altura da caixa aérea fica bem acima das cargas que vão ao chão") and check_midnight(test)

func check_midnight(test: HordeRun) -> bool:
	var cargo = test.city_cargo
	var stage := Course.ARRIVAL_TUNNEL + 2
	var step := HordeDirector.stage_speed(stage) * DT
	var order := ["heavy", "clock", "cage"]
	var first_release := float(cargo.midnight[0].release)
	var last_release := float(cargo.midnight[-1].release)
	check(first_release > float(test.tunnels[1].entry) + float(test.tunnels[1].length)
		and last_release < float(test.tunnels[2].entry), "o Vigia especial chega entre o segundo e o terceiro túnel")
	for index in order.size():
		var shot: Dictionary = cargo.midnight[index]
		var item := str(shot.profile.item)
		var release := float(shot.release)
		test.world_px = release - cargo.MIDNIGHT_CUE + 1.0
		cargo.advance(test, 0.0, 1.0)
		var warning: Array = test.drain_events()
		var view: Dictionary = cargo.visible_throw(test.world_px)
		check(item == order[index] and warning.size() == 1 and warning[0].type == "city_midnight_bell"
			and view.midnight and not view.released, "cada ataque da Meia-Noite ganha uma badalada durante a preparação")
		check(float(view.arrival) == first_release - test.world_px
			and float(view.departure) == last_release + cargo.MIDNIGHT_HOLD - test.world_px,
			"a mesma caminhonete fica na rua durante os três ataques")
		test.world_px = release
		cargo.advance(test, 0.0, 1.0)
		var entity: Dictionary = shot.entity
		var cues: Array[String] = []
		var countdown: Array[int] = []
		var heavy_hit := false
		var heavy_slid := false
		var rebounds: Array[float] = []
		var clock_safe_before_blast := true
		var clock_hits := false
		var closed_pass := true
		var hatch_seen := false
		var hound_warned := false
		var hound_danger := false
		var bite_verified := false
		var hound: Dictionary = {}
		for tick in 360:
			for e in test.drain_events():
				cues.append(str(e.type))
				if e.type == "city_hound_release":
					hound_warned = true
			var floor_y := test.ground_y(HordeRun.ANCHOR)
			var front := {"x": HordeRun.ANCHOR, "y": floor_y}
			var rear := {"x": 56.0, "y": test.ground_y(56.0)}
			match item:
				"heavy":
					heavy_hit = heavy_hit or (not entity.taken and HordeBalance.hazard_hits(entity, front))
					for body in cargo.bodies:
						if body.entity != entity:
							continue
						var count := int(body.impacts)
						if count > rebounds.size() and body.velocity.y < 0.0:
							rebounds.append(-float(body.velocity.y))
						heavy_slid = heavy_slid or (body.grounded and float(body.velocity.x) < -1.0)
				"clock":
					if entity.city_cargo_phase == "bomb":
						var count := int(entity.city_cargo_count)
						if countdown.is_empty() or countdown.back() != count:
							countdown.append(count)
						clock_safe_before_blast = clock_safe_before_blast and not entity.city_cargo_box.has_area()
					else:
						clock_hits = clock_hits or (HordeBalance.hazard_hits(entity, front)
							and not HordeBalance.hazard_hits(entity, {"x": HordeRun.ANCHOR, "y": floor_y - 160.0}))
				"cage":
					if entity.city_cargo_phase == "crate":
						closed_pass = closed_pass and not HordeBalance.hazard_hits(entity, front) and not HordeBalance.hazard_hits(entity, rear)
					elif entity.city_cargo_phase == "hatch":
						hatch_seen = hatch_seen or (float(entity.x) < float(rear.x) and not entity.city_cargo_box.has_area())
					for body in cargo.bodies:
						var payload: Dictionary = body.entity
						if payload.city_cargo_phase != "hound":
							continue
						hound = payload
						var caught := HordeBalance.hazard_hits(payload, front) or HordeBalance.hazard_hits(payload, rear)
						var airborne := {"x": float(payload.x), "y": floor_y - 150.0}
						hound_danger = hound_danger or (hound_warned and caught and not HordeBalance.hazard_hits(payload, airborne))
						if caught and not bite_verified and not test.members.is_empty():
							var before := test.members.size()
							cargo.collide(test, payload, 0, false)
							bite_verified = test.members.size() == before - 1 and not payload.taken and payload.city_hound_hits.size() == 1
			if cargo.bodies.is_empty():
				break
			test.world_px += step
			cargo.advance(test, DT, step)
		match item:
			"heavy":
				check(heavy_hit and float(shot.profile.size) < 90.0 and heavy_slid
					and rebounds.size() == 2 and rebounds[1] < rebounds[0] and entity.taken
					and float(entity.x) + float(entity.width) * 0.5 < float(test.view_left),
					"o caixote quica cada vez mais baixo e termina de deslizar fora da tela")
			"clock":
				check(clock_safe_before_blast and countdown == [3, 2, 1] and clock_hits
					and cues.count("city_cargo_explode") == 1, "a bomba-relógio dá 3, 2, 1 e o pulo evita a explosão")
			"cage":
				check(closed_pass and hatch_seen and hound_warned and hound_danger and cues.count("city_midnight_hatch") == 1,
					"a jaula abre atrás da horda e o Cão de Corda pode ser saltado")
				check(bite_verified and cues.count("city_hound_bite") == 1,
					"a mordida elimina um membro atingido sem interromper a corrida do cão")
				check(not hound.is_empty() and hound.taken and float(hound.x) - cargo.HOUND_SIZE.x * 0.5 > float(test.view_right)
					and cues.count("city_midnight_line") == 1, "o cão corre até desaparecer pela borda direita")
		check(cargo.bodies.is_empty(), "o ataque da Meia-Noite termina antes de outro entrar")
	return not failed

func check_tunnel_art() -> void:
	var scene = game.city_tunnel_scene
	var truck = game.city_chase.truck
	var art = scene.Visuals
	check(scene.guard.get_size() == Vector2(1254, 1254) and scene.grille.get_height() >= 1200,
		"o atlas do controle corresponde às coordenadas da mão e a grade usa a arte completa")
	check(art.pose_at(-1.0) == 1 and art.pose_at(0) == 2 and art.pose_at(1) == 3,
		"o Vigia olha o controle, aperta o botão e reage à fuga")
	var bay: Rect2 = truck.CLOCK_BAY
	var clock_size: Vector2 = bay.size * truck.chassis.get_size()
	check(truck.RAIL.encloses(bay) and is_equal_approx(clock_size.x, clock_size.y)
		and bay.position.x > 220.0 / 736.0 and bay.end.x < 291.0 / 736.0,
		"o relógio é redondo e fica entre os ferros da caçamba")
	check(scene.CONTACT < scene.MOTOR and art.gate_edge(scene.CONTACT, scene.MOTOR, scene.GATE_DOWN) < art.ARCH[0].y,
		"a grade só desce depois do comando")
	var clear: float = scene.WIDE + (scene.LAST_STEP + scene.PACK_WIDTH + 44.0 - scene.PACK_START) / scene.PACK_SPEED
	check(art.gate_edge(clear, scene.MOTOR, scene.GATE_DOWN) < 579.0 - 63.0,
		"a última fileira de uma horda cheia passa por baixo da grade")
	check(is_equal_approx(art.gate_edge(scene.GATE_DOWN, scene.MOTOR, scene.GATE_DOWN), art.GATE_FLOOR)
		and is_equal_approx(art.gate_edge(scene.ENTRANCE_TIME, scene.MOTOR, scene.GATE_DOWN), art.GATE_FLOOR),
		"a grade toca a soleira e termina fechada depois do rebote")
	check(scene.lia != null and scene.radio != null and scene.ENTRANCE_LINES[2][3] == scene.REVEAL_LINES[-1][3],
		"o rádio quebrado repete a mesma fala recebida na caçamba")
	var sounds_ok := true
	for key in scene.PARTS:
		var audio: AudioStream = game.sound.clips.get("torre_" + str(key))
		sounds_ok = sounds_ok and audio != null and audio.get_length() > 0.2
	check(sounds_ok, "as cinco pistas de som da torre podem ser decodificadas")
	var legible := true
	for line in scene.ENTRANCE_LINES + scene.REVEAL_LINES:
		var width: float = scene.CAPTION.get_string_size(line[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		legible = legible and width < 1160.0 and float(line[1]) - float(line[0]) >= 1.55
	check(legible, "legendas cabem na área segura e permanecem tempo suficiente")
	var original: float = scene.elapsed
	var was_revealing: bool = scene.revealing
	scene.revealing = false
	var clear_dial := true
	for at in [2.82, scene.ANSWER, scene.CONTACT]:
		scene.elapsed = at
		var chassis: Rect2 = truck.chassis_rect()
		var mount: Vector2 = scene.truck_foot() + chassis.position + bay.end * chassis.size
		for width in [1280, 1600]:
			var camera: Transform2D = scene.camera(Rect2((1280 - width) / 2, 0, width, 720))
			clear_dial = clear_dial and (camera * mount).y < 603.0
	check(clear_dial, "a legenda não cobre o mostrador no enquadramento do botão")
	scene.elapsed = original
	scene.revealing = was_revealing

func check_tower_finish() -> void:
	var five: Array[int] = [1, 0, 0, 0, 0]
	game.story.start_chapter(game, Book.CITY_CHAPTER, five, 0)
	var street: HordeRun = game.runner
	var passage := street.tunnels[-1]
	var exit := float(passage.entry) + float(passage.length)
	street.world_px = exit - 1.0
	street.update_tunnels(true)
	game.story.observe(game)
	check(not street.dead and not game.story.reached_goal and street.active_count() == 5,
		"entrar no terceiro túnel ainda não conclui a fase")
	street.members.pop_back()
	street.cached_active = -1
	street.world_px = exit
	street.update_tunnels(true)
	game.story.observe(game)
	check(street.dead and not game.story.reached_goal and street.active_count() == 4,
		"a saída exige pelo menos cinco na horda")
	game.consume_run_events()
	check(game.screen == "story_result" and not game.story.outcome.won, "a tentativa abaixo da meta termina em falha")
	game.story.start_chapter(game, Book.CITY_CHAPTER, five, 0)
	street = game.runner
	street.world_px = float(passage.entry)
	street.update_tunnels()
	game.consume_run_events()
	check(game.screen == game.city_tunnel_scene.SCREEN and not game.city_tunnel_scene.revealing,
		"o evento normal do túnel dispara a tentativa do Vigia")
	game.perform_action("city_tunnel_skip")
	game._process(DT)
	check(game.screen == "run" and street.active_count() == 5 and street.world_px == float(passage.entry),
		"pular a cena da grade devolve o controle dentro do túnel")
	street.world_px = exit
	street.update_tunnels()
	game.story.observe(game)
	game.consume_run_events()
	check(game.screen == game.city_tunnel_scene.SCREEN and game.city_tunnel_scene.revealing,
		"o evento normal da vitória abre a revelação da Torre")
	game.perform_action("back")
	game._process(DT)
	check(game.screen == "story_result" and game.story.outcome.won and game.story.outcome.survivors.size() == 5,
		"pular a revelação dá o resultado com os cinco sobreviventes")

# Reproduz a montagem de 30 fps com os comandos normais do jogo.
# Mantém os passos físicos entre os cortes. O segundo ataque acerta de propósito.
func preview_guard() -> void:
	game.sound.set_enabled(movie)
	game.data.story.city_cleared = 1
	game.story.open(game, Book.CITY_CHAPTER)
	var initial:Array[int] = [0,1,0,1,0,1,0]
	game.story.start_chapter(game, Book.CITY_CHAPTER, initial, Course.AVENUE)
	game.set_process(false)
	game.set_physics_process(false)
	var run = game.runner
	var chase = run.pursuit
	# O teste de erro usa a sequência inversa do teste de esquiva.
	chase.parts.alternate=fault_trial
	chase.parts.second_route=fault_trial
	var clips := [Vector2(102.5,154.6)]
	var entry_frames:=0
	var max_slip:=0.
	var phases := ["hidden","warn","charge","brake","return"]
	var transition := 0
	var previous := "hidden"
	var captures := 0
	var invisible := true
	var safe_return := true
	for frame in 7000:
		if game.screen=="avenue_scene":
			game.perform_action("avenue_skip")
			game._process(DT)
			continue
		if game.screen!="run" or run.dead: break
		for i in 2:
			if game.screen!="run": break
			if miss_draw or fault_trial or chase.attempts!=2 or chase.warning<=0: steer(run)
			game._physics_process(DT)
			game._process(DT)
			if run.sewer.active and run.sewer.phase=="entry" and run.sewer.entry_drop()>1. and game.sewer_street_clip.visible:
				var shift:float=game.sewer_street_canvas.position.y+game.sewer_street_clip.position.y
				max_slip=maxf(max_slip,absf(shift+run.sewer.entry_drop()))
				entry_frames+=1
			if chase.phase!=previous:
				transition += 1
				check(chase.phase==phases[transition%5],"ordem das etapas da investida")
				previous = chase.phase
				if previous=="brake": captures = run.loss_causes.get("investida",0)
			if chase.phase in ["hidden","warn"] and chase.truck_x > -800: invisible=false
			if chase.phase=="return" and captures!=run.loss_causes.get("investida",0): safe_return=false
		if movie:
			for clip in clips:
				if run.elapsed>clip.x and run.elapsed<clip.y:
					game.queue_redraw()
					await process_frame
					break
		elif frame%300==0: await process_frame
	print("TESTE_AVENIDA ",chase.extra.choice," ",chase.extra.visited," medals=",chase.extra.score(run)," wet=",chase.extra.wet_hits," hits=",run.loss_causes," horde=",run.active_count())
	check_parts(chase)
	check_draw(chase)
	print("FILA ",chase.extra.pit.get("loss_count",-1)," RODAS ",chase.parts.wheel_hits," SEGREDO ",chase.extra.secret," ",run.sewer.history)
	print("AVENUE_ENTRY frames=",entry_frames," max_slip=",max_slip)
	check(entry_frames>10 and max_slip<.01,"a base do bloqueio acompanha a borda do chão na descida")
	check(transition==30 and invisible and safe_return,"seis ciclos completos com a volta livre")
	if miss_draw:
		check(chase.dodges==6 and chase.captured==0 and chase.parts.hit_count==0,"erros só nos sorteios")
		for k in chase.extra.mix.road:check(run.loss_causes.get(k,0)==1,"contato na rua "+k)
		for k in chase.extra.mix.water:check(run.loss_causes.get("sewer_"+k,0)==1,"contato na água "+k)
	elif fault_trial:
		check(chase.dodges==6 and chase.captured==0,"a roda pode atingir mesmo após evitar a arrancada")
		check(chase.parts.wheel_hits==2 and run.loss_causes.get("roda_vigia",0)==2,"as duas rodas acertam")
		check(chase.parts.hit_count==6 and run.loss_causes.get("peca_vigia",0)==4,"quatro outras peças acertam, uma perda por peça")
		check(run.loss_causes.get("blecaute",0)==1,"uma única perda por descarga")
		check(chase.extra.pit.shut and chase.extra.pit.loss_count==3 and run.loss_causes.get("fall",0)==3,"chapa de emergência após três quedas")
		for id in ["jacare","boia_vigia","redemoinho","marola_vigia"]:
			check(run.loss_causes.get("sewer_"+id,0)==1,"contato com "+id)
		check(chase.extra.score(run)&6==0,"rodas e água bloqueiam as respectivas medalhas")
	else:
		check(chase.dodges==5 and chase.captured==1 and run.loss_causes.get("investida",0)==1,"uma perda no único erro")
		check(chase.extra.pit.loss_count==0 and chase.parts.hit_count==0,"fila e peças sem dano")
		check(chase.extra.wet_hits==0 and chase.extra.secret,"galeria alta e quatro riscos aquáticos sem contato")
	check(game.screen=="story_result" and game.story.outcome.get("won",false),"rota completa da Avenida")
	print("VIGIA_REPLAY checks=",checks," failed=",failed," escapes=",chase.dodges," hits=",chase.captured)
	game.queue_free()
	await process_frame
	quit(2 if failed else 0)

func check_water_matrix() -> void:
	# As seis duplas ordenadas passam por três tamanhos e três dificuldades.
	# Rodar até a saída testa a posição do novo piloto, o último salto e a rota secreta.
	var cases:=0
	for count in [5,17,37]:
		for diff in 3:
			for pair_index in 6:
				var course:=Course.load_course(Course.AVENUE,diff)
				course.avenue_draw=1+pair_index*6
				var run:=HordeRun.new()
				run.start({"horde":count-1},course.seed,0,[MonsterCatalog.CITY_AREA],[0,1],[],{},MonsterCatalog.CITY_AREA,course)
				run.view_left=0.
				run.view_right=1280.
				run.world_px=run.pursuit.first_drop
				run.entered_tunnels=7
				run.completed_tunnels=7
				run.speed=530.
				var id:="horda %d, dificuldade %d, dupla %d" % [count,diff,pair_index]
				cases+=1
				if not check(run.pursuit.start_sewer(run),"entrada "+id):continue
				var s=run.sewer
				var mix=run.pursuit.extra.mix
				hold_until=-1.
				used.clear()
				for frame in 2400:
					if s.phase=="exit" or run.dead:break
					navigate_water(run,true)
					run.elapsed+=DT
					s.advance(run,DT,run.elapsed<hold_until)
					run.events.clear()
				check(s.phase=="exit" and run.losses==0 and s.hits==0,"esquivas "+id+" "+str(run.loss_causes))
				check(mix.completed==mix.water and mix.losses==0,"ordem "+id)
				check(run.pursuit.extra.secret and s.history.any(func(e):return e.kind=="collapse"),"galeria e último obstáculo "+id)
	print("MATRIZ_ESGOTO casos=",cases," checks=",checks," failed=",failed)

func start() -> void:
	var args := OS.get_cmdline_user_args()
	if "--matriz-esgoto" in args:
		check_water_matrix()
		quit(2 if failed else 0)
		return
	movie = "--movie" in args
	avenue_preview = movie and "--avenue" in args
	var chase_preview := movie and "--chase" in args
	if "--easy" in args: difficulty = 0
	if "--hard" in args: difficulty = 2
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	for frame in 180:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("start_run"):
			game = current_scene
			break
	if not is_instance_valid(game):
		quit(1)
		return
	# Entrada visual sem aplicar o perfil artificial da campanha automatizada.
	if "--cantora" in args:
		game.perform_action("lab_kind_npcs")
		for i in 5: game.perform_action("sprite_subject")
		return
	seed(38523)
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	game.data = MonsterCatalog.defaults()
	game.data.areas = [0, MonsterCatalog.CITY_AREA]
	game.data.owned = [0, 1]
	game.data.cemetery_mission = game.CemeteryMission.Act.COMPLETE
	game.data.story.cleared = Book.CITY_CHAPTER
	game.data.story.energy = 6
	game.data.story.difficulty = difficulty
	game.data.wallet = 850
	for arg in args:
		if arg.begins_with("--evento="):game.story.preview_event=arg.trim_prefix("--evento=")
		if arg.begins_with("--sorteio="):game.story.preview_draw=int(arg.trim_prefix("--sorteio="))
		if arg=="--errar-sorteio":miss_draw=true
	if "--vigia" in args or "--erros-avenida" in args:
		fault_trial="--erros-avenida" in args
		if fault_trial:game.story.preview_event="blecaute"
		await preview_guard()
		return
	if not movie:
		game.sound.set_enabled(false)
	var legacy: Dictionary = Book.restore({"cleared": 2, "energy": 3})
	check(legacy.city_cleared == 4 and legacy.cleared == 2, "save antigo que já chegou à indústria")
	legacy = Book.restore({"cleared": 1, "city_cleared": 2, "city_horde": [0, 1, 9, "0"]})
	check(legacy.city_horde == [0, 1] and legacy.city_cleared == 2, "carregamento do ponto de controle")
	legacy = Book.restore({"cleared": 1, "city_chase_seen": true})
	check(bool(legacy.city_chase_seen) and int(legacy.city_chase_revision) == 1,
		"a abertura anterior destrava a versão com diálogo")
	if chase_preview:
		game.data.story.city_chase_seen = legacy.city_chase_seen
		game.data.story.city_chase_revision = legacy.city_chase_revision
	game.story.open(game, Book.CITY_CHAPTER)
	game.perform_action("story_city_3")
	check(game.story.city_selection == 0, "fases seguintes bloqueadas")
	if not avenue_preview and not chase_preview:
		await wait_show(2.60)
	if "--solo" in args:
		var formation: Array[int] = [1]
		game.story.start_chapter(game, Book.CITY_CHAPTER, formation)
	else:
		game.perform_action("story_start")
		check(game.screen == game.city_chase.SCREEN, "Jogar abre a cinemática na primeira visita")
		if avenue_preview:
			game.perform_action("city_chase_skip")
		else:
			await wait_show(2.25 if movie else 0.0)
			check(game.runner.world_px == 0.0 and int(game.read_save().story.city_chase_revision) < game.city_chase.REVISION,
				"a corrida aguarda a cinemática")
		for i in 1000:
			if game.screen != game.city_chase.SCREEN:
				break
			await process_frame
		check(game.screen == "run" and int(game.read_save().story.city_chase_revision) == game.city_chase.REVISION,
			"a cinemática entrega o controle e é marcada como vista")
	if chase_preview:
		for i in 300:
			if game.screen != "run" or game.runner.world_px >= 3390.0:
				break
			steer(game.runner)
			await process_frame
		print("CITY_CHASE_PREVIEW distance_m=", game.runner.world_px / 30.0, " frame=", Engine.get_process_frames())
		game.queue_free()
		await process_frame
		quit(2 if failed else 0)
		return
	if avenue_preview:
		var okay: bool = game.screen == "run" and await run_phase(0)
		if okay:
			await wait_show(2.5)
		game.queue_free()
		await process_frame
		quit(0 if okay and not failed else 2)
		return
	for phase in Course.STAGES.size():
		if not check(game.screen == ("avenue_scene" if phase in [Course.AVENUE,Course.FINAL] else "run") and game.story.city_attempt == phase, "entrada na fase %d" % (phase + 1)):
			break
		if not await run_phase(phase):
			check(false, "a fase %d deve ser vencível com o controle de pulo" % (phase + 1))
			break
		if not movie and phase == 0:
			check_tunnel_art()
		if phase == Course.AVENUE:
			check(game.city_tunnel_scene.street_signal_at >= 0.0, "o sinal de Lia volta na avenida")
		var saved: Dictionary = game.read_save()
		check(int(saved.story.city_cleared) == phase + 1 and int(saved.story.energy) == 5,
			"fase salva e energia cobrada só na entrada")
		if phase < Course.FINAL:
			check(int(saved.story.cleared) == 1 and Array(saved.story.city_horde) == Array(game.story.outcome.survivors),
				"checkpoint guarda a horda e mantém a indústria fechada")
			if not movie:
				game.data = saved
		else:
			last_city_result = game.story.outcome.duplicate()
			check(int(saved.story.cleared) == 2 and last_city_result.reward == Vector2i(1800, 5),
				"portão libera a Zona Industrial e paga a recompensa do capítulo")
		await wait_show(2.36 if phase == Course.FINAL else 1.30)
		if phase < Course.FINAL:
			game.perform_action("story_continue")
			var carried: Array = game.runner.members.map(func(member: Dictionary) -> int: return int(member.kind))
			check(carried == Array(saved.story.city_horde), "o checkpoint leva os sobreviventes à próxima fase")
	if not failed:
		game.perform_action("story_stop")
		game.perform_action("story_chapter_1")
		await wait_show(1.65)
		check(game.story.city_selection == 3 and int(game.data.story.city_cleared) == 4,
			"as quatro fases podem ser revisitadas")
		if not movie:
			var before: Dictionary = game.data.story.duplicate(true)
			game.perform_action("story_city_0")
			game.perform_action("story_start")
			if await run_phase(0):
				check(game.data.story == before and game.story.outcome.reward == Vector2i.ZERO,
					"reprise sem repetir recompensa nem apagar o save")
				game.perform_action("story_stop")
				game.perform_action("story_chapter_1")
				game.perform_action("story_city_1")
				game.perform_action("story_start")
				check(game.screen == "avenue_scene", "reprise abre com o apito")
				game.perform_action("avenue_skip")
				game._process(DT)
				check(game.screen == "run" and game.avenue_scene == null, "pular libera o controle")
				var starting: Array = game.runner.members.map(func(member: Dictionary) -> int: return int(member.kind))
				game.runner.finish()
				game.consume_run_events()
				game.perform_action("story_continue")
				check(game.screen == "avenue_scene", "tentar de novo retorna à abertura")
				game.perform_action("back")
				game._process(DT)
				check(game.screen=="run" and game.avenue_scene==null, "voltar durante a cena pula só a cena")
				var retried: Array = game.runner.members.map(func(member: Dictionary) -> int: return int(member.kind))
				check(game.story.city_attempt == 1 and retried == starting and game.data.story == before,
					"falha e reprise retomam a mesma fase com a horda e energia de entrada")
			check_tower_finish()
	print("CITY_STORY_OK checks=", checks, " failed=", failed, " difficulty=", difficulty)
	game.queue_free()
	for i in 4:
		await process_frame
	quit(2 if failed else 0)

func check_draw(p) -> void:
	var mix=p.extra.mix
	print("SORTEIO ",mix.number," ",mix.completed," perdas=",mix.losses)
	check(mix.completed==[mix.road[0],mix.water[0],mix.water[1],mix.road[1]],"ambas as retas e o canal na ordem prevista")
	check(mix.losses==(4 if miss_draw else 0),"uma perda por erro do sorteio")
	if game.story.preview_draw>0:check(mix.number==game.story.preview_draw,"sorteio reproduzível")
	var table:={}
	var plan:=Surprise.new()
	for n in range(1,Surprise.COUNT+1):
		plan.deal(n)
		var seq:=plan.encounters()
		if plan.road[0]!=plan.road[1] and plan.water[0]!=plan.water[1] and seq.count("galeria")==1 and seq.count("medusas")<=1:
			table[str(plan.road)+str(plan.water)]=true
	check(table.size()==36,"36 combinações distintas e sem repetição de encontros")

func check_parts(p) -> void:
	var bits=p.parts
	print("PECAS ",bits.history," danos=",bits.hit_count)
	check(bits.history.size()==6,"seis peças na perseguição")
	for i in bits.history.size():
		var lost:Dictionary=bits.history[i]
		check(lost.part==bits.ITEMS[i] and bits.gone(lost.part),"cada peça permanece ausente após soltar")
		check(lost.stage==(0 if i<3 else 2),"danos acumulados nos dois trechos")
		if i>0:check(lost.time-bits.history[i-1].time>8.,"tempo de recuperação após a peça")
	var paths:Array=bits.history.map(func(event):return event.flight)
	check(paths.has(bits.PathKind.DROP) and paths.has(bits.PathKind.LIFT),"duas fintas de alturas opostas")

func check_avenue_group(street:HordeRun) -> void:
	const Road=preload("res://scripts/avenue_street.gd")
	var near:=Road.project(100.,Road.NEAR)-Road.project(0.,Road.NEAR)
	var far:=Road.project(100.,Road.HORIZON)-Road.project(0.,Road.HORIZON)
	check(near.is_equal_approx(Vector2(100.,0.)) and far.is_equal_approx(Vector2(57.,0.)),
		"a perspectiva liga os pés dos corredores à calçada do outro lado")
	const Roof=preload("res://scripts/avenue_rooftops.gd")
	const Facade=preload("res://scripts/avenue_art.gd")
	var anchor:=Vector2(-50,206)
	var cable:=Vector2(660,0)
	var joint:=Facade.cable_point(anchor,anchor+cable,26.,Roof.KNOT)
	var scroll:=Vector2(467.25,0.)
	check(is_equal_approx(Roof.KNOT*24.,roundf(Roof.KNOT*24.)) and joint.y>anchor.y and
		(joint-scroll).is_equal_approx(Facade.cable_point(anchor-scroll,anchor+cable-scroll,26.,Roof.KNOT)),
		"a teia se prende a um vértice do mesmo fio durante a rolagem")
	for k in 4:
		check(Roof.BELLHOP[k].has_point(Roof.HANDS[k]) and Roof.SPIDER[k].has_point(Roof.TIE[k])
			and Roof.BURGLAR[k].has_point(Roof.HARNESS[k]),"os apoios da pose %d ficam no respectivo recorte"%k)
	check(Roof.KITTEN.all(func(pt):return Roof.PUG[2].has_point(pt)) and
		not Geometry2D.triangulate_polygon(PackedVector2Array(Roof.KITTEN)).is_empty(),
		"o recorte do gato em queda pertence à pose do resgate")
	var sheets:={"fios":[Roof.SPIDER,Roof.BURGLAR,Roof.BELLHOP],"voos":[Roof.BROOM,Roof.RUG,Roof.PARASOL],
		"resgate":[Roof.DISC,Roof.COW,Roof.PUG],"plateia":[Road.COUNT,Road.BOX,Road.POP],"arrepio":[Road.TV,Road.BOOK,Road.OWL],
		"contos":[Road.HARE,Road.RIDER,Road.HEIST],"asfalto":[]}
	const Night=preload("res://scripts/avenue_midnight.gd")
	sheets.merge(Night.SHEETS)
	check(Night.SHEETS.size()==6 and Night.MARKS.size()==18,"18 cenas na via expressa")
	for i in range(1,Night.MARKS.size()):
		check(Night.MARKS[i]>Night.MARKS[i-1],"encontro único na marca "+str(i))
	var block:=698.*1914./822.
	for rabbit in [true,false]:
		var at:=Road.HARE_TURN if rabbit else 6.*block-325.+Road.HEIST_TURN
		var world:=func(d:float):
			const PathCalc=preload("res://scripts/avenue_street.gd")
			return d+(PathCalc.hare_x(d) if rabbit else PathCalc.heist_x(d,block))
		check(world.call(at-52.)<world.call(at) and world.call(at+52.)<world.call(at)
			and absf(world.call(at+.1)-world.call(at-.1))<.001,"freada contínua e volta antes de sair de cena")
		check(world.call(at+700.)-(at+700.) < -420.,"saída completa pela esquerda")
	sheets["apoios"]=[Night.FIXTURES]
	var fast_w:=622.*1914./822.
	var slide:=73.5
	for place in Night.MOUNTS:
		var here:=Night.mount(place,1024.,fast_w)
		check((here-Vector2(slide,0)).is_equal_approx(Night.mount(place,1024.+slide,fast_w))
			and here.y>=440. and here.y<=Road.HORIZON,"o suporte %d acompanha o passeio"%place)
	for pins in [[Night.CALL,Night.PHONE_BASE],[Night.BIRD,Night.BIRD_FEET],[Night.WOLF,Night.WOLF_FEET],
			[Night.JACK,Night.BOX_FEET],[Night.CART,Night.AXLES]]:
		for frame_id in 4:
			check(pins[0][frame_id].has_point(pins[1][frame_id]),"ponto de apoio contido na pose do ator")
	const Singer = preload("res://scripts/civil_diva_sprite.gd")
	var singer := Singer.new()
	for look in ["prata", "onix"]:
		if not check(singer.prepare(look), "carrega o figurino " + look): continue
		var sheet_bounds := Rect2(Vector2.ZERO, singer.sheets[look].get_size())
		var seen := {}
		for action in 4:
			for tick in 72:
				var actor := Singer.preview(look, action, tick * DT)
				seen[Singer.sample(actor)] = true
		check(seen.size() == 20 and Singer.POSES[look].size() == 20, "20 poses acessíveis " + look)
		for f in 20:
			var src: Rect2 = Singer.POSES[look][f]
			check(seen.has(f) and sheet_bounds.encloses(src)
				and src.has_point(Vector2(Singer.WAIST[look][f], src.end.y - 3.0)), "apoio da pose %s %d" % [look, f])
	check(Singer.sample({"woman_clip":"startle", "woman_time":0.999}) == Singer.sample({"woman_clip":"run", "woman_time":0.0}),
		"a passada continua durante a troca de estado")
	var route := HordeRun.new()
	route.start({"horde":4},street.run_seed,0,[MonsterCatalog.CITY_AREA],[0,1],[],{},MonsterCatalog.CITY_AREA,street.story_course)
	for look in ["prata", "onix"]:
		if look == "onix":
			route.entities.clear()
			route.pursuit.sewer_started = true
			route.pursuit.landing(route)
			route.pursuit.landing(route)
		var singers: Array = route.entities.filter(func(npc): return npc.has("singer_look"))
		if not check(singers.size() == 1, "uma cantora por trecho " + look): continue
		var npc: Dictionary = singers[0]
		check(npc.singer_look == look and npc.kind == "civilian" and npc.variant == 1 and npc.has("woman_clip")
			and not npc.has("civil_key") and npc.y == route.FLOOR, "a cantora aparece como civil no piso " + look)
		if look == "prata":
			check(route.entities.any(func(p): return p.has("woman_clip") and not p.has("singer_look")), "civil original preservada")
		var number := route.active_count()
		route.begin_capture(npc, route.members[0])
		check(npc.state == "capture" and Singer.sample(npc) == 16, "início da captura " + look)
		for step in 40: route.update_civilians(DT)
		check(npc.taken and route.active_count() == number+1, "captura única e nova unidade na horda " + look)
	const Challenge = preload("res://scripts/avenue_gauntlet.gd")
	const Birds = preload("res://scripts/bird_catalog.gd")
	var profile:Dictionary = MonsterCatalog.defaults()
	var eye_count:=int(profile.eyes)
	check(Book.restore({"cleared":1}).avenue_medals==0,"perfil da versão anterior")
	check(Challenge.grant(profile,8)==8 and profile.eyes==eye_count+2,"prêmio da cantora")
	check(Challenge.grant(profile,63)==55 and profile.eyes==eye_count+17,"somente medalhas novas")
	check(Challenge.grant(profile,63)==0 and profile.ritual_pending.size()==2,"repetir não duplica prêmios")
	check(profile.ritual_pending[0].points+profile.ritual_pending[1].points==300,"essência dos seis desafios")
	check(Birds.tier("maquinista")==4 and not Birds.LEGENDARIES.has("maquinista"),"exclusiva da fase")
	check(Birds.copies(profile,"maquinista") >= 1 and Birds.equip(profile,"maquinista",0),"equipar a coruja")
	profile=game.validate_save(JSON.parse_string(JSON.stringify(profile)))
	check(profile.story.avenue_medals==63 and profile.ritual_pending.size()==2,"carregar conquistas")
	check(Birds.equipped_slots(profile)[0]=="maquinista" and Challenge.grant(profile,63)==0,"recarregar sem repetir")
	check(Birds.IDS.size()==Birds.PERSONALITIES.size() and Birds.IDS.size()==Birds.HINTS.size() and Birds.IDS.size()==Birds.NAMES.size(),"fichas das aves")
	route.bird.configure(profile)
	var purse:=int(route.coins)
	route.bird.on_perfect(route)
	check(route.coins==purse+3,"habilidade da Maquinista")
	check(route.pursuit.extra.singers==3,"dois figurinos capturados")
	for key in Challenge.EVENTS:
		var custom:Dictionary=street.story_course.duplicate(true)
		custom.avenue_event=key
		var trial:=HordeRun.new()
		trial.start({"horde":5},street.run_seed,0,[MonsterCatalog.CITY_AREA],[0,1],[],{},MonsterCatalog.CITY_AREA,custom)
		var samples:int=0
		for cue in trial.pursuit.extra.cues:
			if cue.beat in Challenge.EVENTS:samples+=1
		check(samples==1 and trial.pursuit.extra.choice==key,"apenas um evento "+key)
	var canal:=HordeRun.new()
	canal.start({"horde":5},street.run_seed,0,[MonsterCatalog.CITY_AREA],[0,1],[],{},MonsterCatalog.CITY_AREA,street.story_course)
	var water=canal.sewer
	if check(water.begin(canal,true),"início do percurso de teste"):
		water.phase="ride"
		water.objects.clear()
		var lead:Dictionary=water.boats.front()
		lead.x=water.LEAD
		lead.y=water.WATER-24.
		lead.held=0.
		water.add_object("galeria",lead.x,water.WATER)
		water._update_objects(canal,DT)
		check(not canal.pursuit.extra.secret and water.objects.any(func(e):return e.kind=="fugitive"),"alternativa pelo canal inferior")
		var edge:float=water.wave_edge()
		canal.hit_grace=0.
		water.add_object("jacare",lead.x,water.WATER)
		water._update_objects(canal,DT)
		check(canal.pursuit.extra.wet_hits>0 and water.wave_edge()>edge,"uma mordida aproxima a onda")
		canal.sewer.completed=1
		check((canal.pursuit.extra.score(canal)&4)==0,"contato bloqueia Rei das águas")
	var mine_slot:=Night.traffic_index(street,1472.,Night.MARKS[6])
	var mine_center:=(mine_slot*1472.+252.-400.)/Night.TRAFFIC
	check(mine_slot!=Night.car_index(street,1472.) and mine_center>Night.exit_of_eight(street)
		and mine_center<float(street.tunnels[2].entry),"a perseguição ocupa uma só vaga, separada do carro assombrado")
	for id in sheets:
		var img:=Image.new()
		if not check(img.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/avenida/"+id+".webp"))==OK,"imagem da rua "+id):continue
		if id=="contos":
			check(img.get_pixel(1246,628).a<.04 and img.get_pixel(1250,621).a<.04
				and img.get_pixel(290,209).a>.88,"vão transparente no cavalo, relógio do coelho preservado")
		var bounds:=Rect2(Vector2.ZERO,Vector2(img.get_size()))
		for poses in sheets[id]:
			check(poses.size()==4 and poses.all(func(rect):return bounds.encloses(rect)),"quatro quadros válidos em "+id)
	const Gallery=preload("res://scripts/avenue_sewer.gd")
	for id in ["bichos","galeria","jacare"]:
		var img:=Image.new()
		var bytes:=FileAccess.get_file_as_bytes("res://assets/art/avenida/"+id+".webp")
		if not check(img.load_webp_from_buffer(bytes)==OK,"atlas da galeria "+id):continue
		if id=="jacare":
			check(img.get_size()==Vector2i(1536,1024),"seis poses do jacaré na passarela")
			continue
		var bounds:=Rect2(Vector2.ZERO,Vector2(img.get_size()))
		var poses:=Gallery.FIGURES if id=="bichos" else Gallery.PROPS
		check(poses.size()==12 and poses.all(func(src):return bounds.encloses(src)),
			"todas as poses cabem no atlas "+id)
	for count in [5,17,24,32,96]:
		var test:=HordeRun.new()
		test.start({"horde":count-1},street.run_seed,0,[MonsterCatalog.CITY_AREA],[0,1],
			[],{},MonsterCatalog.CITY_AREA,street.story_course)
		var chase=test.pursuit
		if count==5:
			test.world_px=chase.end*.13
			test.shields=1
			for i in 190:
				test.elapsed+=DT
				chase.attack(test,DT)
			check(test.shields==0 and test.losses==0 and chase.crash_at<0,
				"um escudo absorve a investida sem ejetar ninguém")
			chase.cancel_attack()
			test.hit_grace=0.
			test.world_px=chase.end*.49
			var last:Dictionary=test.members[chase.tail_index(test)].duplicate()
			for i in 190:
				test.elapsed+=DT
				chase.attack(test,DT)
			check(chase.captured==1 and test.losses==1 and chase.crash_at>0 and
				chase.crash_origin.is_equal_approx(Vector2(last.x,last.y)) and chase.crash_kind==last.kind,
				"a animação corresponde a uma única vítima no ponto do impacto")
			continue
		var s=test.sewer
		if not check(s.begin(test,true) and s.boats.size()==count,"uma moto por piloto"): continue
		check(s.lanes()==ceili(float(count)/test.formation_columns()),"mesma capacidade das fileiras na rua e na água")
		check(s.fleet_size().x<=610 and s.fleet_size().y<=251,"a horda cabe no centro da tela")
		s.phase="ride"
		s.request_jump(test)
		check(s.boats.back().jump_at>s.boats.front().jump_at and s.boats.front().jump_at>=0 and
			s.boats.back().jump_at-s.boats.front().jump_at<.72,"a última moto acompanha o salto em menos de um segundo")
		test.remove_member(2,"barrel")
		s.assign_boats(test)
		check(s.boats.size()==count-1 and s.boats.back().slot==count-2,
			"a horda fecha a lacuna depois de perder uma moto")
