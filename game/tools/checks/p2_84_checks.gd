extends "res://tools/checks/p2_41_base.gd"
## P2-84 (spec v1.98): the four-kit run's own sounds. Every one that is asked for
## is there, what happens is heard, what goes on comes and goes with what it is
## about, under the map it is muffled, voices follow the words on the screen, and
## menus answer.
## MANUAL: whether any of it sounds good. The page and the game itself say that.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_84_checks.gd

const DIR := "res://art/sounds/kits"
const TUNING: KitSoundTuning = preload("res://data/tuning/kits/kit_sound_tuning.tres")

var story_tuning: KitStoryTuning = load("res://data/tuning/kits/kit_story_tuning.tres")
var sounds: KitSounds


func _run() -> void:
	_check_files()
	_check_scale()
	_check_voices()
	await _new(&"meteor")
	await _check_meteor()
	await _check_others()
	await _check_many()
	await _check_struck()
	await _check_under()
	await _check_place()
	await _check_talk()
	await _check_menu()
	_check_kept()


func _new(first: StringName) -> void:
	await _fresh(first, true)
	sounds = run.sounds


func _count(cue: StringName) -> int:
	return sounds.heard.get(cue, 0)


# --- what there is -----------------------------------------------------------------

func _scripts(folder: String) -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			out.append(folder.path_join(file))
	for inside in DirAccess.get_directories_at(folder):
		out.append_array(_scripts(folder.path_join(inside)))
	return out


func _check_files() -> void:
	var asked: Dictionary[String, bool] = {}
	var call_of := RegEx.create_from_string("(?:sounds\\.play|sounds\\.tell|sounds\\.play_until|\\btell|\\bplay|(?:tell|play)\\.bind\\(|play_later\\([^,&]+,|UiSounds\\.play|_follow\\(&\"\\w+\",) ?\\(?&\"(\\w+)\"(?: if [^,)]*? else &\"(\\w+)\")?")
	for file in _scripts("res://scripts/kits") + _scripts("res://scripts/ui"):
		for found in call_of.search_all(FileAccess.get_file_as_string(file)):
			for i in [1, 2]:
				if not found.get_string(i).is_empty():
					asked[found.get_string(i)] = true
	# Which of two or three it is.
	for cue in ["braize", "dark", "back"]:
		asked[cue] = true
	for kit: StringName in KitMarch.KITS:
		asked["take_" + kit] = true
	for voice in KitSounds.VOICES:
		asked[voice] = true
	for place in ["day", "dusk", "night", "lake", "pass"]:
		asked[(load("res://data/tuning/kits/kit_place_%s.tres" % place) as KitPlaceTuning).sound] = true
	var missing: Array = asked.keys().filter(func(cue: String) -> bool: return KitSounds.files_of(cue).is_empty())
	_check("Files: whatever the game asks for is there", asked.size() > 90 and missing.is_empty(), "%d asked for, missing: %s" % [asked.size(), missing])
	var there: Dictionary[String, int] = {}
	for file in ResourceLoader.list_directory(DIR):
		there[file.get_basename().rsplit("_", true, 1)[0]] = there.get(file.get_basename().rsplit("_", true, 1)[0], 0) + 1
	var idle: Array = there.keys().filter(func(cue: String) -> bool: return not asked.has(cue))
	_check("Files: and nothing lies there that nobody plays", there.size() > 90 and idle.is_empty(), "%d there, not asked for: %s" % [there.size(), idle])
	var bare: Array = asked.keys().filter(func(cue: String) -> bool: return not TUNING.levels.has(StringName(cue)))
	var odd: Array = TUNING.levels.keys().filter(func(cue: StringName) -> bool: return not asked.has(cue))
	_check("Files: each has its level in the tuning, and only those", bare.is_empty() and odd.is_empty(), "without: %s, nobody's: %s" % [bare, odd])
	var loops: Array = [&"braize", &"dark", &"day", &"night", &"below_all", &"swarm", &"rush", &"skid", &"wind", &"heart"]
	var bad: Array = there.keys().filter(func(cue: String) -> bool:
		return KitSounds.files_of(cue).any(func(one: AudioStreamWAV) -> bool: return (one.loop_mode != AudioStreamWAV.LOOP_DISABLED) != (StringName(cue) in loops)))
	_check("Files: what goes on loops, and nothing else does", bad.is_empty(), str(bad))
	var layout: Array[String] = []
	for bus in [&"World", &"Talk", &"Menu"]:
		layout.append(AudioServer.get_bus_send(AudioServer.get_bus_index(bus)))
	_check("Buses: M and the Sound row count for all of them", layout.all(func(to: String) -> bool: return to == "Lane"), str(layout))


func _check_scale() -> void:
	var steps: Array = range(7).map(func(i: int) -> float: return 12.0 * log(KitSounds.up(i)) / log(2.0))
	var so: bool = true
	for i in 7:
		so = so and absf(steps[i] - [0, 3, 5, 7, 10, 12, 15][i]) < 0.01
	_check("In a row: each is one step of his scale higher, and it ends somewhere", so and KitSounds.up(40) == KitSounds.up(10), str(steps))


# --- voices ------------------------------------------------------------------------

func _check_voices() -> void:
	var counts: Array = ["horse", "roof", "anything", "you", "stone", "remember", "3", "moves", "walked", "horses", "waited", "shed"].map(func(word: String) -> int: return KitVoices.vowels_of(word).size())
	_check("Voices: a sound for each syllable", counts == [1, 1, 3, 1, 1, 3, 1, 1, 1, 2, 2, 1], str(counts))
	var line: String = "Seven years, and you never asked?"
	var once: Array[Dictionary] = KitVoices.syllables(KitTalkText.TALN, line, TUNING)
	var again: Array[Dictionary] = KitVoices.syllables(KitTalkText.TALN, line, TUNING)
	var plain: Array[Dictionary] = KitVoices.syllables(KitTalkText.TALN, "Seven years, and you never asked.", TUNING)
	_check("Voices: a line sounds the same each time, up at the end of a question, down at the end of a sentence",
			once == again and once[-1].pitch > once[-2].pitch and plain[-1].pitch < plain[-2].pitch, "%.2f, %.2f" % [once[-1].pitch, plain[-1].pitch])
	var out: Array[String] = []
	var talk: KitTalkTuning = load("res://data/tuning/kits/kit_talk_tuning.tres")
	for pool: StringName in KitTalkText.BOOK:
		for piece: Array in KitTalkText.pieces(pool):
			for said: Array in piece:
				var all: Array[Dictionary] = KitVoices.syllables(said[0], said[1], TUNING)
				var files: int = KitSounds.files_of(KitVoices.cue_of(said[0])).size()
				if all.is_empty() or all.any(func(one: Dictionary) -> bool: return one.file < 0 or one.file >= files):
					out.append(said[1])
				elif all[-1].at > talk.seconds(said[1]) * 1.6:
					out.append("%s (%.1f s)" % [said[1], all[-1].at])
	_check("Voices: every line of the book has one, and nobody is far behind his words", out.is_empty(), str(out.slice(0, 4)))


# --- his kits ----------------------------------------------------------------------

func _check_meteor() -> void:
	_look_at(OPEN + Vector3(0.0, 0.0, -14.0))
	hands.press(Kit.RIGHT)
	await _ticks(50)
	var winds: float = sounds.bed(&"wind")
	hands.release(Kit.RIGHT)
	await _ticks(20)
	_check("Meteor: he winds up, and it is over with the throw", winds > 0.2 and sounds.bed(&"wind") < 0.02 and _count(&"throw") == 1,
			"%.2f, then %.3f, throws %d" % [winds, sounds.bed(&"wind"), _count(&"throw")])
	var rush: float = sounds.bed(&"rush")
	await _until_down()
	await _ticks(3)
	_check("Meteor: air past him while he flies, and one landing", rush > 0.05 and _count(&"land") == 1 and _count(&"down") == 0,
			"%.2f, land %d, down %d" % [rush, _count(&"land"), _count(&"down")])
	await _seconds(2.0)
	_check("Meteor: standing there he hears none of it", sounds.bed(&"rush") < 0.02 and sounds.bed(&"skid") < 0.02, "%.3f, %.3f" % [sounds.bed(&"rush"), sounds.bed(&"skid")])
	_quiet()
	hands.press(Kit.LEFT)
	await _ticks(2)
	hands.release(Kit.LEFT)
	var missed: Array = [_count(&"fist"), _count(&"swing")]
	await _seconds(1.0)
	_put(run.brute, taln.global_position + KitTaln.way(camera.yaw) * 1.4)
	await _ticks(3)
	hands.press(Kit.LEFT)
	await _ticks(2)
	hands.release(Kit.LEFT)
	_check("Meteor: a strike that finds nobody sounds like it", missed == [0, 1] and _count(&"fist") == 1, "%s, then fist %d" % [missed, _count(&"fist")])
	_quiet()
	await _tap(&"space")
	await _until_down()
	await _ticks(3)
	_check("A leap, and he comes down from it softer", _count(&"leap") == 1 and _count(&"down") + _count(&"land") == 2, "leap %d, down %d, land %d" % [_count(&"leap"), _count(&"down"), _count(&"land")])
	hands.by_player = false
	var steps: int = _count(&"step")
	hands.walk(Vector2(0.0, -1.0))
	await _seconds(2.0)
	hands.walk(Vector2.ZERO)
	steps = _count(&"step") - steps
	_check("He walks: a step for each foot", steps >= 5 and steps <= 14, "%d in two seconds" % steps)


func _check_others() -> void:
	_quiet()
	hands.take(run.plague())
	_look_at(OPEN + Vector3(0.0, 0.0, -14.0))
	for i in 3:
		_put(run.walker, OPEN + Vector3(i * 0.8 - 0.8, 0.0, -6.0))
	await _ticks(3)
	hands.press(Kit.LEFT)
	await _ticks(4)
	hands.release(Kit.LEFT)
	await _seconds(0.5)
	for slot: int in run.plague().near(OPEN + Vector3(0.0, 0.0, -6.0), 4.0):
		swarm.infect_enemy(slot, 0)
	_check("Plaguebringer: in his hand, and a thorn", _count(&"take_plague") == 1 and _count(&"thorn") >= 1, "%d, %d" % [_count(&"take_plague"), _count(&"thorn")])
	hands.take(run.earth())
	run.earth().stone = 99.0
	hands.press(Kit.LEFT)
	await _ticks(2)
	hands.release(Kit.LEFT)
	hands.press(Kit.RIGHT)
	await _ticks(6)
	hands.release(Kit.RIGHT)
	await _seconds(0.6)
	_check("Earthshaper: his spikes and his wall", _count(&"spikes") >= 1 and _count(&"wall") == 1, "%d, %d" % [_count(&"spikes"), _count(&"wall")])
	hands.take(run.summon())
	hands.press(Kit.LEFT)
	await _ticks(2)
	hands.release(Kit.LEFT)
	hands.toggle_auto(0)
	hands.toggle_auto(0)
	await _ticks(4)
	_check("Summoner: a bolt; and a kit's auto on and off", _count(&"bolt") >= 1 and _count(&"auto_on") == 1 and _count(&"auto_off") == 1,
			"%d, %d, %d" % [_count(&"bolt"), _count(&"auto_on"), _count(&"auto_off")])
	# What takes a while says that it is back.
	var was: int = _count(&"ready")
	run.hand.cool(&"giant", TUNING.ready_least + 0.4)
	run.hand.cool(&"call", TUNING.ready_least * 0.5)
	await _seconds(TUNING.ready_least + 1.0)
	_check("Ready again: only what took long says so", _count(&"ready") - was == 1, "%d" % (_count(&"ready") - was))
	was = _count(&"notyet")
	hands.refused.emit(&"q")
	_check("Not ready: a press that does nothing is heard", _count(&"notyet") == was + 1, "")


# --- them --------------------------------------------------------------------------

func _check_many() -> void:
	_quiet()
	await _seconds(2.5)
	var alone: float = sounds.bed(&"swarm")
	for i in 30:
		_put(run.walker, OPEN + Vector3((i % 6) * 1.2 - 3.0, 0.0, -8.0 - (i / 6) * 1.2))
	await _seconds(2.0)
	_check("Them: louder the more there are near him", alone < 0.01 and sounds.bed(&"swarm") > 0.15, "%.3f, then %.2f" % [alone, sounds.bed(&"swarm")])
	var dice: int = run.rng.state
	var was: int = _count(&"dies")
	swarm.set_striker(1)
	swarm.blast(OPEN + Vector3(0.0, 0.0, -10.0), 9.0, 9999.0, Damage.Type.KINETIC, 1.0, 1.0, 1.0)
	await _seconds(0.6)
	var heard: int = _count(&"dies") - was
	_check("Them: thirty at once are heard, a few for all of them", heard >= 3 and heard <= TUNING.kills_heard, "%d" % heard)
	was = _count(&"dies_big")
	var slot: int = _put(run.brute, OPEN + Vector3(0.0, 0.0, -8.0))
	await _ticks(2)
	swarm.strike(slot, 99999.0, Damage.Type.KINETIC, Vector3.ZERO)
	await _seconds(0.4)
	_check("Them: a brute breaks louder than the small ones", _count(&"dies_big") == was + 1, "%d" % (_count(&"dies_big") - was))
	was = _count(&"dies")
	_put(run.walker, OPEN + Vector3(0.0, 0.0, -8.0))
	await _ticks(2)
	swarm.clear_all()
	await _seconds(0.3)
	_check("Them: taken away isn't broken", _count(&"dies") == was, "%d" % (_count(&"dies") - was))
	_check("The run's dice are left alone", run.rng.state == dice, "")


func _check_struck() -> void:
	_quiet()
	await _seconds(0.5)
	var was: int = _count(&"hurt")
	var got: Array[float] = []
	var note := func(cue: StringName, gain: float, _pitch: float) -> void:
		if cue == &"hurt":
			got.append(gain)
	sounds.played.connect(note)
	taln.health.damage(4.0, Damage.Type.KINETIC)
	await _seconds(0.4)
	taln.health.damage(30.0, Damage.Type.KINETIC)
	await _seconds(0.4)
	sounds.played.disconnect(note)
	_check("He is struck: heard whoever it was, and more of it is louder", _count(&"hurt") == was + 2 and got[1] > got[0] * 1.3, str(got))
	taln.health.damage(9999.0, Damage.Type.KINETIC)
	await _ticks(3)
	var down: int = _count(&"gone")
	await _seconds(taln.body.down_seconds + 0.5)
	_check("He goes down, and stands again", down == 1 and _count(&"back") == 1, "%d, %d" % [down, _count(&"back")])
	# When every voice is taken, the Well is heard all the same.
	for i in TUNING.voices + 6:
		for cue: StringName in [&"clink", &"thud", &"sling", &"stomp", &"cannon", &"lands", &"plate", &"chunk", &"clay", &"pair"]:
			sounds._last.erase(cue)
			sounds.play(cue, taln.global_position)
	sounds.tell(&"well")
	_check("Too much at once: the Well is still heard", sounds.sounding(&"well") == 1, "%d of %d voices" % [sounds._voices.filter(func(v: AudioStreamPlayer2D) -> bool: return v.playing).size(), TUNING.voices])


func _check_under() -> void:
	_quiet()
	hands.take(run.meteor())
	await _seconds(0.5)
	var bus: int = AudioServer.get_bus_index(KitSounds.WORLD)
	var filter: AudioEffectLowPassFilter = AudioServer.get_bus_effect(bus, 0)
	var before: bool = AudioServer.is_bus_effect_enabled(bus, 0)
	hands.press(&"under")
	await _seconds(0.7)
	var there: Array = [AudioServer.is_bus_effect_enabled(bus, 0), roundi(filter.cutoff_hz), sounds.bed(&"below_all")]
	hands.release(&"under")
	hands.come_up()
	await _seconds(1.2)
	_check("Under the map everything above is muffled, and he hears the ground", not before and there[0] and there[1] == roundi(TUNING.under_cutoff) and there[2] > 0.05, str([before, there]))
	_check("Up again: clear", not AudioServer.is_bus_effect_enabled(bus, 0) and _count(&"under") == 1 and _count(&"rise") == 1, "under %d, rise %d" % [_count(&"under"), _count(&"rise")])


func _at(id: StringName) -> void:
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
	sounds = run.sounds
	Cycle.director().next_seed = 84
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(station)
	await _ticks(6)
	_quiet(taln.home)


func _check_place() -> void:
	var places: Dictionary[StringName, StringName] = {&"shelf": &"braize", &"descent": &"dark", &"eleven": &"day", &"night": &"night"}
	var got: Array[String] = []
	for id: StringName in places:
		await _at(id)
		await _seconds(1.5)
		if sounds._place() != places[id] or sounds.bed(&"place") < 0.02:
			got.append("%s has %s at %.3f" % [id, sounds._place(), sounds.bed(&"place")])
	_check("Each place has its own air: Braize, the dark, a day and a night on Roshar", got.is_empty(), str(got))


func _check_talk() -> void:
	await _at(&"shelf")
	run.story.talk.stopped.emit(&"x", 0, 1)
	Meta.state().talk_much = KitTalk.Much.NOTHING
	run.story.talk.reset()
	var before: Array = [_count(&"uma"), _count(&"taln")]
	run.story.spoke.emit(KitTalkText.TOAUMA, "Something moves. Under road.")
	await _seconds(2.4)
	var uma: int = _count(&"uma") - before[0]
	run.story.spoke.emit(KitTalkText.TALN, "I saw it before you did, and I have been walking toward it all this time.")
	await _seconds(0.8)
	var some: int = _count(&"taln") - before[1]
	run.story.talk.stopped.emit(&"x", 0, 1)
	await _seconds(1.5)
	_check("They talk: a syllable at a time, and cut short they stop", uma == 6 and some >= 3 and some <= 6 and _count(&"taln") - before[1] == some, "Toa'uma %d, Taln %d, then %d" % [uma, some, _count(&"taln") - before[1]])
	PlaySettings.voices = false
	run.story.spoke.emit(KitTalkText.TALN, "Nobody hears this.")
	await _seconds(1.5)
	PlaySettings.voices = true
	Meta.state().talk_much = KitTalk.Much.ALL
	_check("Voices off: only to read", _count(&"taln") - before[1] == some, "%d" % (_count(&"taln") - before[1] - some))


# --- menus -------------------------------------------------------------------------

func _ui(cue: StringName) -> int:
	return UiSounds.heard.get(cue, 0)


func _wake() -> void:
	UiSounds._hushed_at = -1000
	UiSounds._pressed_at = -1000


func _check_menu() -> void:
	var menu: KitMenu = run.get_node(^"KitMenu")
	UiSounds.heard.clear()
	menu.ask_story()
	await process_frame
	var opened: int = _ui(&"ui_move")
	_wake()
	menu._rows[1].grab_focus()
	await process_frame
	var moved: int = _ui(&"ui_move")
	menu._held = 0.0
	menu.press(1)
	await process_frame
	var pressed: int = _ui(&"ui_press")
	_wake()
	menu._held = 0.0
	menu.press(menu._rows.size() - 1)
	await process_frame
	_check("Menus: from row to row, a press, the way back; a page that comes up is still", opened == 0 and moved == 1 and pressed == 1 and _ui(&"ui_back") == 1,
			"opened %d, moved %d, pressed %d, back %d" % [opened, moved, pressed, _ui(&"ui_back")])
	menu._shut()
	paused = false
	_wake()
	var card: int = _ui(&"ui_card")
	var hud: KitHud = run.get_node(^"KitHud")
	hud._cards.append(["Name", "A line.", Color.WHITE, &"", &"cairn"])
	hud._card_left = 0.0
	hud._card_for = &""
	hud._teaches.clear()
	await _seconds(0.3)
	_check("Something new to read is heard", _ui(&"ui_card") >= card + 1, "%d" % (_ui(&"ui_card") - card))


func _check_kept() -> void:
	PlaySettings.voices = false
	PlaySettings.save()
	PlaySettings.voices = true
	PlaySettings.redirect(SETTINGS)
	_check("The Voices row is kept", not PlaySettings.voices, "")
	PlaySettings.voices = true
	PlaySettings.save()
