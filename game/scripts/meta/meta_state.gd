class_name Meta
extends Node
## Meta state that outlives a cycle (spec §9, §11.5), autoloaded as MetaState:
## per-skill caps, banked Agony, whether Catalysis is unlocked, whether the
## Return sequence has been seen, the chosen Aspect and the opened gates
## (P2-10), the gates a breaker has revealed (P2-23) and the skills Taln
## has owned (P2-24), how many four-kit runs he has Held (P2-43), and his
## story's stations and the count of its runs (P2-51), with what has been told
## there, the memories he has given up (P2-54), what he left on each map (P2-94)
## and which way each kit does something (P2-95); optional keys, so older files still load. Saved to user://meta.json as versioned JSON
## on every change, so quitting mid-cycle loses nothing already banked.
##
## Checks and bots call redirect() first so they never touch the player's file.
##
## Scripts reach it through Meta.state() rather than the autoload's global
## name: a --script run compiles its scripts before autoloads exist.

signal changed

const SCHEMA_VERSION := 1
const DEFAULT_PATH := "user://meta.json"
const TUNING := "res://data/tuning/meta_tuning.tres"

var tuning: MetaTuning = load(TUNING)
var path: String = DEFAULT_PATH
## His file couldn't be read, and what he has is from the one before it, or nothing.
## The start screen says so until he begins a run.
var damaged: SaveFile.Was = SaveFile.Was.FINE
## Raised caps by skill id; skills not listed are at their starting cap.
var caps: Dictionary[StringName, int] = {}
## Unspent banked Agony points.
var banked_agony: int = 0
## Every point ever banked, spent or not.
var banked_total: int = 0
var catalysis_unlocked: bool = false
var return_seen: bool = false
## The Aspect chosen for the next cycle (Design Doc v2.0 §10); empty for the default.
var aspect: StringName = &""
## Gates opened on the persistent map; they stay open (spec v1.4 #4).
var opened_gates: Array[StringName] = []
## Gates a fallen breaker has revealed; only these can be opened (P2-23).
var revealed_gates: Array[StringName] = []
## Every skill Taln has owned in any cycle (P2-24): the between-run screen
## offers cap raises for these and the next Aspect's starting kit.
var known_skills: Array[StringName] = []
## Four-kit runs he has Held (P2-43): each gives the next run one more kit.
var kit_runs_held: int = 0
## Shared buttons of that run he has used or been told of; he is told once.
var kit_hints: Array[StringName] = []
## Stations of his story he has Held (KitStation.id), and a mark for every run
## at one, Held or not (P2-51).
var stations_held: Array[StringName] = []
var station_marks: int = 0
## The fastest he has come down as Meteor in any run (m/s).
var fastest_landing: float = 0.0
## What else he did without at a station he had Held before, and Held it again
## (P2-76): the stations he knew that from.
var stations_again: Dictionary[StringName, Array] = {}
## How many times in a row the Well closed at a station (P2-109).
var stations_closed: Dictionary[StringName, int] = {}
## Desolations before Braize that he has played (KitStation.id), and the best of
## each: seconds, or how many got over (P2-57).
var past_best: Dictionary[StringName, float] = {}
## What Taln and Toa'uma have told each other (P2-54, KitTalkText): pieces told
## of each talk, the one they are at, how many lines of its next piece are out,
## and which pieces of a pool were used.
var talk_told: Dictionary[StringName, int] = {}
var talk_topic: StringName = &""
var talk_line: int = 0
var talk_used: Dictionary[StringName, Array] = {}
## Of a pool of remarks that is used up: in how many runs since they kept quiet about it.
var talk_rests: Dictionary[StringName, int] = {}
## How much they talk (KitTalk.Much): the player's own choice, his story begun
## again or not.
var talk_much: int = talk_first
## What it is for somebody who hasn't chosen: only calls (P2-172, KitTalk.Much). A file from
## before kept it as talk_much, and there it was all of it without anybody choosing.
static var talk_first: int = 1
## Memories he has given up, in that order, and how often he may still choose one.
var memories_given: Array[StringName] = []
var memories_due: int = 0
## Those of them that have come back to him (P2-76), and how often he may still
## choose one. What he got for them stays.
var memories_back: Array[StringName] = []
var memories_back_due: int = 0
## Which of its two ways each kit has at his stations (P2-95, KitKnack), and the
## stations he went back to and Held that he may still pick one for.
var knacks: Dictionary[StringName, StringName] = {}
var knacks_due: Array[StringName] = []
## The campaign (P2-176, KitTree): what he has put his points into, how often, and what each
## chapter has given him so far, one bit a point (KitTree.Point).
var tree: Dictionary[StringName, int] = {}
## What each thing in it has done so far (KitWorth), also if he has taken it back since.
var worth: Dictionary[StringName, int] = {}
var chapters: Dictionary[StringName, int] = {}
## Twice as many of them in the next chapter, and in every one until he takes it back.
var twice: bool = false
## The Final Desolation he is in (P2-177, KitFinal.State), the most years he ever held out
## in one, how many places he had behind him then, and how many he has been through.
var final: Dictionary = {}
var final_best: int = 0
var final_places: int = 0
var final_times: int = 0
## The whole way (P2-81, KitMarch.State): the one he is on, as he began the last
## third of it, how many places he ever got through, how often he has gone all of
## it and the quickest of those, in seconds.
var march: Dictionary = {}
var march_third: Dictionary = {}
var march_far: int = 0
var march_times: int = 0
var march_best: float = 0.0
## The cycle of Desolations he is in (KitCycle.State), how often he has been through one,
## and the most people that were alive at the end of one.
var cycle: Dictionary = {}
var cycle_times: int = 0
var cycle_best: int = 0
## Of a Desolation run (P2-178, KitRogue): the highest level he can begin at, and the one
## lesson people still know when he begins the next.
var cycle_level: int = 0
var cycle_keeps: StringName = &""
## What he left on each map of Braize (P2-94, KitRemains), by KitMapLayout.id:
## numbers and names only, as the file has them.
var left_there: Dictionary[StringName, Dictionary] = {}
## How many lights are out in what stands behind each map of Braize (P2-96,
## KitLandmark): one more for a run he Holds there, one fewer when the Well closes.
## And the maps he has had his first look at.
var lights_out: Dictionary[StringName, int] = {}
## A run in free play goes on until the Well closes (P2-144, KitOnward): his choice on the
## start screen, and his longest on each map: {fell: Thunderclasts, seconds}.
var goes_on: bool = false
## How many runs went well by now, one after the other (KitAnswer): more of them
## come. Under 0: fewer, since the Well closed.
var goes_well: int = 0
## The one of them that got away with a plate of his (P2-163, KitThief): {kind, name, times}, or
## empty. thief_last is what the last one was called.
var thief: Dictionary = {}
var thief_last: StringName = &""
var longest: Dictionary[StringName, Dictionary] = {}
var looked_at: Array[StringName] = []
## The best moment of each station and each place on the whole way (P2-139, KitMoment):
## numbers and names only. The pictures are files of their own beside this one.
var moments: Dictionary[StringName, Dictionary] = {}
## Where a light went out (1) or came back (-1) since they last said something about it.
var light_news: Dictionary[StringName, int] = {}
## What Toa'uma bet him (P2-116, KitBets): the stones in the pot for what he didn't
## do, how often he did it, how many he asks for the next time and what the last bet was.
var pot_stones: int = 0
var bets_done: int = 0
var bet_next: Dictionary[StringName, int] = {}
var bet_last: StringName = &""
## What a run is measured against (P2-118, KitNoticed): the most he ever had under one
## landing, one wall, and of the sick in one go; all of them he broke at his stations;
## what a run of his is like (seconds, how often under the map, ...), out of so many;
## and what they talked about after the last.
var most_ever: Dictionary[StringName, int] = {}
var broken_ever: int = 0
var usual: Dictionary[StringName, float] = {}
var usual_runs: int = 0
var noticed_last: StringName = &""
## How many of each kind he has brought down (KitPractice.ALL), and his fastest in practice.
var downed: Dictionary[StringName, int] = {}
var practice_best: Dictionary[StringName, float] = {}
## While he practises: he is told nothing for the first time, and none of it counts as told.
var hints_rest: bool = false


## The MetaState autoload.
static func state() -> Meta:
	return (Engine.get_main_loop() as SceneTree).root.get_node(^"MetaState") as Meta


func _ready() -> void:
	load_state()


## Switches to another save file and loads it (empty state if it's missing).
func redirect(new_path: String) -> void:
	path = new_path
	load_state()


func get_cap(id: StringName) -> int:
	return caps.get(id, starting_cap(id))


func starting_cap(id: StringName) -> int:
	return tuning.starting_cap_overrides.get(id, tuning.starting_cap)


## Banked points to raise id's cap by one; -1 once it's at the maximum.
func cap_raise_cost(id: StringName) -> int:
	var cap: int = get_cap(id)
	return -1 if cap >= tuning.max_cap else maxi(cap + tuning.cap_raise_cost_offset, 0)


## Spends banked Agony to raise id's cap by one (spec §9). False if it's at
## the maximum or there aren't enough points.
func raise_cap(id: StringName) -> bool:
	var cost: int = cap_raise_cost(id)
	if cost < 0 or banked_agony < cost:
		return false
	banked_agony -= cost
	caps[id] = get_cap(id) + 1
	_changed()
	return true


func bank_agony(points: int) -> void:
	if points <= 0:
		return
	banked_agony += points
	banked_total += points
	_changed()


## Debug: spendable points that were never banked (banked_total unchanged).
func grant(points: int) -> void:
	if points <= 0:
		return
	banked_agony += points
	_changed()


func unlock_catalysis() -> void:
	if not catalysis_unlocked:
		catalysis_unlocked = true
		_changed()


func set_aspect(id: StringName) -> void:
	if aspect != id:
		aspect = id
		_changed()


func is_gate_open(id: StringName) -> bool:
	return opened_gates.has(id)


func is_gate_revealed(id: StringName) -> bool:
	return revealed_gates.has(id)


func is_skill_known(id: StringName) -> bool:
	return known_skills.has(id)


## Marks a skill as owned at least once (P2-24). False if it already was.
func know_skill(id: StringName) -> bool:
	if is_skill_known(id):
		return false
	known_skills.append(id)
	_changed()
	return true


## Marks a gate revealed for good (P2-23). False if it already was.
func reveal_gate(id: StringName) -> bool:
	if is_gate_revealed(id):
		return false
	revealed_gates.append(id)
	_changed()
	return true


## Spends banked Agony to open a gate for good (spec v1.4 #4). False if it
## isn't revealed yet, is already open, or there aren't enough points.
func open_gate(id: StringName, cost: int) -> bool:
	if not is_gate_revealed(id) or is_gate_open(id) or banked_agony < cost:
		return false
	banked_agony -= cost
	opened_gates.append(id)
	_changed()
	return true


func hold_kit_run() -> void:
	kit_runs_held += 1
	_changed()


## So many of each kind more.
func bring_down(more: Dictionary) -> void:
	for id: StringName in more:
		downed[id] = downed.get(id, 0) + int(more[id])
	_changed()


## So long one took him in practice. True if he had been slower before.
func was_as_fast(id: StringName, seconds: float) -> bool:
	var before: float = practice_best.get(id, 0.0)
	if before > 0.0 and seconds >= before:
		return false
	practice_best[id] = seconds
	_changed()
	return before > 0.0


## Whoever has one of his plates now, or nobody, and what the last one was called.
func set_thief(whoever: Dictionary, last: StringName) -> void:
	thief = whoever
	thief_last = last
	_changed()


func set_goes_well(steps: int) -> void:
	goes_well = steps
	_changed()


func set_goes_on(on: bool) -> void:
	goes_on = on
	_changed()


## So many Thunderclasts down on this map in one run, and so long. True if he had been
## there like that before, and has come farther now.
func came_far(map: StringName, fell: int, seconds: float) -> bool:
	var had: Dictionary = longest.get(map, {})
	if not had.is_empty() and (fell < int(had.fell) or (fell == int(had.fell) and seconds <= float(had.seconds))):
		return false
	longest[map] = {"fell": fell, "seconds": seconds}
	_changed()
	return not had.is_empty()


## A run's fastest landing. True if he had one before and this one is faster, by
## a metre a second at least: less nobody can tell.
func landed_at(speed: float) -> bool:
	var before: float = fastest_landing
	if speed < before + 1.0:
		return false
	fastest_landing = speed
	_changed()
	return before > 0.0


## A run at a station is over: a mark either way, and the station if he Held it.
## also: the station whose thing he did without there on top (P2-76). The first
## time he Holds it like that, something comes back to him.
func mark_station(id: StringName, held: bool, also: StringName = &"") -> void:
	station_marks += 1
	if also != &"":
		var before: Array = stations_again.get(id, [])
		if held and not before.has(also):
			stations_again[id] = before + [also]
			if before.is_empty():
				knacks_due.append(id)
			memories_back_due += int(not forgotten().is_empty())
	elif held and not stations_held.has(id):
		stations_held.append(id)
		memories_due += 1
	_changed()


## Before mark_station, which writes it down: whether the Well closed there again.
func count_closed(id: StringName, held: bool) -> void:
	if held:
		stations_closed.erase(id)
	else:
		stations_closed[id] = stations_closed.get(id, 0) + 1


## How a run on Roshar went. more: a bigger number is better there.
func mark_past(id: StringName, held: bool, number: float, more: bool = false) -> void:
	if held:
		var best: float = past_best.get(id, -INF if more else INF)
		past_best[id] = maxf(best, number) if more else minf(best, number)
	_changed()


## So many pieces of a talk are told.
func tell(talk: StringName, pieces: int) -> void:
	talk_told[talk] = pieces
	talk_line = 0
	_changed()


## The same for a talk they aren't at: where they were cut short in the other stays.
func tell_beside(talk: StringName, pieces: int) -> void:
	talk_told[talk] = pieces
	_changed()


## They were cut short in the talk they are at, after so many lines.
func stop_telling(lines: int) -> void:
	talk_line = lines
	_changed()


## A piece of a pool was used.
func keep_talk() -> void:
	_changed()


func set_talk_much(much: int) -> void:
	talk_much = much
	_changed()


## He gives up a memory for good, or keeps them all (empty): either way he has chosen.
func give_memory(id: StringName) -> void:
	memories_due = maxi(0, memories_due - 1)
	if id != &"" and not memories_given.has(id):
		memories_given.append(id)
	_changed()


## What he has given up and doesn't know now.
func forgotten() -> Array[StringName]:
	return memories_given.filter(func(id: StringName) -> bool: return not memories_back.has(id))


## A memory comes back to him.
func take_memory_back(id: StringName) -> void:
	memories_back_due = maxi(0, memories_back_due - 1)
	if memories_given.has(id) and not memories_back.has(id):
		memories_back.append(id)
	_changed()


## He has picked one of a kit's two ways, for the station he Held.
func take_knack(kit: StringName, knack: StringName) -> void:
	knacks_due.pop_front()
	knacks[kit] = knack
	_changed()


## So many points are in this one now.
func set_node(id: StringName, many: int) -> void:
	if many > 0:
		tree[id] = many
	else:
		tree.erase(id)
	_changed()


## All of them at once, as he tried them out.
func set_tree(all: Dictionary[StringName, int]) -> void:
	tree = all.duplicate()
	_changed()


## What they did in a run goes to what they have done before.
func add_worth(more: Dictionary[StringName, int]) -> void:
	for id in more:
		worth[id] = worth.get(id, 0) + more[id]
	_changed()


## All of his points back.
func clear_tree() -> void:
	tree.clear()
	_changed()


## A chapter has given him this one too.
func earn_point(chapter: StringName, bit: int) -> void:
	chapters[chapter] = chapters.get(chapter, 0) | bit
	_changed()


func set_twice(to: bool) -> void:
	twice = to
	_changed()


func keep_final(now: Dictionary) -> void:
	final = now
	_changed()


## It is over, after so many years and places.
func end_final(years: int, places: int) -> void:
	final = {}
	final_times += 1
	if years > final_best:
		final_best = years
		final_places = places
	_changed()


func keep_cycle(now: Dictionary) -> void:
	cycle = now
	_changed()


## All five are behind him, and so many people live.
func open_level(level: int) -> void:
	cycle_level = maxi(cycle_level, level)
	_changed()


func keep_lesson(lesson: StringName) -> void:
	cycle_keeps = lesson
	_changed()


func end_cycle(people: int, _years: int) -> void:
	cycle = {}
	cycle_times += 1
	cycle_best = maxi(cycle_best, people)
	_changed()


## The whole way as it stands, and as he began the last third of it. Empty: he is on none.
func keep_march(now: Dictionary, third: Dictionary) -> void:
	march = now
	march_third = third
	_changed()


func reach_on_march(places: int) -> void:
	march_far = maxi(march_far, places)
	_changed()


## He has gone the whole way.
func end_march(seconds: float) -> void:
	march = {}
	march_third = {}
	march_times += 1
	march_best = seconds if march_best <= 0.0 else minf(march_best, seconds)
	_changed()


## What is on a map after a run there. Empty: nothing.
func leave(map: StringName, what: Dictionary) -> void:
	if what.is_empty():
		left_there.erase(map)
	else:
		left_there[map] = what
	_changed()


## The best moment under this name (KitMoment.kept_as); empty takes it away.
func keep_moment(id: StringName, what: Dictionary) -> void:
	if what.is_empty():
		moments.erase(id)
	else:
		moments[id] = what
	_changed()


## A light goes out behind a map, or comes back. False where there is none to.
func turn_light(map: StringName, goes_out: bool, most: int) -> bool:
	var now: int = lights_out.get(map, 0)
	var then: int = clampi(now + (1 if goes_out else -1), 0, most)
	if then == now:
		return false
	lights_out[map] = then
	light_news[map] = then - now
	_changed()
	return true


## He did what Toa'uma bet he couldn't, or put a stone into the pot; and how many he
## is asked for the next time.
func end_bet(id: StringName, did_it: bool, next: int) -> void:
	bet_last = id
	bet_next[id] = next
	if did_it:
		bets_done += 1
	else:
		pot_stones += 1
	_changed()


## A run was like this. The newest five count, more or less.
func learn_usual(from_run: Dictionary[StringName, float]) -> void:
	usual_runs += 1
	for what in from_run:
		var before: float = usual.get(what, 0.0)
		usual[what] = before + (from_run[what] - before) / mini(usual_runs, 5)
	_changed()


## They have said something about it.
func light_said(map: StringName) -> void:
	light_news.erase(map)
	_changed()


## He has seen what stands behind this map. False if he had before.
func look_at_land(map: StringName) -> bool:
	if looked_at.has(map):
		return false
	looked_at.append(map)
	_changed()
	return true


## His story from the first station, with no marks. He is told how things work again, as
## somebody new is (P2-185).
func begin_story_again() -> void:
	_forget_story()
	kit_hints.clear()
	_changed()


## The Desolation run and the Final Desolation, which his story leaves alone.
func _forget_modes() -> void:
	final = {}
	final_best = 0
	final_places = 0
	final_times = 0
	cycle = {}
	cycle_times = 0
	cycle_best = 0
	cycle_level = 0
	cycle_keeps = &""


func _forget_story() -> void:
	stations_held.clear()
	station_marks = 0
	fastest_landing = 0.0
	talk_told.clear()
	talk_topic = &""
	talk_line = 0
	talk_used.clear()
	talk_rests.clear()
	memories_given.clear()
	memories_due = 0
	stations_again.clear()
	stations_closed.clear()
	memories_back.clear()
	memories_back_due = 0
	knacks.clear()
	knacks_due.clear()
	tree.clear()
	worth.clear()
	chapters.clear()
	twice = false
	past_best.clear()
	march = {}
	march_third = {}
	march_far = 0
	march_times = 0
	march_best = 0.0
	left_there.clear()
	lights_out.clear()
	goes_on = false
	goes_well = 0
	thief = {}
	thief_last = &""
	longest.clear()
	looked_at.clear()
	light_news.clear()
	pot_stones = 0
	bets_done = 0
	bet_next.clear()
	bet_last = &""
	most_ever.clear()
	broken_ever = 0
	usual.clear()
	usual_runs = 0
	noticed_last = &""


## Marks a hint of the four-kit run as told or not needed. False if it was.
func know_kit_hint(id: StringName) -> bool:
	if hints_rest or kit_hints.has(id):
		return false
	kit_hints.append(id)
	_changed()
	return true


func mark_return_seen() -> void:
	if not return_seen:
		return_seen = true
		_changed()


## Debug: back to a first-ever cycle.
func wipe() -> void:
	caps.clear()
	banked_agony = 0
	banked_total = 0
	catalysis_unlocked = false
	return_seen = false
	aspect = &""
	opened_gates.clear()
	revealed_gates.clear()
	known_skills.clear()
	kit_runs_held = 0
	kit_hints.clear()
	downed.clear()
	practice_best.clear()
	_forget_story()
	_forget_modes()
	moments.clear()
	talk_much = talk_first
	_changed()


func load_state() -> void:
	caps.clear()
	banked_agony = 0
	banked_total = 0
	catalysis_unlocked = false
	return_seen = false
	aspect = &""
	opened_gates.clear()
	revealed_gates.clear()
	known_skills.clear()
	kit_runs_held = 0
	kit_hints.clear()
	downed.clear()
	practice_best.clear()
	_forget_story()
	_forget_modes()
	moments.clear()
	talk_much = talk_first
	var d: Dictionary = SaveFile.read(path, SCHEMA_VERSION)
	damaged = SaveFile.was if SaveFile.was in [SaveFile.Was.FROM_BEFORE, SaveFile.Was.BROKEN] else SaveFile.Was.FINE
	if not d.is_empty():
		var saved_caps: Dictionary = d.get("caps", {})
		for id: String in saved_caps:
			caps[StringName(id)] = int(saved_caps[id])
		banked_agony = int(d.get("banked_agony", 0))
		banked_total = int(d.get("banked_total", banked_agony))
		catalysis_unlocked = bool(d.get("catalysis_unlocked", false))
		return_seen = bool(d.get("return_seen", false))
		aspect = StringName(d.get("aspect", ""))
		for gate: Variant in d.get("opened_gates", []):
			opened_gates.append(StringName(gate))
		for gate: Variant in d.get("revealed_gates", []):
			revealed_gates.append(StringName(gate))
		for skill: Variant in d.get("known_skills", []):
			known_skills.append(StringName(skill))
		kit_runs_held = int(d.get("kit_runs_held", 0))
		for hint: Variant in d.get("kit_hints", []):
			kit_hints.append(StringName(hint))
		for station: Variant in d.get("stations_held", []):
			stations_held.append(StringName(station))
		station_marks = int(d.get("station_marks", 0))
		fastest_landing = float(d.get("fastest_landing", 0.0))
		var best: Dictionary = d.get("past_best", {})
		for id: String in best:
			past_best[StringName(id)] = float(best[id])
		var told: Dictionary = d.get("talk_told", {})
		for talk: String in told:
			talk_told[StringName(talk)] = int(told[talk])
		talk_topic = StringName(d.get("talk_topic", ""))
		talk_line = int(d.get("talk_line", 0))
		var used: Dictionary = d.get("talk_used", {})
		for pool: String in used:
			talk_used[StringName(pool)] = (used[pool] as Array).map(func(i: Variant) -> int: return int(i))
		var rests: Dictionary = d.get("talk_rests", {})
		for pool: String in rests:
			talk_rests[StringName(pool)] = int(rests[pool])
		talk_much = int(d.get("they_talk", talk_first))
		for memory: Variant in d.get("memories_given", []):
			memories_given.append(StringName(memory))
		memories_due = int(d.get("memories_due", 0))
		var again: Dictionary = d.get("stations_again", {})
		for id: String in again:
			stations_again[StringName(id)] = (again[id] as Array).map(func(one: Variant) -> StringName: return StringName(one))
		var closed: Dictionary = d.get("stations_closed", {})
		for id: String in closed:
			stations_closed[StringName(id)] = int(closed[id])
		for memory: Variant in d.get("memories_back", []):
			memories_back.append(StringName(memory))
		memories_back_due = int(d.get("memories_back_due", 0))
		var ways: Dictionary = d.get("knacks", {})
		for kit: String in ways:
			knacks[StringName(kit)] = StringName(ways[kit])
		for station: Variant in d.get("knacks_due", []):
			knacks_due.append(StringName(station))
		var put: Dictionary = d.get("tree", {})
		for id: String in put:
			tree[StringName(id)] = int(put[id])
		worth = KitWorth.from_save(d.get("worth", {}))
		var gave: Dictionary = d.get("chapters", {})
		for id: String in gave:
			chapters[StringName(id)] = int(gave[id])
		final = d.get("final", {})
		final_best = int(d.get("final_best", 0))
		final_places = int(d.get("final_places", 0))
		final_times = int(d.get("final_times", 0))
		march = d.get("march", {})
		march_third = d.get("march_third", {})
		march_far = int(d.get("march_far", 0))
		march_times = int(d.get("march_times", 0))
		march_best = float(d.get("march_best", 0.0))
		cycle = d.get("cycle", {})
		cycle_times = int(d.get("cycle_times", 0))
		cycle_best = int(d.get("cycle_best", 0))
		cycle_level = int(d.get("cycle_level", 0))
		cycle_keeps = StringName(d.get("cycle_keeps", ""))
		if not KitCycle.LESSONS.has(cycle_keeps):
			cycle_keeps = &""
		var left: Dictionary = d.get("left_there", {})
		for map: String in left:
			left_there[StringName(map)] = left[map]
		goes_on = bool(d.get("goes_on", false))
		twice = d.get("twice", false) == true
		goes_well = int(d.get("goes_well", 0))
		thief = d.get("thief", {})
		thief_last = StringName(d.get("thief_last", ""))
		var far: Dictionary = d.get("longest", {})
		for map: String in far:
			longest[StringName(map)] = {"fell": int(far[map].get("fell", 0)), "seconds": float(far[map].get("seconds", 0.0))}
		var lights: Dictionary = d.get("lights_out", {})
		for map: String in lights:
			lights_out[StringName(map)] = int(lights[map])
		var films: Dictionary = d.get("moments", {})
		for id: String in films:
			moments[StringName(id)] = films[id]
		var news: Dictionary = d.get("light_news", {})
		for map: String in news:
			light_news[StringName(map)] = int(news[map])
		for map: Variant in d.get("looked_at", []):
			looked_at.append(StringName(map))
		pot_stones = int(d.get("pot_stones", 0))
		bets_done = int(d.get("bets_done", 0))
		var bets: Dictionary = d.get("bet_next", {})
		for bet: String in bets:
			bet_next[StringName(bet)] = int(bets[bet])
		bet_last = StringName(d.get("bet_last", ""))
		var ever: Dictionary = d.get("most_ever", {})
		for what: String in ever:
			most_ever[StringName(what)] = int(ever[what])
		broken_ever = int(d.get("broken_ever", 0))
		var like: Dictionary = d.get("usual", {})
		for what: String in like:
			usual[StringName(what)] = float(like[what])
		usual_runs = int(d.get("usual_runs", 0))
		noticed_last = StringName(d.get("noticed_last", ""))
		var fell: Dictionary = d.get("downed", {})
		for what: String in fell:
			downed[StringName(what)] = int(fell[what])
		var fast: Dictionary = d.get("practice_best", {})
		for what: String in fast:
			practice_best[StringName(what)] = float(fast[what])
		_forget_unknown()
	changed.emit()


## A save of another build can name what this one doesn't have (P2-149): nobody
## can look that up, so it goes, and all the rest of what he has stays.
func _forget_unknown() -> void:
	var is_station: Callable = func(id: StringName) -> bool: return KitText.STATIONS.has(id)
	var is_told_of: Callable = func(id: StringName) -> bool: return KitTalkText.TOPICS.has(id)
	stations_held.assign(stations_held.filter(is_station))
	knacks_due.assign(knacks_due.filter(is_station))
	memories_given.assign(memories_given.filter(is_told_of))
	memories_back.assign(memories_back.filter(is_told_of))
	for id: StringName in stations_again.keys():
		if is_station.call(id):
			stations_again[id] = (stations_again[id] as Array).filter(is_station)
		else:
			stations_again.erase(id)
	for id: StringName in talk_told.keys():
		if not is_told_of.call(id):
			talk_told.erase(id)
	# JSON knows no whole numbers.
	thief = {"kind": String(thief.kind), "name": String(thief.name), "times": int(thief.get("times", 1))} \
			if KitFoes.ELITES.has(StringName(thief.get("kind", ""))) and KitText.THIEVES.has(StringName(thief.get("name", ""))) else {}
	if not is_told_of.call(talk_topic):
		talk_topic = &""
		talk_line = 0
	for id: StringName in tree.keys():
		if not KitTree.is_node(id):
			tree.erase(id)
		else:
			tree[id] = clampi(tree[id], 1, KitTree.most(StringName(String(id).get_slice(".", 1))))
	# One that costs more by now, or a chapter that isn't there any more: he puts them in again.
	if KitTree.points_left() < 0:
		tree.clear()
	for kit: StringName in knacks.keys():
		if not knacks[kit] in KitKnack.OF.get(kit, []):
			knacks.erase(kit)


func save() -> void:
	var saved_caps: Dictionary = {}
	for id: StringName in caps:
		saved_caps[String(id)] = caps[id]
	SaveFile.write(path, {
		"schema_version": SCHEMA_VERSION,
		"caps": saved_caps,
		"banked_agony": banked_agony,
		"banked_total": banked_total,
		"catalysis_unlocked": catalysis_unlocked,
		"return_seen": return_seen,
		"aspect": String(aspect),
		"opened_gates": opened_gates.map(func(g: StringName) -> String: return String(g)),
		"revealed_gates": revealed_gates.map(func(g: StringName) -> String: return String(g)),
		"known_skills": known_skills.map(func(s: StringName) -> String: return String(s)),
		"kit_runs_held": kit_runs_held,
		"kit_hints": kit_hints.map(func(h: StringName) -> String: return String(h)),
		"stations_held": stations_held.map(func(s: StringName) -> String: return String(s)),
		"station_marks": station_marks,
		"fastest_landing": fastest_landing,
		"past_best": _named(past_best),
		"talk_told": _named(talk_told),
		"talk_topic": String(talk_topic),
		"talk_line": talk_line,
		"talk_used": _named(talk_used),
		"talk_rests": _named(talk_rests),
		"they_talk": talk_much,
		"memories_given": memories_given.map(func(m: StringName) -> String: return String(m)),
		"memories_due": memories_due,
		"stations_again": _named(stations_again),
		"stations_closed": _named(stations_closed),
		"memories_back": memories_back.map(func(m: StringName) -> String: return String(m)),
		"memories_back_due": memories_back_due,
		"knacks": _named(knacks),
		"knacks_due": knacks_due.map(func(id: StringName) -> String: return String(id)),
		"tree": _named(tree),
		"worth": _named(worth),
		"chapters": _named(chapters),
		"twice": twice,
		"final": final,
		"final_best": final_best,
		"final_places": final_places,
		"final_times": final_times,
		"march": march,
		"march_third": march_third,
		"march_far": march_far,
		"march_times": march_times,
		"march_best": march_best,
		"cycle": cycle,
		"cycle_times": cycle_times,
		"cycle_best": cycle_best,
		"cycle_level": cycle_level,
		"cycle_keeps": String(cycle_keeps),
		"left_there": _named(left_there),
		"lights_out": _named(lights_out),
		"goes_on": goes_on,
		"goes_well": goes_well,
		"thief": thief,
		"thief_last": String(thief_last),
		"longest": _named(longest),
		"moments": _named(moments),
		"light_news": _named(light_news),
		"looked_at": looked_at.map(func(map: StringName) -> String: return String(map)),
		"pot_stones": pot_stones,
		"bets_done": bets_done,
		"bet_next": _named(bet_next),
		"bet_last": String(bet_last),
		"most_ever": _named(most_ever),
		"broken_ever": broken_ever,
		"usual": _named(usual),
		"usual_runs": usual_runs,
		"noticed_last": String(noticed_last),
		"downed": _named(downed),
		"practice_best": _named(practice_best),
	})


func _named(from: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for id: StringName in from:
		out[String(id)] = from[id]
	return out


func _changed() -> void:
	save()
	changed.emit()
