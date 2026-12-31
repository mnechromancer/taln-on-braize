extends "res://tools/checks/p2_41_base.gd"
## P2-170 (spec v2.81): what he built comes down. A wall and a tower that they break fall
## apart, away from them; one that is taken down goes back into the ground whole; a Cairn
## bursts under him, and the one before it sinks when he sets another; how many stones there
## are at most; that they are gone again; none of it when a run begins again or switched off.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_170_checks.gd

var tuning: KitChunksTuning = KitChunks.tuning
var earth: EarthKit


func _run() -> void:
	await _check_wall()
	await _check_burst()
	await _check_sink()
	await _check_tower()
	await _check_cairn()
	await _check_most()
	await _check_none()
	print("\nMANUAL  A wall that they break, from behind it and from above: whether it looks like stone that comes down.")


func _begin(first: StringName = &"earth") -> void:
	await _fresh(first)
	earth = run.earth()
	earth.knack = &""
	earth.stone = 99.0
	_quiet()


func _wall(many: int = 4, at: Vector3 = Vector3.ZERO) -> KitWall:
	var places: Array[Vector3] = []
	for i in many:
		places.append(taln.global_position + Vector3((i - 1.5) * earth.tuning.block_radius * 1.8, 0.0, -8.0) + at)
	return earth.raise_wall(places)


func _pieces(look: StringName) -> Array:
	return run.chunks._lots[look].pieces.values() if run.chunks._lots.has(look) else []


func _check_wall() -> void:
	print("-- A wall")
	await _begin()
	var wall: KitWall = _wall()
	await _seconds(0.5)
	var each: int = tuning.wall_into.x * tuning.wall_into.y * tuning.wall_into.z
	var block: KitBlock = wall.blocks[1]
	var at: Vector3 = block.global_position
	# They come from in front of it, so it falls toward him.
	for i in 3:
		_put(run.walker, at + Vector3((i - 1) * 0.8, 0.0, -block.body_radius - 1.2))
	await _ticks(2)
	block.take_damage(1.0e9)
	_check("a block they break falls apart into its stones at once", run.chunks.count() == each and _pieces(&"earth").size() == each and wall.blocks.size() == 3, "%d" % run.chunks.count())
	_check("and the stones stand where it stood", _pieces(&"earth").all(func(p: KitChunks.Piece) -> bool:
		return absf(p.at.origin.x - at.x) < block.body_radius and p.at.origin.y > 0.0 and p.at.origin.y < block.height), "")
	await _seconds(1.1)
	var middle := Vector3.ZERO
	for piece: KitChunks.Piece in _pieces(&"earth"):
		middle += piece.at.origin / each
	_check("they fall the way it was pushed", middle.z - at.z > 0.4, "%.2f m toward him" % (middle.z - at.z))
	_check("and come to lie on the ground", _pieces(&"earth").all(func(p: KitChunks.Piece) -> bool: return p.is_down and p.at.origin.y < 1.0), "")
	await _seconds(tuning.lies + tuning.sinks + 0.6)
	_check("after a moment the ground has them", run.chunks.count() == 0 and not run.chunks._lots[&"earth"].node.visible, "%d" % run.chunks.count())


func _check_burst() -> void:
	print("-- A wall that bursts (v2.84)")
	await _begin()
	var speeds: Array[float] = []
	for bursts: bool in [false, true]:
		run.chunks.clear()
		var wall: KitWall = _wall()
		await _seconds(0.5)
		if bursts:
			wall.going = Vector3.FORWARD
			earth.burst_wall(wall)
		else:
			for block: KitBlock in wall.blocks.duplicate():
				block.take_damage(1.0e9)
		var sum: float = 0.0
		for piece: KitChunks.Piece in _pieces(&"earth"):
			sum += (piece.going * Vector3(1, 0, 1)).length()
		speeds.append(sum / maxf(_pieces(&"earth").size(), 1.0))
		await _seconds(0.3)
	_check("its pieces fly, those of one that is broken fall", speeds[1] > speeds[0] * 2.5 and speeds[1] > 4.0, "%.1f and %.1f m/s" % [speeds[1], speeds[0]])


func _check_sink() -> void:
	print("-- Taken down")
	await _begin()
	var wall: KitWall = _wall()
	await _seconds(0.5)
	earth.sink(wall)
	_check("a wall that is taken down goes back whole", run.chunks.count() == 0 and run.chunks.sinking.size() == 4, "%d go down" % run.chunks.sinking.size())
	var look: Node3D = run.chunks.sinking[0].node
	var from: float = look.global_position.y
	await _seconds(tuning.goes_in * 0.5)
	_check("down into the ground", is_instance_valid(look) and look.global_position.y < from - 0.8, "")
	await _seconds(tuning.goes_in)
	_check("and is gone", run.chunks.sinking.is_empty() and not is_instance_valid(look), "")


func _check_tower() -> void:
	print("-- A tower")
	await _begin()
	var seams: Array[KitSeam] = run.seams_near(taln.global_position, 400.0)
	var how: Array[int] = []
	for sort: StringName in EarthKit.TOWERS:
		var of: Array[KitSeam] = seams.filter(func(seam: KitSeam) -> bool: return seam.kind == sort and seam.is_open())
		if of.is_empty():
			continue
		earth.stone = 99.0
		var tower: KitTower = earth.raise_tower(of[0])
		await _seconds(0.6)
		run.chunks.clear()
		tower.take_damage(1.0e9)
		how.append(run.chunks.count())
		_check("one of kind %s: its post and its head" % sort, run.chunks._lots[&"earth"].node.visible, "")
	var many: int = tuning.tower_into.x * tuning.tower_into.y * tuning.tower_into.z + tuning.head_into.x * tuning.head_into.y * tuning.head_into.z
	_check("as many stones for each", not how.is_empty() and how.all(func(n: int) -> bool: return n == many), str(how))


func _check_cairn() -> void:
	print("-- A Cairn")
	await _begin(&"meteor")
	var meteor: MeteorKit = run.meteor()
	var here: Vector3 = taln.global_position
	meteor.set_cairn(here + Vector3(0.0, 0.0, -9.0))
	await _ticks(3)
	meteor.set_cairn(here + Vector3(5.0, 0.0, -9.0))
	_check("he sets another: the one before goes back into the ground", run.chunks.sinking.size() == 3 and run.chunks.count() == 0, "%d" % run.chunks.sinking.size())
	await _ticks(3)
	meteor._shatter()
	_check("he comes down on it: it bursts", run.chunks.count() == 3 * tuning.cairn_into.x * tuning.cairn_into.y * tuning.cairn_into.z, "%d" % run.chunks.count())


func _check_most() -> void:
	print("-- How many")
	await _begin()
	for i in 12:
		earth.stone = 99.0
		var wall: KitWall = _wall(4, Vector3(0.0, 0.0, -2.0 * i))
		for block: KitBlock in wall.blocks.duplicate():
			block.take_damage(1.0e9)
	_check("never more than there is room for", run.chunks.count() == tuning.many, "%d" % run.chunks.count())


func _check_none() -> void:
	print("-- None of it")
	_wall()
	await _ticks(2)
	run.reset_for_cycle()
	_check("a run begins again: nothing falls and nothing lies there", run.chunks.count() == 0 and run.chunks.sinking.is_empty(), "")
	await _begin()
	tuning.on = false
	_wall().blocks[0].take_damage(1.0e9)
	earth.sink(_wall())
	_check("switched off it is just gone", run.chunks.count() == 0 and run.chunks.sinking.is_empty(), "")
	tuning.on = true
