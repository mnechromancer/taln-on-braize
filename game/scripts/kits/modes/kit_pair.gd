class_name KitPair
extends Node
## What two kits do together (P2-182, spec v2.93; a first version, not ruled): one for each
## two of the four. In a Desolation run such a pick comes once he has both of them, and it
## is kept among the others as "pair.<id>". It belongs to neither kit, so it listens to both
## here. Made by the run itself, in no scene; `has` is empty everywhere else.

const PAIR := &"pair"
const SOWN := &"pair.sown"
const ANVIL := &"pair.anvil"
const LEVY := &"pair.levy"
const MOSS := &"pair.moss"
const GLEAN := &"pair.glean"
const GARRISON := &"pair.garrison"
const OF: Dictionary[StringName, Array] = {
	SOWN: [&"meteor", &"plague"],
	ANVIL: [&"meteor", &"earth"],
	LEVY: [&"meteor", &"summon"],
	MOSS: [&"plague", &"earth"],
	GLEAN: [&"plague", &"summon"],
	GARRISON: [&"earth", &"summon"],
}

static var tuning: KitPairTuning = preload("res://data/tuning/kits/kit_pair_tuning.tres")

## How high up somebody is struck, in metres.
const CHEST := 0.9

var run: KitRun
var has: Array[StringName] = []

var _clock: float = 0.0
var _next_cloud: float = 0.0
var _next_moss: float = 0.0
var _hounds: Array[KitUnit] = []
## What he has of a mote, until it is a whole one (KitWorth).
var _gleaned: float = 0.0


static func is_one(id: StringName) -> bool:
	return OF.has(id)


## The color of what somebody has picked, whether it is a kit's or two kits'.
static func color_of(id: StringName, run_of: KitRun) -> Color:
	return KitLook.elite_gold() if is_one(id) else run_of.kit(StringName(String(id).get_slice(".", 0))).color()


## "Meteor and Plaguebringer".
static func kits_text(id: StringName) -> String:
	return KitText.CHAPTER_AND.join(OF[id].map(func(kit: StringName) -> String: return KitText.NAMES[kit]))


## Those he could have with these kits.
static func for_kits(kits: Array[StringName]) -> Array[StringName]:
	var out: Array[StringName] = []
	if tuning.on:
		out.assign(OF.keys().filter(func(id: StringName) -> bool: return OF[id].all(func(kit: StringName) -> bool: return kits.has(kit))))
	return out


func _init(of: KitRun) -> void:
	run = of


func _ready() -> void:
	run.landed_hard.connect(_on_landed)
	run.plague().went_off.connect(_on_burst)
	run.earth().tower_raised.connect(_on_tower)


func reset() -> void:
	_clock = 0.0
	_next_cloud = 0.0
	_next_moss = 0.0
	_gleaned = 0.0
	_hounds.clear()


func _physics_process(delta: float) -> void:
	if has.is_empty() or run.over:
		return
	_clock += delta
	if has.has(MOSS) and _clock >= _next_moss:
		_next_moss = _clock + tuning.moss_every
		_moss()


# --- where he lands ------------------------------------------------------------------

func _on_landed(at: Vector3, speed: float, hits: int) -> void:
	if has.has(ANVIL) and speed >= tuning.anvil_from:
		_crush(at)
	if has.has(SOWN) and speed >= tuning.sown_from and _clock >= _next_cloud:
		_next_cloud = _clock + tuning.sown_rest
		at.y = 0.0
		run.plague()._cloud(at, tuning.sown_radius, tuning.sown_seconds, true).worth_as = SOWN
		run.combo(SOWN, at)
	if has.has(LEVY) and hits >= tuning.levy_hits:
		_levy(at)


## Whoever is between him and something of his that stands is struck against it.
func _crush(at: Vector3) -> void:
	var earth: EarthKit = run.earth()
	var ways: Array[Vector2] = []
	var far: Array[float] = []
	for there: Vector3 in _stands():
		var off := Vector2(there.x - at.x, there.z - at.z)
		if off.length() > 1.0 and off.length() <= tuning.anvil_reach:
			ways.append(off.normalized())
			far.append(off.length())
	if ways.is_empty():
		return
	var least: float = cos(deg_to_rad(tuning.anvil_wide))
	var was: StringName = run.worth.now(ANVIL)
	var struck: int = 0
	var against: Dictionary[int, bool] = {}
	var where: Array[Vector3] = []
	for slot: int in earth.near(at, tuning.anvil_reach):
		var to: Vector3 = earth.swarm.get_enemy_position(slot) - at
		var off := Vector2(to.x, to.z)
		var best: int = -1
		for i in ways.size():
			if off.length() <= far[i] + 0.5 and off.normalized().dot(ways[i]) >= least and (best < 0 or off.normalized().dot(ways[i]) > off.normalized().dot(ways[best])):
				best = i
		if best < 0:
			continue
		struck += 1
		against[best] = true
		where.append(earth.swarm.get_enemy_position(slot) + Vector3.UP * CHEST)
		var push := Vector3(ways[best].x, 0.0, ways[best].y) * tuning.anvil_push + Vector3.UP * tuning.anvil_lift
		earth.swarm.strike(slot, tuning.anvil_damage * earth.power(), Damage.Type.KINETIC, push)
	run.worth.doing = was
	if struck > 0:
		run.fx.puff(at + Vector3.UP * 0.6, 12, earth.color(), 9.0, 0.3)
		run.hits.strikes_all(&"crush", where, Vector3.UP, earth.color())
		# From him to each stone that somebody was struck against, and dust off it.
		var ways_shown: int = 0
		for i: int in against:
			if ways_shown >= tuning.anvil_shows:
				break
			ways_shown += 1
			var stone: Vector3 = at + Vector3(ways[i].x, 0.0, ways[i].y) * far[i]
			run.fx.streak(at + Vector3.UP * CHEST, stone + Vector3.UP * CHEST, earth.color(), tuning.anvil_streak, 0.3)
			run.fx.puff(stone + Vector3.UP * CHEST, 6, earth.color(), 5.0, 0.24)
		run.pop(KitText.CRUSHED % struck, at + Vector3.UP * 2.4)
		run.combo(ANVIL, at)


## Where his walls and towers are.
func _stands() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for wall in run.earth().walls:
		for block in wall.blocks:
			if is_instance_valid(block):
				out.append(block.global_position)
	for tower in run.towers_near(Vector3.ZERO, 999.0):
		out.append(tower.global_position)
	return out


func _levy(at: Vector3) -> void:
	_hounds = _hounds.filter(func(one: Variant) -> bool: return is_instance_valid(one) and (one as KitUnit).lifetime_left > 0.0)
	var many: int = mini(tuning.levy_hounds, tuning.levy_most - _hounds.size())
	if many <= 0:
		return
	var across: Vector3 = KitTaln.way(run.camera().yaw + PI * 0.5)
	for i in many:
		_hounds.append(_comes(&"hound", at + across * (2.2 if i % 2 == 0 else -2.2), tuning.levy_seconds, LEVY))
	run.combo(LEVY, at)


# --- the rest --------------------------------------------------------------------------

## Whoever comes up to a stone of his falls sick.
func _moss() -> void:
	var plague: PlagueKit = run.plague()
	var sick: int = 0
	var last := Vector3.ZERO
	for there: Vector3 in _stands():
		for slot: int in plague.near(there, tuning.moss_near):
			if plague.swarm.infect_enemy(slot, 1):
				sick += 1
				last = plague.swarm.get_enemy_position(slot)
	if sick > 0:
		run.worth.add(MOSS, sick)
		run.fx.puff(last + Vector3.UP * 0.8, 5, plague.color(), 3.0, 0.2)
		run.combo(MOSS, last, 20.0)


func _on_burst(_chain: int) -> void:
	if not has.has(GLEAN):
		return
	var summon: SummonKit = run.summon()
	var got: float = minf(tuning.gleans, summon.tuning.motes_most - summon.motes)
	if got <= 0.0:
		return
	summon.motes += got
	_gleaned += got
	if _gleaned >= 1.0:
		run.worth.add(GLEAN, int(_gleaned))
		# One sees it come to him.
		run.fused.home.rise(run.plague().burst_at + Vector3.UP * 0.8, [summon.color()] as Array[Color], tuning.glean_wide)
		_gleaned -= int(_gleaned)
		run.combo(GLEAN, run.taln().global_position, 20.0)


func _on_tower(tower: KitTower) -> void:
	if not has.has(GARRISON):
		return
	var all: Array[StringName] = []
	for sort in tuning.garrison:
		for i in tuning.garrison[sort]:
			all.append(sort)
	for i in all.size():
		var way: Vector3 = KitTaln.way(TAU * i / all.size() + PI * 0.25)
		_comes(all[i], tower.global_position + way * (tower.body_radius + tuning.garrison_off), tuning.garrison_seconds, GARRISON)
	run.combo(GARRISON, tower.global_position)


## One of his for a while, who takes up no room and costs nothing.
func _comes(sort: StringName, at: Vector3, seconds: float, counts_for: StringName) -> KitUnit:
	var summon: SummonKit = run.summon()
	var unit: KitUnit = run.add_unit(sort, SummonKit.UNITS[sort], run.open_near(run.within_map(at, 1.0)), seconds)
	unit.is_free = true
	unit.road = -1
	unit.worth_as = counts_for
	unit.max_hp *= summon.power()
	unit.hp = unit.max_hp
	unit.face = run.camera().yaw
	unit.order(unit.global_position, 0.0)
	run.hits.comes(unit.global_position, summon.color())
	return unit
