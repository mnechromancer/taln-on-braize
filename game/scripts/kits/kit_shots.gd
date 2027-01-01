class_name KitShots
extends Node3D
## Everything in the air on the four-kit run that isn't Taln (P2-41): stones
## slingers, outposts and towers throw, spores, a summoner's shots. Each one
## leaves a hand, flies its arc, and calls whoever threw it when it lands.

const GRAVITY := 22.0
const MOST := 96
## How many ways out from under a stone are tried.
const WAYS_OUT := 12

## Something of theirs is about to come down there.
signal marked(at: Vector3, radius: float)
## One came down here.
signal came_down(look: StringName, at: Vector3, radius: float)

## {node, at, going, to, left, radius, look, then, foe}
var _flying: Array[Dictionary] = []
var _spare: Dictionary[StringName, Array] = {}


## Throws a thing of this look from one place to another. rise: how high over
## the higher end (by itself, more the farther). foe: one of theirs, so it
## shows where it will land. then: called with where it landed. kit: it is one of
## theirs, but goes where he wants it, so its mark has that kit's colour.
func toss(look: StringName, from: Vector3, to: Vector3, radius: float, then: Callable, foe: bool = false,
		rise: float = -1.0, kit: StringName = &"") -> float:
	if _flying.size() >= MOST:
		then.call(to)
		return 0.0
	var arc: Array = lob(from, to, rise)
	var node: Node3D = _take(look)
	node.position = from
	node.reset_physics_interpolation()
	node.visible = true
	_tail(node, true)
	var shot := {"node": node, "at": from, "going": arc[0], "to": to, "left": arc[1], "all": arc[1], "radius": radius,
			"look": look, "then": then, "mark": null, "foe": foe and kit == &""}
	if foe and radius > 0.0:
		shot.mark = mark(to, radius, kit)
	_flying.append(shot)
	return arc[1]


## Lets a thing of this look come straight down onto a place, there in so many seconds.
func drop(look: StringName, from: Vector3, to: Vector3, seconds: float, then: Callable) -> void:
	if _flying.size() >= MOST:
		then.call(to)
		return
	var node: Node3D = _take(look)
	node.position = from
	node.reset_physics_interpolation()
	node.visible = true
	_tail(node, true)
	_flying.append({"node": node, "at": from, "going": (to - from) / seconds, "to": to, "left": seconds, "all": seconds, "radius": 0.0,
			"look": look, "then": then, "mark": null, "foe": false, "straight": true})


## A ring where something of theirs is about to come down, until it is taken
## away again (unmark). With a kit it is his, and nobody has to get out of it.
func mark(at: Vector3, radius: float, kit: StringName = &"") -> Node3D:
	var node: Node3D = _take(&"mark" if kit == &"" else StringName("mark_%s" % kit))
	node.position = at + Vector3.UP * 0.06
	node.scale = Vector3(radius, 1.0, radius)
	node.visible = true
	node.reset_physics_interpolation()
	if kit == &"":
		marked.emit(at, radius)
	return node


## Marked for so long, and gone by itself.
func mark_for(at: Vector3, radius: float, seconds: float) -> void:
	var node: Node3D = mark(at, radius)
	get_tree().create_timer(seconds, false, true).timeout.connect(func() -> void:
		if is_instance_valid(node):
			unmark(node))


func unmark(node: Node3D) -> void:
	node.visible = false
	_spare.get_or_add(node.get_meta(&"look"), []).append(node)


func flying() -> int:
	return _flying.size()


## How many of this look are about to come down that near to it.
func on_their_way(look: StringName, at: Vector3, near: float) -> int:
	var many: int = 0
	for shot: Dictionary in _flying:
		if shot.look == look and Vector2(shot.to.x - at.x, shot.to.z - at.z).length() < near:
			many += 1
	return many


## Where to go from there to be out from under one of theirs that comes down within so
## many seconds, or INF if none does. Not from under one into another.
func clear_of(at: Vector3, more: float, within: float) -> Vector3:
	var near: Array[Dictionary] = _flying.filter(func(shot: Dictionary) -> bool: return shot.foe and shot.left <= within and shot.radius > 0.0)
	var over: int = near.find_custom(func(shot: Dictionary) -> bool: return _is_under(shot, at, more))
	if over < 0:
		return Vector3.INF
	var middle := Vector3(near[over].to.x, 0.0, near[over].to.z)
	var out := Vector3(at.x - middle.x, 0.0, at.z - middle.z)
	var straight: float = atan2(out.z, out.x) if out.length() > 0.1 else 0.0
	var first: Vector3 = Vector3.INF
	# Straight out, or as little to the left or right of that as will do.
	for k in WAYS_OUT:
		var turn: float = straight + ceilf(k * 0.5) * (1.0 if k % 2 == 0 else -1.0) * TAU / WAYS_OUT
		var to: Vector3 = middle + Vector3(cos(turn), 0.0, sin(turn)) * (near[over].radius + more + 0.3)
		if first == Vector3.INF:
			first = to
		if not near.any(func(shot: Dictionary) -> bool: return _is_under(shot, to, more)):
			return to
	return first


static func _is_under(shot: Dictionary, at: Vector3, more: float) -> bool:
	return Vector2(at.x - shot.to.x, at.z - shot.to.z).length() < shot.radius + more


func clear_all() -> void:
	for shot: Dictionary in _flying:
		_put_back(shot)
	_flying.clear()


## [velocity, seconds] to throw something from one place onto another.
static func lob(from: Vector3, to: Vector3, rise: float = -1.0) -> Array:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var over: float = rise if rise >= 0.0 else clampf(flat.length() * 0.22, 1.2, 14.0)
	var apex: float = maxf(from.y, to.y) - from.y + over
	var up: float = sqrt(2.0 * GRAVITY * apex)
	var seconds: float = up / GRAVITY + sqrt(2.0 * maxf(0.01, from.y + apex - to.y) / GRAVITY)
	return [flat / seconds + Vector3.UP * up, seconds]


func _physics_process(delta: float) -> void:
	var down: Array[Dictionary] = []
	for shot: Dictionary in _flying:
		if not shot.get("straight", false):
			shot.going.y -= GRAVITY * delta
		shot.at += shot.going * delta
		shot.left -= delta
		var node: Node3D = shot.node
		node.position = shot.at
		node.rotate_x(delta * 9.0)
		if shot.left <= 0.0:
			down.append(shot)
	for shot: Dictionary in down:
		_flying.erase(shot)
		_put_back(shot)
		came_down.emit(shot.look, shot.to, shot.radius)
		if (shot.then as Callable).is_valid():
			shot.then.call(shot.to)


func _put_back(shot: Dictionary) -> void:
	for node: Variant in [shot.node, shot.mark]:
		if node != null:
			(node as Node3D).visible = false
			_tail(node, false)
			_spare.get_or_add((node as Node3D).get_meta(&"look"), []).append(node)


## The ribbon behind it starts here, or stops.
func _tail(node: Node3D, on: bool) -> void:
	var tail: Trail3D = node.get_node_or_null(^"Tail")
	if tail:
		tail.emitting = on


func _take(look: StringName) -> Node3D:
	var spare: Array = _spare.get_or_add(look, [])
	if not spare.is_empty():
		return spare.pop_back()
	var node: MeshInstance3D
	var color: Color = KitLook.foe_light()
	var is_mark: bool = look.begins_with("mark")
	if is_mark and look != &"mark":
		color = KitLook.kit_color(StringName(look.trim_prefix("mark_")))
	match look:
		_ when is_mark and look != &"mark":
			node = KitLook.ring(0.9, color)
		&"mark":
			node = KitLook.ring(0.9, color)
			var warns: ShaderMaterial = node.material_override
			warns.set_shader_parameter("teeth", 0.4)
			warns.set_shader_parameter("thick", 0.17)
			warns.set_shader_parameter("dark", Color(KitLook.core_of(color), 0.5))
		&"spores":
			color = KitLook.kit_color(&"plague")
			if KitHits.tuning.on:
				# A husk with points all round and the light of it in the middle.
				node = KitLook.bit(KitLook.Bit.ORB, color, 0.36)
				for turned: Vector3 in [Vector3.ZERO, Vector3(PI, 0.4, 0.0)]:
					var husk: MeshInstance3D = KitLook.part(KitHits.burr_of(), KitLook.glow(color.darkened(0.15)), Vector3.ZERO, turned)
					husk.scale = Vector3.ONE * 1.15 / 0.36
					node.add_child(husk)
			else:
				node = KitLook.bit(KitLook.Bit.ORB, color, 0.9)
		&"shot":
			color = KitLook.kit_color(&"summon")
			node = KitLook.bit(KitLook.Bit.ORB, color, 0.36)
		&"tower":
			color = KitLook.kit_color(&"earth")
			node = KitLook.bit(KitLook.Bit.CHIP, color, 0.95)
		&"star":
			# One of Meteor's (KitKnack.STAR): black stone that burns, with a long tail.
			color = KitLook.kit_color(&"meteor")
			node = KitLook.bit(KitLook.Bit.ROCK, KitLook.PALETTE.color(&"bone").darkened(0.6), 1.2, color)
		_:
			# Black stone that burns inside, in their light.
			node = KitLook.bit(KitLook.Bit.ROCK, KitLook.sides.stone_of_theirs(), 0.95, color)
	node.set_meta(&"look", look)
	if not is_mark:
		# Its scale is the card's: the ribbon's width is in metres.
		var tail: Trail3D = KitLook.trail(color, 0.26 if look == &"shot" else 0.9 if look == &"star" else 0.34, 0.3)
		tail.name = "Tail"
		node.add_child(tail)
	add_child(node)
	return node
