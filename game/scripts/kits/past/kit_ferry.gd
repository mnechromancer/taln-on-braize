class_name KitFerry
extends KitPast
## The Ferry (P2-57): people wait at a landing behind him and get away by boat,
## so many at a time. He goes down once here, and that is the end of the run.
## What counts is how many got over.

signal left_with(people: int)
signal lost_some(people: int)
signal all_gone

## Where the boat lies, where it goes, and how far the water reaches.
const DOCK := Vector3(0.0, 0.0, 13.0)
const FAR := Vector3(6.0, 0.0, 84.0)
const SHORE := 6.4

var waiting: int = 0
var over_there: int = 0
var lost: int = 0
var boats: int = 0
## Seconds until it leaves, or until it is back.
var left: float = 0.0
var is_here: bool = true
## They are all away or gone, and he is still there.
var alone: bool = false

var _aboard: int = 0
## How many went with it the last time.
var _sailed: int = 0
var _boat: Node3D
var people: KitPeople
var riders: KitPeople
## Who is on the way to the boat, and where: by number.
var _goes: Dictionary[int, Vector3] = {}
var _spots: PackedVector3Array = []
var _alarm: float = 0.0
var _alone_for: float = 0.0


func _init(of: KitRun, there: KitStation) -> void:
	super(of, there)
	name = "KitFerry"


func _ready() -> void:
	waiting = station.people
	left = station.boat_waits
	_build()


func tick(delta: float) -> void:
	_alarm = maxf(0.0, _alarm - delta)
	if alone:
		# Nobody can stand there for ever.
		_alone_for += delta
		run.taln().health.set_damage_mult(&"alone", 1.0 + _alone_for * station.alone_hurt)
		return
	left -= delta
	if is_here:
		# They get on one after the other.
		var on: int = mini(station.boat_takes, floori((1.0 - left / station.boat_waits) * (station.boat_takes + 1)))
		while _aboard < on and waiting > 0:
			_aboard += 1
			waiting -= 1
			_goes[waiting] = _spots[waiting]
		if left <= 0.0:
			_leave()
	elif left <= 0.0:
		is_here = true
		left = station.boat_waits


func _leave() -> void:
	is_here = false
	left = station.boat_away
	boats += 1
	over_there += _aboard
	left_with.emit(_aboard)
	if _aboard >= station.boat_takes:
		happened.emit(&"past.boat")
	run.sounds.play(&"call", DOCK, 1.0, 0.75)
	_sailed = _aboard
	_aboard = 0
	_goes.clear()
	_check_last()


func _check_last() -> void:
	if waiting > 0 or _aboard > 0 or alone:
		return
	alone = true
	run.say(KitText.FERRY_LAST)
	all_gone.emit()
	# Nothing keeps it down any more.
	if not run.breaker_walks and not run.breaker.is_down:
		run.breaker.open_up()
		run._rise()


## Whoever gets to the landing takes some of those who wait there.
func takes_hit(amount: float) -> bool:
	var gone: int = mini(waiting, maxi(1, roundi(amount * station.people_a_point)))
	waiting -= gone
	lost += gone
	_alarm = 1.5
	if gone > 0:
		lost_some.emit(gone)
		run.pop(KitText.FERRY_LOST % gone, run.well_at() + Vector3.UP * 2.0)
	run.well_health = run.tuning.well_health * waiting / maxf(station.people, 1.0)
	_check_last()
	return true


func wave_wait(usual: float) -> float:
	if alone:
		return station.wave_alone
	return maxf(usual * pow(1.0 - station.wave_sooner, boats), station.wave_least)


func ends_when_down() -> bool:
	return true


func can_be_saved() -> bool:
	return not alone


func number() -> float:
	return over_there


func stood() -> float:
	return float(over_there) / station.people


func title() -> String:
	return KitText.FERRY_TITLE % over_there


func aim_text() -> String:
	return KitText.FERRY_ALONE if alone else KitText.FERRY_AIM


func aim_icon() -> StringName:
	return &"" if alone else &"ferry"


func shown() -> Dictionary:
	if alone:
		return {"icon": &"ferry", "text": KitText.FERRY_DONE % over_there, "share": -1.0, "hot": false}
	var text: String = (KitText.FERRY_LEAVES if is_here else KitText.FERRY_BACK) % ceili(left)
	return {"icon": &"ferry", "text": "%s   %s" % [text, KitText.FERRY_COUNT % [waiting, over_there]],
			"share": 1.0 - left / (station.boat_waits if is_here else station.boat_away), "hot": _alarm > 0.0}


func facts() -> Array[Array]:
	return [[&"ferry", KitText.counted(KitText.END_FERRY % [over_there, lost + waiting])]]


# --- how it looks ------------------------------------------------------------------

func _build() -> void:
	var water := KitLook.part(PlaneMesh.new(), ShaderMaterial.new(), Vector3(0.0, 0.05, SHORE + 100.0))
	(water.mesh as PlaneMesh).size = Vector2(420.0, 200.0)
	var look: ShaderMaterial = water.material_override
	look.shader = preload("res://shaders/kit_water.gdshader")
	look.set_shader_parameter("color", KitLook.PALETTE.color(&"water"))
	look.set_shader_parameter("light", KitLook.PALETTE.color(&"day_low"))
	look.set_shader_parameter("shore", SHORE)
	add_child(water)
	var wood: ShaderMaterial = KitLook.stone(KitLook.PALETTE.color(&"crem"), KitLook.PALETTE.color(&"rock_light"), 0.7)
	for i in 6:
		add_child(KitLook.part(KitLook.box(Vector3(3.0, 0.22, 0.85)), wood, Vector3(0.0, 0.45, SHORE - 1.4 + i * 1.0)))
		if i % 2 == 0:
			for side: float in [-1.4, 1.4]:
				add_child(KitLook.part(KitLook.box(Vector3(0.25, 1.7, 0.25)), wood, Vector3(side, 0.5, SHORE - 1.4 + i * 1.0)))
	_boat = Node3D.new()
	add_child(_boat)
	_boat.position = DOCK
	_boat.add_child(KitLook.part(KitLook.box(Vector3(3.4, 0.8, 7.4)), wood, Vector3.UP * 0.35))
	for side: float in [-1.0, 1.0]:
		_boat.add_child(KitLook.part(KitLook.box(Vector3(0.3, 0.7, 7.4)), wood, Vector3(side * 1.65, 0.9, 0.0)))
		_boat.add_child(KitLook.part(KitLook.box(Vector3(2.4, 1.1, 0.6)), wood, Vector3(0.0, 0.8, side * 3.9)))
	_boat.add_child(KitLook.part(KitLook.box(Vector3(0.26, 6.4, 0.26)), wood, Vector3.UP * 3.6))
	var cloth: ShaderMaterial = KitLook.stone(KitLook.PALETTE.color(&"cloth"), KitLook.PALETTE.color(&"day_low"), 0.4)
	_boat.add_child(KitLook.part(KitLook.box(Vector3(4.6, 3.2, 0.14)), cloth, Vector3(0.0, 4.7, 0.25)))
	people = KitPeople.crowd(run.figures, station.people)
	add_child(people)
	riders = KitPeople.crowd(run.figures, station.boat_takes)
	_boat.add_child(riders)
	var rng := RandomNumberGenerator.new()
	rng.seed = 10
	for i in station.people:
		var side: float = 1.0 if i % 2 == 0 else -1.0
		_spots.append(Vector3(side * (2.6 + rng.randf() * 11.0), 0.0, 1.2 + rng.randf() * (SHORE - 2.0)))


func _show_people(delta: float) -> void:
	people.only(waiting)
	for i in waiting:
		# They look at the water more than at each other.
		people.stands(i, _spots[i], PI + sin(i * 2.4) * 1.1, KitPeople.Doing.DUCKS if _alarm > 0.0 and i % 4 != 0 else KitPeople.Doing.BY_ITSELF)
	for i: int in _goes.keys():
		var to := Vector3(0.0, 0.0, SHORE - 2.0) if absf(_goes[i].x) > 1.0 and _goes[i].z < SHORE - 2.0 else Vector3(0.0, 0.55, DOCK.z - 3.5)
		var at: Vector3 = _goes[i].move_toward(to, station.boarding_pace * delta)
		at.y = 0.55 if at.z > SHORE - 1.8 else 0.0
		_goes[i] = at
		if at.z >= DOCK.z - 3.6:
			_goes.erase(i)
		else:
			people.stands(i, at, atan2(at.x - to.x, at.z - to.z))
	# Whoever isn't there yet is still walking. It comes back empty.
	var on: int = _aboard - _goes.size() if is_here else (_sailed if left > station.boat_away * 0.5 and not alone else 0)
	riders.only(on)
	for i in on:
		riders.stands(i, Vector3((i % 3 - 1) * 0.95, 0.75, (i / 3) * 1.25 - 2.4), i * 2.4, KitPeople.Doing.SITS if i % 3 != 1 else KitPeople.Doing.BY_ITSELF)


func _process(delta: float) -> void:
	_show_people(delta)
	# Out over the first half of the time it is away, back over the second.
	var share: float = 0.0
	if not is_here or alone:
		var gone: float = 1.0 - clampf(left / station.boat_away, 0.0, 1.0)
		share = 1.0 if alone else smoothstep(0.0, 0.5, gone) - smoothstep(0.5, 1.0, gone)
	_boat.position = DOCK.lerp(FAR, share) + Vector3.UP * (sin(Time.get_ticks_msec() * 0.0016) * 0.07)
	_boat.rotation.y = sin(share * PI) * 0.25
