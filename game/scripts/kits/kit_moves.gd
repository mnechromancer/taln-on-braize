class_name KitMoves
extends RefCounted
## How each blow of his goes (P2-165, spec v2.76), how he draws back and lands, and what
## a blow at him does to him (P2-168, spec v2.79): a
## few poses one after another, and how far he is turned in each. What a blow does is
## there the moment he presses, so none of them draws back first: the first pose is on
## its way already, and most of the time he is in what comes after.

## One pose of a move, up to this share of its time.
class Part:
	var until: float
	var pose: PackedFloat32Array
	## Radians, to his left. The hip turns with him, since his pictures have no waist.
	var turn: float
	var called: StringName

	func _init(new_until: float, new_pose: PackedFloat32Array, new_turn: float = 0.0) -> void:
		until = new_until
		pose = new_pose
		turn = new_turn


static var ALL: Dictionary[StringName, Array] = _name_them({
	# From one side to the other, and he goes with it. The next one comes from there.
	&"cut": [
		Part.new(0.05, FigurePoses.pose(Vector2(0.25, -0.1), Vector2(-0.55, -0.35), Vector2(0.35, 0.55), Vector2(0.6, 0.5), 0.05, 0.1, 0.12, -0.04), -0.85),
		Part.new(0.2, FigurePoses.pose(Vector2(0.75, -0.35), Vector2(-0.8, -0.25), Vector2(-0.75, 1.6), Vector2(0.7, 0.0), 0.12, -0.35, 0.36, -0.09), 0.1),
		Part.new(0.66, FigurePoses.pose(Vector2(0.95, -0.5), Vector2(-1.0, -0.2), Vector2(-1.0, 1.15), Vector2(0.55, 0.75), 0.2, -0.45, 0.44, -0.12), 0.85),
		Part.new(1.0, FigurePoses.pose(Vector2(0.55, -0.25), Vector2(-0.65, -0.2), Vector2(-0.4, 0.55), Vector2(0.6, 0.8), 0.1, -0.15, 0.22, -0.06), 0.4),
	],
	# Out of the string: the bow arm stays, the other hand flies back.
	&"loose": [
		Part.new(0.16, FigurePoses.pose(Vector2(0.3, -0.25), Vector2(-0.35, -0.15), Vector2(1.0, 1.52), Vector2(1.15, 0.05), 0.0, -0.05, 0.02, -0.03), 0.12),
		Part.new(0.55, FigurePoses.pose(Vector2(0.4, -0.3), Vector2(-0.4, -0.15), Vector2(-0.85, 1.68), Vector2(0.75, 0.0), -0.08, 0.15, -0.12, -0.03), -0.35),
		Part.new(1.0, FigurePoses.pose(Vector2(0.2, -0.15), Vector2(-0.25, -0.1), Vector2(-0.2, 1.05), Vector2(0.6, 0.35), 0.0, 0.0, 0.0, -0.02), -0.1),
	],
	# Both hands from the ground up, and what he lifts comes with them.
	&"heave": [
		Part.new(0.14, FigurePoses.pose(Vector2(1.05, 0.65), Vector2(-1.45, -1.3), Vector2(0.75, 0.75), Vector2(0.15, 0.15), 0.35, 0.05, 0.62, -0.26)),
		Part.new(0.5, FigurePoses.pose(Vector2(0.3, -0.05), Vector2(-0.35, -0.15), Vector2(2.35, 2.35), Vector2(0.3, 0.3), -0.3, -0.3, -0.16, 0.03)),
		Part.new(1.0, FigurePoses.pose(Vector2(0.35, 0.1), Vector2(-0.5, -0.3), Vector2(1.55, 1.55), Vector2(0.65, 0.65), 0.0, -0.05, 0.05, -0.03)),
	],
	# That one: an arm out, and it kicks back.
	&"send": [
		Part.new(0.14, FigurePoses.pose(Vector2(0.45, -0.3), Vector2(-0.45, -0.2), Vector2(-0.5, 1.3), Vector2(0.5, 0.55), 0.05, -0.1, 0.2, -0.05), -0.45),
		Part.new(0.5, FigurePoses.pose(Vector2(0.7, -0.45), Vector2(-0.6, -0.15), Vector2(-0.85, 1.62), Vector2(0.6, 0.0), 0.05, -0.3, 0.3, -0.08), 0.35),
		Part.new(1.0, FigurePoses.pose(Vector2(0.4, -0.2), Vector2(-0.4, -0.15), Vector2(-0.35, 1.9), Vector2(0.45, 0.6), -0.05, -0.1, 0.05, -0.04), 0.1),
	],
	# Drawing back for a throw of himself: down onto his legs, then both fists behind him,
	# then as low as he gets.
	&"wind": [
		Part.new(0.3, FigurePoses.pose(Vector2(0.75, 0.35), Vector2(-1.05, -0.85), Vector2(-0.45, -0.3), Vector2(0.75, 0.7), 0.2, -0.1, 0.3, -0.14)),
		Part.new(0.75, FigurePoses.pose(Vector2(0.95, 0.55), Vector2(-1.45, -1.25), Vector2(-0.95, -0.75), Vector2(0.55, 0.45), 0.35, -0.25, 0.5, -0.24)),
		Part.new(1.0, FigurePoses.pose(Vector2(1.3, 0.75), Vector2(-1.85, -1.75), Vector2(-1.35, -1.2), Vector2(0.2, 0.15), 0.6, -0.4, 0.72, -0.37)),
	],
	# Onto one fist and one knee. He looks up, then he gets up.
	&"land": [
		Part.new(0.4, FigurePoses.pose(Vector2(1.45, 0.55), Vector2(-1.75, -1.85), Vector2(-0.85, 1.35), Vector2(0.35, 0.1), 0.6, 0.2, 0.85, -0.42)),
		Part.new(0.72, FigurePoses.pose(Vector2(1.3, 0.35), Vector2(-1.6, -1.6), Vector2(-0.6, 1.15), Vector2(0.45, 0.2), 0.15, 0.1, 0.62, -0.34)),
		Part.new(1.0, FigurePoses.pose(Vector2(0.8, 0.05), Vector2(-1.0, -0.65), Vector2(-0.2, 0.55), Vector2(0.45, 0.45), 0.05, 0.0, 0.3, -0.15)),
	],
	# A blow he feels, from before him: his back gives, his arms come after.
	&"struck": [
		Part.new(0.36, FigurePoses.pose(Vector2(0.45, -0.3), Vector2(-0.75, -0.3), Vector2(0.75, 0.55), Vector2(0.6, 0.9), 0.5, 0.35, -0.36, -0.07)),
		Part.new(0.7, FigurePoses.pose(Vector2(0.5, -0.2), Vector2(-0.8, -0.4), Vector2(0.4, 0.2), Vector2(0.65, 0.8), 0.35, 0.1, -0.12, -0.1)),
		Part.new(1.0, FigurePoses.pose(Vector2(0.3, -0.12), Vector2(-0.45, -0.25), Vector2(0.15, 0.0), Vector2(0.45, 0.55), 0.15, 0.0, 0.08, -0.05)),
	],
	# And from behind him.
	&"struck_behind": [
		Part.new(0.36, FigurePoses.pose(Vector2(0.75, -0.35), Vector2(-0.7, -0.35), Vector2(-0.6, -0.75), Vector2(0.45, 0.35), -0.45, -0.3, 0.5, -0.1)),
		Part.new(0.7, FigurePoses.pose(Vector2(0.7, -0.2), Vector2(-0.85, -0.45), Vector2(0.2, 0.05), Vector2(0.55, 0.6), 0.1, -0.1, 0.4, -0.12)),
		Part.new(1.0, FigurePoses.pose(Vector2(0.35, -0.12), Vector2(-0.45, -0.25), Vector2(0.15, 0.0), Vector2(0.45, 0.55), 0.1, 0.0, 0.16, -0.05)),
	],
	# Down: onto both knees, then over, onto one fist.
	&"down": [
		Part.new(0.06, FigurePoses.pose(Vector2(0.55, 0.1), Vector2(-1.05, -0.8), Vector2(0.65, 0.45), Vector2(0.5, 0.8), 0.45, 0.3, -0.34, -0.14)),
		Part.new(0.2, FigurePoses.pose(Vector2(0.2, 0.1), Vector2(-1.8, -1.7), Vector2(-0.1, -0.2), Vector2(0.25, 0.2), -0.35, 0.1, -0.1, -0.44)),
		Part.new(0.34, FigurePoses.pose(Vector2(0.15, 0.7), Vector2(-1.75, -1.7), Vector2(0.45, 0.25), Vector2(0.3, 0.2), 0.55, 0.25, 0.42, -0.44)),
		Part.new(1.0, FigurePoses.pose(Vector2(0.15, 1.3), Vector2(-1.75, -1.55), Vector2(0.55, 0.65), Vector2(0.25, 0.15), 0.75, 0.35, 0.75, -0.44)),
	],
	# There again, at the Well: he gets up from where he was.
	&"back": [
		Part.new(0.4, FigurePoses.pose(Vector2(0.15, 1.3), Vector2(-1.75, -1.55), Vector2(0.35, 0.95), Vector2(0.25, 0.45), 0.6, 0.25, 0.55, -0.42)),
		Part.new(0.72, FigurePoses.pose(Vector2(-0.05, 1.05), Vector2(-1.2, -1.15), Vector2(0.1, 0.6), Vector2(0.4, 0.6), 0.1, 0.1, 0.42, -0.26)),
		Part.new(1.0, FigurePoses.pose(Vector2(0.0, 0.45), Vector2(-0.35, -0.55), Vector2(0.0, 0.2), Vector2(0.35, 0.45), -0.1, 0.0, 0.16, -0.07)),
	],
	# Whoever is to get up, or a wall: down for it, and up with it, and there it stays.
	&"raise": [
		Part.new(0.2, FigurePoses.pose(Vector2(1.15, 0.75), Vector2(-1.6, -1.45), Vector2(0.55, 0.55), Vector2(0.35, 0.35), 0.4, 0.05, 0.55, -0.3)),
		Part.new(0.75, FigurePoses.pose(Vector2(0.25, 0.0), Vector2(-0.35, -0.2), Vector2(2.5, 2.5), Vector2(0.35, 0.35), -0.35, -0.25, -0.12, 0.02)),
		Part.new(1.0, FigurePoses.pose(Vector2(0.35, 0.1), Vector2(-0.55, -0.35), Vector2(1.7, 1.7), Vector2(0.8, 0.8), 0.0, 0.0, 0.05, -0.04)),
	],
})


## Where it is at this share of its time.
static func at(move: StringName, share: float) -> Part:
	var keys: Array = ALL[move]
	for key: Part in keys:
		if share < key.until:
			return key
	return keys[-1]


## The same with the other hand.
static func mirrored(pose: PackedFloat32Array) -> PackedFloat32Array:
	var out: PackedFloat32Array = pose.duplicate()
	for i in range(0, 8, 2):
		out[i] = pose[i + 1]
		out[i + 1] = pose[i]
	return out


static func _name_them(all: Dictionary) -> Dictionary[StringName, Array]:
	var out: Dictionary[StringName, Array] = {}
	for move: StringName in all:
		for i: int in all[move].size():
			(all[move][i] as Part).called = StringName("%s.%d" % [move, i])
		out[move] = all[move]
	return out
