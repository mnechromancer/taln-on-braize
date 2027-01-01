class_name ModePolicy
extends RefCounted
## What a person might pick in the three modes (P2-176): points into one kit first, one of
## three things, where to go next. By the seed, so that the same one does the same again.

var rng := RandomNumberGenerator.new()
## His kits in the order he likes them.
var likes: Array[StringName] = []


func _init(run_seed: int, first: StringName = &"") -> void:
	rng.seed = hash("policy%d" % run_seed)
	likes.assign(KitTree.KITS)
	for i in range(likes.size() - 1, 0, -1):
		var j: int = rng.randi() % (i + 1)
		var one: StringName = likes[i]
		likes[i] = likes[j]
		likes[j] = one
	if likes.has(first):
		likes.erase(first)
		likes.push_front(first)


## All he can buy, for the kits he has: what goes deepest into the one he likes best, the
## others once there is nothing left there. Says what it was.
func spend(kits: Array[StringName]) -> Array[StringName]:
	var out: Array[StringName] = []
	while true:
		var could: Array[StringName] = []
		for kit in likes:
			if not kits.has(kit) or not could.is_empty():
				continue
			for row: Array in KitTree.ROWS[kit]:
				for node: StringName in row:
					if KitTree.can_buy(kit, node):
						could.append(KitTree.key(kit, node))
		if could.is_empty():
			return out
		# The deepest row he can reach half of the time, else any of them.
		var id: StringName = could[-1] if rng.randf() < 0.5 else could[rng.randi() % could.size()]
		KitTree.buy(StringName(String(id).get_slice(".", 0)), StringName(String(id).get_slice(".", 1)))
		out.append(id)
	return out


## Most of them take what two kits do together, if it is there.
func one_of(all: Array[StringName]) -> StringName:
	if all.any(KitPair.is_one) and rng.randf() < 0.7:
		return all.filter(KitPair.is_one)[0]
	return all[rng.randi() % all.size()]
