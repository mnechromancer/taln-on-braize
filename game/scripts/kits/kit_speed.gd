class_name KitSpeed
extends Node
## Watches how fast the picture comes while he plays (P2-89, spec v2.03). Where
## it is too slow for a while the game makes the pixels bigger, then bigger
## again, then it takes the glow, one at a time, and looks whether that helped.
## If it didn't, the picture isn't what is slow: it goes back and he hears
## nothing of it. Only while he has left it to the game (PlaySettings.pixels),
## and only for as long as the game is open.

## It went one step: fewer lines, or without the glow.
signal stepped
## That helped, so he should know why it looks different.
signal helped

## A picture that takes longer than this is slow (seconds: 42 a second).
const SLOW := 0.0238
## Seconds of pictures in one look, and so many slow looks in a row before it does anything.
const LOOK := 3.0
const LOOKS := 2
## Nothing counts this soon after a run begins: everything is drawn for the first time.
const SETTLES := 8.0
## One that takes this long is a hitch or a window he moved, and says nothing.
const HITCH := 0.2
## A step helped if a picture takes less than this share of what it took.
const HELPED := 0.93

var run: KitRun

var _since: int = 0
var _begun: float = 0.0
var _looked: float = 0.0
var _slow_looks: int = 0
## What a picture took before the last step, 0 for none it waits to hear of.
var _before: float = 0.0
var _took: Array[float] = []
## A step didn't help: it leaves the picture alone. As long as the game is open.
static var _gives_up: bool = false


func _init(of_it: KitRun = null) -> void:
	run = of_it


## As if the game had just been opened.
static func forget() -> void:
	PlaySettings.slower = 0
	_gives_up = false


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var took: float = (now - _since) / 1000000.0
	_since = now
	if _counts():
		see(took)


## Whether he is playing and looking.
func _counts() -> bool:
	return run.hands.by_player and run.hand != null and not run.over and DisplayServer.get_name() != "headless" and get_window().has_focus()


## A picture took so many seconds.
func see(took: float) -> void:
	if PlaySettings.pixels > 0 or _gives_up or took > HITCH:
		return
	_begun += took
	if _begun < SETTLES:
		return
	_took.append(took)
	_looked += took
	if _looked < LOOK:
		return
	_took.sort()
	var usual: float = _took[_took.size() / 2]
	_took.clear()
	_looked = 0.0
	if _before > 0.0:
		var did: bool = usual < _before * HELPED
		_before = 0.0
		if not did:
			PlaySettings.slower -= 1
			_gives_up = true
			stepped.emit()
			return
		helped.emit()
	_slow_looks = _slow_looks + 1 if usual > SLOW else 0
	if _slow_looks >= LOOKS and PlaySettings.slower < PlaySettings.PIXELS.size():
		_slow_looks = 0
		_before = usual
		PlaySettings.slower += 1
		stepped.emit()
