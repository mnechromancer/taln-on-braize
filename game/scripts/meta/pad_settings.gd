class_name PadSettings
extends RefCounted
## What the player sets for his controller (P2-53, spec v1.68), kept in a file
## of its own beside the meta state. The pause menu's Controller page turns
## these; KitPad goes by them. Checks redirect it first.

enum Gyro { OFF, AIMING, ALWAYS }

const PATH := "user://controller.json"
const SPEEDS: Array[float] = [0.4, 0.6, 0.8, 1.0, 1.25, 1.5, 2.0]
## How far the view turns for a turn of the hands.
const GYRO_SPEEDS: Array[float] = [1.0, 1.5, 2.0, 2.5, 3.0, 4.0, 5.0, 6.0]

static var gyro: Gyro = Gyro.AIMING
static var gyro_speed: float = 2.5
static var stick_speed: float = 1.0
## Stick up looks down.
static var turned_round: bool = false
static var shakes: bool = true
## Its light has the color of the kit in his hand, where it has one.
static var light: bool = true

static var _path: String = PATH
static var _is_read: bool = false


## Reads and writes here from now on (checks and bots).
static func redirect(path: String) -> void:
	_path = path
	_is_read = false
	read()


static func read() -> void:
	if _is_read:
		return
	_is_read = true
	gyro = Gyro.AIMING
	gyro_speed = 2.5
	stick_speed = 1.0
	turned_round = false
	shakes = true
	light = true
	if not FileAccess.file_exists(_path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(_path)) != OK or not json.data is Dictionary:
		return
	var d: Dictionary = json.data
	gyro = clampi(int(d.get("gyro", gyro)), 0, Gyro.size() - 1) as Gyro
	gyro_speed = clampf(float(d.get("gyro_speed", gyro_speed)), GYRO_SPEEDS[0], GYRO_SPEEDS[-1])
	stick_speed = clampf(float(d.get("stick_speed", stick_speed)), SPEEDS[0], SPEEDS[-1])
	turned_round = bool(d.get("turned_round", turned_round))
	shakes = bool(d.get("shakes", shakes))
	light = bool(d.get("light", light))


static func save() -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		push_error("Can't write %s: %s" % [_path, error_string(FileAccess.get_open_error())])
		return
	file.store_string(JSON.stringify({
		"gyro": gyro, "gyro_speed": gyro_speed, "stick_speed": stick_speed,
		"turned_round": turned_round, "shakes": shakes, "light": light,
	}, "\t"))


## The next of these after the one it is on, and round again.
static func next_of(speeds: Array[float], now: float, by: int) -> float:
	return speeds[posmod(step_of(speeds, now) + by, speeds.size())]


## Which of these it is on, or nearest to.
static func step_of(steps: Array[float], now: float) -> int:
	var at: int = 0
	for i in steps.size():
		if absf(steps[i] - now) < absf(steps[at] - now):
			at = i
	return at
