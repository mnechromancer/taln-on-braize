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
## What he can learn from the Fused of a cycle (P2-173, spec v2.84), as many of them as he
## gets (Kit.ways). Nobody is asked about these anywhere else.
const SLIDE := &"slide"
const HANG := &"hang"
const STONE := &"upstone"
const BURST := &"burstwall"
const SWAP := &"swap"
const DECOY := &"decoy"
## And the big one at the foot of each kit's tree (KitTree, P2-176). It goes into Kit.ways too.
const STAR := &"star"
const OUTBREAK := &"outbreak"
const KEEP := &"keep"
const MUSTER := &"muster"
const OF: Dictionary[StringName, Array] = {
	&"meteor": [TWICE, AHEAD], &"plague": [CLOUDS, GAZE], &"earth": [BACK, RUBBLE], &"summon": [LAST, SICK],
}

const LEARNED: Dictionary[StringName, Array] = {
	&"meteor": [SLIDE, HANG], &"plague": [DECOY], &"earth": [STONE, BURST], &"summon": [SWAP],
}

const BIG: Dictionary[StringName, Array] = {&"meteor": [STAR], &"plague": [OUTBREAK], &"earth": [KEEP], &"summon": [MUSTER]}

static var tuning: KitKnackTuning = preload("res://data/tuning/kits/kit_knack_tuning.tres")


## Whose it is, or empty where there is no such way.
static func kit_of(way: StringName) -> StringName:
	for kit in OF:
		if OF[kit].has(way) or LEARNED[kit].has(way) or BIG[kit].has(way):
			return kit
	return &""
