class_name KitBet
extends Resource
## One thing Toa'uma bets Taln can't do (P2-116, spec v2.30, KitBets). Its words
## on the screen are KitText.BETS', what they say about it the pool "bet.<id>".

@export var id: StringName = &""
## The kit it takes, and what that kit has to know for it. Empty: any.
@export var kit: StringName = &""
@export var ability: StringName = &""
## He asks for this many the first time, and never for fewer than least or more
## than most. Where less is better (a time), least is the longest and most the shortest.
@export_range(1, 200, 1) var first: int = 1
@export_range(1, 200, 1) var least: int = 1
@export_range(1, 200, 1) var most: int = 1
@export var less: bool = false
## Taln has this long for it.
@export_range(5.0, 300.0, 1.0, "suffix:s") var seconds: float = 60.0
