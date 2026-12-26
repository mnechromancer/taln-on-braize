class_name LaneTuning
extends Resource
## The lane map (P2-33, spec v1.21): three lanes between the Well and three
## breakers, a wave down each on one timer, the Well's Health, and what fells
## a breaker. Also the lane map's settings for Heave's charged shot and the
## weight of a landing. Values live in data/tuning/lane_tuning.tres; the
## defaults here are deliberately zero. First-playable placeholders.

@export_group("Waves")
## Seconds from the cycle's start to the first wave.
@export_range(0.0, 120.0, 0.5, "suffix:s") var first_wave_delay: float = 0.0
## Seconds between waves; every standing breaker sends one at once.
@export_range(1.0, 300.0, 0.5, "suffix:s") var wave_interval: float = 1.0
## A wave walks out over this long, across the lane, not in one clump (spec v1.27).
@export_range(0.0, 60.0, 0.5, "suffix:s") var wave_spread: float = 0.0
## Its walkers come this many together, up to this far to either side of the lane's middle.
@export_range(1, 50, 1) var wave_group: int = 1
@export_range(0.0, 60.0, 0.5, "suffix:m") var wave_half_width: float = 0.0
## Every wave this many times as big, walkers and the others alike (spec v1.29).
@export_range(0.1, 10.0, 0.05) var wave_scale: float = 1.0
## Walkers in a lane's first wave, and how many each later wave adds.
@export_range(0, 200, 1) var wave_size: int = 0
@export_range(0.0, 50.0, 0.1) var wave_growth: float = 0.0
## The enemies that come beside the walkers, and how many of each in each
## wave (type id to number), from the first. Past its end the last
## plan_repeat waves come round again, plan_growth times as many each round.
@export var foes: Array[LaneFoe] = []
@export var wave_plan: Array[Dictionary] = []
@export_range(1, 20, 1) var plan_repeat: int = 1
@export_range(1.0, 5.0, 0.05) var plan_growth: float = 1.0
## Every nth wave brings a commander down each lane (0: never).
@export_range(0, 50, 1) var commander_every: int = 0
## 0 keeps every walker alive however far Taln is (the slice despawns them).
@export_range(0.0, 500.0, 1.0, "suffix:m") var despawn_distance: float = 0.0

@export_group("Allied constructs")
## Seconds between the Well's sendings of constructs, the first at once
## (spec v1.26: on their own clock, apart from the waves).
@export_range(1.0, 300.0, 0.5, "suffix:s") var ally_send_interval: float = 1.0
## Constructs in each, down each standing lane, and how many each wave
## already sent adds (0 and 0: Taln holds alone).
@export_range(0, 100, 1) var ally_wave_size: int = 0
@export_range(0.0, 50.0, 0.1) var ally_wave_growth: float = 0.0
@export_range(1.0, 10000.0, 1.0) var ally_hp: float = 1.0
@export_range(0.0, 1000.0, 0.5) var ally_damage: float = 0.0
@export_range(0.05, 10.0, 0.05, "suffix:s") var ally_interval: float = 1.0
@export_range(0.1, 10.0, 0.1, "suffix:m") var ally_strike_radius: float = 0.1
## The strike is a cone this wide toward the enemy it faces.
@export_range(1.0, 360.0, 1.0, "suffix:°") var ally_strike_angle: float = 1.0
## An enemy this near is closed on and fought; otherwise it walks on.
@export_range(0.1, 30.0, 0.1, "suffix:m") var ally_engage_radius: float = 0.1
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var ally_speed: float = 0.0
## Walkers this near a construct attack it; they hit it at its body.
@export_range(0.0, 30.0, 0.1, "suffix:m") var ally_pull_radius: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:m") var ally_body_radius: float = 0.0
## They form up this far in front of the Well, this far apart.
@export_range(0.0, 60.0, 0.5, "suffix:m") var ally_muster_ahead: float = 0.0
@export_range(0.1, 10.0, 0.1, "suffix:m") var ally_spacing: float = 0.1
## At most this many abreast; more walk in ranks behind, so none is pushed
## into the lane's walls.
@export_range(1, 40, 1) var ally_abreast: int = 1
## In an outpost's ring they hold this far apart (more than a guard's strike is wide from its middle).
@export_range(0.1, 10.0, 0.1, "suffix:m") var ally_hold_spacing: float = 0.1
## Each construct standing in a breaker's site wears it this many seconds a second.
@export_range(0.0, 5.0, 0.01) var ally_wear_rate: float = 0.0

@export_group("The Well")
@export_range(1.0, 100000.0, 1.0) var well_hp: float = 1.0
## Walkers this near leave the lane's flow and attack it; they hit it at its body.
@export_range(0.0, 30.0, 0.1, "suffix:m") var well_pull_radius: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var well_body_radius: float = 0.0

@export_group("Breakers")
## Seconds Taln must stand in a breaker's site, in all, for it to fall.
@export_range(0.0, 600.0, 0.5, "suffix:s") var breaker_hold_seconds: float = 0.0
## Each kill of a kit break made inside the site takes this off the hold.
@export_range(0.0, 10.0, 0.05, "suffix:s") var break_cut_per_kill: float = 0.0

@export_group("Risen breaker")
## A test, off (spec v1.45): once its outposts have fallen the breaker gets up
## and walks to the Well, and has to be stopped on the way.
@export var risen_on: bool = false
@export_range(0.0, 30.0, 0.1, "suffix:s") var risen_rise_seconds: float = 0.0
## What it takes to bring it down, against Impact's, the towers' and the constructs' own damage.
@export_range(1.0, 100000.0, 1.0) var risen_hp: float = 1.0
@export_range(0.0, 20.0, 0.05, "suffix:m/s") var risen_speed: float = 0.0
## How fast it moves across the lane, toward a wall that draws it or back to the middle.
@export_range(0.0, 20.0, 0.05, "suffix:m/s") var risen_turn_speed: float = 0.0
## How far its body reaches from its middle, and how far past that it breaks what is in its way.
@export_range(0.0, 20.0, 0.1, "suffix:m") var risen_radius: float = 0.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var risen_reach: float = 0.0
## A landing as far off as Impact still reaches it does this share of one on its middle.
@export_range(0.0, 1.0, 0.01) var risen_edge_share: float = 0.0
## A construct's blow at it is this share of its usual one; each at its feet slows it by this share.
@export_range(0.0, 10.0, 0.01) var risen_ally_share: float = 0.0
@export_range(0.0, 10.0, 0.01) var risen_ally_slow: float = 0.0
## How wide the constructs stand before it, as a share of their line's width.
@export_range(0.0, 2.0, 0.01) var risen_stand_spread: float = 0.0
## Its blow at a setup in its way or at the Well, and how often.
@export_range(0.0, 10000.0, 1.0) var risen_blow: float = 0.0
@export_range(0.05, 30.0, 0.05, "suffix:s") var risen_blow_interval: float = 1.0
## How hard the camera shakes as it gets up beside Taln; its steps, less.
@export_range(0.0, 1.0, 0.05) var risen_trauma: float = 0.0

@export_group("Outposts")
## An outpost's Health, and how near its middle constructs open it and landings wear it.
@export_range(1.0, 10000.0, 1.0) var outpost_hp: float = 1.0
@export_range(0.1, 30.0, 0.1, "suffix:m") var outpost_radius: float = 0.1
## Each construct in the ring of the outpost in front wears it this much a second.
@export_range(0.0, 100.0, 0.05) var outpost_ally_wear: float = 0.0
## A landing on the middle falling at outpost_land_full_speed or faster wears
## it this much; slower, in proportion; at the ring's edge, outpost_land_edge_share of it;
## under outpost_land_min_speed, nothing.
@export_range(0.0, 1000.0, 0.5) var outpost_land_wear: float = 0.0
@export_range(0.0, 1.0, 0.01) var outpost_land_edge_share: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:m/s") var outpost_land_min_speed: float = 0.0
@export_range(0.1, 60.0, 0.1, "suffix:m/s") var outpost_land_full_speed: float = 1.0
## Seconds after a landing before the next one wears it.
@export_range(0.0, 60.0, 0.5, "suffix:s") var outpost_land_rest: float = 0.0
## Investiture an outpost pays when it falls (income_scale applies).
@export_range(0.0, 1000.0, 1.0) var outpost_income: float = 0.0
## A test, off (spec v1.46): an outpost's fall takes all Strain off.
@export var outpost_clears_strain: bool = false
## The other way of the same test, off: 1 Strain comes off once this long has
## gone by since Strain last changed.
@export var strain_fades: bool = false
@export_range(0.5, 120.0, 0.5, "suffix:s") var strain_fade_seconds: float = 1.0

@export_group("Guards")
## Outposts and standing breakers strike: this far, this often, this long
## after marking the ground, this wide.
@export_range(0.0, 60.0, 0.5, "suffix:m") var guard_range: float = 0.0
@export_range(0.05, 30.0, 0.05, "suffix:s") var guard_interval: float = 1.0
@export_range(0.0, 10.0, 0.05, "suffix:s") var guard_windup: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var guard_burst_radius: float = 0.0
@export_range(0.0, 1000.0, 0.5) var guard_damage_ally: float = 0.0
@export_range(0.0, 1000.0, 0.5) var guard_damage_taln: float = 0.0

@export_group("Taln on a lane")
## A commander Taln's landing hit this lately is his kill, whoever ends it.
@export_range(0.0, 60.0, 0.5, "suffix:s") var assist_seconds: float = 0.0
## Walkers within this distance of Taln turn on him while he stands at lane
## level; above aggro_height (on the high ground between lanes) they pass by.
@export_range(0.0, 30.0, 0.1, "suffix:m") var aggro_radius: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:m") var aggro_height: float = 0.0

@export_group("Lane readout")
## The HUD's count of each lane: discs this far apart along it, this wide.
@export_range(1.0, 60.0, 0.5, "suffix:m") var probe_step: float = 1.0
@export_range(1.0, 60.0, 0.5, "suffix:m") var probe_radius: float = 1.0
@export_range(0.05, 5.0, 0.05, "suffix:s") var probe_interval: float = 0.05

@export_group("Heave, the charged shot")
## Held, Heave's landing runs out along the aim this fast (0: the aim view of
## spec v1.13 #12 instead).
@export_range(0.0, 60.0, 0.1, "suffix:m/s") var heave_charge_rate: float = 0.0
## A charged shot's arc peaks at apex × (distance / reach), no lower than
## this share of apex: power is height, and height is the landing's weight.
@export_range(0.05, 1.0, 0.01) var heave_charge_min_apex: float = 1.0
## The far shot (spec v1.22, a test): the charge's rate grows this fast while
## held, so a long hold crosses the map.
@export_range(0.0, 500.0, 0.5, "suffix:m/s²") var heave_charge_accel: float = 0.0
## The farthest a charged shot lands (0: the overcharge's reach).
@export_range(0.0, 500.0, 1.0, "suffix:m") var heave_charge_max_reach: float = 0.0
## The highest a charged shot's arc peaks (0: no cap).
@export_range(0.0, 200.0, 0.5, "suffix:m") var heave_charge_apex_cap: float = 0.0
## While charging, the camera pulls out to the whole map and stays there until he lands.
@export var heave_charge_wide_view: bool = false

@export_group("Falling star")
## A test, off (spec v1.42): a full bar of Agony is not banked. It makes
## Meteor's next held Heave a falling star, anywhere on the map.
@export var star_on: bool = false
## While it is on Agony comes this many times as fast: a bar every minute or two.
@export_range(0.1, 20.0, 0.1) var star_agony_mult: float = 1.0
@export_range(0.0, 60.0, 0.5, "suffix:m") var star_apex: float = 0.0
## How much harder than his own weight a star is pulled down.
@export_range(1.0, 10.0, 0.1) var star_gravity: float = 1.0
@export_range(0.0, 60.0, 0.5, "suffix:m") var star_radius: float = 0.0
## The least it strikes for. Impact's own damage for so hard a fall is more at
## these numbers (171 at its first level), and then that counts.
@export_range(0.0, 2000.0, 1.0) var star_damage: float = 0.0
## The landings it counts for on an open outpost.
@export_range(1.0, 20.0, 0.5) var star_outpost_worth: float = 1.0
@export_range(0.0, 60.0, 0.5, "suffix:s") var star_burn_seconds: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:m") var star_burn_radius: float = 0.0
## Damage a second to whatever stands in the fire.
@export_range(0.0, 500.0, 1.0) var star_burn_damage: float = 0.0
@export_range(0.0, 1.0, 0.05) var star_trauma: float = 0.0
## While it is on every wave is this many times as big, on top of wave_scale:
## a star is worth more than a tower and a mending stone, and against the usual
## waves nothing would need building.
@export_range(0.1, 10.0, 0.05) var star_wave_scale: float = 1.0

@export_group("Bargains")
## A commander's offer leaves out what would give this kit nothing on the lane
## (spec v1.41): nothing there searches for Taln, for one.
@export var bargains_must_act: bool = false

@export_group("Camera")
## How far up the lane, past Taln, the camera looks: what comes is worth more
## of the screen than what is behind him (spec v1.30).
@export_range(0.0, 20.0, 0.25, "suffix:m") var look_ahead: float = 0.0
## Near the map's edge the camera stops and he walks up the screen, with no
## more than view_past_edge of nothing in view (spec v1.40). Off, it follows
## him to the edge, and at the breaker most of the screen is empty.
@export var view_keeps_to_map: bool = false
@export_range(0.0, 20.0, 0.25, "suffix:m") var view_past_edge: float = 0.0

@export_group("First look")
## A test, off (spec v1.47): before a run the camera starts at the breaker and
## comes down the lane to Taln, naming what it passes. A press ends it.
@export var first_look_on: bool = false
## How long it stays with each thing, the way there included, and how long
## that way takes.
@export_range(0.1, 20.0, 0.1, "suffix:s") var first_look_stop_seconds: float = 1.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var first_look_glide_seconds: float = 0.0
## How many times as far off as in play the camera stands meanwhile.
@export_range(1.0, 5.0, 0.1) var first_look_zoom: float = 1.0
## It frames the ground this much nearer the Well than what it shows, which
## keeps that clear of the words along the bottom.
@export_range(0.0, 20.0, 0.5, "suffix:m") var first_look_lift: float = 0.0
## The setup spots nearest the Well it frames together.
@export_range(1, 12) var first_look_spots: int = 1

@export_group("Landing weight")
## A landing that hits at least this many holds the world for hit_stop_seconds
## (real time) at hit_stop_scale.
@export_range(1, 100, 1) var hit_stop_min_hits: int = 1
@export_range(0.0, 0.5, 0.005, "suffix:s") var hit_stop_seconds: float = 0.0
@export_range(0.01, 1.0, 0.01) var hit_stop_scale: float = 1.0
## The crater: its size as a share of the strike's radius, and how long it stays.
@export_range(0.0, 1.0, 0.01) var crater_share: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:s") var crater_seconds: float = 0.0
## How long the landing's count stays on screen.
@export_range(0.0, 10.0, 0.1, "suffix:s") var count_seconds: float = 0.0

## star_wave_scale while a FallingStar is on, or 1. Not saved: it sets this.
var wave_times: float = 1.0
@export_group("The fall")
## A breaker shakes and flashes for this long as each third of its hold goes
## (spec v1.50). 0: it doesn't.
@export_range(0.0, 3.0, 0.05, "suffix:s") var fall_crack_seconds: float = 0.0
@export_range(0.0, 1.0, 0.01) var fall_crack_trauma: float = 0.0
## When the last breaker falls the world all but stops for this long, at this speed.
@export_range(0.0, 2.0, 0.01, "suffix:s") var fall_stop_seconds: float = 0.0
@export_range(0.01, 1.0, 0.01) var fall_stop_scale: float = 1.0
## Then the breaker sinks this far in this long.
@export_range(0.1, 5.0, 0.05, "suffix:s") var fall_sink_seconds: float = 1.0
@export_range(0.0, 40.0, 0.5, "suffix:m") var fall_depth: float = 0.0
## Counted from the fall: when the camera pulls out to the whole lane, when the
## light leaves the breaker, how long it takes to the Well (0: no fall is shown,
## the end screen comes at once), and how long the held lane stays in view.
@export_range(0.0, 5.0, 0.05, "suffix:s") var fall_view_after: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:s") var fall_sweep_after: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:s") var fall_sweep_seconds: float = 0.0
@export_range(0.0, 10.0, 0.05, "suffix:s") var fall_rest_seconds: float = 0.0
## The screen darkens this much before the end screen, over this long.
@export_range(0.0, 1.0, 0.01) var fall_dark: float = 0.0
@export_range(0.0, 3.0, 0.05, "suffix:s") var fall_dark_seconds: float = 0.0
## Any press after this long cuts it short.
@export_range(0.0, 5.0, 0.05, "suffix:s") var fall_skip_after: float = 0.0


## Walkers in the wave of this index (from 0).
func walkers_in(index: int) -> int:
	return roundi((wave_size + floori(wave_growth * index)) * wave_scale * wave_times)


## The other enemies in the wave of this index: type id to number.
func foes_in(index: int) -> Dictionary:
	var base: Dictionary = {}
	var times: float = wave_scale * wave_times
	if index < wave_plan.size():
		base = wave_plan[index]
	elif not wave_plan.is_empty():
		var past: int = index - wave_plan.size()
		var again: int = mini(plan_repeat, wave_plan.size())
		base = wave_plan[wave_plan.size() - again + past % again]
		times *= pow(plan_growth, floori(float(past) / again) + 1)
	var out: Dictionary = {}
	for id: StringName in base:
		out[id] = maxi(roundi(base[id] * times), 1)
	return out


func commander_in(index: int) -> bool:
	return commander_every > 0 and (index + 1) % commander_every == 0


## The enemy of this type id; null for a walker.
func foe(id: StringName) -> LaneFoe:
	for entry in foes:
		if entry.type.id == id:
			return entry
	return null
