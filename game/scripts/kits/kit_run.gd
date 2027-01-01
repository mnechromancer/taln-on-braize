class_name KitRun
extends GrayboxStation
## The four-kit run (P2-41, spec v1.54): one map (KitMapLayout), an outpost on
## each of its roads and the breaker behind them, played with all four of Taln's kits. It
## uses the station's swarm, structures, ground, cycle, pause and telemetry,
## and leaves out what the four kits replace: the Loadout, Toa'uma, leveling,
## Agony and bargains stay off here until the progression pass.
##
## The run owns what every kit shares: the waves and the Well, Braize's stones,
## the Well's guards, what lands on whom, and the questions kits ask (what does
## he aim at, what stands here). KitHands turns buttons into calls, KitProgress
## says what he gets next, and the kits do the rest.

## He left the ground of his own will, from here.
signal threw_himself(at: Vector3)
## He is about to come down here, this wide.
signal landing_on(at: Vector3, radius: float)
signal landed_hard(at: Vector3, speed: float, hits: int)
signal struck_eye(eye: bool)
signal wave_sent(index: int)
signal outpost_fell(stone: KitFoeStone)
## So many of them were under one of a Fortress's nine.
signal crushed(hits: int)
## One of his walls crushed so many as it stopped.
signal wall_crushed(hits: int)
signal breaker_opened
signal breaker_rose
## A Thunderclast that doesn't throw has marked where it will be (for him?), and
## what came of it (KitHabit.WALL, ...).
signal habit_marked(for_him: bool)
signal habit_ended(by: StringName)
## It burns again, after a no (KitFinal).
signal well_back
signal well_hit(amount: float)
## The Thunderclast has got to the Well, and strikes it from now on.
signal breaker_there
## Its stone came down where he looked, on so many of theirs (KitRide).
signal threw_for_him(at: Vector3, hits: int)
## Who joins the Well's guards on this road from now on, its outpost being down.
signal road_won(road: int)
## Two kits did something together: the first time, and every time.
signal combo_done(id: StringName, at: Vector3, first: bool)
signal said(text: String)
## The same, where it is about to hurt him or his: it is said as well.
signal warned(text: String)
## What he was warned of is over: it needn't stand there any longer.
signal settled(text: String)
signal popped(text: String, at: Vector3)
signal ended(outcome: Cycle.Outcome)
## Past the start screen, with this kit or with everything.
signal began(first: StringName, everything: bool)

const WALL_LAYER := 1
## From here on he is up high.
const HIGH := 2.5
## So near the Thunderclast is in the Well.
const STONE_IN := 7.0

## His seconds on a kind of ground, whoever fell meanwhile, and what he lost.
class OnGround:
	var seconds: float = 0.0
	var kills: int = 0
	var hurt: float = 0.0

const GUARD: KitUnitTuning = preload("res://data/tuning/kits/units/guard.tres")
## Guards stand this far apart where they come from (m).
const GUARDS_APART := 1.8
## What goes on for as long as they stand there is told this seldom (s).
const TOLD_EVERY: Dictionary[StringName, float] = {&"mason": 9.0, &"rampart": 9.0, &"lit": 9.0, &"carry": 9.0, &"foul": 9.0}
const EYE_OPEN := 4.5
const EYE_EVERY := 8.0
## Told of one that opens no farther off than this.
const EYE_NEAR := 60.0
## As high as his own eyes (m).
const EYE_FROM := 1.6
## Those who weren't there are counted together for so long, and said no oftener than that.
const GONE_TOGETHER := 0.3
const GONE_AGAIN := 1.5

@export var tuning: KitRunTuning = preload("res://data/tuning/kits/kit_run_tuning.tres")
@export var walker: SwarmType = preload("res://data/swarm/kits/kit_walker.tres")
@export var runner: SwarmType = preload("res://data/swarm/kits/kit_runner.tres")
@export var slinger: SwarmType = preload("res://data/swarm/kits/kit_slinger.tres")
@export var brute: SwarmType = preload("res://data/swarm/kits/kit_brute.tres")
## The map: its roads and places, and what is different about a run on it.
@export var layout: KitMapLayout

## The ground he may be on (x, z).
var map_rect: Rect2:
	get:
		return layout.rect if layout else Rect2()
var kits: Array[Kit] = []
var hand: Kit
var scent: KitScent
## What the kits he has put away know of him.
var sense: KitSense
## Who is about to get into the Well.
var watch: KitWatch
var pillars: KitPillars
var outposts: Array[KitFoeStone] = []
## What those do whose nine stones go round them (KitRoad.fort); empty on most maps.
var wheels: Array[KitWheel] = []
var breaker: KitFoeStone
var breaker_walks: bool = false
## How long it has knelt there and could be hurt.
var _open_for: float = 0.0
## What he was told as it got up.
var _rose: String = ""
## He began with all four kits.
var _everything: bool = false
## The kit it began with: he goes again with the same one.
var began_with: StringName = &""
## Which way it walks now; towards the Well until it has taken a step.
var breaker_way: Vector3 = Vector3.BACK
var well_health: float = 0.0
var wave: int = 0
## The number of the first wave he sees here. On the whole way he has some behind him.
var first_wave: int = 1
## The roads the last wave came down.
var wave_roads: Array[int] = []
var combos: Dictionary[StringName, int] = {}
## Everything counted once more for the end screen.
var over: bool = false

## "ground.kit": how he did on each kind of ground (KitMapLayout.stretches), by the kit in his hand.
var by_ground: Dictionary[String, OnGround] = {}

## What its Thunderclast does when it is another than the one that throws (P2-85, P2-86); null for that one.
var habit: KitHabit
## The enemies with a trade, and the elites (P2-49).
var foes: KitFoes
## What the crowd does about him (P2-161).
var minds: KitMinds
## The Fused of a Desolation (P2-173).
var fused: KitFused
## The station this run is, if it is one of his story's (P2-51).
var story: KitStory
## The cycle of Desolations this run is a part of (P2-173), or null.
var cycle: KitCycle
## What Toa'uma bets he can't do (P2-116).
var bets: KitBets
## What is unlike his other runs (P2-118).
var noticed: KitNoticed
## What each thing he put points into has done in this run (P2-180).
var worth: KitWorth
## What two of his kits do together, where he has picked it (P2-182).
var pairs: KitPair
## What is played under it all (P2-87).
var music: KitMusic
## Whether the picture comes fast enough (P2-89).
var speed: KitSpeed
## What he left on this map before (P2-94).
var remains: KitRemains
## Whether this run goes on after a Thunderclast, and what comes then (P2-144).
var onward: KitOnward
## How many come by how his last runs went.
var answer: KitAnswer
## He is up on a Thunderclast that walks (P2-146).
var ride: KitRide
## Practice: one of theirs again and again, and no run (P2-147).
var practice: KitPractice
## While everything that stands is taken away for the next beginning: nobody falls then (P2-150).
var clears_away: bool = false
## What blows take off him (P2-134).
var wear: KitWear
## Whoever of them has one of his plates (P2-163).
var thief: KitThief
## The best blow of this run, filmed (P2-139).
var moment: KitMoment
var chunks: KitChunks
var feel: KitFeel
## What a blow of his own looks like (P2-175).
var hits: KitHits
## What hangs under the map (P2-112).
var roots: KitRoots
## Whether a light behind the map went out with this run (1), or came back (-1).
var light_turned: int = 0
## Whether he came down faster in this run than in any before.
var beat_fastest: bool = false
## While he is shown what stands behind a map he hasn't been on, or null.
var first_look: KitFirstLook
## The camera on its way up to the light he put out, once the run is over.
var last_look: KitLastLook
## The ways through a wall, on a map that has them.
var gates: KitGates
## The rings that turn round the Well, where a map has some (P2-142).
var turns: KitTurns
## His marks on a wall, on a map that has it.
var tally: KitTally
var rng := RandomNumberGenerator.new()
var _next_wave: float = 0.0
var _next_eye: float = 0.0
var _next_throw: float = 0.0
var _next_slam: float = 0.0
## {at, left} of slams on their way.
var _slams: Array[Dictionary] = []
var _walk_road: int = 0
var _walk_leg: int = 0
var _stride: float = 0.0
var _combo_told: Dictionary[StringName, float] = {}
## How often he has been told what a Fortress whose nine go round it does (KitText.WHEEL).
var _wheel_told: Dictionary[StringName, int] = {}
var _clock: float = 0.0
var _go_under: bool = false
var _units: Array[KitUnit] = []
## Who has reached the Well, and on which tick: the swarm takes them away a
## step later, and nobody costs it twice.
var _arrived: Dictionary[int, int] = {}
## Of those who aren't there: how many went since he was last told, and where.
var _gone: int = 0
var _gone_at: Vector3 = Vector3.ZERO
var _gone_left: float = 0.0
var _end_left: float = -1.0
## How it ended, once the Well is dark: a blow of the Thunderclast, or else so
## many of them got in one by one.
var stone_got_in: bool = false
var got_in: int = 0
## Of those, how many while he was far from the Well, and while he was down (P2-157).
var got_in_far: int = 0
var got_in_down: int = 0
## The Thunderclast stands at the Well and strikes it, and how often it has (P2-145).
var strikes_well: bool = false
var well_blows: int = 0
var _next_blow: float = 0.0
## Where the last one of them came in.
var got_in_at: Vector3 = Vector3.ZERO
var _counted_kills: int = 0
var _counted_health: float = 0.0

@onready var clock: KitClock = $KitClock
@onready var fx: KitFx = $KitFx
@onready var shots: KitShots = $KitShots
@onready var sounds: KitSounds = $KitSounds
@onready var hands: KitHands = $KitHands
@onready var progress: KitProgress = $KitProgress
@onready var figures: KitFigures = $KitFigures


func _enter_tree() -> void:
	KitCurtain.cover(get_tree())


func _ready() -> void:
	var stones: Node = $FoeStones
	for stone: KitFoeStone in stones.get_children():
		if stone.is_breaker:
			breaker = stone
		else:
			outposts.append(stone)
	super._ready()
	# What the four kits replace stays off here.
	for path: String in ["Loadout", "Leveling", "AgonyMeter", "Toauma", "Shoulder", "Anchored", "Fracture"]:
		_taln.get_node(path).process_mode = Node.PROCESS_MODE_DISABLED
	for path: String in ["SpawnDirector", "Well", "Catalysis", "LevelUpMenu"]:
		get_node(path).process_mode = Node.PROCESS_MODE_DISABLED
	_spawner.paused = true
	_taln.health.clear_armor_bonus(&"aspect")
	var body: KitTaln = taln()
	body.swarm = _swarm
	body.bounds = map_rect.grow(-0.7)
	body.over_him = stone_over
	camera().map_rect = map_rect
	PlaySettings.read()
	_fit_window()
	get_window().size_changed.connect(_fit_window)
	pause_menu.settings.picture.tuned_view = camera().kit_tuning.fov_deg
	pause_menu.settings.picture.turned.connect(func(id: StringName) -> void:
		if id in [&"fine", &"pixels"]:
			_draw_as_set())
	scent = KitScent.new()
	scent.run = self
	scent.range_m = tuning.taln_pull
	_structures.add(scent, _taln.global_position, 0)
	# They go for the Well; whoever stands near enough draws them off it.
	_swarm.set_use_awareness(true)
	_swarm.set_known(true)
	_swarm.set_known_position(well_at())
	_swarm.enemy_threw.connect(_on_enemy_threw)
	_structures.lost.connect(func(gone: Structure, _by_swarm: bool) -> void:
		if gone is KitUnit:
			_units.erase(gone))
	body.went_down.connect(_on_went_down)
	body.came_back.connect(func() -> void: _camera_rig.call(&"recenter"))
	for stone in outposts:
		if layout.land:
			stone.be_of_rock(layout.land.well)
		if layout.roads[stone.road].fort == KitFoeStone.WHEEL and KitFoeStone.FORT.on:
			var wheel := KitWheel.new(self, stone)
			wheel.marked.connect(func(goes_in: bool) -> void: _tell_of(wheel, &"in" if goes_in else &"out"))
			wheel.got_stuck.connect(func(_by: StringName) -> void: _tell_of(wheel, &"stuck"))
			wheels.append(wheel)
	for stone in all_stones():
		stone.chipped.connect(_on_chipped.bind(stone))
		stone.fell.connect(_on_stone_fell)
		stone.broke.connect(_on_stone_broke)
	sense = KitSense.new(self)
	watch = KitWatch.new(self)
	pillars = KitPillars.new(self)
	for kit: Kit in $Kits.get_children():
		kits.append(kit)
		kit.set_up(self)
	hands.set_up(self)
	progress.set_up(self)
	foes = KitFoes.new()
	foes.name = "KitFoes"
	add_child(foes)
	foes.set_up(self)
	minds = KitMinds.new(self)
	add_child(minds)
	fused = KitFused.new(self)
	add_child(fused)
	ride = KitRide.new(self)
	ride.shakes.connect(func() -> void:
		if ride.rides <= 2:
			warn(KitText.RIDE_SHAKES))
	ride.got_off.connect(func(_thrown: bool) -> void: settle(KitText.RIDE_SHAKES))
	story = KitStory.new()
	story.name = "KitStory"
	add_child(story)
	story.set_up(self)
	onward = KitOnward.new(self)
	onward.all_stand.connect(func() -> void: say(KitText.ONWARD_STANDS[mini(outposts.size(), 2) - 1]))
	answer = KitAnswer.new(self)
	practice = KitPractice.new(self)
	practice.stop()
	bets = KitBets.new(self)
	noticed = KitNoticed.new(self)
	worth = KitWorth.new(self)
	pairs = KitPair.new(self)
	add_child(pairs)
	if not layout.gates.is_empty() or not layout.rings.is_empty():
		# Which way is open changes the road, and the map's file is everybody's.
		layout = layout.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	if not layout.rings.is_empty():
		turns = KitTurns.new(self)
		add_child(turns)
		turns.taken.connect(func(ring: KitTurns.Ring) -> void: say(KitText.RINGS[ring.def.id]))
		turns.caught.connect(_on_ring_caught)
	if not layout.gates.is_empty():
		gates = KitGates.new()
		gates.name = "KitGates"
		add_child(gates)
		gates.set_up(self)
	wear = KitWear.new(self)
	add_child(wear)
	thief = KitThief.new(self)
	add_child(thief)
	feel = KitFeel.new(self)
	add_child(KitWarm.new())
	hits = KitHits.new(self)
	add_child(hits)
	add_child(KitAims.new(self))
	chunks = KitChunks.new(self)
	add_child(chunks)
	moment = KitMoment.new(self)
	add_child(moment)
	moment.set_up()
	figures.set_up(self)
	if layout.tally_wide > 0.0:
		tally = KitTally.new(self)
		add_child(tally)
	sounds.set_up(self)
	music = KitMusic.new()
	music.name = "KitMusic"
	add_child(music)
	music.set_up(self)
	speed = KitSpeed.new(self)
	speed.name = "KitSpeed"
	add_child(speed)
	speed.stepped.connect(_draw_as_set)
	remains = KitRemains.new(self)
	add_child(remains)
	roots = KitRoots.new(self)
	add_child(roots)
	($KitHud as KitHud).set_up()
	($KitMenu as KitMenu).set_up()
	Cycle.director().scene_override = scene_file_path if get_tree().current_scene == self else Cycle.director().scene_override


## The picture as he set it, or as fast as the game has to make it.
func _draw_as_set() -> void:
	var place: KitPlace = $KitPlace
	place.set_lines(PlaySettings.share_of_lines())
	place.set_fine(PlaySettings.is_fine())


## The player's own settings, on the window as big as it is now.
func _fit_window() -> void:
	PlaySettings.apply(get_window())


func _holds_for_start() -> bool:
	return true


## Which Thunderclast there is here: the station's, or else the map's. In a run that
## goes on they take turns.
func clast_kind() -> StringName:
	if onward.on:
		return onward.kind
	return story.station.clast if story.is_on() and story.station.clast != &"" else layout.clast


## Begins with one kit, or with everything. for_practice: KitPractice does, and says who comes.
func begin(first: StringName, everything: bool = false, for_practice: bool = false) -> void:
	Meta.state().damaged = SaveFile.Was.FINE
	if not for_practice:
		practice.stop()
	onward.reset()
	make_clast(clast_kind())
	Cycle.director().begin_cycle(self)
	onward.begin(clast_kind())
	answer.begin()
	_everything = everything
	began_with = first
	progress.begin(first, everything)
	for stone in all_stones():
		stone.set_up(full_health(stone), stone.is_shut)
	take_kit(kit(first))
	if cycle:
		cycle.begin()
	remains.lay_out()
	if camera().lifted_share > 0.0:
		# From the start screen's picture on to him.
		camera().recenter()
		camera().sinks_in = KitLandmark.TUNING.title_seconds
	else:
		# Down from the whole map to behind his shoulder.
		camera().show_all()
		camera().set_view(KitCamera.View.BEHIND)
	began.emit(first, everything)


## This one's body, and what it does.
func make_clast(kind: StringName) -> void:
	breaker.be(kind)
	breaker.global_position = KitMapLayout.on_ground(layout.breaker)
	habit = KitHabit.of(kind, self)
	if habit:
		habit.marked.connect(_on_habit_marked)
		habit.stopped.connect(_on_habit_ended)


## What a Fortress or the Thunderclast begins with, by the run, the station, the map and
## how often they have stood up again.
func full_health(stone: KitFoeStone) -> float:
	var much: float = tuning.breaker_health if stone.is_breaker else tuning.outpost_health
	if practice.on:
		return much * practice.tuning.stones
	much *= (tuning.everything_health * (progress.stone_size() if cycle else 1.0) if _everything and not progress.is_settled() else progress.stone_size()) * (cycle.stones() if cycle else 1.0) * story.stones() * onward.tougher() * tuning.hard_stones[how_hard()]
	much *= 1.0 if stone.is_breaker else story.fortress()
	return much if story.is_on() else much * (layout.clast_times if stone.is_breaker else layout.fortress_times)


## On to the next run, whatever that is: dark first, or this one's last picture
## stands still for as long as the other one takes to load.
func leave() -> void:
	KitCurtain.cover(get_tree())
	await get_tree().process_frame
	Cycle.director().begin_next_cycle(0, true)


func has_everything() -> bool:
	return _everything


## Whether anybody can walk here yet: the ground gets measured after a few ticks (StationGround).
func has_ground() -> bool:
	return _ground.is_ground_data_ready()


func reset_for_cycle() -> void:
	clears_away = true
	super.reset_for_cycle()
	clears_away = false
	if hits:
		hits.clear()
	_units.clear()
	rng.seed = Cycle.director().seed_for("kits")
	_spawner.paused = true
	_structures.add(_fresh_scent(), _taln.global_position, 0)
	for one in kits:
		one.reset()
	hand = null
	well_health = tuning.well_health
	for stone in outposts:
		stone.set_up(tuning.outpost_health, false)
	breaker.set_up(tuning.breaker_health, true)
	breaker_walks = false
	_open_for = 0.0
	breaker_way = Vector3.BACK
	wave = 0
	first_wave = 1
	wave_roads.clear()
	combos.clear()
	by_ground.clear()
	_counted_kills = 0
	watch.reset()
	chunks.clear()
	pillars.reset()
	for wheel in wheels:
		wheel.reset()
	if habit:
		habit.reset()
	over = false
	stone_got_in = false
	strikes_well = false
	well_blows = 0
	ride.reset()
	got_in = 0
	got_in_far = 0
	got_in_down = 0
	light_turned = 0
	if last_look:
		last_look.free()
		last_look = null
		camera().lifted_share = 0.0
	_next_wave = tuning.first_wave
	_next_eye = 5.0
	_next_throw = 2.0
	_next_slam = tuning.slam_interval
	_slams.clear()
	_clock = 0.0
	clock.reset()
	foes.reset()
	minds.reset()
	worth.reset()
	pairs.reset()
	fused.reset()
	if gates:
		gates.reset()
	if turns:
		turns.reset()
	shots.clear_all()
	taln().reset_body(taln().home)
	wear.clear()
	thief.clear()
	camera().recenter()


## clear_all took the old one along.
func _fresh_scent() -> KitScent:
	scent = KitScent.new()
	scent.run = self
	scent.range_m = tuning.taln_pull
	return scent


# --- who is who ------------------------------------------------------------------

func taln() -> KitTaln:
	return _taln as KitTaln


func camera() -> KitCamera:
	return _camera_rig as KitCamera


func swarm() -> SwarmServer:
	return _swarm


func structures() -> Structures:
	return _structures


func kit(id: StringName) -> Kit:
	for one in kits:
		if one.id == id:
			return one
	return null


func meteor() -> MeteorKit:
	return kit(&"meteor") as MeteorKit


func plague() -> PlagueKit:
	return kit(&"plague") as PlagueKit


func earth() -> EarthKit:
	return kit(&"earth") as EarthKit


func summon() -> SummonKit:
	return kit(&"summon") as SummonKit


func owned_kits() -> Array[Kit]:
	return kits.filter(func(one: Kit) -> bool: return one.owned)


func take_kit(to: Kit) -> void:
	if to == null or not to.owned or to == hand:
		return
	if hand:
		hand.put_away()
	hand = to
	to.take()


func well_at() -> Vector3:
	return ($KitWell as Node3D).global_position


func all_stones() -> Array[KitFoeStone]:
	var all: Array[KitFoeStone] = outposts.duplicate()
	all.append(breaker)
	return all


## Braize's stones that can be hurt now.
func foe_stones() -> Array[KitFoeStone]:
	return all_stones().filter(func(s: KitFoeStone) -> bool: return not s.is_down and not s.is_shut and not s.is_under)


## Whether whoever has this id counts for much: a brute, an elite.
func is_big(type_id: StringName) -> bool:
	return type_id == brute.id or KitFoes.ELITES.has(type_id) or KitFused.KINDS.has(type_id)


## Whoever has a bar at the top: his Fused before the elites.
func bar_foes() -> Array[KitFoes.Foe]:
	return fused.known() + foes.elites()


## Left, middle or right, as the player reads it.
func side_of(outpost: KitFoeStone) -> String:
	return KitText.SIDES[layout.roads[outpost.road].id]


func foe_stone_near(at: Vector3, radius: float) -> KitFoeStone:
	var best: KitFoeStone
	for stone in foe_stones():
		if stone.gap_to(at) <= radius and (best == null or stone.gap_to(at) < best.gap_to(at)):
			best = stone
	return best


func foe_stones_within(at: Vector3, radius: float) -> Array[KitFoeStone]:
	return foe_stones().filter(func(s: KitFoeStone) -> bool: return s.gap_to(at) <= radius)


func add_unit(sort: StringName, def: KitUnitTuning, at: Vector3, seconds: float = INF, big: float = 1.0, body: int = -1) -> KitUnit:
	var unit := KitUnit.new()
	unit.run = self
	unit.sort = sort
	unit.body = body if body >= 0 else figures.next_body(sort)
	unit.kind = &"kit_warden" if sort == &"warden" else StringName("kit_" + sort)
	unit.def = def
	unit.big = big
	unit.max_hp = def.hp * (cycle.bronze() if cycle else 1.0)
	unit.pull_radius = def.pull
	unit.body_radius = def.radius * big
	unit.lifetime_left = seconds
	unit.lives = seconds
	at.y = 0.0
	_structures.add(unit, at, 0)
	return unit


## Gone without falling: he went into something bigger.
func lose_unit(unit: KitUnit) -> void:
	unit._gone = true
	summon().ranks.forget(unit)
	_units.erase(unit)
	unit.queue_free()


## Everyone who fights beside him.
func units() -> Array[KitUnit]:
	return _units


func units_near(at: Vector3, radius: float) -> Array[KitUnit]:
	return _units.filter(func(u: KitUnit) -> bool: return u.global_position.distance_to(at) <= radius)


func blocks_near(at: Vector3, radius: float) -> Array[KitBlock]:
	var out: Array[KitBlock] = []
	for wall in earth().walls:
		for block in wall.blocks:
			if is_instance_valid(block) and not block._gone and block.global_position.distance_to(at) <= radius:
				out.append(block)
	return out


func towers_near(at: Vector3, radius: float) -> Array[KitTower]:
	var out: Array[KitTower] = []
	for tower: KitTower in _structures.of_kind(&"kit_tower"):
		if Vector2(tower.global_position.x - at.x, tower.global_position.z - at.z).length() <= radius:
			out.append(tower)
	return out


func seams_near(at: Vector3, radius: float) -> Array[KitSeam]:
	var out: Array[KitSeam] = []
	for seam: KitSeam in $Seams.get_children():
		if Vector2(seam.global_position.x - at.x, seam.global_position.z - at.z).length() <= radius:
			out.append(seam)
	return out


func seam_near(at: Vector3, radius: float) -> KitSeam:
	var best: KitSeam
	for seam in seams_near(at, radius):
		if seam.is_open() and (best == null or seam.global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = seam
	return best


func in_lantern_light(at: Vector3) -> bool:
	return _units.any(func(u: KitUnit) -> bool: return u.sort == &"lantern" and u.global_position.distance_to(at) < 8.0)


func on_a_tower() -> bool:
	var at: Vector3 = _taln.global_position
	return taln().state == KitTaln.State.GROUND and at.y > 3.4 and not towers_near(at, 1.6).is_empty()


## On top of a pillar, on high ground or on a tower.
func is_up_high() -> bool:
	return on_a_tower() or (taln().state == KitTaln.State.GROUND and _taln.global_position.y > HIGH and stone_over(_taln.global_position) != null)


# --- the ground ------------------------------------------------------------------

func on_map(at: Vector3, inside: float = 0.0) -> bool:
	return map_rect.grow(-inside).has_point(Vector2(at.x, at.z))


func within_map(at: Vector3, inside: float) -> Vector3:
	var room: Rect2 = map_rect.grow(-inside)
	return Vector3(clampf(at.x, room.position.x, room.end.x), at.y, clampf(at.z, room.position.y, room.end.y))


## Nobody can stand there: off the map, or in a stone.
func is_shut_at(at: Vector3) -> bool:
	return not on_map(at, 0.8) or _ground.is_blocked_at(at.x, at.z)


## How high the ground or whatever stands on it is here. for_units: only the
## map's own stone.
func top_of(at: Vector3, for_units: bool = false) -> float:
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, 40.0, at.z), Vector3(at.x, -1.0, at.z), WALL_LAYER)
	query.exclude = [_taln.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return 0.0
	if for_units and not (hit.collider is KitStone or hit.collider is StationGround):
		return 0.0
	return maxf(hit.position.y, 0.0)


## The pillar or the high ground over a place, or null.
func stone_over(at: Vector3) -> KitStone:
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, 40.0, at.z), Vector3(at.x, -1.0, at.z), WALL_LAYER)
	query.exclude = [_taln.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return null if hit.is_empty() else hit.collider as KitStone


## Which way those around push something that stands there. Nothing if there is nobody.
func pushed_by(at: Vector3, radius: float) -> Vector3:
	var way := Vector3.ZERO
	for slot: int in swarm().indices_in_radius(at, radius):
		way += (at - swarm().get_enemy_position(slot)) * Vector3(1.0, 0.0, 1.0)
	return way.normalized()


## Whether anything stands within this far of a place on the ground.
func is_stone_at(at: Vector3, radius: float) -> bool:
	return stone_touching(at, [], radius) != null


func stone_touching(at: Vector3, but_for: Array[KitBlock], radius: float = 0.5, nor_these: Array[CollisionObject3D] = []) -> Object:
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(), Vector3(at.x, 1.0 + radius, at.z))
	query.collision_mask = WALL_LAYER
	var skip: Array[RID] = [_taln.get_rid(), _ground.get_rid()]
	for block in but_for:
		if is_instance_valid(block):
			skip.append(block.body.get_rid())
	for one in nor_these:
		skip.append(one.get_rid())
	query.exclude = skip
	var found: Array[Dictionary] = get_world_3d().direct_space_state.intersect_shape(query, 1)
	return null if found.is_empty() else found[0].collider


## A step over the ground that goes round what stands there.
func slide(from: Vector3, by: Vector3, inside: float) -> Vector3:
	var to: Vector3 = within_map(from + by, inside)
	if not _ground.is_blocked_at(to.x, to.z) or _ground.is_blocked_at(from.x, from.z):
		return to
	# Along whichever side is free; straight against it, off to one side.
	if not _ground.is_blocked_at(to.x, from.z) and absf(by.x) > 0.002:
		return Vector3(to.x, to.y, from.z)
	if not _ground.is_blocked_at(from.x, to.z) and absf(by.z) > 0.002:
		return Vector3(from.x, to.y, to.z)
	var aside: Vector3 = within_map(from + Vector3(by.z, 0.0, -by.x), inside)
	return aside if not _ground.is_blocked_at(aside.x, aside.z) else from


func open_near(at: Vector3) -> Vector3:
	at = within_map(at, 1.0)
	at.y = 0.0
	for ring in 12:
		for spoke in (1 if ring == 0 else 8):
			var spot: Vector3 = at + Vector3(sin(TAU * spoke / 8.0), 0.0, cos(TAU * spoke / 8.0)) * ring
			if on_map(spot, 0.8) and not _ground.is_blocked_at(spot.x, spot.z):
				return spot
	return at


## What the middle of the view is on, enemies too: {point, slot (or -1), eye, stone}.
func aim(most: float, pad: float = 0.05) -> Dictionary:
	var cam: KitCamera = camera()
	var point: Vector3 = cam.aim_point(most)
	var from: Vector3 = cam.view_camera().global_position
	var dir: Vector3 = (point - from).normalized()
	if cam.aim_override != null:
		from = _taln.global_position + Vector3.UP * 1.5
		dir = (point - from).normalized()
	var length: float = from.distance_to(point) + 0.3
	# Not whoever stands between the camera and his back.
	var skip: float = maxf(0.0, (_taln.global_position + Vector3.UP - from).dot(dir)) if cam.view == KitCamera.View.BEHIND else 0.0
	# One of those that go round a Fortress may be in between.
	var chest: Vector3 = _taln.global_position + Vector3.UP * 1.5
	var ring: Dictionary = ring_hit(chest, (point - chest).normalized(), chest.distance_to(point))
	if not ring.is_empty():
		point = chest + (point - chest).normalized() * (ring.along as float)
		length = minf(length, from.distance_to(point))
	var struck: PackedFloat32Array = _swarm.ray_hits(from, dir, length, pad)
	for k in range(0, struck.size(), 3):
		if struck[k + 1] > skip:
			return {"point": from + dir * struck[k + 1], "slot": int(struck[k]), "eye": struck[k + 2] > 0.5, "stone": null}
	var stone: KitFoeStone = ring.get("stone")
	for one in foe_stones():
		if one.gap_to(point) < 0.6 and point.y < one.height + 0.5:
			stone = one
	return {"point": point, "slot": -1, "eye": false, "stone": stone}


# --- what kits tell everyone -----------------------------------------------------

func say(text: String) -> void:
	said.emit(text)


## What he has to get out of, or what comes for the Well. It has a place of its
## own on the screen, so nothing he did well is said over it.
func warn(text: String) -> void:
	warned.emit(text)
	said.emit(text)


func settle(text: String) -> void:
	settled.emit(text)


func pop(text: String, at: Vector3) -> void:
	popped.emit(text, at)


func shake(much: float) -> void:
	_camera_rig.add_trauma(much)
	hands.pad.shake(much)


## Two kits did something together. again: not more often than this (s).
func combo(id: StringName, at: Vector3, again: float = 0.4) -> void:
	if _clock - _combo_told.get(id, -99.0) < maxf(again, TOLD_EVERY.get(id, 0.0)):
		return
	_combo_told[id] = _clock
	combos[id] = combos.get(id, 0) + 1
	combo_done.emit(id, at, combos[id] == 1)


## He goes in at the end of this step (a drop with Shift held).
func go_under_soon() -> void:
	_go_under = true


## Landing on a bull or the giant throws him on where he looks.
func springs_off(at: Vector3, speed: float) -> Vector3:
	for unit in _units:
		if (unit.sort == &"bull" or unit.sort == &"giant") \
				and Vector2(unit.global_position.x - at.x, unit.global_position.z - at.z).length() < unit.radius_now() + 1.9:
			var along: float = clampf(speed, 17.0, 40.0)
			combo(&"spring", at)
			return hands.look_flat() * along + Vector3.UP * (9.0 + along * 0.16)
	return Vector3.ZERO


func wall_stopped(wall: KitWall, at: Vector3, hard: bool) -> void:
	fx.puff(at + Vector3.UP * 0.8, 20, KitLook.PALETTE.color(&"bone"), 8.0)
	hits.slams(wall, hard)
	sounds.play(&"slam", at, 1.0 if hard else 0.6)
	if at.distance_to(_taln.global_position) < 40.0:
		shake(0.35)
	if wall.crushed > 0:
		pop(KitText.CRUSHED % wall.crushed, at + Vector3.UP * 2.4)
		wall_crushed.emit(wall.crushed)


# --- every frame -----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if Cycle.director().station != self:
		return
	_units.clear()
	for structure in _structures.standing():
		if structure is KitUnit:
			_units.append(structure)
	if cycle and cycle.days:
		cycle.days.tick(delta)
		return
	taln().mends = cycle.mends_him() if cycle else 1.0
	taln().takes = story.taken() * tuning.hard_taken[how_hard()]
	hands.tick(delta)
	if _go_under:
		_go_under = false
		taln().go_under()
		camera().set_view(KitCamera.View.UNDER)
	for one in kits:
		one.tick(delta)
	pillars.tick(delta)
	_say_gone(delta)
	if over:
		if story.is_quiet():
			story.march.tick(delta)
		if _end_left > 0.0 and (last_look == null or last_look.is_over):
			_end_left -= KitClock.real_delta(delta)
			if _end_left <= 0.0:
				ended.emit(Cycle.director().outcome)
		return
	_clock += delta
	if story.is_quiet():
		story.tick(delta)
		return
	onward.tick(delta)
	practice.tick(delta)
	sense.step(delta)
	if not practice.on:
		progress.tick(delta)
	_send_waves(delta)
	_walk_guards()
	foes.tick(delta)
	minds.tick(delta)
	fused.tick(delta)
	if cycle:
		cycle.tick(delta)
		if over:
			return
	story.tick(delta)
	bets.tick(delta)
	noticed.tick(delta)
	remains.tick(delta)
	wear.tick(delta)
	if gates:
		gates.tick(delta)
	if turns:
		turns.tick(delta)
	_watch_well()
	watch.tick(delta)
	_clear_the_way()
	_count_ground(delta)
	_open_eyes(delta)
	_outposts_throw(delta)
	_run_slams(delta)
	if breaker_walks and not breaker.is_down:
		if habit == null or habit.is_free():
			if strikes_well:
				_strike_well(delta)
			else:
				_walk_breaker(delta)
	elif breaker_kneels():
		_open_for += delta
		if kneels_left() <= 0.0:
			# It tears itself loose, no stronger than if he had made it get up.
			breaker.hp = minf(breaker.hp, breaker.max_hp * tuning.rises_at)
			_rise()
	ride.tick(delta)


func _process(_delta: float) -> void:
	if Cycle.director().station != self or not meteor():
		return
	var body: KitTaln = taln()
	var fast: bool = body.in_reach() and body.whole_speed() > body.body.move_speed + 3.0
	fx.trail(KitLook.seen(body) + Vector3.UP, fast, KitLook.kit_color(&"meteor"))


## Whoever wasn't there is no kill.
func _on_enemy_died(type_id: StringName, at: Vector3, rewarded: bool) -> void:
	if type_id != KitStory.NOT_THERE:
		super._on_enemy_died(type_id, at, rewarded)
	elif rewarded:
		fx.puff(at + Vector3.UP * 0.8, 12, KitLook.PALETTE.color(&"well_glow"), 3.0, 0.34)
		fx.ring(at, 1.1, KitLook.PALETTE.color(&"well_glow"), 0.5)
		_gone += 1
		_gone_at = at
		_gone_left = maxf(_gone_left, GONE_TOGETHER)


## He is told how many he went right through.
func _say_gone(delta: float) -> void:
	_gone_left -= delta
	if _gone > 0 and _gone_left <= 0.0:
		pop(KitText.NOT_THERE % _gone, _gone_at + Vector3.UP * 1.8)
		_gone = 0
		_gone_left = GONE_AGAIN


# --- waves and the Well ----------------------------------------------------------

func _outpost_on(road: int) -> KitFoeStone:
	for stone in outposts:
		if stone.road == road:
			return stone
	return null


func _wave_from(road: int) -> Vector3:
	if story.wave_place >= 0:
		return KitMapLayout.on_ground(story.station.wave_places[story.wave_place])
	var there: Variant = story.past.wave_from(wave_roads.find(road)) if story.past else null
	if there != null:
		return there
	var way: KitRoad = layout.roads[road]
	return KitMapLayout.on_ground(way.wave_from_far if _outpost_on(road).is_down else way.wave_from)


## What stands behind this map of Braize, or null: Roshar has none.
func landmark() -> KitLandmark:
	return ($KitPlace as KitPlace).landmark


## The first time he is on a map he is shown it, by name (P2-96).
func show_place() -> void:
	var land: KitLandmark = landmark()
	if KitLandView.on and land and Meta.state().look_at_land(layout.id):
		first_look = KitFirstLook.new(self, land)
		add_child(first_look)


## He looks at the place and can't do anything yet.
func is_looking() -> bool:
	return (first_look != null and not first_look.is_over) or (cycle != null and cycle.days != null)


## Which of the hard_ numbers count: what he has set, but for the Final Desolation, which
## is as hard for everybody (KitFinal).
func how_hard() -> int:
	return KitFinal.TUNING.hard if story.final else PlaySettings.hard


func _send_waves(delta: float) -> void:
	if is_looking() or practice.on or (cycle and cycle.hold):
		return
	_next_wave -= delta
	if _next_wave > 0.0:
		return
	if _swarm.get_alive_count() > tuning.most_alive:
		_next_wave = 1.0
		return
	wave += 1
	_next_wave = progress.wave_wait(wave)
	if story.past:
		_next_wave = story.past.wave_wait(_next_wave)
	if story.march:
		_next_wave *= KitMarch.TUNING.wave_wait
	if story.final:
		_next_wave *= KitFinal.TUNING.wave_wait
	# As big and as strong as one of this number: a run that goes on begins lower again.
	var as_wave: int = onward.counts_as(wave)
	var size: float = progress.wave_size(as_wave) * layout.crowd * story.crowd() * onward.crowd() * answer.crowd() * tuning.hard_crowd[how_hard()] * (cycle.crowd() if cycle else 1.0)
	story.pick_wave_place()
	var n: int = roundi(minf(tuning.walkers_most, tuning.walkers + (as_wave - 1) * tuning.walkers_per_wave) * size)
	wave_roads = layout.roads_of(wave, owned_kits().size() < layout.alone_until and not story.is_on())
	for road in wave_roads:
		# The first ones are nearer, so nobody waits.
		var nearer: bool = wave < first_wave + (KitMarch.TUNING.near_waves if story.march else KitFinal.TUNING.near_waves if story.final else 1) and story.wave_place < 0 and not (story.past and story.past.wave_from(0) != null)
		var at: Vector3 = KitMapLayout.on_ground(layout.roads[road].first_from) if nearer else _wave_from(road)
		_ring(walker, n, at, 3.4)
	# One road is busier; which one takes turns.
	var there: Vector3 = _wave_from(wave_roads[-1] if wave % 2 == 1 else wave_roads[0])
	var other: Vector3 = _wave_from(wave_roads[0] if wave % 2 == 1 else wave_roads[-1])
	if as_wave >= tuning.runners_from and wave % 2 == 0:
		_ring(runner, roundi((tuning.runners + as_wave * tuning.runners_per_wave) * size), there + Vector3.FORWARD * 2.0, 2.2)
	if as_wave >= tuning.slingers_from and wave % 3 != 1 and not story.is_plain():
		_ring(slinger, 2 if as_wave >= tuning.slingers_pair_from else 1, other + Vector3.FORWARD * 3.0, 1.6)
	if as_wave >= tuning.brutes_from and wave % 3 == 1 and not story.is_plain():
		_ring(brute, 1, there + Vector3.FORWARD * 2.0, 0.0)
		if as_wave >= tuning.brutes_both_from:
			_ring(brute, 1, other + Vector3.FORWARD * 2.0, 0.0)
	if not story.is_plain():
		foes.send_wave(as_wave, there, other, _tougher())
		thief.send_wave(other, _tougher())
	_send_guards()
	wave_sent.emit(wave)
	if answer.says_at(wave):
		story.talk.remark(KitTalk.GREW, true)
	if story.shows(there):
		sounds.play(&"wave", there)


func _tougher() -> float:
	if cycle and cycle.hold:
		return cycle.hold.tougher()
	return (cycle.tougher() if cycle else 1.0) * (1.0 + (onward.counts_as(wave) - 1) * tuning.tougher_per_wave) * story.tougher()


func _ring(type: SwarmType, n: int, at: Vector3, radius: float) -> void:
	var tougher: float = _tougher()
	for i in n:
		var out: float = radius * sqrt((i + 0.5) / maxf(n, 1.0))
		var angle: float = i * 2.399963 + rng.randf() * 0.4
		var spot: Vector3 = within_map(at + Vector3(cos(angle), 0.0, sin(angle)) * out, 1.0)
		send(story.one_of(type), spot, tougher)


## One of theirs, in one of its kind's bodies. Its slot, or -1 where there is no room.
func send(type: SwarmType, at: Vector3, tougher: float = 1.0) -> int:
	var slot: int = _swarm.spawn(type, at, tougher, 1.0)
	figures.dress(slot)
	return slot


## So many of them there, as strong as a wave is now.
func send_ring(type: SwarmType, n: int, at: Vector3, radius: float) -> void:
	_ring(type, n, at, radius)


func _send_guards() -> void:
	if story.past and story.past.sends_guards():
		return
	for road in layout.roads.size():
		var way: KitRoad = layout.roads[road]
		var times: float = layout.guards_times * story.guards() * (cycle.guards() if cycle else 1.0) * tuning.hard_guards[how_hard()]
		for i in roundi(tuning.guards * times):
			if _structures.of_kind(&"kit_guard").filter(func(u: KitUnit) -> bool: return u.road == road).size() >= tuning.guards_most * times:
				break
			var stone: KitFoeStone = _outpost_on(road)
			var at: Vector3 = KitMapLayout.on_ground(way.outpost if stone.is_down else way.guards_from)
			var unit: KitUnit = add_unit(&"guard", GUARD, open_near(at + Vector3((i - (roundi(tuning.guards * times) - 1) * 0.5) * GUARDS_APART, 0.0, 0.0)))
			_walks_road(unit, road)
		if _outpost_on(road).is_down:
			_send_won(road)


func _walks_road(unit: KitUnit, road: int) -> void:
	unit.is_free = true
	unit.on_road = true
	unit.road = road
	unit.leg = layout.roads[road].guards_stop if _outpost_on(road).is_down else 0
	unit.order(unit.global_position, 0.0)


## Whoever he won this road with its outpost, as many as aren't there.
func _send_won(road: int) -> void:
	var at: Vector3 = KitMapLayout.on_ground(layout.roads[road].outpost)
	var place: int = 0
	for sort: StringName in foes.tuning.won:
		var there: int = _units.filter(func(u: KitUnit) -> bool: return u.on_road and u.road == road and u.sort == sort).size()
		for i in foes.tuning.won[sort]:
			place += 1
			if i < there:
				continue
			var unit: KitUnit = add_unit(sort, SummonKit.UNITS[sort], open_near(at + Vector3((place - 2) * GUARDS_APART, 0.0, 1.0)))
			_walks_road(unit, road)
			_units.append(unit)
			fx.ring(unit.global_position, 1.4, KitLook.PALETTE.color(&"honor"), 0.4)


## The Well's guards and whoever joined them walk their road by themselves, one place after the other.
func _walk_guards() -> void:
	for unit in _units:
		if not unit.on_road:
			continue
		var there: Variant = story.past.post_of(unit) if story.past else null
		if there != null:
			unit.post = there
			continue
		var stone: KitFoeStone = _outpost_on(unit.road)
		var way: KitRoad = layout.roads[unit.road]
		var last: int = way.points.size() - (2 if breaker.is_shut else 1) if stone.is_down else way.guards_stop
		unit.leg = mini(unit.leg, last)
		var place: Vector2 = way.points[unit.leg]
		var id: int = unit.get_instance_id() / 64
		unit.post = Vector3(place.x + (id % 3 - 1) * 2.0, 0.0, place.y - (id % 2) * 1.6)
		if unit.global_position.distance_to(unit.post) < 2.4 and unit.leg < last:
			unit.leg += 1


func _watch_well() -> void:
	var at: Vector3 = well_at()
	var cost: float = 0.0
	var now: int = Engine.get_physics_frames()
	for slot: int in _swarm.indices_in_radius(at, tuning.well_radius):
		if _swarm.get_enemy_hp(slot) <= 0.0 or now - _arrived.get(slot, -9) < 3:
			continue
		_arrived[slot] = now
		var type: SwarmType = _swarm.get_enemy_type(slot)
		if type and type.id == KitStory.NOT_THERE:
			fx.puff(_swarm.get_enemy_position(slot) + Vector3.UP * 0.6, 5, KitLook.PALETTE.color(&"well_glow"), 3.0)
			_swarm.set_enemy_lifetime(slot, 0.001)
			continue
		cost += toll_of(type)
		got_in += 1
		if not taln().is_up():
			got_in_down += 1
		elif _taln.global_position.distance_to(at) > tuning.watch_far:
			got_in_far += 1
		got_in_at = _swarm.get_enemy_position(slot)
		if story.past:
			story.past.got_in(type)
		fx.puff(_swarm.get_enemy_position(slot) + Vector3.UP * 0.6, 8, KitLook.PALETTE.color(&"honor"), 5.0)
		_swarm.set_enemy_lifetime(slot, 0.001)
	if cost > 0.0:
		_hurt_well(cost * (KitFinal.TUNING.toll if story.final else 1.0))


## What one of them takes off the Well.
func toll_of(type: SwarmType) -> float:
	if type and type.id == KitStory.NOT_THERE:
		return 0.0
	if cycle and cycle.hold:
		return cycle.hold.toll_of(type)
	var toll: float = maxf(fused.tuning.toll if type and KitFused.KINDS.has(type.id) else foes.toll_of(type), story.past.toll_of(type) if story.past else 0.0)
	return toll if toll > 0.0 else tuning.well_cost_big if type and type.mass > tuning.big_mass else tuning.well_cost


func _hurt_well(amount: float) -> void:
	if practice.on:
		return
	amount *= cycle.toll() if cycle else 1.0
	if story.past == null or not story.past.takes_hit(amount):
		well_health = maxf(0.0, well_health - amount)
	elif well_health <= 0.0:
		return
	well_hit.emit(amount)
	sounds.tell(&"well")
	if story.past and story.past.ends_when_down():
		return
	if well_health <= 0.0 and not (story.final and story.final.asks()):
		_end(Cycle.Outcome.CLOSED)


## Under a road whose outpost is down he goes faster, on a map that has it so.
func _clear_the_way() -> void:
	taln().under_pace = layout.under_pace if is_way_clear(_taln.global_position) else 1.0


func is_way_clear(at: Vector3) -> bool:
	return layout.under_pace > 1.0 and outposts.any(func(stone: KitFoeStone) -> bool:
		return stone.is_down and layout.roads[stone.road].off(at, well_at()) < layout.under_near)


func _count_ground(delta: float) -> void:
	var health: float = _taln.health.current
	var kind: StringName = layout.stretch_at(_taln.global_position)
	if kind != &"" and hand:
		var key: String = "%s.%s" % [kind, hand.id]
		if not by_ground.has(key):
			by_ground[key] = OnGround.new()
		by_ground[key].seconds += KitClock.real_delta(delta)
		by_ground[key].kills += maxi(kills - _counted_kills, 0)
		by_ground[key].hurt += maxf(_counted_health - health, 0.0)
	_counted_kills = kills
	_counted_health = health


## Everybody on the map.
func everyone() -> PackedInt32Array:
	var middle: Vector2 = map_rect.get_center()
	return _swarm.indices_in_radius(Vector3(middle.x, 0.0, middle.y), map_rect.size.length() * 0.5 + 10.0)


# --- Braize's stones -------------------------------------------------------------

func _open_eyes(delta: float) -> void:
	_next_eye -= delta
	if _next_eye > 0.0:
		return
	_next_eye = EYE_EVERY
	var told: float = EYE_NEAR
	var at := Vector3.INF
	for stone in foe_stones():
		var which: int = rng.randi() % stone.eyes.size()
		stone.open_an_eye(which, EYE_OPEN)
		if plague().in_hand and stone.gap_to(_taln.global_position) < told and has_a_shot_at(stone, which):
			told = stone.gap_to(_taln.global_position)
			at = stone.eye_at(which)
	# Only of the nearest one.
	if at.is_finite():
		say(KitText.EYE_OPENS % from_him(at))
		sounds.play(&"eye_opens", at)


## Whether nothing but the stone it is in stands between him and this eye (P2-130):
## round that one he can go.
func has_a_shot_at(stone: KitFoeStone, which: int) -> bool:
	var query := PhysicsRayQueryParameters3D.create(_taln.global_position + Vector3.UP * EYE_FROM, stone.eye_at(which), PlagueKit.SOLID)
	query.exclude = [_taln.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == stone or stone.is_ancestor_of(hit.collider)


## Anyone they can throw at round here.
func _targets(at: Vector3, radius: float, blocks_too: bool = false) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if scent.pull_radius > 0.0 and _taln.global_position.distance_to(at) < radius:
		out.append(_taln)
	for unit in units_near(at, radius):
		out.append(unit)
	for tower in towers_near(at, radius):
		out.append(tower)
	if blocks_too:
		for block in blocks_near(at, radius):
			out.append(block)
	return out


func _outposts_throw(delta: float) -> void:
	for wheel in wheels:
		if not wheel.stone.is_under and not practice.keeps_still(wheel.stone):
			wheel.tick(delta)
	_next_throw -= delta
	if _next_throw > 0.0:
		return
	_next_throw = tuning.outpost_throw_interval * story.throws_rest()
	for stone in outposts:
		if stone.is_down or stone.is_under or stone.wheel or practice.keeps_still(stone):
			continue
		var list: Array[Node3D] = _targets(stone.global_position, tuning.outpost_range)
		if list.is_empty():
			continue
		var to: Vector3 = list[rng.randi() % list.size()].global_position
		to.y = 0.0
		throw_stone(stone.global_position + Vector3.UP * stone.height, to, tuning.outpost_stone_radius,
				tuning.outpost_stone_damage, tuning.outpost_stone_damage, stone.icon())


func throw_stone(from: Vector3, to: Vector3, radius: float, at_taln: float, at_others: float, by: StringName = &"they") -> void:
	sounds.play(&"hurl", from)
	shots.toss(&"stone", from, to, radius, func(at: Vector3) -> void:
		hurt_around(at, radius, at_taln, at_others, from, by)
		fx.puff(at + Vector3.UP * 0.2, 8, KitLook.foe_light(), 6.0, 0.2, 0.5)
		sounds.play(&"lands", at), true)


## A stone from one of his, thrown so that it lands there. The run sees to the
## landing: whoever threw it may be gone by then. at_stone: how many times its
## damage Braize's stones take. foul: whoever it hits falls ill,
## and by is what two kits do together with that, if they do.
func throw_ours(look: StringName, from: Vector3, to: Vector3, radius: float, amount: float, push: float,
		at_stone: float, color: Color, foul: bool = false, by: StringName = &"foul") -> void:
	var striker: int = _swarm.get_striker()
	var art: int = _swarm.get_art()
	var counts: StringName = worth.doing
	shots.toss(look, from, to, 0.0, func(at: Vector3) -> void:
		_swarm.set_striker(striker)
		_swarm.set_art(art)
		var was: StringName = worth.now(counts)
		_swarm.blast(at, radius, amount, Damage.Type.KINETIC, push, 4.5, 3.0)
		worth.doing = was
		for stone: KitFoeStone in foe_stones_within(at, radius + 0.3):
			stone.hurt(amount * at_stone, at)
		if foul:
			var ill: int = 0
			for slot: int in _swarm.indices_in_radius(at, radius + 0.6):
				if _swarm.infect_enemy(slot, 1):
					ill += 1
			if by == &"":
				worth.add(&"summon.sick", ill)
			if ill > 0 and by != &"":
				combo(by, at)
		fx.ring(at, radius, color, 0.24)
		sounds.play(&"thud", at))


## A blow of theirs on the ground: Taln, and everything of his in it. Where it came
## from, if somebody threw it. by: whose picture he sees where it hit him (KitBlows).
func hurt_around(at: Vector3, radius: float, at_taln: float, at_others: float, from: Vector3 = Vector3.INF, by: StringName = &"") -> void:
	var me: Vector3 = _taln.global_position
	if taln().in_reach() and me.y < 2.5 and Vector2(me.x - at.x, me.z - at.z).length() < radius + 0.3:
		taln().take_blow(at_taln, from if from.is_finite() else at, Damage.Type.KINETIC, by)
		shake(0.3)
	for one in _targets(at, radius + 1.0, true):
		if one is Structure and one.global_position.distance_to(at) < radius + (one as Structure).body_radius:
			(one as Structure).take_damage(at_others)


## One of them touched him: the nearest, for all he can tell.
func _on_taln_contacted(damage: float, type: int) -> void:
	var me: Vector3 = _taln.global_position
	var slot: int = _swarm.find_nearest_index(me, 4.0)
	var foe: KitFoes.Foe = foes.foe_in(slot) if slot >= 0 else null
	var by: StringName = &"they"
	if foe:
		by = foe.type.id
	elif slot >= 0 and _swarm.get_enemy_type(slot) == brute:
		by = brute.id
	taln().take_blow(damage, _swarm.get_enemy_position(slot) if slot >= 0 else me, type as Damage.Type, by)


func _on_enemy_threw(from: Vector3, to: Vector3) -> void:
	from += Vector3.UP * 1.6
	to = minds.leads(Vector3(to.x, 0.0, to.z), KitShots.lob(from, Vector3(to.x, 0.0, to.z), -1.0)[1])
	throw_stone(from, to, tuning.sling_radius, tuning.sling_damage, tuning.sling_damage, slinger.id)


func _run_slams(delta: float) -> void:
	var still: Array[Dictionary] = []
	for slam: Dictionary in _slams:
		slam.left -= delta
		if slam.left > 0.0:
			still.append(slam)
			continue
		var at: Vector3 = slam.at
		if slam.get("his", false):
			# He was up on it, and it went where he looked.
			_swarm.set_striker(Kit.STRIKERS.get(hand.id, 0) if hand else 0)
			var under_it: int = _swarm.blast(at, tuning.slam_radius, KitRide.tuning.throw_damage, Damage.Type.KINETIC, KitRide.tuning.throw_push, KitRide.tuning.throw_push * 0.6, 2.5)
			if under_it > 0:
				pop(KitText.END_MOST[&"theirs"] % under_it, at + Vector3.UP * 2.4)
			threw_for_him.emit(at, under_it)
		else:
			hurt_around(at, tuning.slam_radius, tuning.slam_damage, tuning.slam_ally_damage, breaker.global_position, breaker.icon())
		fx.ring(at, tuning.slam_radius * 1.15, hand.color() if slam.get("his", false) and hand else KitLook.foe_light(), 0.35)
		fx.puff(at + Vector3.UP * 0.3, 34, KitLook.foe_light(), 11.0, 0.3)
		sounds.play(&"slams", at)
		shake(clampf(1.2 - at.distance_to(_taln.global_position) / 40.0, 0.0, 0.7))
	_slams = still
	if breaker.clast:
		breaker.clast.after = well_at() if strikes_well else _taln.global_position if taln().in_reach() else null
	if habit:
		habit.tick(delta)
		return
	if breaker.is_shut or breaker.is_down or strikes_well:
		return
	_next_slam -= delta
	if breaker.clast:
		if _next_slam < breaker.clast.tuning.wind_seconds and _taln.global_position.distance_to(breaker.global_position) < tuning.slam_range + breaker.radius:
			breaker.clast.wind_up(1.0 - _next_slam / breaker.clast.tuning.wind_seconds)
	if _next_slam > 0.0:
		return
	var to: Vector3
	if ride.is_on:
		to = ride.throws_to(tuning.slam_range + breaker.radius)
	else:
		var list: Array[Node3D] = _targets(breaker.global_position, tuning.slam_range + breaker.radius)
		if list.is_empty():
			_next_slam = 0.6
			return
		var target: Node3D = _taln if _taln in list and rng.randf() < 0.5 else list[rng.randi() % list.size()]
		to = target.global_position
	_next_slam = tuning.slam_interval_walking if breaker_walks else tuning.slam_interval
	to.y = 0.0
	_slams.append({"at": to, "left": tuning.slam_warning, "his": ride.is_on})
	# A stone it has flung up comes down there: its mark is the warning.
	var from: Vector3 = breaker.global_position
	if breaker.is_dressed():
		breaker.clast.throw_now()
		from = breaker.clast.hand()
	shots.toss(&"stone", Vector3(from.x, breaker.height, from.z), to, tuning.slam_radius, Callable(), true,
			KitShots.GRAVITY * tuning.slam_warning * tuning.slam_warning / 8.0, hand.id if ride.is_on else &"")
	sounds.play_until(&"marks", to, tuning.slam_warning, KitSounds.MARK_LASTS)


## It does the next thing it does after so long, at the latest.
func hurry_breaker(seconds: float) -> void:
	if habit == null:
		_next_slam = minf(_next_slam, seconds)
	elif habit.is_free():
		habit.left = minf(habit.left, seconds)


## Where to go from here to be out of what a Fortress or the Thunderclast has marked, give or
## take, or null for a place that isn't in it.
func clear_of_marks(at: Vector3, more: float) -> Variant:
	for slam: Dictionary in _slams:
		if slam.get("his", false):
			continue
		var out := Vector3(at.x - slam.at.x, 0.0, at.z - slam.at.z)
		if out.length() < tuning.slam_radius + more:
			return slam.at + (out.normalized() if out.length() > 0.1 else Vector3.RIGHT) * (tuning.slam_radius + more + 0.6)
	for wheel in wheels:
		var out: Variant = wheel.clear_of(at, more)
		if out != null:
			return out
	var ring: Variant = minds.clear_of(at, more)
	if ring == null:
		ring = fused.clear_of(at, more)
	if ring != null:
		return ring
	return habit.clear_of(at, more) if habit else null


## Which of those that go round a Fortress a shot meets first, and how far on: {stone, along}, or nothing.
func ring_hit(from: Vector3, dir: Vector3, length: float) -> Dictionary:
	var met: Dictionary = {}
	for wheel in wheels:
		var along: float = wheel.stops(from, dir, length)
		if along < length:
			length = along
			met = {"stone": wheel.stone, "along": along}
	return met


## What he is told about one of those, the first two times, if he is there to see it.
func _tell_of(wheel: KitWheel, what: StringName) -> void:
	if _wheel_told.get(what, 0) >= 2 or not wheel.sees_him():
		return
	_wheel_told[what] = _wheel_told.get(what, 0) + 1
	if what == &"stuck":
		settle(KitText.WHEEL[&"in"])
		settle(KitText.WHEEL[&"out"])
		say(KitText.WHEEL[what])
	else:
		warn(KitText.WHEEL[what])


## How far it still walks before its road turns, or to where it is going.
func to_next_turn() -> float:
	var at: Vector3 = breaker.global_position
	if _walk_leg < 0:
		return Vector2(at.x - well_at().x, at.z - well_at().z).length()
	return _walk_way()[_walk_leg].distance_to(Vector2(at.x, at.z))


## The places it walks by to the Well, from the Well out.
func _walk_way() -> PackedVector2Array:
	return layout.roads[_walk_road].points if layout.breaker_points.is_empty() else layout.breaker_points


## The end of a stone has been through some of theirs.
func _on_ring_caught(ring: KitTurns.Ring, many: int) -> void:
	for place in ring.shut_next(-ring.def.way):
		var out: Vector2 = KitRing.out(ring.def.bearing(place)) * ring.def.radius
		pop(KitText.counted(KitText.RING_CAUGHT % many), well_at() + Vector3(out.x, 3.0, out.y))
		return


## What he is told the first time. Up on its back none of it is true.
func _on_habit_marked(for_him: bool) -> void:
	if habit.told < 2 and not ride.is_on:
		habit.told += 1
		warn(habit.words(&"marks" if habit.told == 1 else &"again"))
	habit_marked.emit(for_him)


func _on_habit_ended(by: StringName, _at: Vector3) -> void:
	settle(habit.words(&"marks"))
	settle(habit.words(&"again"))
	if habit.runs == 1:
		say(habit.words(&"stuck"))
	habit_ended.emit(by)


## It walks to the Well along a road, and through whatever stands there.
func _walk_breaker(delta: float) -> void:
	var road: PackedVector2Array = _walk_way()
	var place: Vector2 = road[_walk_leg] if _walk_leg >= 0 else Vector2(well_at().x, well_at().z)
	var at: Vector3 = breaker.global_position
	var there: Variant = story.past.breaker_goes(at) if story.past else null
	if there != null:
		_walk_leg = -1
		place = Vector2(there.x, there.z)
	var way := Vector3(place.x - at.x, 0.0, place.y - at.z)
	if way.length() < 1.0 and _walk_leg >= 0:
		_walk_leg -= 1
	elif way.length() < 0.05:
		# It stands for a while.
		breaker.step(at, delta, -1.0)
		_stride = 0.0
	else:
		breaker_way = way.normalized()
		var pace: float = tuning.walk_speed * layout.walk_pace * (habit.walks() if habit else 1.0)
		breaker.step(at + breaker_way * pace * delta, delta, clampf(_stride / 1.1, 0.0, 1.0))
	_stride += delta
	if _stride > 1.1 and (habit == null or habit.walks() > 0.0):
		_stride = 0.0
		sounds.play(&"stride", breaker.global_position)
		shake(clampf(0.6 - breaker.gap_to(_taln.global_position) / 60.0, 0.0, 0.35))
	at = breaker.global_position
	if turns:
		turns.go_through(at, breaker.radius, breaker_way)
	for block in blocks_near(at, breaker.radius + 1.0):
		block.take_damage(9999.0)
	for tower in towers_near(at, breaker.radius + 1.4):
		tower.take_damage(tuning.tread_damage * 1.5 * delta)
	for unit in units_near(at, breaker.radius + 0.9):
		unit.take_damage(tuning.tread_damage * 0.45 * delta)
		unit._move((unit.global_position - at).normalized() * 3.0 * delta)
	push_him_out()
	breaker_at_well()


## If it is there, it stays there and strikes the Well until one of the two is gone.
func breaker_at_well() -> void:
	var at: Vector3 = breaker.global_position
	if strikes_well or Vector2(at.x - well_at().x, at.z - well_at().z).length() >= STONE_IN or (story.past and story.past.breaker_came()):
		return
	if tuning.stone_blows == 0:
		_struck_well(well_health)
		return
	strikes_well = true
	_next_blow = tuning.stone_first_blow
	sounds.tell(&"warns")
	if story.tells_of_stone():
		warn(KitText.of_well(KitText.STONE_THERE, layout))
	breaker_there.emit()


## What one of its blows takes off the Well: so many make a whole one dark.
func stone_blow() -> float:
	return well_health if tuning.stone_blows == 0 else ceilf(tuning.well_health / tuning.stone_blows)


## How many of them the Well can still take.
func blows_left() -> int:
	return ceili(well_health / maxf(stone_blow(), 0.01))


## It stands there: its arm goes back, and it comes down on the Well.
func _strike_well(delta: float) -> void:
	breaker.step(breaker.global_position, delta, -1.0)
	push_him_out()
	_next_blow -= delta
	var winds: float = tuning.stone_winds
	if _next_blow < winds and _next_blow + delta >= winds:
		sounds.play_until(&"marks", well_at(), winds, KitSounds.MARK_LASTS)
	if _next_blow > 0.0:
		if _next_blow < winds:
			breaker.clast.winds_for_well(1.0 - _next_blow / winds)
		return
	_next_blow += tuning.stone_every
	well_blows += 1
	breaker.clast.strikes_well()
	fx.ring(well_at() + Vector3.UP * 0.2, STONE_IN, KitLook.foe_light(), 0.4)
	fx.puff(well_at() + Vector3.UP * 0.4, 34, KitLook.foe_light(), 12.0, 0.32)
	sounds.play(&"slams", well_at())
	shake(clampf(1.1 - well_at().distance_to(_taln.global_position) / 60.0, 0.15, 0.7))
	_struck_well(minf(stone_blow(), well_health))


## The Thunderclast at the Well waits this long before its next blow.
func put_off_blow(seconds: float) -> void:
	if strikes_well:
		_next_blow = maxf(_next_blow, seconds)


func _struck_well(amount: float) -> void:
	got_in_at = breaker.global_position
	stone_got_in = amount >= well_health
	_hurt_well(amount)


## He doesn't stand in it when it has taken a step, or when one comes up.
func push_him_out(of: KitFoeStone = breaker) -> void:
	var at: Vector3 = of.global_position
	var out := Vector3(_taln.global_position.x - at.x, 0.0, _taln.global_position.z - at.z)
	if taln().in_reach() and _taln.global_position.y < minf(6.0, of.tall()) and out.length() < of.radius + 0.5:
		_taln.global_position += (out.normalized() if out.length() > 0.01 else Vector3.BACK) * (of.radius + 0.55 - out.length())


func _on_chipped(amount: float, at: Vector3, stone: KitFoeStone) -> void:
	if amount >= 8.0:
		pop(str(roundi(amount)), Vector3(at.x, maxf(at.y, 0.0) + 2.6, at.z))
	if stone == breaker and not breaker_walks and breaker.share() < tuning.rises_at and not breaker.is_down:
		_rise()


## The breaker can be hurt and hasn't got up yet.
func breaker_kneels() -> bool:
	return not breaker.is_shut and not breaker.is_down and not breaker_walks


## Seconds until it gets up by itself.
func kneels_left() -> float:
	var most: float = practice.tuning.kneels if practice.on else tuning.kneels_most
	return maxf(most - _open_for, 0.0) if most > 0.0 else INF


func _rise() -> void:
	breaker_walks = true
	# Down the road farthest from him.
	_walk_road = layout.farthest_road(_taln.global_position)
	_walk_leg = _walk_way().size() - 1
	_rose = KitText.of_well(habit.words(&"rose") if habit else KitText.BREAKER_ROSE, layout)
	warn(_rose)
	breaker_rose.emit()
	sounds.tell(&"roars", 0.86)
	shake(0.6)


## One of a Fortress's nine has come down there, on whoever stood under it.
func _on_stone_broke(at: Vector3) -> void:
	_swarm.set_striker(0)
	crushed.emit(_swarm.blast(at, KitFoeStone.FORT.crush_radius, KitFoeStone.FORT.crush, Damage.Type.KINETIC, 6.0, 4.0, 3.0))
	sounds.play(&"ninth", at)
	fx.puff(Vector3(at.x, 0.4, at.z), 14, KitLook.PALETTE.color(&"bone"), 5.0, 0.3, 0.8)


func _on_stone_fell(stone: KitFoeStone) -> void:
	if stone.wheel:
		settle(KitText.WHEEL[&"in"])
		settle(KitText.WHEEL[&"out"])
	sounds.tell(&"clast_fell" if stone == breaker else &"fort_fell")
	shake(0.7)
	clock.stop(0.12)
	fx.puff(stone.global_position + Vector3.UP * 3.0, 60, KitLook.PALETTE.color(&"bone"), 14.0, 0.5, 1.2)
	fx.ring(stone.global_position, 14.0, KitLook.PALETTE.color(&"honor"), 0.8)
	_swarm.set_striker(0)
	_swarm.blast(stone.global_position, 14.0, 40.0, Damage.Type.KINETIC, 16.0, 9.0, 4.0)
	if practice.takes(stone):
		return
	if story.final and story.final.is_through(stone):
		_end(Cycle.Outcome.HELD)
		return
	if story.march and story.march.is_through(stone):
		if story.march.is_last():
			story.march.begin_quiet()
		else:
			_end(Cycle.Outcome.HELD)
		return
	if stone == breaker:
		if onward.takes():
			_goes_on()
		elif not (story.past and story.past.goes_on()):
			_end(Cycle.Outcome.HELD)
		return
	# They can walk where it stood.
	stone.stand_in_the_way(false)
	look_at_ground(stone)
	say(KitText.fell(side_of(stone), not story.has_rule(KitStation.Rule.NAMES)))
	outpost_fell.emit(stone)
	if not foes.tuning.won.is_empty():
		_send_won(stone.road)
		road_won.emit(stone.road)
	if breaker.is_shut and outposts.all(func(s: KitFoeStone) -> bool: return s.is_down):
		breaker.open_up()
		breaker_opened.emit()


## The swarm finds its way anew where a Fortress is gone, or is back.
func look_at_ground(stone: KitFoeStone) -> void:
	var here: Vector3 = stone.global_position - _ground.global_position
	_ground.rebuild_region.call_deferred(Rect2(here.x - 4.0, here.z - 4.0, 8.0, 8.0))


## A Thunderclast is down, and it isn't over (KitOnward): nobody is left, and for a while
## nobody comes.
func _goes_on() -> void:
	breaker_walks = false
	strikes_well = false
	_open_for = 0.0
	breaker_way = Vector3.BACK
	_walk_leg = 0
	_stride = 0.0
	_slams.clear()
	_next_slam = tuning.slam_interval
	settle(_rose)
	_swarm.kill_in_radius(_taln.global_position, 500.0, 999.0)
	_next_wave = onward.tuning.rests
	progress.goes_on()
	onward.count_from(wave + 1)
	say(KitText.onward_fell(onward.fell, onward.is_farthest() and not onward.before.is_empty(), onward.stones_back(), onward.stones_dark()))


# --- the end ---------------------------------------------------------------------

## Whether it counts as a run he has Held, for what the next one gives him.
func is_as_held(how: Cycle.Outcome) -> bool:
	return how == Cycle.Outcome.HELD or onward.fell > 0


## The end of the whole way, which nobody has to fall for.
func finish(how: Cycle.Outcome) -> void:
	_end(how)


func _end(how: Cycle.Outcome) -> void:
	if over:
		return
	over = true
	minds.let_go()
	remains.keep()
	onward.finish(Cycle.director().play_time)
	answer.finish(how == Cycle.Outcome.HELD)
	_turn_a_light(how == Cycle.Outcome.HELD)
	beat_fastest = meteor().owned and Meta.state().landed_at(meteor().fastest)
	noticed.finish(how == Cycle.Outcome.HELD)
	worth.keep()
	thief.finish(how == Cycle.Outcome.HELD)
	moment.finish()
	if hand:
		hand.let_go()
	camera().set_view(KitCamera.View.BEHIND)
	clock.reset()
	if how == Cycle.Outcome.HELD and not story.is_quiet():
		_swarm.kill_in_radius(_taln.global_position, 500.0, 999.0)
		clock.slow(&"end", 0.35)
	_end_left = 0.01 if last_look else 2.6
	if cycle:
		cycle.over()
	Cycle.director().end_cycle(how)


## One of the lights behind the map goes out, or comes back (P2-96). Not where
## nothing is kept, and not on Roshar.
func _turn_a_light(held: bool) -> void:
	light_turned = 0
	if landmark() == null or story.is_past() or cycle:
		return
	# The Well closes on a run that goes on sooner or later: no light comes back for that.
	if not story.is_trying and onward.lights == 0 and onward.fell == 0 and Meta.state().turn_light(layout.id, held, KitLandmark.LIGHTS):
		light_turned = 1 if held else -1
	if KitLandView.on and not story.is_quiet():
		last_look = KitLastLook.new(self, landmark())
		add_child(last_look)
	elif light_turned != 0:
		turn_the_light()


## It goes out now (or comes back), where he can see it.
func turn_the_light() -> void:
	if light_turned == 0:
		return
	landmark().turn_one(light_turned < 0)
	sounds.play_later(KitLandmark.TUNING.waits, &"light_out" if light_turned > 0 else &"light_back", null)


func _on_went_down() -> void:
	if hand:
		hand.let_go()
	camera().set_view(KitCamera.View.BEHIND)
	clock.clear(&"over")
	sounds.play(&"gone", _taln.global_position)
	if story.past and story.past.ends_when_down():
		_end(Cycle.Outcome.HELD)


## What he is told to break: the Fortress nearest him, then the Thunderclast.
func goal_stone() -> KitFoeStone:
	if practice.on:
		return practice.stone if practice.stone and not practice.stone.is_down else null
	var best: KitFoeStone = null
	if not breaker.is_shut:
		best = null if breaker.is_down else breaker
	else:
		for stone in outposts:
			if not stone.is_down and (best == null or stone.gap_to(taln().global_position) < best.gap_to(taln().global_position)):
				best = stone
	return story.past.goal(best) if story.past else best


## They are at the Well, and that comes before whatever else he is after (P2-117).
func says_well() -> bool:
	return watch.presses and not watch.stone_is_near and not story.has_rule(KitStation.Rule.NAMES) \
			and not (story.past and story.past.aim_text() != "")


## The picture beside it.
func aim_icon() -> StringName:
	if practice.on:
		return KitPractice.icon(practice.what)
	if says_well():
		return KitMenu.GOAL_ICONS[layout.goal]
	if cycle and cycle.hold:
		return &"well"
	var own: StringName = story.past.aim_icon() if story.past else &""
	return own if own != &"" else &"fortress" if breaker.is_shut else breaker.icon()


## What he should do now, for the HUD: nothing any more once it is over.
func aim_text() -> String:
	if over:
		return ""
	if says_well():
		return KitText.of_well(KitText.AIM_WELL, layout)
	if cycle and cycle.aim_text() != "":
		return cycle.aim_text()
	if story.final and story.final.aim_text() != "":
		return story.final.aim_text()
	if story.march and story.march.aim_text() != "":
		return story.march.aim_text()
	if story.past and story.past.aim_text() != "":
		return story.past.aim_text()
	if story.has_rule(KitStation.Rule.NAMES):
		return KitText.NAMELESS[_nameless_aim()]
	if onward.rests():
		return KitText.AIM_RESTS
	if ride.is_on and not strikes_well:
		return KitText.RIDE_AIM[&"runs" if habit else &"throws"]
	if practice.on:
		return practice.aim_text()
	if breaker_walks:
		var aim: String = KitText.AIM_WALKS_NEAR if watch.stone_is_near else KitText.AIM_WALKS
		if strikes_well and story.tells_of_stone():
			aim = KitText.counted(KitText.AIM_WALKS_THERE % blows_left()) if story.tells_of_well() else KitText.AIM_THERE
		elif story.tells_of_well() and not is_inf(watch.stone_left):
			aim = KitText.AIM_WALKS_LEFT % ceili(watch.stone_left)
		return KitText.of_well(aim, layout)
	if not breaker.is_shut:
		if kneels_left() <= tuning.kneels_told and not story.has_rule(KitStation.Rule.COUNT):
			return KitText.of_well(KitText.AIM_GOES_SOON if habit else KitText.AIM_BREAKER_SOON, layout) % ceili(kneels_left())
		return KitText.AIM_BREAKER
	var left: Array[KitFoeStone] = outposts.filter(func(s: KitFoeStone) -> bool: return not s.is_down)
	if left.size() == outposts.size():
		var how: String = story.how_text()
		return how if how != "" else KitText.AIM_OUTPOSTS[outposts.size()]
	if left.size() == 1:
		return KitText.AIM_OUTPOST % side_of(left[0])
	if left.size() > 1:
		return KitText.AIM_OUTPOSTS_LEFT % [left.size(), side_of(left[0]), side_of(left[1])]
	return KitText.AIM_BREAKER


## What a kit is called, for a line about it: not its name where nothing has one.
func called(kit: StringName) -> String:
	if not story.has_rule(KitStation.Rule.NAMES):
		return KitText.NAMES[kit]
	return KitText.THIS_ONE if hand and hand.id == kit else KitText.ANOTHER_ONE


## Where something is from him, in a word he can turn by.
func from_him(at: Vector3) -> String:
	var to: Vector3 = at - taln().global_position
	var ahead: Vector3 = KitTaln.way(camera().yaw)
	var on: float = to.dot(ahead)
	var beside: float = to.dot(Vector3(-ahead.z, 0.0, ahead.x))
	if absf(on) >= absf(beside):
		return KitText.FROM_HIM[&"ahead" if on > 0.0 else &"behind"]
	return KitText.FROM_HIM[&"right" if beside > 0.0 else &"left"]


## The same where nothing has a name. He may do without names on any map.
func _nameless_aim() -> StringName:
	if breaker_walks:
		return &"walks" if not watch.stone_is_near else &"there" if strikes_well else &"near"
	if not breaker.is_shut:
		return &"breaker"
	var left: int = outposts.reduce(func(sum: int, s: KitFoeStone) -> int: return sum if s.is_down else sum + 1, 0)
	if left == outposts.size():
		return ([&"one", &"both", &"three"] as Array[StringName])[clampi(left, 1, 3) - 1]
	return &"other" if left == 1 else &"others"


func _lines_drawn() -> int:
	for node: Node in find_children("*", "PixelView", true, false):
		return (node as PixelView).internal_size.y
	return 0


func report_facts() -> Dictionary[String, Variant]:
	var facts: Dictionary[String, Variant] = super.report_facts()
	facts["kit"] = String(hand.id) if hand else ""
	facts["kits"] = ", ".join(owned_kits().map(func(one: Kit) -> String:
		return "%s %d%s" % [one.id, one.known.size(), "" if one.auto_on else " (auto off)"]))
	facts.erase("skills")
	facts["station"] = (String(story.station.id) + "".join(story.without.map(func(one: KitStation) -> String: return " without " + one.id)) + (" (way %d)" % (story.march.state.at + 1) if story.march else "")) if story.is_on() else ""
	facts["controller"] = "%s, gyro %d" % [KitPad.maker(), PadSettings.gyro if KitPad.has_gyro() else -1] if KitPad.on else ""
	facts["pixels"] = "%s, %d lines" % ["set %d" % PlaySettings.pixels if PlaySettings.pixels > 0 else "by itself, %d slower" % PlaySettings.slower, _lines_drawn()]
	facts["kits in a run"] = progress.kits_most
	facts["came"] = progress.book_text()
	facts["wave"] = wave
	facts["well"] = roundi(well_health)
	facts["outposts"] = ", ".join(outposts.map(func(s: KitFoeStone) -> String: return str(roundi(s.hp))))
	facts["breaker"] = roundi(breaker.hp)
	if practice.on:
		facts["practice"] = "%s, %d down" % [practice.what, practice.many]
	if onward.on:
		facts["goes on"] = "%d down" % onward.fell
	return facts


func _unhandled_input(event: InputEvent) -> void:
	# The station's debug keys that still mean something here, and nothing in the program he is given.
	if OS.is_debug_build() and (event.is_action_pressed("debug_inspect_light") or event.is_action_pressed("debug_blast") \
			or event.is_action_pressed("debug_end_cycle")):
		super._unhandled_input(event)
