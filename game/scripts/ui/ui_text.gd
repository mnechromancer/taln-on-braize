class_name UiText
extends RefCounted
## Every player-visible UI string, in the neutral UI register (Narrative Bible
## §8 rule 2): plain labels, never addressed from the fiction, no fourth-wall
## breaks. tools/checks/p2_05_checks.gd greps these (and scene text) for the
## words the between-run screen and HUD must never use.

# HUD
const HEALTH := "Health"
const INVESTITURE := "Investiture"
## Beside its count on the lane map until a few are in (spec v1.44): what falls
## from the swarm was taken for more of the swarm.
const INVESTITURE_HINT := "pick up the white sparks"
const NEXT_LEVEL := "Next level %d"
const INVEST_READY := "Invest  [Tab / Back]"
## Each time a level can be bought on the lane map (spec v1.49).
const NOTICE_LEVEL := "A level is ready. Tab stops the game while you pick"
const DRAW := "Draw"
## The Draw row: Investiture it gives before the station value, and its key (P2-18).
const DRAW_AMOUNT := "Draw  +%d  [E / X]"
## One row per Surge binding: name, cost, key; an empty binding shows its key only.
const SURGE_ROW := "%s  %d  [%s]"
## The shared loop (Design Doc §12): no cost; hold the key to overcharge.
const SURGE_ROW_LOOP := "%s  [%s]  hold: overcharge"
## The same with the Surge's button role first (spec v1.14 #3).
const SURGE_ROW_LOOP_ROLE := "%s  %s  [%s]  hold: overcharge"
## A Surge that holds to aim instead (Heave, spec v1.13 #13).
const SURGE_ROW_LOOP_AIM := "%s  %s  [%s]  hold: aim"
## Heave on the lane map, where holding charges it (spec v1.41): what it does.
const SURGE_ROW_LOOP_CHARGE := "%s  %s  [%s]  jump; hold: farther"
## Heave while a falling star waits (spec v1.42).
const SURGE_ROW_STAR := "%s  %s  [%s]  hold: fall like a star"
const NOTICE_STAR := "Agony full. Hold %s and point: he falls like a star"
## Once the first star of a run has burnt out: how to get another.
const NOTICE_STAR_AGAIN := "Agony fills again when you are hit, or with a crowd round you"
## A kit whose break takes no button (Meteor's landing, the Doomhunter's
## commander kill, spec v1.19 #1): the Break row names it and what sets it off.
const BREAK_ROW_PASSIVE := "Break  %s  %s"
## By skill id; a passive break without an entry shows its name alone.
const BREAK_TRIGGERS: Dictionary[StringName, String] = {
	&"impact": "land on a crowd",
	&"rend": "kill a commander",
}
## A break that caught kills (spec v1.19 #2), on the HUD's field panel.
const BREAK_CAUGHT := "Break  %d caught"
## By SkillDef.Role (NONE is never shown).
const ROLES: Array[String] = ["", "Set", "Move", "Break"]
const OVERCHARGING := "Overcharging"
## Toa'uma's Notice pack (spec §5.3), announced as his doing.
const NOTICE_HEARD := "Toa'uma was heard: %d hunters"
const SURGE_EMPTY := "—  [%s]"
const SURGE_KEYS: Array[String] = ["LMB / RT", "RMB / LT", "Q / Y"]
## The side effect Toa'uma just rolled, by Toauma.Effect (NONE is never shown), and what rolled it.
const EFFECTS: Array[String] = ["", "Overcharge", "Burn", "Misfire", "Lurch", "Echo", "Speaks"]
## The same where Taln stands, on the lane map (spec v1.30): what it did. Only the ones a player feels.
const EFFECTS_FELT: Dictionary[Toauma.Effect, String] = {
	Toauma.Effect.BURN: "Burn: it cost Health",
	Toauma.Effect.MISFIRE: "Misfire: off your line",
	Toauma.Effect.LURCH: "Lurch: slowed",
	Toauma.Effect.ECHO: "Echo: once more",
}
const EFFECT_NOTE := "%s  (%s)"
const EFFECT_FROM_DRAW := "Draw"
const EFFECT_FROM_SURGE := "Surge"
const EFFECT_FROM_TOAUMA := "Toa'uma"
const STRAIN := "Strain"
## Beside its empty pips on the lane map, until the first is filled (spec v1.41).
const STRAIN_HINT := "far throws add to it, then some go wrong"
## The same with the test of spec v1.46 on, in its two ways, and its notice.
const STRAIN_HINT_CLEARS := "far throws add to it, a fallen Fortress clears it"
const STRAIN_HINT_FADES := "far throws add to it, then it wears off"
const STRAIN_CLEARED := "Strain cleared"
const WAVE := "Wave %d / %d"
const STATION := "Station %d / %d"
const LULL := "Lull"
const RETURNS := "Returns %d"
# Braize slice: region name, tier and the difficulty clock; then the objective.
const REGION := "%s   Tier %d   Clock %d"
const BREAKER_SITE := "Thunderclast site  %d m  %s"
const SIEGE := "Siege  %d s"
const SEALS_OPEN := "Seals open: Tier %d ahead"
## The lane map (P2-33): the Well's Health and the next wave; one row per lane.
const LANE_WELL := "Well  %d / %d   Wave %d in %d s"
## What the next wave and the one after bring (spec v1.27): each enemy with the setup that answers it.
const LANE_NEXT := "Next: %s   Then: %s"
const WAVE_WALKERS := "%d walkers"
const WAVE_COMMANDER := "a commander"
## Each enemy kind with what to build against it (spec v1.41; it named the setup alone).
const FOE_COUNT := "%d %s (build a %s)"
const FOE_NAMES: Dictionary[StringName, Array] = {&"brute": ["brute", "brutes"], &"runner": ["runner", "runners"], &"slinger": ["slinger", "slingers"]}
const LANE_ROW := "%s %s   %s   %s"
const LANE_HERE := ">"
const LANE_AWAY := " "
const LANE_CROWD := "%d on it, nearest %d m from the Well"
const LANE_CLEAR := "clear"
const LANE_OURS := "%s   ours %d, %d m out"
const LANE_BREAKER := "Thunderclast needs %d s"
const LANE_BREAKER_AT := "Thunderclast needs %d s  %d m  %s"
const LANE_HOLDING := "holding, %d s to go"
## The outpost that must fall next (spec v1.25): which, its Health, what it needs, the way.
const LANE_OUTPOST := "Fortress %d of %d  %d%%  %s  %d m  %s"
const OUTPOST_NAME := "Fortress  %d%%"
const OUTPOST_SHUT := "needs your constructs"
## Over the first of them on the way up, until an outpost has fallen (spec v1.41).
const OUR_CONSTRUCTS := "Your constructs\nwalking to the Fortress"
## As a run begins: what there is to do (spec v1.41).
const LANE_GOAL := "Take the Thunderclast at the far end. Keep the Well standing."
const OUTPOST_OPEN := "land on it"
## Still resting from the last landing, when another would do nothing (spec v1.39).
const OUTPOST_RESTS := "land again in %d s"
## It has no construct in reach, so it strikes Taln (spec v1.26).
const OUTPOST_ON_TALN := "strikes you until constructs come"
## Damage from an outpost or a breaker as it lands, and after a Return what did it.
const STRUCK_BY := "%s struck you  -%d"
## Beside his Health bar over the field (spec v1.35).
## Who did it comes first: "-18 Fortress" read as the Fortress's loss (spec v1.41).
const BLOW := "%s hit you  -%d"
const STRUCK_DOWN := "What struck you:  %s"
const STRUCK_PART := "%s %d"
const FOES: Dictionary[StringName, String] = {&"outpost": "Fortress", &"breaker": "Thunderclast", &"swarm": "Swarm"}
## The same with the lane drawn as a strip (spec v1.28): the next wave over it, what to do under it.
const STRIP_WAVE := "Wave %d in %d s:  %s"
const STRIP_OUTPOST := "Fortress %d of %d:  %s  %d m  %s"
const STRIP_BREAKER := "Thunderclast:  stand in its ring, %d s  %d m  %s"
const STRIP_HOLDING := "Thunderclast:  holding, %d s to go"
## A breaker that gets up and walks (spec v1.45, a test).
const NOTICE_RISEN := "The Thunderclast gets up. It walks for the Well. Land on it"
const STRIP_RISEN := "Thunderclast:  %d%%, walking to the Well.  Land on it  %d m  %s"
const RISEN_NAME := "Thunderclast  %d%%"
const RISEN_HIT := "Thunderclast  %d%%  -%d"
const STRIP_FALLEN := "Thunderclast fallen"
const LANE_FALLEN := "Thunderclast fallen"
const LANDING_COUNT := "%d struck"
## Under a falling star, whose ground burns on (spec v1.42).
const STAR_COUNT := "%d struck\nThe fire burns them, not you"
## The first look down the lane (spec v1.47): what the camera passes and what to do about it.
const LOOK_BREAKER: Array[String] = ["The Thunderclast", "Bring it down and the lane is done."]
const LOOK_OUTPOSTS: Array[String] = ["The Fortresses", "They go first. Your constructs open them, you land on them."]
const LOOK_RINGS: Array[String] = ["The rings", "Land on one. A tower, a wall or a mending stone goes up."]
const LOOK_WELL: Array[String] = ["The Well", "If it falls, the lane closes."]
const LOOK_SKIP := "any key: begin"
## The lane map's setup spots (spec v1.24), in SetupSpot.Kind order.
const SETUP_NAMES: Array[String] = ["Tower", "Wall", "Mending stone"]
const SETUP_ANSWERS: Array[String] = ["tower", "wall", "mending stone"]
const SETUP_BARE := "%s\nland here  %d%%"
const SETUP_LAND := "%s\nland here"
## Over the lane's two ends in the whole-map view.
const MAP_WELL := "Well  %d"
const MAP_BREAKER := "Thunderclast"
## What stands, then what raises it and how far that is, on a line of its own
## (spec v1.48: "Tower 1  next 0%" told a new player nothing, and "Level 2: 40%
## built" that it builds itself).
const SETUP_LEVEL := "%s, level %d"
const SETUP_NEXT := "\nland here for level %d  %d%%"
const SETUP_HEALTH := "\nHealth %d%%"
## Direction to a point relative to the camera, clockwise from straight ahead.
const ARROWS: Array[String] = ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"]
# Awareness (P2-13), by Awareness.State; then the nearest commander, standing
# structures and the infected, shown when there are any.
const AWARENESS: Array[String] = ["Unseen", "Seen", "Searching"]
const COMMANDER := "Commander  %d m  %s"
## The camera holds a commander in frame (P2-17).
const LOCKED := "Locked  %d m  %s"
const STRUCTURES := "Standing %d"
const INFECTED := "Infected %d"
# Bargains (P2-16): the HUD lists what Taln took; the offer names each one's source.
const BARGAINS := "Bargains  %s"
const BOON_TITLE := "Take one"
const BOON_OPTION := "%d   %s   %s"
## With the bargain's role after its name (spec v1.14 #3).
const BOON_OPTION_ROLE := "%d   %s   %s   %s"
const BOON_LINE := "      %s"
## The culture's price on its own row (P2-18).
const BOON_BANE := "      Bane: %s"
## By BoonDef.Source.
const BOON_SOURCES: Array[String] = ["Toa'uma", "The culture"]
const READY := "ready"
const SECONDS := "%.1f s"
const COST := "%d"

const AGONY := "Agony"
const NOTICE_BANKED := "Agony banked"
const NOTICE_UNLOCKED := "Agony banked. Catalysis unlocked"

# Welcome the Agony and Catalyze
const WELCOME_TITLE := "Welcome the Agony"
const WELCOME_OPTION := "Welcome  [1 / A]"
const BANK_OPTION := "Bank  [2 / B]"
const CATALYZE_TITLE := "Catalyze"
const CATALYZE_BUDGET := "%d of %d ninths left"
const CATALYZE_ICON := "%s   %d"
const CATALYZE_HINT := "Hold to commit: mouse, or D-pad and A"
const RELEASE := "Release  [R / Y]"

# Between-run screen
const OUTCOME_HELD := "Held"
const OUTCOME_CLOSED := "Closed"
const SUMMARY_TIME := "Time  %d:%02d"
## The lane's lines on the end screen (spec v1.32): what ended it, and how far it got.
const LANE_END_BREAKER := "The Thunderclast fell and the Well stands"
const LANE_END_WELL := "The Well fell. The Thunderclast still stands"
const LANE_END_RETURNS := "No Returns left. The Thunderclast still stands"
const LANE_SUMMARY := "Wave %d   Fortresses fallen %d of %d   Setups raised %d   Well %d of %d"
const SUMMARY_KILLS := "Kills  %d"
const SUMMARY_RETURNS := "Returns  %d"
const SUMMARY_FILLS := "Agony fills  %d Welcomed, %d Banked"
const SUMMARY_AGONY := "Agony banked this cycle %d, in total %d; %d to spend"
const CAPS_TITLE := "Raise a cap"
const CAP_RAISE := "%s   cap %d → %d   (costs %d)"
const CAP_MAX := "%s   cap %d"
const BEGIN_NEXT := "Begin the next cycle"
const ASPECT_TITLE := "Aspect"
# Launch pick (Braize slice)
const START_TITLE := "Begin the cycle as"
const START_HINT := "Esc pauses. F1 reports a bug"
const ASPECT_OPTION := "%s"
const ASPECT_CHOSEN := "%s   (next cycle)"
const GATES_TITLE := "Open a way"
const GATE_OPEN := "%s   (costs %d)"
const GATE_OPENED := "%s   open"
## A fallen breaker revealed a gate (P2-23): its name and what opening it costs.
const GATE_REVEALED := "A way can open: %s  (%d Agony)"

# A felled breaker's drop (Braize slice)
const KIT_TITLE := "Take one"
const KIT_OPTION := "%d   %s   %s"
## With the skill's role after its kind (spec v1.14 #3).
const KIT_OPTION_ROLE := "%d   %s   %s · %s"
## Added to an option that would push a Surge off its button (spec v1.18, REPLACE).
const KIT_REPLACES := "   replaces %s"
## By SkillDef.Kind.
const KIT_KINDS: Array[String] = ["Weapon", "Surge", "Perk"]

# Invest menu
const INVEST_TITLE := "Invest"
const INVEST_COST := "Cost %d Investiture"
const INVEST_OPTION := "%d   %s   level %d → %d"
const INVEST_CONSOLIDATE := "%d   Consolidate   restore %d%% Health"
const INVEST_HINT := "1–3, click, or D-pad and A"
const INVEST_HEAL := "Each level restores %d%% Health"

# The pause and the bug report (spec v1.52)
const PAUSE_TITLE := "Paused"
## By row, in order.
const PAUSE_ROWS: Dictionary[StringName, String] = {
	&"go_on": "Go on",
	&"practice": "Someone else",
	&"back_to": "Back to %s",
	&"report": "Report a bug",
	&"settings": "Settings",
	&"controller": "Controller",
	&"talk": "They talk",
	&"said": "What they've said",
	&"start_over": "Start over",
	&"to_start": "Start screen",
	&"quit": "Quit",
}
## Start over and Quit, once pressed.
const PAUSE_AGAIN := "%s: press again. It ends this run"
const PAUSE_HINT := "Esc, P or Start goes on. F1 reports a bug from any menu"
const PAD_TITLE := "Controller"
const PAD_HINT := "Left and right change a row. What you set stays"
const PAD_GYRO := "Gyro"
## By PadSettings.Gyro.
const PAD_GYRO_WHEN: Array[String] = ["off", "while you aim", "always"]
const PAD_NO_GYRO := "it has none"
const PAD_GYRO_SPEED := "Gyro speed"
const PAD_STICK_SPEED := "Stick speed"
const PAD_UP := "Stick up"
const PAD_SHAKES := "Controller shakes"
const PAD_LIGHT := "Controller's light"
const PAD_LIGHT_IS := "as your kit"
const LOOK_UP := "you look up"
const LOOK_DOWN := "you look down"
const ON := "on"
const OFF := "off"
# The Settings page (spec v1.87)
const SETTINGS_TITLE := "Settings"
const SETTINGS_BACK := "Back"
const PICTURE_TITLE := "Picture"
const SETTINGS_FULL := "Full screen"
const SETTINGS_PIXELS := "Pixels"
## The first one: the game makes them bigger if the computer is slow.
const SETTINGS_PIXEL_SIZES: Array[String] = ["by itself", "small", "bigger", "big"]
const SETTINGS_BY_ITSELF := "by itself, %s now"
const SETTINGS_SIZE := "Text and icons"
## By PlaySettings.SIZES.
const SETTINGS_SIZES: Array[String] = ["small", "normal", "big", "bigger"]
const SETTINGS_AS_FITS := "as big as fits"
const SETTINGS_FINE := "Glow, haze, dust"
const SETTINGS_ALL := "on"
const SETTINGS_FAST := "off, it runs faster"
const SETTINGS_VIEW := "How much you see"
const SETTINGS_SHAKE := "The view shakes"
const SETTINGS_FLASHES := "They flash white when hit"
## By PlaySettings.SHAKES and FLASHES.
const SETTINGS_SHAKES: Array[String] = ["no", "a little", "yes"]
const SETTINGS_MOUSE := "Mouse speed"
const SETTINGS_UP := "Mouse forward"
const SETTINGS_STAYS := "Under and sight"
const STAYS: Array[String] = ["hold the button", "press once"]
const SETTINGS_HARD := "How hard"
const HARD: Array[String] = ["easier", "as it was", "harder"]
const SETTINGS_ANSWERS := "After a good run"
const ANSWERS: Array[String] = ["as many as before", "more of them come"]
# The Sound page (spec v2.01)
const SOUND_TITLE := "Sound"
const SOUND_ALL := "All of it"
const SOUND_MUSIC := "Music"
const SOUND_VOICES := "Their voices"
const SOUND_ONLY_READ := "off, only to read"
const KEYS_TITLE := "Keys"
const KEYS_HINT := "Pick one and press its new key. A key that is taken changes places. Esc leaves it as it was"
const KEYS_WAITS := "press a key"
const KEYS_NOT_THAT := "not that one"
const KEYS_AS_MADE := "All as they were"
## By KeySettings.ACTIONS.
const KEYS: Dictionary[StringName, String] = {
	&"move_forward": "Forward", &"move_back": "Back", &"move_left": "Left", &"move_right": "Right",
	&"kit_space": "Leap, drop, come up", &"kit_under": "Under the map", &"kit_over": "Over the map",
	&"kit_next": "Next kit", &"kit_prev": "Kit before", &"kit_left": "The kit's hit", &"kit_right": "The kit's special",
	&"kit_q": "First ability", &"kit_e": "Second ability", &"kit_r": "Third ability", &"kit_f": "Fourth ability",
}
const REPORT_TITLE := "Report a bug"
const REPORT_WHERE := "This goes to the game's maker. It isn't published."
const REPORT_PLACEHOLDER := "What happened, and what you expected"
const REPORT_FACTS := "Sent with it"
const REPORT_SEND := "Send   [Ctrl+Enter]"
const REPORT_BACK := "Back   [Esc]"
const REPORT_SENDING := "Sending"
const REPORT_SENT := "Sent"
const REPORT_NOT_SENT := "Not sent. The text is kept. Send again"
const REPORT_TOO_MANY := "Too many reports this hour. The text is kept. Send it later"
const REPORT_TOO_LONG := "%d letters too long"


## What goes with a report, as the form shows it: a short fact stays on one line.
static func report_facts(facts: Dictionary[String, Variant]) -> String:
	var parts: Array[String] = []
	for key in facts:
		var fact: String = "%s: %s" % [key, facts[key]]
		parts.append(fact.replace(" ", "\u00a0") if fact.length() <= 24 else fact)
	return "   ".join(parts)


## What the outpost in front needs, or what it is doing to Taln.
static func outpost_need(open: bool, on_taln: bool, rest: float) -> String:
	if on_taln:
		return OUTPOST_ON_TALN
	if open and rest > 0.0:
		return OUTPOST_RESTS % ceili(rest)
	return OUTPOST_OPEN if open else OUTPOST_SHUT


## What struck Taln since he last stood up, most first, by LaneMap's source names.
static func struck_down(by: Dictionary[StringName, float]) -> String:
	var sources: Array[StringName] = by.keys()
	sources.sort_custom(func(a: StringName, b: StringName) -> bool: return by[a] > by[b])
	var parts: Array[String] = []
	for source in sources:
		parts.append(STRUCK_PART % [FOES[source], roundi(by[source])])
	return STRUCK_DOWN % ", ".join(parts)


## The wave of this index (from 0) in words.
static func wave_text(tuning: LaneTuning, index: int) -> String:
	var parts: Array[String] = [WAVE_WALKERS % tuning.walkers_in(index)]
	var foes: Dictionary = tuning.foes_in(index)
	for id: StringName in foes:
		parts.append(FOE_COUNT % [foes[id], FOE_NAMES[id][0 if foes[id] == 1 else 1], SETUP_ANSWERS[tuning.foe(id).answer]])
	if tuning.commander_in(index):
		parts.append(WAVE_COMMANDER)
	return ", ".join(parts)
