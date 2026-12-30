class_name KitMarch
extends Node
## The whole way (P2-81, spec v1.95): once he has Held all nine, he goes from
## the first place to the last in one go. One thing has to come down at each,
## one Well does for all of them, and between two places he gives up one thing
## for good and one kit hits harder for it. At the last place, with the
## Thunderclast down, nobody comes any more until he has put a mark on his wall.
##
## KitStory makes one for a run that is part of the way, and asks it what is
## different there. The way itself (State) goes from scene to scene by `chosen`
## and is kept in MetaState, so he can stop between two places and go on later.

## His mark is on the wall.
signal marked

enum Goal { FORTRESS, THUNDERCLAST }
## What he is at once the last Thunderclast is down.
enum Quiet { NOT_YET, WALK, WALL, AFTER, STILL, COMING }

const TUNING: KitMarchTuning = preload("res://data/tuning/kits/kit_march_tuning.tres")
const KITS: Array[StringName] = [&"meteor", &"plague", &"earth", &"summon"]
## Seconds between two looks at how the Well stands, for whoever leaves meanwhile.
const KEEPS_EVERY := 5.0
## How long the world stays slow as the last one falls, and the screen goes dark at the end.
const FALLS_SLOW := 1.6
const GOES_DARK := 1.8
## He is away from the wall again this much farther off.
const LEAVES := 2.5
const WALL_OVER := 4.6


## How far he has come, and what it has cost him.
class State:
	## Which of the nine he is at or comes to next; 9: he has been to all of them.
	var at: int = 0
	## What he does without from here on: the stations he knows it from, in that order.
	var without: Array[StringName] = []
	## The kit that hits harder for each of them.
	var gains: Array[StringName] = []
	## The Well's Health, a share.
	var well: float = 1.0
	var seconds: float = 0.0
	var kills: int = 0
	var downs: int = 0
	## What he has taken since he last went down (KitWear).
	var took: float = 0.0
	var hand: StringName = &""
	## [thing, kit]: he has to pick one before he goes on.
	var offer: Array[Array] = []
	var dice: int = 0
	## For testers: nothing of it is kept.
	var only_try: bool = false

	func to_save() -> Dictionary:
		return {"at": at, "without": without.map(func(id: StringName) -> String: return String(id)),
				"gains": gains.map(func(id: StringName) -> String: return String(id)), "well": well, "seconds": seconds, "kills": kills,
				"downs": downs, "took": took, "hand": String(hand), "offer": offer.map(func(one: Array) -> Array: return [String(one[0]), String(one[1])]), "dice": dice}

	static func from_save(from: Dictionary) -> State:
		var made := State.new()
		made.at = int(from.get("at", 0))
		for id: Variant in from.get("without", []):
			made.without.append(StringName(id))
		for id: Variant in from.get("gains", []):
			made.gains.append(StringName(id))
		made.well = float(from.get("well", 1.0))
		made.seconds = float(from.get("seconds", 0.0))
		made.kills = int(from.get("kills", 0))
		made.downs = int(from.get("downs", 0))
		made.took = float(from.get("took", 0.0))
		made.hand = StringName(from.get("hand", ""))
		for one: Variant in from.get("offer", []):
			made.offer.append([StringName((one as Array)[0]), StringName((one as Array)[1])])
		made.dice = int(from.get("dice", 0))
		return made


## The way the next scene goes on with; its start screen takes it.
static var chosen: State

var run: KitRun
var story: KitStory
var state: State
var quiet: Quiet = Quiet.NOT_YET
## Blows on the wall so far.
var blows: int = 0

var _clock: float = 0.0
var _keeps: float = KEEPS_EVERY
var _since_blow: float = INF
var _told_way: bool = false
var _slow_left: float = -1.0
var _dark: ColorRect


func _init(of: KitStory, with: State) -> void:
	name = "KitMarch"
	story = of
	run = of.run
	state = with


# --- the way, whether a run is on or not -----------------------------------------

## A new way, or for testers one that begins at a later place, as if he had come
## there with what comes first and his kits a little of everything.
static func fresh(tuning: KitStoryTuning, from: int = 0, only_try: bool = false) -> State:
	var made := State.new()
	made.dice = randi()
	made.only_try = only_try
	for i in from:
		made.at = i + 1
		_offer(made, tuning)
		_take(made, 0)
		made.well = 0.8
	return made


## The one he is on, the one he can begin again from the last third, or null.
static func kept() -> State:
	return null if Meta.state().march.is_empty() else State.from_save(Meta.state().march)


static func kept_third() -> State:
	return null if Meta.state().march_third.is_empty() else State.from_save(Meta.state().march_third)


## What he could still give up.
static func things_left(of: State, tuning: KitStoryTuning) -> Array[KitStation]:
	return tuning.stations.filter(func(one: KitStation) -> bool:
		return not one.rule in KitStory.ONLY_THERE and not of.without.has(one.id))


## What the next place takes anyway is no choice, as long as there is another.
static func _offer(of: State, tuning: KitStoryTuning) -> void:
	var left: Array[KitStation] = things_left(of, tuning)
	var real: Array[KitStation] = left.filter(func(one: KitStation) -> bool: return one.rule != tuning.stations[of.at].rule)
	if not real.is_empty():
		left = real
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("way%d.%d" % [of.dice, of.at])
	var kits: Array[StringName] = KITS.duplicate()
	_shuffle(left, rng)
	_shuffle(kits, rng)
	of.offer.clear()
	for i in mini(TUNING.things, left.size()):
		of.offer.append([left[i].id, kits[i % kits.size()]])


static func _shuffle(what: Array, rng: RandomNumberGenerator) -> void:
	for i in range(what.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var kept_one: Variant = what[i]
		what[i] = what[j]
		what[j] = kept_one


static func _take(of: State, which: int) -> void:
	var one: Array = of.offer[which]
	of.without.append(one[0])
	of.gains.append(one[1])
	of.offer.clear()


## He gives this one up, and goes on.
static func give_up(of: State, which: int) -> void:
	_take(of, which)
	if of.only_try:
		return
	var third: Dictionary = Meta.state().march_third
	if of.at % TUNING.third == 0:
		third = of.to_save()
		third.well = maxf(of.well, TUNING.third_well)
	Meta.state().keep_march(of.to_save(), third)


# --- a run of it -----------------------------------------------------------------

## Once the run has begun.
func begin() -> void:
	run.well_health = run.tuning.well_health * state.well
	run.wear.put_on(state.took)
	run.wave = TUNING.waves[state.at]
	run.first_wave = run.wave + 1
	for kit in run.kits:
		kit.step += state.gains.count(kit.id)
	if goal() == Goal.THUNDERCLAST:
		run.breaker.open_up()
	if state.hand != &"" and run.kit(state.hand).owned and run.hand.id != state.hand:
		run.take_kit(run.kit(state.hand))
	if state.at >= TUNING.deep_from:
		story.talk.moment(&"way.deep", TUNING.deep_after)
	if not state.only_try:
		Meta.state().keep_march(state.to_save(), Meta.state().march_third)


func goal() -> Goal:
	return TUNING.goals[state.at] as Goal


func is_last() -> bool:
	return state.at == story.tuning.stations.size() - 1


## What they say as he gets there: about what he has just given up.
func first_words() -> StringName:
	return &"way.begin" if state.without.is_empty() else StringName("way." + state.without[-1])


func crowd() -> float:
	var times: float = TUNING.crowds[state.at] * (1.0 + TUNING.more_each_time * Meta.state().march_times)
	for one in story.without:
		times *= one.also_crowd
	return times


func tougher() -> float:
	return TUNING.toughers[state.at]


func stones() -> float:
	return TUNING.stones[state.at]


## Whether he is through here once this one is down.
func is_through(stone: KitFoeStone) -> bool:
	return stone.is_breaker or goal() == Goal.FORTRESS


## A place is over, Held or not. The way is kept as it stands then.
func leg_over(held: bool) -> void:
	state.seconds += Cycle.director().play_time
	state.kills += run.kills
	state.downs += run.taln().downs
	state.took = run.wear.took
	state.hand = run.hand.id
	if held:
		state.at += 1
		state.well = minf(1.0, run.well_health / run.tuning.well_health + TUNING.well_back)
		if not is_done():
			_offer(state, story.tuning)
	if state.only_try:
		return
	var meta: Meta = Meta.state()
	meta.reach_on_march(state.at)
	if is_done():
		meta.end_march(state.seconds)
	elif held:
		meta.keep_march(state.to_save(), meta.march_third)
	else:
		meta.keep_march({}, meta.march_third)


## He has been to all nine.
func is_done() -> bool:
	return state.at >= story.tuning.stations.size()


func tick(delta: float) -> void:
	if quiet != Quiet.NOT_YET:
		_tick_quiet(delta)
		return
	_keeps -= delta
	if _keeps > 0.0:
		return
	_keeps = KEEPS_EVERY
	# Whoever leaves in the middle comes back to the Well as it was.
	var now: float = run.well_health / run.tuning.well_health
	if now < state.well and not state.only_try and not run.over:
		state.well = now
		Meta.state().keep_march(state.to_save(), Meta.state().march_third)


## What he should do now; empty: what any run says.
func aim_text() -> String:
	match quiet:
		Quiet.WALK, Quiet.WALL:
			return KitText.MARCH_AIM_MARK if takes_mark() else KitText.MARCH_AIM_WALL
		Quiet.AFTER, Quiet.STILL, Quiet.COMING:
			return " "
	if goal() == Goal.THUNDERCLAST:
		return ""
	if story.has_rule(KitStation.Rule.NAMES):
		return KitText.NAMELESS[&"one" if run.outposts.size() == 1 else &"any"]
	return KitText.AIM_OUTPOSTS[1] if run.outposts.size() == 1 else KitText.MARCH_AIM_ANY


# --- at his wall -----------------------------------------------------------------

## Nobody comes and nothing strikes him any more.
func is_quiet() -> bool:
	return quiet != Quiet.NOT_YET


## The last Thunderclast is down.
func begin_quiet() -> void:
	quiet = Quiet.WALK
	_clock = 0.0
	_slow_left = FALLS_SLOW
	run.swarm().kill_in_radius(run.taln().global_position, 500.0, 999.0)
	run.foes.leave()
	story.mend_ground()
	# What still stands is stone and nothing more.
	for stone in run.outposts:
		stone.is_shut = stone.is_shut or not stone.is_down
	# Nothing goes on without him any more either.
	for kit in run.kits:
		kit.auto_on = false
	run.clock.slow(&"end", 0.35)
	story.talk.hush()
	story.talk.moment(&"way.end1", TUNING.down_after)


## Where the next mark goes, on the ground before it.
func wall_at() -> Vector3:
	var at: Vector3 = run.tally.next_place()
	return Vector3(at.x, 0.0, run.layout.tally_at.y + KitTally.OUT)


## Whether he still has to go there.
func wants_wall() -> bool:
	return quiet in [Quiet.WALK, Quiet.WALL] and not takes_mark()


func _is_near(more: float = 0.0) -> bool:
	var to: Vector3 = run.taln().global_position - wall_at()
	return run.taln().state == KitTaln.State.GROUND and Vector2(to.x, to.z).length() < TUNING.wall_near + more


## Whether the button makes a mark now.
func takes_mark() -> bool:
	return quiet == Quiet.WALL and _is_near(LEAVES)


## One blow of his nail. So many of them make a mark.
func blow() -> void:
	if not takes_mark() or _since_blow < TUNING.blow_every:
		return
	_since_blow = 0.0
	blows += 1
	var at: Vector3 = run.tally.show_fresh(float(blows) / TUNING.blows)
	run.sounds.play(&"chisel", at)
	run.fx.puff(at, 7, KitLook.PALETTE.color(&"bone"), 2.6, 0.09, 0.5)
	if blows < TUNING.blows:
		return
	if not state.only_try:
		Meta.state().mark_station(story.station.id, false)
	run.tally.draw(true)
	quiet = Quiet.AFTER
	_clock = 0.0
	story.talk.moment(&"way.end4", 1.2)
	marked.emit()


func _tick_quiet(delta: float) -> void:
	_clock += delta
	_since_blow += delta
	if _slow_left > 0.0:
		_slow_left -= KitClock.real_delta(delta)
		if _slow_left <= 0.0:
			run.clock.clear(&"end")
	if story.dark:
		story.dark.lift = move_toward(story.dark.lift, TUNING.light_stays if quiet == Quiet.COMING else 1.0, delta / TUNING.light_comes)
	if quiet == Quiet.COMING:
		_lift_picture(delta)
	if run.over:
		_go_dark(delta)
		return
	var busy: bool = story.talk.is_busy()
	match quiet:
		Quiet.WALK:
			if _is_near():
				quiet = Quiet.WALL
				story.talk.moment(&"way.end3", 0.8)
			elif not _told_way and not busy and _clock > TUNING.down_after + TUNING.walk_after:
				_told_way = true
				story.talk.moment(&"way.end2", 0.0)
		Quiet.AFTER:
			_clock = 0.0 if busy else _clock
			if _clock > TUNING.quiet_first:
				quiet = Quiet.STILL
				_clock = 0.0
				story.talk.moment(&"way.end5", 0.0)
		Quiet.STILL:
			_clock = 0.0 if busy else _clock
			if _clock > TUNING.quiet_then:
				_they_come()
		Quiet.COMING:
			_clock = 0.0 if busy else _clock
			if _clock > TUNING.comes_for:
				run.finish(Cycle.Outcome.HELD)


func _they_come() -> void:
	quiet = Quiet.COMING
	_clock = 0.0
	var from: Vector3 = run.within_map(wall_at() + Vector3.FORWARD * TUNING.comes_from, 4.0)
	for i in 3:
		run.send_ring(run.walker, TUNING.comes / 3, run.within_map(Vector3((i - 1) * run.map_rect.size.x * 0.3, 0.0, from.z), 4.0), 9.0)
	run.sounds.tell(&"wave", 0.84, 0.8)
	story.talk.moment(&"way.end6", 1.6)


## Up over the wall, so that he and all of them are in it.
func _lift_picture(delta: float) -> void:
	var camera: KitCamera = run.camera()
	var down: float = deg_to_rad(TUNING.lift_pitch)
	var from: Vector3 = run.taln().global_position + Vector3(0.0, TUNING.lift_up, TUNING.lift_back)
	camera.lifted = Transform3D(Basis.looking_at(Vector3(0.0, sin(down), -cos(down))), from)
	camera.lifted_over = 0.0
	camera.lifted_share = minf(1.0, camera.lifted_share + KitClock.real_delta(delta) / TUNING.lift_for)


## The picture goes out: it doesn't end there, only this does.
func _go_dark(delta: float) -> void:
	if _dark == null:
		var over := CanvasLayer.new()
		over.layer = 40
		add_child(over)
		_dark = ColorRect.new()
		_dark.color = Color(0.0, 0.0, 0.0, 0.0)
		_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		over.add_child(_dark)
		_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.color.a = minf(1.0, _dark.color.a + KitClock.real_delta(delta) / GOES_DARK)
