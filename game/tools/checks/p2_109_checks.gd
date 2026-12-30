extends "res://tools/checks/p2_41_base.gd"
## P2-109 (spec v2.23): what the next two strangers saw in pictures of a first
## run. Who gets between him and the eye doesn't hide him, from far off his face
## shows where he is, a blow is red at the edges and nowhere else, what to do
## about a Duelist, his speed in one place, one voice at a time about a
## Thunderclast that gets up, ground that is open looks like a hole. And of the
## two talks they are at one is something he can give up, the other isn't. He
## never hangs on the edge of a stone.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_109_checks.gd

const STATIONS := "res://data/map/kits/stations/%s.tres"

var hud: KitHud
var talks: Array[StringName] = []


func _run() -> void:
	await _check_edges()
	await _check_before_him()
	await _check_rubble()
	await _check_far_off()
	await _check_hurt()
	await _check_words()
	await _check_gets_up()
	await _check_hole()
	await _check_talks()
	await _check_fewer()
	print("\nMANUAL  A brute between the camera and Taln, and the map from high up with his face on it, in a window.")


func _begin(everything: bool = true) -> void:
	await _fresh(&"meteor", everything)
	root.size = Vector2i(1280, 720)
	hud = run.get_node(^"KitHud")
	await _ticks(4)


func _at(id: StringName) -> void:
	var station: KitStation = load(STATIONS % id)
	paused = false
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	run = (load(KitMapLayout.scene_of(station.map)) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	Cycle.director().next_seed = 109
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	talks.clear()
	run.story.talk.began.connect(func(what: StringName, _index: int) -> void: talks.append(what))
	run.story.begin(station)
	hud = run.get_node(^"KitHud")
	await _ticks(6)
	_quiet(taln.home)


## Down on the edge of a stone, too far out to stand on it: he hung there for good.
func _check_edges() -> void:
	await _begin()
	var stones: Array[Node3D] = [run.breaker, run.outposts[0]]
	for one: KitStone in run.get_node(^"Map").get_children().slice(0, 4):
		stones.append(one)
	var hangs: Array[String] = []
	var longest: float = 0.0
	for stone in stones:
		for way: Vector3 in [Vector3.BACK, Vector3.RIGHT]:
			for share: float in [0.65, 0.8]:
				_quiet()
				var one: KitStone = stone as KitStone
				var half: float = ((stone as KitFoeStone)._shape.shape as CylinderShape3D).radius if one == null else (one.radius if one.radius > 0.0 else absf(one.size.dot(way)) * 0.5)
				var high: float = (stone as KitFoeStone).height if one == null else one.global_position.y + one.size.y
				taln.global_position = Vector3(stone.global_position.x, high + 3.0, stone.global_position.z) + way * (half + 0.5 * share)
				taln.state = KitTaln.State.AIR
				taln.velocity = Vector3.ZERO
				var ticks: int = 0
				while taln.state == KitTaln.State.AIR and ticks < 180:
					await physics_frame
					ticks += 1
				longest = maxf(longest, ticks / 60.0)
				if taln.state == KitTaln.State.AIR:
					hangs.append("%s at %.2f" % [stone.name, share])
	_check("Edges: he slides off the edge of everything that stands there", hangs.is_empty(), "longest %.1f s; %s" % [longest, ", ".join(hangs).left(200)])


func _check_before_him() -> void:
	await _begin()
	var figures: KitFigures = run.figures
	var eye: Vector3 = camera.view_camera().global_position
	var way: Vector3 = Vector3(eye.x - taln.global_position.x, 0.0, eye.z - taln.global_position.z).normalized()
	_check("Before him: nobody there, he is drawn where he stands", figures.ahead_of(eye) == 0.0, "%.1f" % figures.ahead_of(eye))
	var slot: int = _put(run.brute, taln.global_position + way * 2.0)
	await _ticks(2)
	var ahead: float = figures.ahead_of(eye)
	_check("Before him: a brute between him and the eye, and he is drawn before it", ahead > 2.0 and ahead < taln.global_position.distance_to(eye), "%.1f m" % ahead)
	await process_frame
	await process_frame
	_check("Before him: the picture knows", absf(figures.material.get_shader_parameter("him_ahead") - ahead) < 0.3, str(figures.material.get_shader_parameter("him_ahead")))
	swarm.kill_in_radius(swarm.get_enemy_position(slot), 1.0, 999.0)
	await _ticks(2)
	_put(run.brute, taln.global_position - way * 2.0)
	_put(run.brute, taln.global_position + way * 2.0 + Vector3(way.z, 0.0, -way.x) * 3.0)
	await _ticks(2)
	_check("Before him: behind him or beside him it is in nobody's way", figures.ahead_of(eye) == 0.0, "%.1f" % figures.ahead_of(eye))
	_quiet()
	run.add_unit(&"guard", KitRun.GUARD, taln.global_position + way * 2.0)
	await _ticks(2)
	_check("Before him: one of his own is treated the same", figures.ahead_of(eye) > 1.5, "%.1f" % figures.ahead_of(eye))


## A Fortress that is down keeps the camera off no more, so what is left of it
## goes where it is in the way. While it stands all of it is there.
func _check_rubble() -> void:
	await _begin()
	var stone: KitFoeStone = run.outposts[0]
	var fort: KitFort = stone.find_children("*", "KitFort", true, false)[0]
	var before: float = fort.stone_look.get_shader_parameter("raised_by_him")
	stone.hurt(99999.0, stone.global_position + Vector3(0.0, 1.0, 3.0))
	await _ticks(3)
	_check("Rubble: it is cut away once it is down, and not before", before == 0.0 and stone.is_down and fort.stone_look.get_shader_parameter("raised_by_him") == KitFoeStone.FORT.stumps_high,
			"%s, %s" % [before, fort.stone_look.get_shader_parameter("raised_by_him")])
	var clast: KitClast = run.breaker.find_children("*", "KitClast", true, false)[0]
	_check("Rubble: an arm of the Thunderclast too", clast.stone_look.get_shader_parameter("raised_by_him") == clast.tuning.cut_high, "")


func _check_far_off() -> void:
	await _begin()
	# From the whole map down to him.
	await _seconds(2.5)
	await process_frame
	var marks: KitEliteMarks = hud._elite_marks
	_check("Far off: from right behind him he needs no mark", not marks.is_him_shown(), "")
	hands.press(&"over")
	await _seconds(1.5)
	await process_frame
	await process_frame
	var far: float = camera.view_camera().global_position.distance_to(taln.global_position)
	var on: Vector2 = camera.view_camera().unproject_position(taln.global_position + Vector3.UP * 2.0)
	_check("Far off: over the map his face stands right over him", far > KitEliteMarks.HIM_FAR and marks.is_him_shown() and marks._him.end.y < on.y
			and absf(marks._him.get_center().x - on.x) < 2.0 and on.y - marks._him.end.y < 20.0, "%.0f m, %s over %s" % [far, marks._him, on])
	_check("Far off: a number that pops up keeps clear of it", marks.boxes().has(marks._him), "")


func _check_hurt() -> void:
	await _begin()
	await process_frame
	_check("Hurt: nothing is red while nobody has struck him", not hud._hurt.visible, "")
	taln.health.damage(6.0, Damage.Type.KINETIC)
	await process_frame
	await process_frame
	var little: float = hud._hurt_much
	await _seconds(KitHud.HURT_STAYS + 0.2)
	_check("Hurt: it is gone within a second", not hud._hurt.visible, "%.2f" % hud._hurt_much)
	taln.health.damage(40.0, Damage.Type.KINETIC)
	await process_frame
	await process_frame
	_check("Hurt: a small blow shows, a hard one more", little > 0.1 and hud._hurt_much > little * 1.5, "%.2f, %.2f" % [little, hud._hurt_much])
	_check("Hurt: only at the edges", hud._hurt.material == hud._hurt_look
			and hud._hurt_look.get_shader_parameter("screen") == hud._root.size, str(hud._hurt_look.get_shader_parameter("screen")))


func _check_words() -> void:
	await _begin()
	var foe: KitFoes.Foe = run.foes.send(KitFoes.DUELIST, taln.global_position + Vector3(0.0, 0.0, -8.0))
	foe.act = KitFoes.Act.STUCK
	_check("Words: a Duelist that is stuck, and what to do now", run.foes.state_text(foe).contains("Hit it"), run.foes.state_text(foe))
	run.watch.stone_is_near = true
	_check("Words: not while the Thunderclast is about to get in", run.foes.state_text(foe).is_empty(), run.foes.state_text(foe))
	run.watch.stone_is_near = false
	_check("Words: how fast he is stands at the gauge and not beside his kit as well", run.meteor().count_text().is_empty(), run.meteor().count_text())
	_check("Words: that he fell through hurt him, and he is told", KitText.FELL_THROUGH.contains("hurt"), KitText.FELL_THROUGH)


## A banner, a card and Toa'uma said the same thing at the same moment.
func _check_gets_up() -> void:
	meta.wipe()
	for one: StringName in KitMarch.KITS:
		meta.know_kit_hint(StringName("kit." + one))
	await _at(&"shelf")
	run.breaker.is_shut = false
	run.story.talk._say(&"horse", 0, 0)
	run._rise()
	_check("It gets up: and what they were telling stops there", not run.story.talk.is_talking(), "")
	await _seconds(2.0)
	var first: Array[StringName] = talks.filter(func(name: StringName) -> bool: return name.ends_with("rises"))
	_check("It gets up: the first time a card says so, and nobody else does", first.is_empty() and meta.kit_hints.has(&"walks"), str(talks))
	await _at(&"shelf")
	run.breaker.is_shut = false
	run._rise()
	await _seconds(2.0)
	_check("It gets up: from then on Toa'uma says it", talks.any(func(name: StringName) -> bool: return name.ends_with("rises")), str(talks))


func _check_hole() -> void:
	meta.wipe()
	await _at(&"shelf")
	var story: KitStory = run.story
	story._on_landed_hard(OPEN, 20.0, 0)
	await _ticks(2)
	var look: ShaderMaterial = story.holes[0].ring.material_override
	_check("Hole: no teeth round it, those are theirs", story.has_rule(KitStation.Rule.FOOTING) and look.get_shader_parameter("teeth") in [null, 0.0]
			and look.get_shader_parameter("broken") != null, str(look.get_shader_parameter("teeth")))


## In every state of what they have told, and at every station: one of each kind,
## as long as there is one of each left.
func _check_talks() -> void:
	var talk: KitTalk = run.story.talk
	var bad: Array[String] = []
	var all: Array = KitTalkText.TOPICS.keys().filter(func(id: StringName) -> bool: return not KitTalkText.TOPICS[id].get("past", false))
	for held in 10:
		meta.stations_held.assign(run.story.tuning.stations.slice(0, held).map(func(one: KitStation) -> StringName: return one.id))
		for told in 8:
			meta.talk_told = {}
			for i in all.size():
				if (i + told) % 4 == 0 and KitTalkText.TOPICS[all[i]].from <= held:
					meta.talk_told[all[i]] = 1 + told % 3
			var open: Array[StringName] = talk.open_talks()
			var left: Array = all.filter(func(id: StringName) -> bool:
				return KitTalk.is_left(id) and (KitTalkText.TOPICS[id].from <= held or KitTalkText.TOPICS[id].get("at", &"") == run.story.station.id))
			var kinds: Array = left.map(func(id: StringName) -> bool: return KitTalk._is_memory(id))
			if kinds.has(true) and kinds.has(false) and KitTalk._is_memory(open[0]) == KitTalk._is_memory(open[1]):
				bad.append("%d held, %s" % [held, open])
	_check("Talks: of the two they are at one is something he can give up, the other isn't", bad.is_empty(), "%d: %s" % [bad.size(), ", ".join(bad).left(300)])
	# The other kind, all of it, a piece at a time (P2-114).
	bad.clear()
	meta.talk_told = {}
	meta.stations_held.assign(run.story.tuning.stations.map(func(one: KitStation) -> StringName: return one.id))
	for id: StringName in KitTalkText.memories():
		meta.talk_told[id] = KitTalkText.pieces(id).size()
	var rest: Array = all.filter(func(id: StringName) -> bool: return not KitTalkText.TOPICS[id].has("memory"))
	var order: Array[StringName] = []
	var turn: int = talk.tuning.turn
	# The whole conversation of this run they have had (P2-164): any more come last.
	talk._wholes = talk.tuning.wholes
	while not talk.open_talks().is_empty() and order.size() < 200:
		var now: StringName = talk.open_talks()[0]
		order.append(now)
		var told: int = meta.talk_told.get(now, 0)
		var least: int = rest.filter(func(id: StringName) -> bool: return KitTalk.is_left(id) and (KitTalk.runs_on(now) or not KitTalk.runs_on(id))).map(func(id: StringName) -> int: return meta.talk_told.get(id, 0) / turn).min()
		if told / turn > least and KitTalkText.TOPICS[now].get("at", &"") != run.story.station.id:
			bad.append("%s %d" % [now, told])
		meta.talk_told[now] = told + 1
	var many: int = rest.map(func(id: StringName) -> int: return KitTalkText.pieces(id).size()).reduce(func(a: int, b: int) -> int: return a + b)
	_check("Talks: so many pieces of one, then it is another one's turn, until all of it is told", bad.is_empty() and turn > 1 and order.size() == many, "%d of %d, %s" % [order.size(), many, ", ".join(bad).left(300)])
	var wholes: int = rest.filter(KitTalk.runs_on).size()
	_check("Talks: no second whole one in a run while there is anything else", order.slice(-wholes).all(KitTalk.runs_on) and not order.slice(0, -wholes).any(KitTalk.runs_on), str(order.slice(-wholes - 2)))
	talk._wholes = 0
	_check("Talks: first what belongs to this station", KitTalkText.TOPICS[order[0]].get("at", &"") == run.story.station.id, str(order.slice(0, 3)))
	meta.wipe()


## The Well closed at a station: fewer of them the next time, and he is told.
func _check_fewer() -> void:
	meta.wipe()
	await _at(&"shelf")
	var story: KitStory = run.story
	var ease: float = story.tuning.closed_eases
	var crowd: float = story.crowd()
	var stone: float = story.stones()
	_check("Fewer: nothing is different the first time", story.eased == 1.0 and ease < 1.0 and story.tuning.closed_least < ease, "%.2f, %.2f" % [story.eased, ease])
	run._hurt_well(9999.0)
	await _seconds(4.0)
	var menu: KitMenu = run.get_node(^"KitMenu")
	_check("Fewer: the end screen says so", " ".join(menu.end_lines(Cycle.Outcome.CLOSED)).contains(KitText.END_FEWER) or _on(menu).contains(KitText.END_FEWER), _on(menu))
	menu._held = 0.0
	menu.press(menu.option_texts().find_custom(func(one: String) -> bool: return one.ends_with(KitText.STORY)))
	_check("Fewer: and he can go to the other stations from there (P2-155)", menu.asks == &"story", str(menu.asks))
	await _at(&"shelf")
	story = run.story
	_check("Fewer: of them, and softer stone, at that station", is_equal_approx(story.crowd(), crowd * ease) and is_equal_approx(story.stones(), stone * ease),
			"%.3f of %.3f, %.3f of %.3f" % [story.crowd(), crowd, story.stones(), stone])
	await _seconds(story.tuning.begin_after + 2.0)
	_check("Fewer: and they talk about it", talks.has(&"fewer.begin"), str(talks))
	var path: String = meta.path
	meta.redirect("user://p2_109_other.json")
	meta.redirect(path)
	_check("Fewer: it is in the file", meta.stations_closed.get(&"shelf", 0) == 1, str(meta.stations_closed))
	for i in 9:
		meta.count_closed(&"shelf", false)
	_check("Fewer: never under the least", is_equal_approx(story.eases(&"shelf"), story.tuning.closed_least), "%.2f" % story.eases(&"shelf"))
	_check("Fewer: only where it closed", is_equal_approx(story.eases(&"watch"), 1.0), "%.2f" % story.eases(&"watch"))
	meta.count_closed(&"shelf", true)
	_check("Fewer: once he Held it, as many as before", is_equal_approx(story.eases(&"shelf"), 1.0), "%.2f" % story.eases(&"shelf"))
	meta.wipe()


func _on(menu: KitMenu) -> String:
	var texts: Array = menu.find_children("*", "Label", true, false).map(func(one: Label) -> String: return one.text)
	return " ".join(texts)
