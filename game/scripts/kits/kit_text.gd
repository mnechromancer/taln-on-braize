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
	&"plague": "You shoot from far off. The sick make others sick.",
	&"earth": "You build. Walls stop them, towers strike them.",
	&"summon": "You raise an army and tell it where to stand.",
}
## [name, line] by ability; &"left" and &"right" by kit.
const LEFT: Dictionary[StringName, Array] = {
	&"meteor": ["Strike", "A blow in front of you. Harder the faster you go."],
	&"plague": ["Thorn", "A shot. In the body it makes them sick, in the eye it kills."],
	&"earth": ["Spikes", "Stone comes up in a short row in front of you."],
	&"summon": ["Bolt", "Your army goes for whoever you hit."],
}
const RIGHT: Dictionary[StringName, Array] = {
	&"meteor": ["Throw", "You throw yourself. Tap: straight ahead. Hold: you see the whole map and pick where you land."],
	&"plague": ["Sight", "Hold to look far off. Wait a moment and the thorn goes through them all."],
	&"earth": ["Wall", "Tap for a wall where you look. Hold and look along to draw a longer one."],
	&"summon": ["Send", "They go where you look. Hold and look along, and they stand in a line."],
}
const ABILITIES: Dictionary[StringName, Array] = {
	&"cairn": ["Cairn", "A stone they crowd round. Land on it and it throws you on."],
	&"spores": ["Spores", "A cloud where you look. Whoever walks in falls sick and slows down."],
	&"burst": ["Burst", "Everyone who is sick bursts."],
	&"push": ["Push", "The wall in front of you slides until it meets stone. Push one into a Fortress to hurt it."],
	&"tower": ["Tower", "Raise a tower on a lit seam. Each seam has its own kind."],
	&"walk": ["Walk", "Hold on one of your towers. Look where you want it, let go. The tower gets up and walks there."],
	&"raise": ["Raise", "One more for your army. It costs motes."],
	&"hound": ["Hounds", "Your army has hounds now. They run down whoever throws."],
	&"sling": ["Sling", "Your army has slings now. They throw over the line."],
	&"bull": ["Bull", "Your army has bulls now. Send in a line and they charge along it."],
	&"lantern": ["Lantern", "Your army has lanterns now. They get the fallen up, and whoever is badly hurt goes to one."],
	&"giant": ["Giant", "Four or more of yours bind into one."],
	&"call": ["Call", "They all come back to you."],
}
## What a button is called as the game comes; a text says {under} for the one that
## takes him under. What he plays with now is button()'s.
const BUTTONS: Dictionary[StringName, String] = {
	&"left": "Left button", &"right": "Right button", &"q": "Q", &"e": "E", &"r": "R", &"f": "F",
	&"space": "Space", &"under": "Shift", &"over": "Tab",
	&"switch": "Scroll to change kits", &"auto": "1\u00a0to\u00a04", &"pause": "Esc",
}
const SWITCH_BY := "%s and %s change kits"
## On a controller, by KitPad.maker().
const PAD_BUTTONS: Dictionary[StringName, Dictionary] = {
	&"xbox": {
		&"left": "RT", &"right": "LT", &"q": "Y", &"e": "X", &"r": "RB", &"f": "Right stick",
		&"space": "B", &"under": "LB", &"over": "View", &"pause": "Menu",
	},
	&"playstation": {
		&"left": "R2", &"right": "L2", &"q": "Triangle", &"e": "Square", &"r": "R1", &"f": "R3",
		&"space": "Circle", &"under": "L1", &"over": "Touchpad", &"pause": "Options",
	},
	&"nintendo": {
		&"left": "ZR", &"right": "ZL", &"q": "X", &"e": "Y", &"r": "R", &"f": "Right stick",
		&"space": "A", &"under": "L", &"over": "Minus", &"pause": "Plus",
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
	&"bank": ["Bank shot", "You bounced off your own wall. You're faster now, and the wall flies on the way you were going."],
	&"breach": ["Breach", "You dropped into the ground and came up with all of it."],
	&"splash": ["Splash", "You landed on the sick, and they all burst."],
	&"falling": ["Falling shot", "You looked down the sight in the air. Time slows, and every thorn is full."],
	&"spring": ["Springboard", "You landed on one of your own, and it threw you on."],
	&"pack": ["Pack", "Your hounds ran to where you landed."],
	&"foul": ["Foul stones", "You put spores on a tower. Whoever its stones hit falls sick."],
	&"perch": ["Perch", "You draw twice as fast on top of a tower."],
	&"carry": ["Carriers", "Your hound bit a sick one and made the next one sick."],
	&"lit": ["In the light", "One of your soldiers has a lantern. A thorn anywhere on whoever stands in its light is as good as in the eye."],
	&"rampart": ["Rampart", "Your slings throw farther beside a wall."],
	&"mason": ["Mason", "One of yours carries a lantern, and mends your walls and towers."],
}

## The enemies with a trade, and the elites (P2-49), by id: its name, and what
## he should know the first time he sees one.
const FOES: Dictionary[StringName, Array] = {
	&"kit_bearer": ["Shieldbearer", "You can't get through the slab from the front. Land on it hard, go round it, or aim for the eye."],
	&"kit_lamp": ["Lamplighter", "It goes off where you kill it. Do that among the others, and away from your own."],
	&"kit_duelist": ["Duelist", "It wants only you. Get out of the purple ring as it leaps. While it is stuck, you hurt it three times as much."],
	&"kit_student": ["Student", "Hit it long enough with one kit, and it learns that kit: you can't hurt it with that one for a while. Then take another."],
	&"kit_porter": ["Porter", "You do little to it from above. Hold {under}, go beneath it, and come up."],
}
## The Fused of the Desolations (KitFused), by id: its name, and what he should know of it.
const FUSED: Dictionary[StringName, Array] = {
	&"fused_skater": ["Skater", "It skates round you, then comes down the lane it has marked. If you raise a wall in that lane, it is stuck in it."],
	&"fused_diver": ["Diver", "It goes into the ground and comes up under you. Hold {under} as it comes, go near it, and you throw it out."],
	&"fused_lifter": ["Lifter", "It hangs over you and throws up whoever is in its ring. After that it has to come down for a moment."],
}
## Before the first one of them: what the lights over it are.
const FUSED_LIGHTS := ["The lights over it", "It heals while one is lit. Each light goes out for another button of yours, so use all you have. With none left, hit it."]
const FUSED_COMES := "A Fused is coming: the %s"
const FUSED_SOON := "A Fused is coming in %d seconds: the %s"
const FUSED_AGAIN := "It knows that one"
const FUSED_OPEN := "No lights left. Hit the %s now"
const FUSED_GRABBED := "You threw it out of the ground"
const FUSED_DOWN := "You brought the %s down"
const FUSED_STATE_OPEN := "has no lights left. Hit it now"
## Where he can't change them himself.
const STUDENT_WAIT := "Hit it long enough with one kit, and it learns that kit: you can't hurt it with that one for a while. Leave it until you have another."
const SHUT_TO := "It has learned %s"
const TIPPED := "You tipped it over"
## What to do about it, beside the picture of the kit it is shut to, while that one is in his hand.
## They go on from its name; where it has none, `state_alone` makes a sentence of its own.
const STATE_SHUT := "knows this kit. {switch}"
## The same where he can't.
const STATE_SHUT_WAIT := "can't be hurt with this one now"
const STATE_STUCK := "is stuck. Hit it now"
const STATE_TIPPED := "is on its side. Hit it now"
## An elite with one of his plates (KitThief): what Toa'uma calls it, after
## men Taln has told him about (the talk "recruits"), and what it is where nothing has a name.
const THIEVES: Dictionary[StringName, String] = {
	&"harran": "Harran", &"edrin": "Edrin", &"mott": "Mott",
	&"dob": "Dob", &"harl": "Harl", &"mett": "Mett",
}
const THIEF := "It"
const THIEF_TOOK := "%s has one of your plates. Get it back"
const THIEF_BACK := "%s is back, with your plate on"
const PLATE_BACK := "You have your plate back"
const PLATE_CARD := ["One of your plates", "Bring it down and you get the plate back, with all your Health. If it gets away, it comes back on your next run with the plate on."]
const PLATED_CARD := ["Your plate is back", "You wear it over the new one. Until you go down, a blow takes a fifth less."]
const END_THIEF := "%s got away with your plate"
const END_PLATE := "You took your plate back from %s"
const HERE_THIEF := "%s has one of your plates"
const HERE_THIEF_WAITS := "%s still has your plate, and comes back"
const WON := "Better minions"
## The game has made the picture easier to draw.
const PLAINER := ["Bigger pixels", "It was slow before. Settings, Picture puts them back."]
const NO_GLOW := ["The glow is off", "It was slow before. Settings, Picture puts it back."]
const WON_LINE := "Where the %s Fortress was you get a shield, a sling and a bull now. Whoever falls is back with the next wave."

const START_TITLE := "Taln"
const START_LINE := "He keeps them out of the Well. There are a lot of them."
## In its place where his file was damaged.
const DAMAGED: Dictionary[int, String] = {
	SaveFile.Was.FROM_BEFORE: "Your save was damaged. You have the one from just before it.",
	SaveFile.Was.BROKEN: "Your save is damaged and can't be read. You begin anew, and the old file stays.",
}
## Over the kits on it.
const FREE_TITLE := "Or play one run"
## By how many kits the run has.
const START_LINES: Dictionary[int, String] = {
	1: "You play this map with one kit.",
	2: "You play this run with two kits. Break a Fortress, and you pick the second.",
	3: "You play this run with three kits. Break a Fortress, and you pick another.",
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
const AIM_OUTPOSTS_LEFT := "%d Fortresses to go: %s and %s."
const AIM_OUTPOST := "Break the %s Fortress."
## How a Fortress is broken, in the goal's place at the first station (P2-172).
const HOW := "Hold {right}, put the ring on the Fortress, let go."
const HOW_AWAY := "Now throw yourself away from it."
const HOW_AGAIN := "Hold {right} and land on it again, from far off."
## The same with the other kits, each at the station where he gets it.
const HOW_EYE := "An eye opens on the Fortress now and then. Shoot it."
const HOW_WALL := "Put a wall up before the Fortress:  {right}"
const HOW_PUSH := "Look at the Fortress, push the wall into it:  {e}"
## Where pushing is something he puts a point into first.
const HOW_POINT := "Put your point into Push:  {f}"
const HOW_SPIKES := "Hit the Fortress with spikes:  {left}"
const HOW_ARMY := "Shoot the Fortress and your army goes for it:  {left}"
const AIM_BREAKER := "Bring the Thunderclast down."
## Between two of them, where a run goes on (P2-144).
const AIM_RESTS := "The next Thunderclast is on its way."
## While they are at it.
## Over its bar once little of it is left.
const WELL_LOW := "Well  %d%%"
const AIM_WELL := "Get them away from the Well."
## On the whole way (P2-81): one of them is enough, and at its end his wall.
const MARCH_AIM_ANY := "Break one Fortress. Any of them."
const MARCH_AIM_WALL := "Go to your wall."
const MARCH_AIM_MARK := "Put a mark up:  {f}"
const AIM_BREAKER_SOON := "Bring the Thunderclast down. It gets up in %d s."
const AIM_GOES_SOON := "Bring the Thunderclast down. It goes for the Well in %d s."
const AIM_WALKS := "Bring it down before it gets to the Well."
## Close to it, where nobody can say how close.
const AIM_WALKS_NEAR := "It's nearly at the Well. Stop it."
const AIM_WALKS_LEFT := "Bring it down. It has %d m left to the Well."
## It stands there and strikes it (P2-145).
const STONE_THERE := "It's at the Well"
const AIM_THERE := "It's at the Well. Bring it down now."
const AIM_WALKS_THERE := "Bring it down now. %d more blows and it's over."
## By KitRoad.id.
const SIDES: Dictionary[StringName, String] = {&"left": "left", &"middle": "middle", &"right": "right", &"only": "",
		&"first": "first", &"second": "second", &"third": "third", &"back": "back"}
## The kinds of ground, by the kit each was made for: its name, and what it is.
const GROUNDS: Dictionary[StringName, Array] = {
	&"meteor": ["Stones", "Pillars to bring down on them, and high rocks to throw yourself from."],
	&"plague": ["Long view", "One straight road, and shelves beside it. Come up on one from below, and you draw twice as fast."],
	&"earth": ["Gaps", "Walls across the road. Everyone has to come through the same gaps."],
	&"summon": ["Open field", "Room for a long line, and a way round on both sides."],
}
## By KitMapLayout.id.
const MAPS: Dictionary[StringName, Array] = {
	&"two": ["Two roads", "A Fortress on each road. The ground is the same on both."],
	&"three": ["Three roads", "A Fortress on each road, and all four kinds of ground."],
	&"round": ["All round", "The Well is in the middle. Break a Fortress and nobody comes from that side."],
	&"turns": ["Turning walls", "Two rings of stone round the Well. Break a Fortress and its ring is yours."],
	&"stones": ["Stones", "One kit. Ground for Meteor."],
	&"view": ["Long view", "One kit. Ground for Plaguebringer."],
	&"gaps": ["Gaps", "One kit. Ground for Earthshaper."],
	&"field": ["Open field", "One kit. Ground for Summoner."],
	&"gates": ["Three gaps", "One kit. One of the three ways through the wall is always shut."],
	&"descent": ["The way down", "One kit. One road, and the walls get higher."],
	&"stair": ["The stair", "Five steps up the middle, and a road on each side."],
	&"count": ["The ring", "Nine stones in a ring, and room for one more."],
	&"eleven": ["The plain", "Rock and grass, and a town at the end of it."],
	&"night": ["The pens", "Stone pens to walk them into, and a town."],
	&"ferry": ["The crossing", "A way between two cliffs, down to the water."],
	&"pass": ["The valley", "One road north, with other valleys on both sides."],
	&"lake": ["The lake", "Water up to the knee, and holes it goes down."],
}
## When its Fortress is down, by KitRing.id.
const RINGS: Dictionary[StringName, String] = {
	&"outer": "The outer ring is yours. It goes when they stand in a gap.",
	&"inner": "The inner ring is yours. It goes when they stand in a gap.",
}
## The first time one of them is about to go on.
const TURNS_CARD := ["The ring turns", "A stone comes into each gap. It strikes any of them in there, and it throws you. The Fortresses turn the rings until you break them."]
## He stands where a stone comes in.
const RING_COMES := "A stone comes in here. Get out of the gap"
const RING_CAUGHT := "The ring caught %d"
const MAP_ROW := "Map: %s"
## How long a run in free play goes on (P2-144): the row's two answers, and what he is
## told over the kits once he has picked the second.
const LONG_ROW: Array[String] = ["Ends: a Thunderclast falls", "Ends: the Well closes"]
const LONG_LINE := "Bring one Thunderclast down and the next gets up. They take more each time."
## His longest on a map: none down, one, more.
const LONGEST: Array[String] = ["Your longest here: %d:%02d", "Your longest here: one Thunderclast, %d:%02d", "Your longest here: %d Thunderclasts, %d:%02d"]
## Under the maps: how many Thunderclasts, and how long.
const LONGEST_SHORT: Array[String] = ["%d:%02d", "One Thunderclast, %d:%02d", "%d Thunderclasts, %d:%02d"]
## Among what he did best, with the one he has beaten: the new one is in the big numbers.
const LONGEST_BEATEN := "Longest here. Before that it was %d:%02d"
const LONGEST_MOST := "More Thunderclasts than ever here. Before that it was %d"
## Said as one falls, and what the Well gets for it: some of its stones, or none any more.
const ONWARD_FELL: Array[String] = ["", "That's one down", "That's %d down"]
const ONWARD_FARTHEST := "%d down, your most here"
const ONWARD_BACK := ". The Well gets %d stones back"
const ONWARD_NOTHING := ". The Well gets nothing back now"
## As they all stand: one Fortress, or more.
const ONWARD_STANDS: Array[String] = ["The Fortress stands again, with another Thunderclast", "The Fortresses stand again, with another Thunderclast"]
const MAP_TITLE := "Pick a map"
## What the small squares on a map's plan are (KitPlanKey).
const PLAN_KEY: Array[Array] = [[&"fortress", "Fortress"], [&"clast", "Thunderclast"], [&"well", "The Well"], [&"lights", "Lights that still burn"]]
const OUTPOST := "Fortress"
const BREAKER := "Thunderclast"
## Which one it is, where a run goes on.
const BREAKER_NO := "Thunderclast %d"
const WELL := "Well"
const HEALTH := "Health"
## The first thing he is told, ever: what it is all about.
const WELL_CARD := ["The Well", "It's behind you. They all want to get in. If it goes dark, the run is over."]
## The first time one of its nine stones goes dark (P2-141).
const WELL_STONE_CARD := ["The Well", "They got a ninth of it, so one of its nine stones is dark. It's on the side they came in on."]
## The first time the Thunderclast goes for the Well.
const WALKS_CARD := ["Don't let it in", "If it gets to the Well the run is over, however full that is. You can still hurt it."]
## Up on one that walks (KitRide).
const RIDE_CARD := ["Get up on it", "Go under with {under} and come up below it, or come down on it. Up there you hurt it half again as much, until it throws you off."]
const RIDE_AIM: Dictionary[StringName, String] = {
	&"throws": "You're on its back. Its stones go where you look.",
	&"runs": "You're on its back. It runs where you look.",
}
const RIDE_SHAKES := "It's throwing you off"
## The same where it has to strike the Well: so many blows, and what each takes.
const WALKS_CARD_BLOWS := "At the Well it breaks %s of it with each blow. You can hurt it on the way there, and while it stands there."
const BLOW_TAKES: Array[String] = ["", "all", "half", "a third", "a quarter", "a fifth"]
## The first time one of their marks is under him.
const RINGS_CARD := ["Get out of that ring", "Rings with teeth are theirs, and something comes down in them. Rings without teeth are yours."]
## The first time he keeps his speed as Meteor.
const SPEED_CARD := ["In one go", "Throw yourself on as you land and you keep your speed. Twice as fast hits four times as hard."]
## The first time he is hurt.
const HEALTH_CARD := ["Your Health", "Stay away from them for %d seconds and it comes back. Faster under the map."]

## Taln's story, by KitStation.id (P2-51). icon and name; kit: how he comes by
## it; rule: what he does without there. What they say there is KitTalkText's.
const STORY := "Taln's stations"
const STORY_LINE := "One station a run.\nThere are nine."
## Once he has Held one.
const STORY_LINE_HELD := "One station a run.\nYou have Held %d of %d."
## Under their pictures on his way.
const STATIONS_SHORT: Dictionary[StringName, String] = {
	&"shelf": "The Shelf", &"watch": "The Watch", &"gates": "The Gates", &"quiet_field": "Quiet Field", &"parting": "Parting",
	&"descent": "Descent", &"muster": "Muster", &"stair": "The Stair", &"count": "The Count",
}
const STATIONS: Dictionary[StringName, Dictionary] = {
	&"shelf": {
		"icon": &"footing",
		"name": "The Shelf",
		"kit": "You throw yourself and hit by how fast you land.",
		"rule": "You fall through if you stand where you just landed.",
	},
	&"watch": {
		"icon": &"sleep",
		"name": "The Long Watch",
		"kit": "\"This is my grandmother's. You have to feed it every day.\"",
		"rule": "You get no break between the waves.",
	},
	&"gates": {
		"icon": &"way_out",
		"name": "The Gates",
		"kit": "\"I've built a lot of these. The corners are the hard part.\"",
		"rule": "They come through three gaps, and one of them is always shut.",
	},
	&"quiet_field": {
		"icon": &"warning",
		"name": "The Quiet Field",
		"kit": "\"I trained soldiers for years. Farm boys, mostly.\"",
		"rule": "They come from any side. Your map only shows who is near, and nobody warns you about the Well. Leave soldiers there.",
	},
	&"parting": {
		"icon": &"not_there",
		"name": "The Parting",
		"kit": "Four of them can become a giant now, and you can call a bull.",
		"rule": "Half of them aren't there. Those have no shadow, and from below you don't see their steps.",
	},
	&"descent": {
		"icon": &"dark",
		"name": "Ninefold Descent",
		"kit": "You can call somebody who carries a lantern.",
		"rule": "It's dark. You see what is near you, near the Well or near a lantern.",
	},
	&"muster": {
		"icon": &"brief",
		"name": "The Muster",
		"kit": "\"They won't last here.\"",
		"rule": "Whoever you call falls within seconds. They cost half the motes.",
	},
	&"stair": {
		"icon": &"nameless",
		"name": "The Unlettered Stair",
		"kit": "You have all four, one at a time.",
		"rule": "Your kits have no names here and you can't pick one. Every half minute you have another one in your hand.",
	},
	&"count": {
		"icon": &"tally",
		"name": "Where He Kept the Count",
		"kit": "You have all four from the start.",
		"rule": "Nobody can tell you how the Well stands, or the Thunderclast.",
	},
}
## Back at a station he has Held (P2-76): what he does without there as well, by
## the station he knows it from: [name, line].
const ALSO: Dictionary[StringName, Array] = {
	&"shelf": ["Your footing", "You fall through if you stand where you just landed."],
	&"watch": ["Sleep", "You get no break between the waves."],
	&"quiet_field": ["Your map", "It only shows who is near, and nobody warns you about the Well."],
	&"parting": ["Being sure", "Half of them aren't there. Those have no shadow."],
	&"descent": ["Daylight", "You see what is near you, near the Well or near a lantern."],
	&"muster": ["Soldiers who last", "Whoever you call falls within seconds. They cost half the motes."],
	&"stair": ["Names", "Your kits have no names. You can't pick one, it changes by itself."],
	&"count": ["Word of the Well", "Nobody can tell you how it stands, or the Thunderclast."],
}
const AGAIN_ROW := "Go back to a station"
const AGAIN_LINE := "You have all your kits there, and do without one more thing."
const AGAIN_TITLE := "Where do you go back to?"
const AGAIN_NOTE := "You have all your kits there, and go without one more thing. Hold the Well, and a memory comes back to you."
const AGAIN_NOTE_PLAIN := "You have all your kits there, and go without one more thing."
## A station he has been back to: Held without so many of the others' things.
const AGAIN_DONE := "%s  (%d of %d)"
## What each takes from him, in a word: nine of them stand on one screen.
const TAKES: Dictionary[StringName, String] = {
	&"shelf": "No footing", &"watch": "No sleep", &"gates": "One way always shut", &"quiet_field": "No map, no warning",
	&"parting": "Half of them aren't there", &"descent": "No daylight", &"muster": "Soldiers fall in seconds",
	&"stair": "No names, no picking", &"count": "Nobody counts",
}
## In the pause, over what he goes without.
## Over what each of his buttons does, in the pause.
const BUTTONS_TITLE := "Your buttons"
## The three he has with every kit: [button, icon, name, line].
const WAYS: Array[Array] = [
	[&"space", &"leap", "Leap", "You leap out of there. In the air you drop."],
	[&"under", &"under", "Under the map", "Hold it and you go down through the ground. Nobody can touch you there. Let go under a stone, and you stand on top of it."],
	[&"over", &"map", "From above", "You see it all from above. Press it again to come back."],
]
const HERE_WAY := "The whole way, %d of 9"
const ALSO_TITLE := "%s, and without what?"
const ALSO_NOTE := "%s\nPick one more thing to go without."
const ALSO_NOTE_BACK := "%s\nPick one more thing to go without. Hold the Well, and a memory comes back to you."
const ALSO_HELD := "%s  (Held)"
const ALSO_CARD := "And without: %s"
const ALSO_NOTHING := "Nothing more"
const ALSO_NOTHING_LINE := "The station as it is."
const ALSO_TWICE := "As it was the first time, with twice as many enemies."
const RETURN_TITLE := "A memory comes back to you"
const RETURN_LINE := "Your kit hits as hard as before."
const RETURN_ROW := "You know it again."
## The whole way (P2-81).
const MARCH_ROW := "The whole way"
const MARCH_LINE := "All nine in a row. After each you go without one more thing, and a kit hits harder."
const MARCH_ABOUT := "At each place you break one Fortress, or the Thunderclast. You have one Well for all nine, and it gets a little back in between. After each place you pick one thing to go without until the end, and which kit hits a third harder for it. It takes about a quarter of an hour, and you can stop after any place."
const MARCH_BEGIN := "From %s"
const MARCH_ON := "Go on to %s"
const MARCH_AGAIN_LINE := "All nine once more, with a full Well."
const MARCH_ANEW := "Again from %s"
const MARCH_ANEW_LINE := "With what you'd given up by then."
const MARCH_OVER_LINE := "The way you're on is gone then."
const MARCH_FAR := "You got through %d of the nine."
const MARCH_TIMES := ["", "You've gone the whole way once. The quickest: %d:%02d", "You've gone the whole way %d times. The quickest: %d:%02d"]
const MARCH_THROUGH := "Through %s"
const MARCH_ASK := "What do you go on without?"
## Where only one thing is left to give up.
const MARCH_ASK_ONE := "You go on without this."
const MARCH_THING := "%s hits\na third harder"
const MARCH_STOP := "Stop here for now"
const MARCH_STOP_LINE := "You can go on to %s another time."
const MARCH_LEG := "%d of 9"
const MARCH_CARD := "From here on without: %s"
const MARCH_WELL := "The Well stands at %d%%"
const MARCH_NEXT := "%s is next. %s"
const MARCH_TRY := "The whole way, from %s"
const MARCH_LEFT := "You got as far as %s."
const MARCH_DONE := "The whole way"
const MARCH_MORE := "There are more of them the next time."
## The Desolations before Braize (P2-57), as he tells of them. The same three lines.
## Practice (P2-147): its row, its screen, and who has no words of his own in FOES.
const PRACTICE_ROW := "Practice"
const PRACTICE_DUE := "Practice: %s"
const PRACTICE_LINE := "One of them, again and again, and you have all four kits. The Well takes no harm."
const PRACTICE: Dictionary[StringName, Array] = {
	&"crowd": ["A crowd", "Fifty of them, and they all want into the Well. Go where they are thickest."],
	&"fort": ["Fortress", "It throws stones at whoever is near. Break it, and its own nine stones fall on them."],
	&"wheel": ["Round Fortress", "Its stones close in, then they fly out. Get out from between them first, then go in close."],
	&"clast": ["Thunderclast", "Its stones come down in the purple rings. After a while it gets up. Then get on its back."],
	&"ram": ["The one that runs", "It runs down the purple lane. Stand before a pillar and step aside, and it gets stuck in it."],
	&"hand": ["The one below", "It comes up under you. Get out of the purple ring, or hold {under} until the hand has closed."],
}
## Where the HUD counts the waves in a run.
const PRACTICE_BAR := "{pause}: another one, or stop"
const PRACTICE_AGAIN := "Another one comes"
const PRACTICE_NOT_MET := "You haven't met this one yet."
## On its tile, and under them once he has done it in practice.
const PRACTICE_DOWN := "%d down"
const PRACTICE_BEST := "Your fastest: %s"
## In play, where he reads what to do; what is said as they are down, and as some got away.
const PRACTICE_AIM := "%s: %d down"
const PRACTICE_BEST_YET := "%s, your fastest"
const PRACTICE_IN := "Some got into the Well. That one doesn't count."

const TRY_ROW := "Try any of the nine"
const TRY_NOTE := "For testing. You have what the stations before it give, and nothing is kept."
const PAST_ROW := "Roshar, before"
const PAST_LINE := "Desolations he remembers.\nYou have all four kits there."
const PAST_NOTE := "Five runs of their own, long before Braize. They change nothing at your stations."
## The cycle of Desolations (P2-173, KitCycle, KitCycleScreens).
const CYCLE_ROW := "Five Desolations"
const CYCLE_LINE := "Teach people before each one. Hold on Braize in between."
const CYCLE_ABOUT := "They come five times. You have a few days before each one to teach people, and whoever lives keeps some of it. Between two of them you are on Braize, and the longer you hold there, the more people there are when you are back. About 40 minutes, and you can stop between two parts."
const CYCLE_ON := "Go on: %s"
const CYCLE_BEGIN := "Begin with 1,000 people"
const CYCLE_OVER := "Begin again"
const CYCLE_OVER_LINE := "The one you are in is gone then."
const CYCLE_HARD := "How many come and how hard they hit, in every run."
const CYCLE_BEST := "Your best: %s people alive at the end"
const CYCLE_TIMES: Array[String] = ["", "You have been through it once", "You have been through it %d times"]
const CYCLE_STOP := "Stop for now"
const CYCLE_STOP_LINE := "It waits for you on the Roshar screen."
const CYCLE_KIT := "Pick a kit"
const CYCLE_KIT_LINE := "You have it for all of them. The next one comes later."
const CYCLE_KIT_MORE := "Another kit"
const CYCLE_BACK: Array[String] = ["The first Desolation", "The second Desolation", "The third Desolation", "The fourth Desolation", "The fifth Desolation"]
const CYCLE_PEOPLE := "%s people"
const CYCLE_DAYS := "%d days until they come"
const CYCLE_TODAY := "They come today"
const CYCLE_TEACH := "One lesson a day. What do you teach?"
const CYCLE_TAUGHT := "They are here."
const CYCLE_GO := "Fight"
const CYCLE_GO_ON := "Go on"
## A lesson: its name, and what it does known and known well.
const LESSONS: Dictionary[StringName, Array] = {
	&"bronze": ["Bronze", "Everybody who fights beside you hits 40% harder and takes 40% more.", "They hit 90% harder and take 90% more."],
	&"drill": ["Drill", "Three with spears go where you go.", "Six with spears go where you go."],
	&"masons": ["Masons", "People build a wall across each road, and again in every quiet spell.", "Two walls across each road."],
	&"slings": ["Slings", "Two with slings stand guard and throw at whoever comes near.", "Four with slings stand guard."],
	&"surgeons": ["Surgeons", "Your soldiers mend by themselves. Your Health comes back half again as fast.", "They mend twice as fast, and so do you."],
	&"cellars": ["Cellars", "People can hide. Whoever gets in does 30% less harm.", "Whoever gets in does 55% less harm."],
	&"signals": ["Signal fires", "You hear of each Fused 12 seconds before. It comes with one light out.", "It comes with two lights out."],
	&"letters": ["Letters", "People forget one lesson fewer after each Desolation.", "They forget two lessons fewer."],
}
const LESSON_STEPS: Array[String] = ["", "known", "known well"]
const LESSON_MOST := "They know that well already."
const CYCLE_LIVED := "%s of %s people live"
const CYCLE_STOOD := "%d%% of the place stands"
const CYCLE_DOWNED := "You brought the %s down"
const CYCLE_FORGET: Array[String] = ["", "Whoever knew it is gone. Pick one lesson they forget.", "Whoever knew it is gone. Pick %d lessons they forget."]
const CYCLE_KEEPS := "They remember everything you taught them."
const CYCLE_KNOW := "What they know now"
const CYCLE_NOTHING := "Nothing yet"
const CYCLE_WAY := "What you saw it do, you can do too"
const CYCLE_WAY_LINE := "Pick one. You have it from now on."
const CYCLE_WAY_FROM := "From the %s"
const CYCLE_TO_HOLD := "Back to Braize"
const CYCLE_TO_HOLD_LINE := "Hold for as long as you can. That is how many years they have."
const CYCLE_YEARS := "%d years"
const CYCLE_HELD := "You held for %d:%02d"
const CYCLE_GROWN := "%s people became %s"
const CYCLE_NEXT := "Back to Roshar"
const CYCLE_DONE := "%s people live"
const CYCLE_DONE_LINE := "You bought them %s years."
const CYCLE_DONE_BEST := "That is more than ever before."
const HOLD_AIM := "Hold for as long as you can"
const HOLD_YEARS := "%d years"
const HOLD_BACK := "A light is back"
const HOLD_CARD := ["The nine lights", "One goes out every few seconds, and sooner for whoever gets in. Bring a Fused down and one comes back. When all are dark, they go back to Roshar."]
const PAST: Dictionary[StringName, Dictionary] = {
	&"eleven": {
		"icon": &"storm",
		"name": "Eleven Years",
		"kit": "\"The long one. About the sixth year, I think.\"",
		"rule": "Storms come from the east and hurt whoever they hit. Before one, some ground gets stripes. Stand there, or be up in the air.",
	},
	&"night": {
		"icon": &"copies",
		"name": "The Night Before",
		"kit": "\"Stand still! When you walk, they walk.\"",
		"rule": "Black copies of you go for the town. Every step you take up the road, they take down it.",
	},
	&"ferry": {
		"icon": &"ferry",
		"name": "The Ferry",
		"kit": "\"It was only supposed to be for the morning.\"",
		"rule": "Ten people get on each boat. When you go down here, it's over.",
	},
	&"pass": {
		"icon": &"auntie",
		"name": "The Pass",
		"kit": "\"They had one animal, and she had all the pots.\"",
		"rule": "Auntie is the big one with the load. They walk north with her, and she stops when somebody is in the way.",
	},
	&"lake": {
		"icon": &"lake",
		"name": "The Lake",
		"kit": "\"They've got other boats.\"",
		"rule": "The lake goes out and comes back. While it's out, people from the huts fetch fish. Keep the huts standing.",
	},
}
const PAST_WELL: Dictionary[StringName, String] = {
	&"eleven": "Town",
	&"night": "Town",
	&"ferry": "Landing",
	&"pass": "People",
	&"lake": "Huts",
}
const STORM_COMES := "A storm is coming. Get onto the striped ground"
const STORM_OVER := "The storm is past. Everything is ready again"
const STORM_IN := "Storm in %d"
const STORM_NOW := "Storm"
const STORM_RAIN := "Rain"
const STORM_NEXT := "Next storm"
const STORM_RIDDEN := "It takes you along"
const END_STORMS := "%d storms took %d of them"
const COPIES_NONE := "No copies yet"
const COPIES_NEAR := "%d copies, the nearest %d m from the town"
const END_COPIES := "%d copies of you broken, %d got into the town"
const FERRY_AIM := "Keep them off the landing while the people cross."
const FERRY_ALONE := "The boats are gone. Stay up as long as you can."
const FERRY_LAST := "That was the last boat"
const FERRY_LEAVES := "Boat leaves in %d s"
const FERRY_BACK := "Boat back in %d s"
const FERRY_COUNT := "%d people waiting, %d across"
const FERRY_DONE := "%d people across"
const FERRY_LOST := "%d of them gone"
const FERRY_TITLE := "%d of them got across."
const END_FERRY := "%d people across, %d not"
const WALK_AIM := "Get them to the pass."
const WALK_AIM_FORTRESS := "Break the Fortress ahead of Auntie."
const WALK_AIM_BEHIND := "The Thunderclast is right behind them."
const WALK_GOES := "Walking"
const WALK_HURRIES := "Running"
const WALK_FORTRESS := "Auntie won't go past the Fortress"
const WALK_CROWD := "Auntie won't go on with them there"
const WALK_COUNT := "%d people, %d m to go"
const WALK_RUNS := "Auntie runs"
const WALK_CLAST_KNEELS := "It's on its knees. It will get up again"
const WALK_CLAST_DOWN := "Nobody is behind them any more"
const WALK_TITLE := "%d of them got to the pass."
const END_WALK := "%d people there, %d not"
const LAKE_IN := "The lake is in. It goes in %d s"
const LAKE_GOES := "The lake goes out. Away from the holes"
const LAKE_OUT := "The lake is out for %d s"
const LAKE_COMES := "The lake comes back"
const LAKE_COUNT := "%d baskets of fish"
const LAKE_SAY_GOES := "The lake goes out. Keep away from the holes"
const LAKE_SAY_OUT := "It's out. They go for the fish"
const LAKE_SAY_COMES := "The lake comes back"
const LAKE_SAY_HOLE := "There's a hole under it. More of the lake goes down there now"
const LAKE_AIM_WET := "It stands in water. Hits count for less until the lake is out."
const LAKE_AIM_OUT := "The Thunderclast is stuck in the mud. Hit it now."
const LAKE_TITLE := "They have %d baskets of fish."
const END_LAKE := "%d baskets of fish, %d people gone"
const END_HOLES := "%d went down with the water"
const SPEAKERS: Dictionary[StringName, String] = {&"taln": "Taln", &"toauma": "Toa'uma", &"other": "Toa'uma"}
const STORY_FIRST := "Nine places on Braize, one a run. You are here:"
const END_MARKS := ["", "One mark on your wall", "%d marks on your wall"]
const STORY_MARKS := ["You haven't made a mark on your wall yet.", "You've made one mark on your wall.", "You've made %d marks on your wall."]
const STORY_ALL := "You've been to all nine."
const STORY_AGAIN := "Begin the story again"
const STORY_AGAIN_ROW := "Clears your nine stations. You're asked first."
const STORY_AGAIN_LINE := "You go back to the first station, without your marks, your points and what you've Held. You're told again how things work. You keep what you've reached in the other two modes."
const STORY_KEEP := "No, keep them"
## He gives up a memory for a kit's strength (P2-54).
const GIVE_TITLE := "You can give up a memory"
const GIVE_LINE := "One kit hits harder for good, and you forget it. Toa'uma won't."
## Where he can go back to a station, and what he forgot with it.
const GIVE_LINE_BACK := "\nHold the Well at a station you go back to, and you remember it."
## Beside the ten stones.
const STONES := "What you remember"
const GIVE_ROW := "%s hits a third harder from now on."
const GIVE_ALL := "All four hit a third harder from now on."
const GIVE_NOT_ALL := " He hasn't told all of it."
const GIVE_NONE := "Keep them"
const GIVE_NONE_LINE := "Nothing changes."
const GIVEN := "Memories you gave up: %s"
const CAME_BACK := "Came back: %s"
const TALK_ROWS: Array[String] = ["They talk: all of it", "They talk: only calls", "They talk: not at all"]
## What they have said (P2-79): the page, and the talks that are no memory.
const SAID_TITLE := "What they've said"
const SAID_HINT := "Pick a picture. Press again to go further down"
const SAID_RUN := "This run"
const SAID_NOT_YET := "They haven't talked about this yet"
const SAID_MORE := "They haven't finished"
const SAID_ALL := "That was all of it"
const SAID_GONE := "He doesn't know this any more. Toa'uma does"
## [name, icon].
const TALKS: Dictionary[StringName, Array] = {
	&"day": ["One day off", &"well"],
	&"left": ["Whose left", &"left"],
	&"strap": ["The strap", &"strap"],
	&"palm": ["His hand", &"palm"],
	&"sole": ["His boot", &"sole"],
	&"pot": ["His grandmother's pot", &"pot"],
	&"cousin": ["Toa'uma's cousin", &"cousin"],
	&"count": ["The marks on the wall", &"tally"],
	&"guess": ["Guessing", &"guess"],
	&"woman": ["Who brought Toa'uma", &"woman"],
	&"tooth": ["The tooth", &"tooth"],
	&"body": ["When Toa'uma was big", &"body"],
	&"nine": ["The nine", &"nine"],
	&"who": ["Who is who", &"who"],
	&"crack": ["The crack in the pot", &"crack"],
	&"knock": ["Somebody knocks", &"knock"],
	&"keep": ["Who keeps watch", &"keep"],
	&"shout": ["What Toa'uma shouts at them", &"shout"],
	&"hill": ["Who came to look at Toa'uma", &"hill"],
	&"door": ["One end of a door", &"door"],
	&"eels": ["A barrel of eels", &"eels"],
	&"thistle": ["The cook and his thistles", &"thistle"],
	&"mouthful": ["A bet with Tam", &"mouthful"],
	&"chicken": ["Not the chicken", &"chicken"],
	&"behind": ["Who was behind him", &"warning"],
	&"thanks": ["Saying thank you", &"thanks"],
	&"laugh": ["One fell over by himself", &"fell"],
	&"right": ["Left or right", &"right"],
	&"quiet": ["Too quiet", &"quiet"],
	&"wound": ["His back", &"health"],
	&"scared": ["Toa'uma is scared", &"scared"],
	&"bump": ["Toa'uma hits the wall", &"bump"],
	&"eat": ["Something to eat", &"bowl"],
	&"sleep": ["He should sleep", &"sleep"],
	&"climb": ["Climbing Toa'uma", &"climb"],
	&"stop": ["Stopping for an hour", &"wait"],
	&"out": ["Getting out of the pot", &"way_out"],
	&"home": ["Where the nine are now", &"home"],
	&"dream": ["His dream", &"dream"],
	&"after": ["What they would do after", &"returns"],
	&"cold": ["Whether Toa'uma is cold", &"cold"],
	&"under": ["Toa'uma hates it down there", &"below"],
	&"hold": ["How he holds a sword", &"hold"],
	&"place": ["Where they stand", &"place"],
	&"wash": ["He needs a wash", &"wash"],
	&"early": ["Going there first", &"early"],
	&"orders": ["Who decides", &"orders"],
	&"tell": ["If it gets too much", &"tell"],
	&"over": ["What is behind there", &"over"],
}
## Where his kits have no names: what he should do now (KitRun.aim_text).
const NAMELESS: Dictionary[StringName, String] = {
	&"any": "Break one of those. Any of them.",
	&"one": "Break that one.",
	&"both": "Break both of those.",
	&"three": "Break all three of those.",
	&"other": "Break the other one.",
	&"others": "Break the other two.",
	&"breaker": "Bring that one down.",
	&"walks": "It walks. Stop it.",
	&"near": "It's nearly at the Well. Stop it.",
	&"there": "It's at the Well. Stop it now.",
}
## And what they are called there.
const THIS_ONE := "this one"
const ANOTHER_ONE := "another one"
## Before the kit that comes into his hand by itself.
const NEXT_UP := "Next"
const NAMELESS_FELL_ONLY := "It's down"
const NAMELESS_OPENED := "You can hurt that one now"
## Beside the small map while he looks from above (KitLegend).
const LEGEND: Dictionary[StringName, String] = {
	&"him": "You", &"fortress": "Fortress", &"broken": "A Fortress you broke", &"breaker": "Thunderclast",
	&"theirs": "One of them", &"elite": "An elite", &"yours": "One of yours", &"tower": "A tower of yours",
	&"fused": "Fused", &"fire": "Signal fires: a Fused comes this way",
}
const NOT_BY_HIM := "You can't pick your kit here"
const KIT_BACK := "A Fortress is down, so you have this kit from an earlier station too. It fights by itself until you take it. {switch}."
const FELL_THROUGH := "You fell through and hurt yourself. {space}, and you're up"
const GO_ON := "Go on to the stations"
const GO_ON_MAP := "Go on"
const TO_START := "Start screen"
const BACK := "Back"

const STEP := "%s hits harder"
const STEP_LINE := "Everything you do with it is a third stronger, and comes back sooner."
## The two ways of each kit (KitKnack): what it is called and what it does.
const KNACKS: Dictionary[StringName, Array] = {
	&"slide": ["Slide", "Hold {space} as you come down fast. You go on along the ground and hit whoever is in your way."],
	&"hang": ["Hang", "Hold {right} in the air. You stop there for a moment and pick where you go next."],
	&"upstone": ["Up with stone", "Spikes come up round you wherever you come up from under the map."],
	&"burstwall": ["Burst", "Press {e} again while a wall slides, and it flies apart."],
	&"swap": ["Change places", "Look at a soldier of yours and press {space}. You change places, and whoever is there is thrown back."],
	&"decoy": ["Husk", "You leave a husk where you go under the map. They go for it, then it bursts."],
	&"twice": ["Twice", "Your Cairn takes two landings before it bursts."],
	&"ahead": ["Straight on", "Land fast and you throw a whole line of them. Your walls slide."],
	&"clouds": ["Clouds", "Whoever bursts leaves a small cloud behind."],
	&"gaze": ["In the eye", "Hit an eye with a full thorn, and everyone near falls sick."],
	&"returns": ["There and back", "A wall you push comes back to where it stood."],
	&"rubble": ["Loose stone", "When they break a stone of your wall, it falls on them."],
	&"last": ["Last blow", "Whoever of yours falls strikes everyone round him once more."],
	&"sick": ["Sick stones", "Your bolts and your slings make them sick."],
	&"star": ["Falling stars", "Land fast, and nine stones come down round you."],
	&"outbreak": ["Outbreak", "Whoever bursts makes everyone near sick, and they burst too."],
	&"keep": ["Keeps", "You raise towers twice as strong. They throw three stones at once, and farther."],
	&"muster": ["Muster", "Press {r}, and twelve more soldiers come to you for a while. They cost nothing."],
}
const KNACK_TITLE := "%s, another way"
const KNACK_LINE := "Pick one for this run."
const KNACK_FOR_GOOD := "Pick one. You have it at every station from now on."
const KNACK_SWAP := "Pick one. You have the other so far."
const KNACK_KEPT := "%s   yours so far"
const KNACK_OFFER := "%s, one of two ways"
const KNACK_OFFER_LINE := "You pick how you do something with it."
const YOUR_WAYS := "Your ways"
const LIGHT := "Next ability"
const SPELL := "Quiet. Nobody comes"
const WAVES_LEFT := "%d waves, then quiet"
const LAST_WAVE := "Last wave, then quiet"
## Where it never gets quiet.
const WAVE_NOW := "Wave %d"
const ASK_NOW := "Press {f}"
const ASK_LATER := "Not enough light yet"
const ALL_KNOWN := "You have everything"
const AUTO := "auto"
const OFF := "off"
const IN_HAND := "in hand"
const AUTO_ON := "%s goes on by itself"
const AUTO_OFF := "%s waits for you"

## What a text about the way under the map says where he needn't hold its button (PlaySettings.stays).
const PRESSED_ONCE: Dictionary[String, String] = {
	"Hold {under}": "Press {under}", "hold {under}": "press {under}", "Hold it and": "Press it and",
	"Let go under": "Press it again under", "then let go": "then press it again",
}
const HINT_UNDER := "Hold {under} and you go down through the ground. Nobody can touch you there. Let go under a stone, and you stand on top of it."
const HINT_CLEAR := "Where a Fortress is gone, hold {under} and you go along that road under the ground twice as fast."
const HINT_SPACE := "{space}: you leap out of there. In the air you drop."
const HINT_OVER := "{over}: you see it all from above. {over} again to come back."
const HINT_SWITCH := "{switch}. The one you put away fights by itself."
const HINT_AUTO := "Your other kits fight by themselves. To stop one, or set it going again: {auto}."

const IN_TIME := "You keep your speed"
const IN_A_ROW := "You keep your speed, %d in a row"
## His two ways out, under any kit, and what the leap is in the air.
const WAYS_OUT: Dictionary[StringName, String] = {&"leap": "Leap", &"drop": "Drop", &"under": "Under", &"up": "Up"}
## Under the first look at a place.
const ANY_BUTTON := "Any button to begin"
const STRUCK := "%d struck"
## At the gauge round his mark: how fast he is, and how many he has done in one go.
const SPEED := "%d"
## The same in his first runs, when he doesn't know what that number is.
const SPEED_TOLD := "%d m/s"
const CHAIN := "×%d"
const CRUSHED := "%d crushed"
const BURST := "%d of them burst"
const FELL_ILL := "%d fell sick"
## Struck at The Parting, and nobody was there.
const NOT_THERE := "%d not there"
const FAR := "%d m"
const ILL := "%d sick"
const STONE := "%d stone"
const MOTES := "%d motes   %d of %d"
const EYE_OPENS := "An eye opens %s. Shoot it"
const NO_STONE := "You need %d stone"
const UNDER_IT := "%d under it"
const MORE_STONE := "+%d stone"
const NO_SEAM := "Look at a lit seam"
const NO_WALL := "No wall close in front of you"
const NO_TOWER := "Look at a tower"
const NO_ROOM := "No room for it there"
const WALL_WHOLE := "That wall is whole"
const MEND := "{right}   Mend it   %d stone"
const RAISE_AGAIN := "{right}   Raise it again   %d stone"
const NO_MOTES := "You need %d motes"
const ARMY_FULL := "Your army is full"
const NOBODY := "You have nobody to send"
const NONE_ILL := "Nobody is sick yet"
const GIANT_NEEDS := "Four or more, close together"
const NOT_NOW := "Not down here"
const OUTPOST_FELL := "The Fortress%s is down"
const NAMELESS_FELL := "The one%s is down"
## "The right one is down" was good news to somebody (P2-122).
const FELL_WHERE: Dictionary[String, String] = {"left": " on the left", "right": " on the right", "middle": " in the middle", "back": " at the back"}
const BREAKER_OPENED := "You can hurt the Thunderclast now"
const BREAKER_ROSE := "It goes for the Well"
## What he is told about a Thunderclast that doesn't throw: when it gets up, the
## first and the second time it marks the ground, and when it is stuck.
const HABITS: Dictionary[StringName, Dictionary] = {
	&"ram": {
		&"rose": "It goes for the Well",
		&"marks": "It runs down the purple lane. Get out of it",
		&"again": "Stand behind a pillar and it gets stuck in it",
		&"stuck": "The Thunderclast is stuck. Hit it now",
	},
	&"hand": {
		&"rose": "It goes for the Well",
		&"marks": "It comes up under you. Get out of the purple ring",
		&"again": "Or hold {under} in the ring, let the hand close, then let go",
		&"stuck": "The Thunderclast is stuck. Hit it now",
	},
}
## What the crowd does about him, the first time (KitMinds).
const MINDS: Dictionary[StringName, String] = {
	&"jump": "One of them crouches, then it jumps. Get out of its ring",
	&"pack": "Some of them turn round. They want you, not the Well",
}
## The Fortress whose nine stones go round it (KitWheel).
const WHEEL: Dictionary[StringName, String] = {
	&"in": "The stones close in. Get out from between them",
	&"out": "The stones fly out. Get in close, or far away",
	&"stuck": "Its stones are stuck. Go in and hit it",
}
const TOWER_FELL := "They broke your tower %s"
## Where something is, from him.
const FROM_HIM: Dictionary[StringName, String] = {
	&"ahead": "ahead of you", &"behind": "behind you", &"left": "on your left", &"right": "on your right",
}

## What he left on a map (P2-94), when he first comes near it with the kit it is for.
const REMAINS_USE: Dictionary[StringName, String] = {
	&"wall": "Your old wall. {right} on it raises it again, for half the stone",
	&"cairn": "Your old Cairn. Land on it and it throws you on",
	&"soldier": "Your soldiers from last time. Go near and they get up",
	&"bush": "It grew where you went down. They go for it, and it bursts",
	&"heap": "What is left of the Thunderclast. You find stone in it",
}
## And on the end screen: one of a kind, and more.
const STAYS := "Still here when you come back"
## Where he picks a map: what of his is there.
const YOURS := "Yours there:"
const STAYS_SHORT: Dictionary[StringName, Array] = {
	&"wall": ["a wall", "%d walls"], &"cairn": ["your Cairn", "%d Cairns"], &"soldier": ["a soldier", "%d soldiers"],
	&"bush": ["a bush", "%d bushes"], &"heap": ["a Thunderclast", "%d Thunderclasts"],
}
const STAYS_WHAT: Dictionary[StringName, Array] = {
	&"wall": ["a wall", "%d walls"], &"cairn": ["your Cairn", "%d Cairns"], &"soldier": ["a soldier", "%d soldiers"],
	&"bush": ["a bush", "%d bushes"], &"heap": ["the stones of a Thunderclast", "the stones of %d Thunderclasts"],
}
const HELD := "The Well stands"
const CLOSED := "The Well is dark"
## Where they go for a town (P2-130).
const TOWN_HELD := "The town stands"
const TOWN_CLOSED := "They took the town"
const END_TIME := "%d:%02d"
const END_KILLS := "%s of them down"
const END_WELL := "Well at %d%%"
## Who got in, when it is dark.
const END_STONE_IN := "The Thunderclast got into the Well"
const END_NAMELESS_IN := "The big one got into the Well"
const END_GOT_IN := "%d of them got into the Well"
## Under the title where the Well closed: where he was when most of them got in, and what
## would help, by the kit he has (P2-157). Or how near he was to bringing it down.
const WHY_FAR := "You were far from the Well for %d of the %d who got in."
const WHY_DOWN := "You were down for %d of the %d who got in."
const WHY_STONE := "It had %d%% of its Health left when it struck the last time."
const GUARDS: Dictionary[StringName, String] = {
	&"summon": "Soldiers you send there stay there.",
	&"earth": "A wall over the road stops them for a while.",
	&"meteor": "Hold {right}, and you can throw yourself back there.",
	&"plague": "Hold {right}, and you can hit them from where you are.",
}
## Behind the map (P2-96, KitLandmark): how many of its nine lights burn now.
const LIGHT_OUT := "You put out one of the nine lights up there. %d to go"
const LIGHTS_OUT := "You put out %d of the nine lights up there. %d to go"
const LIGHTS_LAST := "You put out the last of the nine lights up there"
const LIGHT_LAST := "You put out the last of the nine lights up there"
const LIGHT_BACK := "The Well went dark, so one of the nine lights up there burns again. %d to go"
## The Well closed at a station: the next time there.
## What the run gave him, first on the end screen (P2-119): what he is asked once he
## goes on, and where he can go now.
const GAIN_TITLE := "What it gives you"
const GAIN_BACK := "A memory comes back"
const GAIN_GIVE := "You can give up a memory for a harder kit"
const GAIN_KNACK := "Pick one of a kit's two ways"
const GAIN_OPEN := "New station: %s"
## The kit he gets there is what draws him on.
const GAIN_OPEN_KIT := "New station: %s, with %s"
const GAIN_WAY := "New: The whole way, all nine in a row"
## Back at a station he had Held.
const END_WITHOUT := "Held without: %s"
const END_FEWER := "Fewer of them come the next time"
const END_MORE := "More of them come the next time"
const END_DOWNS := ["You never went down", "You went down once", "You went down %d times"]
const END_COMBOS := "%d of 12 combos"
const END_FASTEST := "Your fastest landing: %d m/s"
const END_FASTEST_YET := "%d m/s at a landing"
## His best of a run on Roshar (P2-129): how many of what, or how fast.
const PAST_BEST: Dictionary[StringName, String] = {
	&"eleven": "The town stood, in %d:%02d",
	&"night": "The town stood, in %d:%02d",
	&"ferry": "%d people across",
	&"pass": "%d people at the pass",
	&"lake": "%d baskets of fish",
}
const PAST_SO_FAR := "Best so far: %s"
## What Toa'uma bets he can't do (P2-116, KitBets): on the screen, with how many or
## how long. The words have to be right for each number he may ask for.
const BETS: Dictionary[StringName, String] = {
	&"crowd": "Land on %d at once",
	&"fast": "Land at %d m/s",
	&"air": "Stay off the ground %d s",
	&"sick": "Burst %d of the sick in one go",
	&"crush": "Crush %d with one wall",
	&"giant": "Bind a giant",
	&"elite": "The next elite down in %d s",
	&"clean": "%d s with them round you, and not one blow",
}
const BET_CARD := ["Toa'uma bets you can't", "Do it before the bar runs out: he shouts, they all stagger, and every button is ready. Or a stone goes into his pot, and he shouts farther the next time."]
const BET_DONE := "Done. Toa'uma shouts once they are near"
const BET_NOT := "A stone for his pot"
## How far he is with it: how long so far, or the most in one go.
const BET_ON := "Bet: %s"
const BET_SO_FAR := "%d so far"
const BET_BEST := "best %d"
## More than ever before (KitNoticed), and his fastest landing, all in one line.
const END_BEST := "Your best yet"
const END_MOST: Dictionary[StringName, String] = {
	&"crowd": "%d in one landing",
	&"crush": "%d under a wall",
	&"theirs": "%d under a stone",
	&"sick": "%d burst at once",
}
## Under the film of his best moment (P2-139), and where nobody counts.
const MOMENT_FORT := "A Fortress comes down"
const MOMENT_FORT_SHORT := "a Fortress"
const MOMENTS := "Your best moments"
## Where there is no film of a station yet.
const MOMENT_NONE := "nothing yet"
const MOMENT_UNCOUNTED: Dictionary[StringName, String] = {
	&"crowd": "In one landing",
	&"crush": "Under a wall",
	&"theirs": "Under a stone",
	&"sick": "All of them at once",
}
const END_BET_DONE := "You did what Toa'uma bet you can't"
const END_BET_FIRST := ["You missed Toa'uma's bet. %d stone in his pot", "You missed Toa'uma's bets. %d stones in his pot"]
const END_BET_STONES := ["You missed Toa'uma's bet. %d stones in his pot now", "You missed %d of Toa'uma's bets. %d stones in his pot now"]
const POT_STONES := ["", "One stone in his pot", "%d stones in his pot"]
## Under the three big numbers of the end screen.
const BIG_TIME := "in all"
const BIG_FELL: Array[String] = ["Thunderclast down", "Thunderclasts down"]
const END_FELL: Array[String] = ["%d Thunderclast down", "%d Thunderclasts down"]
const BIG_KILLS := "of them down"
const BIG_WELL := "of the Well left"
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


## A station's words, on Braize or before.
static func station(id: StringName) -> Dictionary:
	return STATIONS[id] if STATIONS.has(id) else PAST[id]


## What they go for on a map.
static func well_of(layout: KitMapLayout) -> String:
	return PAST_WELL.get(layout.id, WELL)


## A line about the Well, for a map where they go for something else.
static func of_well(line: String, layout: KitMapLayout) -> String:
	return line if well_of(layout) == WELL else line.replace("the " + WELL, "the " + well_of(layout).to_lower())


## A button by the name it has on whatever he plays with.
static func button(id: StringName, short: bool = false) -> String:
	if not KitPad.on:
		if id == &"auto" or id == &"pause":
			return BUTTONS[id]
		if id == &"switch":
			var on: int = KeySettings.of(&"kit_next")
			var back: int = KeySettings.of(&"kit_prev")
			return BUTTONS[id] if on == KeySettings.made(&"kit_next") and back == KeySettings.made(&"kit_prev") \
					else SWITCH_BY % [KeySettings.called(on), KeySettings.called(back)]
		return KeySettings.called(KeySettings.of("kit_" + id), short)
	match id:
		&"switch":
			return PAD_SWITCH
		&"auto":
			return PAD_AUTO
	return PAD_BUTTONS[KitPad.maker()][id]


## A text with its {buttons} by name.
static func with_buttons(text: String) -> String:
	if PlaySettings.stays and (text.contains("{under}") or text == WAYS[1][3]):
		for held: String in PRESSED_ONCE:
			text = text.replace(held, PRESSED_ONCE[held])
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


## With a capital, where it begins a line.
static func big(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## A talk's name: the memory's it is, the place's on Roshar it is about.
static func talk_name(id: StringName) -> String:
	if TALKS.has(id):
		return TALKS[id][0]
	return PAST[id].name if PAST.has(id) else KitTalkText.TOPICS[id].memory


static func talk_icon(id: StringName) -> StringName:
	if TALKS.has(id):
		return TALKS[id][1]
	return PAST[id].icon if PAST.has(id) else id


## What there may be only one of.
const ONE: Dictionary[String, String] = {
	"waves": "wave", "motes": "mote", "storms": "storm", "copies": "copy", "people": "person", "baskets": "basket",
	"more waves": "more wave", "days until": "day until", "stones": "stone", "more blows": "more blow", "points": "point"}


## What it means that the Thunderclast walks, by how many of its blows make a Well dark.
static func walks_card(blows: int) -> Array:
	return WALKS_CARD if blows < 1 else [WALKS_CARD[0], WALKS_CARD_BLOWS % BLOW_TAKES[mini(blows, BLOW_TAKES.size() - 1)]]


## Which Fortress is down.
static func fell(side: String, has_names: bool) -> String:
	if side.is_empty():
		return OUTPOST_FELL % "" if has_names else NAMELESS_FELL_ONLY
	var text: String = OUTPOST_FELL if has_names else NAMELESS_FELL
	return text % FELL_WHERE[side] if side in FELL_WHERE else (text % "").replace("The ", "The %s " % side)


## "1 motes" is one mote: a line with its numbers in it, put right.
static func counted(text: String) -> String:
	for many in ONE:
		for before: String in [" ", "\n"]:
			text = (before + text).replace(before + "1 " + many, before + "1 " + ONE[many]).substr(1)
	return text


const NUMBERS: Array[String] = ["none", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
	"thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
const TENS: Array[String] = ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]


## How somebody says a number.
static func in_words(number: int) -> String:
	if number < NUMBERS.size():
		return NUMBERS[maxi(0, number)]
	if number >= 100:
		return str(number)
	return TENS[number / 10] + ("-" + NUMBERS[number % 10] if number % 10 > 0 else "")


## As it stands on a screen.
static func grouped(number: int) -> String:
	return str(number) if number < 1000 else "%d,%03d" % [number / 1000, number % 1000]


## The big round ones, as somebody says them who leaves out his articles.
static func thousands(number: int) -> String:
	var whole: int = number / 1000
	var half: String = " and half" if number % 1000 == 500 else ""
	return ("hundred" if whole == 100 else in_words(whole)) + half + " thousand"


## What he bets, with its number where it has one.
static func bet(id: StringName, many: int) -> String:
	return BETS[id] % many if BETS[id].contains("%d") else BETS[id]


## "is stuck. Hit it now", with no name before it.
static func state_alone(text: String) -> String:
	text = text.trim_prefix("is ")
	return text.left(1).to_upper() + text.substr(1)


## On the screen while it is on: it's a bet and no order.
static func bet_on(id: StringName, many: int) -> String:
	var words: String = bet(id, many)
	return BET_ON % (words[0].to_lower() + words.substr(1))


static func more_stones(more: int, all: int) -> String:
	return END_BET_FIRST[mini(all - 1, 1)] % all if more == all else END_BET_STONES[0] % all if more == 1 else END_BET_STONES[1] % [more, all]


static func stones(many: int) -> String:
	return POT_STONES[2] % many if many > 1 else POT_STONES[many]


static func marks(times: int) -> String:
	return STORY_MARKS[2] % times if times > 1 else STORY_MARKS[times]


static func past_best(id: StringName, number: float) -> String:
	var line: String = PAST_BEST[id]
	return line % [int(number) / 60, int(number) % 60] if line.count("%") > 1 else counted(line % roundi(number))


## The same after a run that went on (P2-144), where several can go out.
static func lights_line(many: int, out: int) -> String:
	return light_line(true, out) if many == 1 else LIGHTS_LAST if out >= KitLandmark.LIGHTS else LIGHTS_OUT % [many, KitLandmark.LIGHTS - out]


## A Thunderclast is down, and another one comes. farthest: he never got so far here.
## back: so many of the Well's stones, of so many that are dark.
static func onward_fell(many: int, farthest: bool, back: int, dark: int) -> String:
	var out: String = ONWARD_FELL[1] if many < 2 else (ONWARD_FARTHEST if farthest else ONWARD_FELL[2]) % many
	return out + (counted(ONWARD_BACK % back) if back > 0 else (ONWARD_NOTHING if dark > 0 else ""))


## His longest on a map: {fell, seconds}. Empty for none.
static func longest(there: Dictionary) -> String:
	if there.is_empty():
		return ""
	var fell: int = int(there.fell)
	return _so_far(LONGEST, fell, int(there.seconds))


static func seconds(much: float) -> String:
	return "%.1f s" % much if much < 60.0 else "%d:%02d" % [int(much) / 60, int(much) % 60]


static func practice_name(id: StringName) -> String:
	return (PRACTICE.get(id, FOES.get(id, [""])) as Array)[0]


## What it is about, for the screen he picks from.
static func practice_line(id: StringName, best: float) -> String:
	var line: String = with_buttons((PRACTICE.get(id, FOES.get(id, ["", ""])) as Array)[1])
	return line if best <= 0.0 else line + "\n" + PRACTICE_BEST % seconds(best)


## has_bar: his name stands on a bar right below it, so it doesn't say it twice.
static func practice_aim(id: StringName, many: int, best: float, has_bar: bool = false) -> String:
	var line: String
	if has_bar:
		line = PRACTICE_ROW if many == 0 else PRACTICE_DOWN % many
	else:
		line = practice_name(id) if many == 0 else PRACTICE_AIM % [practice_name(id), many]
	return line if best <= 0.0 else line + ".  " + PRACTICE_BEST % seconds(best)


static func practice_done(took: float, best: bool) -> String:
	return PRACTICE_BEST_YET % seconds(took) if best else seconds(took)


## The same without saying whose it is.
static func longest_short(there: Dictionary) -> String:
	return _so_far(LONGEST_SHORT, int(there.fell), int(there.seconds))


static func _so_far(lines: Array[String], fell: int, seconds: int) -> String:
	return lines[mini(fell, 2)] % ([fell, seconds / 60, seconds % 60] if fell > 1 else [seconds / 60, seconds % 60])


## What he has beaten just now: more of them down, or as many and longer.
static func longest_beaten(before: Dictionary, fell: int) -> String:
	return LONGEST_MOST % int(before.fell) if fell > int(before.fell) else LONGEST_BEATEN % [int(before.seconds) / 60, int(before.seconds) % 60]


static func light_line(went_out: bool, out: int) -> String:
	var left: int = KitLandmark.LIGHTS - out
	return LIGHT_BACK % left if not went_out else LIGHT_LAST if left == 0 else LIGHT_OUT % left


static func downs(times: int) -> String:
	return END_DOWNS[mini(times, 2)] % times if times > 1 else END_DOWNS[times]


# --- three ways to play (P2-176, spec v2.87) -----------------------------------------

const CAMPAIGN := "Campaign"
const CAMPAIGN_LINE := "Nine places on Braize, five on Roshar. You get points there and put them into your kits."
const CAMPAIGN_FAR := "%d of %d chapters, %d points"
const FINAL := "Final Desolation"
const FINAL_LINE := "Braize, and it doesn't end."
const FREE_ROW := "Free play"
const RUN_ROW := "Desolation run"
const RUN_LINE := "You begin with one kit and 1,000 people. It's over when too few are left."
const MODES_SHUT := "Hold all nine places in the campaign first."

## The campaign's screen.
const CAMPAIGN_FIRST := "You are at the Shelf. Every place gives you points for your kits."
const CHAPTER_POINTS: Dictionary[int, String] = {1: "First quiet", 2: "A Fortress", 4: "The Thunderclast", 8: "Back there, with less", 16: "Twice as many"}
const CHAPTER_HERE := "Points"
## Whether twice as many come (P2-184), as the row says it, and what he is told there.
const TWICE_ROW: Array[String] = ["Enemies: as usual", "Enemies: twice as many"]
const TWICE_TITLE := "Twice as many enemies"
const TWICE_LINE := "Their Fortresses and the Thunderclast have half as much Health again, too. Each place gives you one more point the first time you Hold it like this."
const TWICE_HERE := "One more point if you Hold it like this."
const TWICE_HELD := "Held with twice as many"
const AGAIN_USUAL := "Again, with as many as usual"
const CHAPTER_SHUT := "You get there after %s."
const CHAPTER_AND := " and "
const CHAPTER_KIT := "You come to %s here."
const CHAPTER_BEEN := "You Held it."
const CAMPAIGN_MORE := "Talks, moments, more"
const CAMPAIGN_MORE_LINE := "What you two have said, your best moments, the whole way"

## A kit's tree (KitTree).
const TREE := "Your kits"
const TREE_ROW := "Your kits: %d points to spend"
const TREE_ROW_NONE := "Your kits"
const TREE_LEFT := "%d points to spend"
const TREE_IN := "%d points"
const TREE_COST := "Costs %d points."
const TREE_HAS := "You have it."
const TREE_HAS_OF := "You have %d of %d."
const TREE_BACK := "Press to take it back."
const TREE_ONE_BACK := "Right button: one of them back."
const TREE_NOT_BACK := "You have something that needs it."
const TREE_NEEDS := "You need %s first."
const TREE_SHUT := "Put %d points into what is over it first."
## Between two rows, beside a lock.
const TREE_MORE := "%d points more"
const TREE_PIPS := "one square, one point"
const TREE_SHORT := "You need %d points more."
const TREE_BUY := "Press to take it."
const TREE_NO_KIT := "You come to this kit at %s."
const TREE_ALL_BACK := "Take it all back"
const TREE_ON := "Back to the fight"
const TREE_HARDER: Array[String] = ["Harder", "With %s you hit almost a third harder, and you wait less for each button."]
const MORE: Dictionary[StringName, Array] = {
	&"wide": ["Wider", "You hit whoever stands a quarter farther off when you land."],
	&"thorns": ["Quicker", "You throw thorns a third faster."],
	&"deep": ["More stone", "You carry more stone, and you get it back faster."],
	&"room": ["Bigger army", "You can have five more soldiers, and carry twice the light for them."],
}
## Trying them out in practice before he puts points in.
const TRY := "Try them out"
const TRY_FREE := "All of it is free here, and you keep none of it."
const TRY_CARD := "Press {f} and take whatever you want to see."
const TRY_NOW := "{f}   Your kits"
const TRY_COSTS := "It costs %d points."
const TRY_KEEP := "Put my points in like this"
const TRY_SHORT := "You need %d points more for that."
const TRY_ROWS := "Something needs more points in the rows over it."
const TRY_DONE := "Back to the campaign"
const POINTS_NOW := "{f}   %d points"
const GAIN_POINTS := "%d points for your kits"
## What each thing he put points into has done (KitWorth).
const WORTH: Dictionary[String, String] = {"down": "%s down", "ill": "%s sick", "mended": "%s mended", "motes": "%s motes"}
## What two of his kits do together (KitPair).
const PAIRS: Dictionary[StringName, Array] = {
	&"pair.sown": ["Sown ground", "You leave spores wherever you land fast."],
	&"pair.anvil": ["Anvil", "Land fast near a wall or a tower of yours. You crush whoever is between you and it."],
	&"pair.levy": ["Levy", "Hit ten of them with one landing, and two hounds come to you for a while."],
	&"pair.moss": ["Moss", "Whoever comes up to your walls and towers falls sick."],
	&"pair.glean": ["Gleaning", "You get motes for soldiers from everyone who bursts."],
	&"pair.garrison": ["Garrison", "Four soldiers stand by each tower you raise, for a while."],
}
const PAIRS_TITLE := "Together"
const WORTH_POINTS := "What your points did"
const WORTH_PICKS := "What your picks did"
const WORTH_FAR := "%s with it so far."

## The Final Desolation (KitFinal).
const FINAL_ABOUT := "You go from one of your nine places to the next, in no order, with your kits from the campaign. One Well has to last for all of them, and more of them come every time. Once it goes dark you are asked one thing. How hard you have set the game doesn't count here."
const FINAL_ASK := "Will you break?"
const FINAL_BEST := "Your longest: %d years"
const FINAL_ON := "%d years so far"
const FINAL_GO_ON := "Go on: %s"
const FINAL_WELL_CARD := "It's behind you. They all want to get in. There is one Well for all of the places."
const FINAL_SPEND := "You bring your kits as they are in the campaign."
const FINAL_BEGIN := "Begin"
const FINAL_TRY := "Try it"
const FINAL_TRY_LINE := "For testers, before you have Held all nine: all four kits with every button. Nothing is kept."
const FINAL_PLACES := "%d places behind you"
const FINAL_GETS := "Take one"
const FINAL_WELL: Array[String] = ["The Well", "You get a third of it back."]
const FINAL_BACK := "You get it back"
const FINAL_WITHOUT := "You gave up"
const FINAL_DARK := "The Well is dark, after %d years."
const FINAL_NO := "No. You get %d%% of the Well back, and give up one of these:"
const FINAL_YES := "Yes"
## With how long he has been there, and his longest beside it.
const FINAL_YES_LINE := "It ends here, at %d years."
const FINAL_YES_BEST := "It ends here, at %d years. Your longest is %d."
const FINAL_YES_LONGEST := "It ends here, at %d years. You have never been there longer."
const FINAL_DONE := "%d years"
const FINAL_DONE_BEST := "Longer than ever before."
const FINAL_STOP_LINE := "It waits for you on the first screen."

## A Desolation run (KitRogue).
const RUN_ABOUT := "You begin with one kit and 1,000 people. Before each of five Desolations you pick where it is and teach people what you can. Afterwards you take one of three things, a few times. Between two of them you hold on Braize. It's over when fewer than 150 people are left."
const RUN_NOWHERE := "Nowhere yet"
const RUN_PICKS := "you pick what comes next"
const RUN_KIT_LINE := "You begin with it. Everything else you get on the way."
const RUN_FIRST := "%s\nIt comes with %s."
const RUN_MORE := "%d more after this."
const RUN_NEW_KIT := "A new kit"
## Under a card: what of his it goes with, and that it doesn't come often.
const RUN_WITH := "Goes with %s"
const RUN_RARE := "%s, rare"
## Three others instead of those he has before him.
const RUN_OTHERS := "Three others"
const RUN_OTHERS_LINE := "You can do that %d times more."
const RUN_OTHERS_ONCE := "You can do that once more."
const RUN_LEAST := "It's over below %d"
const RUN_DAYS := "%d days to teach there"
const RUN_NEXT := "where?"
const RUN_LEVEL := "Level %d of %d"
const RUN_LEVEL_LINE := "Each level: 12% more of them, and all of them tougher."
const RUN_LEVEL_OPEN := "You can begin at level %d now."
const RUN_OVER := "Begin again at level %d"
const RUN_TOO_FEW := "That is too few to go on. You bought them %s years."
const RUN_KEEPS := "Write down one lesson"
const RUN_KEEPS_LINE := "You pick which. People know it from the start in your next run."
const RUN_PLACES: Dictionary[StringName, String] = {
	&"eleven": "A town. Get out of the storms, or up over them.",
	&"lake": "Huts by a lake. People fetch fish while it's out.",
	&"pass": "You walk north with Auntie and whoever is behind her.",
	&"night": "A town. Black copies of you walk there when you walk away.",
	&"ferry": "A landing. Ten people get on each boat.",
}
## What is harder at a place, and what he gets for it.
const TWISTS: Dictionary[StringName, Array] = {
	&"usual": ["", "As it always is"],
	&"many": ["A third more of them come.", "You take two things more"],
	&"stone": ["Their stones are much harder.", "One more day to teach"],
	&"early": ["One day less to teach.", "One rare thing more"],
	&"fused": ["Two more Fused come.", "You learn two ways"],
	&"tough": ["All of them are tougher.", "200 people more"],
}
