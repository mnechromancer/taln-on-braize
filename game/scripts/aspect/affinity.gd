class_name Affinity
extends RefCounted
## Which skills and bargains lean toward an Aspect (P2-19, spec v1.9): an
## Aspect's tags are its affinity set, and anything sharing a tag with it is
## on-Aspect. Offers weight on-Aspect items higher (weighted_draw) without
## closing off the rest. An Aspect with no tags (Unaspected) has no affinity,
## so its offers are uniform.


## Whether tags share at least one tag with the Aspect's.
static func has_affinity(aspect: AspectDef, tags: Array[StringName]) -> bool:
	if aspect == null:
		return false
	for tag: StringName in tags:
		if aspect.tags.has(tag):
			return true
	return false


## Up to count items, without replacement, each pick weighted by weights
## (parallel to items; a weight of 0 is never picked unless nothing else is
## left). Deterministic for the rng's seed.
static func weighted_draw(rng: RandomNumberGenerator, items: Array, weights: Array[float], count: int) -> Array:
	var left: Array = items.duplicate()
	var w: Array[float] = weights.duplicate()
	var out: Array = []
	while out.size() < count and not left.is_empty():
		var total: float = 0.0
		for x: float in w:
			total += x
		var index: int = 0
		if total <= 0.0:
			index = rng.randi_range(0, left.size() - 1)
		else:
			var roll: float = rng.randf() * total
			var acc: float = 0.0
			for i in w.size():
				acc += w[i]
				if roll < acc:
					index = i
					break
				index = i
		out.append(left.pop_at(index))
		w.remove_at(index)
	return out
