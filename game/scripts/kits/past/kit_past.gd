class_name KitPast
extends Node3D
## One of the Desolations before Braize, as Taln remembers it (P2-57, spec
## v1.72): what is different about a run there. KitStory makes the one its
## station's rule names and ticks it; nothing outside asks which one it is. Each
## has a line for the HUD, a few for the end screen, and what it draws on his map.

## Something only this place has just happened, and one of them may say so (KitTalk.there).
signal happened(call: StringName)

var run: KitRun
var station: KitStation


func _init(of: KitRun, there: KitStation) -> void:
	run = of
	station = there
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


static func of_rule(run: KitRun, station: KitStation) -> KitPast:
	match station.rule:
		KitStation.Rule.STORMS:
			return KitStorm.new(run, station)
		KitStation.Rule.COPIES:
			return KitCopies.new(run, station)
		KitStation.Rule.FERRY:
			return KitFerry.new(run, station)
		KitStation.Rule.WALK:
			return KitWalk.new(run, station)
		KitStation.Rule.LAKE:
			return KitLake.new(run, station)
	return null


func tick(_delta: float) -> void:
	pass


## For the HUD: {icon, text, share (0 to 1, or -1 for no bar), hot}. Empty: nothing.
func shown() -> Dictionary:
	return {}


## For the end screen: [icon, words].
func facts() -> Array[Array]:
	return []


## On his map, over the ground and under everybody.
func draw_on(_map: Control, _at: Callable) -> void:
	pass


## What he should do now, or "" where it is the same as on Braize.
func aim_text() -> String:
	return ""


## Somebody got to what he stands before. True: it is seen to here, and the
## town loses nothing by it.
func takes_hit(_amount: float) -> bool:
	return false


## A type of the swarm that belongs here has a toll of its own; 0: as usual.
func toll_of(_type: SwarmType) -> float:
	return 0.0


## What he is told to break there, from what it would be.
func goal(usual: KitFoeStone) -> KitFoeStone:
	return usual


## One of them has got in. toll_of only says what that would cost: the warning
## for the Well asks it all the time.
func got_in(_type: SwarmType) -> void:
	pass


## Seconds to the next wave, from what they would be.
func wave_wait(usual: float) -> float:
	return usual


## The picture beside what he should do now, or "" for the usual one.
func aim_icon() -> StringName:
	return &""


## The place on the ground he has to keep away from now, with an arrow to it, or null.
func keep_from() -> Variant:
	return null


## Whether the run is over once he goes down.
func ends_when_down() -> bool:
	return false


## What is kept of the run beside how long it took: 0 where that is all.
func number() -> float:
	return 0.0


## How much of what he stands before is still there, 0 to 1 (KitCycle).
func stood() -> float:
	return clampf(run.well_health / run.tuning.well_health, 0.0, 1.0)


## The end screen's title, or "" for the usual one.
func title() -> String:
	return ""


## Where somebody with sense goes now, or null (the bot asks).
func safe_place(_from: Vector3) -> Variant:
	return null


## Whether there is still somebody to go back for.
func can_be_saved() -> bool:
	return true


## Where the `place`th part of a wave comes from, or null: where the road says.
func wave_from(_place: int) -> Variant:
	return null


## A wave comes: the Well's guards go with it, unless somebody else goes here (true).
func sends_guards() -> bool:
	return false


## Where somebody who walks a road by himself should be, or null: as the road says.
func post_of(_unit: KitUnit) -> Variant:
	return null


## Where the breaker walks to next, or null: down its road to the Well.
func breaker_goes(_from: Vector3) -> Variant:
	return null


## The breaker is there. True: it is seen to here, and the run goes on.
func breaker_came() -> bool:
	return false


## The breaker fell. True: that isn't the end here.
func goes_on() -> bool:
	return false
