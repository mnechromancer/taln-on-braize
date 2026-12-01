extends RefCounted
## How a bot spends banked Agony on the between-run screen (P2-24): open the
## cheapest revealed gate it can afford, then raise the cheapest affordable
## cap among its Aspect's starting kit, until nothing it wants is
## affordable. Goes through the screen's own buttons, so the meta log sees
## every choice. Bot habits, not tuning.

## Gates before caps (off: caps only, for comparison runs).
var open_gates: bool = true


## Spends what it can on screen for aspect. Returns {"caps": n, "gates": [ids]}.
func act(screen: BetweenRunScreen, aspect: AspectDef) -> Dictionary:
	var meta: Meta = Meta.state()
	var done: Dictionary = {"caps": 0, "gates": []}
	while true:
		var gate: int = _cheapest_gate(screen, meta) if open_gates else -1
		if gate >= 0 and screen.open_gate(gate):
			done.gates.append(String(screen.gates[gate].id))
			continue
		var cap: int = _cheapest_cap(screen, meta, aspect)
		if cap >= 0 and screen.raise(cap):
			done.caps += 1
			continue
		break
	return done


func _cheapest_gate(screen: BetweenRunScreen, meta: Meta) -> int:
	var best: int = -1
	for i in screen.gates.size():
		var def: GateDef = screen.gates[i]
		if meta.is_gate_revealed(def.id) and not meta.is_gate_open(def.id) and def.cost <= meta.banked_agony \
				and (best < 0 or def.cost < screen.gates[best].cost):
			best = i
	return best


func _cheapest_cap(screen: BetweenRunScreen, meta: Meta, aspect: AspectDef) -> int:
	var best: int = -1
	var best_cost: int = 0
	for i in screen.cap_skills.size():
		var skill: SkillDef = screen.cap_skills[i]
		if not aspect.starting_skills.has(skill):
			continue
		var cost: int = meta.cap_raise_cost(skill.id)
		if cost >= 0 and cost <= meta.banked_agony and (best < 0 or cost < best_cost):
			best = i
			best_cost = cost
	return best
