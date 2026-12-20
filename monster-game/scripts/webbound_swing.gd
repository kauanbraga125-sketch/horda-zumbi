extends RefCounted

const GRIP := Vector2(64.0, -88.0)
const MAX_CAST_TIME := 0.15
const MAX_ARC_TIME := 1.40
const EXIT_TIME := 0.26
const MAX_ANGLE := 0.53
const PHYSICS_STEP := 1.0 / 120.0

static func start(run, member: Dictionary, lead: bool, elapsed_step: float) -> Dictionary:
	var speed := float(run.speed)
	var gravity: float = HordeBalance.GRAVITY
	var floor_y := float(run.ground_y(float(member.x)))
	var velocity_y := float(member.vy)
	var fall_speed := maxf(0.0, velocity_y)
	var fall_room := maxf(0.0, floor_y - float(member.y) - 16.0)
	var time_to_floor := 2.0 * fall_room / maxf(1.0, fall_speed + sqrt(fall_speed * fall_speed + 2.0 * gravity * fall_room))
	var cast_time := clampf(time_to_floor, 0.067, MAX_CAST_TIME)
	var anchor_y := minf(-96.0, float(run.view_top) - 164.0)
	var cast_y := float(member.y) + velocity_y * cast_time + 0.5 * gravity * cast_time * cast_time
	var below_anchor := maxf(64.0, cast_y + GRIP.y - anchor_y)
	var dip_room := maxf(10.0, floor_y - cast_y - 12.0)
	var reach := minf(clampf(below_anchor * 0.43, 155.0, 290.0), sqrt(dip_room * (2.0 * below_anchor + dip_room)))
	var anchor_x := float(run.world_px) + float(member.x) + GRIP.x + speed * (cast_time - elapsed_step) + reach
	return {
		"anchor": Vector2(anchor_x, anchor_y), "age": 0.0, "cast_time": cast_time, "lead": lead,
		"radius": 0.0, "angle": 0.0, "start_angle": 0.0, "release_angle": MAX_ANGLE,
		"angular_speed": 0.0, "released_at": -1.0,
	}

static func latched(swing: Dictionary) -> bool:
	return float(swing.radius) > 0.0

static func attach(run, member: Dictionary, swing: Dictionary, remainder: float) -> void:
	var speed := float(run.speed)
	var grip := Vector2(float(member.x) + float(run.world_px) - speed * remainder, member.y) + GRIP
	var offset: Vector2 = grip - swing.anchor
	var length := offset.length()
	var angle := atan2(offset.x, offset.y)
	var direction := Vector2(cos(angle), -sin(angle))
	var carry := direction.dot(Vector2(speed, member.vy))
	var tangent_speed := maxf(carry, maxf(390.0, speed * 1.06))
	# This travel uses the energy available on the outgoing side of the arc.
	var exit_cos := cos(angle) - 0.58 * tangent_speed * tangent_speed / (2.0 * HordeBalance.GRAVITY * length)
	swing.radius = length
	swing.angle = angle
	swing.start_angle = angle
	swing.release_angle = minf(MAX_ANGLE, acos(clampf(exit_cos, -1.0, 1.0)))
	swing.angular_speed = tangent_speed / length

static func progress(swing: Dictionary) -> float:
	return clampf(inverse_lerp(float(swing.start_angle), float(swing.release_angle), float(swing.angle)), 0.0, 1.0)

static func advance(run, member: Dictionary, swing: Dictionary, dt: float) -> float:
	var age := float(swing.age)
	var released_at := float(swing.released_at)
	if released_at >= 0.0:
		var time_since := age - released_at
		var drift_time := minf(dt, maxf(0.0, EXIT_TIME - time_since))
		var taper := maxf(0.0, 1.0 - (time_since + drift_time * 0.5) / EXIT_TIME)
		member.x += (float(swing.release_speed) - float(run.speed)) * taper * drift_time
		swing.age = age + dt
		if age + dt - released_at >= EXIT_TIME: member.erase("web_swing")
		return dt

	var remaining := dt
	if not latched(swing):
		var cast_time := float(swing.cast_time)
		var cast_step := minf(remaining, maxf(0.0, cast_time - age))
		HordeBalance.integrate(member, cast_step, false)
		remaining -= cast_step
		if age + cast_step < cast_time - 0.000001:
			swing.age = age + cast_step
			return 0.0
		attach(run, member, swing, remaining)

	var length := float(swing.radius)
	var angle := float(swing.angle)
	var rate := float(swing.angular_speed)
	var gravity_per_length := HordeBalance.GRAVITY / length
	var arc_step := remaining
	while remaining > 0.000001:
		var step := minf(remaining, PHYSICS_STEP)
		rate -= gravity_per_length * sin(angle) * step
		angle += rate * step
		remaining -= step
	var tangent := Vector2(cos(angle), -sin(angle)) * (length * rate)
	var grip: Vector2 = swing.anchor + Vector2(sin(angle), cos(angle)) * length
	var foot := grip - GRIP - Vector2(float(run.world_px), 0.0)
	member.x = foot.x
	member.y = foot.y
	member.vy = tangent.y
	member.air_time += arc_step
	swing.angle = angle
	swing.angular_speed = rate
	swing.age = age + dt
	if angle >= float(swing.release_angle) or age + dt - float(swing.cast_time) >= MAX_ARC_TIME:
		swing.released_at = age + dt
		swing.release_speed = tangent.x
		swing.release_grip = grip
		if swing.lead:
			run.events.append({"type": "webbound_swing_release", "x": foot.x, "y": foot.y})
	return 0.0
