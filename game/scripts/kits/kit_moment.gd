class_name KitMoment
extends Node
## The best moment of a run, filmed while it happens (P2-139, spec v2.53): the landing
## with the most of them under it, the wall that crushed the most, the sick ones that
## all went off, or else a Fortress coming down. The end screen plays it again
## (KitMomentView), a little slower than it was.
##
## It takes a small piece out of the picture around him some times a second and lays it
## down beside the others on one sheet, over and over. A blow better than the best so
## far lets it go on for a moment, and then that sheet is kept and the other one is used.
## All of that stays on the graphics card. The run makes it, in no scene.
##
## The best of each of his stations is kept in a file, half as wide and high (keep), for
## the wall with all of them (KitMomentWall); on the whole way each place has its own.

const CROWD := &"crowd"
const CRUSH := &"crush"
const SICK := &"sick"
## Under a stone the Thunderclast threw where he looked (KitRide).
const THEIRS := &"theirs"
const FORT := &"fort"
## The picture that goes with each.
const ICONS: Dictionary[StringName, StringName] = {CROWD: &"meteor", CRUSH: &"earth.right", SICK: &"burst", THEIRS: &"thunderclast", FORT: &"fortress"}


## What was filmed: a sheet of pictures, which of them is the first, and how many there are.
class Film:
	extends RefCounted
	var sheet: Texture2D
	var cell: Vector2i = Vector2i.ONE
	var in_a_row: int = 1
	var first: int = 0
	var frames: int = 0
	## What it shows: the kind of blow, and how many of them it struck.
	var kind: StringName = &""
	var many: int = 0
	## The picture out of its middle: the blow itself.
	var at_blow: int = 0

	## Where on the sheet its picture of this number is, from the first one on.
	func piece(number: int) -> Rect2:
		return KitMoment.place(first + number, cell, in_a_row, holds)

	## The number of places on the sheet, with something in them or not.
	var holds: int = 1


## A sheet that is drawn on, a piece at a time.
class Sheet:
	extends Node2D
	var viewport: SubViewport
	var from: Texture2D
	var piece: Rect2
	var to: Rect2

	func _init(size: Vector2i) -> void:
		viewport = SubViewport.new()
		viewport.size = size
		viewport.disable_3d = true
		viewport.transparent_bg = false
		viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		viewport.add_child(self)

	func lay(picture: Texture2D, what: Rect2, where: Rect2) -> void:
		from = picture
		piece = what
		to = where
		texture_filter = TEXTURE_FILTER_NEAREST if what.size.is_equal_approx(where.size) else TEXTURE_FILTER_LINEAR
		queue_redraw()
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

	func _draw() -> void:
		if from:
			draw_texture_rect_region(from, to, piece)


static var tuning: KitMomentTuning = preload("res://data/tuning/kits/kit_moment_tuning.tres")

var run: KitRun
## The best one so far; null before there is one.
var film: Film
## How much the best one is worth.
var best: float = 0.0

var _picture: PixelView
var _sheets: Array[Sheet] = []
## The sheet it takes them on now, the next place on it, and how many are there.
var _on: int = 0
var _next: int = 0
var _has: int = 0
var _clock: float = 0.0
## A blow that is better: what it is, and how long the film still goes on.
var _comes: Film
var _worth: float = 0.0
var _left: float = 0.0
var _after: float = 0.0
## What else has to be in it, beside him.
var _about: Vector3 = Vector3.INF
## The middle of the piece it takes, as a share of the picture.
var _middle: Vector2 = Vector2(0.5, 0.5)
## The files that are being written.
var _writes: Array[int] = []


func _init(of: KitRun) -> void:
	run = of
	name = "KitMoment"
	# After the picture's camera stands where it will be drawn from.
	process_priority = 1001


## Once the run has everybody who strikes.
func set_up() -> void:
	for node: Node in run.find_children("*", "PixelView", true, false):
		_picture = node as PixelView
	run.landed_hard.connect(func(_at: Vector3, _speed: float, hits: int) -> void: struck(CROWD, hits))
	run.wall_crushed.connect(func(hits: int) -> void: struck(CRUSH, hits))
	run.plague().went_off.connect(func(chain: int) -> void: struck(SICK, chain))
	run.threw_for_him.connect(func(_at: Vector3, hits: int) -> void: struck(THEIRS, hits))
	run.outpost_fell.connect(_see_fall)
	run.began.connect(func(_first: StringName, _everything: bool) -> void: begin())


func begin() -> void:
	film = null
	best = 0.0
	_comes = null
	_has = 0
	_next = 0


## Whether there is a picture to take a piece of.
func is_on() -> bool:
	return tuning.on and _picture != null and _picture.viewport != null and _picture.pixel_on


func struck(kind: StringName, hits: int) -> void:
	if hits >= tuning.many.get(kind, 1):
		_is_better(kind, hits, hits * tuning.worth.get(kind, 0.0) as float)


## A Fortress is a film only where he sees it fall, and from near by: a heap far off is none.
func _see_fall(stone: KitFoeStone) -> void:
	if not is_on():
		return
	var at: Vector3 = stone.global_position + Vector3.UP * tuning.fort_middle
	if _place_of(at).is_finite() and _picture.camera.global_position.distance_to(at) <= tuning.fort_near and _is_better(FORT, 1, tuning.fort, tuning.after_fort):
		_about = at


## Whether it is: then that is the one that comes.
func _is_better(kind: StringName, hits: int, worth: float, goes_on: float = tuning.after) -> bool:
	if not is_on() or run.hand == null or worth <= maxf(best, _worth if _comes else 0.0):
		return false
	_comes = Film.new()
	_comes.kind = kind
	_comes.many = hits
	_worth = worth
	_left = goes_on
	_after = goes_on
	_about = Vector3.INF
	return true


func _process(delta: float) -> void:
	if not is_on() or get_tree().paused or (run.hand == null and not _comes) or run.is_looking():
		return
	_follow(delta)
	_clock += delta
	if _clock >= 1.0 / tuning.taken:
		_clock = fmod(_clock, 1.0 / tuning.taken)
		_take()
	if _comes:
		_left -= delta
		if _left <= 0.0:
			_keep()


## What is under way when the run is over is kept as it is.
func finish() -> void:
	if _comes:
		_keep()


func _take() -> void:
	if _sheets.is_empty():
		var rows: int = ceili(float(tuning.frames) / tuning.in_a_row)
		for i in 2:
			var sheet := Sheet.new(tuning.cell * Vector2i(tuning.in_a_row, rows))
			add_child(sheet.viewport)
			_sheets.append(sheet)
	_sheets[_on].lay(_picture.viewport.get_texture(), piece_of(_picture.internal_size, _middle), place(_next, tuning.cell, tuning.in_a_row, tuning.frames))
	_next = (_next + 1) % tuning.frames
	_has = mini(_has + 1, tuning.frames)


func _keep() -> void:
	var one: Film = _comes
	_comes = null
	if _has < tuning.least:
		return
	one.sheet = _sheets[_on].viewport.get_texture()
	one.cell = tuning.cell
	one.in_a_row = tuning.in_a_row
	one.frames = _has
	one.holds = tuning.frames
	one.first = posmod(_next - _has, tuning.frames)
	one.at_blow = clampi(_has - 1 - roundi((_after - maxf(_left, 0.0)) * tuning.taken), 0, _has - 1)
	film = one
	best = _worth
	_about = Vector3.INF
	_on = 1 - _on
	_next = 0
	_has = 0


# --- what is kept ----------------------------------------------------------------

## Under what name this run's is kept: the station's, or the place's on the whole way.
## Empty where nothing is.
func kept_as() -> StringName:
	var story: KitStory = run.story
	if not story.is_on() or story.is_trying:
		return &""
	return way_name(story.march.state.at) if story.march else story.station.id


static func way_name(place: int) -> StringName:
	return StringName("way.%d" % place)


## This run's goes into its file if it beats the one that is there. On the whole way
## there is only this way's, better or not. The picture comes back from the graphics card
## for it, so not while he plays.
func keep() -> void:
	var id: StringName = kept_as()
	if id == &"" or (film == null and run.story.march == null):
		return
	if film and DisplayServer.get_name() == "headless":
		# Nothing was drawn.
		return
	if film == null:
		Meta.state().keep_moment(id, {})
	elif is_better_than_kept():
		write(id, film, best, film.sheet.get_image())


func is_better_than_kept() -> bool:
	return film != null and (run.story.march != null or best > Meta.state().moments.get(kept_as(), {}).get("worth", 0.0))


## The film under this name, with this picture for its sheet. The file is written beside
## the game.
func write(id: StringName, what: Film, worth: float, sheet: Image) -> void:
	if sheet == null or sheet.is_empty():
		return
	Meta.state().keep_moment(id, {"kind": String(what.kind), "many": what.many, "worth": worth, "first": what.first, "frames": what.frames,
			"holds": what.holds, "in_a_row": what.in_a_row, "at_blow": what.at_blow, "uncounted": run.story.has_rule(KitStation.Rule.COUNT)})
	var file: String = file_of(id)
	_writes.append(WorkerThreadPool.add_task(func() -> void:
		sheet.convert(Image.FORMAT_RGB8)
		sheet.resize(sheet.get_width() / 2, sheet.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		DirAccess.make_dir_recursive_absolute(file.get_base_dir())
		sheet.save_webp(file)))


## Until every file is there.
func wait() -> void:
	for task in _writes:
		WorkerThreadPool.wait_for_task_completion(task)
	_writes.clear()


func _exit_tree() -> void:
	wait()


static func file_of(id: StringName) -> String:
	return "%s_moments/%s.webp" % [Meta.state().path.get_basename(), id]


## What is kept under this name, or null. It reads the file.
static func read(id: StringName) -> Film:
	var kept: Dictionary = Meta.state().moments.get(id, {})
	if kept.is_empty() or not FileAccess.file_exists(file_of(id)):
		return null
	var sheet: Image = Image.load_from_file(file_of(id))
	if sheet == null or sheet.is_empty():
		return null
	var one := Film.new()
	one.sheet = ImageTexture.create_from_image(sheet)
	one.kind = StringName(kept.get("kind", ""))
	one.many = int(kept.get("many", 0))
	one.first = int(kept.get("first", 0))
	one.frames = maxi(1, int(kept.get("frames", 1)))
	one.holds = maxi(1, int(kept.get("holds", 1)))
	one.in_a_row = maxi(1, int(kept.get("in_a_row", 1)))
	one.at_blow = int(kept.get("at_blow", 0))
	one.cell = Vector2i(sheet.get_width() / one.in_a_row, sheet.get_height() / ceili(float(one.holds) / one.in_a_row))
	return one


# --- the picture -----------------------------------------------------------------

## He stays in the middle of it, without a jerk, or he and what comes down.
func _follow(delta: float) -> void:
	var to: Vector2 = _place_of(run.taln().global_position + Vector3.UP)
	var other: Vector2 = _place_of(_about) if _comes and _about.is_finite() else Vector2.INF
	if other.is_finite():
		to = (to + other) * 0.5 if to.is_finite() else other
	elif not to.is_finite():
		to = Vector2(0.5, tuning.low)
	_middle = _middle.lerp(to, 1.0 - exp(-tuning.follows * delta))


## Where that is in the picture, as a share of it, INF where it isn't.
func _place_of(at: Vector3) -> Vector2:
	var camera: Camera3D = _picture.camera
	if camera.is_position_behind(at):
		return Vector2.INF
	var out: Vector2 = camera.unproject_position(at) / Vector2(_picture.internal_size)
	return out if Rect2(0.0, 0.0, 1.0, 1.0).has_point(out) else Vector2.INF


## The piece of a picture of this size around its middle, whole pixels, never over its edge.
static func piece_of(picture: Vector2i, middle: Vector2) -> Rect2:
	var many: int = maxi(1, picture.y / tuning.lines)
	var wide: Vector2i = tuning.cell * many
	# A picture smaller than that is taken whole, as far as it goes.
	while many > 1 and (wide.x > picture.x or wide.y > picture.y):
		many -= 1
		wide = tuning.cell * many
	wide = wide.min(picture)
	var from := Vector2i((middle * Vector2(picture)).round()) - wide / 2
	return Rect2(from.clamp(Vector2i.ZERO, picture - wide), wide)


## Where the picture of this number lies on a sheet.
static func place(number: int, cell: Vector2i, in_a_row: int, holds: int) -> Rect2:
	var i: int = posmod(number, holds)
	return Rect2(Vector2(Vector2i(i % in_a_row, i / in_a_row) * cell), cell)
