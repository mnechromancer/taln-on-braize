class_name KitKnack
extends RefCounted
## Two ways for each kit to do something it can already (P2-95, spec v2.09). He
## has one of them at a time (Kit.knack): in free play he picks one for a run in
## place of the kit's first step up, and at a station he goes back to and Holds
## he picks one for good (MetaState.knacks). What each does is in the kit that
## has it, its numbers are here, its words are KitText.KNACKS.

const TWICE := &"twice"
const AHEAD := &"ahead"
const CLOUDS := &"clouds"
const GAZE := &"gaze"
const BACK := &"returns"
const RUBBLE := &"rubble"
const LAST := &"last"
const SICK := &"sick"
const OF: Dictionary[StringName, Array] = {
	&"meteor": [TWICE, AHEAD], &"plague": [CLOUDS, GAZE], &"earth": [BACK, RUBBLE], &"summon": [LAST, SICK],
}

static var tuning: KitKnackTuning = preload("res://data/tuning/kits/kit_knack_tuning.tres")
