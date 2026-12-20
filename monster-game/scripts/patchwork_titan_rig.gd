extends RefCounted

const ATLAS := "res://assets/art/patchwork_titan/parts.webp"
const JOINT_ATLAS := "res://assets/art/patchwork_titan/joints.webp"
const HEIGHT := 356.0
const STEP_LENGTH := 171.0
const STANCE := 0.56
enum { HEAD, TORSO, ARM, TAIL, HIP, THIGH, SHIN, BOOT }
const REGIONS := [
	Rect2(73, 51, 411, 393), Rect2(527, 29, 454, 468), Rect2(1072, 104, 407, 317),
	Rect2(1000, 653, 508, 236),
	Rect2(100, 96, 163, 177), Rect2(400, 12, 241, 330),
	Rect2(660, 4, 168, 350), Rect2(836, 166, 308, 174),
]
const HEAD_SIZE := Vector2(132, 126)
const HEAD_PIVOT := Vector2(0.37, 0.88)
const EYES := [Vector2(0.560, 0.425), Vector2(0.832, 0.416)]
const TORSO_SIZE := Vector2(172, 178)
const TORSO_PIVOT := Vector2(0.57, 0.77)
const BOOT_SIZE := Vector2(96.0, 58.0)
const BOOT_SOLE := Vector2(0.32, 0.974)
const BOOT_AXLE := Vector2(0.224, 0.328)
const NECK := Vector2(0.675, 0.114)
const NEAR_HIP := Vector2(0.209, 0.878)
const FAR_HIP := Vector2(0.91, 0.865)
const HIP_CAP := Vector2(0.385, 0.506)
const THIGH_HIP := Vector2(0.467, 0.135)
const THIGH_KNEE := Vector2(0.654, 0.879)
const SHIN_KNEE := Vector2(0.55, 0.094)
const SHIN_AXLE := Vector2(0.579, 0.915)

class Pose:
	var foot: Vector2
	var torso: Vector2
	var head: Vector2
	var eyes: PackedVector2Array
	var near_boot: Vector3
	var far_boot: Vector3
	var torso_angle: float
	var head_angle: float
	var swing: float
	var tail_angle: float
	var step: int
	var unit: float

var texture: ImageTexture
var joints: ImageTexture

func _init() -> void:
	texture = load_atlas(ATLAS)
	joints = load_atlas(JOINT_ATLAS)

func load_atlas(path: String) -> ImageTexture:
	var data := Image.new()
	if data.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		push_error("Patchwork Titan atlas is missing or unreadable: " + path)
		return null
	return ImageTexture.create_from_image(data)

static func boots(phase: float, near: bool, grounded: bool, velocity: float) -> Vector3:
	var offset := -43.0 if near else 32.0
	if not grounded:
		var reach := smoothstep(-50.0, 420.0, velocity)
		var lift := lerpf(36.0 if near else 22.0, 3.0 if near else 15.0, reach)
		return Vector3(offset + lerpf(-6.0, 16.0, reach), -lift, lerpf(-0.28 if near else 0.14, 0.04, reach))
	var stride := fposmod(phase + (0.0 if near else 0.5), 1.0)
	var front := STEP_LENGTH * STANCE * 0.5
	if stride < STANCE:
		return Vector3(offset + front - stride * STEP_LENGTH, 0.0, 0.0)
	var swing := (stride - STANCE) / (1.0 - STANCE)
	# Match the planted foot's horizontal speed at both ends of the swing.
	var support_tangent := STEP_LENGTH * (1.0 - STANCE) * swing * (1.0 - swing) * (1.0 - 2.0 * swing)
	var travel := lerpf(-front, front, smoothstep(0.0, 1.0, swing)) - support_tangent
	var arc := sin(swing * PI)
	return Vector3(offset + travel, -26.0 * arc * arc, 0.19 * sin(swing * TAU) * arc)

static func socket(pose: Pose, uv: Vector2) -> Vector2:
	return pose.torso + ((uv - TORSO_PIVOT) * TORSO_SIZE * pose.unit).rotated(pose.torso_angle)

static func sample(foot: Vector2, distance: float, velocity: float, landing: float, grounded: bool, unit := 1.0) -> Pose:
	var pose := Pose.new()
	var cycle := distance / (STEP_LENGTH * unit)
	var swing := sin(cycle * TAU)
	var contact_phase := fposmod(cycle * 2.0, 1.0)
	var hit := smoothstep(0.0, 0.18, contact_phase) * (1.0 - smoothstep(0.18, 0.47, contact_phase))
	var compression := 14.0 * smoothstep(0, 0.20, landing) + 4.0 * hit if grounded else 0.0
	pose.unit = unit
	pose.foot = foot
	pose.step = floori(cycle * 2.0)
	pose.swing = swing if grounded else 0.50
	pose.torso = foot + Vector2(7.0 + 2.8 * swing, -130.0 + compression) * unit
	pose.torso_angle = 0.040 + 0.033 * swing + 0.10 * smoothstep(0.0, 0.2, landing)
	pose.tail_angle = pose.torso_angle - 0.075 + 0.09 * cos(cycle * TAU - 0.8)
	pose.head_angle = pose.torso_angle - 0.044 + 0.017 * cos(cycle * TAU - 0.8)
	pose.head = socket(pose, NECK)
	pose.near_boot = boots(cycle, true, grounded, velocity)
	pose.far_boot = boots(cycle, false, grounded, velocity)
	for eye: Vector2 in EYES:
		pose.eyes.append(pose.head + ((eye - HEAD_PIVOT) * HEAD_SIZE * unit).rotated(pose.head_angle))
	return pose

func part(canvas: Node2D, index: int, point: Vector2, size: Vector2, pivot: Vector2, angle: float, tint: Color) -> void:
	var atlas := joints if index >= HIP else texture
	if atlas == null:
		return
	canvas.draw_set_transform(point, angle)
	canvas.draw_texture_rect_region(atlas, Rect2(-size * pivot, size), REGIONS[index], tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint(canvas: Node2D, pose: Pose, alpha: float, flash: float, separation := 0.0) -> void:
	var unit := pose.unit
	var lit := Color.WHITE.lerp(Color("ffc2f5"), flash)
	lit.a = alpha
	var far := lit * Color("b0a2c7")
	var split := separation * unit
	var far_hip := socket(pose, FAR_HIP) + Vector2(31, 13) * split
	var near_hip := socket(pose, NEAR_HIP) + Vector2(-23, 13) * split
	part(canvas, TAIL, socket(pose, Vector2(0.19, 0.83)) + Vector2(-52, 16) * split,
		Vector2(177, 85) * unit, Vector2(0.90, 0.49), pose.tail_angle - split * 0.20, far)
	draw_leg(canvas, pose, far_hip, false, far, split)
	part(canvas, ARM, socket(pose, Vector2(0.80, 0.37)) + Vector2(61, -33) * split,
		Vector2(124, 96) * unit, Vector2(0.27, 0.24), -0.20 - pose.swing * 0.28 + split * 0.17, far)
	part(canvas, TORSO, pose.torso, TORSO_SIZE * unit, TORSO_PIVOT, pose.torso_angle, lit)
	part(canvas, HIP, far_hip, Vector2(23, 47) * unit, HIP_CAP, pose.torso_angle + 0.57, far)
	draw_leg(canvas, pose, near_hip, true, lit, split)
	part(canvas, HIP, near_hip, Vector2(41, 49) * unit, HIP_CAP, pose.torso_angle - 0.54, lit)
	part(canvas, ARM, socket(pose, Vector2(0.39, 0.34)) + Vector2(-53, -14) * split,
		Vector2(139, 107) * unit, Vector2(0.27, 0.24), 0.09 + pose.swing * 0.32 - split * 0.17, lit)
	part(canvas, HEAD, pose.head + Vector2(15, -84) * split, HEAD_SIZE * unit, HEAD_PIVOT,
		pose.head_angle - split * 0.13, lit)

func draw_leg(canvas: Node2D, pose: Pose, hip: Vector2, near: bool, tint: Color, split: float) -> void:
	var motion := pose.near_boot if near else pose.far_boot
	var unit := pose.unit
	var sole := pose.foot + Vector2(motion.x, motion.y) * unit + Vector2(-32 if near else 32, 32) * split
	# Fit the shin to the axle drawn on the boot, including when the boot tilts.
	var ankle := sole + ((BOOT_AXLE - BOOT_SOLE) * BOOT_SIZE * unit).rotated(motion.z)
	var delta := ankle - hip
	var reach := (53.0 if near else 49.0) * unit
	# Near full extension, keep a small bend instead of locking the joint.
	var bend_squared := reach * reach - delta.length_squared() * 0.25
	var softness := 0.14 * reach * reach
	var bend := sqrt(0.5 * (bend_squared + sqrt(bend_squared * bend_squared + softness * softness)))
	var knee := hip.lerp(ankle, 0.49) + delta.orthogonal().normalized() * bend
	draw_link(canvas, SHIN, knee, ankle, (51.0 if near else 47.0) * unit, SHIN_KNEE, SHIN_AXLE, tint)
	draw_link(canvas, THIGH, hip, knee, (60.0 if near else 55.0) * unit, THIGH_HIP, THIGH_KNEE, tint)
	part(canvas, BOOT, sole, BOOT_SIZE * unit, BOOT_SOLE, motion.z, tint)

func draw_link(canvas: Node2D, index: int, start: Vector2, finish: Vector2,
		width: float, entry: Vector2, exit: Vector2, tint: Color) -> void:
	var aim := finish - start
	var native := exit - entry
	var horizontal := native.x * width
	var vertical := sqrt(maxf(0.01, aim.length_squared() - horizontal * horizontal))
	var size := Vector2(width, vertical / native.y)
	part(canvas, index, start, size, entry, aim.angle() - (native * size).angle(), tint)
