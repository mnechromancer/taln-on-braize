class_name UiSounds
extends Node
## What the menus sound like (P2-84, spec v1.98): a row under the mouse or the
## stick, a press, the way back, a card to read. MenuLook's rows say so by
## themselves. It lives beside the scenes, not in one, so a press is heard to its
## end while the next one loads.

const TUNING: KitSoundTuning = preload("res://data/tuning/kits/kit_sound_tuning.tres")
const NAME := &"UiSounds"
const BUS := &"Menu"
const PLAYERS := 4
## Right after a page has come up the row it begins on isn't somewhere he went.
const HUSH := 90

## How often each was played (checks).
static var heard: Dictionary[StringName, int] = {}
static var _hushed_at: int = -1000
static var _pressed_at: int = -1000

var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


static func play(cue: StringName, from: Node) -> void:
	var now: int = Time.get_ticks_msec()
	if cue == &"ui_move" and now - _hushed_at < HUSH:
		return
	if cue != &"ui_move":
		_hushed_at = now
	if not from.is_inside_tree():
		return
	heard[cue] = heard.get(cue, 0) + 1
	var root: Window = from.get_tree().root
	var here := root.get_node_or_null(NodePath(NAME)) as UiSounds
	if here == null:
		here = UiSounds.new()
		here.name = NAME
		here.process_mode = Node.PROCESS_MODE_ALWAYS
		root.add_child.call_deferred(here)
		here._start.call_deferred(cue)
		return
	here._start(cue)


## Pressed, by the mouse or by its number.
static func press(row: Button) -> void:
	if Time.get_ticks_msec() - _pressed_at < HUSH:
		return
	_pressed_at = Time.get_ticks_msec()
	play(&"ui_back" if row.get_meta(&"is_back", false) else &"ui_press", row)


## A page has come up.
static func hush() -> void:
	_hushed_at = Time.get_ticks_msec()


## A row of a menu says when he goes to it and when he presses it. back: it leads back.
static func listen(row: Button, back: bool) -> void:
	row.set_meta(&"is_back", back)
	row.pressed.connect(UiSounds.press.bind(row))
	row.focus_entered.connect(UiSounds.play.bind(&"ui_move", row))
	row.mouse_entered.connect(UiSounds.play.bind(&"ui_move", row))


func _init() -> void:
	for i in PLAYERS:
		var player := AudioStreamPlayer.new()
		player.bus = BUS
		add_child(player)
		_players.append(player)


func _exit_tree() -> void:
	for player in _players:
		player.stop()
		player.stream = null
	KitSounds.forget()


func _start(cue: StringName) -> void:
	var files: Array = KitSounds.files_of(cue)
	if files.is_empty():
		return
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = files[0]
	player.volume_db = linear_to_db(TUNING.gain(cue))
	player.play()
