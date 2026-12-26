class_name SetupLabels
extends CanvasLayer
## A name over each setup spot on the lane map (P2-33, spec v1.24): which
## setup it is for, its level and how far the next one is, its Health when
## hurt. At the window's resolution, over the pixel render, so the whole-map
## view can be aimed by them; there the Well and the breakers are named too,
## since the HUD's own lane is out of the way (spec v1.29). Over Taln, what
## Toa'uma just did to a throw (spec v1.30).

const LIFT := 3.6
## Over an outpost's top.
const OUTPOST_LIFT := 1.0
## How far out a name stands in the whole-map view, in ring radii.
const WIDE_OUT := 1.4
## Where the Well's and a breaker's names stand there, metres right of them.
const END_OUT := 6.0
## Over a construct's head.
const OURS_LIFT := 2.4
## Over a walking breaker (spec v1.45).
const RISEN_LIFT := 6.5
const RISEN_COLOR := Color("ff9ac4")
## Over Taln's head.
const TALN_LIFT := 3.0
const FONT_SIZE := 14
## Between a name and a HUD panel it keeps clear of, in pixels.
const CLEAR := 4.0
## The furthest it moves for one, in pixels. Further off it would no longer
## stand by its ring.
const CLEAR_MOST := 72.0
const OUTLINE := 4

@export var map: LaneMap
@export var rig: CameraRig
@export var hud: Hud
## How long a side effect's words stay over Taln.
@export_range(0.0, 10.0, 0.1, "suffix:s") var felt_time: float = 2.0

var _outpost_labels: Dictionary[LaneOutpost, Label] = {}
var _labels: Dictionary[SetupSpot, Label] = {}
var _well_label: Label
var _breaker_labels: Dictionary[Region, Label] = {}
var _ours_label: Label
var _felt_label: Label
var _felt_left: float = 0.0


func _ready() -> void:
	_felt_label = _add_label()
	_felt_label.visible = false
	_felt_label.z_index = 1
	_felt_label.add_theme_color_override(&"font_color", Hud.VOID_RIM)
	var taln: Taln = rig.target as Taln if rig else null
	if taln:
		taln.toauma.used.connect(_on_toauma_used)


func _process(delta: float) -> void:
	if map == null or rig == null:
		return
	var camera: Camera3D = rig.view_camera()
	var first: bool = not map.spots.any(func(s: SetupSpot) -> bool: return s.level > 0)
	for spot in map.spots:
		if not _labels.has(spot):
			_labels[spot] = _add_label()
		var label: Label = _labels[spot]
		_place(label, camera, spot.global_position, spot.tuning.spot_radius, LIFT, text_for(spot, first))
	for lane in map.regions:
		for outpost: LaneOutpost in map.outposts.get(lane, []):
			if not _outpost_labels.has(outpost):
				_outpost_labels[outpost] = _add_label()
			var name_label: Label = _outpost_labels[outpost]
			_place(name_label, camera, outpost.global_position, outpost.tuning.outpost_radius,
					LaneOutpost.HEIGHT + OUTPOST_LIFT, outpost_text(outpost, map.front_outpost(lane)))
			name_label.visible = name_label.visible and outpost.is_standing()
	if _well_label == null:
		_well_label = _add_label()
	var well: bool = is_instance_valid(map.heart)
	_place_end(_well_label, camera, map.heart.global_position if well else Vector3.ZERO,
			UiText.MAP_WELL % ceili(maxf(map.heart.hp, 0.0)) if well else "")
	for lane in map.regions:
		if not _breaker_labels.has(lane):
			_breaker_labels[lane] = _add_label()
		var risen: RisenBreaker = map.risen(lane)
		if risen:
			_breaker_labels[lane].add_theme_color_override(&"font_color", RISEN_COLOR)
			_place(_breaker_labels[lane], camera, lane.site.global_position, 0.0, RISEN_LIFT, risen_text(risen), true)
		else:
			_place_end(_breaker_labels[lane], camera, lane.site.global_position, "" if map.is_fallen(lane) else UiText.MAP_BREAKER)
	_show_ours(camera)
	_felt_left = maxf(_felt_left - delta, 0.0)
	_felt_label.visible = _felt_left > 0.0
	if _felt_label.visible:
		_felt_label.reset_size()
		_felt_label.position = camera.unproject_position(rig.target.get_global_transform_interpolated().origin + Vector3.UP * TALN_LIFT) \
				- _felt_label.size * Vector2(0.5, 1.0)


func _on_toauma_used(_is_draw: bool, effect: Toauma.Effect) -> void:
	if UiText.EFFECTS_FELT.has(effect):
		_felt_label.text = UiText.EFFECTS_FELT[effect]
		_felt_left = felt_time


## A walking breaker's name: what is left of it, and what a landing just did.
static func risen_text(risen: RisenBreaker) -> String:
	var left: int = ceili(risen.health_share() * 100.0)
	return UiText.RISEN_HIT % [left, roundi(risen.last_hit)] if risen.hit_left > 0.0 else UiText.RISEN_NAME % left


## Over the first of the Well's constructs still on its way up the lane, until
## an outpost has fallen (spec v1.41): that they are his, and what the outpost's
## line asks for. One that stands there already isn't walking (spec v1.48).
func _show_ours(camera: Camera3D) -> void:
	if _ours_label == null:
		_ours_label = _add_label()
	_ours_label.visible = false
	if map.current == null or rig.wide_weight() > 0.5 \
			or map.outposts.get(map.current, []).any(func(o: LaneOutpost) -> bool: return not o.is_standing()):
		return
	var first: AllyConstruct = null
	for ally in map.allies(map.current):
		if not ally.arrived() and (first == null or ally.global_position.z < first.global_position.z):
			first = ally
	if first:
		_place(_ours_label, camera, first.global_position, 0.0, OURS_LIFT, UiText.OUR_CONSTRUCTS)


## A name right of one of the lane's ends, in the whole-map view only.
func _place_end(label: Label, camera: Camera3D, end_at: Vector3, text: String) -> void:
	label.visible = rig.wide_weight() > 0.5 and not text.is_empty()
	label.text = text
	label.reset_size()
	label.position = camera.unproject_position(end_at + Vector3(END_OUT, 0.0, 0.0)) - Vector2(0.0, label.size.y * 0.5)


## Puts a name over the ring at at; in the whole-map view the rings are small
## and close, so it stands outside its ring, away from the lane's middle,
## unless it is in_the_middle: the names beside the lane leave that free.
func _place(label: Label, camera: Camera3D, ring_at: Vector3, radius: float, lift: float, text: String,
		in_the_middle: bool = false) -> void:
	var wide: bool = rig.wide_weight() > 0.5
	var side: float = 0.0 if in_the_middle else signf(ring_at.x - map.map_bounds().get_center().x)
	var at: Vector3 = ring_at + (Vector3(side * radius * WIDE_OUT, 0.0, 0.0) if wide else Vector3.UP * lift)
	label.visible = not camera.is_position_behind(at)
	label.text = text
	label.reset_size()
	label.position = camera.unproject_position(at) - label.size * Vector2((0.5 - side * 0.5) if wide else 0.5, 0.5)
	if label.visible and hud:
		var clear: Vector2 = clear_of(Rect2(label.position, label.size), camera.unproject_position(ring_at),
				hud.covers(), Rect2(Vector2.ZERO, label.get_viewport_rect().size))
		label.visible = clear.is_finite()
		if label.visible:
			label.position += clear


## How far a name has to move to stand clear of every panel, the shortest way
## (spec v1.33). Infinite when it has nowhere to go within CLEAR_MOST, or
## its ring, whose middle is at ring, is itself under a panel or off the
## screen: then it isn't shown.
static func clear_of(name_rect: Rect2, ring: Vector2, covers: Array[Rect2], view: Rect2) -> Vector2:
	var at: Rect2 = name_rect.grow(CLEAR)
	if not covers.any(func(c: Rect2) -> bool: return c.intersects(at)):
		return Vector2.ZERO
	var best := Vector2.INF
	if not view.has_point(ring) or covers.any(func(c: Rect2) -> bool: return c.has_point(ring)):
		return best
	for cover in covers:
		for move: Vector2 in [Vector2(cover.position.x - at.end.x, 0.0), Vector2(cover.end.x - at.position.x, 0.0),
				Vector2(0.0, cover.position.y - at.end.y), Vector2(0.0, cover.end.y - at.position.y)]:
			var moved := Rect2(at.position + move, at.size)
			# A hair smaller, so that standing flush against a panel is clear of it.
			if view.encloses(moved) and move.length() < minf(best.length(), CLEAR_MOST) \
					and not covers.any(func(c: Rect2) -> bool: return c.intersects(moved.grow(-0.1))):
				best = move
	return best


## An outpost's Health; the one in front also says what it needs.
static func outpost_text(outpost: LaneOutpost, front: LaneOutpost) -> String:
	var text: String = UiText.OUTPOST_NAME % ceili(outpost.health_share() * 100.0)
	if outpost == front:
		text += "\n" + UiText.outpost_need(outpost.open, outpost.on_taln, outpost.rest_left)
	elif outpost.on_taln:
		text += "\n" + UiText.OUTPOST_ON_TALN
	return text


## A bare spot says how it is built until the first setup stands (first), and
## after that while the next wave calls for it (spec v1.29).
static func text_for(spot: SetupSpot, first: bool = false) -> String:
	var name_text: String = UiText.SETUP_NAMES[spot.kind]
	if spot.level == 0 and spot.work <= 0.0:
		return UiText.SETUP_LAND % name_text if first or spot.wanted else name_text
	if spot.level == 0:
		return UiText.SETUP_BARE % [name_text, roundi(spot.progress() * 100.0)]
	var text: String = UiText.SETUP_LEVEL % [name_text, spot.level]
	if not spot.is_maxed():
		text += UiText.SETUP_NEXT % [spot.level + 1, roundi(spot.progress() * 100.0)]
	if spot.health_share() < 0.995:
		text += UiText.SETUP_HEALTH % ceili(spot.health_share() * 100.0)
	return text


func _add_label() -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	label.add_theme_constant_override(&"outline_size", OUTLINE)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	add_child(label)
	return label
