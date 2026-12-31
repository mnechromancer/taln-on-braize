class_name KitLake
extends KitPast
## The Lake (P2-74, spec v1.88): the map lies under warm water no deeper than a
## knee. In it they walk slowly, a sickness spreads fast and a hard landing makes
## a wave. Again and again the lake goes away through its holes, which draw
## whoever is near, and for a while it is mud: the people of the huts come out
## for the fish that lie there, and the Thunderclast is stuck. Then it comes
## back up out of the holes and throws whoever stands there. There is a hole under each Fortress, stopped up until that falls. What
## counts is how many baskets of fish got home.

signal goes
signal is_out
signal comes
signal took(at: Vector3)
signal threw(who: StringName, at: Vector3)
signal fetched
signal raided
signal lost_one(at: Vector3)

enum At { IN, GOES, OUT, COMES }
enum Doing { HOME, OUT, WORKS, BACK, GONE }

const LOOK_EVERY := 0.2
## The water over the ground, and how much of that is left in the mud.
const DEEP := 0.44
const HOLE_WIDE := 2.4
## Nobody gets fish this near a hole or a stone.
const CLEAR := 3.4
const SHORE := -5.5
const HUTS: PackedScene = preload("res://art/models/lake.glb")
## Which of the models stands where (x, z), and how far it is turned.
const STANDS: Array[Array] = [
	[&"HutLong", Vector3(-9.5, 0, 7.0), 0.1], [&"Hut", Vector3(1.5, 0, 9.0), 0.0], [&"HutLong", Vector3(11.5, 0, 6.5), -0.15],
	[&"Hut", Vector3(-17.5, 0, 2.5), 0.5], [&"Hut", Vector3(19.5, 0, 1.5), -0.5], [&"Rack", Vector3(-6.0, 0, -1.6), 0.25], [&"Rack", Vector3(7.0, 0, -2.0), -0.3],
	[&"Rack", Vector3(13.5, 0, -1.0), 0.1], [&"Pole", Vector3(-12.5, 0, -7.5), 0.0], [&"Pole", Vector3(12.5, 0, -8.0), 0.0], [&"Pole", Vector3(-27.0, 0, -24.0), 0.0], [&"Pole", Vector3(26.0, 0, -26.0), 0.0],
]
const PUNTS: Array[Array] = [
	[Vector3(-13.5, 0, -12.0), 0.5], [Vector3(15.0, 0, -13.5), -0.7], [Vector3(-2.5, 0, -19.5), 1.3], [Vector3(27.0, 0, -52.0), 0.3], [Vector3(-31.0, 0, -60.0), 1.0], [Vector3(6.5, 0, -58.0), 2.1],
]
## They come and go here, before the huts.
const DOOR := Vector3(0.0, 0.0, -3.0)
## One place with fish has this many of them lying about.
const FISH_A_PLACE := 3


class Fisher:
	var at: Vector3
	var home: Vector3
	var doing: Doing = Doing.HOME
	## Which place with fish he is at or goes to, or -1.
	var fish: int = -1
	var left: float = 0.0
	var has_some: bool = false
	var runs: bool = false
	var turned: float = 0.0


class Ring:
	var at: Vector3
	var out: float = 0.0
	var done: Dictionary[int, bool] = {}


var state: At = At.IN
var left: float = 0.0
var times: int = 0
var baskets: int = 0
var gone: int = 0
## How many of theirs went down with the water.
var drawn: int = 0
var folk: Array[Fisher] = []
## Where there is fish, and whether somebody has it or fetches it.
var fish: PackedVector3Array = []
var claimed: Array[bool] = []

var _rings: Array[Ring] = []
## Whoever goes after a fisher: serial by slot.
var _after: Dictionary[int, int] = {}
var _look_left: float = 0.0
var _raid_left: float = 0.0
var _owed: float = 0.0
var _alarm: float = 0.0
## Whom it has thrown this time, by serial; Taln is -1.
var _gushed: Dictionary[int, bool] = {}
var _rng := RandomNumberGenerator.new()
var _water: MeshInstance3D
var _look: ShaderMaterial
var people: KitPeople
var _carried: MultiMeshInstance3D
var _lies: MultiMeshInstance3D
var _punts: Array[Node3D] = []


func _init(of: KitRun, there: KitStation) -> void:
	super(of, there)
	name = "KitLake"


func _ready() -> void:
	left = station.lake_first
	_rng.seed = 74
	run.landed_hard.connect(_on_landed_hard)
	run.outpost_fell.connect(_on_outpost_fell)
	run.swarm().set_blight_mults(1.0, station.lake_sick)
	run.breaker.takes = station.clast_wet
	_build()


func is_wet() -> bool:
	return state != At.OUT


## 1 while it is in, 0 while it is out.
func level() -> float:
	match state:
		At.GOES:
			return smoothstep(0.0, 1.0, left / station.lake_goes)
		At.OUT:
			return 0.0
		At.COMES:
			return smoothstep(0.0, 1.0, 1.0 - left / station.lake_comes)
	return 1.0


func tick(delta: float) -> void:
	left -= delta
	_alarm = maxf(0.0, _alarm - delta)
	if left <= 0.0:
		_turn()
	if state == At.GOES:
		_draw_in(delta)
	elif is_gushing():
		_gush()
	if state == At.OUT and _raid_left > 0.0:
		_raid_left -= delta
		if _raid_left <= 0.0:
			_raid()
	_run_rings(delta)
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = LOOK_EVERY
		if is_wet():
			for slot: int in run.everyone():
				run.swarm().slow_enemy(slot, station.lake_slow, LOOK_EVERY * 2.0)
		_watch_folk()
	for one in folk:
		_step(one, delta)
	if run.breaker.clast and run.breaker_walks and not run.breaker.is_down:
		run.breaker.clast.is_up = is_wet()


func _turn() -> void:
	match state:
		At.IN:
			state = At.GOES
			left = station.lake_goes
			times += 1
			run.warn(KitText.LAKE_SAY_GOES)
			run.sounds.tell(&"storm_far")
			goes.emit()
			happened.emit(&"past.goes")
		At.GOES:
			state = At.OUT
			left = station.lake_out
			run.say(KitText.LAKE_SAY_OUT)
			run.swarm().set_blight_mults(1.0, 1.0)
			run.breaker.takes = station.clast_stuck
			_lay_out()
			_raid_left = station.raid_after
			is_out.emit()
			happened.emit(&"past.out")
		At.OUT:
			state = At.COMES
			left = station.lake_comes
			_gushed.clear()
			run.warn(KitText.LAKE_SAY_COMES)
			run.sounds.tell(&"storm_far", 0.8)
			run.swarm().set_blight_mults(1.0, station.lake_sick)
			run.breaker.takes = station.clast_wet
			fish.clear()
			claimed.clear()
			for one in folk:
				if one.doing == Doing.OUT or one.doing == Doing.WORKS:
					one.doing = Doing.BACK
			comes.emit()
		At.COMES:
			state = At.IN
			left = station.lake_every


# --- its holes ---------------------------------------------------------------------

## Where the water goes down now: those under a Fortress that stands are shut.
func open_holes() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for hole in station.holes:
		var at: Vector3 = KitMapLayout.on_ground(hole)
		if not run.outposts.any(func(one: KitFoeStone) -> bool: return not one.is_down and one.global_position.distance_to(at) < 3.0):
			out.append(at)
	return out


## How fast the water goes there, so far from the hole.
func _pull(off: float) -> float:
	return station.hole_pull * (1.0 - 0.65 * off / station.hole_reach) * (1.0 - level() * 0.4)


func _draw_in(delta: float) -> void:
	var swarm: SwarmServer = run.swarm()
	var him: KitTaln = run.taln()
	for hole in open_holes():
		for slot: int in swarm.indices_in_radius(hole, station.hole_reach):
			var to: Vector3 = hole - swarm.get_enemy_position(slot)
			to.y = 0.0
			var off: float = to.length()
			var type: SwarmType = swarm.get_enemy_type(slot)
			if off < HOLE_WIDE * 0.6:
				swarm.set_striker(0)
				if swarm.strike(slot, 9999.0 if type and type.mass <= run.tuning.big_mass else station.hole_his * 20.0 * delta, Damage.Type.KINETIC, Vector3.ZERO):
					drawn += 1
					took.emit(hole)
				continue
			# A big one stands firmer.
			swarm.move_enemy(slot, to / off * minf(_pull(off) / maxf(1.0, type.mass / 2.0 if type else 1.0) * delta, off))
		if him.state != KitTaln.State.GROUND:
			continue
		var by: Vector3 = hole - him.global_position
		by.y = 0.0
		if by.length() < station.hole_reach and by.length() > 0.2:
			him.global_position = run.slide(him.global_position, by.normalized() * _pull(by.length()) * 0.55 * delta, 0.5)
		if by.length() < HOLE_WIDE * 0.7:
			him.health.damage(station.hole_his * delta, Damage.Type.KINETIC)


func is_gushing() -> bool:
	return state == At.COMES and left > station.lake_comes - station.gush_seconds


## Everybody once a time.
func _gush() -> void:
	var swarm: SwarmServer = run.swarm()
	var him: KitTaln = run.taln()
	for hole in open_holes():
		for slot: int in swarm.indices_in_radius(hole, station.gush_reach):
			var serial: int = swarm.get_enemy_serial(slot)
			if _gushed.has(serial):
				continue
			_gushed[serial] = true
			var away: Vector3 = swarm.get_enemy_position(slot) - hole
			away.y = 0.0
			swarm.set_striker(0)
			if swarm.strike(slot, station.gush_hurts, Damage.Type.KINETIC, away.normalized() * station.wave_push):
				drawn += 1
			else:
				swarm.lift_enemy(slot, station.gush_throws * 0.6)
			threw.emit(&"theirs", hole)
		var off := Vector2(him.global_position.x - hole.x, him.global_position.z - hole.z)
		if not _gushed.has(-1) and him.in_reach() and him.global_position.y < 3.0 and off.length() < station.gush_reach * 0.6:
			_gushed[-1] = true
			him.launch(Vector3.UP * station.gush_throws)
			run.shake(0.5)
			threw.emit(&"taln", hole)
		if Engine.get_physics_frames() % 4 == 0:
			run.fx.puff(hole + Vector3.UP * _rng.randf_range(0.5, 5.0), 7, KitLook.PALETTE.color(&"day_low"), 9.0, 0.3)


## The holes draw him, or are about to.
func _draws() -> bool:
	return state == At.GOES or state == At.IN and left < 2.5


## The nearest hole, as long as it draws him where he is.
func keep_from() -> Variant:
	var from: Vector3 = run.taln().global_position
	var best: Variant = null
	if _draws():
		for hole in open_holes():
			if hole.distance_to(from) < station.hole_reach and (best == null or hole.distance_to(from) < (best as Vector3).distance_to(from)):
				best = hole
	return best


## Away from the holes while they draw.
func safe_place(from: Vector3) -> Variant:
	if not _draws():
		return null
	for hole in open_holes():
		var out: Vector3 = from - hole
		out.y = 0.0
		if out.length() < station.hole_reach + 1.0:
			return run.open_near(hole + (out.normalized() if out.length() > 0.1 else Vector3.BACK) * (station.hole_reach + 4.0))
	return null


func _on_outpost_fell(_stone: KitFoeStone) -> void:
	run.say(KitText.LAKE_SAY_HOLE)


# --- his waves -----------------------------------------------------------------------

func _on_landed_hard(at: Vector3, _speed: float, _hits: int) -> void:
	if state == At.IN:
		make_wave(at)


func make_wave(at: Vector3) -> void:
	var ring := Ring.new()
	ring.at = Vector3(at.x, 0.0, at.z)
	_rings.append(ring)
	run.fx.puff(ring.at + Vector3.UP * 0.5, 26, KitLook.PALETTE.color(&"day_low"), 9.0, 0.3)


func _run_rings(delta: float) -> void:
	var swarm: SwarmServer = run.swarm()
	for ring: Ring in _rings.duplicate():
		ring.out += station.wave_pace * delta
		if ring.out > station.wave_reach:
			_rings.erase(ring)
			continue
		for slot: int in swarm.indices_in_radius(ring.at, ring.out):
			var serial: int = swarm.get_enemy_serial(slot)
			if ring.done.has(serial):
				continue
			ring.done[serial] = true
			var away: Vector3 = swarm.get_enemy_position(slot) - ring.at
			away.y = 0.0
			swarm.set_striker(Kit.STRIKERS[&"meteor"])
			swarm.strike(slot, 2.0, Damage.Type.KINETIC, away.normalized() * station.wave_push * (1.0 - 0.5 * ring.out / station.wave_reach))
			swarm.stagger(slot, station.wave_stuns)


# --- the people ------------------------------------------------------------------------

## Fish lies where somebody can walk to it.
func _lay_out() -> void:
	fish.clear()
	claimed.clear()
	var room: Rect2 = run.map_rect.grow(-3.0)
	for i in station.fish * 12:
		if fish.size() >= station.fish:
			break
		var at := Vector3(_rng.randf_range(room.position.x, room.end.x), 0.0, _rng.randf_range(room.position.y, SHORE - 8.0))
		if at.distance_to(DOOR) > station.fish_far or not _is_clear(at) or not _can_walk(DOOR, at):
			continue
		fish.append(at)
		claimed.append(false)


func _is_clear(at: Vector3) -> bool:
	for hole in station.holes:
		if at.distance_to(KitMapLayout.on_ground(hole)) < CLEAR + 1.5:
			return false
	for other in fish:
		if at.distance_to(other) < CLEAR:
			return false
	return not run.is_stone_at(at, 1.4)


func _can_walk(from: Vector3, to: Vector3) -> bool:
	var steps: int = ceili(from.distance_to(to) / 0.8)
	for i in range(1, steps):
		if run.is_stone_at(from.lerp(to, float(i) / steps), 0.7):
			return false
	return true


## As many as can be out at once, as long as there is fish they dare go for.
func _send_out() -> void:
	var is_free: Array[bool] = []
	for i in fish.size():
		is_free.append(not claimed[i] and run.swarm().query_count_in_radius(fish[i], station.fisher_dares) == 0)
	var sent: int = folk.filter(func(one: Fisher) -> bool: return one.doing != Doing.HOME and one.doing != Doing.GONE).size()
	for one in folk:
		if sent >= station.fishers:
			return
		if one.doing == Doing.HOME and _pick(one, is_free):
			sent += 1


## The nearest fish nobody goes for, if there is time to be back with it.
func _pick(one: Fisher, is_free: Array[bool]) -> bool:
	var least: float = INF
	var which: int = -1
	for i in fish.size():
		var off: float = one.at.distance_to(fish[i])
		if is_free[i] and off < least:
			least = off
			which = i
	if which < 0 or least * 2.0 / station.fisher_pace + station.fish_seconds > left + station.lake_comes:
		return false
	is_free[which] = false
	claimed[which] = true
	one.fish = which
	one.runs = false
	one.doing = Doing.OUT
	return true


func _step(one: Fisher, delta: float) -> void:
	match one.doing:
		Doing.OUT:
			if _go(one, fish[one.fish], station.fisher_pace, delta):
				one.doing = Doing.WORKS
				one.left = station.fish_seconds
		Doing.WORKS:
			one.left -= delta
			if one.left <= 0.0:
				one.has_some = true
				one.doing = Doing.BACK
		Doing.BACK:
			var pace: float = station.fisher_runs if one.runs else station.fisher_pace
			if _go(one, one.home, pace * (station.lake_slow if is_wet() else 1.0), delta):
				one.doing = Doing.HOME
				one.runs = false
				if one.has_some:
					one.has_some = false
					baskets += 1
					fetched.emit()


## True once there.
func _go(one: Fisher, to: Vector3, pace: float, delta: float) -> bool:
	var by := Vector3(to.x - one.at.x, 0.0, to.z - one.at.z)
	if by.length() < 0.3:
		return true
	one.turned = atan2(-by.x, -by.z)
	one.at += by.limit_length(pace * delta)
	return false


## Who is near them, and who goes after them.
func _watch_folk() -> void:
	var swarm: SwarmServer = run.swarm()
	var still: Dictionary[int, int] = {}
	for one in folk:
		if one.doing == Doing.HOME or one.doing == Doing.GONE:
			continue
		var slot: int = swarm.find_nearest_index(one.at, station.fisher_drawn)
		if slot < 0 or run.foes.foe_in(slot) != null:
			continue
		var there: Vector3 = swarm.get_enemy_position(slot)
		var off: float = Vector2(there.x - one.at.x, there.z - one.at.z).length()
		if off < 1.5 and swarm.get_enemy_stagger_time(slot) <= 0.0:
			_lose(one)
			# As at the huts: who gets one of them goes away with them.
			var type: SwarmType = swarm.get_enemy_type(slot)
			if type and type.mass <= run.tuning.big_mass:
				swarm.set_enemy_lifetime(slot, 0.001)
			continue
		if off < station.fisher_sees and one.doing != Doing.BACK:
			if one.doing == Doing.OUT:
				claimed[one.fish] = false
			one.doing = Doing.BACK
		if off < station.fisher_sees:
			one.runs = true
		swarm.set_enemy_goal(slot, one.at)
		still[slot] = swarm.get_enemy_serial(slot)
	if state == At.OUT:
		_send_out()
	for slot in _after:
		if not still.has(slot) and swarm.get_enemy_serial(slot) == _after[slot]:
			swarm.clear_enemy_goal(slot)
	_after = still


## Where somebody runs from one of them, nearest to here, or null (the bot asks).
func in_need(from: Vector3) -> Variant:
	var best: Variant = null
	for one in folk:
		if one.runs and one.doing == Doing.BACK and (best == null or one.at.distance_to(from) < (best as Vector3).distance_to(from)):
			best = one.at
	return best


func _lose(one: Fisher) -> void:
	one.doing = Doing.GONE
	one.has_some = false
	run.fx.puff(one.at + Vector3.UP, 10, KitLook.PALETTE.color(&"cloth"), 4.0)
	run.pop(KitText.FERRY_LOST % 1, one.at + Vector3.UP * 2.4)
	lost_one.emit(one.at)
	_count(1)


func takes_hit(amount: float) -> bool:
	_owed += amount * station.people_a_point
	var many: int = floori(_owed)
	_owed -= many
	for i in many:
		# Whoever is at home.
		for one in folk:
			if one.doing == Doing.HOME:
				one.doing = Doing.GONE
				break
	if many > 0:
		run.pop(KitText.FERRY_LOST % many, run.well_at() + Vector3.UP * 3.0)
		_count(many)
	return true


func _count(many: int) -> void:
	gone += many
	_alarm = 1.5
	var there: int = maxi(0, station.people - gone)
	run.well_health = run.tuning.well_health * there / maxf(station.people, 1.0)
	if there <= 0:
		run._end(Cycle.Outcome.CLOSED)


# --- when they come ----------------------------------------------------------------------

## In time for the water to take them along.
func wave_wait(usual: float) -> float:
	if state == At.IN and left > station.lake_wave_before + 6.0:
		return minf(usual, left - station.lake_wave_before)
	return usual


## While it is out some come from the sides, where the fish is.
func _raid() -> void:
	for place in station.wave_places:
		var at: Vector3 = KitMapLayout.on_ground(place)
		run._ring(run.walker, station.raid + station.raid_more * (times - 1), at, 3.0)
		run._ring(run.runner, 1 + times / 2, at, 1.5)
		run.sounds.play(&"wave", at)
	raided.emit()


# --- the Thunderclast --------------------------------------------------------------------

## In the mud it goes nowhere.
func breaker_goes(from: Vector3) -> Variant:
	return null if is_wet() else from


# --- what the screens say -------------------------------------------------------------------

func number() -> float:
	return baskets


func stood() -> float:
	return 1.0 - float(gone) / station.people


func title() -> String:
	return KitText.counted(KitText.LAKE_TITLE % baskets)


func aim_text() -> String:
	if run.breaker.is_shut or run.breaker.is_down:
		return ""
	return KitText.LAKE_AIM_WET if is_wet() else KitText.LAKE_AIM_OUT


func shown() -> Dictionary:
	var long: float = [station.lake_first if times == 0 else station.lake_every, station.lake_goes, station.lake_out, station.lake_comes][state]
	var line: String = [KitText.LAKE_IN, KitText.LAKE_GOES, KitText.LAKE_OUT, KitText.LAKE_COMES][state]
	return {"icon": &"lake", "text": "%s   %s" % [line % ceili(left) if line.contains("%d") else line, KitText.counted(KitText.LAKE_COUNT % baskets)],
			"share": clampf(left / long, 0.0, 1.0), "hot": state == At.GOES or _alarm > 0.0}


func facts() -> Array[Array]:
	return [[&"fish", KitText.counted(KitText.END_LAKE % [baskets, gone])], [&"lake", KitText.END_HOLES % drawn]]


func draw_on(map: Control, at: Callable) -> void:
	var ring: Color = KitLook.PALETTE.color(&"day_low")
	for hole in open_holes():
		var middle: Vector2 = at.call(hole)
		map.draw_circle(middle, 4.0, KitLook.PALETTE.color(&"storm"))
		map.draw_arc(middle, 4.5, 0.0, TAU, 16, ring, 1.5)
		if state == At.GOES:
			map.draw_arc(middle, middle.distance_to(at.call(hole + Vector3.RIGHT * station.hole_reach)), 0.0, TAU, 32, Color(ring, 0.5), 1.0)
	for i in fish.size():
		if not claimed[i]:
			map.draw_rect(Rect2((at.call(fish[i]) as Vector2) - Vector2.ONE, Vector2.ONE * 2.0), ring)
	for one in folk:
		if one.doing != Doing.HOME and one.doing != Doing.GONE:
			map.draw_rect(Rect2((at.call(one.at) as Vector2) - Vector2.ONE * 1.5, Vector2.ONE * 3.0), KitLook.PALETTE.color(&"honor"))


# --- how it looks -----------------------------------------------------------------------------

func _build() -> void:
	_look = ShaderMaterial.new()
	_look.shader = preload("res://shaders/kit_lake.gdshader")
	_look.set_shader_parameter("color", KitLook.PALETTE.color(&"water"))
	_look.set_shader_parameter("light", KitLook.PALETTE.color(&"day_low"))
	_look.set_shader_parameter("dark", KitLook.PALETTE.color(&"storm"))
	_look.set_shader_parameter("shore", SHORE)
	_look.render_priority = 1
	_water = KitLook.part(PlaneMesh.new(), _look, Vector3(0.0, DEEP, -56.0))
	(_water.mesh as PlaneMesh).size = Vector2(420.0, 420.0)
	add_child(_water)
	var model: Node3D = HUTS.instantiate()
	for place: Array in STANDS:
		var one: Node3D = _copy(model, place[0])
		one.position = place[1]
		one.rotation.y = place[2]
	for place: Array in PUNTS:
		var punt: Node3D = _copy(model, &"Punt")
		punt.position = place[0]
		punt.rotation.y = place[1]
		_punts.append(punt)
	_lies = _many((model.find_child("Fish") as MeshInstance3D), station.fish * FISH_A_PLACE)
	_carried = _many((model.find_child("Basket") as MeshInstance3D), station.people)
	model.queue_free()
	people = KitPeople.crowd(run.figures, station.people, KitPeople.AT_THE_LAKE)
	add_child(people)
	for i in station.people:
		var one := Fisher.new()
		var side: float = 1.0 if i % 2 == 0 else -1.0
		one.home = Vector3(side * (1.2 + _rng.randf() * 10.0), 0.0, -2.4 + _rng.randf() * 5.0)
		one.at = one.home
		one.turned = _rng.randf() * TAU
		folk.append(one)


func _looks_of(part: MeshInstance3D, node: GeometryInstance3D) -> void:
	for i in part.mesh.get_surface_count():
		var own := part.mesh.surface_get_material(i) as BaseMaterial3D
		var look: ShaderMaterial = KitLook.stone(own.albedo_color, own.albedo_color.lightened(0.12))
		look.set_shader_parameter("shaded", false)
		if node is MeshInstance3D:
			(node as MeshInstance3D).set_surface_override_material(i, look)
		else:
			node.material_override = look


func _copy(model: Node3D, part: StringName) -> Node3D:
	var from := model.find_child(part) as MeshInstance3D
	var node := MeshInstance3D.new()
	node.mesh = from.mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_looks_of(from, node)
	add_child(node)
	return node


func _many(from: MeshInstance3D, most: int) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = from.mesh
	many.instance_count = most
	many.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	_looks_of(from, node)
	add_child(node)
	return node


func _process(_delta: float) -> void:
	var now: float = Time.get_ticks_msec() * 0.001
	var high: float = level()
	_water.position.y = lerpf(0.06, DEEP, high)
	_look.set_shader_parameter("level", high)
	_look.set_shader_parameter("pulls", 1.0 if state == At.GOES else 0.5 if state == At.COMES else 0.0)
	var holes: Array[Vector3] = open_holes()
	var at_holes: PackedVector4Array = []
	for i in 4:
		at_holes.append(Vector4(holes[i].x, holes[i].z, HOLE_WIDE, 1.0) if i < holes.size() else Vector4.ZERO)
	_look.set_shader_parameter("holes", at_holes)
	var rings: PackedVector4Array = []
	for i in 4:
		var ring: Ring = _rings[-1 - i] if i < _rings.size() else null
		rings.append(Vector4(ring.at.x, ring.at.z, ring.out, 1.0 - ring.out / station.wave_reach) if ring else Vector4.ZERO)
	_look.set_shader_parameter("rings", rings)
	for i in _punts.size():
		# They swim, or lie on one side.
		var floats: float = smoothstep(0.25, 0.7, high)
		_punts[i].position.y = lerpf(0.02, DEEP - 0.12 + sin(now * 1.3 + i) * 0.04, floats)
		_punts[i].rotation.z = lerpf(0.2 if i % 2 == 0 else -0.2, sin(now * 1.1 + i * 2.0) * 0.03, floats)
	_show_folk()
	_show_fish(now)


func _show_folk() -> void:
	var baskets_on: MultiMesh = _carried.multimesh
	var carried: int = 0
	for i in folk.size():
		var one: Fisher = folk[i]
		if one.doing == Doing.GONE:
			people.leaves(i)
			continue
		# A fisher has a model with the basket on the head, everybody else gets one put there.
		var fishes: bool = people.sort_of(i) == &"fisher"
		var does: KitPeople.Doing = KitPeople.Doing.BY_ITSELF
		if one.doing == Doing.WORKS:
			does = KitPeople.Doing.PICKS
		elif one.runs:
			does = KitPeople.Doing.RUNS
		elif one.doing == Doing.HOME and _alarm > 0.0 and i % 4 != 0:
			does = KitPeople.Doing.DUCKS
		people.stands(i, one.at, one.turned, does, &"basket" if one.has_some and fishes else &"")
		if one.has_some and not fishes:
			baskets_on.set_instance_transform(carried, Transform3D(Basis(Vector3.UP, one.turned), one.at + Vector3.UP * (people.height_of(i) - 0.04)))
			carried += 1
	baskets_on.visible_instance_count = carried


func _show_fish(now: float) -> void:
	var many: MultiMesh = _lies.multimesh
	var n: int = 0
	for i in fish.size():
		if claimed[i] and not folk.any(func(one: Fisher) -> bool: return one.fish == i and (one.doing == Doing.OUT or one.doing == Doing.WORKS)):
			continue
		for k in FISH_A_PLACE:
			var id: float = i * 3.7 + k * 2.1
			# Each jumps now and then, and comes down on its other side.
			var beat: float = fposmod(now * 0.9 + id, 2.4)
			var up: float = maxf(0.0, sin(minf(beat * 5.0, PI))) * 0.28
			var at: Vector3 = fish[i] + Vector3(cos(id), 0.0, sin(id)) * (0.35 + 0.3 * k)
			many.set_instance_transform(n, Transform3D(Basis(Vector3.UP, id + floorf((now * 0.9 + id) / 2.4) * 2.0) * Basis(Vector3.FORWARD, up * 3.0), at + Vector3.UP * (0.08 + up)))
			n += 1
	many.visible_instance_count = n
