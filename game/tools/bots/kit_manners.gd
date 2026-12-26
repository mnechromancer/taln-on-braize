class_name KitManners
extends Node
## Counts how the kits he has put away get in his way on a four-kit run
## (P2-48): walls before his eyes, his army in front of what he aims at, and
## abilities that aren't ready when he takes the kit because it used them by
## itself. It looks at the run from outside and changes nothing.

## Half the strip he aims along at his feet, and what each metre adds.
const LANE := 1.6
const SPREAD := 0.1

var run: KitRun
## World seconds with a kit that shoots in his hand, and with any.
var shooting: float = 0.0
var playing: float = 0.0
var walls: float = 0.0
var army: float = 0.0
var not_ready: int = 0
## How often each thing was used by itself.
var uses: Dictionary[StringName, int] = {}
var _last_auto: Dictionary[StringName, bool] = {}


func set_up(of: KitRun) -> void:
	run = of
	for kit in run.kits:
		kit.used.connect(_on_used)
	run.hands.kit_changed.connect(_on_taken)


func _on_used(ability: StringName, by_itself: bool) -> void:
	_last_auto[ability] = by_itself
	if by_itself:
		uses[ability] = uses.get(ability, 0) + 1


func _on_taken(kit: Kit) -> void:
	for ability: StringName in kit.cooldowns:
		if kit.cooldowns[ability] > 0.0 and _last_auto.get(ability, false):
			not_ready += 1


func _where(at: Vector3) -> Vector2:
	var look: Vector3 = KitTaln.way(run.camera().yaw)
	var to: Vector3 = at - run.taln().global_position
	return Vector2(to.x * look.x + to.z * look.z, absf(to.z * look.x - to.x * look.z))


func _physics_process(delta: float) -> void:
	if run.over or run.hand == null or run.camera().view != KitCamera.View.BEHIND or run.taln().state != KitTaln.State.GROUND:
		return
	playing += delta
	var shoots: bool = run.hand == run.plague() or run.hand == run.summon()
	if run.hand != run.earth():
		for block: KitBlock in run.blocks_near(run.taln().global_position, 23.0):
			var at: Vector2 = _where(block.global_position)
			if (at.x <= 0.0 and at.x > -8.0 and at.y < 2.8) or (at.x > 0.0 and at.x < (22.0 if shoots else 8.0) and at.y < LANE + at.x * SPREAD):
				if block.wall != null and block.wall.is_auto:
					walls += delta
				break
	if run.hand == run.plague():
		shooting += delta
		for unit in run.summon().army():
			var at: Vector2 = _where(unit.global_position)
			if not unit.has_post and at.x > 0.0 and at.x < 9.0 and at.y < (LANE + at.x * SPREAD) * 0.55:
				army += delta
				break


func line() -> String:
	return "      in his way: a wall %.0f of %.0f s, his army %.0f of %.0f s with Plaguebringer in hand, not ready when taken %d times\n      by themselves: %s" % [
			walls, playing, army, shooting, not_ready, str(uses)]
