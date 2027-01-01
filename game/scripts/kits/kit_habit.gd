class_name KitHabit
extends RefCounted
## What a Thunderclast does that doesn't throw stones (P2-85, P2-86): it waits,
## says on the ground where it will be, does it, and is stuck for a while. How is
## each kind's own: KitCharge runs down a lane, KitGrip comes up round somebody.
## KitRun has one of these when its breaker is one of those (KitRun.habit), and
## none for the first one, whose stones are the run's.

## It says on the ground what it is about to do, and whether it is about him.
signal marked(for_him: bool)
## It has done it, and what came of it.
signal stopped(by: StringName, at: Vector3)
## It got him.
signal got_him

## SINKS is only for one that goes into the ground.
enum { WAITS, MARKS, RUNS, STUCK, SINKS }

## What came of it: nothing, or what it met.
const NOTHING := &"nothing"
const WALL := &"wall"
const PILLAR := &"pillar"
const HIM := &"him"

var step: int = WAITS
## Seconds left of what it does now.
var left: float = 0.0
## How often it has done it, what came of it, and how often it got him.
var runs: int = 0
## How often he has been told what its marks mean.
var told: int = 0
var ends: Dictionary[StringName, int] = {}
var over_him: int = 0

var _run: KitRun
## Whom it is after, or null for a piece of its road.
var _after: Node3D
var _home: Vector3 = Vector3.ZERO


## What this kind does, or null for the one that throws.
static func of(kind: StringName, run: KitRun) -> KitHabit:
	match kind:
		KitClast.RAM:
			return KitCharge.new(run)
		KitClast.HAND:
			return KitGrip.new(run)
	return null


func _init(of_it: KitRun) -> void:
	_run = of_it
	_home = KitMapLayout.on_ground(of_it.layout.breaker)
	reset()


func reset() -> void:
	step = WAITS
	runs = 0
	told = 0
	ends.clear()
	over_him = 0
	_run.breaker.global_position = _home


## Its name in the log of a run.
func called() -> String:
	return ""


## Which of Toa'uma's calls are about this one ("bark.<this>_rises", ...).
func talks_as() -> StringName:
	return &""


## Whether it goes where the run sends it (KitRun._walk_breaker), and how fast
## then, as a share of how fast the first one walks.
func is_free() -> bool:
	return step == WAITS


func walks() -> float:
	return 1.0


## What it has marked stays where it is now.
func is_set() -> bool:
	return false


func tick(_delta: float) -> void:
	pass


## Where to stand so as not to be in what is marked, or null for somebody who isn't in it.
func clear_of(_at: Vector3, _more: float) -> Variant:
	return null


## Where the Earthshaper puts a wall by himself for somebody who stands here, so
## far off, and which way it is across: {at, way}.
func wall_for(at: Vector3, _off: float) -> Dictionary:
	return {"at": at, "way": Vector3.BACK}


## What he is told, by when: &"marks" (the first, the second time), &"stuck", &"rose".
func words(when: StringName) -> String:
	return KitText.HABITS[talks_as()].get(when, "")


func _next(to: int, seconds: float) -> void:
	step = to
	left = seconds


## Whom it goes for next, or null: he more often than any other.
func _pick_one(sees: float, for_him: float) -> Node3D:
	var list: Array[Node3D] = _run._targets(_run.breaker.global_position, sees + _run.breaker.radius)
	if list.is_empty():
		return null
	return _run.taln() if _run.taln() in list and _run.rng.randf() < for_him else list[_run.rng.randi() % list.size()]


func _count(by: StringName) -> void:
	ends[by] = ends.get(by, 0) + 1
