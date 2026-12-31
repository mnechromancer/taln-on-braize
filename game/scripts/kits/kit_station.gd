class_name KitStation
extends Resource
## One station of Taln's story (P2-51, spec v1.66): a map, the kit he comes to
## there, and what he has to do without. Its words are KitText.STATIONS. The
## stations are in data/map/kits/stations/, in the order of
## KitStoryTuning.stations.

## What is different about a run there.
enum Rule {
	NONE,
	## Where he has thrown himself he falls through, for a while.
	FOOTING,
	## No quiet spell between the sets of waves.
	SLEEP,
	## A wall with three ways through, one of them shut (KitMapLayout.gates).
	WAY_OUT,
	## Waves come from any side, and his map doesn't show them.
	WARNING,
	## Some of them aren't there. Nine people stand at the back (P2-56).
	CERTAINTY,
	## He sees only what is near him, near the Well or near something that shines.
	SIGHT,
	## Whoever he calls falls within seconds.
	COMPANY,
	## His kits have no names, and change without him.
	NAMES,
	## Nobody says how the Well stands, or the Thunderclast.
	COUNT,
	## Roshar, before (P2-57): storms cross the map (KitStorm).
	STORMS,
	## Black copies of him go the other way (KitCopies).
	COPIES,
	## People get away behind him by boat, and he goes down once (KitFerry).
	FERRY,
	## People walk the length of the map with Auntie, and he clears it before them (KitWalk).
	WALK,
	## The map lies under a lake that goes away through holes and comes back (KitLake).
	LAKE,
}

@export var id: StringName = &""
## KitMapLayout.id.
@export var map: StringName = &""
## The kit he has from the start of a run there, and has for good once he Held
## it. Empty: all he has.
@export var kit: StringName = &""
@export var rule: Rule = Rule.NONE
## It is open once he has Held all of these.
@export var after: Array[StringName] = []
## Which Thunderclast it has (KitClast.RAM, KitClast.HAND), or as the map says.
@export var clast: StringName = &""
## The kit's abilities he gets there, and has from then on.
@export var gives: Array[StringName] = []
## This many times as many of them as on the map without the story.
@export_range(0.0, 10.0, 0.05) var crowd: float = 1.0
## How far that goes up by how well he does (KitAnswer): 1 as far as anywhere, less
## where more of them is soon too many.
@export_range(0.0, 2.0, 0.05) var answers: float = 1.0
## Their Health against other runs.
@export_range(0.1, 10.0, 0.05) var tougher: float = 1.0
## And its Fortress and Thunderclast have this many times the Health.
@export_range(0.1, 10.0, 0.05) var stones: float = 1.0
## When he comes back here with all his kits, this much of what more come then
## (KitStoryTuning.again_crowd): less where he needs long as it is.
@export_range(0.1, 2.0, 0.05) var again_crowd: float = 1.0
## The same for what more Health its Fortress and Thunderclast have then.
@export_range(0.1, 2.0, 0.05) var again_stones: float = 1.0
## And when he does without this one's thing somewhere else, this much there.
@export_range(0.1, 2.0, 0.05) var also_crowd: float = 1.0

@export_group("The first time")
## What makes it easier the first time he is there (P2-172). Back at it, on the whole
## way and in free play all of these are off (KitStory.is_first_time).
## So much of a blow counts.
@export_range(0.1, 1.0, 0.05) var taken: float = 1.0
## So many of them come.
@export_range(0.1, 1.0, 0.05) var fewer: float = 1.0
## So many times as many of the Well's guards come with a wave.
@export_range(1.0, 10.0, 0.1) var guards: float = 1.0
## Only walkers and runners come: nobody who throws, nobody big, nobody with a trade.
@export var is_plain: bool = false
## Its Fortress has this much of the Health it has later.
@export_range(0.1, 1.0, 0.05) var fortress: float = 1.0
## So much longer between two stones of its Fortress.
@export_range(1.0, 10.0, 0.1) var throws_rest: float = 1.0
## What he does without there begins once the Fortress is down.
@export var rule_waits: bool = false
## The goal says how to break the Fortress, until he has.
@export var says_how: bool = false

@export_group("Footing")
## Where he came down: this wide and for this long. He has so long to get off it.
@export_range(0.0, 20.0, 0.1, "suffix:m") var hole_radius: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:s") var hole_seconds: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:s") var hole_grace: float = 0.0
@export_range(0.0, 1000.0, 1.0) var fall_damage: float = 0.0
## Fallen through, he is under the map this long.
@export_range(0.0, 10.0, 0.1, "suffix:s") var fall_seconds: float = 0.0

@export_group("Warning")
## Where waves come from (x, z), never twice in a row from the same.
@export var wave_places: PackedVector2Array = []
## His map shows whoever is this near him.
@export_range(0.0, 200.0, 0.5, "suffix:m") var sees: float = 0.0

@export_group("Certainty")
## This share of a wave isn't there.
@export_range(0.0, 1.0, 0.05) var ghosts: float = 0.0
## Where nine people stand (x, z), and how near he gets to one before it is gone.
@export var watchers: PackedVector2Array = []
@export_range(0.0, 50.0, 0.5, "suffix:m") var watchers_go: float = 0.0

@export_group("Sight")
## He sees this far round himself, round the Well, a lantern of his, a tower,
## and round one of their stones.
@export_range(0.0, 100.0, 0.5, "suffix:m") var sight: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var sight_well: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var sight_lantern: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var sight_tower: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var sight_stone: float = 0.0
## A hard landing lights so many times its own radius, for this long.
@export_range(0.0, 20.0, 0.1) var sight_landing: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var sight_landing_seconds: float = 0.0
## How much is left of what he doesn't see.
@export_range(0.0, 1.0, 0.01) var dark: float = 0.0
## The line along a stone where no light is, so that he can tell where one stands
## (P2-120). Nobody of theirs has one.
@export var dark_edges: Color = Color.BLACK
## How much of the dark is off while the camera is up at what stands behind the
## map: he is shown it, and it gets dark on the way down to him.
@export_range(0.0, 1.0, 0.01) var dark_goes: float = 0.0

@export_group("Company")
## Whoever he calls stands this long, and costs this share of the motes.
@export_range(0.0, 60.0, 0.5, "suffix:s") var unit_seconds: float = 0.0
@export_range(0.0, 1.0, 0.05) var unit_cost: float = 1.0

@export_group("Names")
## Another kit comes into his hand this often, and he sees which this long before.
@export_range(0.0, 120.0, 1.0, "suffix:s") var kit_seconds: float = 0.0
@export_range(0.0, 20.0, 0.5, "suffix:s") var kit_warning: float = 0.0

@export_group("Storms")
## The first one, how long it is calm between two, and how long he sees one coming.
@export_range(0.0, 300.0, 1.0, "suffix:s") var storm_first: float = 0.0
@export_range(0.0, 300.0, 1.0, "suffix:s") var storm_every: float = 0.0
@export_range(0.1, 60.0, 0.5, "suffix:s") var storm_warning: float = 0.1
## How fast its front goes, and what it does to whoever stands in the open: his
## Health, a share of an ally's, and the damage to one of theirs.
@export_range(1.0, 100.0, 0.5, "suffix:m/s") var storm_pace: float = 1.0
@export_range(0.0, 1000.0, 1.0) var storm_his: float = 0.0
@export_range(0.0, 1.0, 0.05) var storm_ours: float = 0.0
@export_range(0.0, 10000.0, 5.0) var storm_theirs: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var storm_push: float = 0.0
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var storm_lift: float = 0.0
## Whoever is in the air goes along this much faster.
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var storm_carry: float = 0.0
## Metres of ground it doesn't reach for each metre of what stands before it,
## a little more on both sides, behind a tower, and round the houses.
@export_range(0.0, 10.0, 0.1) var lee: float = 0.0
@export_range(0.0, 5.0, 0.1, "suffix:m") var lee_side: float = 0.0
@export_range(0.0, 20.0, 0.5, "suffix:m") var lee_tower: float = 0.0
@export_range(0.0, 40.0, 0.5, "suffix:m") var lee_home: float = 0.0
## The rain after it: how long, and what it leaves for the army and for walls.
@export_range(0.0, 60.0, 0.5, "suffix:s") var rain_seconds: float = 0.0
@export_range(0.0, 200.0, 1.0) var rain_motes: float = 0.0
@export_range(0.0, 200.0, 1.0) var rain_stone: float = 0.0

@export_group("Copies")
## The first two come, then one more after each wait, up to so many at once.
@export_range(0.0, 300.0, 1.0, "suffix:s") var copy_first: float = 0.0
@export_range(0.0, 300.0, 1.0, "suffix:s") var copy_every: float = 0.0
@export_range(0, 20, 1) var copies_most: int = 0
## What is in their way holds them back once they are this far behind him.
@export_range(0.1, 20.0, 0.1, "suffix:m") var copy_lead: float = 1.0
## One throw of his is a leap of theirs, no farther than this.
@export_range(0.0, 60.0, 0.5, "suffix:m") var copy_leap: float = 0.0
@export_range(0.1, 5.0, 0.05, "suffix:s") var copy_leap_seconds: float = 1.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var copy_leap_height: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var copy_radius: float = 0.0
@export_range(0.0, 500.0, 1.0) var copy_his: float = 0.0
@export_range(0.0, 500.0, 1.0) var copy_ours: float = 0.0
## Each answers what he does with his kit this often, from so near.
@export_range(0.1, 60.0, 0.1, "suffix:s") var copy_answers: float = 1.0
@export_range(0.0, 100.0, 1.0, "suffix:m") var copy_range: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var copy_stone_radius: float = 0.0
@export_range(0, 20, 1) var copy_calls: int = 0
## What it costs the town when one gets there.
@export_range(0.0, 200.0, 0.5) var copy_cost: float = 0.0

@export_group("Ferry")
## How many wait at the landing, how many the boat takes, and how long it is
## there and away.
@export_range(0, 1000, 1) var people: int = 0
@export_range(1, 100, 1) var boat_takes: int = 1
@export_range(0.1, 120.0, 0.5, "suffix:s") var boat_waits: float = 1.0
@export_range(0.1, 120.0, 0.5, "suffix:s") var boat_away: float = 1.0
## How fast they go down to it, to look at: they count as on it at once.
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var boarding_pace: float = 0.0
## People lost for each point the Well would lose (the Walk too).
@export_range(0.0, 20.0, 0.05) var people_a_point: float = 0.0
## Waves come this much sooner with every boat that has left, and never sooner than this.
@export_range(0.0, 1.0, 0.01) var wave_sooner: float = 0.0
@export_range(1.0, 120.0, 0.5, "suffix:s") var wave_least: float = 1.0
## The same once nobody waits any more.
@export_range(0.5, 120.0, 0.5, "suffix:s") var wave_alone: float = 1.0
## And every second from then on each hit hurts him this much more (a share).
@export_range(0.0, 1.0, 0.005) var alone_hurt: float = 0.0

@export_group("Walk")
## The way they go (x, z), from behind them to the pass; how far along it they
## begin, and where on it waves come in from the sides.
@export var walk: PackedVector2Array = []
@export_range(0.0, 200.0, 0.5, "suffix:m") var walk_from: float = 0.0
## How fast she walks, and how fast she runs when he comes down hard this near
## her, for how long, and how long after it nothing makes her run.
@export_range(0.0, 10.0, 0.05, "suffix:m/s") var walk_pace: float = 0.0
@export_range(0.0, 20.0, 0.05, "suffix:m/s") var run_pace: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:m") var run_hears: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var run_seconds: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:s") var run_rest: float = 0.0
## How fast she walks once no Fortress is left.
@export_range(0.0, 10.0, 0.05, "suffix:m/s") var last_pace: float = 0.0
## Whoever is under her feet while she runs takes this much.
@export_range(0.0, 1000.0, 1.0) var run_hurts: float = 0.0
## She stops this far from a Fortress that stands, and for so many of them
## within this far of her head.
@export_range(0.0, 100.0, 0.5, "suffix:m") var stops_at: float = 0.0
@export_range(1, 100, 1) var stops_for: int = 1
@export_range(0.0, 60.0, 0.5, "suffix:m") var stops_near: float = 0.0
## A wave comes this far ahead of her, or this far past the next Fortress.
@export_range(0.0, 200.0, 1.0, "suffix:m") var wave_ahead: float = 0.0
@export_range(0.0, 100.0, 1.0, "suffix:m") var wave_past: float = 0.0
## The Thunderclast gets up behind them after this long. Once it is there it
## takes so many of them, and stands for as long as this.
@export_range(0.0, 600.0, 1.0, "suffix:s") var clast_wakes: float = 0.0
@export_range(0, 1000, 1) var clast_takes: int = 0
@export_range(0.0, 60.0, 0.5, "suffix:s") var clast_rests: float = 0.0
## With every third of its Health that he takes it goes down on its knees for this long.
@export_range(0.0, 60.0, 0.5, "suffix:s") var clast_kneels: float = 0.0
## How many of them carry spears and go beside her.
@export_range(0, 50, 1) var spears: int = 0

@export_group("Lake")
## Seconds until it goes for the first time, and from then on; how long it
## takes to go, stays away and takes to come back.
@export_range(0.0, 600.0, 1.0, "suffix:s") var lake_first: float = 0.0
@export_range(0.0, 600.0, 1.0, "suffix:s") var lake_every: float = 0.0
@export_range(0.1, 60.0, 0.5, "suffix:s") var lake_goes: float = 1.0
@export_range(0.1, 600.0, 1.0, "suffix:s") var lake_out: float = 1.0
@export_range(0.1, 60.0, 0.5, "suffix:s") var lake_comes: float = 1.0
## In it they go this much of their pace, and a sickness spreads this many times as fast.
@export_range(0.05, 1.0, 0.01) var lake_slow: float = 1.0
@export_range(1.0, 10.0, 0.1) var lake_sick: float = 1.0
## One wave comes no later than this before it goes.
@export_range(0.0, 120.0, 1.0, "suffix:s") var lake_wave_before: float = 0.0
## So long after it is out some come for the people from each of the
## wave_places, and more of them every time.
@export_range(0.0, 120.0, 1.0, "suffix:s") var raid_after: float = 0.0
@export_range(0, 100, 1) var raid: int = 0
@export_range(0, 100, 1) var raid_more: int = 0
## Where it goes down (x, z). One under a Fortress is stopped up until that falls.
@export var holes: PackedVector2Array = []
## A hole draws whoever is this near, this fast at its edge, and hurts Taln so much a second there.
@export_range(0.0, 60.0, 0.5, "suffix:m") var hole_reach: float = 0.0
@export_range(0.0, 40.0, 0.5, "suffix:m/s") var hole_pull: float = 0.0
@export_range(0.0, 500.0, 1.0) var hole_his: float = 0.0
## It comes back up out of them for so long: whoever is this near is thrown off,
## and takes this much, and Taln goes up at this speed.
@export_range(0.0, 10.0, 0.1, "suffix:s") var gush_seconds: float = 0.0
@export_range(0.0, 30.0, 0.5, "suffix:m") var gush_reach: float = 0.0
@export_range(0.0, 500.0, 1.0) var gush_hurts: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:m/s") var gush_throws: float = 0.0
## A hard landing in it makes a wave: how far it goes, how fast, how hard it
## pushes them, and how long they lie there.
@export_range(0.0, 60.0, 0.5, "suffix:m") var wave_reach: float = 0.0
@export_range(0.1, 100.0, 1.0, "suffix:m/s") var wave_pace: float = 1.0
@export_range(0.0, 100.0, 0.5) var wave_push: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:s") var wave_stuns: float = 0.0
## While it is out so many of the people fetch fish. There are so many places
## with some, each takes this long, and none farther off than this.
@export_range(0, 1000, 1) var fishers: int = 0
@export_range(0, 1000, 1) var fish: int = 0
@export_range(0.0, 60.0, 0.1, "suffix:s") var fish_seconds: float = 0.0
@export_range(0.0, 500.0, 1.0, "suffix:m") var fish_far: float = 0.0
## How fast they walk and run, how near one of the enemies has to be before they
## run, and how near before he goes after them.
@export_range(0.1, 20.0, 0.1, "suffix:m/s") var fisher_pace: float = 1.0
@export_range(0.1, 20.0, 0.1, "suffix:m/s") var fisher_runs: float = 1.0
@export_range(0.0, 60.0, 0.5, "suffix:m") var fisher_sees: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:m") var fisher_drawn: float = 0.0
## With one of them this near a fish nobody goes for it.
@export_range(0.0, 60.0, 0.5, "suffix:m") var fisher_dares: float = 0.0
## What a hit on the Thunderclast counts for while the lake is in, and while it is stuck in the mud.
@export_range(0.0, 1.0, 0.05) var clast_wet: float = 1.0
@export_range(1.0, 5.0, 0.05) var clast_stuck: float = 1.0
