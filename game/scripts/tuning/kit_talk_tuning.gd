class_name KitTalkTuning
extends Resource
## When Taln and Toa'uma talk on the four-kit run, and for how long (P2-54,
## spec v1.69). What they say is KitTalkText's. Values live in
## data/tuning/kits/kit_talk_tuning.tres; the defaults here are deliberately
## zero.

@export_group("A line")
## A line stays this long, and so much longer for each letter.
@export_range(0.0, 10.0, 0.05, "suffix:s") var line_base: float = 0.0
@export_range(0.0, 1.0, 0.001, "suffix:s") var line_letter: float = 0.0
@export_range(0.0, 30.0, 0.1, "suffix:s") var line_least: float = 0.0
@export_range(0.0, 30.0, 0.1, "suffix:s") var line_most: float = 0.0

@export_group("When they talk")
## It is quiet with at most so many of them this near him, for so long, and
## nobody has touched him for a while.
@export_range(0.0, 100.0, 0.5, "suffix:m") var near: float = 0.0
@export_range(0, 100, 1) var few: int = 0
@export_range(0.0, 30.0, 0.1, "suffix:s") var quiet_for: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var unhurt_for: float = 0.0
## Between two pieces, and before they go on where they stopped.
@export_range(0.0, 120.0, 0.5, "suffix:s") var gap: float = 0.0
@export_range(0.0, 120.0, 0.5, "suffix:s") var gap_after_stop: float = 0.0
## And after what they say as a run begins.
@export_range(0.0, 60.0, 0.5, "suffix:s") var gap_after_begin: float = 0.0
## They stop with this many near.
@export_range(1, 200, 1) var stops_at: int = 1
## Cut short so often, they tell a piece to its end whoever comes.
@export_range(1, 20, 1) var cuts_most: int = 1

@export_group("What happens")
## Between two calls, and before the same thing is called again. One that has
## waited too long isn't said.
@export_range(0.0, 120.0, 0.5, "suffix:s") var call_gap: float = 0.0
@export_range(0.0, 600.0, 1.0, "suffix:s") var call_again: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:s") var call_waits: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var call_after: float = 0.0
## The Well is low under this share of its Health.
@export_range(0.0, 1.0, 0.01) var well_low: float = 0.0

@export_group("Cut short")
## A talk that was cut short goes on at the next line within so long. Later the one
## who tells it asks where he was, and says his last line again.
@export_range(0.0, 300.0, 1.0, "suffix:s") var goes_on: float = 0.0
## A whole conversation (a talk that "runs") may be cut this often, and later than
## that it goes on so many lines before the place.
@export_range(1, 50, 1) var runs_cuts: int = 1
@export_range(0, 10, 1) var runs_back: int = 0
## The line they go on with has so many words, or it is an earlier one.
@export_range(0, 12, 1) var runs_words: int = 0
## So many of them in a run come before the other talks.
@export_range(0, 9, 1) var wholes: int = 0
## And another one only once they have told so many pieces of the others for each.
@export_range(0, 20, 1) var whole_after: int = 0

@export_group("What happens to him")
## Between two remarks about it, and how often in a run about the same thing.
@export_range(0.0, 600.0, 1.0, "suffix:s") var remark_gap: float = 0.0
@export_range(0, 20, 1) var remarks_most: int = 0
## All of them said about one thing, they keep quiet about it for so many runs in
## which there would have been one.
@export_range(0, 50, 1) var remarks_rest: int = 0
## So many under a pillar, under one of a Fortress's nine, struck by one landing,
## and near him when he comes up on a stone.
@export_range(1, 200, 1) var pillar_least: int = 1
@export_range(1, 200, 1) var nine_least: int = 1
@export_range(1, 200, 1) var crowd_least: int = 1
@export_range(1, 200, 1) var perch_least: int = 1
## He is badly hurt under this share of his Health.
@export_range(0.0, 1.0, 0.01) var hurt_low: float = 0.0
## What stands behind the map: not before so long, and only with it so near the
## middle of what he sees (1 is right in the middle).
@export_range(0.0, 600.0, 1.0, "suffix:s") var place_after: float = 0.0
@export_range(0.0, 1.0, 0.01) var place_seen: float = 0.0

@export_group("Between the talks")
## So many talks they are at at once, and go from one to another. 1: they stay with one
## until it is told.
@export_range(1, 9, 1) var at_once: int = 1
## So many pieces of a talk he can't give up, then it is another one's turn.
@export_range(1, 20, 1) var turn: int = 1
## Every so many pieces is something small instead.
@export_range(1, 50, 1) var small_every: int = 1
## With a memory given up, every so many pieces is about it.
@export_range(1, 50, 1) var after_every: int = 1
## Somebody else speaks with Toa'uma's voice, every so many pieces, once he has
## Held so many stations or given up so many memories.
@export_range(1, 50, 1) var other_every: int = 1
@export_range(0, 9, 1) var other_held: int = 0
@export_range(0, 20, 1) var other_given: int = 0
## With so many memories given up he loses his way in what he says.
@export_range(1, 50, 1) var far_every: int = 1
@export_range(0, 20, 1) var far_given: int = 0

@export_group("How he is by now")
## Each of the four movements (KitTalk.PARTS) begins with so many stations Held.
@export var part_from: Array[int] = []
## The first piece about it is this many pieces into a run, the next so many later.
@export_range(1, 50, 1) var part_first: int = 1
@export_range(1, 50, 1) var part_every: int = 1

@export_group("Memories")
## After a station he Held for the first time he may give one up. Off: he can't.
@export var memories_on: bool = true
## He picks from so many.
@export_range(1, 9, 1) var memories_shown: int = 1
## His name is only asked for once he has given up so many others.
@export_range(0, 20, 1) var name_after: int = 0


## How long a line stays.
func seconds(text: String) -> float:
	return clampf(line_base + text.length() * line_letter, line_least, line_most)
