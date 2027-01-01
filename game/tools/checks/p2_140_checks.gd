extends "res://tools/checks/p2_41_base.gd"
## P2-140 (spec v2.54): the Well has a body. Nine stones stand round it with its light in
## them, of the kind its map has, and one goes dark for each ninth that is gone: first the
## one on the side they came in on. All of them one after the other where all of it goes at
## once, none before a run has begun, and as many as should be where a run begins with less.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_140_checks.gd

const MODEL := "res://art/models/kit_well.glb"
const KINDS: Array[String] = ["Slab", "Horn", "Stump"]
const BUDGET := 5200
## From the middle to where they stand, and how high the highest may be.
const RING := 4.35
const HIGH := 4.0

var well: KitWell


func _run() -> void:
	root.size = Vector2i(1280, 720)
	_check_model()
	_check_maps()
	await _check_start()
	await _check_ninths()
	await _check_at_once()
	await _check_less()
	await _check_town()
	await _check_off()
	print("\nMANUAL  Whether he sees from far off how the Well is, and which way they came.")


func _check_model() -> void:
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	var tris: int = 0
	var wrong: Array[String] = []
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in node.mesh.get_surface_count():
			var arrays: Array = node.mesh.surface_get_arrays(surface)
			tris += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			if not String(node.mesh.surface_get_material(surface).resource_name) in ["Well_Stone", "Well_Light"]:
				wrong.append(String(node.name))
	_check("Model: its triangles", tris <= BUDGET, "%d of %d" % [tris, BUDGET])
	_check("Model: stone and light, nothing else", wrong.is_empty(), "%s" % [wrong])
	for kind in KINDS:
		var far: float = 0.0
		var high: float = 0.0
		var lights: int = 0
		for i in KitWell.MANY:
			var node: MeshInstance3D = model.find_child("%s%d" % [kind, i + 1], true, false)
			far = maxf(far, absf(Vector2(node.position.x, node.position.z).length() - RING))
			high = maxf(high, node.mesh.get_aabb().end.y)
			lights += int(node.mesh.get_surface_count() == 2)
		_check("Model: nine of %s round the pool, each with its light, none over his head by much" % kind.to_lower(), far < 0.05 and high < HIGH and lights == KitWell.MANY and model.find_child(kind + "Rim", true, false) != null,
				"%.2f high" % high)
	model.free()


func _check_maps() -> void:
	var used: Array[String] = []
	var wrong: Array[String] = []
	for file in DirAccess.get_files_at("res://data/map/kits/lands"):
		var land: KitLand = load("res://data/map/kits/lands/" + file.trim_suffix(".remap"))
		if not String(land.well) in KINDS:
			wrong.append(file)
		elif not String(land.well) in used:
			used.append(String(land.well))
	_check("Maps: each has one of the three, and all three are somewhere", wrong.is_empty() and used.size() == KINDS.size(), "%s %s" % [used, wrong])


func _check_start() -> void:
	paused = false
	run = (load(RUN) as PackedScene).instantiate()
	root.add_child(run)
	well = run.get_node(^"KitWell")
	for i in 40:
		await process_frame
	_check("Start: nothing goes dark before a run has begun", well.lit() == KitWell.MANY, "%d" % well.lit())
	_check("Start: nobody runs into them", well.find_children("*", "CollisionObject3D", true, false).is_empty(), "")


func _begin(kit: StringName = &"meteor") -> void:
	await _fresh(kit)
	well = run.get_node(^"KitWell")
	await _ticks(3)


func _to(share: float, from: Vector3) -> void:
	run.got_in_at = run.well_at() + from
	run.well_health = run.tuning.well_health * share


func _check_ninths() -> void:
	await _begin()
	var all: Array[KitWell.Stone] = well.stones
	_check("Ninths: nine of them with their light", all.size() == 9 and well.lit() == 9 and all.all(func(one: KitWell.Stone) -> bool: return one.light != null and one.stone != null), "")
	_to(0.95, Vector3(0, 0, -6))
	await _seconds(1.0)
	_check("Ninths: a little less is all nine still", well.lit() == 9, "%d" % well.lit())
	_to(0.85, Vector3(0, 0, -6))
	await _ticks(2)
	_check("Ninths: one goes where a ninth is gone", well.lit() == 8, "%d" % well.lit())
	_check("Ninths: the first time somebody says what that means", _says_so() == 1, "%d" % _says_so())
	var first: KitWell.Stone = all.filter(func(one: KitWell.Stone) -> bool: return one.dark >= 0.0)[0]
	var nearest: bool = all.all(func(one: KitWell.Stone) -> bool:
		return one == first or first.rest.origin.distance_to(Vector3(0, 0, -6)) <= one.rest.origin.distance_to(Vector3(0, 0, -6)) + 0.01)
	_check("Ninths: the one on the side they came in on", nearest and first.rest.origin.z < 0.0, "%s" % first.rest.origin)
	_check("Ninths: it burns before it is dark", first.light.get_shader_parameter("left") == 1.0, "")
	await _seconds(2.5)
	var out := Vector3(first.rest.origin.x, 0.0, first.rest.origin.z).normalized()
	_check("Ninths: he hears it once", run.sounds.heard.get(&"light_out", 0) == 1, "%d" % run.sounds.heard.get(&"light_out", 0))
	_check("Ninths: then nothing is left of it", first.light.get_shader_parameter("left") == 0.0, "")
	_check("Ninths: it leans outward and stands lower", first.node.transform.basis.y.dot(out) > first.rest.basis.y.dot(out) + 0.1 and first.node.position.y < first.rest.origin.y - 0.2, "%s" % first.node.transform.basis.y)
	_check("Ninths: its stone is darker than the others", (first.stone.get_shader_parameter("base") as Color).v < (all.filter(func(one: KitWell.Stone) -> bool: return one != first)[0].stone.get_shader_parameter("base") as Color).v, "")
	_check("Ninths: and the Well's own light doesn't reach it any more", first.node.layers == KitWell.UNLIT and well._light.light_cull_mask & KitWell.UNLIT == 0 and well._pool.light_cull_mask & KitWell.UNLIT == 0, "%d" % first.node.layers)
	_to(0.72, Vector3(6, 0, 0))
	await _seconds(1.0)
	var second: Array[KitWell.Stone] = all.filter(func(one: KitWell.Stone) -> bool: return one.dark >= 0.0 and one != first)
	_check("Ninths: the next one on the other side they come from", second.size() == 1 and second[0].rest.origin.x > 3.0, "%d" % second.size())
	_check("Ninths: only the first time", _says_so() == 1 and not Meta.state().know_kit_hint(&"well_stone"), "%d" % _says_so())
	# As it comes in a run: somebody walks in.
	var before: float = run.well_health
	var at: Vector3 = run.well_at() + Vector3(-run.tuning.well_radius * 0.6, 0.2, 0.0)
	run.send(load("res://data/swarm/kits/kit_walker.tres"), at)
	await _seconds(0.5)
	_check("Ninths: whoever walks in says from where", run.well_health < before and run.got_in_at.x < run.well_at().x - 0.5, "%s" % run.got_in_at)


## How often that card is there or waits.
func _says_so() -> int:
	var hud: KitHud = run.get_node(^"KitHud")
	var line: String = KitText.WELL_STONE_CARD[1]
	return int(hud._card.visible and hud._card_line.text == line) + hud._cards.filter(func(one: Array) -> bool: return one[1] == line).size()


func _check_at_once() -> void:
	await _begin()
	_to(0.2, Vector3(0, 0, -6))
	await _ticks(2)
	var soon: int = well.lit()
	await _seconds(KitWell.tuning.gap * 8.0 + 0.2)
	_check("At once: one after the other", soon == 8 and well.lit() == 2, "%d, then %d" % [soon, well.lit()])
	run.well_health = 0.0
	run._end(Cycle.Outcome.CLOSED)
	await _seconds(1.0)
	_check("At once: none when the Well is dark", well.lit() == 0, "%d" % well.lit())


func _check_less() -> void:
	await _begin()
	run.well_health = run.tuning.well_health * 0.5
	well.set_as_is()
	_check("Less: a run that begins with half of it has five", well.lit() == 5 and well.stones.all(func(one: KitWell.Stone) -> bool: return one.dark < 0.0 or one.light.get_shader_parameter("left") == 0.0), "%d" % well.lit())
	await _seconds(0.5)
	_check("Less: and nothing more happens to them", well.lit() == 5, "")
	run.well_health = run.tuning.well_health
	well.set_as_is()
	_check("Less: all nine again for a new run", well.lit() == 9 and well.stones.all(func(one: KitWell.Stone) -> bool: return one.node.transform == one.rest and one.node.layers == 1 and one.light.get_shader_parameter("left") == 1.0), "")


func _check_town() -> void:
	var station: KitStation = load("res://data/map/kits/stations/eleven.tres")
	run.queue_free()
	await process_frame
	paused = false
	run = (load(KitMapLayout.scene_of(station.map)) as PackedScene).instantiate()
	root.add_child(run)
	await process_frame
	well = run.get_node(^"KitWell")
	_check("Town: no stones round a town", well.stones.is_empty(), "")


func _check_off() -> void:
	KitWell.tuning.on = false
	await _begin()
	_check("Off: nine plain blocks, as before", well.stones.is_empty() and well.get_child_count() >= 9, "")
	_to(0.3, Vector3.ZERO)
	await _seconds(0.5)
	_check("Off: and nothing goes wrong with less of it", well.lit() == 0, "")
	KitWell.tuning.on = true
