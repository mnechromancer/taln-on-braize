class_name KitRubble
extends RefCounted
## Parts of a body of stone that nothing holds up any more (P2-48, shared since
## P2-63): each is thrown out a little, falls, bounces once and lies still. Used
## by the Thunderclast (KitClast) and a Fortress (KitFort). Looks only.

const GRAVITY := 18.0

## What falls: {node, going, spin, wait, low}.
var pieces: Array[Dictionary] = []
## How far they have gone into the ground (m).
var sunk: float = 0.0


## It goes its own way from now on, out from this middle.
func let_go(part: MeshInstance3D, from: Vector3, rng: RandomNumberGenerator) -> void:
	var there: Transform3D = part.global_transform
	part.top_level = true
	part.global_transform = there
	var out: Vector3 = there * part.mesh.get_aabb().get_center() - from
	out.y = 0.0
	var size: Vector3 = part.mesh.get_aabb().size
	pieces.append({"node": part, "going": out.normalized() * rng.randf_range(0.6, 2.6) + Vector3.UP * rng.randf_range(0.0, 2.2),
			"spin": Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(-0.8, 0.8), rng.randf_range(-1.6, 1.6)),
			"wait": there.origin.y * 0.02 + rng.randf() * 0.12, "low": minf(size.x, minf(size.y, size.z)) * 0.32})


## Where they hang is the caller's to say again.
func put_back() -> void:
	sunk = 0.0
	for piece: Dictionary in pieces:
		(piece.node as MeshInstance3D).top_level = false
	pieces.clear()


func fall(delta: float) -> void:
	for piece: Dictionary in pieces:
		piece.wait -= delta
		if piece.wait > 0.0:
			continue
		var node: MeshInstance3D = piece.node
		var spin: Vector3 = piece.spin
		var middle: Vector3 = node.global_transform * node.mesh.get_aabb().get_center()
		piece.going.y -= GRAVITY * delta
		var going: Vector3 = piece.going
		if middle.y + going.y * delta < piece.low and going.y < 0.0:
			# Once it bounces, and less each time.
			going = Vector3(going.x * 0.5, -going.y * 0.18 if going.y < -2.5 else 0.0, going.z * 0.5)
			piece.going = going
			piece.spin = spin * 0.35
		var by: Basis = Basis.from_euler(spin * delta)
		node.global_transform = Transform3D(by * node.global_basis, middle + by * (node.global_position - middle) + going * delta)


## All of them so much farther into the ground.
func sink(by: float) -> void:
	sunk += by
	for piece: Dictionary in pieces:
		(piece.node as MeshInstance3D).global_position.y -= by


func show_all(on: bool) -> void:
	for piece: Dictionary in pieces:
		(piece.node as MeshInstance3D).visible = on
