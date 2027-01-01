extends "res://tools/checks/p2_41_base.gd"
## P2-97 (spec v2.11): what three strangers didn't understand in pictures of a
## first run: that the Well is what counts and how near the Thunderclast is to
## it, that his Health comes back, his two ways out, what the small map shows,
## which of what they say he needs to hear, where the ground breaks, and who got
## in when the Well is dark. The start and the end screen beside the place are in
## p2_96.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_97_checks.gd

const STATIONS := "res://data/map/kits/stations/%s.tres"

var hud: KitHud
var near: int = 0
var talks: Array[StringName] = []


func _run() -> void:
	_check_words()
	await _check_first_cards()
	await _check_thunderclast_near()
	await _check_near_on_screen()
	await _check_who_got_in()
	await _check_health()
	await _check_ways_out()
	await _check_map()
	await _check_talk()
	await _check_last_words()
	await _check_hole()
	await _check_stations_screen()
	await _check_speed_card()
	await _check_rings_card()
	await _check_walks_card()
	await _check_order()
	await _check_cards_of_another_kit()
	await _check_what_was_said()
	await _check_elite_marks()
	await _check_warnings()
	print("\nMANUAL  A first run at The Shelf from the start screen to the end screen, in a window.")


func _begin(everything: bool = true) -> void:
	await _fresh(&"meteor", everything)
	_listen()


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
	Cycle.director().next_seed = 97
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(station)
	await _ticks(6)
	_quiet(taln.home)
	_listen()
	run.story.talk.began.connect(func(what: StringName, _index: int) -> void: talks.append(what))


func _listen() -> void:
	hud = run.get_node(^"KitHud")
	root.size = Vector2i(1280, 720)
	near = 0
	talks.clear()
	run.watch.stone_came_near.connect(func() -> void: near += 1)


## The Thunderclast walks, so many metres before the Well, and doesn't get on.
func _walks_at(left: float) -> void:
	run.breaker.is_shut = false
	if not run.breaker_walks:
		run._rise()
	run.breaker.global_position = run.well_at() + Vector3(0.0, 0.0, -(left + KitRun.STONE_IN))


## What is on a card now, and what comes after it.
func _titles() -> Array:
	return ([hud._card_name.text] if hud._card.visible else []) + hud._cards.map(func(one: Array) -> String: return one[0])


func _icon_of(facts: Array[Array], text: String) -> StringName:
	for one in facts:
		if one[1] == text:
			return one[0]
	return &""


func _check_words() -> void:
	var missing: Array[StringName] = []
	for icon: StringName in [&"they", &"shut", &"health", &"well", &"leap", &"drop", &"under"]:
		if not KitIcons.has(icon):
			missing.append(icon)
	_check("Words: there is a picture for each of these", missing.is_empty(), "%s" % [missing])
	_check("Words: each of his ways out has a name", [&"leap", &"drop", &"under"].all(func(way: StringName) -> bool: return not KitText.WAYS_OUT.get(way, "").is_empty()), "%s" % KitText.WAYS_OUT)
	var few: Array[StringName] = []
	for pool: StringName in [KitTalk.STONE_NEAR, KitTalk.HAND_NEAR, KitTalk.STONE_THERE, KitTalk.STONE_TROD, KitTalk.STONE_IN]:
		if KitTalkText.pieces(pool).size() < 3:
			few.append(pool)
	_check("Words: they have something to say about the Thunderclast at the Well", few.is_empty(), "%s" % [few])
	var legs: Array = (KitTalkText.pieces(KitTalk.HAND_NEAR) + KitTalkText.pieces(KitTalk.STONE_THERE) + KitTalkText.pieces(KitTalk.STONE_IN)).filter(func(piece: Array) -> bool:
		return piece.any(func(line: Array) -> bool:
			var text: String = (line[1] as String).to_lower()
			return ["leg", "foot", "step", "trod", "walk"].any(func(word: String) -> bool: return text.contains(word))))
	_check("Words: nobody speaks of legs where it has none", legs.is_empty(), "%s" % [legs])


## What is about to hurt him has a place, an edge and a picture of its own, and
## nothing he did well is said over it (P2-106).
func _check_warnings() -> void:
	await _begin()
	run.warn(KitText.BREAKER_ROSE)
	run.say(KitText.IN_TIME)
	await _ticks(3)
	await process_frame
	await process_frame
	var plate: Rect2 = hud._warning.get_global_rect()
	_check("Warnings: it stays there while something else is said, and that is said under it", hud._warning.visible and hud._warning_text.text == KitText.BREAKER_ROSE
			and hud._line.text == KitText.IN_TIME and hud._line.get_global_rect().position.y >= plate.end.y, "%s, %s" % [plate, hud._line.get_global_rect()])
	_check("Warnings: it is in the middle, and nothing that pops up in the world goes over it", absf(plate.get_center().x - hud._root.get_global_rect().get_center().x) < 2.0 and hud.taken.has(plate), "%s" % plate)
	run.combos[&"splash"] = 1
	run.combo(&"splash", run.taln().global_position, 0.0)
	_check("Warnings: the name of what he did well waits for another time", hud._line.text == KitText.IN_TIME, hud._line.text)
	run.story.spoke.emit(KitTalkText.TOAUMA, "It gets up.")
	await _ticks(3)
	await process_frame
	await process_frame
	_check("Warnings: what they say doesn't stand on it", hud._talk.visible and not hud._talk.get_global_rect().intersects(hud._warning.get_global_rect()), "%s, %s" % [hud._talk.get_global_rect(), hud._warning.get_global_rect()])
	await _ticks(int(KitHud.WARN_SECONDS * 60.0) + 10)
	await process_frame
	_check("Warnings: then it goes", not hud._warning.visible, "%.1f" % hud._warning_left)
	run.combo(&"splash", run.taln().global_position, 0.0)
	var named: bool = hud._line.text == KitText.COMBOS[&"splash"][0] and hud._line_left > KitHud.WARN_GOES
	run.warn(KitText.STORM_COMES)
	_check("Warnings: it is said again, and goes if he is warned", named and hud._line_left <= KitHud.WARN_GOES, "%.1f" % hud._line_left)
	run.warn(KitText.STORM_COMES)
	hud.reset()
	_check("Warnings: a new run has none", not hud._warning.visible, "")
	run.outposts[0].hurt(99999.0, run.outposts[0].global_position)
	await _ticks(5)
	await process_frame
	var broken: Dictionary = hud._bars[run.layout.roads[run.outposts[0].road].id]
	var whole: Dictionary = hud._bars[run.layout.roads[run.outposts[1].road].id]
	_check("Fortresses: a broken one is crossed out in the top row, and he can still see it", (broken.icon as KitIcon).crossed and (broken.cell as Control).modulate.a > 0.5
			and not (whole.icon as KitIcon).crossed, "%.1f" % (broken.cell as Control).modulate.a)


## The first card of all is the Well, then the button that he plays Meteor by.
func _check_first_cards() -> void:
	meta.wipe()
	await _begin(false)
	var titles: Array = _titles()
	_check("Cards: the first card he ever sees is about the Well", titles.size() >= 3 and titles[0] == KitText.WELL_CARD[0], "%s" % [titles])
	_check("Cards: then Meteor's Throw, then his weapon", titles.size() >= 3 and (titles[1] as String).contains(KitText.of(&"meteor", &"right")[0])
			and (titles[2] as String).contains(KitText.of(&"meteor", &"left")[0]), "%s" % [titles])
	await _begin(false)
	_check("Cards: the Well's comes once", not _titles().has(KitText.WELL_CARD[0]), "%s" % [_titles()])
	meta.wipe()
	await _fresh(&"plague", false)
	_listen()
	titles = _titles()
	_check("Cards: another kit begins with its first button", titles.size() >= 3 and titles[0] == KitText.WELL_CARD[0] and (titles[1] as String).contains(KitText.of(&"plague", &"left")[0]), "%s" % [titles])
	meta.wipe()
	await _at(&"count")
	_check("Cards: where nobody counts there is none about the Well", not _titles().has(KitText.WELL_CARD[0]), "")


func _check_thunderclast_near() -> void:
	meta.wipe()
	await _begin()
	taln.reset_body(run.well_at() + Vector3(0.0, 0.0, -90.0))
	await _ticks(20)
	_check("Near: while it doesn't walk nobody counts its way", is_inf(run.watch.stone_left) and not run.watch.stone_is_near, "")
	var least: float = run.tuning.watch_stone
	_walks_at(least + 12.0)
	await _ticks(20)
	_check("Near: it walks, and what it has left to go is counted", absf(run.watch.stone_left - least - 12.0) < 2.0 and near == 0 and not run.watch.stone_is_near, "%.1f m" % run.watch.stone_left)
	_check("Near: what he is to do says how far", run.aim_text() == KitText.AIM_WALKS_LEFT % ceili(run.watch.stone_left), run.aim_text())
	_walks_at(least - 5.0)
	await _ticks(20)
	_check("Near: with little left he is told, once", near == 1 and run.watch.stone_is_near, "%d" % near)
	_check("Near: a blow of it would take a third of the Well, and it is where he has to go", run.watch.cost == run.stone_blow() and run.watch.nearest.distance_to(run.breaker.global_position) < 2.0, "%.0f" % run.watch.cost)
	await _ticks(60)
	_check("Near: not again while it is", near == 1, "%d" % near)
	taln.reset_body(run.well_at() + Vector3(0.0, 0.0, -4.0))
	await _ticks(20)
	_check("Near: also where he stands beside it", run.watch.stone_is_near, "")
	run.breaker.is_down = true
	await _ticks(20)
	_check("Near: it is down, and it is over", is_inf(run.watch.stone_left) and not run.watch.stone_is_near and run.watch.cost == 0.0, "%.0f" % run.watch.cost)
	await _at(&"count")
	_walks_at(least - 5.0)
	await _ticks(20)
	_check("Near: where nobody counts he is told, and not how far", run.watch.stone_is_near and near == 1 and run.aim_text() == KitText.AIM_WALKS_NEAR, run.aim_text())
	await _at(&"quiet_field")
	_walks_at(least - 5.0)
	await _ticks(20)
	_check("Near: where nothing warns him he isn't", not run.watch.stone_is_near and near == 0 and run.aim_text() == KitText.AIM_WALKS, run.aim_text())
	var way := KitMarch.new(run.story, KitMarch.fresh(run.story.tuning, 3))
	run.story.march = way
	_check("Near: on the whole way he is told there too", run.story.tells_of_stone() and not run.story.tells_of_well(), "")
	run.story.march = null
	way.free()


func _check_near_on_screen() -> void:
	await _begin()
	await process_frame
	var name_of: Label = hud._bars[&"well"].name
	var before: String = name_of.text
	run.well_health = run.tuning.well_health * 0.12
	await process_frame
	_check("Screen: with little of the Well left it says how much, in red", before == KitText.WELL and name_of.text == KitText.WELL_LOW % 12
			and name_of.get_theme_color(&"font_color").r > name_of.get_theme_color(&"font_color").b + 0.2, "%s, %s" % [before, name_of.text])
	run.well_health = run.tuning.well_health
	await process_frame
	_check("Screen: and with more of it only its name", name_of.text == KitText.WELL, name_of.text)
	var plain: Color = hud._aim.get_theme_color(&"font_color")
	_check("Screen: nothing blinks before", plain == KitHud.TEXT and (hud._bars[&"well"].icon as KitIcon).modulate == Color.WHITE, "")
	_walks_at(run.tuning.watch_stone - 8.0)
	await _ticks(20)
	var red: bool = false
	var beats: bool = false
	for i in 40:
		await process_frame
		red = red or hud._aim.get_theme_color(&"font_color").r > hud._aim.get_theme_color(&"font_color").b + 0.2
		beats = beats or (hud._bars[&"well"].icon as KitIcon).modulate != Color.WHITE
	_check("Screen: with the Thunderclast near the Well, what he is to do is red and the Well's picture beats", red and beats, "")
	var bar: Dictionary = hud._bars[&"well"]
	_check("Screen: a blow's worth of the Well's bar is about to go", hud._risk.visible and absf(hud._risk.size.x - bar.wide * run.stone_blow() / run.tuning.well_health) < 1.0, "%.0f of %.0f" % [hud._risk.size.x, bar.wide])
	await _begin()
	await process_frame
	var locks: Array = hud._bars.values().filter(func(one: Dictionary) -> bool: return one.has("lock") and (one.lock as Control).visible)
	_check("Screen: whoever can't be hurt yet has a lock at the name", locks.size() == run.all_stones().filter(func(stone: KitFoeStone) -> bool: return stone.is_shut).size() and not locks.is_empty(), "%d" % locks.size())


## The end screen says who made it dark.
func _check_who_got_in() -> void:
	var menu: KitMenu
	await _begin()
	menu = run.get_node(^"KitMenu")
	_walks_at(-1.0)
	run.well_health = run.stone_blow()
	run.breaker_at_well()
	await _seconds(run.tuning.stone_first_blow + 0.1)
	await _ticks(2)
	var facts: Array[Array] = menu.end_facts()
	_check("End: the Thunderclast got in, and it says so with its picture", run.stone_got_in and _icon_of(facts, KitText.END_STONE_IN) == run.breaker.icon(), "%s" % [facts])
	var well: Array = facts.filter(func(one: Array) -> bool: return (one[1] as String).begins_with("Well at"))
	_check("Why: how much of its Health it had left (P2-157)", menu.why_closed() == KitText.WHY_STONE % 100, menu.why_closed())
	_check("End: nobody says that the Well is at nothing", well.is_empty(), "%s" % [well])
	await _begin()
	menu = run.get_node(^"KitMenu")
	run.well_health = run.toll_of(run.walker) * 2.5
	taln.global_position = run.open_near(run.well_at() + Vector3(0.0, 0.0, -9.0))
	for i in 3:
		swarm.spawn(run.walker, run.well_at() + Vector3(1.0 + i * 0.6, 0.0, 0.0), 1.0, 1.0)
	await _ticks(8)
	facts = menu.end_facts()
	_check("End: they got in one by one, and it says how many", run.well_health <= 0.0 and not run.stone_got_in and _icon_of(facts, KitText.END_GOT_IN % 3) == &"they", "%s" % [facts])
	_check("Why: he stood beside it, so nobody tells him where he was", menu.why_closed() == "", menu.why_closed())
	for where: Array in [[false, false, "far, with Meteor"], [true, false, "far, with an army as well"], [false, true, "down"]]:
		await _begin()
		menu = run.get_node(^"KitMenu")
		run.summon().owned = where[0]
		run.earth().owned = where[0]
		run.well_health = run.toll_of(run.walker) * 2.5
		taln.global_position = run.open_near(run.well_at() + Vector3(0.0, 0.0, -run.tuning.watch_far - 12.0))
		await _ticks(2)
		if where[1]:
			taln.health.damage(9999.0, Damage.Type.KINETIC, true)
			await _ticks(2)
		for i in 3:
			swarm.spawn(run.walker, run.well_at() + Vector3(1.0 + i * 0.6, 0.0, 0.0), 1.0, 1.0)
		await _ticks(8)
		var why: String = menu.why_closed()
		var wants: String = KitText.WHY_DOWN % [3, 3] if where[1] else KitText.WHY_FAR % [3, 3] + " " + KitText.with_buttons(KitText.GUARDS[&"summon" if where[0] else &"meteor"])
		_check("Why: %s" % where[2], run.over and why == wants and not why.contains("{"), why)
	await _begin()
	menu = run.get_node(^"KitMenu")
	run._end(Cycle.Outcome.HELD)
	facts = menu.end_facts()
	_check("End: a run he Holds says how much of the Well there is and nothing of the kind", facts.any(func(one: Array) -> bool: return (one[1] as String).begins_with("Well at"))
			and not facts.any(func(one: Array) -> bool: return one[0] == &"they"), "%s" % [facts])
	paused = false


func _check_health() -> void:
	meta.wipe()
	await _begin()
	meta.know_kit_hint(&"well")
	await process_frame
	_check("Health: whole, nothing shines", not hud._mends.visible and not taln.is_mending(), "")
	taln.health.damage(taln.health.current * (1.0 - KitHud.HEALTH_LOW) * 0.5, Damage.Type.KINETIC)
	await _ticks(4)
	await process_frame
	_check("Health: just struck, nothing comes back", not taln.is_mending() and not hud._mends.visible and not _titles().has(KitText.HEALTH_CARD[0]), "%.0f" % taln.health.current)
	await _seconds(taln.body.mend_delay + 0.3)
	await process_frame
	_check("Health: it comes back, and its end shines while it does", taln.is_mending() and hud._mends.visible
			and absf(hud._mends.position.x + hud._mends.size.x - 2.0 - (hud._health.fill as ColorRect).size.x) < 1.5, "%.1f" % hud._mends.position.x)
	taln.health.damage(taln.health.current - taln.health.tuning.max_health * (KitHud.HEALTH_LOW - 0.1), Damage.Type.KINETIC)
	await _ticks(2)
	await process_frame
	await process_frame
	var shown: Array = _titles().filter(func(title: String) -> bool: return title == KitText.HEALTH_CARD[0])
	_check("Health: the first time little is left a card says how it comes back", shown.size() == 1, "%s" % [_titles()])
	await _begin()
	taln.health.damage(taln.health.current * 0.8, Damage.Type.KINETIC)
	await _ticks(4)
	await process_frame
	_check("Health: once and never again", not _titles().has(KitText.HEALTH_CARD[0]), "")


func _check_ways_out() -> void:
	await _begin()
	await _ticks(2)
	await process_frame
	var names: Array = [&"space", &"under"].map(func(button: StringName) -> String: return (hud._ways_out[button].name as Label).text)
	_check("Ways out: on the ground they are called Leap and Under", names == [KitText.WAYS_OUT[&"leap"], KitText.WAYS_OUT[&"under"]], "%s" % [names])
	taln.launch(Vector3(0.0, 16.0, 0.0))
	await _ticks(14)
	await process_frame
	_check("Ways out: in the air the first one is Drop", (hud._ways_out[&"space"].name as Label).text == KitText.WAYS_OUT[(hud._ways_out[&"space"].icon as KitIcon).shown], (hud._ways_out[&"space"].name as Label).text)
	await _at(&"stair")
	await process_frame
	_check("Ways out: where nothing has a name, neither has this", not (hud._ways_out[&"space"].name as Label).visible, "")


## The small map shows the same pictures as the bars.
func _check_map() -> void:
	await _begin()
	var map: Control = hud._map
	var half: Vector2 = KitIcons.texture(run.breaker.icon()).get_size() * 0.5
	var out: Array[String] = []
	for stone in run.all_stones():
		if not KitIcons.has(stone.icon()):
			out.append(String(stone.icon()))
	_check("Map: the Well and every Fortress have a picture there", out.is_empty() and KitIcons.has(KitMenu.GOAL_ICONS[run.layout.goal]) and half.x * 4.0 < map.size.x, "%s" % [out])


func _check_talk() -> void:
	meta.wipe()
	await _at(&"shelf")
	var talk: KitTalk = run.story.talk
	for i in 1200:
		if not talk.is_busy():
			break
		await _ticks(1)
	talks.clear()
	_check("Talk: nothing presses, so there is time for stories", not talk.is_urgent(), "")
	talk._gap = 0.0
	for i in 1200:
		if talk.is_talking() and talk._is_talk():
			break
		await _ticks(1)
	var told: bool = talk.is_talking() and talk._is_talk()
	await process_frame
	_check("Talk: a story has no edge", told and not talk.is_call() and hud._talk_style.border_width_left == 0, "%s" % [talks])
	_walks_at(run.tuning.watch_stone + 40.0)
	await _ticks(4)
	_check("Talk: the Thunderclast walks, and the story stops there", talk.is_urgent() and not (talk.is_talking() and talk._is_talk()), "")
	talks.clear()
	talk._gap = 0.0
	await _seconds(12.0)
	_check("Talk: and no other one begins", not talks.any(func(what: StringName) -> bool: return KitTalkText.TOPICS.has(what)), "%s" % [talks])
	talks.clear()
	_walks_at(run.tuning.watch_stone - 6.0)
	for i in 240:
		_walks_at(run.tuning.watch_stone - 6.0)
		if talks.has(KitTalk.STONE_NEAR):
			break
		await _ticks(1)
	await process_frame
	_check("Talk: near the Well one of them says so", talks.has(KitTalk.STONE_NEAR), "%s" % [talks])
	_check("Talk: and that has an edge", talk.is_call() and hud._talk_style.border_width_left > 0, "")
	_check("Talk: what he can do without isn't such a call", KitTalk.is_remark(KitTalk.PILLAR) and not KitTalk.is_remark(KitTalk.STONE_NEAR) and not KitTalk.is_remark(KitTalk.HAND_NEAR), "")


func _check_last_words() -> void:
	meta.wipe()
	await _at(&"shelf")
	run.stone_got_in = true
	var words: Array = run.story.talk.last_words(false)
	_check("Last words: the Thunderclast got in, and they talk about that", KitTalkText.pieces(KitTalk.STONE_TROD).has(words), "%s" % [words])
	for i in KitTalkText.pieces(KitTalk.STONE_TROD).size() - 1:
		run.story.talk.last_words(false)
	words = run.story.talk.last_words(false)
	_check("Last words: that used up, there is more of it", KitTalkText.pieces(KitTalk.STONE_IN).has(words), "%s" % [words])
	for i in KitTalkText.pieces(KitTalk.STONE_IN).size() - 1:
		run.story.talk.last_words(false)
	words = run.story.talk.last_words(false)
	_check("Last words: and then the station's own", KitTalkText.pieces(&"shelf.closed").has(words), "%s" % [words])
	meta.wipe()
	await _at(&"shelf")
	run.stone_got_in = false
	words = run.story.talk.last_words(false)
	_check("Last words: somebody else got in, the station's own at once", KitTalkText.pieces(&"shelf.closed").has(words), "%s" % [words])
	await _at(&"stair")
	run.stone_got_in = true
	words = run.story.talk.last_words(false)
	_check("Last words: the one from below didn't tread on anything", run.clast_kind() == &"hand" and KitTalkText.pieces(KitTalk.STONE_IN).has(words), "%s" % [words])


## Ground that breaks under him looks like the ground, and breaks before he falls.
func _check_hole() -> void:
	await _at(&"shelf")
	run.story._on_landed_hard(taln.global_position + Vector3(9.0, 0.0, 0.0), 30.0, 0)
	_check("Hole: there is one where he came down", run.story.holes.size() == 1, "%d" % run.story.holes.size())
	if run.story.holes.is_empty():
		return
	var look: ShaderMaterial = run.story.holes[0].ring.material_override
	_check("Hole: none of their light is on it", look.get_shader_parameter("color") != KitLook.foe_light() and look.get_shader_parameter("broken") == 0.0, "%s" % look.get_shader_parameter("color"))
	await _seconds(run.story.station.hole_grace * 0.5)
	var half: float = look.get_shader_parameter("broken")
	await _seconds(run.story.station.hole_grace * 0.5)
	_check("Hole: it cracks until he falls through", half > 0.3 and half < 0.7 and float(look.get_shader_parameter("broken")) > 0.9, "%.2f, %.2f" % [half, look.get_shader_parameter("broken")])


## Nobody new is shown stones and marks that he can't know anything about.
func _check_stations_screen() -> void:
	meta.wipe()
	await _begin()
	var menu: KitMenu = run.get_node(^"KitMenu")
	menu.ask_story()
	await process_frame
	var stones: Callable = func() -> bool: return not menu._column.find_children("*", "", true, false).filter(func(one: Node) -> bool: return one is MemoryStones).is_empty()
	var says: Callable = func(text: String) -> bool: return menu._column.find_children("*", "Label", true, false).any(func(one: Node) -> bool: return (one as Label).text == text)
	_check("Stations: the first time there are no stones and no marks, but a line about what this is", not stones.call() and says.call(KitText.STORY_FIRST) and not says.call(KitText.marks(0)), "")
	menu._shut()
	meta.station_marks = 2
	menu.ask_story()
	await process_frame
	_check("Stations: with a mark on his wall it says so", says.call(KitText.marks(2)) and not says.call(KitText.STORY_FIRST), "")
	menu._shut()
	paused = false


# --- the second round (P2-98, spec v2.12) ----------------------------------------

func _card_up() -> String:
	return hud._card_name.text if hud._card.visible else ""


func _check_speed_card() -> void:
	meta.wipe()
	meta.kit_hints.assign([&"well", &"kit.meteor"])
	await _begin()
	taln.reset_body(Vector3(0.0, 0.0, -20.0))
	await _ticks(6)
	_check("Speed: nothing is said of it before he has kept any", _card_up().is_empty(), _card_up())
	run.meteor().kept_speed.emit()
	await _ticks(3)
	_check("Speed: the first time he keeps his speed a card says what it is for", _card_up() == KitText.SPEED_CARD[0], _card_up())
	var kit: MeteorKit = run.meteor()
	_check("Speed: and what it says is so", is_equal_approx(kit.damage_at(40.0), kit.damage_at(20.0) * 4.0), "%.0f, %.0f" % [kit.damage_at(20.0), kit.damage_at(40.0)])
	kit.kept_speed.emit()
	await _ticks(3)
	_check("Speed: once", not hud._cards.any(func(one: Array) -> bool: return one[0] == KitText.SPEED_CARD[0]), "")


func _check_rings_card() -> void:
	meta.wipe()
	await _begin(false)
	await _seconds(KitHud.CARD_SECONDS + 1.0)
	var before: String = _card_up()
	run.shots.mark_for(taln.global_position + Vector3(20.0, 0.0, 0.0), 4.0, 0.5)
	await _ticks(3)
	_check("Rings: one that he isn't in is no matter", _card_up() == before, _card_up())
	run.shots.mark_for(taln.global_position + Vector3(1.0, 0.0, 0.0), 4.0, 0.5)
	await _ticks(3)
	_check("Rings: in one of theirs he is told at once, before anything else", _card_up() == KitText.RINGS_CARD[0], _card_up())
	await _seconds(KitHud.CARD_SECONDS + 0.4)
	_check("Rings: then the card he still needed is there again", before.contains(KitText.of(&"meteor", &"right")[0]) and _card_up() == before, "%s, %s" % [before, _card_up()])
	run.shots.mark_for(taln.global_position, 4.0, 0.5)
	await _ticks(3)
	_check("Rings: once", _card_up() == before, _card_up())


func _check_walks_card() -> void:
	meta.wipe()
	await _begin()
	run.breaker.is_shut = false
	run._rise()
	await _ticks(3)
	_check("Walks: the first time the Thunderclast goes for the Well he is told what that means", _card_up() == KitText.WALKS_CARD[0], _card_up())
	await _begin()
	run.breaker.is_shut = false
	run._rise()
	await _ticks(3)
	_check("Walks: once", not _titles().has(KitText.WALKS_CARD[0]), "%s" % [_titles()])


## What a station takes comes after his first button: he meets it as soon as he has used that.
func _check_order() -> void:
	meta.wipe()
	await _at(&"shelf")
	var titles: Array = _titles()
	var names: Array = [KitText.WELL_CARD[0], KitText.of(&"meteor", &"right")[0], KitText.station(&"shelf").name, KitText.of(&"meteor", &"left")[0]]
	var right: bool = titles.size() >= 4
	for i in mini(4, titles.size()):
		right = right and (titles[i] as String).contains(names[i])
	_check("Order: the Well, Throw, what The Shelf takes, his weapon", right, "%s" % [titles])


## A card about a button comes while its kit is in his hand (P2-100).
func _check_cards_of_another_kit() -> void:
	print("-- a card about a button of another kit")
	Meta.state().wipe()
	await _begin()
	hud._cards.clear()
	hud._card_left = 0.0
	hud._teaches.clear()
	hud._card.visible = false
	hud._introduce(run.meteor())
	await _ticks(3)
	var first: String = hud._card_name.text
	_check("Another kit: its first button is on a card", hud._card.visible and hud._teaches == [&"meteor", hud._teaches[1]], first)
	hands.take(run.earth())
	await _ticks(3)
	_check("Another kit: he takes the Earthshaper, and nothing about Meteor stays up", not hud._card.visible or hud._teaches.is_empty() or hud._teaches[0] != &"meteor",
			"%s %s" % [hud._card_name.text, hud._teaches])
	hud.card("Something", "Else.", Color.WHITE)
	hud._card_left = 0.0
	await _ticks(3)
	_check("Another kit: what is about no kit comes meanwhile", hud._card.visible and hud._card_name.text == "Something", hud._card_name.text)
	hud._card_left = 0.0
	hands.take(run.meteor())
	await _ticks(3)
	_check("Another kit: with Meteor back in his hand it comes again", hud._card.visible and hud._card_name.text == first, hud._card_name.text)
	# P2-130: "it fights by itself until you take it", and he has it.
	hud._cards.clear()
	hud._teaches.clear()
	hud.card(KitText.NAMES[&"earth"], KitText.KIT_BACK, Color.WHITE, &"", &"earth")
	hud._card.visible = false
	hud._card_left = 0.0
	await _ticks(3)
	_check("A kit that is his again: a card says that it fights by itself", hud._card.visible and hud._card_name.text == KitText.NAMES[&"earth"], hud._card_name.text)
	hands.take(run.earth())
	hud._card_up = KitHud.TEACH_LEAST
	await _seconds(KitHud.TEACH_AFTER + 0.3)
	_check("A kit that is his again: he takes it, and the card goes", not hud._card.visible, hud._card_name.text)
	hud.card(KitText.NAMES[&"earth"], KitText.KIT_BACK, Color.WHITE, &"", &"earth")
	await _ticks(3)
	_check("A kit that is his again: and doesn't come while he has it", not hud._card.visible, hud._card_name.text)


## The small line over what somebody says is only ever of the same talk.
func _check_what_was_said() -> void:
	meta.wipe()
	await _at(&"shelf")
	var talk: KitTalk = run.story.talk
	hud._speaker.text = "Taln"
	hud._spoken.text = "Something from before"
	hud._spoken_left = 2.0
	talk.began.emit(&"bark.rises", 0)
	run.story.spoke.emit(KitTalkText.TALN, "It's getting up again.")
	_check("Before: nothing of another talk stands over a call", hud._before.text.is_empty(), hud._before.text)
	run.story.spoke.emit(KitTalkText.TOAUMA, "It goes to Well!")
	_check("Before: the line before of the same one does", hud._before.text.contains("getting up"), hud._before.text)


func _check_elite_marks() -> void:
	await _begin()
	var marks: KitEliteMarks = hud._elite_marks
	await _ticks(4)
	await process_frame
	_check("Elites: nobody there, no picture", marks._there.is_empty(), "")
	var type: SwarmType = load("res://data/swarm/kits/kit_duelist.tres")
	var ahead: Vector3 = KitTaln.way(camera.yaw)
	var foe: KitFoes.Foe = run.foes.send(type, taln.global_position + ahead * 14.0)
	swarm.slow_enemy(foe.slot, 0.0, 999.0)
	await _ticks(10)
	await process_frame
	await process_frame
	_check("Elites: whoever has a bar has the same picture over the head", marks._there.size() == 1 and marks._there[0][1] == &"kit_duelist", "%d" % marks._there.size())
	if marks._there.is_empty():
		return
	var box: Rect2 = marks.boxes()[0]
	var over: Vector2 = camera.view_camera().unproject_position(foe.at + Vector3.UP * (type.body_height + KitEliteMarks.OVER))
	_check("Elites: it stands over it, or beside whatever is in its way", ((marks._there[0][0] as Vector2).distance_to(over) < 3.0 or hud.taken.any(func(other: Rect2) -> bool: return other.has_point(over)))
			and not hud.taken.any(func(other: Rect2) -> bool: return other.intersects(box)), "%s, %s" % [marks._there[0][0], over])
	_check("Elites: its name stands over that at first", marks.names() == ["Duelist"] and box.size.x > KitEliteMarks.RADIUS * 2.0, "%s" % [marks.names()])
	camera.yaw += PI
	await _ticks(20)
	await process_frame
	_check("Elites: behind him there is none", marks._there.is_empty(), "")
	camera.yaw -= PI
	await _ticks(roundi(KitEliteMarks.NAMED * 60.0) + 20)
	_check("Elites: and goes, the picture stays", marks.names().is_empty() and marks._there.size() == 1, "%s, %d" % [marks.names(), marks._there.size()])
	swarm.strike(foe.slot, 1.0e6, Damage.Type.KINETIC, Vector3.ZERO)
	await _ticks(10)
	# One with a trade has its name as long as the card about its kind is up.
	for i in 2:
		var bearer: KitFoes.Foe = run.foes.send(KitFoes.BEARER, taln.global_position + ahead * (12.0 + i * 5.0))
		swarm.slow_enemy(bearer.slot, 0.0, 999.0)
	_push_card_away()
	hud.card_now(KitText.FOES[KitFoes.BEARER.id][0], "", Color.WHITE, KitFoes.BEARER.id)
	await _ticks(24)
	_check("A new kind: while he reads about it the nearest of them has its name", marks.names() == ["Shieldbearer"] and marks._there.size() == 1, "%s, card %s" % [marks.names(), hud.card_about()])
	_push_card_away()
	await _ticks(12)
	_check("A new kind: not after that", marks.names().is_empty(), "%s" % [marks.names()])
	# At The Unlettered Stair nothing has its name (P2-128).
	await _at(&"stair")
	marks = hud._elite_marks
	run.foes.met.emit(type.id)
	var seen: KitFoes.Foe = run.foes.send(type, taln.global_position + KitTaln.way(camera.yaw) * 14.0)
	swarm.slow_enemy(seen.slot, 0.0, 999.0)
	await _ticks(10)
	await process_frame
	_check("Elites: where nothing has a name, neither have they", marks._there.size() >= 1 and marks.names().is_empty() and (hud._elites[0].name as Label).text == ""
			and (hud._elites[0].cell as Control).visible and hud._card_name.text != "Duelist" and hud._cards.all(func(one: Array) -> bool: return one[0] != "Duelist"), "%s, bar '%s'" % [marks.names(), (hud._elites[0].name as Label).text])
	await _begin()
	# The number round the mark says what it is, in his first runs.
	meta.usual_runs = 0
	_check("Speed: its number has a unit in his first runs", KitText.SPEED_TOLD % 12 == "12 m/s" and run.tuning.speed_told > 0, "")


func _push_card_away() -> void:
	hud._cards.clear()
	hud._card_left = 0.0
	hud._card.visible = false
