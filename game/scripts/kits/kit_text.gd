class_name KitText
extends RefCounted
## Every word the four-kit run shows (P2-41, spec v1.54). p2_41_checks.gd reads
## it for the words the game never uses about a run.

const NAMES: Dictionary[StringName, String] = {
	&"meteor": "Meteor",
	&"plague": "Plaguebringer",
	&"earth": "Earthshaper",
	&"summon": "Summoner",
}
const KIT_LINES: Dictionary[StringName, String] = {
	&"meteor": "You throw yourself. The faster you land, the harder you hit.",
	&"plague": "You shoot from far off and make them ill. The sick make others sick.",
	&"earth": "You build. Walls stop them, towers strike them.",
	&"summon": "You raise an army and tell it where to stand.",
}
## [name, line] by ability; &"left" and &"right" by kit.
const LEFT: Dictionary[StringName, Array] = {
	&"meteor": ["Strike", "A blow in front of you. Harder the faster you go."],
	&"plague": ["Thorn", "A shot. In the body it makes them ill, in the eye it kills."],
	&"earth": ["Spikes", "Stone comes up in a short row in front of you."],
	&"summon": ["Bolt", "Your army goes for whoever you hit."],
}
const RIGHT: Dictionary[StringName, Array] = {
	&"meteor": ["Throw", "Tap to leap. Hold to see the whole map and place the landing."],
	&"plague": ["Sight", "Hold to look far off. Wait a moment and the thorn goes through them all."],
	&"earth": ["Wall", "Tap for a wall where you look. Hold and look along to draw a longer one."],
	&"summon": ["Send", "They go where you look. Hold and look along, and they stand in a line."],
}
const ABILITIES: Dictionary[StringName, Array] = {
	&"cairn": ["Cairn", "A stone they crowd round. Land on it and it throws you on."],
	&"spores": ["Spores", "A cloud where you look. Whoever walks in falls ill and slows down."],
	&"burst": ["Burst", "Everyone who is ill bursts."],
	&"push": ["Push", "The wall in front of you slides until it meets stone. Push one into a Fortress to hurt it."],
	&"tower": ["Tower", "Raise a tower on a lit seam. Each seam has its own kind."],
	&"walk": ["Get up", "Hold on a tower, look, let go. It walks there."],
	&"raise": ["Raise", "One more for your army. It costs motes."],
	&"hound": ["Hounds", "Your army has hounds now. They run down whoever throws."],
	&"sling": ["Sling", "Your army has slings now. They throw over the line."],
	&"bull": ["Bull", "Your army has bulls now. Send in a line and they charge along it."],
	&"lantern": ["Lantern", "Your army has lanterns now. They mend the others and get the fallen up."],
	&"giant": ["Giant", "Four or more of yours bind into one."],
	&"call": ["Call", "They all come back to you."],
}
## What a button is called; a text says {under} for the one that takes him under.
const BUTTONS: Dictionary[StringName, String] = {
	&"left": "Left button", &"right": "Right button", &"q": "Q", &"e": "E", &"r": "R", &"f": "F",
	&"space": "Space", &"under": "Shift", &"over": "Tab",
	&"switch": "Scroll to change kits", &"auto": "1 to 4",
}
const SHORT_BUTTONS: Dictionary[StringName, String] = {
	&"left": "LEFT", &"right": "RIGHT", &"q": "Q", &"e": "E", &"r": "R", &"f": "F",
}
## On a controller, by KitPad.maker().
const PAD_BUTTONS: Dictionary[StringName, Dictionary] = {
	&"xbox": {
		&"left": "RT", &"right": "LT", &"q": "Y", &"e": "X", &"r": "RB", &"f": "Right stick",
		&"space": "B", &"under": "LB", &"over": "View",
	},
	&"playstation": {
		&"left": "R2", &"right": "L2", &"q": "Triangle", &"e": "Square", &"r": "R1", &"f": "R3",
		&"space": "Circle", &"under": "L1", &"over": "Create",
	},
	&"nintendo": {
		&"left": "ZR", &"right": "ZL", &"q": "X", &"e": "Y", &"r": "R", &"f": "Right stick",
		&"space": "A", &"under": "L", &"over": "Minus",
	},
}
const PAD_SWITCH := "Each way on the D-pad is one of your kits"
const PAD_AUTO := "A way on the D-pad, held"
## The ways on the D-pad, by kit.
const PAD_WAYS: Array[String] = ["Up", "Right", "Down", "Left"]

const TOWER_NAMES: Dictionary[StringName, String] = {
	&"thrower": "Thrower", &"hammer": "Hammer", &"bell": "Bell",
}

const COMBOS: Dictionary[StringName, Array] = {
	&"bank": ["Bank shot", "You came off your own wall. You go faster, and the wall flies the other way."],
	&"breach": ["Breach", "You dropped into the ground and came up with all of it."],
	&"splash": ["Splash", "You landed on the sick, and they all burst."],
	&"falling": ["Falling shot", "You looked down the sight in the air. Time slows, and every thorn is full."],
	&"spring": ["Springboard", "You landed on one of your own, and it threw you on."],
	&"pack": ["Pack", "Your hounds ran to where you landed."],
	&"foul": ["Foul stones", "You put spores on a tower. Its stones make them ill now."],
	&"perch": ["Perch", "You draw twice as fast on top of a tower."],
	&"carry": ["Carriers", "Your hound bit a sick one and made the next one ill."],
	&"lit": ["In the light", "Shoot whoever stands near your lantern, and it counts as the eye."],
	&"rampart": ["Rampart", "Your slings throw farther beside a wall."],
	&"mason": ["Mason", "Your lantern mends your walls and towers."],
}

## The enemies with a trade, and the elites (P2-49), by id: its name, and what
## he should know the first time he sees one.
const FOES: Dictionary[StringName, Array] = {
	&"kit_bearer": ["Shieldbearer", "You can't get through the slab from the front. Land on it hard, go round it, or aim for the eye."],
	&"kit_lamp": ["Lamplighter", "It goes off where you kill it. Do that among the others, and away from your own."],
	&"kit_duelist": ["Duelist", "It wants only you. Get out of the ring as it leaps. While it is stuck, you hurt it three times as much."],
	&"kit_student": ["Student", "Hit it long enough with one kit, and it shuts to that kit. Then change kits."],
	&"kit_porter": ["Porter", "You do little to it from above. Hold {under}, go beneath it, and come up."],
}
const SHUT_TO := "It has learned %s"
const TIPPED := "You tipped it over"
const STATE_SHUT := "shut to %s"
const STATE_STUCK := "stuck"
const STATE_TIPPED := "tipped over"
const WON := "Better minions"
const WON_LINE := "You get a shield, a sling and a bull on the %s road. Whoever falls is back with the next wave."

const START_TITLE := "Pick a kit"
## By how many kits the run has.
const START_LINES: Dictionary[int, String] = {
	1: "You play this map with one kit.",
	2: "You play this run with two kits. You pick the second on the way.",
	3: "You play this run with three kits. You pick the others on the way.",
	4: "You pick the others on the way.",
}
const ALL_NAME := "All four"
const ALL_LINE := "Everything at once, from the start."
const NEXT_TITLE := "Pick another kit"
const NEXT_LINE := "It comes into your hand. The one you had goes on by itself."
const OFFER_TITLE := "Pick one"
const UNITS: Dictionary[StringName, String] = {
	&"shield": "shield", &"hound": "hounds", &"sling": "sling", &"bull": "bull", &"lantern": "lantern",
}

## By how many the map has.
const AIM_OUTPOSTS: Dictionary[int, String] = {1: "Break the Fortress.", 2: "Break both Fortresses.", 3: "Break all three Fortresses."}
const AIM_OUTPOSTS_LEFT := "%d Fortresses left: %s and %s."
const AIM_OUTPOST := "Break the %s Fortress."
const AIM_BREAKER := "Bring the Thunderclast down."
const AIM_BREAKER_SOON := "Bring the Thunderclast down. It gets up in %d s."
const AIM_WALKS := "It walks. Stop it before the Well."
## By KitRoad.id.
const SIDES: Dictionary[StringName, String] = {&"left": "left", &"middle": "middle", &"right": "right", &"only": ""}
## The kinds of ground, by the kit each was made for: its name, and what it is.
const GROUNDS: Dictionary[StringName, Array] = {
	&"meteor": ["Stones", "Pillars to come off, and high rocks to throw yourself from."],
	&"plague": ["Long view", "One straight road, and a shelf on each side to shoot from."],
	&"earth": ["Gaps", "Walls across the road. Everyone has to come through the same gaps."],
	&"summon": ["Open field", "Room for a long line, and a way round on both sides."],
}
## By KitMapLayout.id.
const MAPS: Dictionary[StringName, Array] = {
	&"two": ["Two roads", "A Fortress on each. The ground is the same on both."],
	&"three": ["Three roads", "A Fortress on each, and all four kinds of ground."],
	&"stones": ["Stones", "One kit. Ground for Meteor."],
	&"view": ["Long view", "One kit. Ground for Plaguebringer."],
	&"gaps": ["Gaps", "One kit. Ground for Earthshaper."],
	&"field": ["Open field", "One kit. Ground for Summoner."],
	&"gates": ["Three gaps", "One kit. One of the three ways through the wall is always shut."],
}
const MAP_ROW := "Map: %s"
const MAP_TITLE := "Pick a map"
const OUTPOST := "Fortress"
const BREAKER := "Thunderclast"
const WELL := "Well"
const HEALTH := "Health"
const SHUT := "shut"

## Taln's story, by KitStation.id (P2-51). name; kit: how he comes by it; rule:
## what he does without there; taln: as he begins; toauma: when the Fortress falls.
const STORY := "Taln's stations"
const STORY_LINE := "One station a run. You come to a new kit at each."
const STATIONS: Dictionary[StringName, Dictionary] = {
	&"shelf": {
		"name": "The Shelf",
		"kit": "You throw yourself and hit by how fast you land.",
		"rule": "You fall through if you stand where you just landed.",
		"taln": "I've fallen here before. I know where not to stand.",
		"toauma": "You fall here nine times. I counted.",
	},
	&"watch": {
		"name": "The Long Watch",
		"kit": "\"My grandmother kept this alive on the crossing. I've fed it since.\"",
		"rule": "You get no quiet between the waves.",
		"taln": "I'll take the first watch. Jezrien can have the second.",
		"toauma": "Nobody comes for second watch. I looked.",
	},
	&"gates": {
		"name": "The Gates",
		"kit": "\"I've had time to get good at walls.\"",
		"rule": "They come through three gaps, and one of them is always shut.",
		"taln": "Kalak would build this better. I'll build it twice.",
		"toauma": "Wall is crooked. I said left.",
	},
	&"quiet_field": {
		"name": "The Quiet Field",
		"kit": "\"I trained soldiers for this. I can do the same with stone.\"",
		"rule": "They come from any side, and you can't see them on the map.",
		"taln": "They aren't coming back. I hope they're resting.",
		"toauma": "These soldiers do not talk back. You will like them.",
	},
}
const SPEAKERS: Dictionary[StringName, String] = {&"taln": "Taln", &"toauma": "Toa'uma"}
## What he says at the end, by whether he Held it.
const STORY_ENDS: Dictionary[bool, String] = {true: "That's one more. I'm still here.", false: "That one was bad. Again."}
const STORY_MARKS := ["You haven't made a mark yet.", "You've made one mark.", "You've made %d marks."]
const STORY_HELD := "Held: %s"
const STORY_ALL := "You've been to every station there is so far."
const STORY_AGAIN := "Begin the story again"
const STORY_AGAIN_LINE := "You go back to the first station, without your marks."
const KIT_BACK := "You have it back. It goes on by itself until you take it."
const FELL_THROUGH := "You fell through"
const GO_ON := "Go on"
const TO_START := "Back to the start screen"
const BACK := "Back"

const STEP := "%s hits harder"
const STEP_LINE := "Everything you do with it is a third stronger, and comes back sooner."
const LIGHT := "Next ability"
const SPELL := "A quiet spell"
const WAVE_OF := "Wave %d of %d"
const ASK_NOW := "Press {f}"
const ASK_LATER := "Not enough light yet"
const ALL_KNOWN := "You have everything"
const AUTO := "auto"
const OFF := "off"
const IN_HAND := "in hand"
const AUTO_ON := "%s goes on by itself"
const AUTO_OFF := "%s waits for you"

const HINT_UNDER := "{under}, held: you go under the map. Nobody can touch you there."
const HINT_CLEAR := "Hold {under} along this road, and you go under it twice as fast now."
const HINT_SPACE := "{space}: you leap out of there. In the air you drop."
const HINT_OVER := "{over}: you see it all from above. {over} again to come back."
const HINT_SWITCH := "{switch}. The other one goes on by itself."
const HINT_AUTO := "{auto}: you tell a kit to go on by itself, or to wait."

const IN_TIME := "In time   %d m/s"
const IN_A_ROW := "%d in a row"
const STRUCK := "%d struck"
const SPEED := "%d m/s"
const CRUSHED := "%d crushed"
const BURST := "%d burst"
const FELL_ILL := "%d fell ill"
const FAR := "%d m"
const ILL := "%d ill"
const STONE := "%d stone"
const MOTES := "%d motes   %d of %d"
const EYE_OPENS := "An eye opens"
const NO_STONE := "You need %d stone"
const NO_SEAM := "Look at a lit seam"
const NO_WALL := "No wall in front of you"
const NO_TOWER := "Look at a tower"
const NO_ROOM := "No room there"
const NO_MOTES := "You need %d motes"
const ARMY_FULL := "Your army is full"
const NOBODY := "You have nobody to send"
const GIANT_NEEDS := "Four or more, close together"
const NOT_NOW := "Not down here"
const OUTPOST_FELL := "The %s Fortress is down"
const BREAKER_OPENED := "You can hurt the Thunderclast now"
const BREAKER_ROSE := "It gets up"
const TOWER_FELL := "You lost a tower"

const HELD := "The Well stands"
const CLOSED := "The Well is dark"
const END_TIME := "%d:%02d"
const END_KILLS := "%d down"
const END_WELL := "Well at %d%%"
const END_DOWNS := ["You never went down", "You went down once", "You went down %d times"]
const END_COMBOS := "%d of 12 things two kits do together"
const END_FASTEST := "Your fastest landing: %d m/s"
## By how many kits the next run has.
const NEXT_RUN: Dictionary[int, String] = {
	3: "You get three kits in your next run.",
	4: "You get all four kits in your next run.",
}
const HOLD_FOR: Dictionary[int, String] = {
	3: "Hold the Well, and you get three kits in the run after.",
	4: "Hold the Well, and you get all four kits in the run after.",
}
## The ground, seconds there, how many a minute, damage a minute.
const END_GROUND := "%s: %d:%02d there, %d down and %d damage a minute"
const AGAIN := "Go again"
const QUIT := "Quit"


## A button by the name it has on whatever he plays with.
static func button(id: StringName, short: bool = false) -> String:
	if not KitPad.on:
		return SHORT_BUTTONS[id] if short else BUTTONS[id]
	match id:
		&"switch":
			return PAD_SWITCH
		&"auto":
			return PAD_AUTO
	return PAD_BUTTONS[KitPad.maker()][id]


## A text with its {buttons} by name.
static func with_buttons(text: String) -> String:
	if not text.contains("{"):
		return text
	for id in BUTTONS:
		text = text.replace("{%s}" % id, button(id))
	return text


## What takes the kit in that place, before its name in the corner.
static func kit_key(index: int) -> String:
	return PAD_WAYS[index] if KitPad.on else str(index + 1)


## [name, line] of an ability of a kit.
static func of(kit: StringName, ability: StringName) -> Array:
	match ability:
		&"left":
			return LEFT[kit]
		&"right":
			return RIGHT[kit]
	return ABILITIES[ability]


static func marks(times: int) -> String:
	return STORY_MARKS[2] % times if times > 1 else STORY_MARKS[times]


static func downs(times: int) -> String:
	return END_DOWNS[mini(times, 2)] % times if times > 1 else END_DOWNS[times]
