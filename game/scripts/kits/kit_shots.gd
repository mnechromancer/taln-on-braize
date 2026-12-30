class_name KitShots
extends Node3D
## Everything in the air on the four-kit run that isn't Taln (P2-41): stones
## slingers, outposts and towers throw, spores, a summoner's shots. Each one
## leaves a hand, flies its arc, and calls whoever threw it when it lands.

const GRAVITY := 22.0
const MOST := 96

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
			"look": look, "then": then, "mark": null}
	if foe and radius > 0.0:
		shot.mark = mark(to, radius, kit)
	_flying.append(shot)
	return arc[1]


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
			node = KitLook.bit(KitLook.Bit.ORB, color, 0.9)
		&"shot":
			color = KitLook.kit_color(&"summon")
			node = KitLook.bit(KitLook.Bit.ORB, color, 0.36)
		&"tower":
			color = KitLook.kit_color(&"earth")
			node = KitLook.bit(KitLook.Bit.CHIP, color, 0.95)
		_:
			# Black stone that burns inside, in their light.
			node = KitLook.bit(KitLook.Bit.ROCK, KitLook.sides.stone_of_theirs(), 0.95, color)
	node.set_meta(&"look", look)
	if not is_mark:
		# Its scale is the card's: the ribbon's width is in metres.
		var tail: Trail3D = KitLook.trail(color, 0.26 if look == &"shot" else 0.34, 0.3)
		tail.name = "Tail"
		node.add_child(tail)
	add_child(node)
	return node
