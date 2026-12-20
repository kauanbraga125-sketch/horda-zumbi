class_name HordeJump
extends RefCounted



static func grounded(run, m: Dictionary) -> bool:
	if m.falling: return false
	var support = run.member_floor(m)
	return float(m.coyote) > 0 or (support.solid and absf(float(m.y) - float(support.y)) <= 2 and float(m.vy) >= 0)

static func available(run, first_touchdown: bool = false) -> int:
	var selected = -1
	var first_landing = INF
	for i in range(run.members.size()):
		var m: Dictionary = run.members[i]
		if not grounded(run, m) or not m.jump_queue.is_empty(): continue
		var landing = float(m.get("landed_at", -1))
		if selected < 0: selected = i
		if first_touchdown:
			if landing >= 0 and landing < first_landing: selected = i;first_landing = landing
		elif float(m.x) > float(run.members[selected].x): selected = i
	return selected

static func launch(run, m: Dictionary, wave: int) -> void :
	m.wave_id = wave;m.air_time = 0.0;m.last_jump_at = run.elapsed
	HordeBalance.launch(m, int(run.levels.get("jump", 0)))
	# O salto de evasão é igual para um toque rápido e um toque longo.
	if run.pursuit.active and wave==run.pursuit.charge_wave:
		m.vy = -842.0
		m.hold_open = false
	m.jump_gravity_scale = 1.06 if run.perk_kind == 2 and run.perk_left > 0 else 1.0
	m.air_jumps += 1;m.coyote = 0.0;m.jump_at = -1.0
	m.jump_delay = -1.0 if m.jump_queue.is_empty() else maxf(0, float(m.jump_queue[0].due) - run.elapsed)

static func request(run) -> void :
	if run.dead or run.transform_left > 0: return
	var lead = run.leader_index()
	if lead < 0: return
	if run.perk_kind == 3 and run.perk_left > 0:
		run.events.append({"type": "wing", "x": run.members[lead].x, "y": run.members[lead].y - 50});return
	if run.gravewing.press_rebound(run, run.members[lead]): return
	if run.bone_spring.press_in_air(run, run.members[lead]): return
	if run.webbound.press_swing(run, run.members[lead]): return
	var index = available(run)
	var double = false
	if index < 0:
		run.jump_buffer_until = run.elapsed + HordeTuning.INPUT_BUFFER_SECONDS
		run.jump_buffer_pressed_at = run.elapsed;run.jump_buffer_hold = -1
		return
	begin_wave(run, index, double)

static func begin_wave(run, index: int, double: bool = false) -> void :
	run.jump_buffer_until = -1.0;run.jump_sequence += 1
	var wave = run.jump_sequence
	run.wave_started[wave] = run.elapsed;run.wave_holds[wave] = true
	for old in run.wave_started.keys():
		if int(old) < wave - 8: run.wave_started.erase(old);run.wave_holds.erase(old);run.wave_durations.erase(old)
	# O perigo vem por trás. Cada fileira decola quando o para-choque
	# está à mesma distância, mesmo quando a horda ocupa várias colunas.
	var reverse:bool = run.pursuit.active and run.pursuit.incoming()
	# A peça volta contra a horda com velocidade própria, independente da pista.
	var rolling:bool=run.pursuit.active and run.pursuit.parts.roll_window()
	if reverse:
		run.pursuit.charge_wave = wave
		for i in run.members.size():
			var member: Dictionary = run.members[i]
			if grounded(run,member) and member.x<run.members[index].x: index=i
	var origin: Dictionary = run.members[index]
	if run.pursuit.active and run.pursuit.extra.hint=="asfalto":
		run.pursuit.crack_wave=wave
		run.pursuit.crack_launch=run.world_px+float(origin.x)
		run.pursuit.crack_first_id=run.next_member_id
	origin.jump_queue.clear()
	launch(run, origin, wave)
	var followers: Array = run.members.filter(func(m): return not m.falling and m.id != origin.id)
	followers.sort_custom(func(a, b): return float(a.x) > float(b.x))
	var rank = 1
	for m in followers:
		var extra_delay = maxf(0,float(origin.x)-float(m.x))/maxf(1,run.speed) + run.follower_delay(rank)
		if rolling: extra_delay = maxf(0.,origin.x-m.x)/run.pursuit.parts.speed
		if reverse: extra_delay = maxf(0,float(m.x)-float(origin.x))/run.pursuit.charge_speed
		var due = run.elapsed + extra_delay
		rank += 1
		while m.jump_queue.size() >= 3: m.jump_queue.pop_front()
		var command := {"due":due,"extra_delay":extra_delay,"expires":due+1.5,"id":wave,"double":double}
		if reverse or rolling: command.expires = due+.12
		else: command.world_at = run.world_px+float(origin.x)+run.follower_delay(rank-1)*run.speed
		m.jump_queue.append(command)
		m.jump_delay = maxf(0, float(m.jump_queue[0].due) - run.elapsed)
		m.jump_at = -1.0
	run.jumped = true;run.clean_air = true
	run.events.append({"type": "jump", "x": origin.x, "y": origin.y, "member": origin.id})

static func step(run, m: Dictionary, was_grounded: bool) -> void :
	if m.falling: return
	while not m.jump_queue.is_empty() and float(m.jump_queue[0].expires) < run.elapsed: m.jump_queue.pop_front()
	if m.jump_queue.is_empty():
		m.jump_delay = -1.0
		if was_grounded and run.pursuit.active and m.wave_id<=0 and run.clean_air:
			var chase=run.pursuit
			if chase.crack_wave==run.jump_sequence and m.id>=chase.crack_first_id and run.world_px+m.x>=chase.crack_launch:
				launch(run,m,chase.crack_wave)
		return
	var command: Dictionary = m.jump_queue[0]
	m.jump_delay = maxf(0, float(command.due) - run.elapsed)
	if command.has("world_at"):
		if run.world_px+float(m.x)+.01 < float(command.world_at): return
	elif run.elapsed + 1e-05 < float(command.due): return
	var double = false
	if was_grounded or float(m.coyote) > 0 or double:
		m.jump_queue.pop_front();launch(run, m, int(command.id))

static func resolve_buffer(run) -> void :
	if run.jump_buffer_until < run.elapsed: run.jump_buffer_until = -1.0;return
	var index = available(run, true)
	if index >= 0:
		var hold = run.jump_buffer_hold
		begin_wave(run,index)
		if hold>=0: run.wave_holds[run.jump_sequence] = false;run.wave_durations[run.jump_sequence] = hold
		run.jump_buffer_hold = -1;run.jump_buffer_pressed_at = -1
