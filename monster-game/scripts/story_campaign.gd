extends RefCounted

const Economy = preload("res://scripts/campaign_economy.gd")
const Cemetery = preload("res://scripts/cemetery_mission.gd")
const City = preload("res://scripts/city_story_course.gd")
const CITY_CHAPTER := 1
const GATE_CHAPTER := 3
const INDUSTRIA := 2
const Fabrica = preload("res://scripts/industria/roteiro.gd")
var fase_fabrica := 0
const ROUTE_VERSION := 2
const DIFFICULTIES := ["LEVE", "NORMAL", "DIFÍCIL"]
const CHAPTERS := [
	{"name": "A primeira batida", "area": 0, "meters": 140, "goal": "recruits", "target": 1,
		"stages": [0, 1, 3], "brief": "Uma estação morta voltou a transmitir. Reúna o primeiro aliado e siga o sinal para fora do cemitério.",
		"ending": "A voz no rádio repetiu um endereço. O sinal vinha da cidade."},
	{"name": "Cidade em Caos", "area": 1, "meters": 185, "goal": "coins", "target": 8,
		"stages": [1, 2, 4], "brief": "Siga o chamado de Lia e encontre um caminho até a Torre do Relógio.",
		"ending": "Lia está a salvo. O Vulto alcançou a fábrica."},
	{"name": "Indústria", "area": 2, "meters": 0, "goal": "industrial", "target": 3,
		"stages": [2, 4, 6], "brief": "A fábrica voltou a funcionar. Liberte as aves, recupere os relés e enfrente o Fundidor.",
		"ending": "O Fundidor caiu. No Vale das Anomalias, o Vulto ainda força o portão."},
	# O vale é a paisagem da aproximação ao portão. A área continua disponível no modo livre.
	{"name": "Portão do Chefe", "area": MonsterCatalog.VALE_ANOMALIAS, "meters": 340, "goal": "recruits", "target": 3,
		"approach_meters": 61, "approach_speed_scale": 0.76,
		"stages": [4, 6, 9], "brief": "Recrute três aliados, abra o portão e derrote o Vulto.",
		"ending": "O Vulto caiu. A horda voltou ao vale. Bem longe dali, três luzes piscaram."},
]

var selected := 0
var difficulty := 1
var attempt := -1
var city_selection := 0
var city_attempt := -1
var city_starting_horde: Array[int] = []
var reached_goal := false
var refill_open := false
var outcome: Dictionary = {}
var preview_event := ""
var preview_draw:=0

static func defaults() -> Dictionary:
	return {"route_version": ROUTE_VERSION, "legacy_airport": false, "energy": Economy.START_ENERGY, "claim_day": -1, "watch_day": -1, "cleared": 0,
		"difficulty": 1, "cemetery_pass": -1, "chapter_pass": -1, "market_intro": false,
		"avenue_medals": 0, "city_cleared": 0, "city_horde": [], "industrial_done": 0, "industrial_tunnel": 0, "industrial_meters": 0,
		"industrial_bird": false, "industrial_horde": [], "city_chase_seen": false, "city_chase_revision": 0}

static func restore(raw: Variant) -> Dictionary:
	var state := defaults()
	if not raw is Dictionary:
		return state
	state.energy = clampi(number(raw, "energy", Economy.START_ENERGY), 0, Economy.MAX_BALANCE)
	state.cleared = clampi(number(raw, "cleared", 0), 0, CHAPTERS.size())
	state.avenue_medals = clampi(number(raw,"avenue_medals",0),0,63)
	state.difficulty = clampi(number(raw, "difficulty", 1), 0, DIFFICULTIES.size() - 1)
	state.watch_day=maxi(-1,number(raw,"watch_day",-1))
	state.claim_day = maxi(-1, number(raw, "claim_day", -1))
	state.cemetery_pass = clampi(number(raw, "cemetery_pass", -1), -1, Economy.CEMETERY_COMPLETE - 1)
	state.chapter_pass = clampi(number(raw, "chapter_pass", -1), -1, CHAPTERS.size() - 1)
	# Antes havia um capítulo de aeroporto entre a indústria e a rota do portal.
	# O quarto selo antigo liberava a rota, mas não registrava a travessia do portal.
	state.legacy_airport = raw.get("legacy_airport", false) == true
	if number(raw, "route_version", 1) < ROUTE_VERSION:
		var done := number(raw, "cleared", 0)
		if done >= 4: state.legacy_airport = true
		if done == 4:
			state.cleared = GATE_CHAPTER
			state.chapter_pass = GATE_CHAPTER
	state.market_intro = raw.get("market_intro", false) == true
	var previous_opening := 1 if raw.get("city_chase_seen", false) == true else 0
	state.city_chase_revision = maxi(0, number(raw, "city_chase_revision", previous_opening))
	state.city_chase_seen = int(state.city_chase_revision) > 0
	if int(state.cleared) > CITY_CHAPTER:
		state.city_cleared = City.STAGES.size()
	elif int(state.cleared) == CITY_CHAPTER:
		state.city_cleared = clampi(number(raw, "city_cleared", 0), 0, City.FINAL)
		var saved: Variant = raw.get("city_horde", [])
		if int(state.city_cleared) > 0 and saved is Array:
			for entry in saved.slice(0, 200):
				if (entry is int or entry is float) and float(entry) in [0.0, 1.0, 2.0, 3.0]:
					state.city_horde.append(int(entry))
	if state.cleared > INDUSTRIA:
		state.industrial_done = 3
	elif state.cleared == INDUSTRIA:
		state.industrial_done = clampi(number(raw, "industrial_done", 0), 0, 2)
		if state.industrial_done > 0:
			state.industrial_tunnel = clampi(number(raw, "industrial_tunnel", 0), Fabrica.INICIO[state.industrial_done], 99999)
			state.industrial_meters = clampi(number(raw, "industrial_meters", 0), 0, 500000000)
			var grupo: Variant = raw.get("industrial_horde", [])
			if grupo is Array:
				for membro in grupo.slice(0, 96):
					if (membro is float or membro is int) and int(membro) in [0,1,2,3]:
						state.industrial_horde.append(int(membro))
	state.industrial_bird = raw.get("industrial_bird", false) == true
	return state

static func number(state: Dictionary, key: String, fallback: int) -> int:
	var value: Variant = state.get(key, fallback)
	if (value is int or value is float) and is_finite(float(value)):
		return int(value)
	return fallback

static func time_now() -> int:
	return int(Time.get_unix_time_from_system())

static func daily_available(state: Dictionary, now: int) -> bool:
	return Economy.daily_available(state, now, Economy.local_offset())

static func entry_cost(data: Dictionary, pass_key: String, mission: int, completed: int) -> int:
	return 0 if mission < completed or int(data.story[pass_key]) == mission else Economy.MISSION_COST

static func city_needs_purchase(data: Dictionary) -> bool:
	# Existing saves can resume a city chapter that was already started.
	return int(data.story.cleared) == CITY_CHAPTER and int(data.story.chapter_pass) != CITY_CHAPTER \
		and MonsterCatalog.CITY_AREA not in data.areas

func active() -> bool:
	return attempt >= 0 and outcome.is_empty()

func clear_attempt() -> void:
	attempt = -1
	city_attempt = -1
	city_starting_horde.clear()
	reached_goal = false
	refill_open = false
	outcome.clear()

func open(g, chapter: int = -1, stage: int = -1) -> void:
	if not outcome.is_empty() and outcome.get("save_pending", false) and not save_progress(g):
		g.show_toast("Não foi possível salvar o avanço. Tente novamente.")
		return
	clear_attempt()
	var current := mini(int(g.data.story.cleared), CHAPTERS.size() - 1)
	selected = current if chapter < 0 else clampi(chapter, 0, current)
	fase_fabrica = mini(Fabrica.etapa(g.data), 2)
	city_selection = mini(int(g.data.story.city_cleared), City.FINAL)
	if stage >= 0:
		city_selection = mini(stage, city_selection)
	difficulty = int(g.data.story.difficulty)
	g.change_screen("story")

func action(g, key: String) -> bool:
	if key == "story_open" and g.screen in ["home", "story_map"]:
		g.sound.play("ui_confirm")
		open(g)
		return true
	if g.screen not in ["story", "story_map", "story_result", "cemetery_result"]:
		return false
	if refill_open:
		match key:
			"story_refill_confirm": buy_refill(g)
			"story_claim": claim(g)
			"story_refill_cancel", "back", "home", "map_back", "map_cancel": refill_open = false
		return true
	match key:
		"story_energy":
			refill_open = true
			g.sound.play("ui_confirm")
			return true
		"story_claim":
			claim(g)
			return true
	if g.screen == "story_result":
		match key:
			"story_continue":
				if outcome.get("save_pending", false) and not save_progress(g):
					g.show_toast("Não foi possível salvar o avanço. Tente novamente.")
					return true
				if attempt == CITY_CHAPTER:
					if not bool(outcome.won):
						start_chapter(g, attempt, city_starting_horde.duplicate(), city_attempt)
						return true
					if city_attempt < City.FINAL:
						start_chapter(g, attempt, [], city_attempt + 1)
						return true
				var next := attempt + int(bool(outcome.won))
				if next >= CHAPTERS.size():
					open(g)
				else:
					start_chapter(g, next)
				return true
			"story_stop", "home", "back":
				open(g)
				return true
	if g.screen != "story":
		return false
	if key.begins_with("story_chapter_"):
		var chapter := int(key.trim_prefix("story_chapter_"))
		if chapter >= 0 and chapter < CHAPTERS.size() and chapter <= int(g.data.story.cleared):
			if selected != chapter:
				g.story_view.chapter_changed_at = g.ui_time
			selected = chapter
			g.sound.play("ui_confirm")
		return true
	if key.begins_with("story_level_"):
		difficulty = clampi(int(key.trim_prefix("story_level_")), 0, DIFFICULTIES.size() - 1)
		g.sound.play("ui_confirm")
		return true
	if key.begins_with("story_fabrica_"):
		var etapa := int(key.trim_prefix("story_fabrica_"))
		if selected == INDUSTRIA and etapa >= 0 and etapa <= mini(Fabrica.etapa(g.data), 2):
			fase_fabrica = etapa
			g.sound.play("ui_confirm")
		return true
	if key.begins_with("story_city_"):
		var choice := int(key.trim_prefix("story_city_"))
		if selected == CITY_CHAPTER and choice >= 0 and choice <= mini(int(g.data.story.city_cleared), City.FINAL):
			city_selection = choice
			g.sound.play("ui_confirm")
		return true
	match key:
		"back":
			g.change_screen("story_map")
			return true
		"story_start":
			if selected == 0:
				if g.cemetery_progress() < Economy.CEMETERY_COMPLETE:
					g.enter_cemetery_story(g.cemetery_progress())
				else:
					g.open_market(2, 2)
			elif selected == CITY_CHAPTER:
				var at_beginning := city_selection == 0 and int(g.data.story.city_cleared) == 0
				var from_tunnel: bool = (at_beginning and g.runner.cemetery_mission.act == Cemetery.Act.TUNNEL
					and g.runner.cemetery_mission.won)
				var formation: Array[int] = []
				if from_tunnel:
					formation = g.city_arrival.formation()
				var opening: bool = city_selection == 0 and int(g.data.story.city_chase_revision) < g.city_chase.REVISION
				start_chapter(g, selected, formation, -1, opening)
				if from_tunnel and g.screen == "run":
					g.story_map.opening.reveal_run(g, g.city_arrival.EXIT_SMOKE, 0.63)
			else:
				start_chapter(g, selected)
			return true
		"story_free_play":
			g.change_screen("prepare")
			return true
	return false

func save_energy(g, state: Dictionary, diamonds: int) -> bool:
	var previous: Dictionary = g.data.story
	var balance := int(g.data.eyes)
	g.data.story = state
	g.data.eyes = diamonds
	if g.save_game():
		return true
	g.data.story = previous
	g.data.eyes = balance
	g.sound.play("ui_denied")
	g.show_toast("Não foi possível salvar. Seu saldo foi mantido.")
	return false

func claim(g, now: int = -1) -> bool:
	now = time_now() if now < 0 else now
	var state: Dictionary = g.data.story.duplicate()
	if not daily_available(state, now):
		return false
	state.claim_day = Economy.day(now, Economy.local_offset())
	state.energy += Economy.DAILY_ENERGY
	if not save_energy(g, state, int(g.data.eyes)):
		return false
	g.sound.play("challenge", -15)
	refill_open=false
	g.story_view.animar_carga(g,Economy.DAILY_ENERGY)
	return true

func buy_refill(g) -> bool:
	var balance := int(g.data.eyes)
	var next: Dictionary = g.data.story.duplicate()
	if balance < Economy.REFILL_COST or int(next.energy) > Economy.MAX_BALANCE - Economy.REFILL_ENERGY:
		g.sound.play("ui_denied")
		return false
	next.energy += Economy.REFILL_ENERGY
	if not save_energy(g, next, balance - Economy.REFILL_COST):
		return false
	g.sound.play("buy")
	refill_open=false
	g.story_view.animar_carga(g,Economy.REFILL_ENERGY)
	return true

func admit(g, pass_key: String, mission: int, completed: int) -> bool:
	var cost := entry_cost(g.data, pass_key, mission, completed)
	var next: Dictionary = g.data.story.duplicate()
	if int(next.energy) < cost:
		refill_open = true
		g.sound.play("ui_denied", -13)
		return false
	next.energy -= cost
	if mission >= completed:
		next[pass_key] = mission
	next.difficulty = difficulty
	return next == g.data.story or save_energy(g, next, int(g.data.eyes))

func start_chapter(g, chapter: int, arriving_horde: Array[int] = [], city_step := -1, city_opening := false) -> void:
	if chapter < CITY_CHAPTER or chapter >= CHAPTERS.size() or chapter > int(g.data.story.cleared):
		return
	if chapter == CITY_CHAPTER and city_needs_purchase(g.data):
		g.story_map.open_city_offer(g)
		return
	if chapter == CITY_CHAPTER:
		city_step = city_selection if city_step < 0 else city_step
		if city_step > mini(int(g.data.story.city_cleared), City.FINAL):
			return
	if not admit(g, "chapter_pass", chapter, int(g.data.story.cleared)):
		return
	selected = chapter
	attempt = chapter
	reached_goal = false
	outcome.clear()
	refill_open = false
	g.sound.play("ui_confirm")
	var course: Dictionary
	city_attempt = city_step if chapter == CITY_CHAPTER else -1
	if attempt == INDUSTRIA:
		fase_fabrica = clampi(fase_fabrica, 0, mini(2,Fabrica.etapa(g.data)))
		course = Fabrica.curso(g.data, fase_fabrica, difficulty)
		if arriving_horde.is_empty() and fase_fabrica == Fabrica.etapa(g.data):
			arriving_horde.assign(g.data.story.industrial_horde)
		var minimo: int = [13, 10, 8][difficulty]
		while arriving_horde.size() < minimo: arriving_horde.append(arriving_horde.size()%2)
	elif city_attempt >= 0:
		city_selection = city_attempt
		course = City.load_course(city_attempt, difficulty)
		if city_attempt==City.AVENUE and not preview_event.is_empty():course.avenue_event=preview_event
		if city_attempt==City.AVENUE and preview_draw>0:course.avenue_draw=preview_draw
		if arriving_horde.is_empty() and city_attempt == int(g.data.story.city_cleared):
			arriving_horde.assign(g.data.story.city_horde)
	else:
		course = CHAPTERS[attempt].duplicate()
		course.stage = int(course.stages[difficulty])
		course.seed = 56819 + attempt * 137 + difficulty * 1717
	g.start_run(int(course.area), false, course, arriving_horde, city_opening)
	city_starting_horde.clear()
	if city_attempt >= 0:
		for member in g.runner.members:
			city_starting_horde.append(int(member.kind))

func current_course(run: HordeRun) -> Dictionary:
	return run.story_course if city_attempt >= 0 else CHAPTERS[attempt]

static func goal_text(chapter: Dictionary) -> String:
	if chapter.has("objective"):
		return str(chapter.objective)
	match chapter.goal:
		"industrial": return "Corte a energia da fábrica"
		"coins": return "Recolha %d moedas" % int(chapter.target)
		"jumps": return "Complete %d saltos" % int(chapter.target)
		"horde": return "Termine com %d na horda" % int(chapter.target)
	return "Recrute %d aliado%s" % [int(chapter.target), "" if int(chapter.target) == 1 else "s"]

static func tally(run, chapter: Dictionary) -> int:
	match chapter.goal:
		"industrial": return int(run.fabrica.pontos[run.fabrica.fase])
		"coins": return int(run.coins)
		"vehicles": return int(run.cars)
		"city_signals": return run.city_signals.size()
		"jumps": return int(run.clean_jumps)
		"horde": return run.active_count()
	return int(run.recruits)

func observe(g) -> void:
	if not active() or g.runner.dead or g.runner.bird.rescue_pending(): return
	if attempt == INDUSTRIA:
		g.runner.fabrica.analisar(g)
		return
	var chapter := current_course(g.runner)
	if chapter.get("badalada",false):
		if not g.torre.ativo():g.torre.rota.analisar(g,g.torre)
		return
	if chapter.get("tower_route", false) or chapter.get("avenue_run", false):
		if City.tunnels_crossed(g.runner) < City.TOWER_TUNNELS: return
	elif g.runner.distance() < int(chapter.meters): return
	reached_goal = g.runner.active_count() > 0 and tally(g.runner, chapter) >= int(chapter.target)
	if g.runner.sinal.ativo: reached_goal = g.runner.sinal.completo(g.runner)
	g.runner.finish()

func settle(g) -> void:
	var chapter := current_course(g.runner)
	outcome = {"won": reached_goal, "distance": mini(g.runner.distance(), int(chapter.meters)),
		"goal": tally(g.runner, chapter), "save_pending": false, "reward": Vector2i.ZERO}
	if attempt == INDUSTRIA:
		outcome.distance = g.runner.distance()
		outcome.etapa = g.runner.fabrica.fase_ativa
		outcome.tuneis = g.runner.completed_tunnels
	if city_attempt >= 0 and reached_goal:
		var survivors: Array[int] = []
		for member in g.runner.members:
			if not member.falling and not member.get("agourinho_hidden", false):
				survivors.append(int(member.kind))
		outcome.survivors = survivors
	if city_attempt==City.FINAL:
		outcome.distance=g.runner.distance()
		outcome.voltas=g.torre.rota.volta
		outcome.recuos=g.torre.rota.falhas
		outcome.eco_perdido=g.torre.rota.fugindo() and not reached_goal
		outcome.no_canal=g.torre.fase==g.torre.Parte.CANAL and not reached_goal
		outcome.eco=g.torre.rota.marco
		outcome.meta_eco=g.torre.rota.meta
		outcome.trancas=g.torre.trancas
		outcome.resgate=reached_goal and g.torre.fase==g.torre.Parte.FIM
	if city_attempt==City.ROOFS:
		outcome.telhados=g.runner.sinal.metas(g.runner)
		outcome.fitas=g.runner.sinal.fitas
		outcome.horda=g.runner.active_count()
	if city_attempt==City.AVENUE:
		outcome.medals=g.runner.pursuit.extra.score(g.runner)
		outcome.fresh=0
	save_progress(g)

func save_progress(g) -> bool:
	if outcome.has("medals") and outcome.won:
		# Uma única gravação para as medalhas, a horda que chega e os prêmios.
		# A repetição de uma etapa não altera o checkpoint mais adiantado.
		var old:Dictionary = g.data.duplicate(true)
		var earned:int = preload("res://scripts/avenue_gauntlet.gd").grant(g.data,int(outcome.medals))
		if attempt==int(g.data.story.cleared) and city_attempt==int(g.data.story.city_cleared):
			g.data.story.city_cleared=city_attempt+1
			g.data.story.city_horde=outcome.survivors.duplicate()
		outcome.save_pending=not g.save_game()
		if outcome.save_pending:
			g.data=old
			return false
		outcome.fresh=earned
		return true
	if not bool(outcome.won) or attempt != int(g.data.story.cleared) \
			or (city_attempt >= 0 and city_attempt != int(g.data.story.city_cleared)):
		outcome.save_pending = not g.save_game()
		return not outcome.save_pending
	var previous: Dictionary = g.data.duplicate(true)
	if city_attempt >= 0:
		g.data.story.city_cleared = city_attempt + 1
		g.data.story.city_horde = [] if city_attempt == City.FINAL else outcome.survivors.duplicate()
		if city_attempt < City.FINAL:
			if not g.save_game():
				g.data = previous
				outcome.save_pending = true
				return false
			outcome.save_pending = false
			return true
	if attempt == INDUSTRIA:
		g.data.story.industrial_done = 3
		g.data.story.industrial_horde = []
		Fabrica.migrar(g.data)
	g.data.story.cleared = attempt + 1
	g.data.story.chapter_pass = -1
	var reward := Economy.pay_reward(g.data, Economy.CHAPTER_REWARDS[attempt])
	if not g.save_game():
		g.data = previous
		outcome.save_pending = true
		return false
	outcome.reward = reward
	outcome.save_pending = false
	return true
