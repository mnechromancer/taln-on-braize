extends "res://tools/checks/p2_41_base.gd"
## P2-108 (spec v2.22): what two strangers saw in pictures of a first run. His
## buttons and his Health in one low strip clear of where he lands, how hard he
## hits round the mark in the middle, himself in the light under the map, the end
## of a run in three numbers, and letters of the game's own.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_108_checks.gd

const STATIONS := "res://data/map/kits/stations/%s.tres"
## The strip is no higher than this, from the window's edge.
const LOW := 100.0

var hud: KitHud


func _run() -> void:
	await _check_strip()
	await _check_health()
	await _check_gauge()
	await _check_below()
	await _check_end()
	_check_letters()


func _begin(kit: StringName = &"meteor", everything: bool = true) -> void:
	for one: StringName in KitMarch.KITS:
		meta.know_kit_hint(StringName("kit." + one))
	await _fresh(kit, everything)
	root.size = Vector2i(1280, 720)
	hud = run.get_node(^"KitHud")
	await _ticks(4)


func _tiles() -> Array:
	return (hud._slots.values() + hud._ways_out.values()).map(func(one: Dictionary) -> Control: return one.box).filter(
			func(box: Control) -> bool: return box.is_visible_in_tree())


func _check_strip() -> void:
	await _begin()
	var longest: String = ""
	for words: Array in KitText.FOES.values():
		longest = words[1] if (words[1] as String).length() > longest.length() else longest
	hud._cards.clear()
	hud._card_left = 0.0
	hud.card(KitText.WALKS_CARD[0], longest, Color.WHITE)
	await _seconds(KitHud.CARD_COMES + 0.1)
	var high: float = 0.0
	var bad: Array[String] = []
	for kit in run.kits:
		run.take_kit(kit)
		await _ticks(3)
		await process_frame
		await process_frame
		var all: Array = _tiles()
		for i in all.size():
			var box: Rect2 = (all[i] as Control).get_global_rect()
			high = maxf(high, 720.0 - box.position.y)
			for other: Control in all.slice(i + 1) + [hud._card, hud._corner, hud._health_row]:
				if box.intersects(other.get_global_rect()):
					bad.append("%s %s in %s" % [kit.id, box, other.get_global_rect()])
	_check("Strip: whichever kit he has, his buttons are clear of each other, his Health, his kits and a card", bad.is_empty() and hud._card.visible, ", ".join(bad).left(300))
	_check("Strip: all of it is low", high <= LOW, "%.0f" % high)
	_check("Strip: a card's name is no wider than its words may be", hud._card_name.size.x <= KitHud.CARD_WIDE + 1.0, "%.0f" % hud._card_name.size.x)
	run.take_kit(run.meteor())
	await _ticks(3)
	await process_frame
	_check("Strip: the mouse's buttons are drawn, a key is written", (hud._slots[&"left"].mouse as Control).visible and not (hud._slots[&"left"].key as Label).visible
			and (hud._slots[&"q"].key as Label).visible and not (hud._slots[&"q"].mouse as Control).visible, "")
	var drawn: Array = KitHud.PAD_PICTURES.keys().filter(func(word: String) -> bool:
		return not KitText.PAD_BUTTONS[&"playstation"].values().has(word) and word != "Cross")
	_check("Strip: so are a PlayStation's shapes, by the names they have", drawn.is_empty() and KitHud.PAD_PICTURES.values().all(func(icon: StringName) -> bool: return KitIcons.texture(icon) != null), str(drawn))


func _check_health() -> void:
	await _begin()
	await process_frame
	_check("Health: whole, nothing has been taken off", not hud._struck_off.visible, "")
	var most: float = taln.tuning.max_health
	taln.health.damage(most * 0.3, Damage.Type.KINETIC)
	await process_frame
	await process_frame
	var first: float = hud._struck_off.size.x
	_check("Health: a blow leaves pale what it took, right where it was", hud._struck_off.visible and absf(first - hud._health.wide * 0.3) < 3.0
			and absf(hud._struck_off.position.x - 2.0 - (hud._health.fill as ColorRect).size.x) < 1.5, "%.0f of %.0f" % [first, hud._health.wide])
	await _seconds(KitLost.STAYS + 0.3 / KitLost.GOES + 0.2)
	await process_frame
	_check("Health: and then it goes", not hud._struck_off.visible, "%.0f" % hud._struck_off.size.x)
	# The Well's too (P2-111), whether somebody warns him or not.
	var icon: KitIcon = hud._bars[&"well"].icon
	var before: bool = hud._well_lost.visible or icon.modulate != Color.WHITE
	run._hurt_well(run.tuning.well_health * 0.2)
	await process_frame
	await process_frame
	_check("Well: whoever got in shows on its bar for a moment", not before and hud._well_lost.visible and icon.modulate != Color.WHITE
			and absf(hud._well_lost.size.x - hud._bars[&"well"].wide * 0.2) < 3.0, "%.0f of %.0f" % [hud._well_lost.size.x, hud._bars[&"well"].wide])
	await _seconds(KitLost.STAYS + 0.2 / KitLost.GOES + 0.2)
	await process_frame
	_check("Well: and then it goes", not hud._well_lost.visible and icon.modulate == Color.WHITE, str(icon.modulate))


func _check_gauge() -> void:
	await _begin()
	var cross: KitHud.KitCross = hud._cross
	var meteor: MeteorKit = run.meteor()
	_check("Gauge: at rest it isn't there", cross._shown == 0.0, "")
	_check("Gauge: at its two marks a landing is just enough for one of the many and for a big one", is_equal_approx(meteor.damage_at(cross.breaks(run.walker)), run.walker.hp)
			and is_equal_approx(meteor.damage_at(cross.breaks(run.brute)), run.brute.hp), "%.1f and %.1f m/s" % [cross.breaks(run.walker), cross.breaks(run.brute)])
	_check("Gauge: both are on it", cross.share_of(cross.breaks(run.walker)) > 0.1 and cross.share_of(cross.breaks(run.brute)) < 0.95, "")
	taln.launch(Vector3(0.0, 14.0, -24.0))
	await _seconds(0.4)
	_check("Gauge: he flies, it shows how fast", cross._shown == 1.0 and cross.share_of(taln.whole_speed()) > 0.3, "%.2f" % cross.share_of(taln.whole_speed()))
	var before: float = cross._landed_left
	for i in 300:
		await _ticks(1)
		if cross._landed_left > 0.0:
			break
	_check("Gauge: he lands, and how fast that was stays for a moment", before == 0.0 and cross._landed > 12.0, "%.1f" % cross._landed)
	var said: Array[String] = []
	run.said.connect(func(text: String) -> void: said.append(text))
	meteor._kept_times = 0
	for i in 6:
		meteor.chain = i + 1
		meteor._kept(KitText.IN_A_ROW % (i + 1))
	await process_frame
	_check("Gauge: that he goes on with all of it is said a few times in a run, after that it is only shown", said.size() == meteor.tuning.kept_said and cross._kept_left > 0.0, "%d" % said.size())
	hands.take(run.plague())
	await _seconds(1.2)
	_check("Gauge: with another kit it goes", cross._shown == 0.0, "")


func _check_below() -> void:
	await _begin()
	var place: KitPlace = run.get_node(^"KitPlace")
	await _seconds(0.3)
	hands.press(&"under")
	await _seconds(0.5)
	await process_frame
	_check("Below: his first way out is up", (hud._ways_out[&"space"].icon as KitIcon).shown == &"up" and (hud._ways_out[&"space"].icon as KitIcon).share == 1.0
			and (hud._ways_out[&"space"].name as Label).text == KitText.WAYS_OUT[&"up"], "")
	swarm.kill_in_radius(taln.global_position, 500.0, 9999.0)
	await _ticks(2)
	place._show_steps()
	_check("Below: he leaves no steps over himself", place._steps.visible_instance_count == 0, "%d" % place._steps.visible_instance_count)
	run.say("A")
	await process_frame
	await process_frame
	_check("Below: what is said then stands under him", hud._line.get_global_rect().position.y > 360.0, "%.0f" % hud._line.get_global_rect().position.y)
	hands.release(&"under")
	var tuning: KitFigureTuning = run.figures.tuning
	_check("Below: he is brighter there than whoever else is, with his own line", tuning.him_below > 1.0 and tuning.him_below_line > 0.3, "")
	meta.wipe()
	await _at(&"shelf")
	run.story._fall(taln)
	await _ticks(2)
	var whole: float = run.story.fallen_share()
	await _seconds(0.5)
	_check("Below: fallen through, it shows how long that takes", whole > 0.9 and run.story.fallen_share() < whole - 0.2 and taln.state == KitTaln.State.UNDER, "%.2f, then %.2f" % [whole, run.story.fallen_share()])
	hands.press(&"space")
	await _ticks(2)
	hands.release(&"space")
	_check("Below: and Space takes him up before that", taln.state != KitTaln.State.UNDER, "")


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
	hud = run.get_node(^"KitHud")


func _check_end() -> void:
	await _begin()
	meta.fastest_landing = 0.0
	run.meteor().fastest = 31.0
	run.kills = 77
	run._end(Cycle.Outcome.HELD)
	var menu: KitMenu = run.get_node(^"KitMenu")
	var big: Array = menu.end_facts().filter(func(one: Array) -> bool: return one.size() > 2)
	_check("End: three of them are big, each a number and what it is", big.size() == 3 and big[1][2] == "77" and big[1][3] == KitText.BIG_KILLS, str(big))
	_check("End: his first landing is no record", not run.beat_fastest and meta.fastest_landing == 31.0, "")
	await _begin()
	run.meteor().fastest = 38.0
	run._end(Cycle.Outcome.HELD)
	menu = run.get_node(^"KitMenu")
	_check("End: a faster one is, and it says so", run.beat_fastest and meta.fastest_landing == 38.0 and menu.end_lines(Cycle.Outcome.HELD).has(KitText.END_FASTEST_YET % 38), "")
	paused = false
	await _begin()
	run.meteor().fastest = 20.0
	run._end(Cycle.Outcome.CLOSED)
	_check("End: a slower one isn't", not run.beat_fastest and meta.fastest_landing == 38.0, "")
	paused = false


## Every sign of every word of this run is one of the game's own letters.
func _check_letters() -> void:
	var words: Array[String] = []
	for one: Variant in (KitText as Script).get_script_constant_map().values():
		_words_in(one, words)
	var missing: Dictionary = {}
	for text in words:
		for sign_ in text:
			if not sign_ in ["\n", "{", "}"] and not MenuLook.SLAB.has_char(sign_.unicode_at(0)):
				missing[sign_] = text
	_check("Letters: the game's own have every sign its words are written with", words.size() > 200 and missing.is_empty(), str(missing).left(300))
	_check("Letters: a title is a whole number of pixels to each of theirs", MenuLook.title("A", 3, Color.WHITE).get_theme_font_size(&"font_size") == 36, "")


func _words_in(what: Variant, into: Array[String]) -> void:
	if what is String:
		into.append(what)
	elif what is Array:
		for one: Variant in what:
			_words_in(one, into)
	elif what is Dictionary:
		for one: Variant in (what as Dictionary).values():
			_words_in(one, into)
