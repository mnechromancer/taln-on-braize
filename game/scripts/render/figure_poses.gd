class_name FigurePoses
extends RefCounted
## How a figure stands, walks and falls (P2-44): twelve numbers a pose, for
## FigurePictures. Thighs, shins, arms and forearms (left, right), head, cloth,
## lean, and how far it is raised as a share of its hip's height.
##
## Angles are radians and forward is where the figure looks: a thigh or an arm
## at 0 hangs straight down, more is forward and up; a shin or a forearm bends
## from there. The lean tips everything over the hip.

const NUMBERS := 12
const RAISED := 11


static func pose(thigh: Vector2 = Vector2.ZERO, shin: Vector2 = Vector2.ZERO, arm: Vector2 = Vector2.ZERO,
		fore: Vector2 = Vector2.ZERO, head: float = 0.0, cloth: float = 0.0, lean: float = 0.0, raised: float = 0.0) -> PackedFloat32Array:
	return PackedFloat32Array([thigh.x, thigh.y, shin.x, shin.y, arm.x, arm.y, fore.x, fore.y, head, cloth, lean, raised])


static func between(a: PackedFloat32Array, b: PackedFloat32Array, share: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(NUMBERS)
	for i in NUMBERS:
		out[i] = lerpf(a[i], b[i], share)
	return out


## How far a kind of figure swings: thighs and arms, how much the forearms bend
## with it, a hound's wrists, how far it leans.
class Gait:
	var thigh: float
	var arm: float
	var fore: float
	var wrist: float
	var lean: float

	func _init(new_thigh: float = 0.62, new_arm: float = 0.5, new_lean: float = 0.0, new_fore: float = 1.0, new_wrist: float = 0.0) -> void:
		thigh = new_thigh
		arm = new_arm
		lean = new_lean
		fore = new_fore
		wrist = new_wrist

	## Metres in two steps, for legs this long.
	func stride(hip: float) -> float:
		return 4.0 * hip * sin(thigh)


## One whole stride, both legs, in this many poses.
static func stride(gait: Gait, beats: int, share: float = 1.0) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	for i in beats:
		out.append(step(gait, (i + 0.5) / beats * TAU, share))
	return out


## Where it is in a stride (radians), and how much of it (0 stands).
static func step(gait: Gait, a: float, share: float = 1.0) -> PackedFloat32Array:
	var thigh := Vector2.ZERO
	var shin := Vector2.ZERO
	var arm := Vector2.ZERO
	var fore := Vector2.ZERO
	for i in 2:
		var side: float = 1.0 if i == 0 else -1.0
		var swing: float = sin(a) * side
		var lifted: float = maxf(0.0, cos(a) * side)
		var other: float = maxf(0.0, -cos(a) * side)
		thigh[i] = swing * gait.thigh * share
		shin[i] = -(0.1 + 1.1 * lifted) * share
		arm[i] = -swing * gait.arm * share
		fore[i] = (0.25 + 0.35 * maxf(0.0, -swing)) * share * gait.fore - gait.wrist * other * share
	return pose(thigh, shin, arm, fore, 0.0, -(0.32 + 0.08 * sin(a * 2.0)) * share, gait.lean * share, 0.05 * absf(cos(a)) * share)


## The way from one pose into another, this many of them, slower and slower.
static func into(from: PackedFloat32Array, to: PackedFloat32Array, poses: int) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	for i in poses:
		var left: float = 1.0 - (i + 1.0) / poses
		out.append(between(from, to, 1.0 - left * left))
	return out


## From drawn back through a blow (there at once) and back to standing.
static func through(ready: PackedFloat32Array, blow: PackedFloat32Array, stand: PackedFloat32Array, poses: int) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = [between(ready, blow, 0.65)]
	for i in range(1, poses):
		out.append(between(blow, stand, smoothstep(0.35, 1.0, (i + 0.5) / poses)))
	return out


## Breathing: a stand and a little more of it, round.
static func breath(from: PackedFloat32Array, to: PackedFloat32Array, poses: int) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	for i in poses:
		out.append(between(from, to, 0.5 - 0.5 * cos((i + 0.5) / poses * TAU)))
	return out


static func flat(poses: Array[PackedFloat32Array]) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for one in poses:
		out.append_array(one)
	return out
