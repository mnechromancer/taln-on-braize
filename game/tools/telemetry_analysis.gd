class_name TelemetryAnalysis
extends RefCounted
## Reads and analyzes cycle telemetry (JSON Lines from TelemetryRecorder) for
## tools/telemetry_report.gd and the P2-08 checks. Pure data in, data out.
##
## Time spent frozen by a Return (from its "return" to its "reform") and the
## lulls between stations are taken out of wave time, so kill rates are per
## minute of running waves. The C(n) prediction reads the level-cost numbers
## logged in the file's cycle_begin line.

## Spec §2.4: net Investiture for leveling per station (a full station: waves,
## minibosses, rooms and the breaker; the stand-in has only the waves).
const SPEC_NET := [940.0, 2650.0, 5000.0]
const SPEC_LEVELS_PER_STATION := 9.0
## Spec §2.4 (v1.10 #15): the pace target per 10 minutes of play. Invest
## presses (level-ups and Consolidates): ~27 per standard cycle of ~30 minutes
## (§1: ~26 to ~34). Slice regions run far shorter than stations, so pace is
## judged per minute, not per region.
const SPEC_PRESSES_PER_10MIN := 9.0
const SPEC_FILLS_PER_STATION := 3.0
## Spec §3.2: one fill per ~3 min of play for a median player.
const SPEC_SECONDS_PER_FILL := 180.0
const SPEC_KILLS_PER_MIN := [100.0, 180.0, 250.0]
const SPEC_FILLS_PER_CYCLE := 9.0
const SPEC_LEVELS_PER_CYCLE := 27.0
## Used only when a file's cycle_begin line predates them.
const FALLBACK := {"wave_length": 45.0, "waves": 9, "stations": 3, "lull_seconds": 15.0,
		"level_cost_base": 54.0, "level_cost_growth": 1.1}


## One file: {"path", "events", "header" (cycle_begin + fallbacks),
## "summary" ({} if unfinished), "finished"}.
static func read(path: String) -> Dictionary:
	var events: Array[Dictionary] = []
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		var e: Variant = JSON.parse_string(line)
		if e is Dictionary:
			events.append(e)
	var header: Dictionary = FALLBACK.duplicate()
	var summary: Dictionary = {}
	for e in events:
		if e.ev == "cycle_begin":
			header.merge(e, true)
		elif e.ev == "summary":
			summary = e
	return {"path": path, "events": events, "header": header, "summary": summary, "finished": not summary.is_empty()}


## Everything the report shows for one cycle. P2-20 adds the cycle's
## Aspect, each tier's times (entered to siege, siege to fall, fall to the
## next region), the gaps between level-ups, and how often offers and takes
## leaned toward the Aspect. P2-21 splits level-ups from Consolidates (both
## are Invest presses, the pace measure), and adds Investiture spent by
## reason, mote value lost, and each Return's region.
static func analyze(cycle: Dictionary) -> Dictionary:
	var header: Dictionary = cycle.header
	var stations: int = int(header.stations)
	var result: Dictionary = {"aspect": String(header.get("aspect", "")), "tier_times": [], "level_gaps": {},
			"kit_offered": 0, "kit_offered_on": 0, "kit_taken_on": 0, "kit_taken_off": 0,
			"boons_offered": 0, "boons_offered_on": 0, "boons_taken_on": 0, "boons_taken_off": 0,
			"real_levels": 0, "consolidates": 0, "spent": {}, "lost": 0.0, "returns": [], "waves": [], "stations": [], "levels": [], "strain": [], "play_seconds": 0.0,
			"fills": 0, "lull_kills": 0, "regions": [], "kit": [], "landings": 0, "impacts": 0, "impact_hits": 0,
			"commanders_spawned": 0, "commanders_killed": 0, "first_commander_kill": -1.0, "seen": [],
			"unseen_seconds": 0.0, "structures": [], "fractures": 0, "infected_peak": 0, "boons": [], "boon_offers": 0}
	for s in stations:
		result.stations.append({"reached": false, "start": 0.0, "wave_seconds": 0.0, "kills": 0, "income": {},
				"gross": 0.0, "fills": {}, "fill_count": 0, "returns": 0, "levels": 0, "consolidates": 0, "lost": 0.0})
	# Mutable walk state (a Dictionary, so the helper sees every change).
	var w: Dictionary = {"station": 0, "wave": 0, "seg_start": 0.0, "seg_frozen": 0.0, "frozen_since": INF,
			"in_lull": false, "kills": 0}
	var last_t: float = 0.0
	result.stations[0].reached = true
	for e: Dictionary in cycle.events:
		var t: float = float(e.get("t", last_t))
		last_t = t
		match e.ev:
			"kill":
				if e.rewarded:
					if w.in_lull:
						result.lull_kills += 1
					else:
						w.kills += 1
			"wave", "station", "lull", "summary", "abandoned":
				_close_segment(w, result, t)
				w.kills = 0
				w.seg_start = t
				w.seg_frozen = 0.0
				if w.frozen_since != INF:
					w.frozen_since = t
				match e.ev:
					"wave":
						w.station = int(e.get("station", w.station))
						w.wave = int(e.wave)
						w.in_lull = false
					"station":
						w.station = int(e.index)
						w.wave = 0
						w.in_lull = false
						result.stations[w.station].reached = true
						result.stations[w.station].start = t
					"lull":
						w.in_lull = true
			"return":
				result.stations[int(e.get("station", w.station))].returns += 1
				result.returns.append({"t": t, "station": int(e.get("station", w.station)),
						"region": String(e.get("region", "")), "into": float(e.get("into", -1.0))})
				w.frozen_since = t
			"reform":
				if w.frozen_since != INF:
					w.seg_frozen += t - w.frozen_since
					w.frozen_since = INF
			"income":
				var st: Dictionary = result.stations[int(e.get("station", w.station))]
				for source: String in e.by:
					st.income[source] = st.income.get(source, 0.0) + float(e.by[source])
					if source != "debug":
						st.gross += float(e.by[source])
				st.lost += float(e.get("lost", 0.0))
				result.lost += float(e.get("lost", 0.0))
			"spend":
				result.spent[String(e.reason)] = result.spent.get(String(e.reason), 0.0) + float(e.amount)
			"fill":
				var st: Dictionary = result.stations[int(e.get("station", w.station))]
				st.fills[e.choice] = st.fills.get(e.choice, 0) + 1
				st.fill_count += 1
				result.fills += 1
			"level":
				result.stations[int(e.get("station", w.station))].levels += 1
				if String(e.choice) == "consolidate":
					result.consolidates += 1
					result.stations[int(e.get("station", w.station))].consolidates += 1
				else:
					result.real_levels += 1
				result.levels.append({"t": t, "n": int(e.n), "choice": String(e.choice), "cost": float(e.cost),
						"station": int(e.get("station", w.station))})
			"region":
				# Braize slice (P2-10): when each region was entered, its siege began and its breaker fell.
				result.regions.append({"id": String(e.region), "tier": int(e.tier), "entered": t, "siege": -1.0,
						"fell": -1.0})
			"siege", "breaker_fell":
				if not result.regions.is_empty() and result.regions[-1].id == String(e.region):
					result.regions[-1]["siege" if e.ev == "siege" else "fell"] = t
			"landing":
				result.landings += 1
			"impact":
				result.impacts += 1
				result.impact_hits += int(e.hits)
			"kit_offer":
				for on: Variant in e.get("affinity", []):
					result.kit_offered += 1
					result.kit_offered_on += 1 if on else 0
			"kit_take":
				result.kit.append({"t": t, "skill": String(e.skill)})
				if e.has("affinity"):
					result["kit_taken_on" if e.affinity else "kit_taken_off"] += 1
			"boon_offer":
				result.boon_offers += 1
				for on: Variant in e.get("affinity", []):
					result.boons_offered += 1
					result.boons_offered_on += 1 if on else 0
			"boon_take":
				result.boons.append({"t": t, "boon": String(e.boon), "source": String(e.source)})
				if e.has("affinity"):
					result["boons_taken_on" if e.affinity else "boons_taken_off"] += 1
			"commander":
				result.commanders_spawned += 1
			"commander_kill":
				result.commanders_killed += 1
				if result.first_commander_kill < 0.0:
					result.first_commander_kill = t
			"seen":
				# Awareness (P2-13): time unseen is every stretch not in the seen state.
				if not result.seen.is_empty() and result.seen[-1].state != "seen":
					result.unseen_seconds += t - result.seen[-1].t
				result.seen.append({"t": t, "state": String(e.state)})
			"structure":
				result.structures.append({"t": t, "kind": String(e.kind)})
			"fracture":
				if String(e.state) == "active":
					result.fractures += 1
			"snapshot":
				result.infected_peak = maxi(result.infected_peak, int(e.get("infected", 0)))
			"strain":
				var value: float = float(e.value)
				if result.strain.is_empty() or result.strain[-1].value != value:
					result.strain.append({"t": t, "value": value})
	if not cycle.finished:
		_close_segment(w, result, last_t)
	if not result.seen.is_empty() and result.seen[-1].state != "seen":
		result.unseen_seconds += last_t - result.seen[-1].t
	result.play_seconds = float(cycle.summary.get("time", last_t))
	# Seconds in each reached station (region): its start to the next one's, or the cycle's end.
	for s in stations:
		var st: Dictionary = result.stations[s]
		var end: float = result.play_seconds
		if s + 1 < stations and result.stations[s + 1].reached:
			end = result.stations[s + 1].start
		st.seconds = maxf(end - st.start, 0.0) if st.reached else 0.0
	var starts: Array[float] = []
	for st: Dictionary in result.stations:
		if st.reached:
			starts.append(st.start)
	result.predicted = predicted_times(header, starts)
	result.tier_times = tier_times(result.regions)
	result.level_gaps = level_gaps(result.levels)
	return result


## Per region in the order entered: its tier, seconds from entering to its
## siege, from siege to the breaker's fall, and from the fall to entering
## the next region (-1 where it didn't happen).
static func tier_times(regions: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in regions.size():
		var r: Dictionary = regions[i]
		var next: float = regions[i + 1].entered if i + 1 < regions.size() else -1.0
		out.append({"tier": int(r.tier), "to_siege": r.siege - r.entered if r.siege >= 0.0 else -1.0,
				"siege": r.fell - r.siege if r.fell >= 0.0 and r.siege >= 0.0 else -1.0,
				"to_next": next - r.fell if next >= 0.0 and r.fell >= 0.0 else -1.0})
	return out


## Seconds between successive level-ups (the first from the cycle's start):
## count, mean and median.
static func level_gaps(levels: Array) -> Dictionary:
	var gaps: Array[float] = []
	var last: float = 0.0
	for level: Dictionary in levels:
		gaps.append(float(level.t) - last)
		last = float(level.t)
	if gaps.is_empty():
		return {"count": 0, "mean": 0.0, "median": 0.0}
	var total: float = 0.0
	for g in gaps:
		total += g
	var sorted: Array[float] = gaps.duplicate()
	sorted.sort()
	var mid: int = sorted.size() / 2
	var median: float = sorted[mid] if sorted.size() % 2 == 1 else (sorted[mid - 1] + sorted[mid]) * 0.5
	return {"count": gaps.size(), "mean": total / gaps.size(), "median": median}


## Means by Aspect across cycles (P2-20): play time, levels and their rate,
## kit and bargain takes on and off the Aspect, each tier's times, outcomes.
static func aggregate_by_aspect(cycles: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {}
	for c in cycles:
		var a: Dictionary = analyze(c)
		var key: String = a.aspect if a.aspect != "" else "unknown"
		if not out.has(key):
			out[key] = {"cycles": 0, "play_seconds": 0.0, "levels": 0, "kit_on": 0, "kit_off": 0, "boons_on": 0,
					"boons_off": 0, "outcomes": {}, "tiers": {}, "real_levels": 0, "consolidates": 0, "spent": {},
					"lost": 0.0, "returns": 0, "presses": {}, "tier_seconds": {},
					"breaks": {"opened": 0, "paid": 0, "kills": 0, "bonus": 0.0, "bonus_lost": 0.0}, "income": {}}
		var g: Dictionary = out[key]
		g.cycles += 1
		g.play_seconds += a.play_seconds
		g.levels += a.levels.size()
		g.real_levels += a.real_levels
		g.consolidates += a.consolidates
		g.lost += a.lost
		g.returns += a.returns.size()
		# Breaks (P2-32): the summary's totals, and how many caught something.
		var b: Dictionary = c.summary.get("breaks", {})
		for k: String in ["opened", "kills", "bonus", "bonus_lost"]:
			g.breaks[k] += b.get(k, 0)
		for e: Dictionary in c.events:
			if e.ev == "break":
				g.breaks.paid += 1
		var income: Dictionary = c.summary.get("income", {})
		for source: String in income:
			g.income[source] = g.income.get(source, 0.0) + float(income[source])
		for reason: String in a.spent:
			g.spent[reason] = g.spent.get(reason, 0.0) + a.spent[reason]
		# Invest presses per region (station = tier - 1 on the slice), over the cycles that reached it.
		for s in a.stations.size():
			if a.stations[s].reached:
				var xs: Array = g.presses.get(s + 1, [])
				xs.append(a.stations[s].levels)
				g.presses[s + 1] = xs
				g.tier_seconds[s + 1] = g.tier_seconds.get(s + 1, 0.0) + float(a.stations[s].seconds)
		g.kit_on += a.kit_taken_on
		g.kit_off += a.kit_taken_off
		g.boons_on += a.boons_taken_on
		g.boons_off += a.boons_taken_off
		var outcome: String = String(c.summary.get("outcome", "UNFINISHED"))
		g.outcomes[outcome] = g.outcomes.get(outcome, 0) + 1
		for tt: Dictionary in a.tier_times:
			var tier: Dictionary = g.tiers.get(tt.tier, {"to_siege": [], "siege": [], "to_next": []})
			for k: String in ["to_siege", "siege", "to_next"]:
				if tt[k] >= 0.0:
					tier[k].append(tt[k])
			g.tiers[tt.tier] = tier
	for key: String in out:
		var g: Dictionary = out[key]
		g.mean_play_seconds = g.play_seconds / g.cycles
		g.mean_levels = float(g.levels) / g.cycles
		g.levels_per_10min = g.levels / (g.play_seconds / 600.0) if g.play_seconds > 0.0 else 0.0
		g.mean_real_levels = float(g.real_levels) / g.cycles
		g.mean_consolidates = float(g.consolidates) / g.cycles
		g.mean_lost = g.lost / g.cycles
		g.mean_returns = float(g.returns) / g.cycles
		g.mean_spent = {}
		for reason: String in g.spent:
			g.mean_spent[reason] = g.spent[reason] / g.cycles
		g.mean_presses = {}
		var presses: int = 0
		var regions: int = 0
		for tier: int in g.presses:
			var xs: Array = g.presses[tier]
			g.mean_presses[tier] = float(xs.reduce(func(acc: int, x: int) -> int: return acc + x, 0)) / xs.size()
			presses += xs.reduce(func(acc: int, x: int) -> int: return acc + x, 0)
			regions += xs.size()
		g.presses_per_region = float(presses) / regions if regions > 0 else 0.0
		# The pace measure (v1.10 #15): presses per 10 minutes, overall and by tier.
		g.presses_per_10min = g.levels_per_10min
		g.presses_per_10min_by_tier = {}
		for tier: int in g.presses:
			var xs: Array = g.presses[tier]
			var secs: float = g.tier_seconds.get(tier, 0.0)
			g.presses_per_10min_by_tier[tier] = xs.reduce(func(acc: int, x: int) -> int: return acc + x, 0) / (secs / 600.0) if secs > 0.0 else 0.0
		for tier: int in g.tiers:
			var t: Dictionary = g.tiers[tier]
			for k: String in ["to_siege", "siege", "to_next"]:
				var xs: Array = t[k]
				t["mean_" + k] = xs.reduce(func(acc: float, x: float) -> float: return acc + x, 0.0) / xs.size() if not xs.is_empty() else -1.0
	return out


## The report's per-Aspect table, one line per Aspect (a header line first).
static func aspect_table(by_aspect: Dictionary) -> Array[String]:
	var lines: Array[String] = ["%-20s %6s %8s %7s %8s %9s %10s  %s" % ["Aspect", "cycles", "play", "levels", "lv/10min",
			"kit on/off", "bargains", "tiers (to siege / siege / to next)"]]
	var keys: Array = by_aspect.keys()
	keys.sort()
	for key: String in keys:
		var g: Dictionary = by_aspect[key]
		var tiers: Array[String] = []
		var tier_keys: Array = g.tiers.keys()
		tier_keys.sort()
		for tier: int in tier_keys:
			var t: Dictionary = g.tiers[tier]
			tiers.append("T%d %s / %s / %s" % [tier, _maybe(t.mean_to_siege), _maybe(t.mean_siege), _maybe(t.mean_to_next)])
		lines.append("%-20s %6d %8s %7.1f %8.1f %4d/%-4d %4d/%-5d  %s  %s" % [key, g.cycles, mmss(g.mean_play_seconds),
				g.mean_levels, g.levels_per_10min, g.kit_on, g.kit_off, g.boons_on, g.boons_off, "; ".join(tiers),
				JSON.stringify(g.outcomes)])
	return lines


## The pace table (P2-21; per minute since v1.10 #15), one line per Aspect:
## Invest presses (level-ups and Consolidates) per 10 minutes of play against
## SPEC_PRESSES_PER_10MIN, overall and by tier (each tier's presses over its
## time), presses per region reached, then per-cycle means of real level-ups,
## Consolidates, Investiture spent on Surges and on levels, mote value lost,
## and Returns.
static func pace_table(by_aspect: Dictionary) -> Array[String]:
	var lines: Array[String] = ["%-20s %13s %17s %7s %6s %7s %7s %7s %6s %7s" % ["Aspect",
			"presses/10min", "T1 / T2 / T3", "/region", "real", "consol", "surge", "level", "lost", "returns"]]
	var keys: Array = by_aspect.keys()
	keys.sort()
	for key: String in keys:
		var g: Dictionary = by_aspect[key]
		var tiers: Array[String] = []
		for tier in [1, 2, 3]:
			tiers.append("%.1f" % g.presses_per_10min_by_tier[tier] if g.presses_per_10min_by_tier.has(tier) else "-")
		lines.append("%-20s %6.1f vs ~%-3.0f %17s %7.1f %6.1f %7.1f %7.0f %7.0f %6.0f %7.1f" % [key, g.presses_per_10min,
				SPEC_PRESSES_PER_10MIN, " / ".join(tiers), g.presses_per_region, g.mean_real_levels, g.mean_consolidates,
				g.mean_spent.get("surge", 0.0), g.mean_spent.get("level", 0.0), g.mean_lost, g.mean_returns])
	return lines


## Cycles in a row with meta kept (P2-24), grouped by Aspect and cycle
## index: entries are {"index", "cycle" (a read file)}; meta_events are the
## between-cycle choices, matched to the cycle just played by its Aspect and
## seed (an event without "aspect" matches any Aspect's cycle of that seed).
## Means per group: Agony banked, Agony spent on caps and on gates, presses,
## real level-ups, Consolidates, presses per region, furthest tier; outcomes.
## The break table (P2-32, spec v1.19 #2): per Aspect and cycle, breaks that
## caught kills, kills per such break, the bonus dropped and the share of it
## that sank, and the break's share of all Investiture income.
static func break_table(by_aspect: Dictionary) -> Array[String]:
	var lines: Array[String] = ["Breaks (per cycle): caught kills / opened, kills per break, bonus dropped, share lost, share of income"]
	var keys: Array = by_aspect.keys()
	keys.sort()
	for key: String in keys:
		var g: Dictionary = by_aspect[key]
		var b: Dictionary = g.breaks
		var n: float = float(g.cycles)
		var total: float = 0.0
		for source: String in g.income:
			total += g.income[source]
		lines.append("  %-20s %5.1f / %5.1f   %5.1f kills   %7.1f   %3d%% lost   %3d%% of income" % [key, b.paid / n, b.opened / n,
				float(b.kills) / maxf(b.paid, 1.0), b.bonus / n, roundi(100.0 * b.bonus_lost / maxf(b.bonus, 0.001)),
				roundi(100.0 * g.income.get("break", 0.0) / maxf(total, 0.001))])
	return lines


static func aggregate_by_cycle_index(entries: Array[Dictionary], meta_events: Array[Dictionary]) -> Dictionary:
	var by_seed: Dictionary = {}
	for e in meta_events:
		var key: String = "%s:%d" % [String(e.get("aspect", "")), int(e.get("seed", 0))]
		var list: Array = by_seed.get(key, [])
		list.append(e)
		by_seed[key] = list
	var out: Dictionary = {}
	for entry in entries:
		var c: Dictionary = entry.cycle
		var a: Dictionary = analyze(c)
		var key: String = "%s #%d" % [a.aspect if a.aspect != "" else "unknown", int(entry.index)]
		if not out.has(key):
			out[key] = {"aspect": a.aspect, "index": int(entry.index), "cycles": 0, "banked": 0, "cap_agony": 0,
					"gate_agony": 0, "presses": 0, "real": 0, "consolidates": 0, "regions": 0, "tier": 0, "outcomes": {},
					"play_seconds": 0.0}
		var g: Dictionary = out[key]
		g.cycles += 1
		g.play_seconds += a.play_seconds
		g.banked += int(c.summary.get("banked", 0))
		var choices: Array[Dictionary] = []
		var seed: int = int(c.header.get("seed", 0))
		choices.assign(by_seed.get("%s:%d" % [a.aspect, seed], by_seed.get(":%d" % seed, [])))
		var m: Dictionary = meta_summary(choices)
		g.cap_agony += m.cap_agony
		g.gate_agony += m.gate_agony
		g.presses += a.levels.size()
		g.real += a.real_levels
		g.consolidates += a.consolidates
		var furthest: int = 0
		for st in a.stations.size():
			if a.stations[st].reached:
				g.regions += 1
				furthest = st + 1
		g.tier += furthest
		var outcome: String = String(c.summary.get("outcome", "UNFINISHED"))
		g.outcomes[outcome] = g.outcomes.get(outcome, 0) + 1
	for key: String in out:
		var g: Dictionary = out[key]
		var n: float = float(g.cycles)
		for k: String in ["banked", "cap_agony", "gate_agony", "presses", "real", "consolidates", "tier"]:
			g["mean_" + k] = g[k] / n
		g.presses_per_region = float(g.presses) / g.regions if g.regions > 0 else 0.0
		g.presses_per_10min = g.presses / (g.play_seconds / 600.0) if g.play_seconds > 0.0 else 0.0
	return out


## The table for aggregate_by_cycle_index, sorted by Aspect then index.
static func cycle_index_table(groups: Dictionary) -> Array[String]:
	var lines: Array[String] = ["%-24s %6s %7s %11s %6s %8s %6s %7s %5s  %s" % ["Aspect / cycle", "cycles",
			"banked", "caps/gates", "press", "/10min", "real", "consol", "tier", "outcomes"]]
	var keys: Array = groups.keys()
	keys.sort_custom(func(x: String, y: String) -> bool:
		var gx: Dictionary = groups[x]
		var gy: Dictionary = groups[y]
		return gx.index < gy.index if gx.aspect == gy.aspect else gx.aspect < gy.aspect)
	for key: String in keys:
		var g: Dictionary = groups[key]
		lines.append("%-24s %6d %7.1f %5.1f/%-5.1f %6.1f %8.1f %6.1f %7.1f %5.1f  %s" % [key, g.cycles, g.mean_banked,
				g.mean_cap_agony, g.mean_gate_agony, g.mean_presses, g.presses_per_10min, g.mean_real,
				g.mean_consolidates, g.mean_tier, JSON.stringify(g.outcomes)])
	return lines


## The between-cycle choices file (P2-23): one event per line.
static func read_meta(path: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		var e: Variant = JSON.parse_string(line)
		if e is Dictionary:
			out.append(e)
	return out


## Totals over between-cycle choices: cap raises (count, Agony, per skill),
## gates opened (in order) and their Agony, Aspect picks (per Aspect).
static func meta_summary(events: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {"cap_raises": 0, "cap_agony": 0, "caps": {}, "gates": [], "gate_agony": 0, "aspects": {}}
	for e in events:
		match String(e.get("ev", "")):
			"cap_raise":
				out.cap_raises += 1
				out.cap_agony += int(e.cost)
				out.caps[String(e.id)] = int(e.cap)
			"gate_open":
				out.gates.append(String(e.id))
				out.gate_agony += int(e.cost)
			"aspect_pick":
				out.aspects[String(e.id)] = out.aspects.get(String(e.id), 0) + 1
	return out


static func _maybe(seconds: float) -> String:
	return mmss(seconds) if seconds >= 0.0 else "-"


## When spec §2.4's pacing would reach each level: each station's net leveling
## income arrives evenly over its waves from the moment the station began
## (station_starts, in play seconds; later stations extrapolated after the
## lull), and is spent on C(0), C(1), ... in turn, carrying any remainder.
## Ends the running wave segment at t: its time less any Return freeze, and
## its kills (lulls aren't waves).
static func _close_segment(w: Dictionary, result: Dictionary, t: float) -> void:
	if w.in_lull:
		return
	var frozen: float = w.seg_frozen + (t - w.frozen_since if w.frozen_since != INF else 0.0)
	var seconds: float = t - w.seg_start - frozen
	if seconds > 0.5:
		result.waves.append({"station": w.station, "wave": w.wave, "kills": w.kills, "seconds": seconds,
				"rate": w.kills / seconds * 60.0})
		result.stations[w.station].wave_seconds += seconds
		result.stations[w.station].kills += w.kills


static func predicted_times(header: Dictionary, station_starts: Array[float]) -> Array[float]:
	var times: Array[float] = []
	var station_seconds: float = float(header.wave_length) * int(header.waves)
	var base: float = float(header.level_cost_base)
	var growth: float = float(header.level_cost_growth)
	var saved: float = 0.0
	var n: int = 0
	for s in mini(int(header.stations), SPEC_NET.size()):
		var start: float = station_starts[s] if s < station_starts.size() \
				else (station_starts[-1] if not station_starts.is_empty() else 0.0) \
				+ (s - station_starts.size() + 1) * (station_seconds + float(header.lull_seconds))
		var rate: float = SPEC_NET[s] / station_seconds
		var t: float = start
		while true:
			var cost: float = roundf(base * pow(growth, n))
			var wait: float = maxf(cost - saved, 0.0) / rate
			if t + wait > start + station_seconds:
				saved += (start + station_seconds - t) * rate
				break
			t += wait
			saved = 0.0
			times.append(t)
			n += 1
	return times


## Means across cycles, each station averaged over the cycles that reached it.
static func aggregate(cycles: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {"cycles": cycles.size(), "outcomes": {}, "held": 0, "stations": [], "play_seconds": 0.0,
			"fills": 0, "levels": 0, "returns": 0, "choices": {}}
	var analyses: Array[Dictionary] = []
	for c in cycles:
		analyses.append(analyze(c))
	var stations: int = int(cycles[0].header.stations) if not cycles.is_empty() else 3
	for s in stations:
		out.stations.append({"reached": 0, "gross": 0.0, "levels": 0.0, "fills": 0.0, "returns": 0.0, "kills": 0.0,
				"wave_seconds": 0.0})
	for i in cycles.size():
		var c: Dictionary = cycles[i]
		var a: Dictionary = analyses[i]
		var outcome: String = String(c.summary.get("outcome", "UNFINISHED"))
		if c.summary.get("debug_end", false):
			outcome += " (debug)"
		out.outcomes[outcome] = out.outcomes.get(outcome, 0) + 1
		if outcome == "HELD":
			out.held += 1
		out.play_seconds += a.play_seconds
		out.fills += a.fills
		out.levels += a.levels.size()
		for s in stations:
			var st: Dictionary = a.stations[s]
			out.returns += st.returns
			for choice: String in st.fills:
				out.choices[choice] = out.choices.get(choice, 0) + st.fills[choice]
			if not st.reached:
				continue
			var agg: Dictionary = out.stations[s]
			agg.reached += 1
			agg.gross += st.gross
			agg.levels += st.levels
			agg.fills += st.fill_count
			agg.returns += st.returns
			agg.kills += st.kills
			agg.wave_seconds += st.wave_seconds
	for agg: Dictionary in out.stations:
		var n: float = maxf(agg.reached, 1.0)
		agg.mean_gross = agg.gross / n
		agg.mean_levels = agg.levels / n
		agg.mean_fills = agg.fills / n
		agg.mean_returns = agg.returns / n
		agg.kills_per_min = agg.kills / (agg.wave_seconds / 60.0) if agg.wave_seconds > 0.0 else 0.0
	out.seconds_per_fill = out.play_seconds / out.fills if out.fills > 0 else INF
	return out


static func pct(value: float, target: float) -> float:
	return 100.0 * (value - target) / target


static func mmss(seconds: float) -> String:
	var s: int = roundi(seconds)
	return "%d:%02d" % [s / 60, s % 60]
