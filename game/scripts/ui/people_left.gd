class_name PeopleLeft
extends Control
## How many people there were and how many there are, as a row of them (P2-174, spec v2.85).
## Those who are gone go dark one after the other from the right, those who came since
## step in. The number over it goes along (counted).

signal counted(people: int)

const MANY := 45
## A figure's square, and from one to the next.
const SQUARE := 2.0
const APART := 14.0
const HIGH := 18.0
## Seconds before the first one goes, and for all of them.
const WAITS := 0.35
const TAKES := 1.4
## Seconds from one tick to the next at least.
const TICKS := 0.07
const WEARS: Array[StringName] = [&"cloth", &"bone", &"day_high", &"cloth", &"rock_light", &"day_high", &"bone"]
const DARK := Color(0.16, 0.16, 0.18)

var before: int
var now: int
var _clock: float = 0.0
var _shown: int = -1
var _since_tick: float = 0.0


## at_once: he has seen it already.
func _init(were: int, are: int, at_once: bool = false) -> void:
	before = were
	now = are
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(APART * MANY, HIGH)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if at_once or before == now:
		_clock = WAITS + TAKES


func share() -> float:
	return smoothstep(0.0, 1.0, (_clock - WAITS) / TAKES)


## How many of the row stand for so many people.
func row_of(people: float) -> int:
	return roundi(MANY * people / maxf(maxi(before, now), 1.0))


func _process(delta: float) -> void:
	var dt: float = KitClock.real_delta(delta)
	_since_tick += dt
	_clock = minf(_clock + dt, WAITS + TAKES)
	var people: float = lerpf(before, now, share())
	var row: int = row_of(people)
	if row != _shown:
		if _shown >= 0 and _since_tick >= TICKS:
			_since_tick = 0.0
			UiSounds.play(&"ui_move", self)
		_shown = row
		queue_redraw()
	counted.emit(roundi(people))
	if _clock >= WAITS + TAKES:
		set_process(false)


func _draw() -> void:
	var had: int = row_of(before)
	var from: float = floorf((size.x - APART * MANY) * 0.5)
	for i in MANY:
		if i >= maxi(had, _shown):
			break
		_somebody(Vector2(from + i * APART + 3.0, 0.0), i, i < _shown)


func _somebody(at: Vector2, i: int, is_there: bool) -> void:
	# Every seventh is a child.
	var small: float = 2.0 if i % 7 == 3 else 0.0
	var wears: Color = KitLook.PALETTE.color(WEARS[i * 5 % WEARS.size()]) if is_there else DARK
	var skin: Color = KitLook.PALETTE.color(&"skin").lightened(0.15) if is_there else DARK
	var part := func(x: float, y: float, wide: float, high: float, color: Color) -> void:
		draw_rect(Rect2(at + Vector2(x, y) * SQUARE, Vector2(wide, high) * SQUARE), color)
	part.call(1.0, small, 2.0, 2.0, skin)
	part.call(0.0, 2.0 + small, 4.0, 4.0 - small * 0.5, wears)
	part.call(0.0, 6.0 + small * 0.5, 1.0, 2.0 - small * 0.5, wears.darkened(0.35))
	part.call(3.0, 6.0 + small * 0.5, 1.0, 2.0 - small * 0.5, wears.darkened(0.35))
