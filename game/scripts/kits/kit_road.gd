class_name KitRoad
extends Resource
## One road of a four-kit map (KitMapLayout), from the Well out to the breaker,
## with the outpost that stands on it. Places are (x, z).

## What it is called in the log, and which of KitText.SIDES the player reads.
@export var id: StringName = &""
## Where the breaker and the Well's guards walk, from the Well out.
@export var points: PackedVector2Array = []
@export var outpost: Vector2 = Vector2.ZERO
## Which Fortress that is: &"" for the one that throws, KitFoeStone.WHEEL for the
## one whose nine stones go round it, which needs 12 m of open ground round it.
@export var fort: StringName = &""
## The last of the points the guards go to while the outpost stands.
@export var guards_stop: int = 0
@export var guards_from: Vector2 = Vector2.ZERO
## Where the very first wave comes from, where the others do while the outpost
## stands, and once it is down.
@export var first_from: Vector2 = Vector2.ZERO
@export var wave_from: Vector2 = Vector2.ZERO
@export var wave_from_far: Vector2 = Vector2.ZERO


## The road from the Well as far as its outpost, whichever way that lies: the
## points before the first one beyond it, and the outpost's own place.
func to_outpost(well: Vector2) -> PackedVector2Array:
	var line := PackedVector2Array([well])
	for point in points:
		if (point - outpost).dot(outpost - well) >= 0.0:
			break
		line.append(point)
	line.append(outpost)
	return line


## How far a place is from the road between the Well and its outpost.
func off(at: Vector3, well: Vector3) -> float:
	var here := Vector2(at.x, at.z)
	var line: PackedVector2Array = to_outpost(Vector2(well.x, well.z))
	var least: float = INF
	for i in range(1, line.size()):
		least = minf(least, here.distance_to(Geometry2D.get_closest_point_to_segment(here, line[i - 1], line[i])))
	return least


## How far a place is from the whole road.
func off_all(at: Vector3) -> float:
	var here := Vector2(at.x, at.z)
	var least: float = INF
	for i in range(1, points.size()):
		least = minf(least, here.distance_to(Geometry2D.get_closest_point_to_segment(here, points[i - 1], points[i])))
	return least
