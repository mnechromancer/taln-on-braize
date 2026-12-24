class_name LaneMap
extends BraizeSlice
## The P2-33 lane map (spec v1.21): the first playable of Taln as a
## single-player MOBA (ruled 2026-12-20). The Well's heart stands at one end,
## a breaker at the other end of each lane (one lane for now, v1.23) and high
## ground beside the lanes. Every wave_interval each standing breaker sends a
## wave down its lane, and the Well sends its constructs up it on a clock of their own; the swarm walks to the Well, not to Taln, and
## turns on him only when he stands near it at lane level. Outposts stand
## before the breaker (spec v1.25): it can't be worn until they have fallen,
## and they are worn only with constructs in their ring. Standing in a
## breaker's site wears it down, and a kit break made there wears it faster.
## With RisenBreaker on (spec v1.45, a test) a breaker whose outposts have
## fallen walks for the Well instead of waiting to be stood on.
## The cycle ends Held when all three breakers have fallen and Closed when
## the swarm breaks the Well's heart.
##
## Each lane is a Region (tier 1) with its BreakerSite, so the HUD, the kit
## offer and the telemetry read it as they read the slice. `current` is the
## lane Taln is in. There is no Awareness node: the lane map hands the swarm
## the heart as its known position every frame.

signal wave_sent(index: int)
## The swarm broke the Well's heart.
signal well_fell
## An outpost fell, and a landing wore one (spec v1.25).
signal outpost_fell(outpost: LaneOutpost)
signal outpost_worked(outpost: LaneOutpost, amount: float)
## An outpost's fall took this much Strain off (spec v1.46).
signal strain_cleared(had: float)
## Taln lost amount Health to source (BY_*); and he stood up from a Return,
## with what he lost to each since he last did (spec v1.26).
signal taln_struck(source: StringName, amount: float)
signal taln_stood_up(by: Dictionary[StringName, float])
signal spot_worked(spot: SetupSpot, amount: float)
## An outpost or a breaker marked the ground there and is about to strike it.
signal guard_marked(at: Vector3)
## A lane's breaker got up, and something struck it (spec v1.45, a test).
signal breaker_rose(risen: RisenBreaker)
signal breaker_struck(risen: RisenBreaker, amount: float, by: StringName)
## The first look down the lane is over, after this long, or cut short (spec v1.47).
signal looked(seconds: float, skipped: bool)

## After -- on the command line, for that run: an outpost's fall clears Strain,
## or it comes off by itself.
const CLEAR_FLAG := "--clear"
const FADE_FLAG := "--fade"
## lane's breaker has lost this many thirds of its hold, and stands (spec v1.50).
signal breaker_cracked(lane: Region, thirds: int)

const BY_SWARM := &"swarm"
const BY_OUTPOST := &"outpost"
const BY_BREAKER := &"breaker"
const SCENT_KIND := &"scent"
## A breaker shakes each time one of this many parts of its hold is gone.
const CRACKS := 3
## On the command line after --: the size of every wave for this start of the
## game, in place of LaneTuning.wave_scale (--waves=1.2, spec v1.48).
const WAVES_FLAG := "--waves="
## What the map itself fights with: a commander they kill is not Taln's kill.
## Constructs hold this far out in a ring, as a share of it, and at most this
## far round it (radians) from the Well's side.
const HOLD_SHARE := 0.65
const MAX_TURN := 1.9
const MAP_FIGHTERS: Array[StringName] = [AllyConstruct.KIND, &"setup_tower"]

@export var lane_tuning: LaneTuning
## Where the Well's heart stands.
@export var well_position: Vector3 = Vector3.ZERO

## Waves sent this cycle.
var wave_index: int = 0
## What of the waves sent has yet to walk out: {left, type, count, lane, across}.
var _coming: Array[Dictionary] = []
## Seconds until the next wave.
var wave_left: float = 0.0
## Seconds until the Well next sends constructs.
var ally_left: float = 0.0
## Health lost by source since he last stood up.
var struck_by: Dictionary[StringName, float] = {}
## The same over the whole cycle, for the end screen (spec v1.32), and how
## many setups he has raised from nothing.
var struck_in_all: Dictionary[StringName, float] = {}
var setups_raised: int = 0
## Seconds of hold each lane's breaker still needs; 0 once it has fallen.
var hold_left: Dictionary[Region, float] = {}
var heart: WellHeart
## What the end of a held run looks like (spec v1.50).
var fall: LaneFall
## Each lane's breaker as it stands there (spec v1.50 #4).
var breakers: Dictionary[Region, LaneBreaker] = {}
## False keeps the Well's constructs home (checks of the waves alone).
var allies_on: bool = true

## What a full bar of Agony does here, when it is on (spec v1.42).
@onready var star: FallingStar = get_node_or_null(^"FallingStar")
## The camera's way down the lane before a run, when it is on (spec v1.47).
var first_look: FirstLook
## Strain as it last was, and how long it has been that (the test of spec v1.46).
var _strain_was: float = 0.0
var _strain_still: float = 0.0

## The setup spots on the map (spec v1.24).
var spots: Array[SetupSpot] = []

## Each lane's outposts, the nearest to the Well first (spec v1.25).
var outposts: Dictionary[Region, Array] = {}
var _site_guards: Dictionary[Region, LaneGuard] = {}
## Where each lane's breaker stands as a cycle begins, and what walks there
## instead of waiting, when that is on (spec v1.45).
var _site_homes: Dictionary[Region, Vector3] = {}
var _risen: Dictionary[Region, RisenBreaker] = {}

## Commanders on their feet when a construct or a tower began its blow, and
## those that blow felled (by slot): their deaths offer Taln no bargain.
var _before_blow: Array[int] = []
var _felled_by_map: Array[int] = []
## When Taln's landing last hit a commander (by slot, play time).
var _touched: Dictionary[int, float] = {}
## What draws walkers to Taln: a lure that follows him.
var _scent: Structure
var _pressure: Dictionary[Region, Dictionary] = {}
var _probe_left: float = 0.0


func _ready() -> void:
	var asked: float = waves_asked(OS.get_cmdline_user_args())
	if asked > 0.0:
		lane_tuning.wave_scale = asked
	# Before the station wires the swarm up: nothing is left behind on a lane.
	var swarm_tuning: SwarmTuning = _swarm.tuning.duplicate()
	swarm_tuning.despawn_distance = lane_tuning.despawn_distance
	_swarm.tuning = swarm_tuning
	for node: Node in get_children():
		if node is SetupSpot:
			spots.append(node)
			(node as SetupSpot).worked.connect(func(spot: SetupSpot, amount: float) -> void: spot_worked.emit(spot, amount))
			(node as SetupSpot).raised.connect(func(spot: SetupSpot) -> void: setups_raised += 1 if spot.level == 1 else 0)
	_structures.raised.connect(_on_structure_raised)
	(get_node(^"Boons") as Boons).only_what_acts = lane_tuning.bargains_must_act
	_taln.landed.connect(_on_landed_on_spot)
	_taln.landed.connect(_on_landed_by_commander)
	var sequence := get_node_or_null(^"ReturnSequence") as ReturnSequence
	if sequence:
		sequence.reformed.connect(func(_at: Vector3) -> void:
			taln_stood_up.emit(struck_by.duplicate())
			struck_by.clear())
	fall = LaneFall.new()
	fall.name = "LaneFall"
	fall.map = self
	fall.taln = _taln
	fall.rig = _camera_rig
	fall.swarm = _swarm
	add_child(fall)
	if get_tree().current_scene == self:
		Cycle.director().scene_override = scene_file_path
	super._ready()


## The wave size asked for on the command line, or 0 where none is, or one
## that is no size.
static func waves_asked(args: PackedStringArray) -> float:
	for arg in args:
		if arg.begins_with(WAVES_FLAG):
			return clampf(arg.trim_prefix(WAVES_FLAG).to_float(), 0.0, 10.0)
	return 0.0


func reset_for_cycle() -> void:
	regions.sort_custom(func(a: Region, b: Region) -> bool: return a.bounds.position.x < b.bounds.position.x)
	super.reset_for_cycle()
	if outposts.is_empty():
		_gather_outposts()
	# Waves are the only spawns; the spawner keeps Braize's clock and the pack maths.
	_spawner.budget_scale = 0.0
	_spawner.area = Rect2()
	_well.area = Rect2()
	wave_index = 0
	wave_left = lane_tuning.first_wave_delay
	_coming.clear()
	ally_left = 0.0
	if star:
		star.reset()
	_strain_was = 0.0
	_strain_still = 0.0
	struck_by.clear()
	struck_in_all.clear()
	setups_raised = 0
	_touched.clear()
	hold_left.clear()
	for lane in regions:
		hold_left[lane] = lane_tuning.breaker_hold_seconds
		_site_guards[lane].rest()
		if _risen.has(lane):
			_risen[lane].reset()
		else:
			_stand_breaker(lane)
		for outpost: LaneOutpost in outposts[lane]:
			outpost.reset()
	_pressure.clear()
	_probe_left = 0.0
	_felled_by_map.clear()
	for spot in spots:
		spot.reset(_structures)
	_raise_heart()
	_raise_scent()
	_swarm.set_use_awareness(true)
	_point_swarm()
	var breaks: BreakPayout = _taln.loadout.breaks
	if breaks and not breaks.closed.is_connected(_on_break_closed):
		breaks.closed.connect(_on_break_closed)
	var heave := _taln.loadout.get_behavior(&"heave") as Heave
	if heave:
		heave.charge_rate = lane_tuning.heave_charge_rate
		heave.charge_min_apex = lane_tuning.heave_charge_min_apex
		heave.charge_accel = lane_tuning.heave_charge_accel
		heave.charge_max_reach = lane_tuning.heave_charge_max_reach
		heave.charge_apex_cap = lane_tuning.heave_charge_apex_cap
		heave.charge_bounds = map_bounds() if lane_tuning.heave_charge_wide_view else Rect2()
	# The lanes run north from the Well.
	if _taln.loadout.camera_rig:
		_taln.loadout.camera_rig.look_ahead = Vector3.FORWARD * lane_tuning.look_ahead
		_taln.loadout.camera_rig.view_bounds = map_bounds() if lane_tuning.view_keeps_to_map else Rect2()
		_taln.loadout.camera_rig.past_edge = lane_tuning.view_past_edge


	if FirstLook.wanted(lane_tuning):
		if first_look == null:
			first_look = FirstLook.new()
			first_look.name = "FirstLook"
			first_look.map = self
			first_look.taln = _taln
			first_look.rig = get_node(^"CameraRig")
			first_look.ended.connect(func(seconds: float, skipped: bool) -> void: looked.emit(seconds, skipped))
			add_child(first_look)
		first_look.begin()


## The camera is still coming down the lane: nothing has begun yet (spec v1.47).
func is_looking() -> bool:
	return first_look != null and first_look.active


func _stand_breaker(lane: Region) -> void:
	if not breakers.has(lane):
		var breaker := LaneBreaker.new()
		breaker.name = "LaneBreaker"
		breaker.site = lane.site
		lane.site.add_child(breaker)
		breakers[lane] = breaker
	breakers[lane].reset()


## The ground the lanes cover (x, z).
func map_bounds() -> Rect2:
	var bounds := Rect2()
	for lane in regions:
		bounds = lane.bounds if not bounds.has_area() else bounds.merge(lane.bounds)
	return bounds


## Whether lane's breaker has fallen.
func is_fallen(lane: Region) -> bool:
	return hold_left.get(lane, 0.0) <= 0.0


## Where lane's breaker stands until it gets up, if it does.
func site_home(lane: Region) -> Vector3:
	return _site_homes.get(lane, lane.site.global_position)


## Lane's breaker once it has got up (spec v1.45, a test); null while it
## waits, once it has fallen, and where breakers stay put.
func risen(lane: Region) -> RisenBreaker:
	var it: RisenBreaker = _risen.get(lane)
	return it if it and it.is_up() else null


func camera_rig() -> CameraRig:
	return _taln.loadout.camera_rig


## The outpost of lane that must fall next; null once none stands.
func front_outpost(lane: Region) -> LaneOutpost:
	for outpost: LaneOutpost in outposts.get(lane, []):
		if outpost.is_standing():
			return outpost
	return null


## Whether lane's breaker can be worn: it stands and its outposts have fallen.
func is_open(lane: Region) -> bool:
	return not is_fallen(lane) and front_outpost(lane) == null


func standing_lanes() -> Array[Region]:
	return regions.filter(func(lane: Region) -> bool: return not is_fallen(lane))


## How this cycle went, for the end screen (spec v1.32): what ended it, how far
## it got, and what struck Taln over all of it.
func summary_lines(outcome: Cycle.Outcome) -> Array[String]:
	var fallen: int = 0
	var all: int = 0
	for lane in regions:
		for outpost: LaneOutpost in outposts[lane]:
			all += 1
			fallen += 0 if outpost.is_standing() else 1
	var well: float = maxf(heart.hp, 0.0) if is_instance_valid(heart) else 0.0
	var end: String = UiText.LANE_END_RETURNS
	if outcome == Cycle.Outcome.HELD:
		end = UiText.LANE_END_BREAKER
	elif well <= 0.0:
		end = UiText.LANE_END_WELL
	var lines: Array[String] = [end, UiText.LANE_SUMMARY % [wave_index, fallen, all, setups_raised, ceili(well), roundi(lane_tuning.well_hp)]]
	if not struck_in_all.is_empty():
		lines.append(UiText.struck_down(struck_in_all))
	return lines


func report_facts() -> Dictionary[String, Variant]:
	var facts: Dictionary[String, Variant] = super()
	var posts: Array[String] = []
	for lane in regions:
		for outpost: LaneOutpost in outposts[lane]:
			posts.append("up" if outpost.is_standing() else "down")
	facts["wave"] = wave_index
	facts["well"] = ceili(maxf(heart.hp, 0.0)) if is_instance_valid(heart) else 0
	facts["outposts"] = ", ".join(posts)
	facts["setups"] = setups_raised
	return facts


## A lane's crowd for the HUD: {count, lead, ours, front}. lead is how far its
## nearest walker is from the Well along the lane (m), or -1 with none on it;
## ours is the Well's constructs on it and front how far the foremost has got.
func pressure(lane: Region) -> Dictionary:
	return _pressure.get(lane, {"count": 0, "lead": -1.0, "ours": 0, "front": -1.0})


func _run_map(delta: float) -> void:
	_follow_taln()
	_point_swarm()
	_move_scent()
	_probe_left -= delta
	if _probe_left <= 0.0:
		_probe_left = lane_tuning.probe_interval
		_probe()
	if _spawner.frozen or _spawner.paused or is_looking():
		return
	for spot in spots:
		spot.tick(delta)
	wave_left -= delta
	if wave_left <= 0.0:
		wave_left += lane_tuning.wave_interval
		send_wave()
	_walk_out(delta)
	_mark_wanted()
	ally_left -= delta
	if ally_left <= 0.0:
		ally_left += lane_tuning.ally_send_interval
		if allies_on:
			for lane in standing_lanes():
				_send_allies(lane)
	_run_outposts(delta)
	for lane in standing_lanes():
		if _risen.has(lane):
			_risen[lane].tick(delta)
	_fade_strain(delta)
	var inside: bool = is_open(current) and not _taln.frozen \
			and current.site.is_inside(_taln.global_position)
	# One that walks isn't worn by standing under it.
	var holding: bool = inside and risen(current) == null
	for lane in regions:
		if is_fallen(lane):
			continue
		var held: bool = (holding and lane == current) or risen(lane) != null
		var shown: BreakerSite.State = BreakerSite.State.SIEGE if held else BreakerSite.State.WAITING
		if lane.site.state != shown:
			lane.site.set_state(shown)
			if held:
				siege_began.emit(lane)
	if holding:
		_wear(current, delta)
	# Constructs that reach a breaker wear it too.
	if lane_tuning.ally_wear_rate > 0.0:
		for ally in allies():
			for lane in standing_lanes():
				if is_open(lane) and risen(lane) == null and lane.site.is_inside(ally.global_position):
					_wear(lane, lane_tuning.ally_wear_rate * delta)
					break
	# The slice's state and siege clock, for the HUD and the telemetry.
	siege_left = hold_left.get(current, 0.0)
	state = State.FALLEN if is_fallen(current) else (State.SIEGE if holding or risen(current) else State.EXPLORING)
	_taln.agony.breaker_active = inside and not is_fallen(current)


## A wave down every lane whose breaker stands, at the spawner's clock
## multipliers: its walkers in groups over wave_spread seconds, the other
## enemies of the wave plan on their own times, and a commander with every
## commander_every-th (spec v1.27).
func send_wave() -> void:
	var t: LaneTuning = lane_tuning
	for lane in standing_lanes():
		var walkers: int = t.walkers_in(wave_index)
		var groups: int = ceili(float(walkers) / t.wave_group)
		for g in groups:
			_queue(lane, _spawner.swarm_type, mini(t.wave_group, walkers - g * t.wave_group), t.wave_spread * g / groups)
		var foes: Dictionary = t.foes_in(wave_index)
		for id: StringName in foes:
			var foe: LaneFoe = t.foe(id)
			for k: int in foes[id]:
				_queue(lane, foe.type, 1, foe.lag + foe.spread * k / foes[id])
		if t.commander_in(wave_index) and region_tuning.commander_type:
			_queue(lane, region_tuning.commander_type, 1, 0.0)
	wave_index += 1
	wave_sent.emit(wave_index)
	_walk_out(0.0)


func _queue(lane: Region, type: SwarmType, count: int, left: float) -> void:
	_coming.append({"left": left, "type": type, "count": count, "lane": lane,
			"across": randf_range(-1.0, 1.0) * lane_tuning.wave_half_width})


## Enemies of the waves sent that have yet to walk out.
func still_coming() -> int:
	return _coming.reduce(func(sum: int, due: Dictionary) -> int: return sum + due.count, 0)


func _walk_out(delta: float) -> void:
	for due in _coming:
		due.left -= delta
	for due: Dictionary in _coming.filter(func(d: Dictionary) -> bool: return d.left <= 0.0):
		_coming.erase(due)
		var type: SwarmType = due.type
		var slots: Array[int] = _spawner.spawn_pack(type, due.count,
				(due.lane as Region).site.global_position + Vector3(due.across, 0.0, 0.0))
		if type == region_tuning.commander_type and not slots.is_empty():
			var escort: Array[int] = []
			commander_spawned.emit(slots[0], escort)


## Marks the setup spots that answer something in the next wave.
func _mark_wanted() -> void:
	var answers: Array[int] = []
	for id: StringName in lane_tuning.foes_in(wave_index):
		answers.append(lane_tuning.foe(id).answer)
	for spot in spots:
		spot.wanted = spot.kind in answers


## The Well's constructs, mustered in front of the heart, on the lane's side
## of it. They walk the lane abreast and hold apart, so one strike doesn't
## take them all (spec v1.26).
func _send_allies(lane: Region) -> void:
	var t: LaneTuning = lane_tuning
	var count: int = t.ally_wave_size + floori(t.ally_wave_growth * wave_index)
	var site: Vector3 = site_home(lane)
	var north: float = signf(site.z - well_position.z)
	var muster := Vector3(lerpf(well_position.x, site.x, 0.5), 0.0, well_position.z + north * t.ally_muster_ahead)
	var mouth := Vector3(site.x, 0.0, muster.z + north * t.ally_muster_ahead)
	for k in count:
		var ally := AllyConstruct.new()
		ally.max_hp = t.ally_hp
		ally.damage = t.ally_damage
		ally.interval = t.ally_interval
		ally.strike_radius = t.ally_strike_radius
		ally.strike_angle = t.ally_strike_angle
		ally.engage_radius = t.ally_engage_radius
		ally.speed = t.ally_speed
		ally.pull_radius = t.ally_pull_radius
		ally.body_radius = t.ally_body_radius
		ally.lane = lane
		var rank: int = k / t.ally_abreast
		var in_rank: int = mini(t.ally_abreast, count - rank * t.ally_abreast)
		var across: float = (k % t.ally_abreast - (in_rank - 1) * 0.5) * t.ally_spacing
		var place := Vector3(across, 0.0, -north * rank * t.ally_spacing)
		ally.across = across
		ally.rank = rank
		var route: Array[Vector3] = [mouth + place]
		route.append_array(_route(lane, across, rank))
		ally.waypoints = route
		_structures.add(ally, muster + place, 0)


## The Well's constructs standing now (on lane, or on every lane).
func allies(lane: Region = null) -> Array[AllyConstruct]:
	var out: Array[AllyConstruct] = []
	for structure: Structure in _structures.of_kind(AllyConstruct.KIND):
		var ally := structure as AllyConstruct
		if lane == null or ally.lane == lane:
			out.append(ally)
	return out


# --- setups and the map's own fighters ----------------------------------------------

## A landing wears the outpost or works the setup spot it lands in.
func _on_landed_on_spot(fall_speed: float, at: Vector3) -> void:
	if Cycle.director().outcome != Cycle.Outcome.NONE:
		return
	for lane in regions:
		var outpost: LaneOutpost = front_outpost(lane)
		if outpost and outpost.land(at, fall_speed, star.worth() if star else 1.0) > 0.0:
			return
	# A landing by a spot under a walking breaker does both.
	for spot in spots:
		if spot.land(at, fall_speed) > 0.0:
			break
	for lane in regions:
		if risen(lane):
			risen(lane).land(at, fall_speed, _taln.loadout.get_behavior(&"impact") as Impact)


# --- outposts -----------------------------------------------------------------------

func _gather_outposts() -> void:
	for lane in regions:
		var here: Array = []
		for node: Node in lane.get_children():
			if node is LaneOutpost:
				here.append(node)
				(node as LaneOutpost).guard.struck_taln.connect(_on_struck.bind(BY_OUTPOST))
				(node as LaneOutpost).guard.marked.connect(guard_marked.emit)
				(node as LaneOutpost).fell.connect(_on_outpost_fell.bind(lane))
				(node as LaneOutpost).worked.connect(func(outpost: LaneOutpost, amount: float) -> void: outpost_worked.emit(outpost, amount))
		here.sort_custom(func(a: LaneOutpost, b: LaneOutpost) -> bool:
			return a.global_position.distance_to(well_position) < b.global_position.distance_to(well_position))
		outposts[lane] = here
		var guard := LaneGuard.new()
		guard.name = "Guard"
		guard.tuning = lane_tuning
		guard.muzzle = LaneOutpost.HEIGHT
		guard.struck_taln.connect(_on_struck.bind(BY_BREAKER))
		guard.marked.connect(guard_marked.emit)
		lane.site.add_child(guard)
		_site_guards[lane] = guard
		_site_homes[lane] = lane.site.global_position
		if RisenBreaker.is_on(lane_tuning):
			var it := RisenBreaker.new()
			it.name = "Risen"
			it.map = self
			it.lane = lane
			it.tuning = lane_tuning
			it.rose.connect(breaker_rose.emit)
			it.struck.connect(breaker_struck.emit)
			lane.site.add_child(it)
			_risen[lane] = it


## Where lane's constructs march: up the lane's middle, so the wave meets
## them, to the ring of the outpost in front; with none standing, the breaker.
func _route(lane: Region, across: float = 0.0, rank: int = 0) -> Array[Vector3]:
	var site: Vector3 = lane.site.global_position
	var outpost: LaneOutpost = front_outpost(lane)
	if outpost == null:
		return [site + Vector3(across, 0.0, 0.0).limit_length(region_tuning.site_radius * HOLD_SHARE)]
	var at: Vector3 = outpost.global_position
	var back: float = signf(well_position.z - at.z) * lane_tuning.outpost_radius
	# In the ring they hold on an arc on the Well's side of it, a later rank
	# nearer the middle.
	var reach: float = maxf(lane_tuning.outpost_radius * HOLD_SHARE - rank * lane_tuning.ally_spacing, LaneOutpost.FOOT_RADIUS * 2.0)
	var turn: float = clampf(across / lane_tuning.ally_spacing * lane_tuning.ally_hold_spacing / reach, -MAX_TURN, MAX_TURN)
	return [Vector3(site.x + across, 0.0, at.z + back), at + Vector3(sin(turn), 0.0, cos(turn) * signf(back)) * reach]


func _run_outposts(delta: float) -> void:
	for lane in standing_lanes():
		var ours: Array[AllyConstruct] = allies(lane)
		var front: LaneOutpost = front_outpost(lane)
		for outpost: LaneOutpost in outposts[lane]:
			outpost.tick(delta, ours, _taln, outpost == front)
		_site_guards[lane].tick(delta, ours, _taln)


func _on_outpost_fell(outpost: LaneOutpost, lane: Region) -> void:
	_taln.investiture.add(lane_tuning.outpost_income, &"outpost")
	for ally in allies(lane):
		ally.march(_route(lane, ally.across, ally.rank))
	if clears_strain() and _taln.toauma.strain > 0.0:
		var had: float = _taln.toauma.strain
		_taln.toauma.ease_strain()
		strain_cleared.emit(had)
	outpost_fell.emit(outpost)


## The other way of the test: 1 off, a while after Strain last changed.
func _fade_strain(delta: float) -> void:
	var toauma: Toauma = _taln.toauma
	if not fades_strain() or toauma.strain <= 0.0 or toauma.strain != _strain_was:
		_strain_was = toauma.strain
		_strain_still = 0.0
		return
	_strain_still += delta
	if _strain_still >= lane_tuning.strain_fade_seconds:
		toauma.ease_strain(1.0)


func fades_strain() -> bool:
	return lane_tuning.strain_fades or FADE_FLAG in OS.get_cmdline_user_args()


## Whether an outpost's fall takes Strain off: a test, off by default (spec v1.46).
func clears_strain() -> bool:
	return lane_tuning.outpost_clears_strain or CLEAR_FLAG in OS.get_cmdline_user_args()


func _on_structure_raised(structure: Structure) -> void:
	if structure.kind in MAP_FIGHTERS:
		var ally := structure as AllyConstruct
		structure.risen = _risen.get(ally.lane if ally else region_at(structure.global_position))
		structure.striking.connect(_on_map_striking)
		structure.struck.connect(_on_map_struck)


func _on_map_striking() -> void:
	_before_blow.clear()
	for slot: int in _swarm.get_commander_slots():
		if _swarm.get_enemy_hp(slot) > 0.0:
			_before_blow.append(slot)


func _on_map_struck(_hits: int, _damage: float) -> void:
	for slot in _before_blow:
		if _swarm.get_enemy_hp(slot) <= 0.0:
			var since: float = Cycle.director().play_time - _touched.get(slot, -INF)
			_touched.erase(slot)
			if since > lane_tuning.assist_seconds:
				_felled_by_map.append(slot)
	_before_blow.clear()


## A landing marks the commanders it hits: for assist_seconds one that a
## construct or a tower finishes is still Taln's kill (spec v1.26).
func _on_landed_by_commander(fall_speed: float, at: Vector3) -> void:
	var impact := _taln.loadout.get_behavior(&"impact") as Impact
	if impact == null:
		return
	var reach: float = impact.strike_for(fall_speed).y
	for slot: int in _swarm.get_commander_slots():
		var gap: Vector3 = _swarm.get_enemy_position(slot) - at
		if Vector2(gap.x, gap.z).length() <= reach:
			_touched[slot] = Cycle.director().play_time


func _on_taln_contacted(damage: float, type: int) -> void:
	_on_struck(_taln.health.damage(damage, type as Damage.Type), BY_SWARM)


func _on_struck(amount: float, source: StringName) -> void:
	if amount <= 0.0:
		return
	struck_by[source] = struck_by.get(source, 0.0) + amount
	struck_in_all[source] = struck_in_all.get(source, 0.0) + amount
	taln_struck.emit(source, amount)


## A commander the constructs or a tower killed counts, but only a kill Taln
## had a hand in is a commander_killed: that is what offers him a bargain,
## and the offer pauses the run wherever he is.
func _on_died(type_id: StringName, at: Vector3, rewarded: bool) -> void:
	if Cycle.director().outcome != Cycle.Outcome.NONE:
		return  # The light at the end took it (LaneFall); the run is counted.
	if rewarded and not _felled_by_map.is_empty() and region_tuning.commander_type \
			and type_id == region_tuning.commander_type.id:
		_felled_by_map.pop_back()
		commanders_killed += 1
		return
	super(type_id, at, rewarded)


## Takes seconds off lane's hold; at 0 its breaker falls.
func _wear(lane: Region, seconds: float) -> void:
	if is_fallen(lane):
		return
	var before: int = _cracks(lane)
	hold_left[lane] = maxf(hold_left[lane] - seconds, 0.0)
	if hold_left[lane] <= 0.0:
		_fell(lane)
	elif _cracks(lane) > before:
		fall.crack(lane)
		breaker_cracked.emit(lane, _cracks(lane))


## How many of its thirds lane's breaker has lost (0 to 2 while it stands).
func _cracks(lane: Region) -> int:
	return floori((1.0 - hold_left[lane] / lane_tuning.breaker_hold_seconds) * CRACKS)


## Takes this share of the whole hold off lane's breaker.
func wear_share(lane: Region, share: float) -> void:
	_wear(lane, share * lane_tuning.breaker_hold_seconds)


func _fell(lane: Region) -> void:
	hold_left[lane] = 0.0
	if _risen.has(lane):
		_risen[lane].fall()
	fall.fell(lane)
	lane.site.set_state(BreakerSite.State.FALLEN)
	_taln.investiture.add(region_tuning.breaker_income, &"breaker")
	breaker_fell.emit(lane)
	if standing_lanes().is_empty():
		_taln.agony.breaker_active = false
		Cycle.director().end_cycle(Cycle.Outcome.HELD)
		return
	var offer: Array[SkillDef] = draw_offer()
	if not offer.is_empty():
		kit_offered.emit(offer)


## A kit break made inside a standing breaker's site wears it by its kills.
func _on_break_closed(at: Vector3, kills: int, _bonus: float) -> void:
	if kills <= 0 or Cycle.director().outcome != Cycle.Outcome.NONE:
		return
	for lane in standing_lanes():
		if is_open(lane) and risen(lane) == null and lane.site.is_inside(at):
			_wear(lane, kills * lane_tuning.break_cut_per_kill)
			return


func _raise_heart() -> void:
	heart = WellHeart.new()
	heart.max_hp = lane_tuning.well_hp
	heart.pull_radius = lane_tuning.well_pull_radius
	heart.body_radius = lane_tuning.well_body_radius
	for type: SwarmType in [_spawner.swarm_type, region_tuning.commander_type, region_tuning.siege_pack_type]:
		if type:
			heart.hit_of[type.id] = type.contact_damage
	for foe in lane_tuning.foes:
		heart.hit_of[foe.type.id] = foe.well_damage
	heart.crumbled.connect(_on_heart_crumbled)
	_structures.add(heart, well_position, 0)


func _raise_scent() -> void:
	_scent = Structure.new()
	_scent.kind = SCENT_KIND
	_scent.lure_group = Structure.GROUP_TALN
	_scent.counted = false
	_scent.lifetime_left = INF
	_structures.add(_scent, _taln.global_position, 0)


func _on_heart_crumbled(_structure: Structure, by_swarm: bool) -> void:
	if not by_swarm:
		return  # A new cycle cleared it.
	well_fell.emit()
	Cycle.director().end_cycle(Cycle.Outcome.CLOSED)


## The swarm's goal is the Well's heart.
func _point_swarm() -> void:
	_swarm.set_known_position(well_position)
	_swarm.set_known(true)


## The scent follows Taln; it pulls only while he stands at lane level.
func _move_scent() -> void:
	if not is_instance_valid(_scent):
		return
	var at: Vector3 = _taln.global_position
	_scent.global_position = at
	var on_lane: bool = not _taln.airborne and not _taln.frozen and at.y <= lane_tuning.aggro_height
	_scent.pull_radius = lane_tuning.aggro_radius if on_lane else 0.0


## Counts each lane in discs from its breaker to the Well.
func _probe() -> void:
	for lane in regions:
		var from: Vector3 = site_home(lane)
		var length: float = absf(well_position.z - from.z)
		var steps: int = maxi(ceili(length / lane_tuning.probe_step), 1)
		var count: int = 0
		var lead: float = -1.0
		for i in steps + 1:
			var z: float = lerpf(from.z, well_position.z, float(i) / steps)
			# The last discs sit in the court the lanes share, toward the Well.
			var x: float = from.x if i < steps else lerpf(from.x, well_position.x, 0.5)
			var here: int = _swarm.query_count_in_radius(Vector3(x, 0.0, z), lane_tuning.probe_radius)
			count += here
			if here > 0:
				lead = absf(well_position.z - z)
		var ours: Array[AllyConstruct] = allies(lane)
		var front: float = -1.0
		for ally in ours:
			front = maxf(front, absf(well_position.z - ally.global_position.z))
		_pressure[lane] = {"count": count, "lead": lead, "ours": ours.size(), "front": front}


## The lane Taln is in (the nearest by its breaker's x when between two).
func _follow_taln() -> void:
	var here: Region = region_at(_taln.global_position)
	if here == null:
		var best: float = INF
		for lane in regions:
			var d: float = absf(lane.site.global_position.x - _taln.global_position.x)
			if d < best:
				best = d
				here = lane
	if here != null and here != current:
		current = here
		region_entered.emit(current)
