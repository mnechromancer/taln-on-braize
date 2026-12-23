class_name LaneStrip
extends Control
## A lane drawn flat on the HUD (P2-33, spec v1.28): the Well at the left, the
## breaker at the right, and between them where the constructs stand, how thick
## the swarm is along it, the outposts still up, the setups raised and Taln.
## What was four numbers in a line of text is one picture; positions are the
## share of the way from the Well to the breaker. Read-only.

const SIZE := Vector2(560.0, 48.0)
## The lane's line: its height in the strip and its thickness; the ends keep
## room for the Well's and the breaker's marks.
const LINE_Y := 22.0
const LINE_H := 6.0
const END := 46.0
const OUTPOST_SIZE := Vector2(12.0, 22.0)
const BREAKER_R := 9.0
const WELL_SIZE := Vector2(34.0, 12.0)
const SETUP_R := 8.0
## Between two setups that stand abreast.
const SETUP_GAP := 8.0
const TALN_R := 7.0
## The swarm's thickest place draws this tall, a lone walker CROWD_MIN; fewer
## than CROWD_FULL draw in between.
const CROWD_H := 16.0
const CROWD_MIN := 5.0
const CROWD_FULL := 6.0
## How many places along the lane it is counted in, and how often it is
## counted and drawn again.
const CROWD_BINS := 32
const COUNT_EVERY := 0.1
const TRACK := Color("0b0b0e", 0.8)
const BARE := Color("a69e8f")
const OURS := Color("cfe8ff")
const THREAT := Color("c2185b")
## Where a landing counts, as the rings on the ground.
const LAND := Color("d9a55b")
const WELL := Color("6f7486")
const TALN := Color("ff8a3d")

var map: LaneMap
var lane: Region
var taln: Taln
var swarm: SwarmServer

## Swarm counted at each place from the Well to the breaker.
var crowd: PackedInt32Array = PackedInt32Array()
var _count_left: float = 0.0


func _ready() -> void:
	crowd.resize(CROWD_BINS)
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not visible or swarm == null:
		return
	_count_left -= delta
	if _count_left <= 0.0:
		_count_left = COUNT_EVERY
		count_crowd()
		queue_redraw()


## Where the swarm in this lane stands now.
func count_crowd() -> void:
	crowd.fill(0)
	var left: int = swarm.get_alive_count()
	for slot in swarm.get_capacity():
		if left <= 0:
			return
		if not swarm.is_enemy_alive(slot):
			continue
		left -= 1
		var at: Vector3 = swarm.get_enemy_position(slot)
		if map.region_at(at) == lane:
			crowd[mini(int(share_of(at) * CROWD_BINS), CROWD_BINS - 1)] += 1


## How far at is along the lane, 0 at the Well and 1 at the breaker.
func share_of(at: Vector3) -> float:
	var length: float = map.site_home(lane).z - map.well_position.z
	return clampf((at.z - map.well_position.z) / length, 0.0, 1.0) if not is_zero_approx(length) else 0.0


## Where a share of the way sits on the strip, in its own pixels.
func x_of(share: float) -> float:
	return lerpf(END, SIZE.x - END, share)


func _draw() -> void:
	if map == null or lane == null:
		return
	var ours: Dictionary = map.pressure(lane)
	draw_rect(Rect2(x_of(0.0), LINE_Y - LINE_H * 0.5, x_of(1.0) - x_of(0.0), LINE_H), TRACK)
	if ours.ours > 0:
		var front: float = clampf(ours.front / _length(), 0.0, 1.0)
		draw_rect(Rect2(x_of(0.0), LINE_Y - LINE_H * 0.5, x_of(front) - x_of(0.0), LINE_H), OURS)
	_draw_crowd()
	_draw_setups()
	for outpost: LaneOutpost in map.outposts.get(lane, []):
		_draw_outpost(outpost)
	_draw_ends()
	_draw_taln()


## The swarm as bars over the line, one for each place it is counted in.
func _draw_crowd() -> void:
	var width: float = (x_of(1.0) - x_of(0.0)) / CROWD_BINS
	for i in CROWD_BINS:
		if crowd[i] > 0:
			var tall: float = lerpf(CROWD_MIN, CROWD_H, clampf((crowd[i] - 1.0) / (CROWD_FULL - 1.0), 0.0, 1.0))
			draw_rect(Rect2(x_of(float(i) / CROWD_BINS), LINE_Y - LINE_H * 0.5 - tall, width - 1.0, tall), THREAT)


## Under the line: each setup spot by a small picture of what goes there, on a
## filled square once it stands, in gold while the next wave asks for it.
func _draw_setups() -> void:
	for spot in map.spots:
		if map.region_at(spot.global_position) != lane:
			continue
		# Two spots can stand abreast, one on each side of the lane's middle.
		var side: float = signf(spot.global_position.x - map.site_home(lane).x)
		var at := Vector2(x_of(share_of(spot.global_position)) + side * (SETUP_R + SETUP_GAP * 0.5), LINE_Y + LINE_H * 0.5 + SETUP_R + 4.0).round()
		var box := Rect2(at - Vector2.ONE * SETUP_R, Vector2.ONE * SETUP_R * 2.0)
		var color: Color = LAND if spot.wanted else BARE
		if spot.level > 0:
			draw_rect(box, OURS)
			color = TRACK
		for part in setup_mark(spot.kind):
			draw_rect(Rect2(at + part.position, part.size), color)


## What a setup looks like, small, around its square's middle, in whole pixels:
## a tower with its battlements, a wall of bricks, a cross for the stone that
## mends. First letters (T, M, W) told a new player nothing (spec v1.48).
static func setup_mark(kind: SetupSpot.Kind) -> Array[Rect2]:
	match kind:
		SetupSpot.Kind.TOWER:
			return [Rect2(-5.0, -6.0, 2.0, 2.0), Rect2(-1.0, -6.0, 2.0, 2.0), Rect2(3.0, -6.0, 2.0, 2.0),
					Rect2(-5.0, -4.0, 10.0, 3.0), Rect2(-3.0, -1.0, 6.0, 7.0)]
		SetupSpot.Kind.WALL:
			return [Rect2(-6.0, -5.0, 5.0, 3.0), Rect2(0.0, -5.0, 6.0, 3.0),
					Rect2(-6.0, -1.0, 2.0, 3.0), Rect2(-3.0, -1.0, 6.0, 3.0), Rect2(4.0, -1.0, 2.0, 3.0),
					Rect2(-6.0, 3.0, 5.0, 3.0), Rect2(0.0, 3.0, 6.0, 3.0)]
		_:
			return [Rect2(-2.0, -6.0, 4.0, 12.0), Rect2(-6.0, -2.0, 12.0, 4.0)]


func _draw_outpost(outpost: LaneOutpost) -> void:
	var x: float = x_of(share_of(outpost.global_position))
	var box := Rect2(Vector2(x, LINE_Y) - OUTPOST_SIZE * 0.5, OUTPOST_SIZE)
	if not outpost.is_standing():
		draw_rect(box, WELL, false, 1.0)
		return
	draw_rect(box, TRACK)
	var left: float = box.size.y * clampf(outpost.health_share(), 0.0, 1.0)
	draw_rect(Rect2(box.position.x, box.end.y - left, box.size.x, left), THREAT)
	draw_rect(box, THREAT if not outpost.open else (OURS if outpost.rest_left > 0.0 else LAND), false, 2.0)


## The Well's Health as a bar at its end; the breaker as a diamond that empties
## as it is worn.
func _draw_ends() -> void:
	var hp: float = map.heart.hp if is_instance_valid(map.heart) else 0.0
	var well := Rect2(Vector2(2.0, LINE_Y - WELL_SIZE.y * 0.5), WELL_SIZE)
	draw_rect(well, TRACK)
	draw_rect(Rect2(well.position, Vector2(well.size.x * clampf(hp / map.lane_tuning.well_hp, 0.0, 1.0), well.size.y)), OURS)
	draw_rect(well, WELL, false, 2.0)
	# One that has got up (spec v1.45) comes down the line.
	var way: float = share_of(lane.site.global_position)
	var at := Vector2(x_of(way) + (BREAKER_R + 6.0) * way, LINE_Y)
	var fallen: bool = map.is_fallen(lane)
	var corners := PackedVector2Array([at + Vector2.UP * BREAKER_R, at + Vector2.RIGHT * BREAKER_R,
			at + Vector2.DOWN * BREAKER_R, at + Vector2.LEFT * BREAKER_R])
	var whole: float = map.lane_tuning.breaker_hold_seconds
	var left: float = map.hold_left.get(lane, 0.0) / whole if whole > 0.0 else 0.0
	if not fallen:
		draw_colored_polygon(corners, TRACK)
		draw_colored_polygon(Transform2D(0.0, at) * diamond(left), THREAT)
	corners.append(corners[0])
	draw_polyline(corners, WELL if fallen else (OURS if map.is_open(lane) else THREAT), 2.0)


## The lower part of the breaker's mark, around its middle: whole at 1, a
## sliver at 0. share is of its height.
static func diamond(share: float) -> PackedVector2Array:
	var top: float = BREAKER_R * (1.0 - 2.0 * clampf(share, 0.05, 1.0))
	var half: float = BREAKER_R - absf(top)
	# Past its widest place; corners that touch can't be drawn.
	var wide: bool = top < -0.01
	var points := PackedVector2Array([Vector2(half, top), Vector2(-half, top)]) if half > 0.01 else PackedVector2Array([Vector2(0.0, top)])
	if wide:
		points.append(Vector2.LEFT * BREAKER_R)
	points.append(Vector2.DOWN * BREAKER_R)
	if wide:
		points.append(Vector2.RIGHT * BREAKER_R)
	return points


func _draw_taln() -> void:
	var at := Vector2(x_of(share_of(taln.global_position)), LINE_Y - LINE_H * 0.5 - 1.0)
	draw_colored_polygon(PackedVector2Array([at, at + Vector2(-TALN_R * 0.8, -TALN_R * 1.5),
			at + Vector2(TALN_R * 0.8, -TALN_R * 1.5)]), TALN)


func _length() -> float:
	return maxf(absf(map.site_home(lane).z - map.well_position.z), 0.001)
