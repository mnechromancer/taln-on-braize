class_name KitScreen
extends Node
## Counts what is in the way on the screen of a four-kit run (P2-82): stone before
## him or before the camera, the HUD on him, and parts of the HUD on each other.
## It looks at the run from outside and changes nothing. The window has to have a
## size people play in, so the bot's runner gives it one.

## Seconds between two looks.
const EVERY := 0.1
## Of the places looked at on him, how many have to be hidden before he counts as hidden.
const HIDDEN := 0.6
## Stone nearer than he is over so much of the picture is a wall in his face.
const FACE := 0.4
## A share of him, and of what lies on something else, that counts.
const COVERED := 0.35
const TOUCHES := 0.12

var run: KitRun
var looks: int = 0
var hidden: int = 0
var face: int = 0
var inside: int = 0
## How often each part of the HUD lay on more than COVERED of him, and how often any did.
var on_him: Dictionary[String, int] = {}
var covered: int = 0
## How often one part lay on another.
var on_each: Dictionary[String, int] = {}
var worst: Dictionary[String, String] = {}
## What is drawn before him, by the node it belongs to: the ray goes by what is
## drawn, since a thing's body for the physics may be smaller.
var drawn: Dictionary[String, int] = {}
var _wait: float = 0.0
## The pieces of stone near him: [node, its triangles, its place, its box, what it is called].
var _stones: Array[Array] = []
var _meshes: Dictionary[Mesh, TriangleMesh] = {}


func set_up(of: KitRun) -> void:
	run = of
	process_priority = 1000


func _process(delta: float) -> void:
	_wait -= KitClock.real_delta(delta)
	if run.over or run.hand == null or get_tree().paused or _wait > 0.0 or run.taln().state == KitTaln.State.DOWN:
		return
	_wait = EVERY
	var cam: KitCamera = run.camera()
	if cam.view != KitCamera.View.BEHIND or cam.far_share > 0.0:
		return
	looks += 1
	if cam.sight_share <= 0.0:
		_look_at_him(cam)
	_look_at_hud()


func _look_at_him(cam: KitCamera) -> void:
	var from: Vector3 = cam.view_camera().global_position
	var foot: Vector3 = run.taln().get_global_transform_interpolated().origin
	var right: Vector3 = cam.view_camera().global_basis.x
	var gone: int = 0
	var by: Dictionary[String, int] = {}
	_find_stones(from, foot)
	var places: Array[Vector3] = [Vector3(0.0, 1.7, 0.0), Vector3(0.0, 1.2, 0.0), Vector3(0.0, 0.7, 0.0),
			Vector3(0.0, 1.35, 0.0) + right * 0.35, Vector3(0.0, 1.35, 0.0) - right * 0.35]
	for at in places:
		var what: String = _drawn_on(from, foot + at)
		if not what.is_empty():
			gone += 1
			by[what] = by.get(what, 0) + 1
	if gone >= places.size() * HIDDEN:
		hidden += 1
		_note("hidden")
		by.sort()
		var most: String = by.keys().reduce(func(a: String, b: String) -> String: return a if by[a] >= by[b] else b)
		drawn[most] = drawn.get(most, 0) + 1
	var size: Vector2 = cam.get_viewport().get_visible_rect().size
	var near: int = 0
	var to_him: float = from.distance_to(foot + Vector3.UP * 1.2) - 0.5
	for x in 9:
		for y in 5:
			var on: Vector2 = Vector2((x + 0.5) / 9.0, (y + 0.5) / 5.0) * size
			var dir: Vector3 = cam.view_camera().project_ray_normal(on)
			if not _drawn_on(from, from + dir * to_him).is_empty():
				near += 1
	if near >= 45 * FACE:
		face += 1
		_note("face")
	var point := PhysicsPointQueryParameters3D.new()
	point.position = from
	point.collision_mask = KitCamera.SOLID_MASK
	point.exclude = [run.taln().get_rid()]
	if from.y > 0.05 and not cam.get_world_3d().direct_space_state.intersect_point(point, 1).is_empty():
		inside += 1
		_note("inside")
	# What of him is under the HUD, from his feet to his head.
	var lens: Camera3D = cam.view_camera()
	if lens.is_position_behind(foot):
		return
	var top: Vector2 = lens.unproject_position(foot + Vector3.UP * 1.9)
	var low: Vector2 = lens.unproject_position(foot)
	var wide: float = absf(low.y - top.y) * 0.4
	var him := Rect2(minf(top.x, low.x) - wide * 0.5, top.y, wide + absf(top.x - low.x), low.y - top.y).intersection(Rect2(Vector2.ZERO, size))
	if not him.has_area():
		return
	var parts: Dictionary[String, Array] = _parts()
	var all: float = 0.0
	for part in parts:
		var share: float = 0.0
		for rect: Rect2 in parts[part]:
			share += him.intersection(rect).get_area() / him.get_area()
		all += share
		if share > COVERED:
			on_him[part] = on_him.get(part, 0) + 1
	if all > COVERED:
		covered += 1


## Which piece of stone is drawn between two places; empty for none.
func _drawn_on(from: Vector3, to: Vector3) -> String:
	for one in _stones:
		var box: AABB = one[3]
		if not box.intersects_segment(from, to):
			continue
		var back: Transform3D = (one[2] as Transform3D).affine_inverse()
		if not (one[1] as TriangleMesh).intersect_segment(back * from, back * to).is_empty():
			return one[4]
	return ""


## All stone near enough to matter, but the ground and what he raised himself:
## the shader cuts that down.
func _find_stones(from: Vector3, foot: Vector3) -> void:
	_stones.clear()
	var near := AABB(from, Vector3.ZERO).expand(foot).expand(foot + Vector3.UP * 2.0).grow(from.distance_to(foot))
	for node: Node in run.find_children("*", "GeometryInstance3D", true, false):
		var one: GeometryInstance3D = node
		var many: MultiMesh = (one as MultiMeshInstance3D).multimesh if one is MultiMeshInstance3D else null
		var mesh: Mesh = many.mesh if many else (one as MeshInstance3D).mesh if one is MeshInstance3D else null
		if mesh == null or not one.is_visible_in_tree() or not (one.global_transform * one.get_aabb()).intersects(near):
			continue
		var material: ShaderMaterial = one.material_override as ShaderMaterial
		if material == null and one is MeshInstance3D and mesh.get_surface_count() > 0:
			material = (one as MeshInstance3D).get_active_material(0) as ShaderMaterial
		if material == null or material.shader.resource_path != "res://shaders/kit_stone.gdshader" \
				or material.get_shader_parameter("seams") == true or material.get_shader_parameter("raised_by_him"):
			continue
		if not _meshes.has(mesh):
			_meshes[mesh] = mesh.generate_triangle_mesh()
		if _meshes[mesh] == null:
			continue
		var called: String = String(run.get_path_to(one)).get_slice("/", 0) + "/" + String(one.name).rstrip("0123456789").left(18)
		for i in many.instance_count if many else 1:
			var at: Transform3D = one.global_transform * (many.get_instance_transform(i) if many else Transform3D.IDENTITY)
			var box: AABB = at * mesh.get_aabb()
			if box.intersects(near):
				_stones.append([one, _meshes[mesh], at, box, called])


func _look_at_hud() -> void:
	var parts: Dictionary[String, Array] = _parts()
	var names: Array = parts.keys()
	for i in names.size():
		for j in range(i + 1, names.size()):
			var most: float = 0.0
			for a: Rect2 in parts[names[i]]:
				for b: Rect2 in parts[names[j]]:
					most = maxf(most, a.intersection(b).get_area() / maxf(minf(a.get_area(), b.get_area()), 1.0))
			if most > TOUCHES:
				var both: String = "%s on %s" % [names[i], names[j]]
				on_each[both] = on_each.get(both, 0) + 1
				_note(both)


## Where each part of the HUD is that shows now, in the canvas's own places.
func _parts() -> Dictionary[String, Array]:
	var hud: KitHud = run.get_node(^"KitHud")
	var parts: Dictionary[String, Array] = {}
	var add := func(called: String, one: Control) -> void:
		if one.is_visible_in_tree() and one.modulate.a > 0.2 and one.get_global_rect().has_area():
			(parts.get_or_add(called, []) as Array).append(one.get_global_rect())
	for bar: StringName in hud._bars:
		add.call("bars", hud._bars[bar].cell)
	add.call("aim", hud._aim)
	if hud._without.visible:
		for one: Control in hud._without.get_children():
			add.call("bars", one)
	add.call("bars", hud._past.cell)
	for bar in hud._elites:
		add.call("elite", bar.cell)
	add.call("talk", hud._talk)
	for button in hud._slots:
		add.call("slots", hud._slots[button].box)
	add.call("health", hud._health.back)
	for button in hud._ways_out:
		add.call("health", hud._ways_out[button].box)
	for cell in hud._kits:
		add.call("kits", cell.box)
	add.call("card", hud._card)
	add.call("map", hud._map)
	if not hud._line.text.is_empty() and hud._line.modulate.a > 0.2:
		add.call("line", hud._line)
	if hud._warning.visible:
		add.call("warning", hud._warning)
	if not hud._hint.text.is_empty():
		add.call("hint", hud._hint)
	for one in hud._pops:
		if one.left > 0.0 and (one.label as Label).modulate.a > 0.2:
			add.call("pop", one.label)
	for mark: KitPointer in [hud._mark, hud._pointer]:
		if mark.is_visible_in_tree() and mark.modulate.a > 0.2:
			var ring := Vector2.ONE * KitPointer.RADIUS
			(parts.get_or_add("mark", []) as Array).append(Rect2(mark._at - ring, ring * 2.0))
			if not mark._far.text.is_empty():
				(parts.mark as Array).append(mark._far.get_global_rect().grow_individual(-18.0, -3.0, -18.0, -3.0))
	return parts


## The first time and place of each thing, for a look at it.
func _note(what: String) -> void:
	if not worst.has(what):
		worst[what] = "%d s at %.0f, %.0f" % [Cycle.director().play_time, run.taln().global_position.x, run.taln().global_position.z]


func line() -> String:
	var share := func(count: int) -> String: return "%.1f" % (100.0 * count / maxf(looks, 1.0))
	var him: Array[String] = []
	for part in on_him:
		him.append("%s %s" % [part, share.call(on_him[part])])
	var what: Array[String] = []
	for one in drawn:
		what.append("%s %s" % [one, share.call(drawn[one])])
	var each: Array[String] = []
	for both in on_each:
		each.append("%s %s (%s)" % [both, share.call(on_each[both]), worst[both]])
	return "      screen, %% of %d looks: he is behind stone %s (%s), a wall in his face %s, the camera in stone %s; the HUD on him %s (%s)\n      on each other: %s" % [
			looks, share.call(hidden), ", ".join(what), share.call(face), share.call(inside), share.call(covered), ", ".join(him), ", ".join(each)]
