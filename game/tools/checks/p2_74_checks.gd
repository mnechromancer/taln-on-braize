extends "res://tools/checks/p2_41_base.gd"
## P2-74 (spec v1.88): the Lake, a run on Roshar where the ground lies under
## water that goes away and comes back. How it goes round, that they are slow in
## it, what its holes draw and throw, that one under a Fortress is stopped up,
## his waves, the people who fetch fish and who gets to them, the Thunderclast in
## the mud, both ends and what the screens say.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_74_checks.gd

const TUNING := "res://data/tuning/kits/kit_story_tuning.tres"

var lake: KitLake
var there: KitStation


func _run() -> void:
	await _begin()
	await _check_round()
	await _check_holes()
	await _check_waves()
	await _check_folk()
	await _check_clast()
	await _check_ends()


## A run there, begun, with no waves of its own.
func _begin() -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	meta.wipe()
	there = (load(TUNING) as KitStoryTuning).station(&"lake")
	run = (load(KitMapLayout.scene_of(there.map)) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	Cycle.director().next_seed = 74
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(there)
	await _ticks(6)
	lake = run.story.past
	_hush()


## Nobody there and nobody coming.
func _hush() -> void:
	_quiet(taln.home)
	run._next_wave = 9999.0


func _stand(at: Vector3) -> void:
	taln.global_position = at + Vector3.UP * 0.05
	taln.velocity = Vector3.ZERO
	taln.reset_physics_interpolation()


## On to where the lake does this, with so many seconds left of it.
func _until(state: KitLake.At, more: float = INF) -> void:
	while lake.state != state:
		lake.left = 0.001
		await _ticks(1)
		run._next_wave = 9999.0
	lake.left = minf(lake.left, more)
	await _ticks(1)


# --- how it goes round -----------------------------------------------------------------

func _check_round() -> void:
	var said: Array[String] = []
	run.said.connect(func(text: String) -> void: said.append(text))
	_check("The lake is in when he comes there, and the line says when it goes", lake.state == KitLake.At.IN and lake.is_wet() and lake.level() == 1.0
			and lake.shown().text.contains(str(ceili(lake.left))) and lake.shown().icon == &"lake", lake.shown().text)
	var slow: int = swarm.spawn(run.walker, Vector3(-30.0, 0.0, -100.0), 1.0, 1.0)
	await _ticks(20)
	_check("They are slow in it", swarm.get_enemy_slow_time(slow) > 0.0, "")
	_hush()
	await _until(KitLake.At.GOES, 0.5)
	var high: float = lake.level()
	await _until(KitLake.At.OUT)
	_check("Then it goes, and is out", high > 0.0 and high < 1.0 and lake.level() == 0.0 and not lake.is_wet() and said.has(KitText.LAKE_SAY_GOES) and said.has(KitText.LAKE_SAY_OUT), "%s" % [said])
	var quick: int = swarm.spawn(run.walker, Vector3(-30.0, 0.0, -100.0), 1.0, 1.0)
	await _ticks(20)
	_check("In the mud they are as fast as ever", swarm.get_enemy_slow_time(quick) <= 0.0, "")
	_hush()
	var alone: int = swarm.get_alive_count()
	await _ticks(roundi(there.raid_after * 60.0))
	var came: Array[Vector3] = []
	for slot: int in run.everyone():
		came.append(swarm.get_enemy_position(slot))
	_check("Some come from the sides then", alone == 0 and came.size() == (there.raid + 1) * there.wave_places.size() and came.all(func(at: Vector3) -> bool: return absf(at.x) > 28.0), "%d" % came.size())
	_hush()
	await _until(KitLake.At.COMES)
	await _until(KitLake.At.IN)
	_check("And comes back", lake.level() == 1.0 and lake.times == 1 and lake.left > there.lake_every - 1.0 and lake.fish.is_empty(), "%.0f s" % lake.left)
	lake.left = 40.0
	var sooner: float = lake.wave_wait(30.0)
	lake.left = 22.0
	_check("One wave comes in time to be in it when it goes", is_equal_approx(sooner, 40.0 - there.lake_wave_before) and lake.wave_wait(30.0) == 30.0, "%.0f s" % sooner)


# --- its holes -------------------------------------------------------------------------

## Where the one is that draws him (P2-129).
func _check_arrow() -> void:
	await _begin()
	var mark: KitKeepMark = (run.get_node(^"KitHud") as KitHud)._keep
	var hole: Vector3 = lake.open_holes()[0]
	taln.reset_body(hole + Vector3(9.0, 0.0, 0.0))
	await _ticks(20)
	var before: bool = mark.visible
	await _until(KitLake.At.GOES)
	await _ticks(20)
	var there_at: Variant = lake.keep_from()
	_check("Arrow: while it draws him he sees which hole, and how far", not before and there_at == hole and mark.visible and mark._where() == hole and mark._says().ends_with(" m"), "%s" % [there_at])
	taln.reset_body(Vector3(0.0, 0.0, 2.0) if hole.distance_to(Vector3(0.0, 0.0, 2.0)) > there.hole_reach else hole + Vector3(0.0, 0.0, there.hole_reach + 3.0))
	await _ticks(30)
	_check("Arrow: out of its reach there is none", lake.keep_from() == null and not mark.visible, "%s" % taln.global_position)
	await _until(KitLake.At.IN)


func _check_holes() -> void:
	await _check_arrow()
	await _begin()
	var first: Vector3 = KitMapLayout.on_ground(there.holes[0])
	_check("Two holes are open, the ones under a Fortress aren't", lake.open_holes().size() == 2 and lake.open_holes()[0] == first and there.holes.size() == 2 + run.outposts.size(), "%s" % [lake.open_holes()])
	var near: int = swarm.spawn(run.walker, first + Vector3(9.0, 0.0, 0.0), 1.0, 1.0)
	var far: int = swarm.spawn(run.brute, Vector3(-30.0, 0.0, -100.0), 1.0, 1.0)
	_stand(first + Vector3(0.0, 0.0, 12.0))
	await _ticks(30)
	_check("Nothing draws them while the lake is in", swarm.is_enemy_alive(near) and lake.drawn == 0, "")
	await _until(KitLake.At.GOES)
	var from: float = Vector2(taln.global_position.x - first.x, taln.global_position.z - first.z).length()
	_check("As it goes the holes are no place to be", lake.safe_place(taln.global_position) != null
			and (lake.safe_place(taln.global_position) as Vector3).distance_to(first) > there.hole_reach, "")
	await _ticks(60)
	var to: float = Vector2(taln.global_position.x - first.x, taln.global_position.z - first.z).length()
	_check("It draws him too", to < from - 1.5, "%.1f m to %.1f m" % [from, to])
	_stand(first + Vector3(0.0, 0.0, 34.0))
	await _ticks(240)
	_check("Whoever was near went down with it, whoever was far didn't", lake.drawn == 1 and swarm.is_enemy_alive(far) and swarm.get_enemy_hp(far) > 0.0, "%d" % lake.drawn)
	_hush()
	run.outposts[0].hurt(99999.0, run.outposts[0].global_position)
	await _ticks(3)
	_check("With a Fortress down the hole under it is open", lake.open_holes().size() == 3, "%d" % lake.open_holes().size())

	# It comes back out of them.
	await _until(KitLake.At.OUT)
	var stands: int = swarm.spawn(run.brute, first + Vector3(3.0, 0.0, 0.0), 40.0, 1.0)
	_stand(first)
	await _ticks(4)
	var threw: Array[StringName] = []
	lake.threw.connect(func(who: StringName, _at: Vector3) -> void: threw.append(who))
	await _until(KitLake.At.COMES)
	await _ticks(4)
	var up: float = taln.velocity.y
	await _ticks(30)
	_check("It comes back out of the holes and throws him up", threw.count(&"taln") == 1 and taln.state == KitTaln.State.AIR and up > there.gush_throws * 0.6 and taln.global_position.y > 4.0, "%.0f m/s, %.1f m" % [up, taln.global_position.y])
	_check("And them", threw.has(&"theirs") and swarm.get_enemy_hp(stands) > 0.0, "%s" % [threw])
	await _until(KitLake.At.IN)


# --- his waves ----------------------------------------------------------------------------

func _check_waves() -> void:
	await _begin()
	var at := Vector3(-2.0, 0.0, -100.0)
	_stand(Vector3(0.0, 0.0, -9.0))
	var slot: int = swarm.spawn(run.brute, at + Vector3(there.wave_reach - 4.0, 0.0, 0.0), 40.0, 1.0)
	await _ticks(3)
	run.landed_hard.emit(at, 30.0, 0)
	await _ticks(6)
	var soon: float = swarm.get_enemy_stagger_time(slot)
	await _ticks(40)
	_check("A hard landing in the water makes a wave, and it gets there after a while", soon <= 0.0 and swarm.get_enemy_stagger_time(slot) > 0.0 and lake._rings.is_empty(), "")
	await _until(KitLake.At.OUT)
	run.landed_hard.emit(at, 30.0, 0)
	_check("In the mud it makes none", lake._rings.is_empty(), "")


# --- the people -----------------------------------------------------------------------------

func _check_folk() -> void:
	await _begin()
	_stand(Vector3(0.0, 0.0, -9.0))
	_check("Everybody is at home while the lake is in", lake.folk.size() == there.people and lake.folk.all(func(one: KitLake.Fisher) -> bool: return one.doing == KitLake.Doing.HOME), "")
	await _until(KitLake.At.OUT)
	swarm.spawn(run.brute, lake.fish[0], 40.0, 1.0)
	await _ticks(15)
	_check("Nobody goes for fish with one of the enemies by it", not lake.claimed[0], "")
	_hush()
	await _ticks(15)
	var out: Array = lake.folk.filter(func(one: KitLake.Fisher) -> bool: return one.doing == KitLake.Doing.OUT)
	var all_open: bool = Array(lake.fish).all(func(at: Vector3) -> bool: return run.on_map(at, 1.0) and not run.is_stone_at(at, 1.0))
	_check("Then some of them go out, each to fish of their own, and none of it lies in a stone", out.size() == there.fishers and lake.fish.size() >= there.fishers and all_open
			and out.all(func(one: KitLake.Fisher) -> bool: return lake.claimed[one.fish]), "%d out, %d places" % [out.size(), lake.fish.size()])
	# With none of those who come for them.
	lake._raid_left = 0.0
	for i in 60 * 34:
		if lake.baskets >= 5 or lake.state != KitLake.At.OUT:
			break
		await _ticks(1)
	_check("They come home with it", lake.baskets >= 5 and lake.gone == 0 and lake.shown().text.contains(KitText.LAKE_COUNT % lake.baskets), "%d after %.0f s" % [lake.baskets, there.lake_out - lake.left])

	# Somebody comes near one of them.
	out = lake.folk.filter(func(one: KitLake.Fisher) -> bool: return one.doing in [KitLake.Doing.OUT, KitLake.Doing.WORKS] and one.at.distance_to(one.home) > 6.0)
	var one: KitLake.Fisher = out[0]
	swarm.spawn(run.walker, run.open_near(one.at + Vector3(0.0, 0.0, -there.fisher_sees + 1.0)), 1.0, 1.0)
	await _ticks(20)
	_check("Who sees one of the enemies near runs home", one.doing == KitLake.Doing.BACK and one.runs, "")
	_hush()
	await _ticks(20)
	var other: KitLake.Fisher = lake.folk.filter(func(who: KitLake.Fisher) -> bool: return who.doing != KitLake.Doing.HOME)[0]
	swarm.spawn(run.walker, other.at, 1.0, 1.0)
	await _ticks(20)
	_check("Whom they get to is gone, and so is the one who got them", lake.gone == 1 and swarm.get_alive_count() == 0 and other.doing == KitLake.Doing.GONE
			and is_equal_approx(run.well_health, run.tuning.well_health * (there.people - 1) / there.people), "%d" % lake.gone)
	_hush()
	await _until(KitLake.At.COMES)
	_check("When it comes back nobody goes out for more", not lake.folk.any(func(who: KitLake.Fisher) -> bool: return who.doing in [KitLake.Doing.OUT, KitLake.Doing.WORKS]), "")
	var gone: int = lake.gone
	run._hurt_well(run.tuning.well_cost_big)
	_check("Whoever gets to the huts takes some of those at home", lake.gone - gone == floori(run.tuning.well_cost_big * there.people_a_point), "%d" % (lake.gone - gone))


# --- the Thunderclast ------------------------------------------------------------------------

func _check_clast() -> void:
	await _begin()
	var clast: KitFoeStone = run.breaker
	_stand(Vector3(0.0, 0.0, -9.0))
	for stone in run.outposts:
		stone.hurt(99999.0, stone.global_position)
	await _ticks(3)
	var before: float = clast.hp
	clast.hurt(100.0, clast.global_position)
	var wet: float = before - clast.hp
	_check("In the water a hit on it counts for less, and he is told", is_equal_approx(wet, 100.0 * there.clast_wet) and run.aim_text() == KitText.LAKE_AIM_WET, "%.0f of 100" % wet)
	run._rise()
	await _ticks(60)
	var from: Vector3 = clast.global_position
	await _ticks(60)
	var walked: float = from.distance_to(clast.global_position)
	await _until(KitLake.At.OUT)
	from = clast.global_position
	await _ticks(60)
	before = clast.hp
	clast.hurt(100.0, clast.global_position)
	_check("In the mud it is stuck, and a hit counts for more", walked > 0.5 and from.distance_to(clast.global_position) < 0.05 and is_equal_approx(before - clast.hp, 100.0 * there.clast_stuck)
			and run.aim_text() == KitText.LAKE_AIM_OUT and not clast.clast.is_up, "%.1f m, then %.2f m" % [walked, from.distance_to(clast.global_position)])


# --- both ends ----------------------------------------------------------------------------------

func _check_ends() -> void:
	lake.baskets = 12
	run.breaker.hurt(99999.0, run.breaker.global_position)
	await _to_the_end()
	_check("With the Thunderclast down it is over, and it says how much fish they have", run.over and Cycle.director().outcome == Cycle.Outcome.HELD and lake.title().contains("12")
			and meta.past_best.get(&"lake", 0.0) == 12.0, lake.title())
	await _begin()
	run._hurt_well(run.tuning.well_health * 40.0)
	await _to_the_end()
	_check("With nobody left too", run.over and Cycle.director().outcome == Cycle.Outcome.CLOSED and lake.gone >= there.people, "%d" % lake.gone)


## Until the end screen is up.
func _to_the_end() -> void:
	var menu: KitMenu = run.get_node(^"KitMenu")
	for i in 900:
		if menu.asks == &"end":
			break
		await _ticks(1)
