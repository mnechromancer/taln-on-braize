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
const BUTTONS: Dictionary[StringName, String] = {
	&"left": "Left button", &"right": "Right button", &"q": "Q", &"e": "E", &"r": "R", &"f": "F",
}
const SHORT_BUTTONS: Dictionary[StringName, String] = {
	&"left": "LEFT", &"right": "RIGHT", &"q": "Q", &"e": "E", &"r": "R", &"f": "F",
}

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

const START_TITLE := "Pick a kit"
## By how many kits the run has.
const START_LINES: Dictionary[int, String] = {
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

const AIM_OUTPOSTS := "Break both Fortresses."
const AIM_OUTPOST := "Break the %s Fortress."
const AIM_BREAKER := "Bring the Thunderclast down."
const AIM_WALKS := "It walks. Stop it before the Well."
const LEFT_SIDE := "left"
const RIGHT_SIDE := "right"
const OUTPOST := "Fortress"
const BREAKER := "Thunderclast"
const WELL := "Well"
const HEALTH := "Health"
const SHUT := "shut"

const STEP := "%s hits harder"
const STEP_LINE := "Everything you do with it is a third stronger, and comes back sooner."
const LIGHT := "Next ability"
const SPELL := "A quiet spell"
const WAVE_OF := "Wave %d of %d"
const ASK_NOW := "Press F"
const ASK_LATER := "Not enough light yet"
const ALL_KNOWN := "You have everything"
const AUTO := "auto"
const OFF := "off"
const IN_HAND := "in hand"
const AUTO_ON := "%s goes on by itself"
const AUTO_OFF := "%s waits for you"

const HINT_UNDER := "Shift, held: you go under the map. Nobody can touch you there."
const HINT_SPACE := "Space: you leap out of there. In the air you drop."
const HINT_OVER := "Tab: you see it all from above. Tab again to come back."
const HINT_SWITCH := "Scroll to change kits. The other one goes on by itself."
const HINT_AUTO := "1 to 4: you tell a kit to go on by itself, or to wait."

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
const AGAIN := "Go again"
const QUIT := "Quit"


## [name, line] of an ability of a kit.
static func of(kit: StringName, ability: StringName) -> Array:
	match ability:
		&"left":
			return LEFT[kit]
		&"right":
			return RIGHT[kit]
	return ABILITIES[ability]


static func downs(times: int) -> String:
	return END_DOWNS[mini(times, 2)] % times if times > 1 else END_DOWNS[times]
