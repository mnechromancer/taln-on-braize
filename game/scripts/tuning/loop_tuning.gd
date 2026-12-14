class_name LoopTuning
extends Resource
## The shared loop's numbers (Design Doc §12, spec v1.12): the break payout and
## Toa'uma's overcharge. Placeholders until the P2-29/P2-30 playtests.

@export_group("Break")
## Seconds a break keeps counting the kills it caused (deaths can land a tick
## or two after the hit).
@export_range(0.0, 2.0, 0.05, "suffix:s") var break_window: float = 0.3
## Extra Investiture per kill in a break, before the crowd factor.
@export_range(0.0, 100.0, 0.5) var break_bonus_per_kill: float = 1.0
## Kills at which the crowd factor reaches 1: the bonus per kill grows with
## kills ÷ this, so bigger crowds pay more than linearly.
@export_range(1.0, 100.0, 1.0) var break_crowd_ref: float = 10.0
## The crowd factor's ceiling.
@export_range(0.0, 10.0, 0.1) var break_crowd_cap: float = 3.0
## When a break's centre is inside Taln's mote pickup radius (a Meteor landing
## is under his feet), the bonus drops this far beyond that radius, ahead of
## him, so it is seen before it is collected.
@export_range(0.0, 5.0, 0.1, "suffix:m") var break_bonus_clearance: float = 0.5

@export_group("Pool Surges")
## What happens to a Surge taken from a breaker when every button is taken
## (spec v1.18; a design call still open, so all three are built).
## FIRST_FREE: it binds nowhere and can't be cast (the rule since v1.14 #6).
## REPLACE: it takes its role's button; the Surge there is benched (owned,
## levelled, off the buttons) and the offer says which.
## NO_OFFER: breakers never offer a Surge that would have no button.
enum PoolRule { FIRST_FREE, REPLACE, NO_OFFER }
@export var pool_surge_rule: PoolRule = PoolRule.FIRST_FREE

@export_group("Overcharge")
## Hold a Surge this long to overcharge it; a shorter press casts it plain.
@export_range(0.05, 2.0, 0.05, "suffix:s") var overcharge_hold: float = 0.35
## Strain an overcharge adds. Plain casts add none.
@export_range(0.0, 9.0, 0.05) var overcharge_strain: float = 1.0

@export_group("Announcements")
## How long Toa'uma's noise shows as a ring on the ground at its reach.
@export_range(0.0, 3.0, 0.05, "suffix:s") var noise_ring_time: float = 0.6
