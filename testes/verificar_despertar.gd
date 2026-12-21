extends "res://tests/verify_awakening.gd"
## O cenário gera o relicário. Só ao coletá-lo o jogo sorteia o poder.
## As demais verificações são as mesmas do teste incluído no APK.
## Na raiz do backup, execute o comando descrito em TESTES-ANDROID.md.

func check_bonus_draw(seed_first: int, area_offset: int, owned_power: bool) -> int:
	for seed_value in range(seed_first, seed_first + 400):
		var r := create_run(seed_value, owned_power)
		if area_offset > 0:
			r.world_px = 65000.0
			r.completed_tunnels = area_offset
			r.entered_tunnels = area_offset
			r.bonus_director.reschedule(r.world_px, 305.0)
		r.world_px = maxf(r.world_px, r.bonus_director.next_window - r.ANCHOR - 10.0)
		for frames in 80:
			r.world_px += 70.0
			r.bonus_director.tick(r)
			if not r.entities.is_empty():
				break
		for e in r.entities:
			if e.kind == HordeBonusDirector.RELIQUARY:
				if area_offset == 0 and float(e.bonus_world) >= float(r.tunnels[0].entry):
					continue
				if r.collect_bonus_pickup(e.kind, Vector2(e.x, e.y)) and r.awakening_transforming():
					return seed_value
	return -1
