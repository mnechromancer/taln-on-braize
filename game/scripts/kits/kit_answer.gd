class_name KitAnswer
extends RefCounted
## They answer how he does (P2-159, spec v2.70, not ruled): after a run that went
## well more of them come on the next one, after one that didn't fewer again. Only
## how many, never how much they or their stones take: a run gets fuller by it, not
## longer. How far it has come is MetaState.goes_well. In free play and at his
## stations; not on the whole way, on Roshar, where he only tries a station, while he
## practises or on a run that goes on, which have their own.
## The run makes it, in no scene.

const TUNING: KitAnswerTuning = preload("res://data/tuning/kits/kit_answer_tuning.tres")

static var tuning: KitAnswerTuning = TUNING

var run: KitRun
## So many steps more than the first time come on this run, or fewer.
var steps: int = 0
## Whether it was one of those as it began: he may turn it on or off in the pause.
var _began: bool = false


func _init(for_run: KitRun) -> void:
	run = for_run


## Whether this run is one of those.
func counts() -> bool:
	return tuning.on and PlaySettings.answers and not (run.cycle != null or run.practice.on or run.onward.on or run.story.march or run.story.final or run.story.is_trying or run.story.is_past())


func begin() -> void:
	_began = counts()
	steps = _here(Meta.state().goes_well) if _began else 0


## At a station never fewer than the first time: one whose Well closed has its own
## way to send fewer (KitStoryTuning.closed_eases).
func _here(how_far: int) -> int:
	return clampi(how_far, 0 if run.story.is_on() else -tuning.steps_least, tuning.steps_most)


## So many times as many of them come.
func crowd() -> float:
	return pow(tuning.grows, steps * (run.story.station.answers if run.story.is_on() else 1.0))


## They have something to say about it when this wave comes.
func says_at(wave: int) -> bool:
	return steps > 0 and wave == tuning.says_at_wave


## Writes down how it went.
func finish(held: bool) -> void:
	if not _began or not counts():
		return
	var left: float = run.well_health / run.tuning.well_health
	var now: int = steps
	if not held:
		now -= tuning.closed_takes if now > 0 else 1
	elif left < tuning.well_under:
		now -= 1
	elif left >= tuning.well_from and run.taln().downs <= tuning.downs_most:
		now += 1
	Meta.state().set_goes_well(_here(now))


## After the run: 1 if more come the next time than now, -1 if fewer, 0 for as many.
## closed: how many come at this station the next time, against now.
func turned(closed: float = 1.0) -> int:
	var next: float = closed * (pow(tuning.grows, Meta.state().goes_well - steps) if _began and counts() else 1.0)
	return 1 if next > 1.01 else -1 if next < 0.99 else 0
