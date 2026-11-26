extends RefCounted

const Economy = preload("res://scripts/campaign_economy.gd")
const CITY_CHAPTER := 1
const DIFFICULTIES := ["LEVE", "NORMAL", "DIFÍCIL"]
const CHAPTERS := [
	{"name": "A primeira batida", "area": 0, "meters": 140, "goal": "recruits", "target": 1,
		"stages": [0, 1, 3], "brief": "Uma estação morta voltou a transmitir. Reúna o primeiro aliado e siga o sinal para fora do cemitério.",
		"ending": "A voz no rádio repetiu um endereço. O sinal vinha da cidade."},
	{"name": "A rua sem luz", "area": 1, "meters": 185, "goal": "coins", "target": 8,
		"stages": [1, 3, 5], "brief": "O sino tocou e a rua apagou. Junte moedas para abrir o portão industrial e seguir o sinal da torre.",
		"ending": "O portão cedeu. A transmissão vinha das máquinas do outro lado."},
	{"name": "Turno da meia-noite", "area": 2, "meters": 225, "goal": "jumps", "target": 2,
		"stages": [2, 4, 6], "brief": "Os guindastes começaram a se mover sozinhos. Cruze o pátio e complete dois saltos sem perder o ritmo.",
		"ending": "Na torre de controle, um mapa marcava a pista do aeroporto."},
	{"name": "Último embarque", "area": 3, "meters": 260, "goal": "horde", "target": 3,
		"stages": [3, 5, 7], "brief": "A pista foi evacuada. Chegue à saída com pelo menos três membros na horda para atravessar o bloqueio.",
		"ending": "O último avião deixou um aviso no rádio. O Vale ainda estava acordado."},
	{"name": "A voz no Vale", "area": 4, "meters": 340, "goal": "recruits", "target": 3,
		"stages": [4, 6, 9], "brief": "Atravesse a ponte, reúna reforços e alcance o portal. É hora de descobrir quem estava chamando.",
		"ending": "Do outro lado do portal, a voz finalmente calou. Pelo menos até a próxima noite."},
]

var selected := 0
var difficulty := 1
var attempt := -1
var reached_goal := false
var refill_open := false
var outcome: Dictionary = {}

static func defaults() -> Dictionary:
	return {"energy": Economy.START_ENERGY, "claim_day": -1, "cleared": 0,
		"difficulty": 1, "cemetery_pass": -1, "chapter_pass": -1, "market_intro": false}

static func restore(raw: Variant) -> Dictionary:
	var state := defaults()
	if not raw is Dictionary:
		return state
	state.energy = clampi(number(raw, "energy", Economy.START_ENERGY), 0, Economy.MAX_BALANCE)
	state.cleared = clampi(number(raw, "cleared", 0), 0, CHAPTERS.size())
	state.difficulty = clampi(number(raw, "difficulty", 1), 0, DIFFICULTIES.size() - 1)
	state.claim_day = maxi(-1, number(raw, "claim_day", -1))
	state.cemetery_pass = clampi(number(raw, "cemetery_pass", -1), -1, Economy.CEMETERY_COMPLETE - 1)
	state.chapter_pass = clampi(number(raw, "chapter_pass", -1), -1, CHAPTERS.size() - 1)
	state.market_intro = raw.get("market_intro", false) == true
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

func active() -> bool:
	return attempt >= 0 and outcome.is_empty()

func clear_attempt() -> void:
	attempt = -1
	reached_goal = false
	refill_open = false
	outcome.clear()

func open(g, chapter: int = -1) -> void:
	if not outcome.is_empty() and outcome.get("save_pending", false) and not save_progress(g):
		g.show_toast("Não foi possível salvar o avanço. Tente novamente.")
		return
	clear_attempt()
	var current := mini(int(g.data.story.cleared), CHAPTERS.size() - 1)
	selected = current if chapter < 0 else clampi(chapter, 0, current)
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
			selected = chapter
			g.sound.play("ui_confirm")
		return true
	if key.begins_with("story_level_"):
		difficulty = clampi(int(key.trim_prefix("story_level_")), 0, DIFFICULTIES.size() - 1)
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
	g.show_toast("+%d ENERGIAS RESGATADAS" % Economy.DAILY_ENERGY, 2.0)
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
	g.show_toast("+%d ENERGIAS ADICIONADAS" % Economy.REFILL_ENERGY, 2.0)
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

func start_chapter(g, chapter: int, arriving_horde: Array[int] = []) -> void:
	if chapter < CITY_CHAPTER or chapter >= CHAPTERS.size() or chapter > int(g.data.story.cleared):
		return
	if not admit(g, "chapter_pass", chapter, int(g.data.story.cleared)):
		return
	selected = chapter
	attempt = chapter
	reached_goal = false
	outcome.clear()
	refill_open = false
	g.sound.play("ui_confirm")
	var course: Dictionary = CHAPTERS[attempt].duplicate()
	course.stage = int(course.stages[difficulty])
	course.seed = 56819 + attempt * 137 + difficulty * 1717
	g.start_run(int(course.area), false, course, arriving_horde)

static func goal_text(chapter: Dictionary) -> String:
	match chapter.goal:
		"coins": return "Recolha %d moedas" % int(chapter.target)
		"jumps": return "Complete %d saltos" % int(chapter.target)
		"horde": return "Termine com %d na horda" % int(chapter.target)
	return "Recrute %d aliado%s" % [int(chapter.target), "" if int(chapter.target) == 1 else "s"]

static func tally(run, chapter: Dictionary) -> int:
	match chapter.goal:
		"coins": return int(run.coins)
		"jumps": return int(run.clean_jumps)
		"horde": return run.active_count()
	return int(run.recruits)

func observe(g) -> void:
	if not active() or g.runner.dead or g.runner.bird.rescue_pending(): return
	var chapter: Dictionary = CHAPTERS[attempt]
	if g.runner.distance() < int(chapter.meters): return
	reached_goal = g.runner.active_count() > 0 and tally(g.runner, chapter) >= int(chapter.target)
	g.runner.finish()

func settle(g) -> void:
	var chapter: Dictionary = CHAPTERS[attempt]
	outcome = {"won": reached_goal, "distance": mini(g.runner.distance(), int(chapter.meters)),
		"goal": tally(g.runner, chapter), "save_pending": false, "reward": Vector2i.ZERO}
	save_progress(g)

func save_progress(g) -> bool:
	if not bool(outcome.won) or attempt != int(g.data.story.cleared):
		outcome.save_pending = not g.save_game()
		return not outcome.save_pending
	var previous: Dictionary = g.data.duplicate(true)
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
