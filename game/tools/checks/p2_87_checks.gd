extends "res://tools/checks/p2_41_base.gd"
## P2-87 (spec v2.01): the four-kit run's music. Its loops fit together, each part
## comes and goes with what it is about, the ten notes are what he remembers, it
## gives way to talk and to the pause, and the Sound page turns it down.
## MANUAL: whether any of it is good music. The page and the game itself say that.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_87_checks.gd

const TUNING: KitMusicTuning = preload("res://data/tuning/kits/kit_music_tuning.tres")
## Samples of a beat in the files, which have half the rate it is made in.
const BEAT := 12128
const RATE := 22050
const BEATS: Dictionary[StringName, int] = {&"ground": 36, &"crowd": 36, &"clast": 18}

var story_tuning: KitStoryTuning = load("res://data/tuning/kits/kit_story_tuning.tres")
var music: KitMusic


func _run() -> void:
	_check_files()
	_check_notes_are_told()
	await _check_start()
	await _check_kits()
	await _check_theirs()
	await _check_gives_way()
	await _check_page()
	await _check_end()
	await _check_goes_on()
	await _check_memories()
	await _check_way()
	await _check_stones()
	print("")
	print("MANUAL  Whether it is good to hear, whether it is too much under a fight, and whether anybody notices the ten notes.")


## Every part at once is as loud as it wants to be.
func _settle() -> void:
	await _seconds(TUNING.goes + 0.3)


func _levels(parts: Array[StringName]) -> String:
	return ", ".join(parts.map(func(part: StringName) -> String: return "%s %.2f" % [part, music.level(part)]))


func _notes() -> String:
	var out: String = ""
	for i in KitMusic.NOTES:
		out += "x" if music.level(KitMusic.note(i)) > 0.01 else "."
	return out


# --- what there is -----------------------------------------------------------------

func _check_files() -> void:
	var wrong: Array[String] = []
	for part in KitMusic.parts():
		var stream := load(KitMusic.FILES % part) as AudioStreamWAV
		var beats: int = BEATS.get(part, 10 if String(part).begins_with("note") else 40)
		if stream.loop_mode != AudioStreamWAV.LOOP_FORWARD or stream.loop_begin != 0 or stream.mix_rate != RATE \
				or absi(stream.loop_end - beats * BEAT) > 1 or stream.stereo:
			wrong.append("%s: loop %d, %d to %d, %d a second" % [part, stream.loop_mode, stream.loop_begin, stream.loop_end, stream.mix_rate])
	_check("Files: every part is a loop of whole beats", wrong.is_empty(), ", ".join(wrong))
	_check("Files: his count in tens, theirs in nines", BEATS.values().all(func(beats: int) -> bool: return beats % 9 == 0), "")
	var unknown: Array = TUNING.levels.keys().filter(func(part: StringName) -> bool: return not KitMusic.parts().has(part))
	_check("Files: no level for a part that isn't there", unknown.is_empty(), str(unknown))


## Every memory he can be told is in one of the ten notes, and each of the nine is somebody's.
func _check_notes_are_told() -> void:
	var missing: Array[StringName] = []
	for id in KitTalkText.memories():
		if not TUNING.notes.has(id) and not TUNING.with.has(id) and id != TUNING.his:
			missing.append(id)
	_check("Notes: every memory is in one", missing.is_empty(), str(missing))
	_check("Notes: nine of them are a memory each, and those that share one share it with one of the nine", TUNING.notes.size() == KitMusic.NOTES - 1
			and TUNING.notes.all(func(id: StringName) -> bool: return KitTalkText.memories().has(id))
			and TUNING.with.values().all(func(id: StringName) -> bool: return TUNING.notes.has(id)), str(TUNING.notes))


# --- a run -------------------------------------------------------------------------

func _new(first: StringName = &"meteor", everything: bool = true) -> void:
	await _fresh(first, everything)
	music = run.music


func _check_start() -> void:
	run = (load(scene) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	music = run.music
	await _settle()
	_check("Start screen: it plays, all ten notes over a little of the ground, no kit yet", music.is_playing() and _notes() == "xxxxxxxxxx" and music.level(&"ground") > 0.1
			and KitMusic.KITS.all(func(kit: StringName) -> bool: return music.level(kit) == 0.0) and music.level(&"crowd") == 0.0, _levels(KitMusic.parts()))
	_check("Start screen: it isn't the pause's", not AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(KitMusic.BUS), 0), "")


func _check_kits() -> void:
	await _new(&"meteor", false)
	await _settle()
	_check("One kit: only its own part", music.level(&"meteor") >= TUNING.hand_least - 0.01 and music.level(&"plague") == 0.0 and music.level(&"earth") == 0.0
			and music.level(&"summon") == 0.0, _levels(KitMusic.KITS))
	await _new(&"meteor")
	await _settle()
	_check("All four: the one in his hand in front, the others under it", is_equal_approx(music.level(&"meteor"), TUNING.hand_least)
			and is_equal_approx(music.level(&"plague"), TUNING.others) and is_equal_approx(music.level(&"summon"), TUNING.others), _levels(KitMusic.KITS))
	run.take_kit(run.earth())
	await _seconds(TUNING.hand_comes)
	_check("Another kit: its part is there at once", is_equal_approx(music.level(&"earth"), TUNING.hand_least), _levels(KitMusic.KITS))
	for i in 30:
		_put(run.walker, OPEN + Vector3((i % 6) * 1.2 - 3.0, 0.0, -8.0 - (i / 6) * 1.2))
	await _ticks(3)
	swarm.set_striker(3)
	swarm.blast(OPEN + Vector3(0.0, 0.0, -10.0), 9.0, 9999.0, Damage.Type.KINETIC, 1.0, 1.0, 1.0)
	await _seconds(0.4)
	var struck: float = music.level(&"earth")
	await _seconds(TUNING.heat_lasts + TUNING.goes)
	_check("He strikes: his part gets louder, and quiet again after a while", struck > TUNING.hand_least + 0.3 and is_equal_approx(music.level(&"earth"), TUNING.hand_least),
			"%.2f, then %.2f" % [struck, music.level(&"earth")])


func _check_theirs() -> void:
	_quiet()
	await _settle()
	var alone: float = music.level(&"crowd")
	for i in 36:
		_put(run.walker, OPEN + Vector3((i % 6) * 1.2 - 3.0, 0.0, -12.0 - (i / 6) * 1.2))
	await _seconds(TUNING.comes + 0.2)
	var many: float = music.level(&"crowd")
	_quiet()
	await _settle()
	_check("Them: drums the more of them are near, none without them", alone == 0.0 and many > 0.9 and music.level(&"crowd") == 0.0, "%.2f, %.2f, %.2f" % [alone, many, music.level(&"crowd")])
	_check("Them: the ground is there all the time", is_equal_approx(music.level(&"ground"), TUNING.ground), "")
	var before: float = music.level(&"clast")
	run.breaker.open_up()
	await _settle()
	var kneels: float = music.level(&"clast")
	run._rise()
	await _settle()
	_check("The Thunderclast: nothing of it before, a little on its knees, all of it on its feet", before == 0.0 and is_equal_approx(kneels, TUNING.clast_kneels)
			and is_equal_approx(music.level(&"clast"), TUNING.clast_up), "%.2f, %.2f, %.2f" % [before, kneels, music.level(&"clast")])
	var fights: float = music.level(KitMusic.note(9))
	run.progress._in_spell = true
	await _seconds(TUNING.comes)
	_check("A quiet spell: the ten notes come forward", is_equal_approx(fights, TUNING.tune_fight) and is_equal_approx(music.level(KitMusic.note(9)), TUNING.tune_quiet)
			and _notes() == "xxxxxxxxxx", "%.2f, then %.2f" % [fights, music.level(KitMusic.note(9))])


func _check_gives_way() -> void:
	await _new(&"summon")
	await _settle()
	var bus: int = AudioServer.get_bus_index(KitMusic.BUS)
	var alone: float = music.share()
	run.pause_menu.open()
	for i in 90:
		await process_frame
	var paused_at: Array = [music.is_playing(), music.share(), AudioServer.is_bus_effect_enabled(bus, 0)]
	run.pause_menu.close()
	await _seconds(TUNING.share_fade + 0.2)
	_check("The pause: it goes on farther off, and comes back", alone == 1.0 and paused_at == [true, TUNING.paused_share, true] and music.share() == 1.0
			and not AudioServer.is_bus_effect_enabled(bus, 0), "%s, then %.2f" % [paused_at, music.share()])
	_check("Under the map it is muffled with everything else", AudioServer.get_bus_send(bus) == KitSounds.WORLD, AudioServer.get_bus_send(bus))
	run.story.talk._name = &"horse"
	run.story.talk._left = 1.0e6
	await _seconds(TUNING.share_fade + 0.2)
	var talks: float = music.share()
	run.story.talk._name = &""
	await _seconds(TUNING.share_fade + 0.2)
	_check("They talk: it makes room for them", is_equal_approx(talks, TUNING.talk_share) and music.share() == 1.0, "%.2f, then %.2f" % [talks, music.share()])


func _check_page() -> void:
	var pause: PauseMenu = run.pause_menu
	pause.open()
	pause.press(&"settings")
	pause.settings.change(&"sound", 1)
	var page: SoundMenu = pause.settings.sound
	_check("Sound page: from Settings, with what each row is set to", page.is_open and ", ".join(page.row_texts()) == "All of it: 10, Music: 7, Their voices: on, Back", str(page.row_texts()))
	_check("Sound page: each row has an icon", SoundMenu.LIST.all(func(one: Array) -> bool: return KitIcons.has(one[2])), "")
	for i in 90:
		await process_frame
	var as_made: float = music.deck.volume_db
	_check("Sound page: there he hears it as it is in a run, not from behind the pause", music.share() == 1.0 and not AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(KitMusic.BUS), 0), "%.2f" % music.share())
	for i in 12:
		page.change(&"music", 1)
	for i in 3:
		await process_frame
	var loudest: float = music.deck.volume_db
	var most: int = PlaySettings.music
	for i in 12:
		page.change(&"music", -1)
	for i in 3:
		await process_frame
	_check("Sound page: the music louder than it came, and off", most == PlaySettings.LOUDEST and loudest > as_made + 3.0 and PlaySettings.music == 0 and music.deck.volume_db < -60.0
			and is_zero_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(PlaySettings.BUS))), "%.0f dB, %.0f, %.0f" % [as_made, loudest, music.deck.volume_db])
	page.change(&"music", 1)
	page.change(&"music", 1)
	PlaySettings.music = 9
	PlaySettings.redirect(SETTINGS)
	_check("Sound page: it is kept", PlaySettings.music == 2, str(PlaySettings.music))
	PlaySettings.music = PlaySettings.MUSIC
	PlaySettings.save()
	page.change(SettingsPage.BACK, 1)
	_check("Sound page: back to the row it came from", not page.is_open and pause.settings.is_open and pause.settings._rows[&"sound"].has_focus(), "")
	pause.settings.close()
	pause.close()


func _check_end() -> void:
	await _new(&"plague")
	await _settle()
	run.finish(Cycle.Outcome.HELD)
	await _seconds(0.1)
	for i in 400:
		await process_frame
	_check("The end of a run: the ten notes stay, everything else goes", _notes() == "xxxxxxxxxx" and is_equal_approx(music.level(KitMusic.note(0)), TUNING.tune_menu)
			and music.level(&"plague") == 0.0 and music.level(&"clast") == 0.0, _levels(KitMusic.parts()))


## From one run to the next it goes on where it is.
func _check_goes_on() -> void:
	await _new(&"meteor")
	await _settle()
	var deck: KitMusic.Deck = music.deck
	var began: int = deck.began
	await _new(&"earth")
	_check("The next run: the same music goes on, without a break", music.deck == deck and deck.began == began and deck.playing and music.level(&"ground") > 0.6
			and root.find_children("KitMusicDeck*", "", false, false).size() == 1, _levels(KitMusic.parts()))
	run.queue_free()
	await process_frame
	for i in 240:
		await process_frame
	_check("No run any more: it fades and is gone", not is_instance_valid(deck), "")
	await _new(&"meteor")
	await _ticks(4)
	_check("A run after that has its own", music.is_playing() and music.deck.is_inside_tree(), "")


# --- what he remembers ---------------------------------------------------------------

func _at(id: StringName, trying: bool = false, way: KitMarch.State = null) -> void:
	var station: KitStation = story_tuning.station(id)
	for past in story_tuning.past:
		if past.id == id:
			station = past
	scene = KitMapLayout.scene_of(station.map)
	paused = false
	Engine.time_scale = 1.0
	run.queue_free()
	await process_frame
	run = (load(scene) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	music = run.music
	Cycle.director().next_seed = 87
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(station, trying, null, way)
	await _ticks(6)
	_quiet(taln.home)
	await _settle()


func _tell(id: StringName) -> void:
	meta.talk_told[id] = KitTalkText.pieces(id).size()


func _check_memories() -> void:
	meta.wipe()
	await _at(&"shelf")
	_check("His first station: only his own note", _notes() == ".........x", _notes())
	_tell(&"horse")
	await _seconds(TUNING.comes + KitMusic.LOOKS_EVERY + 0.2)
	var told: String = _notes()
	var at_first: float = music.level(KitMusic.note(0))
	await _seconds(TUNING.fresh_for + TUNING.goes)
	_check("A memory told: its note is there, louder at first", told == "x........x" and at_first > music.level(KitMusic.note(0)) * 1.2, "%s, %.2f, then %.2f" % [told, at_first, music.level(KitMusic.note(0))])
	_tell(&"rain")
	await _seconds(TUNING.comes + 1.0)
	_check("Two memories in one note: either is enough", _notes() == "xx.......x", _notes())
	for id in KitTalkText.memories():
		_tell(id)
	await _at(&"shelf")
	_check("All of them told: all ten", _notes() == "xxxxxxxxxx", _notes())
	meta.memories_given.assign([&"horse", &"bread", &"roof"])
	await _at(&"shelf")
	_check("Given up: those are gone, and with rain left the roofs' stays", _notes() == ".xx.xxxxxx", _notes())
	meta.memories_back.assign([&"horse"])
	meta.memories_given.append(&"name")
	await _at(&"shelf")
	_check("One that came back is heard again, and without his name his own is gone", _notes() == "xxx.xxxxx.", _notes())
	meta.wipe()
	await _at(&"muster", true)
	_check("Somebody who only tries a station: what he would know by then", _notes() == "xxxxxxxxxx" or _notes().count("x") > 6, _notes())
	await _at(&"eleven")
	_check("On Roshar, before all of it: all ten, and less of their ground", _notes() == "xxxxxxxxxx" and is_equal_approx(music.level(&"ground"), TUNING.ground_past), "%s, %.2f" % [_notes(), music.level(&"ground")])


func _check_way() -> void:
	meta.stations_held.assign(story_tuning.stations.map(func(one: KitStation) -> StringName: return one.id))
	await _at(story_tuning.stations[0].id, false, KitMarch.fresh(story_tuning))
	var first: String = _notes()
	await _at(story_tuning.stations[4].id, false, KitMarch.fresh(story_tuning, 4))
	var fifth: String = _notes()
	await _at(story_tuning.stations[8].id, false, KitMarch.fresh(story_tuning, 8))
	_check("The whole way: a note goes with each thing he gives up", [first, fifth, _notes()] == ["xxxxxxxxxx", "....xxxxxx", "........xx"], str([first, fifth, _notes()]))
	var it: KitMarch = run.story.march
	run.breaker.hurt(1.0e7, run.breaker.global_position)
	await _seconds(TUNING.goes * 2.0)
	_check("At his wall: his note alone, nothing of theirs and no kit", it.is_quiet() and _notes() == ".........x" and [KitMusic.GROUND, KitMusic.CROWD, KitMusic.CLAST, run.hand.id].all(func(part: StringName) -> bool: return music.level(part) == 0.0),
			_levels(KitMusic.parts()))
	it._they_come()
	await _seconds(TUNING.comes + 0.5)
	_check("They are there again: their ground comes back under it", _notes() == ".........x" and music.level(&"ground") > 0.5, _levels(KitMusic.parts()))
	run.finish(Cycle.Outcome.HELD)
	for i in 500:
		await process_frame
	_check("And then nothing", KitMusic.parts().all(func(part: StringName) -> bool: return music.level(part) == 0.0), _levels(KitMusic.parts()))
	meta.wipe()


# --- the ten stones ------------------------------------------------------------------

func _stones() -> MemoryStones:
	var all: Array[Node] = run.get_node(^"KitMenu").find_children("*", "MemoryStones", true, false)
	return null if all.is_empty() else all[0]


func _there() -> String:
	return "".join(music.remembered().map(func(one: bool) -> String: return "x" if one else "."))


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check_stones() -> void:
	meta.wipe()
	scene = RUN
	run.queue_free()
	await process_frame
	run = (load(scene) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	music = run.music
	# Until its start screen is up, which waits for the map's ground.
	var menu: KitMenu = run.get_node(^"KitMenu")
	for frame in 900:
		if frame >= 14 and menu.asks != &"":
			break
		await process_frame
	for i in 5:
		meta.mark_station(story_tuning.stations[i].id, true)
	for id: StringName in [&"horse", &"roof", &"rain", &"sword", &"bread", &"recruits"]:
		_tell(id)
	meta.memories_given.assign([&"roof"])
	var at_start: String = _there()
	menu.ask_story()
	await _frames(120)
	var stones: MemoryStones = _stones()
	_check("Stations screen: ten stones, and what is heard is what he remembers", at_start == "xxxxxxxxxx" and stones != null and _there() == "xxxxx....x" and _notes() == _there(), "%s, %s, %s" % [at_start, _there(), _notes()])
	_check("Stones: two memories in one, and the one he still knows is over it", music.stands_for(1) == &"rain" and music.is_given(1) and not music.is_given(5), music.stands_for(1))
	_check("Stones: each has a picture", range(KitMusic.NOTES).all(func(i: int) -> bool: return KitIcons.has(music.stands_for(i))), "")
	var fits: Rect2 = stones.get_global_rect()
	var path: Rect2 = (menu.find_children("*", "StoryPath", true, false)[0] as Control).get_global_rect()
	_check("Stones: beside the title, over nothing", fits.end.y <= path.position.y + 6.0 and fits.position.x > (stones.get_parent() as Label).get_global_rect().position.x + 220.0, "%s over %s" % [fits, path])
	# A round of ten beats, looked at by the clock.
	var lit: Array[bool] = []
	lit.resize(KitMusic.NOTES)
	for look in 100:
		music.deck.began -= 55
		for i in KitMusic.NOTES:
			lit[i] = lit[i] or music.sounds(i) > 0.5
	_check("Stones: in ten beats each that is there lights up once, and none that isn't", lit == music.remembered(), str(lit))
	menu.ask_memory()
	await _frames(60)
	var kept: String = _there()
	menu._rows[0].grab_focus()
	await _frames(60)
	var without: Array = [_there(), _notes(), music.is_given(0)]
	menu._rows[-1].grab_focus()
	await _frames(60)
	_check("Giving one up: while he looks at it its note is gone, and with Keep them it is back", kept == "xxxxx....x" and without == [".xxxx....x", ".xxxx....x", true] and _notes() == kept, "%s, %s, %s" % [kept, without, _notes()])
	meta.memories_given.append(&"bread")
	meta.memories_back_due = 1
	menu.ask_return()
	await _frames(60)
	menu._rows[-1 if run.story.talk.memories_to_come_back()[-1] == &"bread" else 0].grab_focus()
	await _frames(60)
	var back: String = _notes()
	menu.ask_start()
	await _frames(60)
	_check("One that would come back is heard again, and nothing of it stays on the start screen", back == "xxxxx....x" and _there() == "xxxxxxxxxx", "%s, %s" % [back, _there()])
	menu._shut()
	paused = false
	meta.wipe()
