extends "res://tools/checks/p2_41_base.gd"
## Automated checks for what comes when on the four-kit run (P2-43, spec
## v1.57): one new thing in the quiet spell after a set of waves, F for one of
## two where he asks for them, two kits in his first run and one more for every
## run he has Held, and what he is told once. The way before it, new things as
## light comes in, is checked in p2_41_checks.gd.
## Run it alone:
##   Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_43_checks.gd
## Exit code is the number of failed checks.

var tuning: KitRunTuning = load("res://data/tuning/kits/kit_run_tuning.tres")
var progress: KitProgress
var menu: KitMenu
## {at, what} of everything that came: an ability, "step", "hint" or "kit?".
var log: Array[Dictionary] = []
var clocked: float = 0.0


func _run() -> void:
	_check_picks()
	await _check_spells()
	await _check_kneeling()
	await _check_kits_in_spells()
	await _check_two_kits()
	await _check_ask()
	await _check_hints()
	await _check_one_more()
	await _check_card()
	await _check_every_way()
	print("")
	print("MANUAL  Whether one new thing a minute is right, and whether two kits are enough for a first run.")


## A fresh run in one of the ways, its waves coming, nobody on the map.
func _begin(comes: KitRunTuning.Comes, many: KitRunTuning.Many, held: int = 0, first: StringName = &"meteor") -> void:
	tuning.comes = comes
	tuning.many = many
	meta.kit_runs_held = held
	await _fresh(first, false)
	progress = run.progress
	menu = run.get_node(^"KitMenu")
	log.clear()
	clocked = 0.0
	progress.learned.connect(func(_kit: Kit, ability: StringName) -> void: _note(ability))
	progress.stepped.connect(func(_kit: Kit) -> void: _note(&"step"))
	progress.knew.connect(func(kit: Kit) -> void: _note(kit.knack))
	progress.hinted.connect(func(_text: String) -> void: _note(&"hint"))
	progress.pick_due.connect(func(_from: Array[Kit]) -> void: _note(&"kit?"))
	run._next_wave = tuning.first_wave


func _note(what: StringName) -> void:
	log.append({"at": clocked, "what": what})


func _came(but_hints: bool = true) -> Array[Dictionary]:
	return log.filter(func(one: Dictionary) -> bool: return not but_hints or one.what != &"hint")


func _told() -> String:
	return ", ".join(log.map(func(one: Dictionary) -> String: return "%.0f %s" % [one.at, one.what]))


## Lets it run with him out of the way. clear: whoever comes is gone at once.
func _let_run(seconds: float, clear: bool = true) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame
		if paused:
			return
		clocked += 1.0 / 60.0
		run.well_health = tuning.well_health
		taln.health.refill()
		if clear:
			swarm.clear_all()


func _press_row(row: int) -> void:
	menu._held = 0.0
	menu.press(row)
	await _ticks(2)


# --- what the game does now ------------------------------------------------------

func _check_picks() -> void:
	_check("Now: between the waves, and one more kit each time", tuning.comes == KitRunTuning.Comes.BETWEEN_WAVES
			and tuning.many == KitRunTuning.Many.ONE_MORE_EACH_TIME, "comes %d, many %d" % [tuning.comes, tuning.many])


# --- between the waves -----------------------------------------------------------

func _check_spells() -> void:
	meta.kit_hints.assign([&"space", &"under", &"over", &"switch", &"auto"])
	await _begin(KitRunTuning.Comes.BETWEEN_WAVES, KitRunTuning.Many.ALL_FOUR, 0, &"plague")
	var waves: Array[float] = []
	var said_then: Array[String] = []
	run.wave_sent.connect(func(_index: int) -> void:
		waves.append(clocked)
		said_then.append(progress.share_text()))
	progress.light = 9999.0
	await _let_run(tuning.first_wave + 2.0 * tuning.wave_interval + tuning.spell_after - 1.0)
	var none: bool = _came().is_empty() and run.wave == tuning.set_waves
	await _let_run(3.0)
	_check("Spells: nothing new while a set of waves comes, however much light he has", none, "%d waves" % run.wave)
	_check("Spells: one new thing in the quiet spell after it", _came().size() == 1 and _came()[0].what == &"spores" and progress.in_spell()
			and progress.share_text() == KitText.SPELL, _told())
	var counting: Array[String] = ["2 waves, then quiet", "1 wave, then quiet", KitText.LAST_WAVE]
	_check("Spells: the bar counts down to it, and never seems to start again", said_then == counting,
			str(said_then))
	await _let_run(tuning.set_interval - tuning.spell_after - 4.0)
	_check("Spells: and only one", _came().size() == 1, _told())
	run.plague().used.emit(&"spores", false)
	await _let_run(4.0 + 2.0 * tuning.wave_interval + tuning.spell_after + 2.0)
	_check("Spells: the next one after the next set", _came().size() == 2 and _came()[1].what == &"burst" and _came()[1].at - _came()[0].at > 60.0, _told())
	_check("Spells: the set comes 16 s apart, the next set 34 s later", waves.size() >= 5
			and absf(waves[1] - waves[0] - tuning.wave_interval) < 0.1 and absf(waves[3] - waves[2] - tuning.set_interval) < 0.1,
			", ".join(waves.map(func(at: float) -> String: return "%.0f" % at)))
	_check("Spells: what came is written down, and when he used it", progress.book.size() == 3 and progress.book[1].what == &"spores"
			and progress.book[1].used > progress.book[1].at and progress.book[2].used < 0.0 and "spores (" in progress.book_text(), progress.book_text())

	# With them on him, it waits, and not for ever.
	await _begin(KitRunTuning.Comes.BETWEEN_WAVES, KitRunTuning.Many.ALL_FOUR, 0, &"plague")
	run.wave = tuning.set_waves - 1
	run._next_wave = 0.0
	await _ticks(2)
	swarm.clear_all()
	for i in tuning.spell_few + 4:
		_put(run.walker, OPEN + Vector3(-6.0 + i, 0.0, -12.0))
	await _let_run(tuning.spell_latest - 2.0, false)
	var waited: bool = _came().is_empty()
	await _let_run(3.0, false)
	_check("Spells: with many of them on him it waits, but not past %.0f s" % tuning.spell_latest, waited and _came().size() == 1, _told())

	# Nor while they are getting into the Well (P2-133).
	await _begin(KitRunTuning.Comes.BETWEEN_WAVES, KitRunTuning.Many.ALL_FOUR, 0, &"plague")
	run.wave = tuning.set_waves
	swarm.clear_all()
	progress._since_wave = tuning.spell_after + 1.0
	run.watch.presses = true
	progress._look_for_spell()
	var at_well: bool = progress.in_spell()
	run.watch.presses = false
	progress._look_for_spell()
	_check("Spells: with them at the Well it waits too", not at_well and progress.in_spell(), "")

	# The first sets are smaller than the later ones.
	var early: float = progress.wave_size(1)
	_check("Spells: the first set is the smallest", early < progress.wave_size(4) and progress.wave_size(4) < progress.wave_size(7)
			and is_equal_approx(progress.wave_size(1), progress.wave_size(3)) and is_equal_approx(progress.wave_size(10), progress.wave_size(40)),
			"%.2f, %.2f, %.2f, %.2f" % [early, progress.wave_size(4), progress.wave_size(7), progress.wave_size(10)])


## Once the breaker can be hurt he has longer between two sets, and it doesn't
## kneel for ever (P2-52, spec v1.67).
func _check_kneeling() -> void:
	await _begin(KitRunTuning.Comes.BETWEEN_WAVES, KitRunTuning.Many.ALL_FOUR, 0, &"plague")
	var shut: float = progress.wave_wait(tuning.set_waves)
	for outpost in run.outposts:
		outpost.hurt(99999.0, outpost.global_position)
	await _ticks(5)
	_check("Kneeling: longer between two sets once it can be hurt, not between two waves", is_equal_approx(shut, tuning.set_interval)
			and is_equal_approx(progress.wave_wait(tuning.set_waves), tuning.set_interval_open) and tuning.set_interval_open > tuning.set_interval
			and is_equal_approx(progress.wave_wait(1), tuning.wave_interval), "%.0f s, then %.0f s" % [shut, progress.wave_wait(tuning.set_waves)])
	var before: String = run.aim_text()
	run._open_for = tuning.kneels_most - 10.0
	await _ticks(2)
	_check("Kneeling: he is told when it will get up", before == KitText.AIM_BREAKER and run.aim_text() == KitText.AIM_BREAKER_SOON % 10, run.aim_text())
	var kneels: bool = run.breaker_kneels()
	run._open_for = tuning.kneels_most
	await _ticks(2)
	_check("Kneeling: then it gets up by itself, as hurt as if he had made it", kneels and run.breaker_walks and not run.breaker_kneels()
			and is_equal_approx(run.breaker.share(), tuning.rises_at) and is_equal_approx(progress.wave_wait(tuning.set_waves), tuning.set_interval),
			"%.2f of its Health" % run.breaker.share())


func _check_kits_in_spells() -> void:
	await _begin(KitRunTuning.Comes.BETWEEN_WAVES, KitRunTuning.Many.ALL_FOUR)
	run.outposts[0].hurt(99999.0, run.outposts[0].global_position)
	await _let_run(tuning.first_wave + 2.0 * tuning.wave_interval + tuning.spell_after - 1.0)
	var early: bool = menu.asks == &"" and _came().is_empty()
	await _let_run(3.0)
	_check("Kits: an outpost down, and he picks another in the next quiet spell", early and menu.asks == &"next" and menu.option_texts().size() == 3, _told())
	await _press_row(1)
	await _let_run(15.0)
	_check("Kits: that is all for that spell", run.hand.id == &"earth" and _came().size() == 1, _told())


# --- how many kits ---------------------------------------------------------------

func _check_two_kits() -> void:
	await _begin(KitRunTuning.Comes.BETWEEN_WAVES, KitRunTuning.Many.TWO)
	# The breaker stays where it is, or it ends the run.
	var kneels: float = tuning.kneels_most
	tuning.kneels_most = 0.0
	for outpost in run.outposts:
		outpost.hurt(99999.0, outpost.global_position)
	await _let_run(60.0)
	var asked: bool = menu.asks == &"next"
	await _press_row(0)
	await _let_run(68.0 + tuning.set_interval_open - tuning.set_interval)
	var picks: bool = menu.asks == &"knack"
	await _press_row(0)
	_check("Two kits: for the second outpost he picks one of two ways for one of his", asked and picks and run.owned_kits().size() == 2 and menu.asks == &""
			and _came().size() == 2 and KitText.KNACKS.has(_came()[1].what), _told())
	var until: float = clocked + tuning.kit_latest + 30.0
	while clocked < until - 0.1:
		await _let_run(until - clocked)
		if menu.asks != &"knack":
			break
		await _press_row(0)
	_check("Two kits: no third comes, however long it takes", clocked >= until - 0.1 and run.owned_kits().size() == 2 and menu.asks == &"", _told())
	tuning.kneels_most = kneels


func _end_run(held: bool) -> void:
	if held:
		for outpost in run.outposts:
			outpost.hurt(99999.0, outpost.global_position)
		run.breaker.hurt(99999.0, run.breaker.global_position)
	else:
		run._hurt_well(9999.0)
	for i in 60 * 8:
		if menu.asks == &"end":
			break
		await physics_frame


func _check_one_more() -> void:
	var most: Array[int] = []
	var starts: Array[String] = []
	var ends: Array[String] = []
	await _begin(KitRunTuning.Comes.BETWEEN_WAVES, KitRunTuning.Many.ONE_MORE_EACH_TIME)
	for held: bool in [false, true, true, true]:
		await _begin(KitRunTuning.Comes.BETWEEN_WAVES, KitRunTuning.Many.ONE_MORE_EACH_TIME, meta.kit_runs_held)
		most.append(progress.kits_most)
		starts.append(KitText.START_LINES[progress.kits_in_a_run()])
		await _end_run(held)
		ends.append(menu.end_lines(Cycle.director().outcome)[-1])
		paused = false
	_check("One more: two kits, two again after a Closed run, then three, then four", most == ([2, 2, 3, 4] as Array[int]), str(most))
	_check("One more: the start screen says how many", starts[0] == KitText.START_LINES[2] and starts[3] == KitText.START_LINES[4], " / ".join(starts))
	_check("One more: the end screen says what comes of it", ends[0] == KitText.HOLD_FOR[3] and ends[1] == KitText.NEXT_RUN[3]
			and ends[2] == KitText.NEXT_RUN[4] and not ends[3] in KitText.NEXT_RUN.values(), " / ".join(ends))
	var again: MetaState = (load("res://scripts/meta/meta_state.gd") as GDScript).new()
	again.redirect(meta.path)
	_check("One more: it is saved", meta.kit_runs_held == 2 and again.kit_runs_held == 2, "%d, %d read back" % [meta.kit_runs_held, again.kit_runs_held])
	again.free()

	# All four from the start is a run beside it.
	meta.kit_runs_held = 0
	await _fresh(&"meteor", true)
	progress = run.progress
	menu = run.get_node(^"KitMenu")
	var all: int = run.owned_kits().size()
	await _end_run(true)
	_check("One more: All four has them all, and counts for nothing", all == 4 and meta.kit_runs_held == 0, "%d kits, %d held" % [all, meta.kit_runs_held])
	paused = false
	Engine.time_scale = 1.0


# --- when he asks ----------------------------------------------------------------

func _check_ask() -> void:
	await _begin(KitRunTuning.Comes.WHEN_ASKED, KitRunTuning.Many.ALL_FOUR, 0, &"plague")
	run._next_wave = 1.0e9
	progress.light = progress.cost() - 1.0
	await _tap(&"f")
	var not_yet: bool = menu.asks == &"" and progress.share() < 1.0
	progress.light = progress.cost() + 3.0
	await _let_run(40.0)
	_check("Ask: with the light for it nothing comes by itself", not_yet and _came().is_empty() and progress.share_text() == KitText.ASK_NOW, _told())
	await _tap(&"f")
	var rows: Array[String] = menu.option_texts()
	_check("Ask: F stops the game and shows him two", menu.asks == &"offer" and paused and rows.size() == 2, ", ".join(rows))
	await _press_row(1)
	await _ticks(2)
	var ways: bool = menu.asks == &"knack" and paused
	await _press_row(1)
	_check("Ask: he gets the one he picked, and pays for it", ways and not paused and run.plague().knack == KitKnack.GAZE and run.plague().known.is_empty()
			and absf(progress.light - 3.0) < 0.1, "%.1f light left" % progress.light)
	progress.light = 999.0
	await _tap(&"f")
	await _press_row(1)
	_check("Ask: once he has one it is a harder blow", not paused and run.plague().step == 1, "%d" % run.plague().step)
	hands._down.clear()
	progress.light = 999.0
	await _tap(&"f")
	await _press_row(0)
	_check("Ask: or the ability", run.plague().knows(&"spores"), "")
	tuning.comes = KitRunTuning.Comes.BETWEEN_WAVES
	hands._down.clear()
	await _tap(&"f")
	_check("Ask: F asks for nothing in the other ways", menu.asks == &"", "")


# --- what he is told -------------------------------------------------------------

func _check_hints() -> void:
	meta.kit_hints.clear()
	await _begin(KitRunTuning.Comes.BETWEEN_WAVES, KitRunTuning.Many.TWO)
	hands.done[&"under"] = true
	await _let_run(48.0)
	var first: Array = log.filter(func(one: Dictionary) -> bool: return one.what == &"hint")
	_check("Told: one shared button while the first set comes", first.size() == 1 and first[0].at < 20.0, _told())
	await _let_run(66.0)
	var both: Array = log.filter(func(one: Dictionary) -> bool: return one.what == &"hint")
	_check("Told: one more with the next set, and not the button he found himself", both.size() == 2 and meta.kit_hints.has(&"over"), _told())
	await _begin(KitRunTuning.Comes.BETWEEN_WAVES, KitRunTuning.Many.TWO)
	await _let_run(48.0)
	_check("Told: never again in a later run", log.filter(func(one: Dictionary) -> bool: return one.what == &"hint").is_empty(), _told())


func _check_card() -> void:
	meta.kit_hints.assign([&"space", &"under", &"over", &"switch", &"auto", &"kit.plague", &"well"])
	await _begin(KitRunTuning.Comes.BETWEEN_WAVES, KitRunTuning.Many.TWO, 0, &"plague")
	run._next_wave = 1.0e9
	var hud: KitHud = run.get_node(^"KitHud")
	progress._give(run.plague(), &"spores")
	await _seconds(KitHud.CARD_SECONDS + 3.0)
	var stays: bool = hud._card.visible
	run.plague().used.emit(&"spores", false)
	await _seconds(0.5)
	_check("Card: a new ability's card stays until he has used it", stays and not hud._card.visible, "")
	progress._give(run.plague(), &"burst")
	await _seconds(KitHud.CARD_MOST + 1.0)
	_check("Card: but not for ever", not hud._card.visible, "")


# --- every way -------------------------------------------------------------------

## One number each in KitRunTuning, and any two of them go together.
func _check_every_way() -> void:
	var odd: Array[String] = []
	for comes: KitRunTuning.Comes in KitRunTuning.Comes.values():
		for many: KitRunTuning.Many in KitRunTuning.Many.values():
			for held in 3:
				await _begin(comes, many, held)
				progress.light = 9999.0
				await _let_run(3.0)
				var want: int = 4 if many == KitRunTuning.Many.ALL_FOUR else 2 + (held if many == KitRunTuning.Many.ONE_MORE_EACH_TIME else 0)
				if progress.kits_most != want or run.wave != 0 or run.outposts[0].hp <= 0.0 or progress.share_text().is_empty():
					odd.append("%d %d %d" % [comes, many, held])
	_check("Every way: all nine begin", odd.is_empty(), ", ".join(odd))
	tuning.comes = KitRunTuning.Comes.BETWEEN_WAVES
	tuning.many = KitRunTuning.Many.ONE_MORE_EACH_TIME
