class_name KitTally
extends Node3D
## The wall he makes his marks on (P2-56, spec v1.71): one for each run at a
## station, in fives, as he has made them for longer than he knows. The bright
## ones are this player's. On the wall beside it there are as many, and they
## lean the other way. They only show.

## Rows on the wall, and metres from one mark to the next and from row to row.
const ROWS := 5
const APART := 0.2
const FIVES := 0.42
const ROW_HIGH := 0.56
const LOW := 0.45
const MARK := Vector3(0.06, 0.42, 0.06)
## The columns of a wall stand out this far: his is hewn flat before them.
const OUT := 1.5
const SLAB := Vector3(1.2, 3.7, 0.7)

var run: KitRun
## Marks on his wall that are this player's, as last drawn.
var bright: int = 0

var _mine: MultiMeshInstance3D
var _old: MultiMeshInstance3D
var _others: MultiMeshInstance3D
## The one he is making now (KitMarch).
var _fresh: MultiMeshInstance3D


func _init(of: KitRun) -> void:
	name = "KitTally"
	run = of


func _ready() -> void:
	_old = _sheet(KitLook.PALETTE.color(&"ground_mid").lerp(KitLook.PALETTE.color(&"bone"), 0.45))
	_mine = _sheet(KitLook.PALETTE.color(&"honor"))
	_others = _sheet(KitLook.PALETTE.color(&"ground_mid"))
	_fresh = _sheet(KitLook.PALETTE.color(&"honor"))
	_fresh.material_override = KitLook.glow(KitLook.PALETTE.color(&"honor"))
	for at: Vector2 in [run.layout.tally_at, run.layout.others_at]:
		var slab := MeshInstance3D.new()
		slab.mesh = KitLook.box(Vector3(run.layout.tally_wide + SLAB.x, SLAB.y, SLAB.z))
		slab.material_override = KitLook.stone(KitLook.PALETTE.color(&"ground_base"), KitLook.PALETTE.color(&"ground_mid"), 0.8)
		add_child(slab)
		slab.global_position = Vector3(at.x, SLAB.y * 0.5 - 0.05, at.y + OUT - SLAB.z * 0.5)
	draw()
	run.ended.connect(func(_outcome: Cycle.Outcome) -> void: draw.call_deferred())


## How many go on a wall.
func room() -> int:
	return _per_row() * ROWS


func _per_row() -> int:
	return floori(run.layout.tally_wide / (APART * 4.0 + FIVES)) * 5


## The last ones are the player's: the wall is full, and he goes over the oldest.
## fresh: he has just made the last of them.
func draw(fresh: bool = false) -> void:
	bright = mini(Meta.state().station_marks, room())
	var all: Array[Transform3D] = _places(run.layout.tally_at, 0.09)
	_fill(_old, all.slice(0, all.size() - bright))
	_fill(_mine, all.slice(all.size() - bright))
	_fill(_others, _places(run.layout.others_at, -0.22))
	_fresh.multimesh.instance_count = 0
	if fresh and bright > 0:
		var last: Transform3D = all[all.size() - bright]
		last.basis = last.basis.scaled_local(Vector3(1.6, 1.0, 1.6))
		_fill(_fresh, [last] as Array[Transform3D])


## The middle of the next one.
func next_place() -> Vector3:
	return to_global(_next().origin)


func _next() -> Transform3D:
	var all: Array[Transform3D] = _places(run.layout.tally_at, 0.09)
	return all[maxi(all.size() - bright - 1, 0)]


## The next one, so much of it: from the top down. Says where he strikes.
func show_fresh(share: float) -> Vector3:
	var there: Transform3D = _next()
	var long: Vector3 = there.basis.y * MARK.y
	there.origin += long * (1.0 - share) * 0.5
	there.basis = there.basis.scaled_local(Vector3(1.6, share, 1.6))
	_fill(_fresh, [there] as Array[Transform3D])
	return to_global(there.origin - long * share * 0.5)


func _sheet(color: Color) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = KitLook.box(MARK)
	node.material_override = KitLook.stone(color, color)
	add_child(node)
	return node


func _fill(node: MultiMeshInstance3D, at: Array[Transform3D]) -> void:
	node.multimesh.instance_count = at.size()
	for i in at.size():
		node.multimesh.set_instance_transform(i, at[i])


## Fives from left to right, the fifth across the four, row under row.
func _places(middle: Vector2, lean: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var per: int = _per_row()
	var group: float = APART * 4.0 + FIVES
	var rng := RandomNumberGenerator.new()
	rng.seed = roundi(middle.x * 10.0)
	for row in ROWS:
		for i in per:
			var five: int = i / 5
			var n: int = i % 5
			var x: float = middle.x - run.layout.tally_wide * 0.5 + five * group + 0.2
			var y: float = LOW + (ROWS - 1 - row) * ROW_HIGH + MARK.y * 0.5
			var turned: float = lean + rng.randf_range(-0.07, 0.07)
			var long: float = rng.randf_range(0.85, 1.1)
			if n < 4:
				x += n * APART
			else:
				# Across the other four.
				x += APART * 1.5
				turned = signf(lean) * 1.12
				long = 2.0
			out.append(Transform3D(Basis(Vector3.BACK, -turned).scaled_local(Vector3(1.0, long, 1.0)), Vector3(x, y, middle.y + OUT + 0.01)))
	return out
