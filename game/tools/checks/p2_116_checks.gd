extends "res://tools/checks/p2_41_base.gd"
## P2-116 (spec v2.30): Toa'uma bets that Taln can't do something. When he does
## and where he never does, what counts for each of the eight, what he pays and
## what Taln pays, how many he asks for the next time, what they say about it,
## what the screen shows, and what is kept.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_116_checks.gd

const STATIONS := "res://data/map/kits/stations/%s.tres"

var tuning: KitBetsTuning = load("res://data/tuning/kits/kit_bets_tuning.tres")
var hud: KitHud
var bets: KitBets
var said: Array[String] = []
var heard: Array[String] = []


func _run() -> void:
	tuning.on = true
	_check_words()
	await _check_when()
	await _check_done()
	await _check_not()
	await _check_each()
	await _check_said()
	await _check_screen()
	await _check_kept()
	tuning.on = false
	print("\nMANUAL  Whether a bet is fun, how hard they are after ten of them, and his shout, in a window.")


func _at(id: StringName, held: Array[StringName] = [&"shelf"]) -> void:
	var state: Meta = Meta.state()
	state.stations_held.assign(held)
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
	bets = run.bets
	Cycle.director().next_seed = 116
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	said.clear()
	heard.clear()
	run.story.spoke.connect(func(who: StringName, text: String) -> void: said.append("%s: %s" % [who, text]))
	run.story.talk.began.connect(func(what: StringName, _index: int) -> void: heard.append(what))
	bets.asked.connect(func(bet: KitBet, many: int) -> void: heard.append("asks %s %d" % [bet.id, many]))
	bets.was_done.connect(func(bet: KitBet) -> void: heard.append("done " + bet.id))
	bets.ran_out.connect(func(bet: KitBet) -> void: heard.append("not " + bet.id))
	bets.bellowed.connect(func(_at: Vector3, _radius: float, _hits: int) -> void: heard.append("shouts"))
	bets.came_to_nothing.connect(func(bet: KitBet) -> void: heard.append("nobody " + bet.id))
	run.story.begin(station)
	hud = run.get_node(^"KitHud")
	await _ticks(6)
	for kit in run.kits:
		kit.owned = true
		for ability in kit.order:
			kit.known[ability] = true
	_quiet(taln.home)


func _until(what: Callable, most: float) -> bool:
	for i in roundi(most * 60.0):
		if what.call():
			return true
		await physics_frame
	return what.call()


## As if somebody had just asked for it and said so.
func _ask(id: StringName) -> void:
	run.story.talk.hush()
	bets.state = KitBets.State.WAITS
	bets.ask(KitBets.kind_of(id))
	run.story.talk.hush()
	await _ticks(2)


func _ring(many: int, far: float) -> Array[int]:
	var out: Array[int] = []
	for i in many:
		out.append(_put(run.walker, taln.global_position + Vector3(cos(i * TAU / many) * far, 0.0, sin(i * TAU / many) * far)))
	return out


func _check_words() -> void:
	var missing: Array[StringName] = []
	for one in tuning.bets:
		var between: bool = one.first >= mini(one.least, one.most) and one.first <= maxi(one.least, one.most) and (one.least >= one.most if one.less else one.least <= one.most)
		if not KitText.BETS.has(one.id) or KitTalkText.pieces(StringName("bet." + one.id)).is_empty() or not between or one.seconds <= 0.0:
			missing.append(one.id)
	_check("Words: each of the eight has its words, its pool and a first number between least and most", tuning.bets.size() == 8 and missing.is_empty(), "%d, %s" % [tuning.bets.size(), missing])
	_check("Words: a number as somebody says it", KitText.in_words(4) == "four" and KitText.in_words(20) == "twenty" and KitText.in_words(37) == "thirty-seven" and KitText.in_words(120) == "120", KitText.in_words(37))
	_check("Words: one without a number, one with", KitText.bet(&"giant", 1) == "Bind a giant" and KitText.bet(&"crowd", 20) == "Land on 20 at once", KitText.bet(&"crowd", 20))
	_check("Words: one stone, or more", KitText.stones(1) == "One stone in his pot" and KitText.stones(4) == "4 stones in his pot", KitText.stones(4))
	_check("Words: a number that begins a line is written big", KitTalk.capital("eighteen. One landing. eighteen? nine.") == "Eighteen. One landing. Eighteen? Nine.", KitTalk.capital("eighteen. One landing. eighteen? nine."))
	var one_can_say: bool = true
	for one in tuning.bets:
		one_can_say = one_can_say and KitTalkText.pieces(StringName("bet." + one.id)).any(func(piece: Array) -> bool:
			return not str(piece).contains("{last}") and not str(piece).contains("{best}"))
	_check("Words: each pool has a piece that needs nothing of him from before", one_can_say, "")


func _check_when() -> void:
	Meta.state().wipe()
	await _at(&"shelf", [])
	bets._next = 0.0
	await _seconds(3.0)
	_check("When: not on his very first run", not bets.is_on() and bets.times == 0, "%d" % bets.times)
	await _at(&"watch")
	_check("When: at a station once he has Held one, and not at once", bets.is_on() and absf(bets._next - tuning.first_after) < 1.0, "%.0f s" % bets._next)
	bets._next = 0.0
	_ring(8, 9.0)
	run.story.talk.hush()
	await _ticks(30)
	_check("When: not while they are on him", bets.times == 0, "%d" % bets.times)
	run.story.talk.hush()
	_quiet(taln.home)
	run.story.talk._gap = 0.0
	heard.clear()
	var asks: bool = await _until(func() -> bool: return bets.times == 1, 12.0)
	_check("When: as soon as it is quiet, before any story", asks and heard.size() == 1 and heard[0].begins_with("asks"), str(heard))
	await _until(func() -> bool: return bets._said, 30.0)
	var said_first: Array = heard.filter(func(what: String) -> bool: return what.begins_with("bet."))
	_check("When: the first time ever he says what he means by it, then what he bets", said_first == ["bet.first", "bet." + bets.bet.id], str(said_first))
	_check("When: Taln's time runs from then", bets.left > bets.bet.seconds - 1.0, "%.1f of %.0f s" % [bets.left, bets.bet.seconds])
	var was: StringName = bets.bet.id
	bets.left = 0.01
	await _ticks(3)
	_check("When: the next one is another one", not bets.open_bets().any(func(one: KitBet) -> bool: return one.id == was) and bets.open_bets().size() >= 6, str(bets.open_bets().map(func(one: KitBet) -> StringName: return one.id)))
	bets.times = tuning.a_run
	bets._next = 0.0
	run.story.talk.hush()
	await _seconds(4.0)
	_check("When: no more than two in one run", bets.times == tuning.a_run and bets.bet == null, "%d" % bets.times)
	run.earth().known[&"tower"] = false
	run.plague().known[&"burst"] = false
	_check("When: nothing about what he doesn't know yet", not bets.open_bets().any(func(one: KitBet) -> bool: return one.id == KitBets.SICK), "")
	Meta.state().talk_much = KitTalk.Much.CALLS
	_check("When: not for somebody who wants no talk", not bets.is_on(), "")
	Meta.state().talk_much = KitTalk.Much.ALL
	bets.times = 0
	await _ask(KitBets.CROWD)
	var had: bool = bets.bet != null and bets.times == 1
	Meta.state().talk_much = KitTalk.Much.CALLS
	await _ticks(2)
	var gone: bool = bets.bet == null and bets.state == KitBets.State.WAITS and bets.times == 0
	Meta.state().talk_much = KitTalk.Much.ALL
	run.landed_hard.emit(taln.global_position, 20.0, 30)
	await _ticks(2)
	_check("When: turned off in the middle of one, it is as if he hadn't, and back on he waits as before", had and gone and bets.state == KitBets.State.WAITS and bets.bet == null, "%s, %s" % [had, gone])
	tuning.on = false
	_check("When: one switch turns it all off", not bets.is_on(), "")
	tuning.on = true
	await _at(&"stair", [&"shelf", &"watch"])
	_check("When: where the kits have no names, nothing that needs one of them", bets.is_on() and bets.open_bets().all(func(one: KitBet) -> bool: return one.kit == &"") and not bets.open_bets().is_empty(),
			str(bets.open_bets().map(func(one: KitBet) -> StringName: return one.id)))
	await _at(&"count", [&"shelf", &"watch"])
	_check("When: nowhere where nobody counts", not bets.is_on(), "")
	await _at(&"ferry", [&"shelf", &"watch"])
	_check("When: not on Roshar, where he never was", not bets.is_on(), "")
	await _fresh(&"meteor")
	_check("When: not in free play, where they don't talk", not run.bets.is_on(), "")


func _check_done() -> void:
	Meta.state().wipe()
	await _at(&"watch")
	await _ask(KitBets.CROWD)
	_check("Done: he begins with the number in the tuning", bets.many == KitBets.kind_of(KitBets.CROWD).first, "%d" % bets.many)
	run.landed_hard.emit(taln.global_position, 20.0, bets.many - 1)
	_check("Done: one short of it isn't it", bets.state == KitBets.State.ON and bets.now == bets.many - 1, "%.0f of %d" % [bets.now, bets.many])
	run.landed_hard.emit(taln.global_position, 20.0, bets.many)
	_check("Done: as many as that is", bets.state == KitBets.State.PAYS and bets.done == 1 and Meta.state().bets_done == 1 and Meta.state().pot_stones == 0, "")
	_check("Done: the next time he asks for a fifth more", Meta.state().bet_next.get(KitBets.CROWD) == ceili(bets.many * tuning.harder), "%s after %d" % [Meta.state().bet_next, bets.many])
	await _until(func() -> bool: return heard.has("bet.done") and bets._said, 12.0)
	await _seconds(1.0)
	_check("Done: he says so and waits with his shout while nobody is near", heard.has("bet.done") and not heard.has("shouts"), str(heard))
	run.meteor().cool(&"cairn", 9.0)
	run.plague().cool(&"burst", 9.0)
	taln.leap_left = 4.0
	var them: Array[int] = _ring(tuning.worth + 2, 6.0)
	var at: float = swarm.get_enemy_position(them[0]).distance_to(taln.global_position)
	await _until(func() -> bool: return heard.has("shouts"), 2.0)
	_check("Done: enough of them near, and he shouts", heard.has("shouts") and heard.has("bet.shout"), str(heard.slice(-3)))
	_check("Done: they stagger, and nobody falls of it", them.all(func(slot: int) -> bool: return swarm.is_enemy_alive(slot) and swarm.get_enemy_stagger_time(slot) > tuning.stagger - 0.3), "%.1f s" % swarm.get_enemy_stagger_time(them[0]))
	_check("Done: every button is ready, his leap too", run.meteor().is_ready(&"cairn") and run.plague().is_ready(&"burst") and taln.leap_left <= 0.0, "")
	await _ticks(20)
	_check("Done: and they are pushed off", not swarm.is_enemy_alive(them[0]) or swarm.get_enemy_position(them[0]).distance_to(taln.global_position) > at + 0.5, "%.1f m, was %.1f" % [swarm.get_enemy_position(them[0]).distance_to(taln.global_position), at])
	_check("Done: the next one comes later", bets.state == KitBets.State.WAITS and bets.bet == null and bets._next > tuning.again_after - 2.0, "%.0f s" % bets._next)
	_quiet(taln.home)
	await _ask(KitBets.CROWD)
	run.landed_hard.emit(taln.global_position, 20.0, 99)
	bets.left = 0.05
	heard.clear()
	await _ticks(8)
	_check("Done: he doesn't wait for them for ever", heard.has("shouts"), str(heard))


func _check_not() -> void:
	Meta.state().wipe()
	await _at(&"watch")
	var far: float = bets.reach()
	await _ask(KitBets.CROWD)
	var many: int = bets.many
	bets.left = 0.01
	await _ticks(3)
	_check("Not: a stone for the pot, and nothing else", bets.stones == 1 and Meta.state().pot_stones == 1 and Meta.state().bets_done == 0 and bets.state == KitBets.State.WAITS and bets.bet == null, "")
	_check("Not: the next time he asks for fewer", Meta.state().bet_next.get(KitBets.CROWD) == floori(many * tuning.easier), "%s after %d" % [Meta.state().bet_next, many])
	_check("Not: and his shout reaches a little farther", is_equal_approx(bets.reach(), far + tuning.reach_each), "%.1f m, was %.1f" % [bets.reach(), far])
	Meta.state().pot_stones = 500
	_check("Not: up to so many stones", is_equal_approx(bets.reach(), tuning.reach + tuning.reach_each * tuning.stones_most), "%.1f m" % bets.reach())
	Meta.state().pot_stones = tuning.talks_at[0] - 1
	await _ask(KitBets.CLEAN)
	heard.clear()
	bets.left = 0.01
	await _until(func() -> bool: return heard.has("bet.pot"), 15.0)
	_check("Not: with three of them they talk about the stones", heard.has("bet.not") and heard.has("bet.pot"), str(heard))
	var crowd: KitBet = KitBets.kind_of(KitBets.CROWD)
	var elite: KitBet = KitBets.kind_of(KitBets.ELITE)
	_check("Not: never more than most or fewer than least", bets.many_after(crowd, crowd.most, true) == crowd.most and bets.many_after(crowd, crowd.least, false) == crowd.least, "")
	_check("Not: a time goes the other way", bets.many_after(elite, 30, true) == 25 and bets.many_after(elite, 30, false) == 36 and bets.many_after(elite, elite.most, true) == elite.most and bets.many_after(elite, elite.least, false) == elite.least,
			"%d, %d" % [bets.many_after(elite, 30, true), bets.many_after(elite, 30, false)])
	_check("Not: always by one at least", bets.many_after(KitBets.kind_of(KitBets.AIR), 4, true) == 5 and bets.many_after(KitBets.kind_of(KitBets.AIR), 4, false) == 3, "")


func _check_each() -> void:
	Meta.state().wipe()
	await _at(&"watch")
	await _ask(KitBets.FAST)
	run.landed_hard.emit(taln.global_position, bets.many + 0.4, 0)
	_check("Each: coming down as fast as that, whoever is there", bets.state == KitBets.State.PAYS, "")
	await _ask(KitBets.SICK)
	run.plague().went_off.emit(bets.many)
	_check("Each: as many of the sick one after the other", bets.state == KitBets.State.PAYS, "")
	await _ask(KitBets.CRUSH)
	run.wall_crushed.emit(bets.many)
	_check("Each: as many under one wall", bets.state == KitBets.State.PAYS, "")
	await _ask(KitBets.GIANT)
	run.summon().bound.emit()
	_check("Each: a giant", bets.state == KitBets.State.PAYS, "")
	await _ask(KitBets.ELITE)
	run.foes.elite_fell.emit(&"kit_duelist", bets.many - 2.0)
	_check("Each: an elite in time", bets.state == KitBets.State.PAYS, "")
	await _ask(KitBets.ELITE)
	run.foes.elite_fell.emit(&"kit_duelist", bets.many + 5.0)
	_check("Each: and one that took too long is a stone at once", bets.state == KitBets.State.WAITS and bets.stones == 1, "%d" % bets.stones)
	bets.last.erase(KitBets.ELITE)
	bets.times = 1
	await _ask(KitBets.ELITE)
	bets.left = 0.01
	heard.clear()
	await _ticks(3)
	_check("Each: no elite came, and nobody pays", bets.stones == 1 and heard == ["nobody elite"] and bets.times == 1, str(heard))
	# In the air, by his own feet.
	await _ask(KitBets.AIR)
	_quiet(taln.home)
	bets.many = 2
	taln.launch(Vector3.UP * 20.0, 0.6)
	await _seconds(1.0)
	_check("Each: he sees how long he is up", bets.now > 0.8 and bets.now < 1.3 and bets.state == KitBets.State.ON, "%.1f s" % bets.now)
	await _until(func() -> bool: return bets.state == KitBets.State.PAYS, 3.0)
	_check("Each: up as long as that", bets.state == KitBets.State.PAYS and taln.state == KitTaln.State.AIR, "%.1f s" % bets.best.get(KitBets.AIR, 0.0))
	await _until(func() -> bool: return taln.state == KitTaln.State.GROUND, 6.0)
	await _ask(KitBets.AIR)
	bets.many = 9
	taln.launch(Vector3.UP * 14.0)
	await _until(func() -> bool: return taln.state == KitTaln.State.GROUND, 6.0)
	await _ticks(2)
	_check("Each: down again, and it begins anew", bets.now == 0.0 and bets.state == KitBets.State.ON and bets.last.get(KitBets.AIR, 0.0) > 0.5, "%.1f, last %.1f s" % [bets.now, bets.last.get(KitBets.AIR, 0.0)])
	# Among them.
	_quiet(taln.home)
	await _ask(KitBets.CLEAN)
	bets.many = 3
	await _seconds(1.0)
	_check("Each: alone he is among nobody", bets.now == 0.0, "%.1f s" % bets.now)
	_ring(tuning.among + 2, 8.0)
	await _seconds(1.5)
	var clean: float = bets.now
	taln.take_blow(1.0, taln.global_position + Vector3.LEFT * 2.0)
	await _ticks(2)
	_check("Each: among them it counts, and a blow begins it again", clean > 1.2 and bets.now < 0.2 and bets.state == KitBets.State.ON, "%.1f s, then %.1f" % [clean, bets.now])
	await _until(func() -> bool: return bets.state == KitBets.State.PAYS, 4.0)
	bets.state = KitBets.State.WAITS
	await _seconds(1.0)
	await _ask(KitBets.CLEAN)
	_check("Each: what he had before he was asked doesn't count", bets.now < 0.2, "%.1f s" % bets.now)
	bets.many = 1
	await _until(func() -> bool: return bets.state == KitBets.State.PAYS, 3.0)
	_check("Each: as long as that and no blow", bets.state == KitBets.State.PAYS, "%.1f s" % bets.best.get(KitBets.CLEAN, 0.0))


func _check_said() -> void:
	Meta.state().wipe()
	await _at(&"watch")
	Meta.state().talk_used[KitBets.FIRST] = [0]
	var talk: KitTalk = run.story.talk
	bets.last.clear()
	bets.best.clear()
	var early: Array[String] = []
	for i in 6:
		bets.state = KitBets.State.WAITS
		said.clear()
		bets.ask(KitBets.kind_of(KitBets.CROWD))
		await _until(func() -> bool: return bets._said, 25.0)
		early.append_array(said)
	_check("Said: nothing about landings he hasn't had", not early.any(func(line: String) -> bool: return line.contains("I've had") or line.contains("{")) and early.any(func(line: String) -> bool: return line.contains("wenty")), str(early.slice(0, 3)))
	run.landed_hard.emit(taln.global_position, 20.0, 13)
	run.landed_hard.emit(taln.global_position, 20.0, 9)
	Meta.state().talk_used.erase(&"bet.crowd")
	early.clear()
	for i in 3:
		bets.state = KitBets.State.WAITS
		said.clear()
		bets.ask(KitBets.kind_of(KitBets.CROWD))
		await _until(func() -> bool: return bets._said, 25.0)
		early.append_array(said)
	_check("Said: then the best he had, and his last", early.any(func(line: String) -> bool: return line.begins_with("taln: I've had thirteen")) and early.has("taln: How many was that, nine?"), str(early))
	heard.clear()
	bets.state = KitBets.State.WAITS
	bets.ask(KitBets.kind_of(KitBets.CROWD))
	await _until(func() -> bool: return heard.has("bet.crowd"), 3.0)
	run.landed_hard.emit(taln.global_position, 20.0, 30)
	await _until(func() -> bool: return heard[-1] == "bet.done", 2.0)
	_check("Said: done before he has said all of it, and he stops", heard[-1] == "bet.done", str(heard))
	await _until(func() -> bool: return not talk.is_busy(), 20.0)
	said.clear()
	bets.state = KitBets.State.WAITS
	bets.ask(KitBets.kind_of(KitBets.CLEAN))
	await _until(func() -> bool: return not said.is_empty(), 3.0)
	run.watch.warned.emit()
	await _until(func() -> bool: return heard[-1] == String(KitTalk.AT_WELL), 3.0)
	_check("Said: a call goes over it", heard[-1] == String(KitTalk.AT_WELL), str(heard.slice(-2)))
	_check("Said: it stands at the left like a story, a call in the middle", talk.is_call() and hud._talk_calls, "")
	var all: Array[String] = []
	for pool: StringName in KitTalkText.book():
		if String(pool).begins_with("bet."):
			for piece: Array in KitTalkText.pieces(pool):
				for line: Array in talk._filled(piece):
					all.append(line[1])
	_check("Said: no number is left out", not all.any(func(line: String) -> bool: return line.contains("{")) and all.size() > 90, "%d lines" % all.size())


func _check_screen() -> void:
	Meta.state().wipe()
	await _at(&"watch")
	root.size = Vector2i(1280, 720)
	Meta.state().talk_used[KitBets.FIRST] = [0]
	var chip: KitBetChip = hud._bet
	_check("Screen: nothing there without a bet", not chip.visible, "")
	bets.ask(KitBets.kind_of(KitBets.CROWD))
	await _until(func() -> bool: return hud._talk.visible and not said.is_empty(), 4.0)
	for i in 3:
		await process_frame
	_check("Screen: what he bets, and what they say about it under it", chip.visible and chip._what.text == "Bet: land on 20 at once" and hud._talk.position.y >= chip.position.y + chip.size.y, "%s, talk at %.0f, chip to %.0f" % [chip._what.text, hud._talk.position.y, chip.position.y + chip.size.y])
	_check("Screen: the first time a card says what this is", hud._card.visible and hud._card_name.text == KitText.BET_CARD[0], hud._card_name.text + str(hud._cards.map(func(one: Array) -> String: return one[0])))
	run.landed_hard.emit(taln.global_position, 20.0, 13)
	await process_frame
	await process_frame
	_check("Screen: how far he is", chip._so_far.visible and chip._so_far.text == "best 13", chip._so_far.text)
	bets._said = true
	bets.left = bets.bet.seconds * 0.5
	await process_frame
	await process_frame
	_check("Screen: a bar that gets shorter", absf(chip._fill.size.x / chip._back.size.x - 0.5) < 0.05, "%.2f" % (chip._fill.size.x / chip._back.size.x))
	run.landed_hard.emit(taln.global_position, 20.0, 21)
	await process_frame
	await process_frame
	_check("Screen: done, and it stays until he has shouted", chip.visible and chip._what.text == KitText.BET_DONE and not chip._back.visible, chip._what.text)
	bets.left = 0.0
	await _until(func() -> bool: return not chip.visible, 1.0)
	_check("Screen: then it is gone", not chip.visible, "")
	run.story.talk.hush()
	bets.ask(KitBets.kind_of(KitBets.CLEAN))
	run.story.talk.hush()
	bets.left = 0.0
	await _ticks(3)
	await process_frame
	_check("Screen: or a stone, for a moment", chip.visible and chip._what.text == KitText.BET_NOT, chip._what.text)
	var facts: Array = (run.get_node(^"KitMenu") as KitMenu).end_facts().filter(func(fact: Array) -> bool: return fact[0] == &"bet")
	_check("Screen: at the end what came of it", facts.size() == 2 and facts[0][1] == KitText.END_BET_DONE and facts[1][1] == KitText.END_BET_FIRST[0] % 1, str(facts))
	var menu: KitMenu = run.get_node(^"KitMenu")
	Meta.state().station_marks = 2
	Meta.state().pot_stones = 4
	menu.ask_story()
	await process_frame
	_check("Screen: and the stones between two runs", _texts(menu).has("4 stones in his pot"), "")
	menu._shut()


func _texts(node: Node) -> Array[String]:
	var out: Array[String] = []
	for label: Label in node.find_children("*", "Label", true, false):
		out.append(label.text)
	return out


func _check_kept() -> void:
	var state: Meta = Meta.state()
	state.wipe()
	state.end_bet(KitBets.CROWD, true, 24)
	state.end_bet(KitBets.CLEAN, false, 6)
	state.end_bet(KitBets.CLEAN, false, 5)
	state.load_state()
	_check("Kept: what he did, the stones, what comes next", state.bets_done == 1 and state.pot_stones == 2 and state.bet_next == ({KitBets.CROWD: 24, KitBets.CLEAN: 5} as Dictionary[StringName, int]) and state.bet_last == KitBets.CLEAN, str(state.bet_next))
	await _at(&"watch")
	_check("Kept: the next run goes on from there", bets.many_of(KitBets.kind_of(KitBets.CROWD)) == 24 and not bets.open_bets().any(func(one: KitBet) -> bool: return one.id == KitBets.CLEAN), "%d" % bets.many_of(KitBets.kind_of(KitBets.CROWD)))
	run.story.is_trying = true
	await _ask(KitBets.CROWD)
	bets.left = 0.01
	await _ticks(3)
	_check("Kept: nothing where he only tries a station, but there it counts", state.pot_stones == 2 and bets.pot() == 3, "%d, %d" % [state.pot_stones, bets.pot()])
	run.story.is_trying = false
	state.begin_story_again()
	_check("Kept: his story begun again is a pot without stones", state.pot_stones == 0 and state.bets_done == 0 and state.bet_next.is_empty() and state.bet_last == &"", "")
