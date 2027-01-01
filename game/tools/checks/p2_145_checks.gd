extends "res://tools/checks/p2_41_base.gd"
## P2-145 (spec v2.59): a Thunderclast that gets to the Well stands there and strikes it, so
## many blows for a whole Well, until one of the two is gone. When the blows come and what
## each takes; him bringing it down between two of them; a Well with less in it; what he is
## told, by numbers or without; the one that runs and the one from below; a run that goes on;
## a town on Roshar; and the way it was before.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_145_checks.gd

const STATIONS := "res://data/map/kits/stations/%s.tres"

var tuning: KitRunTuning
var said: Array[String] = []
var hits: Array[float] = []
var there: int = 0


func _run() -> void:
	root.size = Vector2i(1280, 720)
	KitKnack.tuning.on = false
	await _check_blows()
	await _check_down()
	await _check_less()
	await _check_told()
	await _check_quiet_places()
	await _check_ram()
	await _check_hand()
	await _check_onward()
	await _check_town()
	await _check_march()
	await _check_before()
	print("\nMANUAL  Whether he sees from afar that it strikes, and whether nine seconds are a chance or a tease.")


func _begin(map: StringName = &"two", goes_on: bool = false) -> void:
	scene = KitMapLayout.scene_of(map)
	Meta.state().goes_on = goes_on
	await _fresh()
	_listen()


func _at(id: StringName, folder: String = STATIONS) -> void:
	var station: KitStation = load(folder % id)
	paused = false
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	run = (load(KitMapLayout.scene_of(station.map)) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	Cycle.director().next_seed = 97
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(station)
	await _ticks(6)
	_quiet(taln.home)
	_listen()


func _listen() -> void:
	tuning = run.tuning
	said.clear()
	hits.clear()
	there = 0
	run.warned.connect(func(text: String) -> void: said.append(text))
	run.well_hit.connect(func(amount: float) -> void: hits.append(amount))
	run.breaker_there.connect(func() -> void: there += 1)


## It walks, and has so many metres left to where it stands.
func _walks_at(left: float) -> void:
	run.breaker.is_shut = false
	if not run.breaker_walks:
		run._rise()
	run._walk_leg = -1
	run.breaker.global_position = run.well_at() + Vector3(0.0, 0.0, -(left + KitRun.STONE_IN))
	if run.habit:
		run.habit.left = 1.0e9


## Seconds until so many blows have come, or it is over.
func _until(blows: int, most: float = 20.0) -> float:
	var ticks: int = 0
	while run.well_blows < blows and not run.over and ticks < most * 60.0:
		await physics_frame
		ticks += 1
	return ticks / 60.0


func _check_blows() -> void:
	await _begin()
	taln.reset_body(run.well_at() + Vector3(0.0, 0.0, -90.0))
	_check("Tuned: three blows for a whole Well, each as much as three of its nine stones", tuning.stone_blows == 3 and roundi(run.stone_blow() / tuning.well_health * 9.0) == 3
			and tuning.stone_winds < tuning.stone_every and tuning.stone_winds < tuning.stone_first_blow, "%.0f of %.0f" % [run.stone_blow(), tuning.well_health])
	_walks_at(1.5)
	await _ticks(30)
	_check("There: not before it is", not run.strikes_well and there == 0, "")
	var walked: int = 0
	while not run.strikes_well and walked < 300:
		await physics_frame
		walked += 1
	_check("There: it stays at the Well, and nothing is over", run.strikes_well and there == 1 and not run.over and run.well_health == tuning.well_health, "%.0f" % run.well_health)
	var stands: Vector3 = run.breaker.global_position
	run._next_slam = 0.0
	var clast: KitClast = run.breaker.clast
	var wound: float = 0.0
	var before: float = 0.0
	while run.well_blows == 0 and before < 10.0:
		await physics_frame
		before += 1.0 / 60.0
		wound = maxf(wound, clast._wind)
	_check("Blows: the first comes after so long", absf(before - tuning.stone_first_blow) < 0.35, "%.2f s" % before)
	_check("Blows: it draws back before it", wound > 0.6, "%.2f" % wound)
	_check("Blows: it takes a third, and it isn't over", is_equal_approx(run.well_health, tuning.well_health - run.stone_blow()) and not run.over and not run.stone_got_in, "%.0f" % run.well_health)
	await _ticks(4)
	_check("Blows: three of the Well's nine stones are dark, the nearest to it first", (run.get_node(^"KitWell") as KitWell).stays() == 6, "%d" % (run.get_node(^"KitWell") as KitWell).stays())
	_check("Blows: it throws nothing at him while it does that", run._slams.is_empty(), "")
	var between: float = await _until(2)
	_check("Blows: the next after so long", absf(between - tuning.stone_every) < 0.3, "%.2f s" % between)
	between = await _until(3)
	await _ticks(2)
	_check("Blows: the third makes it dark, and the run is over", run.over and run.well_health <= 0.0 and run.stone_got_in and hits.size() == 3, "%s" % [hits])
	_check("Blows: it hasn't gone from where it stood", run.breaker.global_position.distance_to(stands) < 0.1 and there == 1, "%.2f m" % run.breaker.global_position.distance_to(stands))
	var facts: Array[Array] = (run.get_node(^"KitMenu") as KitMenu).end_facts()
	_check("Blows: the end screen says who it was", facts.any(func(one: Array) -> bool: return one[1] == KitText.END_STONE_IN), "%s" % [facts])


func _check_down() -> void:
	await _begin()
	_walks_at(-0.5)
	await _until(2)
	run.breaker.hurt(1.0e9, run.breaker.global_position)
	await _ticks(3)
	_check("Down: he brings it down between two blows, and the run is Held", run.over and not run.stone_got_in and run.well_health > 0.0, "%.0f" % run.well_health)
	await _seconds(tuning.stone_every + 0.5)
	_check("Down: no third blow", hits.size() == 2, "%s" % [hits])


func _check_less() -> void:
	await _begin()
	run.well_health = run.stone_blow() - 4.0
	_walks_at(-0.5)
	await _ticks(4)
	_check("Less: a Well with less in it than a blow takes has one left", run.blows_left() == 1 and run.aim_text() == KitText.counted(KitText.AIM_WALKS_THERE % 1), run.aim_text())
	var took: float = await _until(1)
	await _ticks(2)
	_check("Less: and that is it", run.over and run.stone_got_in and hits.size() == 1 and took > 1.0, "%s after %.1f s" % [hits, took])
	await _begin()
	_walks_at(-0.5)
	await _until(1)
	run.well_health = 1.0
	swarm.spawn(run.walker, run.well_at() + Vector3(1.0, 0.0, 0.0), 1.0, 1.0)
	await _ticks(8)
	_check("Less: if one of the others takes the last of it, it says that", run.over and not run.stone_got_in and run.got_in > 0, "%d" % run.got_in)


func _check_told() -> void:
	Meta.state().kit_hints.erase(&"walks")
	await _begin()
	var hud: KitHud = run.get_node(^"KitHud")
	taln.reset_body(run.well_at() + Vector3(0.0, 0.0, -90.0))
	_walks_at(tuning.watch_stone - 10.0)
	await _ticks(20)
	_check("Told: the card says what a blow takes", hud._card.visible and hud._card_name.text == KitText.WALKS_CARD[0] and hud._card_line.text.contains("a third"), hud._card_line.text)
	_check("Told: on its way there it is a blow that is about to go", is_equal_approx(run.watch.cost, run.stone_blow()), "%.0f" % run.watch.cost)
	_walks_at(-0.5)
	await _ticks(20)
	_check("Told: as it gets there he is warned, once", said.count(KitText.STONE_THERE) == 1, "%s" % [said])
	_check("Told: what to do says how many are left", run.aim_text() == KitText.AIM_WALKS_THERE % 3, run.aim_text())
	await _until(2)
	await _ticks(20)
	_check("Told: one of them is one", run.aim_text().contains("1 more blow ") and run.blows_left() == 1, run.aim_text())
	_check("Told: the card about one dark stone is for whoever gets in one by one", not Meta.state().kit_hints.has(&"well_stone"), "")
	await process_frame
	var bar: Dictionary = hud._bars[&"well"]
	_check("Told: all that is left of the bar is about to go", hud._risk.visible and absf(hud._risk.size.x - bar.wide * run.well_health / tuning.well_health) < 1.5, "%.0f of %.0f" % [hud._risk.size.x, bar.wide])
	for text: String in [KitText.AIM_THERE, KitText.AIM_WALKS_THERE % 3, KitText.NAMELESS[&"there"]]:
		_check("Told: short enough: %s" % text, text.length() < 60, "%d" % text.length())
	_check("Told: the card as it was, where it takes all", KitText.walks_card(0) == KitText.WALKS_CARD and KitText.walks_card(2)[1].contains("half"), "")


## Where nobody counts, where nothing warns him, where nothing has a name.
func _check_quiet_places() -> void:
	await _at(&"count")
	_walks_at(-0.5)
	await _ticks(20)
	_check("Places: where nobody counts he is told, without a number", run.strikes_well and run.aim_text() == KitText.AIM_THERE and said.has(KitText.STONE_THERE), run.aim_text())
	await _at(&"quiet_field")
	_walks_at(-0.5)
	await _ticks(20)
	_check("Places: where nothing warns him he isn't, and it strikes all the same", run.strikes_well and run.aim_text() == KitText.AIM_WALKS and not said.has(KitText.STONE_THERE), run.aim_text())
	await _until(1)
	_check("Places: there too", hits.size() == 1 and not run.over, "%s" % [hits])
	await _at(&"stair")
	_walks_at(-0.5)
	await _ticks(20)
	_check("Places: where nothing has a name", run.strikes_well and run.aim_text() == KitText.NAMELESS[&"there"], run.aim_text())


func _check_ram() -> void:
	await _begin(&"three")
	_check("Runs: it is that one", run.clast_kind() == &"ram", run.clast_kind())
	_walks_at(0.5)
	await _ticks(40)
	run.habit.left = 0.0
	var charge: KitCharge = run.habit as KitCharge
	var body: KitRam = charge.body()
	var in_it: float = 0.0
	var took: float = await _until(1)
	for i in 30:
		await physics_frame
		in_it = maxf(in_it, body.stuck)
	_check("Runs: it stands at the Well and runs no more", run.strikes_well and charge.step == KitCharge.WAITS and charge.runs == 0 and took < tuning.stone_first_blow + 0.3, "%.1f s" % took)
	_check("Runs: front first into it", in_it == 1.0 and hits.size() == 1, "%s" % [hits])
	await _seconds(tuning.stone_every - tuning.stone_winds)
	_check("Runs: and out again before the next", body.stuck == 0.0 and body._wind > 0.0, "%.2f" % body._wind)
	await _until(3)
	await _ticks(2)
	_check("Runs: three of them", run.over and run.stone_got_in, "%s" % [hits])


func _check_hand() -> void:
	await _begin(&"stair")
	_check("From below: it is that one", run.clast_kind() == &"hand", run.clast_kind())
	var grip: KitGrip = run.habit as KitGrip
	taln.reset_body(run.well_at() + Vector3(0.0, 0.0, -90.0))
	_walks_at(12.0)
	run.breaker_way = Vector3.BACK
	grip.left = 0.0
	var ticks: int = 0
	while not run.strikes_well and ticks < 3600:
		await physics_frame
		ticks += 1
	_check("From below: it comes up at the Well", run.strikes_well and grip.step == KitGrip.STUCK and there == 1, "%.1f s" % (ticks / 60.0))
	await _ticks(10)
	_check("From below: closed, it doesn't strike yet", hits.is_empty() and grip.step == KitGrip.STUCK, "")
	var took: float = await _until(1, 40.0)
	_check("From below: open again, it closes on the Well", hits.size() == 1 and grip.step == KitGrip.WAITS and grip.body().shows == KitGrasp.Shows.FIST and took > tuning.stone_first_blow, "%.1f s" % took)
	grip.left = 0.0
	await _seconds(tuning.stone_every - tuning.stone_winds * 0.5)
	_check("From below: it stays up, and opens before the next", grip.step == KitGrip.WAITS and grip.body().shows == KitGrasp.Shows.CROWN and not run.breaker.is_under, "")
	await _until(3)
	await _ticks(2)
	_check("From below: three of them", run.over and run.stone_got_in and hits.size() == 3, "%s" % [hits])


func _check_onward() -> void:
	await _begin(&"two", true)
	for stone in run.outposts:
		stone.hurt(1.0e9, stone.global_position)
	await _ticks(3)
	_quiet()
	_walks_at(-0.5)
	await _until(1)
	run.breaker.hurt(1.0e9, run.breaker.global_position)
	await _ticks(3)
	_check("Goes on: it is down at the Well, and the run goes on", not run.over and run.onward.fell == 1 and not run.strikes_well, "")
	var well: float = run.well_health
	await _seconds(tuning.stone_every + 1.0)
	_check("Goes on: nothing strikes any more", hits.size() == 1 and run.well_health >= well, "%s" % [hits])
	var ticks: int = 0
	while run.onward.rests() and ticks < 3600:
		await physics_frame
		ticks += 1
	_quiet()
	run.breaker.is_shut = false
	run.breaker_walks = false
	_walks_at(20.0)
	await _ticks(30)
	_check("Goes on: the next one has to walk there first", run.breaker_walks and not run.strikes_well, "")


func _check_town() -> void:
	Meta.state().goes_on = false
	await _at(&"eleven", "res://data/map/kits/stations/past/%s.tres" if ResourceLoader.exists("res://data/map/kits/stations/past/eleven.tres") else STATIONS)
	_walks_at(-0.5)
	await _until(1)
	_check("Roshar: a town takes as many", not run.over and hits.size() == 1 and run.well_health < tuning.well_health, "%.0f" % run.well_health)
	_check("Roshar: and nothing says Well there", not said.any(func(text: String) -> bool: return text.contains("Well")), "%s" % [said])


## One Well for all nine places.
func _check_march() -> void:
	await _begin()
	run.well_health = 60.0
	_walks_at(-0.5)
	await _ticks(4)
	_check("One Well: with sixty left there are two", run.blows_left() == 2, "%d" % run.blows_left())


func _check_before() -> void:
	await _begin()
	run.tuning = tuning.duplicate()
	run.tuning.stone_blows = 0
	_walks_at(-0.5)
	await _ticks(4)
	_check("Before: with no blows in the tuning it is over as it gets there", run.over and run.stone_got_in and hits.size() == 1 and there == 0, "%s" % [hits])
