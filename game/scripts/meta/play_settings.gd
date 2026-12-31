class_name PlaySettings
extends RefCounted
## What the player sets for the game itself (P2-72, spec v1.87): the window, how
## big text and icons are, how much the picture shows, sound, the mouse and the
## view. Kept in a file of its own beside the controller's (PadSettings). The
## Settings page turns these; whoever goes by one reads it here each time.
## Checks and bots redirect it first.

const PATH := "user://settings.json"
const MOUSE_SPEEDS: Array[float] = [0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.15, 1.3, 1.5, 1.75, 2.0, 2.5, 3.0]
## Text and icons against what fits the window's height.
const SIZES: Array[float] = [0.85, 1.0, 1.2, 1.45]
## Degrees up and down more than the camera's tuning has.
const VIEWS: Array[float] = [-15.0, -10.0, -5.0, 0.0, 5.0, 10.0, 15.0, 20.0]
const SHAKES: Array[float] = [0.0, 0.5, 1.0]
## How white somebody gets who is struck.
const FLASHES: Array[float] = [0.0, 0.4, 1.0]
const LOUDEST := 10
const HARD := 3
## The music as the game comes: there is room above it.
const MUSIC := 7
## How many of its lines the picture is drawn with, by how big its pixels are.
const PIXELS: Array[float] = [1.0, 0.66, 0.5]
## The screens are made for this many lines; every one of them still fits a window this big.
const MADE_FOR := 900.0
const LEAST_WINDOW := Vector2(1280.0, 720.0)
const BUS := &"Lane"

## 1 the whole screen, 0 a window, -1 however the game came.
static var full: int = -1
static var size: int = 1
## Everything the picture has, or what a slow computer draws faster.
static var fine: bool = true
## How big the picture's pixels are: 0 the game sees to it, or one more than a place in PIXELS.
static var pixels: int = 0
## Where the game sees to it: so many steps it has gone because the computer was
## too slow (KitSpeed). The last one takes the glow. Not kept.
static var slower: int = 0
static var sound: int = LOUDEST
## How loud the music is under everything else.
static var music: int = MUSIC
## Whether Taln and Toa'uma can be heard, or only read.
static var voices: bool = true
static var mouse_speed: float = 1.0
## Mouse forward looks down.
static var turned_round: bool = false
## The way under the map and the sight: pressed once, and once more to stop. Off: as long
## as he holds the button.
static var stays: bool = false
## More of them come after a run that went well (KitAnswer, P2-159).
static var answers: bool = false
## How hard it is (P2-172): easier, as it was made, harder. By KitRunTuning.hard_*.
static var hard: int = 0
## What it is for somebody who hasn't chosen.
static var hard_first: int = 0
static var view: float = 0.0
static var shake: float = 1.0
static var flashes: float = 1.0
## The keys he has changed: a code for each action (KeySettings).
static var keys: Dictionary[StringName, int] = {}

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
	full = -1
	size = 1
	fine = true
	pixels = 0
	sound = LOUDEST
	music = MUSIC
	voices = true
	mouse_speed = 1.0
	turned_round = false
	stays = false
	answers = false
	hard = hard_first
	view = 0.0
	shake = 1.0
	flashes = 1.0
	keys.clear()
	var d: Dictionary = SaveFile.read(_path)
	full = clampi(int(d.get("full", full)), -1, 1)
	size = clampi(int(d.get("size", size)), 0, SIZES.size() - 1)
	fine = bool(d.get("fine", fine))
	pixels = clampi(int(d.get("pixels", pixels)), 0, PIXELS.size())
	sound = clampi(int(d.get("sound", sound)), 0, LOUDEST)
	music = clampi(int(d.get("music", music)), 0, LOUDEST)
	voices = bool(d.get("voices", voices))
	mouse_speed = clampf(float(d.get("mouse_speed", mouse_speed)), MOUSE_SPEEDS[0], MOUSE_SPEEDS[-1])
	turned_round = bool(d.get("turned_round", turned_round))
	stays = bool(d.get("stays", stays))
	# Until v2.83 it was on by itself and kept under another name, so his file says nothing about what he chose.
	answers = bool(d.get("more_after", answers))
	hard = clampi(int(d.get("hard", hard)), 0, HARD - 1)
	view = clampf(float(d.get("view", view)), VIEWS[0], VIEWS[-1])
	shake = clampf(float(d.get("shake", shake)), 0.0, 1.0)
	flashes = clampf(float(d.get("flashes", flashes)), 0.0, 1.0)
	var his: Variant = d.get("keys", {})
	if his is Dictionary:
		for action: String in his:
			if StringName(action) in KeySettings.ACTIONS and KeySettings.can_have(int(his[action])):
				keys[StringName(action)] = int(his[action])


static func save() -> void:
	SaveFile.write(_path, {
		"full": full, "size": size, "fine": fine, "pixels": pixels, "sound": sound, "music": music, "voices": voices, "mouse_speed": mouse_speed,
		"turned_round": turned_round, "stays": stays, "more_after": answers, "hard": hard, "view": view, "shake": shake, "flashes": flashes, "keys": keys,
	})


# --- where they go ---------------------------------------------------------------

## The window, the size of what stands on it, how loud it is, and his keys.
static func apply(to: Window) -> void:
	KeySettings.put()
	RenderingServer.global_shader_parameter_set(&"kit_flash", flashes)
	if full >= 0 and is_full(to) != (full == 1):
		show_full(to, full == 1)
	var scale: float = scale_in(to.size)
	if not is_equal_approx(to.content_scale_factor, scale):
		to.content_scale_factor = scale
	var bus: int = AudioServer.get_bus_index(BUS)
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(loudness()))


## How big text and icons are drawn in a window of so many pixels: as they are
## up to MADE_FOR lines, from there with the window, and never so big that a
## screen no longer fits.
static func scale_in(window: Vector2i) -> float:
	var fits: float = minf(window.x / LEAST_WINDOW.x, window.y / LEAST_WINDOW.y)
	var wanted: float = maxf(window.y / MADE_FOR, 1.0) * SIZES[size]
	return floorf(clampf(wanted, minf(SIZES[size], 1.0), maxf(fits, 1.0)) * 100.0 + 0.01) / 100.0


## Whether he asked for more than there is room for.
static func is_held_back(window: Vector2i) -> bool:
	return maxf(window.y / MADE_FOR, 1.0) * SIZES[size] > scale_in(window) + 0.02


## 0 to 1. A step sounds about the same at both ends.
static func loudness() -> float:
	return pow(float(sound) / LOUDEST, 1.7)


## Against how loud it is as the game comes.
static func music_loudness() -> float:
	return pow(float(music) / MUSIC, 1.7)


static func is_full(window: Window) -> bool:
	return window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN


static func show_full(window: Window, on: bool) -> void:
	window.mode = Window.MODE_FULLSCREEN if on else Window.MODE_WINDOWED
	if on:
		return
	# A window as big as the screen can't be taken hold of.
	var screen: Vector2i = DisplayServer.screen_get_usable_rect(window.current_screen).size
	if screen.y > 0 and window.size.y > screen.y * 0.9:
		window.size = Vector2i(screen.y * 0.8 * 16.0 / 9.0, screen.y * 0.8)
		window.move_to_center()


## The share of its lines the picture is drawn with now.
static func share_of_lines() -> float:
	return PIXELS[pixels - 1 if pixels > 0 else mini(slower, PIXELS.size() - 1)]


## Glow, haze and dust: as he set it, and not where the game had to take them.
static func is_fine() -> bool:
	return fine and (pixels > 0 or slower < PIXELS.size())


## Up and down (degrees), from what the camera's tuning has.
static func view_of(tuned: float) -> float:
	return tuned + view


## Left and right in a picture of 16 to 9, as other games say it.
static func view_across(up_and_down: float) -> int:
	return roundi(rad_to_deg(2.0 * atan(tan(deg_to_rad(up_and_down) * 0.5) * 16.0 / 9.0)))
