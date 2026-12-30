extends "res://tools/checks/p2_41_base.gd"
## P2-148 (spec v2.62): what he feels of a blow of his own. Each of the four kits' left
## buttons, a thorn in an eye and in the air, a chain of bursts, a Cairn; the view, the moment
## everything stands still, the four strokes round the mark; none of it for what a kit does by
## itself or for a blow into nothing; that many in a row don't add up; switched off.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_148_checks.gd

const WALKER: SwarmType = preload("res://data/swarm/kits/kit_walker.tres")
const BRUTE: SwarmType = preload("res://data/swarm/kits/kit_brute.tres")

var tuning: KitFeelTuning = KitFeel.tuning
var cross: Variant
## [many, down] of each blow he was told of.
var told: Array = []
var most: float = 0.0


func _run() -> void:
	await _check_fist()
	await _check_thorn()
	await _check_burst()
	await _check_others()
	await _check_by_itself()
	await _check_mark()
	await _check_off()
	print("\nMANUAL  Each kit's left button in a window and with a controller: whether a blow feels like one, and whether the view is still calm enough.")


func _begin(first: StringName) -> void:
	await _fresh(first)
	cross = (run.get_node(^"KitHud") as KitHud)._cross
	run.feel.struck.connect(func(many: int, down: int) -> void: told.append([many, down]))
	_still()


## Nobody has struck anybody yet.
func _still() -> void:
	told.clear()
	camera._trauma = 0.0
	run.clock.reset()
	most = 0.0


func _ahead(far: float) -> Vector3:
	return taln.global_position + KitTaln.way(camera.yaw) * far


## So many ticks, and the hardest the view shook in them.
func _watch(ticks: int) -> void:
	for i in ticks:
		await physics_frame
		most = maxf(most, camera.trauma())


func _check_fist() -> void:
	print("-- Meteor's fist")
	await _begin(&"meteor")
	run.meteor().strike()
	_check("into nothing: the view is still and the mark says nothing", told.is_empty() and camera.trauma() == 0.0 and Engine.time_scale == 1.0,
			"%s, %.2f, pace %.2f" % [told, camera.trauma(), Engine.time_scale])
	_put(BRUTE, _ahead(1.6))
	await _seconds(0.6)
	_still()
	run.meteor().strike()
	_check("on one of them: the view shakes and everything stands still", told == [[1, 0]] and is_equal_approx(camera.trauma(), tuning.shakes[&"fist"]) and Engine.time_scale < 0.1,
			"%s, %.2f, pace %.2f" % [told, camera.trauma(), Engine.time_scale])
	await _ticks(2)
	for i in 6:
		await process_frame
	_check("for a moment", Engine.time_scale == 1.0, "pace %.2f" % Engine.time_scale)
	_quiet()
	for i in 6:
		_put(WALKER, _ahead(1.5) + Vector3((i - 2.5) * 0.35, 0.0, 0.0))
	await _seconds(0.6)
	_still()
	run.meteor().strike()
	_check("more of them shake it harder", told.size() == 1 and told[0][0] >= 3 and camera.trauma() > tuning.shakes[&"fist"] and camera.trauma() <= tuning.most,
			"%s, %.2f" % [told, camera.trauma()])
	for i in 6:
		_put(WALKER, _ahead(1.5) + Vector3((i - 2.5) * 0.35, 0.0, 0.0))
	for slot: int in swarm.indices_in_radius(taln.global_position, 5.0):
		swarm.strike(slot, swarm.get_enemy_hp(slot) - 0.5, Damage.Type.KINETIC, Vector3.ZERO)
	run.meteor()._strike_left = 0.0
	_still()
	run.meteor().strike()
	_check("and he is told how many are down", told.size() == 1 and told[0][1] >= 3 and told[0][1] <= told[0][0], str(told))
	_quiet()
	_still()
	run.meteor().press(MeteorKit.CAIRN)
	_check("a Cairn is felt, and strikes nobody", camera.trauma() > 0.0 and told.is_empty(), "%.2f, %s" % [camera.trauma(), told])


func _check_thorn() -> void:
	print("-- a thorn")
	await _begin(&"plague")
	var plague: PlagueKit = run.plague()
	_still()
	plague.shoot(_ahead(30.0) + Vector3.UP * 12.0)
	var quick: float = camera.trauma()
	await _ticks(20)
	_check("into the air: only that it goes", quick > 0.0 and quick < 0.1 and told.is_empty(), "%.2f, %s" % [quick, told])
	var slot: int = _put(BRUTE, _ahead(8.0))
	await _seconds(0.6)
	_still()
	plague.shoot(swarm.get_enemy_position(slot) + Vector3.UP * 0.8)
	await _ticks(10)
	_check("in the body: the mark says so", told.size() == 1 and told[0] == [1, 0], str(told))
	_quiet()
	plague._reload = 0.0
	plague.drawn = 1.0
	_still()
	plague.shoot(_ahead(30.0) + Vector3.UP * 12.0)
	_check("drawn all the way it is felt more", camera.trauma() > quick * 2.0, "%.2f against %.2f" % [camera.trauma(), quick])


func _sick(many: int, radius: float) -> void:
	for i in many:
		var way := Vector2.from_angle(i * 2.4) * radius * sqrt((i + 1.0) / many)
		var slot: int = _put(WALKER, taln.global_position + Vector3(way.x, 0.0, way.y))
		swarm.infect_enemy(slot, 1)


func _check_burst() -> void:
	print("-- a chain of bursts")
	await _begin(&"plague")
	_sick(40, 6.0)
	await _ticks(3)
	_still()
	run.plague().press(PlagueKit.BURST)
	await _watch(150)
	var down: int = 0
	for one: Array in told:
		down += one[1]
	_check("each one is felt", told.size() >= 30 and down >= 30 and most > 0.2, "%d told, %d down, %.2f" % [told.size(), down, most])
	_check("forty of them don't shake it harder than one big one", most <= tuning.top + 0.001, "%.2f of %.2f" % [most, tuning.top])
	_quiet()
	_sick(1, 0.0)
	swarm.clear_all()
	var far: int = _put(WALKER, taln.global_position + Vector3(0.0, 0.0, tuning.far + 4.0) * signf(-taln.global_position.z + 0.01))
	swarm.infect_enemy(far, 1)
	await _ticks(3)
	_still()
	run.plague().press(PlagueKit.BURST)
	await _watch(20)
	_check("one far off isn't felt, and still said", told.size() == 1 and most == 0.0, "%s, %.2f" % [told, most])


func _check_others() -> void:
	print("-- the Earthshaper and the Summoner")
	await _begin(&"earth")
	_put(BRUTE, _ahead(2.5))
	await _seconds(0.4)
	_still()
	run.earth().spikes()
	_check("spikes under one", told == [[1, 0]] and camera.trauma() > 0.0, "%s, %.2f" % [told, camera.trauma()])
	await _begin(&"summon")
	var slot: int = _put(BRUTE, _ahead(9.0))
	await _seconds(0.4)
	_look_at(swarm.get_enemy_position(slot) + Vector3.UP * 1.0)
	await _ticks(3)
	_still()
	run.summon().bolt()
	_check("the bolt in one", told == [[1, 0]] and camera.trauma() > 0.0, "%s, %.2f" % [told, camera.trauma()])


func _check_by_itself() -> void:
	print("-- what a kit does by itself")
	await _begin(&"meteor")
	_sick(12, 5.0)
	await _ticks(3)
	_still()
	run.plague().by_itself(PlagueKit.BURST, run.plague().burst_all)
	await _watch(60)
	_check("its bursts shake nothing and mark nothing", told.is_empty() and most == 0.0, "%s, %.2f" % [told, most])
	_quiet()
	var slot: int = _put(BRUTE, _ahead(8.0))
	await _seconds(0.3)
	_still()
	run.plague()._let_go_thorn(taln.global_position + Vector3.UP * 1.3, (swarm.get_enemy_position(slot) + Vector3.UP * 0.8 - taln.global_position - Vector3.UP * 1.3).normalized(), false, true)
	await _watch(20)
	_check("nor does its thorn", told.is_empty() and most == 0.0 and swarm.get_enemy_hp(slot) < BRUTE.hp, "%s, %.2f, %.1f left" % [told, most, swarm.get_enemy_hp(slot)])
	_quiet()
	_sick(8, 3.0)
	await _ticks(3)
	_still()
	run.landing_on.emit(taln.global_position, 5.0)
	_check("he lands on the sick himself: that is his", told.size() >= 6, str(told.size()))


func _check_mark() -> void:
	print("-- the four strokes")
	await _begin(&"meteor")
	_check("not there by themselves", cross.struck_left == 0.0, "%.2f" % cross.struck_left)
	run.feel.blow(&"bolt", 1, 0)
	_check("there for a blow", is_equal_approx(cross.struck_left, tuning.marks) and not cross.is_down, "%.2f, %s" % [cross.struck_left, cross.is_down])
	run.feel.blow(&"bolt", 1, 1)
	_check("longer, and in the kit's color, for one that is down", is_equal_approx(cross.struck_left, tuning.marks_down) and cross.is_down, "%.2f, %s" % [cross.struck_left, cross.is_down])
	run.feel.blow(&"bolt", 1, 0)
	_check("the next blow doesn't take that away", cross.is_down and cross.struck_left >= tuning.marks, "%.2f, %s" % [cross.struck_left, cross.is_down])
	await _seconds(tuning.marks_down + 0.1)
	_check("gone again", cross.struck_left == 0.0, "%.2f" % cross.struck_left)
	run.feel.blow(&"bolt", 1, 0)
	_check("and one that isn't down is plain again", not cross.is_down, str(cross.is_down))


func _check_off() -> void:
	print("-- switched off")
	tuning.on = false
	await _begin(&"meteor")
	_put(WALKER, _ahead(1.5))
	await _seconds(0.5)
	_still()
	run.meteor().strike()
	run.feel.gives(&"thorn_full")
	_check("as before", told.is_empty() and camera.trauma() == 0.0 and Engine.time_scale == 1.0 and cross.struck_left == 0.0, "%s, %.2f" % [told, camera.trauma()])
	tuning.on = true
