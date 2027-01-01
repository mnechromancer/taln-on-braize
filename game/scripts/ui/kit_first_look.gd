class_name KitFirstLook
extends KitLandView
## The first time he is on a map of Braize he is shown it (P2-96): what stands
## behind it from close by, the place's name in the dark under it, then the camera comes down
## to him. Any button ends it. No wave comes and nobody talks until it is over,
## and he is shown each map once (MetaState.looked_at).

const NAME_BIG := 3
## From the right edge to where it says that he needn't wait.
const BESIDE := 40.0

## He can do things again; the camera is still on its way down.
var is_over: bool = false

## In the dark under the picture: that he needn't wait.
var _begins: Label


func _ready() -> void:
	name = "FirstLook"
	_build(KitText.station(_run.story.station.id).name if _run.story.is_on() else KitText.MAPS[_run.layout.id][0], NAME_BIG)
	_begins = MenuLook.label(KitText.ANY_BUTTON, 15, MenuLook.DIM)
	_begins.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_begins.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_begins.offset_left = -BESIDE
	_begins.offset_right = -BESIDE
	_begins.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_begins)
	_run.sounds.tell(&"first_look")
	_show(0.0)


func _input(event: InputEvent) -> void:
	if not is_over and is_press(event):
		end()
		get_viewport().set_input_as_handled()


## On to the run, at once.
func end() -> void:
	is_over = true
	_clock = 0.0


## Whether it is still dark above and below: nothing of his is shown into that.
func covers() -> bool:
	return not is_over or _bars[0].offset_bottom > 0.5


func _process(delta: float) -> void:
	_clock += KitClock.real_delta(delta)
	if not is_over:
		if _clock >= _seconds():
			end()
		_show(minf(_clock / _seconds(), 1.0) if not is_over else 1.0)
		return
	var down: float = _clock / KitLandmark.TUNING.down_seconds
	_run.camera().lifted_share = maxf(0.0, 1.0 - down)
	var dark: float = clampf(1.0 - down * 2.0, 0.0, 1.0)
	_dim(dark, dark)
	_begins.modulate.a = dark
	if down >= 1.0:
		_run.first_look = null
		queue_free()


func _seconds() -> float:
	return KitLandmark.TUNING.round_seconds if _land.is_round() else KitLandmark.TUNING.look_seconds


## All the way round, and then up the map.
func _turned(share: float) -> float:
	return KitLandmark.TUNING.round_turns * (1.0 - smoothstep(0.0, 0.92, share))


func _show(share: float) -> void:
	_place(share, 1.0)
	var dark: float = smoothstep(0.0, 0.12, share)
	_dim(dark, dark)
	_begins.offset_top = -roundf(get_viewport().get_visible_rect().size.y * BAR * 0.5)
	_begins.offset_bottom = _begins.offset_top
	_begins.modulate.a = dark
