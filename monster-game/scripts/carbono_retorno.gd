extends "res://scripts/agourinho_power.gd"

const RETURNED := 8
const GRACE := .72

func restore(r) -> void:
	if restored or saved.is_empty() or r.dead:
		return
	var first := saved.duplicate(true)
	first.falling = false
	first.vy = 0.0
	first.hurt_left = 0.0
	first.push_left = 0.0
	first.attack_left = 0.0
	first.mask_flip_left = 0.0
	first.jump_queue.clear()
	first.jump_delay = -1
	first.jump_at = -1
	first.coyote = 0
	first.air_jumps = 0
	first.hold_open = false
	first.x = foot.x
	first.y = foot.y
	first.roof_id = -1
	first.formation_rank = 0
	r.members.append(first)
	r.cached_active = -1
	for i in range(1, RETURNED):
		var x: float = foot.x + r.slot_x(i) - r.ANCHOR
		if not r.has_floor(x):
			x = foot.x
		r.append_member(r.recruit_kind(), Vector2(x, r.ground_y(x)))
	for member in r.members:
		member.glide_left = .78
		member.reform_hold_until = r.elapsed + .78
		member.agourinho_hidden = true
		member.agourinho_protection = true
		returned_ids.append(int(member.id))
	r.jump_buffer_until = -1
	r.wave_holds.clear()
	r.wave_durations.clear()
	r.wave_started.clear()
	for entity in r.entities:
		if entity.get("contacts") is Dictionary:
			entity.contacts.erase(member_id)
	r.hit_grace = GRACE
	restored = true
	saved.clear()
	r.events.append({"type": "bird_rescue", "carbono": true, "bird": "agourinho",
		"count": returned_ids.size(), "x": foot.x, "y": foot.y - 55.0})
