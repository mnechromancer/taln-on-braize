extends SceneTree
## P2-31 (role tags: Set, Move and Break on every Surge, kit break and
## bargain; the offers and the HUD name them) checks, run headless against the
## Braize slice at a fixed 60 fps. Prints PASS/FAIL per check and exits with
## the number of failures. Meta state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_31_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const CYCLE_TUNING := "res://data/tuning/cycle_tuning.tres"
const REGION_TUNING := "res://data/tuning/region_tuning.tres"
const BOON_TUNING := "res://data/tuning/boon_tuning.tres"
const CHECKS_META := "user://checks_meta.json"
const SET := SkillDef.Role.SET
const MOVE := SkillDef.Role.MOVE
const BREAK := SkillDef.Role.BREAK
const NONE := SkillDef.Role.NONE
## Spec v1.14 #1: the role each skill is tagged with. A change here is a
## design change: update the spec row with it.
const SKILL_ROLES := {
	&"bulwark": SET, &"sentinel": SET, &"palisade": SET, &"mend_stone": SET, &"warden": SET,
	&"settle": SET, &"pitfall": SET, &"cairn": SET, &"carrion_call": SET, &"spore_cloud": SET, &"spore_burst": SET,
	&"heave": MOVE, &"lunge": MOVE, &"skyfall": MOVE, &"spring_stone": MOVE, &"fade": MOVE,
	&"collapse": BREAK, &"bloom": BREAK, &"upheave": BREAK, &"scatter": BREAK,
	&"impact": BREAK, &"rend": BREAK, &"aftershock": BREAK,
	&"breaking_stroke": BREAK, &"harrow": BREAK, &"shardfall": BREAK, &"tremor": BREAK,
	&"culture": SET, &"miasma": SET, &"rampart_pulse": SET, &"stone_skin": SET,
	&"second_wind": MOVE,
}
## Spec v1.14 #2.
const BOON_ROLES := {
	&"carrier": SET, &"rot_in_the_stone": SET, &"spore_step": SET, &"patient_culture": SET,
	&"standing_stone": SET, &"deep_foundations": SET, &"hardened_walls": SET, &"rooted_landing": SET,
	&"spore_charge": SET,
	&"long_arc": MOVE, &"cold_trail": MOVE, &"shades_patience": MOVE, &"silent_culture": MOVE,
	&"overcharged_stone": BREAK, &"loud_landing": BREAK, &"deeper_charge": BREAK, &"hunters_mark": BREAK,
	&"heavier_still": BREAK, &"blood_scent": BREAK, &"fever_pitch": BREAK,
}

var station: BraizeSlice
var taln: Taln
var hud: Hud
var meta: Meta
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await _frames(2)
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	_check_surges_tagged()
	_check_boons_tagged()
	_check_kits_break()
	_check_pinned_roles()
	print("")
	await _check_hud_rows()
	await _check_role_bindings()
	await _check_kit_offer_text()
	await _check_boon_offer_text()
	await _check_pool_rules()
	print("")
	await _check_deeper_charge()
	print("")
	print("MANUAL  Whether the role words read at a glance on the HUD and in the offers needs your playtest.")
	print("")
	meta.wipe()
	paused = false
	print("%d check(s) failed." % failures if failures > 0 else "All automated checks passed.")
	quit(failures)


# --- data ------------------------------------------------------------------

## Every Surge the player can hold: the breaker pool's and each Aspect's kit.
func _all_skills() -> Array[SkillDef]:
	var out: Array[SkillDef] = []
	for skill: SkillDef in (load(REGION_TUNING) as RegionTuning).breaker_offer_pool:
		if not out.has(skill):
			out.append(skill)
	for aspect: AspectDef in (load(CYCLE_TUNING) as CycleTuning).aspects:
		for skill: SkillDef in aspect.starting_skills:
			if not out.has(skill):
				out.append(skill)
	return out


func _check_surges_tagged() -> void:
	var untagged: Array = _all_skills().filter(func(s: SkillDef) -> bool:
		return s.role == NONE).map(func(s: SkillDef) -> StringName: return s.id)
	_check("Every skill in the breaker pool and the Aspects' kits carries a role, passives too (v1.14 #7)",
			untagged.is_empty(), "untagged %s" % [untagged])


func _check_boons_tagged() -> void:
	var untagged: Array = (load(BOON_TUNING) as BoonTuning).pool.filter(func(b: BoonDef) -> bool:
		return b.role == NONE).map(func(b: BoonDef) -> StringName: return b.id)
	_check("Every bargain in the pool carries a role", untagged.is_empty(), "untagged %s" % [untagged])


func _check_kits_break() -> void:
	var missing: Array[StringName] = []
	for aspect: AspectDef in (load(CYCLE_TUNING) as CycleTuning).aspects:
		if aspect.shared_loop and not aspect.starting_skills.any(func(s: SkillDef) -> bool: return s.role == BREAK):
			missing.append(aspect.id)
	_check("Every Aspect on the shared loop starts with a Break", missing.is_empty(), "without %s" % [missing])


func _check_pinned_roles() -> void:
	var wrong: Array[String] = []
	for skill: SkillDef in _all_skills():
		if not SKILL_ROLES.has(skill.id) or SKILL_ROLES[skill.id] != skill.role:
			wrong.append("%s=%s" % [skill.id, skill.role])
	for boon: BoonDef in (load(BOON_TUNING) as BoonTuning).pool:
		if not BOON_ROLES.has(boon.id) or BOON_ROLES[boon.id] != boon.role:
			wrong.append("%s=%s" % [boon.id, boon.role])
	_check("Each skill's and bargain's role matches the spec's table (v1.14 #1–#2)", wrong.is_empty(), "differ %s" % [wrong])


# --- what the player sees -------------------------------------------------

func _check_hud_rows() -> void:
	await _fresh(&"meteor")
	var meteor: String = _rows()[1]
	await _fresh(&"plaguebringer")
	var plague: Array[String] = _rows()
	_check("On the shared loop a Surge's HUD row leads with its role: Meteor's Heave is Move, Plaguebringer's Bloom Break",
			meteor == "Move  Heave  [RMB / LT]  hold: overcharge" and plague.has("Break  Bloom  [Q / Y]  hold: overcharge"),
			"'%s' / %s" % [meteor, plague])
	await _fresh(&"unaspected")
	var off: String = _rows()[0]
	_check("Off the shared loop the row keeps its cost and shows no role", off == "Settle  25  [LMB / RT]", "'%s'" % off)


## Spec v1.14 #6: on the shared loop Set binds first, Move second, Break
## third; a role whose button is taken goes to the first free one.
func _check_role_bindings() -> void:
	await _fresh(&"meteor")
	var loadout: Loadout = taln.loadout
	var start: Array = _bound(loadout)
	loadout.add_skill(load("res://data/skills/upheave.tres"))
	var meteor: Array = _bound(loadout)
	await _fresh(&"earthshaper")
	var earth: Array = _bound(taln.loadout)
	await _fresh(&"doomhunter_shade")
	var hunter: Array = _bound(taln.loadout)
	taln.loadout.add_skill(load("res://data/skills/palisade.tres"))
	var hunter_set: Array = _bound(taln.loadout)
	taln.loadout.add_skill(load("res://data/skills/skyfall.tres"))
	var hunter_full: Array = _bound(taln.loadout)
	await _fresh(&"unaspected")
	taln.loadout.add_skill(load("res://data/skills/skyfall.tres"))
	var off: Array = _bound(taln.loadout)
	_check("Role buttons: Meteor's Cairn on Set and Heave on Move, a Break taken later on its own; Earthshaper's Bulwark, Spring Stone and Collapse on Set, Move and Break; the Doomhunter's Pitfall on Set and Lunge on Move, a second Set on the free button, and a Move taken with every button full replacing Lunge (spec v1.18); off the loop the first free",
			start == [&"cairn", &"heave", &""] and meteor == [&"cairn", &"heave", &"upheave"]
			and earth == [&"bulwark", &"spring_stone", &"collapse"] and hunter == [&"pitfall", &"lunge", &""]
			and hunter_set == [&"pitfall", &"lunge", &"palisade"] and hunter_full == [&"pitfall", &"skyfall", &"palisade"]
			and off == [&"settle", &"skyfall", &""],
			"meteor %s → %s, earthshaper %s, doomhunter %s → %s → %s, unaspected %s" % [start, meteor, earth, hunter, hunter_set, hunter_full, off])


func _bound(loadout: Loadout) -> Array:
	return loadout.surge_bindings.map(func(s: SkillDef) -> StringName: return s.id if s else &"")


func _check_kit_offer_text() -> void:
	await _fresh(&"unaspected")
	var menu: KitOfferMenu = station.get_node("KitOfferMenu")
	var offer: Array[SkillDef] = []
	for id: String in ["palisade", "skyfall", "shardfall"]:
		offer.append(load("res://data/skills/%s.tres" % id) as SkillDef)
	menu._open(offer)
	await _frames(1)
	var texts: Array[String] = menu.option_texts()
	paused = false
	_check("A breaker's offer names each skill's role after its kind, a passive Weapon's too",
			texts == ["1   Palisade   Surge · Set", "2   Skyfall   Surge · Move", "3   Shardfall   Weapon · Break"], "%s" % [texts])


## Spec v1.18: what a breaker's Surge does when every button is taken, one
## check per LoopTuning.pool_surge_rule. The Earthshaper starts with all
## three buttons taken; Meteor's Break button is free.
func _check_pool_rules() -> void:
	var loop: LoopTuning = Toauma.LOOP
	var shipped: LoopTuning.PoolRule = loop.pool_surge_rule
	_check("The rule in loop_tuning.tres is REPLACE (ruled 2026-12-14, spec v1.18)",
			shipped == LoopTuning.PoolRule.REPLACE, "%d" % shipped)
	var sentinel: SkillDef = load("res://data/skills/sentinel.tres")
	var palisade: SkillDef = load("res://data/skills/palisade.tres")

	loop.pool_surge_rule = LoopTuning.PoolRule.FIRST_FREE
	await _fresh(&"earthshaper")
	var before: Array = _bound(taln.loadout)
	var nowhere: bool = taln.loadout.button_for(sentinel) == -1 and taln.loadout.displaced_by(sentinel) == null
	taln.loadout.add_skill(sentinel)
	var dead: Array = taln.loadout.benched().map(func(d: SkillDef) -> StringName: return d.id)
	_check("FIRST_FREE: with every button taken a Surge from a breaker binds nowhere and sits benched",
			nowhere and _bound(taln.loadout) == before and dead == [&"sentinel"], "bound %s, benched %s" % [_bound(taln.loadout), dead])

	loop.pool_surge_rule = LoopTuning.PoolRule.REPLACE
	await _fresh(&"earthshaper")
	var pushed: SkillDef = taln.loadout.displaced_by(sentinel)
	var menu: KitOfferMenu = station.get_node("KitOfferMenu")
	var offer: Array[SkillDef] = [sentinel, load("res://data/skills/shardfall.tres") as SkillDef]
	menu._open(offer)
	await _frames(1)
	var texts: Array[String] = menu.option_texts()
	paused = false
	menu.is_open = false
	menu._panel.visible = false
	taln.loadout.add_skill(sentinel)
	var bench: Array = taln.loadout.benched().map(func(d: SkillDef) -> StringName: return d.id)
	_check("REPLACE: Sentinel takes the Set button, Bulwark is benched but still owned, and the offer said so",
			pushed != null and pushed.id == &"bulwark" and _bound(taln.loadout) == [&"sentinel", &"spring_stone", &"collapse"]
			and bench == [&"bulwark"] and taln.loadout.has_skill(&"bulwark")
			and texts == ["1   Sentinel   Surge · Set   replaces Bulwark", "2   Shardfall   Weapon · Break"],
			"bound %s, benched %s, offer %s" % [_bound(taln.loadout), bench, texts])
	await _fresh(&"meteor")
	var none_pushed: bool = taln.loadout.displaced_by(palisade) == null
	taln.loadout.add_skill(palisade)
	_check("REPLACE: while a button is free nothing is replaced (Meteor's Palisade goes to the free one)",
			none_pushed and _bound(taln.loadout) == [&"cairn", &"heave", &"palisade"] and taln.loadout.benched().is_empty(),
			"bound %s" % [_bound(taln.loadout)])

	loop.pool_surge_rule = LoopTuning.PoolRule.NO_OFFER
	await _fresh(&"earthshaper")
	var surges_full: int = _offered_surges(200)
	await _fresh(&"meteor")
	var surges_free: int = _offered_surges(200)
	taln.loadout.add_skill(palisade)
	var surges_after: int = _offered_surges(200)
	station.kit_rng.seed = 5
	var size: int = station.draw_offer().size()
	_check("NO_OFFER: the Earthshaper is offered no Surge; Meteor is until its last button fills; the offer still has three",
			surges_full == 0 and surges_free > 0 and surges_after == 0 and size == 3,
			"Surges in 200 offers: Earthshaper %d, Meteor %d then %d; offer of %d" % [surges_full, surges_free, surges_after, size])

	loop.pool_surge_rule = shipped


func _offered_surges(draws: int) -> int:
	var count: int = 0
	for s in draws:
		station.kit_rng.seed = s + 1
		for skill: SkillDef in station.draw_offer():
			if skill.kind == SkillDef.Kind.SURGE:
				count += 1
	return count


func _check_boon_offer_text() -> void:
	await _fresh(&"unaspected")
	var menu: BoonOfferMenu = station.get_node("BoonOfferMenu")
	menu._open([load("res://data/boons/long_arc.tres"), load("res://data/boons/carrier.tres")])
	await _frames(1)
	var texts: Array[String] = menu.option_texts()
	paused = false
	_check("A bargain's offer names its role after its name",
			texts.size() == 2 and texts[0].begins_with("1   Toa'uma   Long Arc   Move\n")
			and texts[1].begins_with("2   The culture   Carrier   Set\n"), "%s" % [texts])


# --- the Draw's bargains, moved onto the overcharge ------------------------

func _check_deeper_charge() -> void:
	await _fresh(&"meteor")
	var heave: Heave = taln.loadout.get_behavior(&"heave")
	var before: float = heave.max_reach() / heave.reach()
	(station.get_node("Boons") as Boons).take(load("res://data/boons/deeper_charge.tres"))
	var after: float = heave.max_reach() / heave.reach()
	var pool: Array = (load(BOON_TUNING) as BoonTuning).pool.map(func(b: BoonDef) -> StringName: return b.id)
	_check("Deeper Charge lets Heave's overcharged throw reach ×2.6 its reach (×2 × 1.3); neither Draw bargain is left in the pool",
			is_equal_approx(before, 2.0) and is_equal_approx(after, 2.6) and not pool.has(&"deeper_draw")
			and not pool.has(&"spore_draw") and pool.size() == 20, "×%.2f → ×%.2f, pool %d" % [before, after, pool.size()])


# --- helpers ---------------------------------------------------------------

func _rows() -> Array[String]:
	var rows: Array[String] = []
	for label: Label in hud._surge_names:
		rows.append(label.text)
	return rows


func _check(label: String, ok: bool, detail: String) -> void:
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _fresh(aspect: StringName) -> void:
	paused = false
	meta.set_aspect(aspect)
	if is_instance_valid(station):
		station.queue_free()
		await _frames(1)
	station = (load(SLICE) as PackedScene).instantiate()
	root.add_child(station)
	taln = station.get_node("Taln")
	hud = station.get_node("Hud")
	(station.get_node("Awareness") as Awareness).enabled = false
	(station.get_node("SpawnDirector") as SpawnDirector).paused = true
	await (station.get_node("StationGround") as StationGround).ground_changed
	await _frames(2)
