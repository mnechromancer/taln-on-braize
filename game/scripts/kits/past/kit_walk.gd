class_name KitWalk
extends KitPast
## The Pass (P2-62, spec v1.77): people leave their valley with Auntie, an
## animal like a small hill, who carries what they have and whoever can't walk.
## What the enemies go for moves here: KitWell is wherever she is. She walks by
## herself, stops for a Fortress in the road or for too many of them before her,
## and runs when he comes down hard beside her. The Thunderclast gets up behind
## them and follows. Reaching the pass ends the run; what counts is how many do.

signal took_some(people: int)
signal started_to_run
signal stopped(why: Why)

enum Why { WALKS, RUNS, FORTRESS, CROWD }

const HEAD := 6.5
## The last of them ride on her: the old ones and the small ones.
const RIDERS := 9
const HOME_EVERY := 0.4

var left_of_them: int = 0
var taken: int = 0
## How far along the way she is (m), and how fast.
var along: float = 0.0
var pace: float = 0.0
var why: Why = Why.WALKS
## Seconds she still runs, and until she would again.
var runs_left: float = 0.0
var rest_left: float = 0.0
var auntie: KitAuntie
var way := Curve2D.new()

var _clast_along: float = 0.0
var _clast_rests: float = 0.0
var _clast_thirds: int = 3
var _kneels_left: float = 0.0
var _clock: float = 0.0
var _alarm: float = 0.0
var _home_left: float = 0.0
var _trampled: int = 0
var _owed: float = 0.0
var _guards_from: Vector3 = Vector3.ZERO
var people: KitPeople
var _at: PackedVector3Array = []
var _spots: PackedVector2Array = []


func _init(of: KitRun, there: KitStation) -> void:
	super(of, there)
	name = "KitWalk"


func _ready() -> void:
	left_of_them = station.people
	along = station.walk_from
	for point in station.walk:
		way.add_point(point)
	auntie = KitAuntie.new(run.figures)
	add_child(auntie)
	_move_her(0.0)
	_guards_from = run.well_at()
	run.landed_hard.connect(_on_landed_hard)
	_build()


## The place this far along the way, and which way it goes on from there.
func place(at: float) -> Vector3:
	return KitMapLayout.on_ground(way.sample_baked(clampf(at, 0.0, way.get_baked_length()), true))


func heading(at: float) -> Vector3:
	return (place(at + 3.0) - place(at - 3.0)).normalized()


func to_go() -> float:
	return maxf(way.get_baked_length() - along, 0.0)


func tick(delta: float) -> void:
	_clock += delta
	_alarm = maxf(0.0, _alarm - delta)
	runs_left = maxf(0.0, runs_left - delta)
	rest_left = maxf(0.0, rest_left - delta)
	_clast_rests = maxf(0.0, _clast_rests - delta)
	_kneels_left = maxf(0.0, _kneels_left - delta)
	var now: Why = _why()
	if now != why:
		why = now
		if why == Why.FORTRESS or why == Why.CROWD:
			stopped.emit(why)
	# With no Fortress left she smells the pass, and goes faster.
	var walks: float = station.walk_pace if _next_fortress() < INF else station.last_pace
	var want: float = station.run_pace if why == Why.RUNS else walks if why == Why.WALKS else 0.0
	pace = move_toward(pace, want, delta * (6.0 if want > walks or want == 0.0 else 1.2))
	_move_her(delta)
	_clear_before_her(delta)
	_bring_it_down()
	if _clock >= station.clast_wakes and not run.breaker_walks and not run.breaker.is_down:
		run.breaker.open_up()
		run._rise()
		happened.emit(&"past.behind")
	_home_left -= delta
	if _home_left <= 0.0:
		_home_left = HOME_EVERY
		_bring_guards()
		# He comes back to where they are.
		var ahead: Vector3 = heading(along)
		run.taln().home = run.open_near(run.well_at() + ahead * 9.0 + Vector3(-ahead.z, 0.0, ahead.x) * 4.0)
	if to_go() <= 0.5:
		run._end(Cycle.Outcome.HELD)


func _why() -> Why:
	var fortress: float = _next_fortress()
	if fortress - along < station.stops_at:
		return Why.FORTRESS
	if runs_left > 0.0:
		return Why.RUNS
	var nose: Vector3 = run.well_at() + heading(along) * HEAD
	# Once she stands she waits until most of them are gone.
	var many: int = maxi(1, station.stops_for / 2) if why == Why.CROWD else station.stops_for
	return Why.CROWD if run.swarm().query_count_in_radius(nose, station.stops_near) >= many else Why.WALKS


## How far along the way the next Fortress stands, or INF.
func _next_fortress() -> float:
	var least: float = INF
	for stone in run.outposts:
		if not stone.is_down:
			var at: float = way.get_closest_offset(Vector2(stone.global_position.x, stone.global_position.z))
			if at > along - 4.0:
				least = minf(least, at)
	return least


func _move_her(delta: float) -> void:
	along = minf(along + pace * delta, way.get_baked_length())
	var well: Node3D = run.get_node(^"KitWell")
	well.global_position = place(along)
	run.swarm().set_known_position(well.global_position)
	auntie.go_to(well.global_position, heading(along), pace, why == Why.CROWD, delta)


## What stands in her way gives in, and so does whoever is under her feet while she runs.
func _clear_before_her(delta: float) -> void:
	if pace < 0.1:
		return
	var nose: Vector3 = run.well_at() + heading(along) * HEAD * 0.7
	for block in run.blocks_near(nose, 4.0):
		block.take_damage(9999.0)
	for tower in run.towers_near(nose, 4.0):
		tower.take_damage(run.tuning.tread_damage * 4.0 * delta)
	if why != Why.RUNS:
		return
	var swarm: SwarmServer = run.swarm()
	swarm.set_striker(Kit.STRIKERS[&"meteor"])
	var before: int = run.kills
	swarm.blast(nose, 4.5, station.run_hurts * delta, Damage.Type.KINETIC, 4.0, 3.0, 3.0)
	_trampled += run.kills - before


# --- what makes her run ------------------------------------------------------------

func _on_landed_hard(at: Vector3, _speed: float, _hits: int) -> void:
	if at.distance_to(run.well_at()) < station.run_hears:
		frighten()


func frighten() -> void:
	if rest_left > 0.0 or _next_fortress() - along < station.stops_at:
		return
	runs_left = station.run_seconds
	rest_left = station.run_seconds + station.run_rest
	auntie.calls()
	run.sounds.play(&"call", run.well_at(), 1.0, 0.5)
	run.pop(KitText.WALK_RUNS, run.well_at() + Vector3.UP * 7.0)
	started_to_run.emit()
	happened.emit(&"past.runs")


# --- who gets to them ----------------------------------------------------------------

## A small one takes less than one of them, so what is left over waits for the next.
func takes_hit(amount: float) -> bool:
	_owed += amount * station.people_a_point
	var many: int = floori(_owed)
	_owed -= many
	_take(many)
	return true


func _take(many: int) -> void:
	var gone: int = mini(left_of_them, many)
	if gone <= 0:
		return
	left_of_them -= gone
	taken += gone
	_alarm = 1.5
	took_some.emit(gone)
	run.pop(KitText.FERRY_LOST % gone, run.well_at() + Vector3.UP * 6.0)
	run.well_health = run.tuning.well_health * left_of_them / maxf(station.people, 1.0)
	if left_of_them <= 0:
		run._end(Cycle.Outcome.CLOSED)


# --- the Thunderclast behind them ------------------------------------------------------

## It goes down on its knees with every third of its Health that is gone.
func _bring_it_down() -> void:
	var breaker: KitFoeStone = run.breaker
	if not run.breaker_walks or breaker.is_down:
		return
	var thirds: int = ceili(breaker.share() * 3.0)
	if thirds < _clast_thirds:
		_clast_thirds = thirds
		_kneels_left = station.clast_kneels
		run.say(KitText.WALK_CLAST_KNEELS)
		run.sounds.play(&"kneeling", breaker.global_position)
		run.shake(0.4)
	if breaker.clast:
		breaker.clast.is_up = _kneels_left <= 0.0


func breaker_goes(from: Vector3) -> Variant:
	if _clast_rests > 0.0 or _kneels_left > 0.0:
		return from
	_clast_along = maxf(_clast_along, way.get_closest_offset(Vector2(from.x, from.z)))
	return place(minf(_clast_along + 5.0, along))


## The next Fortress in their road.
func goal(_usual: KitFoeStone) -> KitFoeStone:
	for stone in run.outposts:
		if not stone.is_down:
			return stone
	return null


## It takes some of them and stands there for a while, and she runs.
func breaker_came() -> bool:
	if _clast_rests > 0.0 or _kneels_left > 0.0:
		return true
	_clast_rests = station.clast_rests
	_take(station.clast_takes)
	run.well_hit.emit(float(station.clast_takes))
	run.shake(0.5)
	run.sounds.play(&"slams", run.well_at())
	rest_left = 0.0
	frighten()
	return true


func goes_on() -> bool:
	run.say(KitText.WALK_CLAST_DOWN)
	return true


## How far behind them it is, or INF.
func clast_behind() -> float:
	return along - _clast_along if run.breaker_walks and not run.breaker.is_down else INF


func clast_kneels() -> bool:
	return _kneels_left > 0.0


# --- where the others are ----------------------------------------------------------------

## First from ahead, then out of the side valleys. Once the last Fortress is
## down nobody comes from ahead any more: they all come after her.
func wave_from(part: int) -> Variant:
	var fortress: float = _next_fortress()
	if part <= 0 and fortress < INF:
		return place(minf(maxf(along + station.wave_ahead, fortress + station.wave_past), way.get_baked_length() - 3.0))
	var sides: Array[Vector3] = []
	for one in station.wave_places:
		sides.append(KitMapLayout.on_ground(one))
	var her: Vector3 = run.well_at()
	# Not right beside them, and rather ahead than behind.
	sides = sides.filter(func(at: Vector3) -> bool: return at.distance_to(her) > 22.0)
	sides.sort_custom(func(a: Vector3, b: Vector3) -> bool: return _far(a, her) < _far(b, her))
	return sides[clampi(part - 1, 0, sides.size() - 1)] if not sides.is_empty() else null


func _far(at: Vector3, her: Vector3) -> float:
	var is_ahead: bool = (at - her).dot(heading(along)) > 0.0
	return at.distance_to(her) + (18.0 if is_ahead != (_next_fortress() < INF) else 0.0)


## Some of them carry spears, and whoever he won a road with goes along too.
func sends_guards() -> bool:
	var there: int = run.structures().of_kind(&"kit_guard").size()
	for i in mini(station.spears - there, 2):
		var back: Vector3 = run.well_at() - heading(along) * 8.0
		run._walks_road(run.add_unit(&"guard", KitRun.GUARD, run.open_near(back + Vector3(i * 2.0 - 1.0, 0.0, 0.0))), 0)
	return true


## Whoever Summoner has at the Well goes where it goes.
func _bring_guards() -> void:
	var by: Vector3 = run.well_at() - _guards_from
	_guards_from = run.well_at()
	for unit in run.units():
		if unit.guards_well and unit.has_post and not unit.charging:
			unit.post += by


func post_of(unit: KitUnit) -> Variant:
	var ahead: Vector3 = heading(along)
	var side := Vector3(-ahead.z, 0.0, ahead.x)
	var beside: Array[KitUnit] = run.units().filter(func(one: KitUnit) -> bool: return one.on_road)
	var i: int = beside.find(unit)
	# In two lines before her and at her sides.
	return run.well_at() + ahead * (11.0 - (i / 2) * 3.2) + side * ((i % 2) * 2.0 - 1.0) * (3.2 + 0.9 * minf(i / 2, 3.0))


# --- what the screens say --------------------------------------------------------------------

func number() -> float:
	return left_of_them


func stood() -> float:
	return float(left_of_them) / station.people


func title() -> String:
	return KitText.WALK_TITLE % left_of_them


func aim_text() -> String:
	var behind: float = clast_behind()
	if behind < 30.0:
		return KitText.WALK_AIM_BEHIND
	return KitText.WALK_AIM_FORTRESS if _next_fortress() < INF else KitText.WALK_AIM


func aim_icon() -> StringName:
	var says: String = aim_text()
	return &"fortress" if says == KitText.WALK_AIM_FORTRESS else &"auntie" if says == KitText.WALK_AIM else run.breaker.icon()


func shown() -> Dictionary:
	var line: String = [KitText.WALK_GOES, KitText.WALK_HURRIES, KitText.WALK_FORTRESS, KitText.WALK_CROWD][why]
	return {"icon": &"auntie", "text": "%s   %s" % [line, KitText.counted(KitText.WALK_COUNT % [left_of_them, ceili(to_go())])],
			"share": 1.0 - to_go() / maxf(way.get_baked_length() - station.walk_from, 1.0), "hot": _alarm > 0.0 or clast_behind() < 20.0}


func facts() -> Array[Array]:
	return [[&"auntie", KitText.counted(KitText.END_WALK % [left_of_them, taken])]]


func draw_on(map: Control, at: Callable) -> void:
	var line := PackedVector2Array()
	for i in 41:
		line.append(at.call(place(lerpf(along, way.get_baked_length(), i / 40.0))))
	map.draw_polyline(line, Color(KitLook.PALETTE.color(&"day_low"), 0.5), 2.0)
	var pass_at: Vector2 = at.call(place(way.get_baked_length()))
	map.draw_line(pass_at + Vector2(-9.0, 0.0), pass_at + Vector2(9.0, 0.0), KitLook.PALETTE.color(&"honor"), 3.0)


# --- how they look ----------------------------------------------------------------------------

func _build() -> void:
	people = KitPeople.crowd(run.figures, maxi(station.people - RIDERS, 1))
	add_child(people)
	var rng := RandomNumberGenerator.new()
	rng.seed = 62
	# At her sides from her shoulders back, and in a crowd behind her.
	for i in maxi(station.people - RIDERS, 1):
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var row: int = i / 4
		if i % 4 < 2:
			_spots.append(Vector2(side * (3.9 + rng.randf() * 1.5), 2.5 - row * 1.15 + rng.randf() * 0.6))
		else:
			_spots.append(Vector2(side * rng.randf_range(0.3, 3.4), -7.6 - row * 0.8 + rng.randf() * 0.6))
		_at.append(_spot(i))


func _spot(i: int) -> Vector3:
	var ahead: Vector3 = heading(along)
	return run.well_at() + ahead * _spots[i].y + Vector3(-ahead.z, 0.0, ahead.x) * _spots[i].x


func _process(delta: float) -> void:
	auntie.show_riders(mini(left_of_them, RIDERS))
	var many: int = clampi(left_of_them - RIDERS, 0, _at.size())
	people.only(many)
	# Each goes after their own place beside her, a little faster than she does.
	for i in many:
		var by: Vector3 = _spot(i) - _at[i]
		var fast: float = clampf(by.length() * 1.6, 0.0, maxf(pace, 0.6) * 1.35 + 0.2)
		var step: Vector3 = by.limit_length(fast * delta)
		_at[i] += step
		var turned: float = atan2(-by.x, -by.z) if by.length() > 0.5 else atan2(-heading(along).x, -heading(along).z)
		people.stands(i, _at[i], turned + sin(i * 2.4) * 0.3, KitPeople.Doing.DUCKS if why == Why.CROWD and i % 3 != 0 else KitPeople.Doing.BY_ITSELF)
