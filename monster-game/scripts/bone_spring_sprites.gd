extends RefCounted

const PARTS := "res://assets/art/bone_spring/parts.webp"
const STEP_CYCLE := 112.0
const STANCE := 0.56
const FLIP_SECONDS := 0.42
const FLIP_CENTER := Vector2(3.0, -54.0)
const SHOE_SIZE := Vector2(24.0, 15.0)
const SHOE_PIVOT := Vector2(0.44, 0.978)
const ANKLE := Vector2(0.225, 0.430)
const SHOE_TRIM := 56.0 / 162.0
const HEEL := Vector2(0.051, 0.978)
const TOES := [Vector2(0.949, 0.941), Vector2(0.973, 0.935)]
const LIT_NEAR := 23.0 / 255.0
const LIT_FAR := 38.0 / 255.0
const LIT_BLUE := 251.0 / 255.0
enum { HEAD, CHEST, HIPS, LIMB, FIST, FOOT, MAW, JAW, VERTEBRA, SHIN }
const REGIONS := [
	Rect2(50, 91, 303, 252), Rect2(476, 89, 292, 263), Rect2(912, 128, 255, 210),
	Rect2(165, 454, 109, 337), Rect2(513, 531, 227, 182), Rect2(908, 602, 282, 106),
	Rect2(42, 928, 357, 229), Rect2(466, 954, 326, 167), Rect2(893, 898, 305, 269),
	Rect2(165, 454, 109, 221),
]

class JumpPose:
	var blend: float
	var flip_angle: float
	var hips: Vector2
	var torso: Vector2
	var head: Vector2
	var head_angle: float
	var far_shoe: Vector3
	var near_shoe: Vector3
	var far_elbow: Vector2
	var far_hand: Vector2
	var near_elbow: Vector2
	var near_hand: Vector2

var texture: Texture2D

func _init() -> void:
	var image := Image.new()
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(PARTS)) == OK:
		texture = ImageTexture.create_from_image(image)
	else:
		push_error("Unable to load Bone Spring sprite atlas")

func part(canvas: Node2D, piece: int, at: Vector2, size: Vector2, pivot: Vector2, angle: float, tint: Color,
		rig := Transform2D.IDENTITY) -> void:
	canvas.draw_set_transform_matrix(rig * Transform2D(angle, at))
	canvas.draw_texture_rect_region(texture, Rect2(-pivot * size, size), REGIONS[piece], tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func vertebra(canvas: Node2D, at: Vector2, width: float, angle: float, tint: Color) -> void:
	part(canvas, VERTEBRA, at, Vector2(width, width * 0.88), Vector2(0.5, 0.5), angle, tint)

func skull(canvas: Node2D, hinge: Vector2, width: float, angle: float, mouth: float, tint: Color) -> void:
	part(canvas, JAW, hinge, Vector2(width * 0.91, width * 0.47), Vector2(0.145, 0.23), angle + mouth, tint)
	part(canvas, MAW, hinge, Vector2(width, width * 0.64), Vector2(0.13, 0.63), angle, tint)

func limb(canvas: Node2D, a: Vector2, b: Vector2, width: float, tint: Color, rig: Transform2D) -> void:
	part(canvas, LIMB, (a + b) * 0.5, Vector2(width, a.distance_to(b) + width * 0.6),
		Vector2(0.5, 0.5), (b - a).angle() - PI * 0.5, tint, rig)

static func road_cycle(distance: float, identity: int) -> float:
	var stagger := float(identity) * 0.112 + 0.032 * sin(float(identity) * 2.4)
	return distance / STEP_CYCLE + fposmod(stagger, 1.0)

static func foot_motion(cycle: float, state: String, near: bool, accent: float) -> Vector3:
	var phase := fposmod(cycle + (0.0 if near else 0.5), 1.0)
	if state == "idle" or state == "push":
		return Vector3(12.0 if near else -14.0, 0.0, 0.0)
	if state in ["rise", "fall", "fly"]:
		var lift := (1.5 if near else 8.0) if state == "fall" else (11.0 if near else 5.0)
		return Vector3((15.0 if near else -16.0) + 4.0 * accent, -lift - accent * (4.0 if near else 6.0),
			-0.13 if near else 0.22)
	const FRONT := STEP_CYCLE * STANCE * 0.5
	if phase < STANCE:
		# Subtract exactly the distance the runner moved during the support phase.
		var roll := -0.10 * (1.0 - smoothstep(0.0, 0.09, phase)) + 0.19 * smoothstep(0.43, STANCE, phase)
		return Vector3(FRONT - STEP_CYCLE * phase, 0.0, roll)
	var swing := (phase - STANCE) / (1.0 - STANCE)
	var clearance := sin(PI * swing)
	return Vector3(lerpf(-FRONT, FRONT, smoothstep(0.0, 1.0, swing)),
		-(15.5 if near else 12.5) * clearance, lerpf(0.19, -0.10, swing) + 0.10 * clearance)

static func sole_edge(angle: float) -> Vector2:
	var edge := ((HEEL - SHOE_PIVOT) * SHOE_SIZE).rotated(angle)
	for toe: Vector2 in TOES:
		var candidate := ((toe - SHOE_PIVOT) * SHOE_SIZE).rotated(angle)
		if candidate.y > edge.y:
			edge = candidate
	return edge

static func jump_pose(age: float, spring_age: float, velocity: float, clearance: float, wave: int, identity: int,
		somersault := false) -> JumpPose:
	var launch := 1.0 - smoothstep(0.06, 0.24, age)
	var reach := smoothstep(35.0, 220.0, velocity) * (1.0 - smoothstep(17.0, 112.0, clearance))
	var snap := smoothstep(0.0, 0.053, spring_age) * (1.0 - smoothstep(0.15, 0.35, spring_age))
	var tuck := (1.0 - launch) * (1.0 - reach)
	var sway := 2.3 * sin(age * 10.0 + identity * 0.76) * tuck
	var pose := JumpPose.new()
	# Blend into the road stride just before contact, including landings on vehicle roofs.
	pose.blend = smoothstep(0.0, 0.079, age) * (1.0 - reach * (1.0 - smoothstep(2.0, 28.0, clearance)))
	pose.hips = Vector2(-2.0, -46.0).lerp(Vector2(0.0, -37.0 + sway * 0.4), tuck)
	pose.hips = pose.hips.lerp(Vector2(3.0, -43.0), reach).lerp(Vector2(-4.0, -47.0), snap)
	pose.torso = Vector2(5.0, -31.0).lerp(Vector2(15.0, -25.0), tuck)
	pose.torso = pose.torso.lerp(Vector2(10.0, -29.0), reach).lerp(Vector2(16.0, -30.0), snap)
	pose.head = Vector2(9.0, -22.0).lerp(Vector2(12.0, -17.0 + sway * 0.6), tuck)
	pose.head_angle = lerpf(-0.22, 0.17, tuck) + reach * 0.18 - snap * 0.35
	# Alternate the leading leg and arm between members and successive jumps.
	var back_boot := Vector3(-24.0, -1.0, 0.40).lerp(Vector3(-9.0, -15.0 - sway, 0.20), tuck)
	back_boot = back_boot.lerp(Vector3(-12.0, -5.0, 0.10), reach).lerp(Vector3(-25.0, -2.0, 0.53), snap)
	var raised_boot := Vector3(13.0, -21.0, -0.31).lerp(Vector3(17.0, -24.0 + sway, -0.21), tuck)
	raised_boot = raised_boot.lerp(Vector3(19.0, 0.0, -0.09), reach).lerp(Vector3(9.0, -5.0, 0.31), snap)
	var lead_near := posmod(identity + wave, 2) == 0
	pose.near_shoe = raised_boot if lead_near else back_boot
	pose.far_shoe = back_boot if lead_near else raised_boot
	var forward_elbow := Vector2(13.0, 7.0).lerp(Vector2(14.0, 15.0), tuck).lerp(Vector2(14.0, 11.0), reach)
	var forward_hand := Vector2(27.0, -12.0).lerp(Vector2(29.0, 7.0 - sway), tuck)
	forward_hand = forward_hand.lerp(Vector2(31.0, 20.0), reach).lerp(Vector2(24.0, -10.0), snap)
	var back_elbow := Vector2(-16.0, 11.0).lerp(Vector2(-11.0, 17.0), tuck).lerp(Vector2(-21.0, 7.0), reach)
	var back_hand := Vector2(-24.0, 21.0).lerp(Vector2(1.0, 22.0 + sway), tuck)
	back_hand = back_hand.lerp(Vector2(-30.0, 14.0), reach).lerp(Vector2(-26.0, 29.0), snap)
	pose.near_elbow = back_elbow if lead_near else forward_elbow
	pose.near_hand = back_hand if lead_near else forward_hand
	pose.far_elbow = forward_elbow if lead_near else back_elbow
	pose.far_hand = forward_hand if lead_near else back_hand
	if somersault and spring_age < FLIP_SECONDS:
		curl_for_flip(pose, spring_age / FLIP_SECONDS)
	return pose

static func curl_for_flip(pose: JumpPose, progress: float) -> void:
	pose.flip_angle = TAU * smoothstep(0.05, 1.0, progress)
	var curl := smoothstep(0.06, 0.32, progress) * (1.0 - smoothstep(0.67, 0.99, progress))
	pose.hips = pose.hips.lerp(Vector2(-9.0, -44.0), curl)
	pose.torso = pose.torso.lerp(Vector2(15.0, -23.0), curl)
	pose.head = pose.head.lerp(Vector2(10.0, -15.0), curl)
	pose.head_angle = lerpf(pose.head_angle, 0.33, curl)
	pose.near_shoe = pose.near_shoe.lerp(Vector3(12.0, -29.0, -0.16), curl)
	pose.far_shoe = pose.far_shoe.lerp(Vector3(24.0, -33.0, -0.31), curl)
	pose.near_elbow = pose.near_elbow.lerp(Vector2(-8.0, 18.0), curl)
	pose.near_hand = pose.near_hand.lerp(Vector2(18.0, 28.0), curl)
	pose.far_elbow = pose.far_elbow.lerp(Vector2(20.0, 12.0), curl)
	pose.far_hand = pose.far_hand.lerp(Vector2(15.0, 26.0), curl)

func runner(canvas: Node2D, foot: Vector2, height: float, cycle: float, state: String,
		clock: float, landing: float, accent: float, identity: int, tint: Color,
		shoe_motion := PackedVector3Array(), warmth := -1.0, jump: JumpPose = null) -> void:
	if tint.a <= 0.001:
		return
	var unit := height / 112.0
	# The shoulders have the stepped timing of a puppet. The soles interpolate continuously.
	var stride := fposmod(cycle, 1.0)
	var beat := sin(floor(stride * 16.0) / 16.0 * TAU)
	var air := state in ["rise", "fall", "fly"]
	var forward := state in ["capture", "push"]
	var idle := state == "idle"
	var heel_drop := 1.0 - smoothstep(0.0, 0.43, fposmod(stride * 2.0, 1.0))
	var compression := smoothstep(0.0, 0.20, landing)
	var squash := maxf(10.8 * compression, 4.4 * heel_drop if not air and not idle else 0.0)
	var bob := -2.0 * absf(beat) if not air and not idle else sin(clock * 5.0 + identity) * 1.6
	var lean := (13.0 if forward else 4.0 if idle or air else 8.5) + sin(clock * 4.7 + identity * 1.9) * 1.3 + 4.0 * compression
	var hip_offset := Vector2(1.5 * beat, -42.0 + bob + squash)
	var torso_offset := Vector2(lean, -29.0 - 2.4 * beat + squash * 0.12)
	var head_lag := sin((stride - 0.11) * TAU)
	var head_offset := Vector2(9.5 - head_lag * 2.9, -20.0 + 2.3 * head_lag - 5.0 * accent)
	var head_tilt := 0.09 + head_lag * 0.13 + heel_drop * 0.07 - 0.28 * accent + (0.12 if state == "fall" else 0.0)
	var far_shoe := shoe_motion[0] if shoe_motion.size() == 2 else foot_motion(cycle, state, false, accent)
	var near_shoe := shoe_motion[1] if shoe_motion.size() == 2 else foot_motion(cycle, state, true, accent)
	var torso_angle := lean * 0.016 - beat * 0.10
	var rig := Transform2D.IDENTITY
	if jump != null:
		hip_offset = hip_offset.lerp(jump.hips, jump.blend)
		torso_offset = torso_offset.lerp(jump.torso, jump.blend)
		head_offset = head_offset.lerp(jump.head, jump.blend)
		head_tilt = lerpf(head_tilt, jump.head_angle, jump.blend)
		far_shoe = far_shoe.lerp(jump.far_shoe, jump.blend)
		near_shoe = near_shoe.lerp(jump.near_shoe, jump.blend)
		torso_angle = lerpf(torso_angle, jump.torso.angle() + PI * 0.5, jump.blend)
		if jump.flip_angle > 0.0:
			var pivot := foot + FLIP_CENTER * unit
			rig = Transform2D(jump.flip_angle, pivot - pivot.rotated(jump.flip_angle))
	var hip := foot + hip_offset * unit
	var shoulders := hip + torso_offset * unit
	var head := shoulders + head_offset * unit
	var behind := tint * Color(0.60, 0.55, 0.73)
	if warmth >= 0.0:
		# Only the in-run canvas uses the material that decodes these light channels.
		tint = Color(warmth, LIT_NEAR, LIT_BLUE, tint.a)
		behind = Color(warmth, LIT_FAR, LIT_BLUE, behind.a)
	leg(canvas, foot, hip + Vector2(-5.0, 3.0) * unit, far_shoe, unit, behind, rig)
	arm(canvas, shoulders + Vector2(4, -1) * unit, unit, -beat, air, forward, false, accent, behind, jump, rig)
	leg(canvas, foot, hip + Vector2(4.0, 4.0) * unit, near_shoe, unit, tint, rig)
	part(canvas, HIPS, hip + Vector2(0.0, 2.5) * unit, Vector2(34.0, 27.0) * unit, Vector2(0.5, 0.5), beat * 0.06, tint, rig)
	part(canvas, CHEST, shoulders + Vector2(0.0, 7.0) * unit, Vector2(42.0, 40.0) * unit, Vector2(0.5, 0.5), torso_angle, tint, rig)
	arm(canvas, shoulders + Vector2(-9.0, 0.0) * unit, unit, beat, air, forward, true, accent, tint, jump, rig)
	part(canvas, HEAD, head, Vector2(57.0, 47.0) * unit, Vector2(0.52, 0.49), head_tilt, tint, rig)

func leg(canvas: Node2D, foot: Vector2, hip: Vector2, motion: Vector3, unit: float, tint: Color, rig: Transform2D) -> void:
	var shoe := foot + Vector2(motion.x, motion.y - sole_edge(motion.z).y) * unit
	var ankle := shoe + ((ANKLE - SHOE_PIVOT) * SHOE_SIZE).rotated(motion.z) * unit
	var distance := ankle - hip
	var bend := sqrt(maxf(0.0, pow(22.0 * unit, 2.0) - distance.length_squared() * 0.25))
	var knee := hip.lerp(ankle, 0.49) + distance.orthogonal().normalized() * bend
	limb(canvas, hip, knee, 10.8 * unit, tint, rig)
	# Extend the bare shin under the boot's cuff. The old two ankle caps fought for the same joint.
	var shin := ankle - knee
	var top := 3.0 * unit
	var length := shin.length() + top + 4.0 * unit
	part(canvas, SHIN, knee, Vector2(10.8 * unit, length), Vector2(0.50, top / length), shin.angle() - PI * 0.5, tint, rig)
	var cuff_size := SHOE_SIZE * Vector2(1.0, 1.0 - SHOE_TRIM) * unit
	var cuff_pivot := Vector2(SHOE_PIVOT.x, (SHOE_PIVOT.y - SHOE_TRIM) / (1.0 - SHOE_TRIM))
	part(canvas, FOOT, shoe, cuff_size, cuff_pivot, motion.z, tint, rig)

func arm(canvas: Node2D, shoulder: Vector2, unit: float, swing: float, air: bool, forward: bool,
		near: bool, accent: float, tint: Color, jump: JumpPose, rig: Transform2D) -> void:
	var elbow := Vector2(swing * 15.0 - 7.0, 18.0 - swing * 4.0)
	var hand := elbow + Vector2(14.0 + swing * 6.0, -6.0 - swing * 10.0)
	if forward:
		elbow = Vector2(10.0, 15.0) if near else Vector2(12.0, 5.0)
		hand = elbow + Vector2(18.0, -4.0)
	elif air:
		elbow = Vector2(-10.0, 15.0) if near else Vector2(9.0, 10.0)
		hand = (Vector2(-8.0, 24.0) if near else Vector2(23.0, 1.0)) + Vector2(0.0, -12.0 * accent)
	var knuckles := -0.22 + swing * 0.25
	if jump != null:
		elbow = elbow.lerp(jump.near_elbow if near else jump.far_elbow, jump.blend)
		hand = hand.lerp(jump.near_hand if near else jump.far_hand, jump.blend)
		knuckles = lerpf(knuckles, (hand - elbow).angle() * 0.47 - 0.13, jump.blend)
	var joint := shoulder + elbow * unit
	var fist := shoulder + hand * unit
	limb(canvas, shoulder, joint, 9.2 * unit, tint, rig)
	limb(canvas, joint, fist, 7.4 * unit, tint, rig)
	part(canvas, FIST, fist, Vector2(17.0, 14.0) * unit, Vector2(0.27, 0.50), knuckles, tint, rig)
