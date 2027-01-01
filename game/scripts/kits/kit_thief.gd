class_name KitThief
extends Node3D
## One of theirs takes one of his plates (P2-163, spec v2.74, not ruled). The first
## elite with hands (KitThiefTuning.names) that strikes him hard tears a plate off him
## and wears it, and Toa'uma calls it after one of the men Taln has told him about. Brought down, it gives the plate back:
## he is as good as new, and takes less from a blow as long as he stays up. If it is
## still there when the run ends, it gets away, and comes back on the next one, tougher,
## with the same name and his plate on (MetaState.thief).
##
## On Braize only, at most one of them at a time, and one theft a run. He himself is
## whole on the next run, as the Art Direction wants it: what stays is on the enemy.
## The run makes this, in no scene.

## It has one now, or has just come with one from another run.
signal took(foe: KitFoes.Foe)
signal came(foe: KitFoes.Foe)
## It is down, and he has it back.
signal gave_back

## Which of what flies off him it is (KitWear.MODELS).
const PIECE := "Off1a"

static var tuning: KitThiefTuning = preload("res://data/tuning/kits/kit_thief_tuning.tres")

var run: KitRun
## Whoever has it now, as long as it is there.
var foe: KitFoes.Foe
## What it is called (a key of KitText.THIEVES), and how many runs it has got out of.
var called: StringName = &""
var times: int = 0
## He wears the plate he took back over the one he has.
var is_plated: bool = false
## How this run went with it: it took one, he took one back, it got away.
var has_taken: bool = false
var has_given: bool = false
var got_away: bool = false

## One from another run that hasn't come yet: {kind, name, times}, or empty.
var _out_there: Dictionary = {}
var _waves: int = 0
## Plates on their way: {node, from, to (a Foe, or null for him), time}.
var _flying: Array[Dictionary] = []
## The one that gets away at the end: {node, card, from, way, time}.
var _leaving: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init(of: KitRun) -> void:
	run = of
	name = "KitThief"
	run.taln().struck.connect(_on_struck)
	run.taln().went_down.connect(_put_off)
	run.foes.gone.connect(_on_gone)
	run.began.connect(func(_first: StringName, _everything: bool) -> void: begin())


## Whether it is so here: he has no plates to spare on Roshar, and practice is no run.
func is_on() -> bool:
	return tuning.on and run.layout.goal == KitMapLayout.Goal.WELL and not (run.practice.on or run.cycle != null or run.story.is_past() or run.story.is_quiet())


## Whether what happens here goes on in the next run.
func keeps() -> bool:
	return is_on() and not run.story.is_trying


func begin() -> void:
	clear()
	_rng.seed = Cycle.director().seed_for("thief")
	if keeps():
		_out_there = Meta.state().thief.duplicate()


func clear() -> void:
	foe = null
	called = &""
	times = 0
	has_taken = false
	has_given = false
	got_away = false
	_out_there = {}
	_waves = 0
	_put_off()
	for one in _flying:
		(one.node as Node).queue_free()
	_flying.clear()
	if not _leaving.is_empty():
		(_leaving.node as Node).queue_free()
		_leaving = {}


# --- what it is called -----------------------------------------------------------

## Where nothing has a name there it is only one of them.
func who() -> String:
	return KitText.THIEVES[called] if called != &"" and not run.story.has_rule(KitStation.Rule.NAMES) else KitText.THIEF


## What the pause says about it, or nothing.
func told() -> String:
	if foe and foe.wears:
		return KitText.HERE_THIEF % who()
	if _out_there.is_empty():
		return ""
	return KitText.HERE_THIEF_WAITS % (KitText.THIEF if run.story.has_rule(KitStation.Rule.NAMES) else KitText.THIEVES[StringName(_out_there.name)])


## The name of this one, or nothing if it isn't the one with the plate.
func name_of(one: KitFoes.Foe) -> String:
	return KitText.THIEVES[called] if one == foe and called != &"" else ""


# --- it takes one ----------------------------------------------------------------

func _on_struck(amount: float, _from: Vector3) -> void:
	var by: StringName = run.taln().struck_by
	if not is_on() or run.over or has_taken or foe or not _out_there.is_empty() or amount < tuning.least or not tuning.names.has(by):
		return
	var near: Array[KitFoes.Foe] = run.foes.nearest_of(by)
	if near.is_empty():
		return
	has_taken = true
	foe = near[0]
	times = 0
	called = _pick_name(by)
	run.wear.takes_one()
	_fly(run.taln().global_position + Vector3.UP * 1.4, foe)
	run.sounds.play(&"unplate", foe.at)


## Not the one before.
func _pick_name(kind: StringName) -> StringName:
	var all: PackedStringArray = tuning.names[kind]
	var free: Array = Array(all).filter(func(one: String) -> bool: return StringName(one) != Meta.state().thief_last)
	return StringName(free[_rng.randi() % free.size()])


func _fly(from: Vector3, to: KitFoes.Foe) -> void:
	var model: Node3D = KitWear.MODELS.instantiate()
	var mesh: Mesh = (model.get_node(PIECE) as MeshInstance3D).mesh
	model.free()
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ink: Color = (mesh.surface_get_material(0) as BaseMaterial3D).albedo_color
	node.material_override = KitLook.stone(ink, ink, KitWear.tuning.shows)
	add_child(node)
	node.global_position = from
	_flying.append({"node": node, "from": from, "to": to, "time": 0.0})


## It has it on: from here it looks and is called like it.
func _wears(one: KitFoes.Foe) -> void:
	one.wears = true
	run.foes.dress(one)
	run.fx.ring(one.at, one.type.radius * 2.5, KitLook.PALETTE.color(&"agony_light"), 0.4)
	run.sounds.play(&"clink", one.at)


# --- it comes back ---------------------------------------------------------------

## With a wave: from where the road that isn't so busy comes from.
func send_wave(at: Vector3, tougher: float) -> void:
	_waves += 1
	if _out_there.is_empty() or not is_on() or _waves < tuning.with_wave:
		return
	var kind: StringName = _out_there.kind
	# Who has only one kit can't change it for the Student.
	if kind == KitFoes.STUDENT.id and run.owned_kits().size() < 2:
		return
	var many: int = _out_there.times
	foe = run.foes.send(KitFoes.ELITES[kind], at + Vector3.FORWARD * 3.0, tougher * (1.0 + tuning.tougher_each * mini(many, tuning.times_most)))
	if foe == null:
		return
	called = _out_there.name
	times = many
	_out_there = {}
	foe.hurry = tuning.hurry
	foe.wears = true
	run.foes.dress(foe)
	run.foes.knows(foe)
	run.warn(KitText.THIEF_BACK % who())
	run.sounds.tell(&"warns")
	_say(KitTalk.THIEF_BACK)
	came.emit(foe)


func _say(pool: StringName) -> void:
	run.story.talk.fills["name"] = KitText.THIEVES[called]
	run.story.talk.call_out(pool)


# --- it is down ------------------------------------------------------------------

## All of them are gone at once (KitFinal): he has his plate back.
func drops() -> void:
	if foe and run.foes.is_there(foe):
		_on_gone(foe, true)


func _on_gone(one: KitFoes.Foe, rewarded: bool) -> void:
	if one != foe:
		return
	foe = null
	if run.over:
		return
	run.settle(KitText.THIEF_TOOK % who())
	run.settle(KitText.THIEF_BACK % who())
	if not rewarded:
		return
	for plate in _flying:
		if plate.to == one:
			# It never got it on.
			plate.from = (plate.node as Node3D).global_position
			plate.to = null
			plate.time = 0.0
			return
	_fly(one.at + Vector3.UP * one.type.body_height * 0.7, null)
	run.sounds.play(&"plate_off", one.at)


## He has it on over the other one.
func _put_on() -> void:
	has_given = true
	if not run.taln().is_up() or run.over:
		return
	is_plated = true
	var him: KitTaln = run.taln()
	him.health.heal(him.tuning.max_health)
	him.health.set_damage_mult(&"plate", tuning.takes)
	run.wear.put_on()
	run.fx.ring(him.global_position, 2.6, KitLook.PALETTE.color(&"agony_light"), 0.5)
	run.sounds.tell(&"gift")
	run.say(KitText.PLATE_BACK)
	_say(KitTalk.THIEF_DOWN)
	gave_back.emit()


func _put_off() -> void:
	is_plated = false
	run.taln().health.clear_damage_mult(&"plate")


# --- the end of a run ------------------------------------------------------------

## Before everybody else there bursts.
func finish(held: bool) -> void:
	got_away = foe != null and run.foes.is_there(foe)
	if got_away:
		run.settle(KitText.THIEF_TOOK % who())
		run.settle(KitText.THIEF_BACK % who())
		if held:
			run.say(KitText.END_THIEF % who())
			_leave()
	if not keeps():
		return
	if got_away:
		Meta.state().set_thief({"kind": String(foe.type.id), "name": String(called), "times": times + 1}, called)
	elif _out_there.is_empty() and called != &"":
		Meta.state().set_thief({}, called)


## One leap, away from him, and it isn't seen again.
func _leave() -> void:
	if run.figures.pictures == null:
		return
	var away: Vector3 = (foe.at - run.taln().global_position) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	var node := Node3D.new()
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
	node.global_position = foe.at
	var card := FigureCard.new()
	card.set_up(run.figures.pictures, run.foes.body_of(foe))
	card.face = KitTaln.bearing_of(away)
	node.add_child(card)
	_leaving = {"node": node, "card": card, "from": foe.at, "way": away, "time": 0.0}


# --- every picture ---------------------------------------------------------------

func _process(delta: float) -> void:
	for one: Dictionary in _flying.duplicate():
		_move(one, delta)
	if not _leaving.is_empty():
		# The world is slow by then, and the end screen comes soon.
		_leap(KitClock.real_delta(delta))


func _move(one: Dictionary, delta: float) -> void:
	one.time += delta
	var share: float = minf(one.time / tuning.flies, 1.0)
	var to: KitFoes.Foe = one.to
	var goal: Vector3 = KitLook.seen(run.taln()) + Vector3.UP * 1.3
	if to:
		goal = run.foes.seen(to) + Vector3.UP * to.type.body_height * 0.6
	var node: Node3D = one.node
	node.global_position = (one.from as Vector3).lerp(goal, share) + Vector3.UP * sin(share * PI) * tuning.flies_high
	node.rotation = Vector3(1.0, 0.6, 0.3) * one.time * KitWear.tuning.turns
	if share < 1.0:
		return
	_flying.erase(one)
	node.queue_free()
	if to == null:
		_put_on()
	elif run.foes.is_there(to):
		_wears(to)
		run.warn(KitText.THIEF_TOOK % who())
		_say(KitTalk.THIEF_TOOK)
		took.emit(to)


func _leap(delta: float) -> void:
	_leaving.time += delta
	var node: Node3D = _leaving.node
	var card: FigureCard = _leaving.card
	var since: float = _leaving.time - tuning.ducks
	var share: float = clampf(since / tuning.leaps_for, 0.0, 1.0)
	var doing: StringName = &"ducks" if since < 0.0 else &"leaps"
	card.take(doing, KitFigures.DUCKS if since < 0.0 else KitFigures.LEAPS, 0.1)
	node.global_position = (_leaving.from as Vector3) + (_leaving.way as Vector3) * tuning.leaps_far * share \
			+ Vector3.UP * sin(share * PI * 0.5) * tuning.leaps_high
	card.show_now(delta)
	if share >= 1.0:
		node.queue_free()
		_leaving = {}


## Whether it can still be seen getting away.
func is_leaving() -> bool:
	return not _leaving.is_empty()


## Where a report or the bot asks how it stands.
func state() -> String:
	if got_away:
		return "away"
	if foe:
		return "has"
	return "back" if has_given else "waits" if not _out_there.is_empty() else ""
