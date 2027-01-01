class_name KitBetsTuning
extends Resource
## What Toa'uma bets Taln can't do (P2-116, spec v2.30, KitBets). Values live in
## data/tuning/kits/kit_bets_tuning.tres.

## Off: nobody bets anything.
@export var on: bool = false
@export var bets: Array[KitBet] = []

@export_group("When")
## Not before he has Held so many stations, and so many times in one run.
@export_range(0, 9, 1) var held_least: int = 0
@export_range(0, 9, 1) var a_run: int = 0
## Into a run, and after the one before is over.
@export_range(0.0, 300.0, 1.0, "suffix:s") var first_after: float = 0.0
@export_range(0.0, 300.0, 1.0, "suffix:s") var again_after: float = 0.0
## A bet about the kit in his hand is so many times as likely.
@export_range(1.0, 10.0, 0.5) var in_hand: float = 1.0
## Taln did it: the next time he asks for so many times as much. He didn't: for this
## share. So it goes to where he does about every second one, whoever plays.
@export_range(1.0, 3.0, 0.01) var harder: float = 1.0
@export_range(0.1, 1.0, 0.01) var easier: float = 1.0

@export_group("Counting")
## In the middle of them is with so many of them so near.
@export_range(1, 60, 1) var among: int = 1
@export_range(1.0, 40.0, 0.5, "suffix:m") var among_within: float = 1.0
## A leap shorter than this is none to talk about.
@export_range(0.0, 10.0, 0.1, "suffix:s") var air_least: float = 0.0

@export_group("He pays")
## Toa'uma shouts: whoever is that near staggers for that long and is pushed off.
@export_range(1.0, 60.0, 0.5, "suffix:m") var reach: float = 1.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var stagger: float = 0.0
@export_range(0.0, 60.0, 0.5) var push: float = 0.0
@export_range(0.0, 30.0, 0.5) var lift: float = 0.0
@export_range(0.0, 200.0, 1.0) var hurts: float = 0.0
@export_range(0.0, 2.0, 0.05) var shake: float = 0.0
## He waits until so many are within this share of his reach, but no longer than waits.
@export_range(0, 60, 1) var worth: int = 0
@export_range(0.1, 1.0, 0.05) var worth_within: float = 1.0
@export_range(0.0, 120.0, 1.0, "suffix:s") var waits: float = 0.0

@export_group("Taln pays")
## Each stone in the pot, and he is heard so much farther, up to so many of them.
@export_range(0.0, 5.0, 0.05, "suffix:m") var reach_each: float = 0.0
@export_range(0, 200, 1) var stones_most: int = 0
## With so many stones in the pot they talk about them ("bet.pot").
@export var talks_at: PackedInt32Array = []
