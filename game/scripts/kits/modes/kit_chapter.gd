class_name KitChapter
extends RefCounted
## One chapter of the campaign (P2-176, spec v2.87): a station of his on Braize, or one of
## the older Desolations on Roshar between them. He has all his kits from the first minute,
## with everything he has bought for them (KitTree). Three things in it give him a point,
## each of them once: the first quiet spell, the first Fortress and the Thunderclast. What
## he has earned stays his even if the Well closes, and he can spend it then and there.
##
## KitStory makes one as such a run begins (story.chapter, null everywhere else).

## Another point is his.
signal earned(bit: int)

var run: KitRun
var story: KitStory
var id: StringName
## What it had given him before this run, and what this run has added.
var before: int = 0
var fresh: int = 0
## He hasn't been asked about his newest point yet.
var asks: bool = false
## Points he had as it began: how hard it is goes by them, whatever he earns here.
var points: int = 0
## Twice as many of them come, as he has set it on the map (P2-184).
var twice: bool = false

var _spells: int = 0
var _was_spell: bool = false
## Steps up for the memories he has given up, by kit.
var _steps: Dictionary[StringName, int] = {}


func _init(of: KitStory) -> void:
	story = of
	run = of.run
	id = story.station.id
	before = KitTree.bits_of(id)
	points = KitTree.points_all()
	twice = Meta.state().twice and KitTree.tuning.twice > 1.0
	run.outpost_fell.connect(_on_outpost_fell)


func let_go() -> void:
	if run.outpost_fell.is_connected(_on_outpost_fell):
		run.outpost_fell.disconnect(_on_outpost_fell)


static func is_roshar(chapter: StringName) -> bool:
	return KitTree.tuning.roshar.has(chapter)


## The one he likes best, where a chapter has none of its own: most points, and the one he
## had in his hand last if there are two.
static func first_kit(has: Array[StringName], last: StringName = &"") -> StringName:
	var best: StringName = last if has.has(last) else &""
	for kit in has:
		if best == &"" or KitTree.spent(kit) > KitTree.spent(best):
			best = kit
	return best if best != &"" else &"meteor"


## What he has bought goes into his kits. Memories he gave up count as before.
func give() -> void:
	for kit in run.kits:
		if kit.owned:
			_steps[kit.id] = KitTalk.steps_of(kit.id)
			KitTree.give(kit, _steps[kit.id])


## He has bought something in the middle of it.
func give_more() -> void:
	for kit in run.kits:
		if not kit.owned:
			continue
		var steps: int = kit.step
		var ways: Array[StringName] = kit.ways.duplicate()
		for ability in KitTree.give(kit, _steps.get(kit.id, 0)):
			Meta.state().know_kit_hint(StringName("has." + KitTree.key(kit.id, ability)))
			run.progress.learned.emit(kit, ability)
		for way in kit.ways:
			if not ways.has(way):
				run.progress.knew_way = way
				run.progress.knew.emit(kit)
		if kit.step > steps:
			run.progress.stepped.emit(kit)


func tick() -> void:
	var spell: bool = run.progress.in_spell()
	if spell and not _was_spell:
		_spells += 1
		earn(KitTree.Point.QUIET)
		if _spells >= KitTree.tuning.second_spell:
			earn(KitTree.Point.FORTRESS)
	_was_spell = spell


func _on_outpost_fell(_stone: KitFoeStone) -> void:
	earn(KitTree.Point.FORTRESS)


func earn(bit: int) -> void:
	if (before | fresh) & bit:
		return
	fresh |= bit
	Meta.state().earn_point(id, bit)
	asks = true
	earned.emit(bit)


## The run is over.
func over(held: bool) -> void:
	if not held:
		return
	for bit: int in [KitTree.Point.QUIET, KitTree.Point.FORTRESS, KitTree.Point.HELD]:
		earn(bit)
	if story.is_again():
		earn(KitTree.Point.AGAIN)
	if twice:
		earn(KitTree.Point.TWICE)


## Points this run gave him.
func many() -> int:
	return KitTree.bits_in(id).filter(func(bit: int) -> bool: return fresh & bit > 0).size()


# --- how hard it is ----------------------------------------------------------------

func _of(list: PackedFloat32Array) -> float:
	var at: int = KitTree.tuning.roshar.find(id)
	return list[at] if at >= 0 else 1.0


func crowd() -> float:
	return _of(KitTree.tuning.roshar_crowd) * (1.0 + KitTree.tuning.crowd_a_point * points) * (KitTree.tuning.twice if twice else 1.0)


func tougher() -> float:
	return _of(KitTree.tuning.roshar_tougher) * (1.0 + KitTree.tuning.tougher_a_point * points)


func stones() -> float:
	return _of(KitTree.tuning.roshar_stones) * (1.0 + KitTree.tuning.stones_a_point * points) * (KitTree.tuning.twice_stones if twice else 1.0)
