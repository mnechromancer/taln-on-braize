class_name HudRoom
extends RefCounted
## Where there is still room on the screen (P2-82): what pops up at a place in the
## world steps aside for the parts of the HUD that stay where they are.

## Pixels left free between two things.
const GAP := 4.0


## Where that box stands clear of all of these, as near to its own place as can be:
## straight up, down or to one side. Its own place, if there is no room anywhere.
static func clear(box: Rect2, taken: Array[Rect2], within: Rect2) -> Vector2:
	if _is_clear(box, taken):
		return box.position
	var best: Vector2 = box.position
	var least: float = INF
	for other in taken:
		for at: Vector2 in [Vector2(box.position.x, other.end.y + GAP), Vector2(box.position.x, other.position.y - box.size.y - GAP),
				Vector2(other.end.x + GAP, box.position.y), Vector2(other.position.x - box.size.x - GAP, box.position.y)]:
			var far: float = at.distance_squared_to(box.position)
			if far < least and within.encloses(Rect2(at, box.size)) and _is_clear(Rect2(at, box.size), taken):
				least = far
				best = at
	return best


static func _is_clear(box: Rect2, taken: Array[Rect2]) -> bool:
	for other in taken:
		if box.intersects(other):
			return false
	return true
