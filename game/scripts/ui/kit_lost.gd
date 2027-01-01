class_name KitLost
extends ColorRect
## What was just taken off a bar on the four-kit run's HUD (P2-108, for the Well
## P2-111): it stays there for a moment in another color, so he sees how much it was.

## How long it stays, and how fast it goes then (shares of the bar a second).
const STAYS := 0.45
const GOES := 0.9

var _bar: Dictionary
## Where the bar was; below 0, it hasn't been seen yet.
var _was: float = -1.0
var _left: float = 0.0


func _init(bar: Dictionary, look: Color) -> void:
	_bar = bar
	color = look
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	(bar.back as Control).add_child(self)


## Something was taken off it just now.
func strike() -> void:
	_left = STAYS


## How new it is, 1 to 0.
func fresh() -> float:
	return clampf(_left / STAYS, 0.0, 1.0)


func follow(share: float, dt: float) -> void:
	share = clampf(share, 0.0, 1.0)
	_left -= dt
	if _was < 0.0:
		_was = share
	if _left <= 0.0:
		_was = move_toward(_was, share, dt * GOES)
	_was = maxf(_was, share)
	visible = _was > share + 0.001
	position = Vector2(2.0 + _bar.wide * share, 2.0)
	size = Vector2(_bar.wide * (_was - share), (_bar.fill as ColorRect).size.y)
