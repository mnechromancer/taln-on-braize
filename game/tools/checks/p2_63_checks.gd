extends "res://tools/checks/p2_41_base.gd"
## P2-63 checks: a Fortress's body on the four-kit run (spec v1.78). Its models,
## the nine stones that are its Health, its halves, what is left of it, whom one
## of the nine falls on and the stone the Earthshaper gets from it (spec v1.79).
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_63_checks.gd

const TRIANGLES := 1800


func _run() -> void:
	_check_models()
	await _fresh()
	await _check_whole()
	await _check_worn()
	await _check_down()
	await _check_again()
	await _check_under()
	_check_plain()
	await _check_rocks()
	print("\nMANUAL  How it looks from every view, whole, worn and down.")


func _check_models() -> void:
	var wrong: Array[String] = []
	var most: int = 0
	for rock: StringName in KitFort.KINDS:
		for kind in KitFort.KINDS[rock].size():
			var called: String = "%s %d" % [rock, kind]
			var scene: Node = (KitFort.KINDS[rock][kind] as PackedScene).instantiate()
			var names: Array[String] = []
			var triangles: int = 0
			for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
				var mesh: Mesh = (node as MeshInstance3D).mesh
				names.append(String(node.name))
				triangles += mesh.get_faces().size() / 3
				for i in mesh.get_surface_count():
					if not mesh.surface_get_material(i).resource_name.begins_with("Fort_"):
						wrong.append("%s: %s" % [called, mesh.surface_get_material(i).resource_name])
			scene.free()
			most = maxi(most, triangles)
			var wanted: Array[String] = ["Half1", "Half2", "Core", "Hood", "Stumps", "Crown"]
			for i in KitFoeStone.NINE:
				wanted.append("Stone%d" % (i + 1))
			for part in wanted:
				if not names.has(part):
					wrong.append("%s has no %s" % [called, part])
	_check("Fortress: three kinds of each rock, each with its two halves and nine stones, and no more triangles than it may", wrong.is_empty() and most <= TRIANGLES,
			"%d at most, %s" % [most, wrong])


## Each map's Fortresses are of the rock its Well is of (P2-160), and stand as
## wide, as high and with their eyes where they would anyway.
func _check_rocks() -> void:
	var wrong: Array[String] = []
	var rocks: Array[StringName] = []
	for file in DirAccess.get_files_at("res://data/map/kits"):
		if not file.ends_with(".tres"):
			continue
		var layout := load("res://data/map/kits/" + file) as KitMapLayout
		if layout == null:
			continue
		scene = KitMapLayout.scene_of(layout.id)
		await _fresh(&"meteor", true)
		var rock: StringName = layout.land.well if layout.land else &"Slab"
		for stone in run.outposts:
			if stone.fort is KitRound:
				continue
			if stone.fort.rock != rock or stone.fort.get_parent() == null or not stone.fort.is_visible_in_tree():
				wrong.append("%s: %s" % [layout.id, stone.fort.rock])
			if stone.find_children("*", "", true, false).filter(func(one: Node) -> bool: return one is KitFort and not one.is_queued_for_deletion()).size() != 1:
				wrong.append("%s: more than one body" % layout.id)
			if not rocks.has(rock):
				rocks.append(rock)
	scene = RUN
	_check("Rock: on every map the Fortresses are of the same as the Well's stones, and there are three kinds", wrong.is_empty() and rocks.size() == 3, "%s, %s" % [rocks, ", ".join(wrong)])


func _middle(node: MeshInstance3D) -> Vector3:
	return node.global_transform * node.mesh.get_aabb().get_center()


## How far a part has gone over from where it stood.
func _over(fort: KitFort, called: StringName) -> float:
	return fort.rest[called].basis.get_rotation_quaternion().angle_to(fort.parts[called].basis.get_rotation_quaternion())


func _check_whole() -> void:
	_quiet()
	await _ticks(4)
	var first: KitFort = run.outposts[0].fort
	var second: KitFort = run.outposts[1].fort
	_check("Fortress: whole, with all nine, and two on a map aren't the same kind", run.outposts[0].standing() == 9 and run.outposts[1].standing() == 9
			and first.parts[&"Half1"].mesh != second.parts[&"Half1"].mesh and first.is_visible_in_tree(), "%d, %d" % [run.outposts[0].standing(), run.outposts[1].standing()])
	var stone: KitFoeStone = run.outposts[0]
	stone.open_an_eye(0, 1.0)
	await _ticks(2)
	var gap: float = _middle(first.parts[&"Hood"]).distance_to(stone.eye_at(0))
	_check("Fortress: its eye opens among the rocks made for it", gap < 1.6, "%.2f m from their middle" % gap)


func _check_worn() -> void:
	var stone: KitFoeStone = run.outposts[0]
	var fort: KitFort = stone.fort
	stone.is_shut = false
	var fell: Array[Vector3] = []
	stone.broke.connect(func(at: Vector3) -> void: fell.append(at))
	# Just under a ninth off: they all stand.
	var struck: Vector3 = stone.global_position + Vector3(2.4, 1.0, 0.0)
	stone.hurt(stone.max_hp / 9.0 - 1.0, struck)
	await _ticks(3)
	var before: int = stone.standing()
	stone.hurt(2.0, struck)
	await _seconds(1.4)
	_check("Fortress: a stone falls for each ninth of its Health", before == 9 and stone.standing() == 8, "%d, then %d" % [before, stone.standing()])
	_check("Fortress: the one on the side he struck, and it is said where it came down", fell.size() == 1
			and fell[0].x > stone.global_position.x + 2.5 and fell[0].y < 1.2, "%s" % [fell])
	await _seconds(fort.tuning.lies + fort.tuning.sinks + 0.4)
	var gone: int = fort.parts.values().filter(func(p: MeshInstance3D) -> bool: return not p.visible).size()
	_check("Fortress: what fell doesn't lie on the road for good", gone == 1, "%d gone" % gone)
	var stood: float = _over(fort, &"Half1")
	stone.hurt(stone.max_hp * 0.8, struck)
	await _seconds(2.0)
	_check("Fortress: nearly down, one of nine stands and its halves have gone apart", stone.standing() == 1 and _over(fort, &"Half1") > stood + 0.06
			and _over(fort, &"Half2") > 0.06, "%d, %.2f and %.2f rad" % [stone.standing(), _over(fort, &"Half1"), _over(fort, &"Half2")])


func _check_down() -> void:
	var stone: KitFoeStone = run.outposts[0]
	var fort: KitFort = stone.fort
	var high: float = _middle(fort.parts[&"Half1"]).y
	stone.hurt(1.0e9, stone.global_position)
	await _seconds(2.5)
	var low: float = _middle(fort.parts[&"Half1"]).y
	_check("Fortress: it comes down", stone.is_down and low < high * 0.6 and stone.standing() == 0, "its half from %.1f to %.1f m" % [high, low])
	await _seconds(fort.tuning.ruin + fort.tuning.sinks)
	var left: Array = fort.parts.keys().filter(func(n: StringName) -> bool: return fort.parts[n].visible)
	_check("Fortress: only its stumps are left there", left == [&"Stumps"] and not fort.is_processing(), "%s" % [left])


func _check_again() -> void:
	var stone: KitFoeStone = run.outposts[0]
	var fort: KitFort = stone.fort
	stone.set_up(stone.max_hp, false)
	await _ticks(4)
	var moved: Array = fort.parts.keys().filter(func(n: StringName) -> bool:
		return not fort.parts[n].visible or fort.parts[n].top_level or fort.parts[n].position.distance_to(fort.rest[n].origin) > 0.3)
	_check("Fortress: set up again, it is whole", stone.standing() == 9 and moved.is_empty(), "%d, moved %s" % [stone.standing(), moved])


## What one of the nine does where it comes down, and to his stone.
func _check_under() -> void:
	var stone: KitFoeStone = run.outposts[1]
	var earth: EarthKit = run.earth()
	_quiet()
	earth.stone = 10.0
	var pops: Array[String] = []
	run.popped.connect(func(text: String, _at: Vector3) -> void: pops.append(text))
	stone.set_up(stone.max_hp, false)
	var there: Vector3 = stone.global_position + KitFoeStone.way_of(2) * (stone.radius + KitFoeStone.FORT.lies_out)
	var under: int = _put(run.brute, there)
	var beside: int = _put(run.brute, stone.global_position - KitFoeStone.way_of(2) * (stone.radius + KitFoeStone.FORT.lies_out))
	await _ticks(2)
	var before: float = swarm.get_enemy_hp(under)
	stone.hurt(stone.max_hp / 9.0 + 1.0, stone.global_position + KitFoeStone.way_of(2) * stone.radius)
	var gets: float = earth.stone
	await _seconds(KitFoeStone.FORT.comes_down + 0.1)
	_check("Fortress: what breaks off is stone for the Earthshaper, and he sees how much", gets > 10.0 + earth.tuning.stone_per_ninth - 0.01
			and pops.has(KitText.MORE_STONE % roundi(earth.tuning.stone_per_ninth)), "%.1f, %s" % [gets, pops])
	_check("Fortress: it falls on whoever stands there, and on nobody on the other side", swarm.get_enemy_hp(under) < before
			and swarm.get_enemy_hp(beside) >= before, "%.0f of %.0f, %.0f" % [swarm.get_enemy_hp(under), before, swarm.get_enemy_hp(beside)])


func _check_plain() -> void:
	var stone: KitFoeStone = run.outposts[1]
	stone.show_dressed(false)
	_check("Plain look: the plain stone", stone._plain.visible and not stone.fort.visible, "")
	stone.show_dressed(true)
