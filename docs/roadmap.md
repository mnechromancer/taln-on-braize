# Unbroken: Taln on Braize — Development Roadmap

*Living document. Update status as work completes; do not renumber phases once started.*

**Status key**: ✅ Done · 🔶 In Progress · ⬜ Not Started

---

## Phase 1 — Concept / Pre-Production ✅ Complete

| Item | Type | Status |
|---|---|---|
| Initial Design Doc | Doc | ✅ Done — approved (v1.1 conformance edit to Narrative Bible, 2026-09-25) |
| Narrative Bible (Taln, Sja-Anat, Braize, Ashynite lore consolidated) | Doc | ✅ Done — approved (v1.1, peakspren name added 2026-09-25) |
| Art Direction doc (palette, silhouette language, Stoneward vs. Ashynite contrast) | Doc | ✅ Done — approved (v1.1, 2026-09-25) |

**Phase complete when**: all three docs exist and are approved.

---

## Phase 2 — Prototype

| Item | Type | Status |
|---|---|---|
| Peakspren name (deferred from Narrative Bible §5.2) | Decision | ✅ Done — Toa'uma (2026-09-25) |
| Core Systems Spec (Agony/Investiture math, catalyst cost curves, movement/camera values, damage/health model) | Doc | ✅ Done — approved v1.0, all 12 decisions ruled (2026-09-25) |
| Repo + Godot project + GDExtension scaffold | Setup | ✅ Done — Godot 4.7 project, godot-cpp, swarm GDExtension (2026-09-25) |
| Gray-box arena | Feature | ✅ Done — P2-01: arena + movement/camera/stance, branch `phase-2` (2026-09-26) |
| Player movement + one Stoneward ability | Feature | ✅ Done — movement in P2-01; Breaking Stroke weapon + Settle Surge routed through Toa'uma with Strain in P2-03 (2026-09-26) |
| Basic enemy spawner | Feature | ✅ Done — P2-02: SwarmServer v0 (C++) + SpawnDirector; Notice hunter packs in P2-03 (2026-09-26) |
| Flow-field pathing (spec §11.1) | Feature | ✅ Done — P2-04: C++ Dijkstra field in SwarmServer; swarm and hunters route around walls, cliffs and ramps (2026-09-26) |
| Investiture loop + leveling + placeholder HUD + economy bot (spec §2, §13 step 4) | Feature | ✅ Done — P2-05: station value, C++ motes, the Well and pools, Invest menu with C(n), MetaState, HUD, KiteBot economy runs (2026-09-26) |
| Agony meter + Welcome the Agony + Catalyze with placeholder Cataclysms + Bearer of Agonies (spec §3–4). Pulled forward: working Cataclysm payoff, so the gate can judge the Welcome/Bank choice | Feature | ✅ Done — P2-06: Agony meter and gains, Case A auto-bank, Welcome/Catalyze state machine and UI, Settle and Breaking Stroke Cataclysms, Bearer of Agonies, Agony on Taln's body (2026-09-27) |
| Return + cycle structure + between-run cap spending (spec §1.3, §6.6, §9). Pulled forward from Phase 4: 3-station stand-in cycle on the gray-box map and meta cap spending, so the gate can judge the full loop | Feature | ✅ Done — P2-07: CycleDirector and seeded cycles, 3-station stand-in with lulls, the Return and ninth-Return close, between-run screen with cap spending (2026-09-27) |
| Telemetry + report tool + gate build (spec §13 step 7) | Feature | ✅ Done — P2-08: TelemetryRecorder (JSON Lines per cycle), tools/telemetry_report.gd, bot gate runs on 5 seeds; the go/no-go call is the user's (2026-09-27) |
| Phase 2 gate playtest (first pass) | Decision | ✅ Done — go on direction, but the loop goes much further: the gate loop (Anchored / Well pools / Fracture) is one playstyle, not the base loop. Four playstyles as Aspects on one persistent, interconnected Braize (2026-10-17) |
| P2-09: Direction docs for the playstyles rework (Design Doc v2.0 draft, Narrative Bible v1.2 clarifications, spec v1.4 rows, this roadmap) | Doc | ✅ Done — Design Doc v2.0 approved; Narrative Bible v1.2 clarifications and spec v1.4 rows with it (2026-10-17) |
| P2-10: Braize slice, the shared base (2–3 connected graybox regions with one meta gate stub, windowed flow field, region transitions, difficulty clock, Aspect scaffold and pick, Anchored/Fracture behind an Aspect flag). Branch `graybox/base`. Pulls the Phase 4 "areas blocked in" work forward for one slice | Feature | ✅ Done — on `graybox/base`: 256 m three-region slice, windowed flow field (C++), sealed exits, siege breaker stand-in, the shortcut gate (banked Agony), Earthshaper and Unaspected Aspects; after the first playtest, a breaker drop (1 of 3 skills from a 5-skill placeholder pool) pulled forward from Phase 3 so runs have kit growth. the between-run screen scrolls. P2-10 checks pass; playtested (2026-10-17) |
| P2-11: Earthshaper graybox (Cohesion towers and walls, one construct with a rally point, the Settle / Anchored / Fracture rhythm). Branch `graybox/earthshaper` | Feature | ✅ Done — on `graybox/meteor` (one branch for every Aspect, so the launch pick offers them all): Bulwark walls (ground rebuilt around them), Sentinel towers and the Warden construct with a free rally order; structures as lures the swarm attacks (C++); Settle to the breaker pool. P2-11 checks pass; playtested 2026-10-28: kept |
| P2-12: Meteor graybox (ground launch sources, airborne state, landing damage by fall speed, camera at speed). Branch `graybox/meteor`. Built before P2-11 at your call | Feature | ✅ Done — on `graybox/meteor`: the Meteor Aspect (Impact + Heave), launch/landing and air steering, 8 launch pads, 12 m ridges, swarm contact height (C++), camera pull-out and landing shake, air telemetry, the Aspect pick at launch; then mass from Impact's levels (spec v1.7 #1). P2-12 checks pass; playtested (2026-10-22) |
| P2-13: Awareness + commander elites (known-position targeting in SwarmServer, spotters, noise; commanders buff and spot). Shared, on `graybox/base`, merged forward into the playstyle branches | Feature | ✅ Done — on `graybox/meteor`: Awareness (known-position hunting, close sight, spotters with line of sight, noise, memory, wandering; C++ + GDScript), the ash commander elite (aura buff, spotter, regional spawning with escorts), the HUD's Seen/Unseen line and commander arrow. P2-13 checks pass; playtested 2026-10-28: kept |
| P2-14: Doomhunter graybox (commander hunting; stealth and tank approaches). Branch `graybox/doomhunter` | Feature | ✅ Done — on `graybox/meteor`: Doomhunter (Shade) and (Bastion) Aspects, Rend (elite-first Weapon) and Lunge (a leap at the nearest commander). P2-14 checks pass; playtested 2026-10-28: kept |
| P2-15: Ashynite disease core + Plaguebringer graybox (Blight, spread by density, infected enemies, evasion; 800-alive stretch). Branch `graybox/plaguebringer`. Pulls the Ashynite core forward from the Design Doc §9 backlog and Phase 7 | Feature | ✅ Done — on `graybox/meteor`: the disease core in SwarmServer (infection buff, incubation, Blight damage, density spread, rewarded disease kills), Plaguebringer with Culture, Spore Burst and Fade. The 800-alive stretch is not attempted. P2-15 checks pass; playtested 2026-10-28: kept |
| P2-16: Boons as Sja-Anat's residue (Toa'uma and culture bargains, pick 1 of 3) as drift between Aspects. Starts once at least two playstyles are kept. Branch `graybox/boons` | Feature | ✅ Done — on `graybox/boons`: BoonDef data, 8 bargains (4 Toa'uma, 4 culture with banes), offers of 1 of 3 on commander kills, the offer menu, effect hooks across Surges, Draw, Awareness, Health, structures and the swarm (C++), HUD line, telemetry. P2-16 checks pass; playtested 2026-10-28: kept, with two notes (the Draw's purpose isn't legible; boon text should read technical), taken up in P2-18 |
| Playstyle gate: keep / rework / cut each Aspect on its own playtest; kept branches merge into `phase-2` | Decision | ✅ Done — all four kept as proofs of concept (2026-10-28); `graybox/meteor` merged into `phase-2`. The three open spec calls (v1.7 #2, #9, #13) confirmed |
| P2-17: Camera profiles and aiming (each Aspect frames its play: Earthshaper overhead with a free cursor and placement at it, Doomhunter target lock, Meteor velocity follower, Plaguebringer wide observer). Branch `graybox/kits` | Feature | ✅ Done — on `graybox/kits`: CameraProfile data on the Aspects, the four rig modes, cursor placement for Bulwark, Sentinel and the Warden, lock-aware Surges, Lunge and Rend, the HUD's lock line, `lock_target` and D-pad orbit actions (spec v1.9 #1–#6). P2-17 checks pass; playtested 2026-11-21, merged into `phase-2` |
| P2-18: HUD readouts and boon stat lines (all three Surge bindings, the Draw's amount, the side effect rolled; bargains as technical stat lines with a Bane line). Branch `graybox/kits` | Feature | ✅ Done — on `graybox/kits`: three Surge rows with keys, the Draw's amount, the side-effect note, the eight bargains rewritten as stat lines with `bane_line` (spec v1.9 #7–#8). P2-18 checks pass; playtested 2026-11-21, merged into `phase-2` |
| P2-19: Kit content and weighted offers (one Weapon and two Surges per Aspect in the breaker pool, three bargains each; affinity tags; offers lean toward the Aspect with at least one off-Aspect bargain). Branch `graybox/kits` | Feature | ✅ Done — on `graybox/kits`: 12 kit skills (pool of 18) and 12 bargains (pool of 20) as placeholders, six new effect keys, affinity tags, weighted kit and bargain offers (spec v1.9 #9–#14). P2-19 checks pass; playtested 2026-11-21, merged into `phase-2` |
| P2-20: Per-Aspect bots and progression telemetry (a slice bot per Aspect, the Aspect and affinity in telemetry, tier times and level gaps, a per-Aspect report). Branch `graybox/kits` | Feature | ✅ Done — on `graybox/kits`: the Aspect and affinity in telemetry, tier times, level gaps, the per-Aspect table, SliceBot and a bot per Aspect, `run_bot.gd --slice --aspect` (spec v1.9 #15–#16). P2-20 checks pass; first sweep run; playtested 2026-11-21, merged into `phase-2` |
| P2-21: Pace telemetry and baseline (Invest presses split into level-ups and Consolidates, presses per region, spend by reason, mote value lost, commander income apart, Returns by region; the pace table). Branch `graybox/progression` | Feature | ✅ Done — on `graybox/progression` (spec v1.10 #1–#2). P2-21 checks pass. Baseline sweep (3 seeds per Aspect, starting caps): presses per region reached Meteor 6.1, Bastion 5.8, Shade 4.0, Unaspected 3.3, Plaguebringer 2.3, Earthshaper 0.7 (target ~9); Meteor 8.3 real level-ups and 8.0 Consolidates a cycle, every other Aspect almost all real; Earthshaper spends 660 on Surges against 36 on levels; every cycle Closed after nine Returns |
| P2-22: Kit-shaped income (Earthshaper's structures gather the motes around them; the Plaguebringer's blight kills pay at range; `MoteServer.attract_in_radius`), then the pace sweep. Branch `graybox/progression` | Feature | ✅ Done — on `graybox/progression`, merged into `phase-2` (spec v1.10 #3–#5). P2-22 checks pass. Sweep: Earthshaper 0.7 → 1.5 presses per region, motes lost halved; Plaguebringer lost 45 → 12. No pace numbers moved: every bot cycle closes on nine Returns, so the gap is survival and bot habits (flagged; awaiting your call and playtest) |
| P2-23: Gates revealed by breakers, opened with banked Agony (reveal state, HUD notice, the Shelf's drop as a second gate, hidden rows on the between-run screen, the meta log). Branch `graybox/progression`. Pulls Phase 4 meta work forward for the gate | Feature | ✅ Done — on `graybox/progression`, merged into `phase-2` (spec v1.10 #6–#9). P2-23 checks pass; P2-10's gate checks updated for the reveal rule and two gates. Playtested 2026-12-01 |
| P2-24: Meta curve (known skills and cap rows for them; `run_bot.gd --cycles` with meta kept and a bot MetaPolicy; the table by cycle index). Branch `graybox/progression`. Pulls Phase 4 meta work forward for the gate | Feature | ✅ Done — on `graybox/progression`, merged into `phase-2` (spec v1.10 #10–#12). P2-24 checks pass. Five-cycle sweep: 2–4 Agony banked a cycle; Consolidates fall to 0 and real level-ups rise for Meteor and both Doomhunters; Earthshaper and Plaguebringer flat (bot survival). Playtested 2026-12-01 |
| P2-25: Bots that survive (escape by the emptiest heading, commander auras avoided, retreat below 40% Health, Shoulder out of crowds, Strain discipline; the Doomhunter stands off at Lunge range). Branch `graybox/progression` | Feature | ✅ Done — on `graybox/progression`, merged into `phase-2` (spec v1.10 #13–#14). P2-20 and P2-24 checks pass. Sweep: 11 of 18 cycles Held (was 0), Tier III reached on most seeds; pace per 10 minutes 17–37 vs ~9, per region 3.6–5.9 vs ~9 because a region takes ~2 minutes. Playtested 2026-12-01 |
| P2-26: Pace per minute (the pace target restated as ~9 Invest presses per 10 minutes of play; the pace table and the table by cycle index measure it, per tier too). Branch `graybox/progression` | Feature | ✅ Done — on `graybox/progression`, merged into `phase-2` (spec v1.10 #15). P2-08, P2-21 and P2-24 checks pass. P2-25 sweep re-read: 17–21 presses per 10 minutes for most Aspects, 37.5 for Plaguebringer, against ~9. Playtested 2026-12-01 |
| P2-27: Slice income ×0.4 (`RegionTuning.income_scale` multiplies v on the slice; spec base amounts unchanged). Branch `graybox/progression` | Tuning | ✅ Done — on `graybox/progression`, merged into `phase-2` (spec v1.10 #16). All 23 suites pass. Sweep: 6.2–12.5 presses per 10 minutes (median 7.3) vs ~9, from 17–37; Consolidates 0; Held 9 of 18 (was 11). Playtested 2026-12-01 |
| P2-28: Design Doc v2.1 (one shared loop for every Aspect: gather, then break; Surges on cooldown, the Draw cut, Toa'uma as the overcharge; fixed button roles; one camera behaviour). From the 2026-12-02 look-dev playtest: the kits don't play right and the Draw isn't fun | Doc | ✅ Done — all eight rulings accepted 2026-12-02: Design Doc §12, spec v1.12 #1–#6 |
| P2-29: The shared loop's core (Surges on cooldown, no Draw, overcharge on hold with Strain shown and its consequences announced, the break payout, F2 to switch the look). Branch `graybox/loop` | Feature | 🔶 In Progress — core built (spec v1.12 #7–#11), P2-29 checks pass. At your call (2026-12-02) every kit is rebuilt in parallel instead of Meteor first (ruling #7): each kit's break is P2-30 in its own session and branch, merged here on your say-so |
| P2-30: Every kit's break, in parallel sessions off `graybox/loop` (Meteor's landing, Earthshaper's Collapse, the commander's crowd collapse, Plaguebringer's Bloom), then one playtest per kit | Feature | 🔶 In Progress — all four built (spec v1.13) and merged into `graybox/loop` 2026-12-02; Warden moved to the breaker pool, the drain floored while Bloom is held; flash rings fixed under the pixel render. Meteor's playtest (2026-12-04): Heave was hard to steer with the follower camera, so Meteor now takes the cursor camera; at your design, a tap of Heave lands at the cursor and a hold opens an aim view behind Taln with the launch arc, where a throw past reach is the overcharge (v1.13 #11–#13; the first step of P2-31's one camera). Next: Meteor again, then the other kits (F2 to compare looks) |
| P2-31: Role tags (Set, Move, Break) on the pool and bargains, the Draw's bargains (Deeper Draw, Spore Draw: inert on the shared loop since the Draw is cut) reworked or dropped, the kits' gaps filled, one camera behaviour (and the projection decided), the pace retuned | Feature | 🔶 In Progress — role tags built and shown, the Draw's bargains reworked onto the overcharge at your call (spec v1.14), merged into `graybox/loop` 2026-12-13, P2-31 checks pass. One camera built (spec v1.15, branch `p2-31/one-camera`): every kit Aspect on the cursor camera, the lock an aim aid that no longer turns the view, the follower removed; P2-17 checks rewritten for it. The projection is still yours to decide. The kits' gaps (spec v1.16, branch `p2-31/kit-gaps`, placeholders ahead of the Meteor proof): Meteor's Set is Cairn (a lure stone at the cursor), the Doomhunters' is Pitfall, the Earthshaper's Move is Spring Stone with Sentinel gone to the breaker pool (your pick, 2026-12-14).  The pace (spec v1.17, branch `p2-31/pace`): slice income ×0.23 (was ×0.4) puts Meteor and both Doomhunters at 9.3–10.3 presses per 10 minutes against ~9 in a 3-seed bot sweep, the Earthshaper at 12.1 on its new kit (9.5 on the old), the Plaguebringer at 15.3 (Bloom's payout, flagged). The pool rule is ruled (2026-12-14, spec v1.18, branch `p2-31/pool-rule`): with every button taken, a breaker's Surge replaces the one on its role's button, which is benched, and the offer says which; the other two rules stay behind `LoopTuning.pool_surge_rule`. Next: your calls on the projection and Bloom; then the playtest per kit |
| P2-32: The playtest pass before the per-kit playtests (added 2026-12-14 at your ask to keep working until the kits are worth your time): each kit's bot watched in a rendered window, its loop read from telemetry, and what was plainly wrong fixed | Feature | ✅ Done — merged 2026-12-21 (PR 9, spec v1.19): the HUD names a break that takes no button (Meteor, the Doomhunters) and says what a break caught, the break's bonus is logged as its own income with a break table in the bot report, benched Surges are off the Invest menu, the bottom panels and the notice no longer overlap, and the bots can be told to walk to motes. P2-32 checks pass. No kit, number or rule changed. What it found is in the spec's v1.19 notes: most of every break's bonus sinks uncollected under the bots, so v1.17's pace is a floor for a player |
| P2-33: The lane map, first playable of **Taln as a single-player MOBA** (direction ruled 2026-12-20: "more like a single-player MOBA"; Meteor with golf-style mechanics, the Doomhunter to be replaced by a summons kit, the Plaguebringer and the Earthshaper reworked around lanes; brief: https://claude.ai/artifact/K8dSSrvQ91DwMGUssCN2cQ). `scenes/lane_map.tscn` beside the slice, which stays the main scene: the Well's heart with Health, one lane (ruled 2026-12-21; first built with three), a wave down it on a timer and the Well's constructs to meet it, the breaker worn by holding its site, Held and Closed ends; Meteor's charged shot and the landing's weight on that map only; six fixed spots where landing raises a tower, a wall or a mending stone ; two outposts that must fall before the breaker can be worn (ruled 2026-12-22, the first of five bits: https://claude.ai/artifact/EthLucGdABhhyT2hDSRszi) ; the brute, the runner and the slinger, each answered by one setup, in planned waves shown ahead (ruled 2026-12-22, the second bit) (spec v1.21 to v1.30) | Feature | 🔶 In Progress — built with its checks (`p2_33`) and a plain bot (`run_lane_bot.gd`); numbers are placeholders, **your playtest next**. Built 2026-12-21 for trying, on for every Meteor until it goes into progression: charging Heave shows the whole map and the shot can cross it (v1.22). Setups in the manner of a tower defense: ruled and built 2026-12-21 (v1.24). Outposts: 2026-12-22 (v1.25), played the same day ("a good addition to the loop") and changed from that run (v1.26). Enemies that need setups: 2026-12-22 (v1.27), after a playable demo page he liked; not played in the game yet. The lane made readable (lighter floor, the lane drawn on the HUD) and walls that draw from across it: 2026-12-23 (v1.28), on the branch `p2-33/lane-night`, **not ruled**. The whole-map view cleared of panels, bare setups that say how they are built, one number for the size of the waves: 2026-12-23 (v1.29), same branch, **not ruled**. The camera looking up the lane, words over Taln for what Strain did to a throw, and the bot's runs counted again after a fault in it: 2026-12-23 (v1.30), same branch, **not ruled**. The end screen in view and telling how a lane run went, the launch pick clear of the HUD: 2026-12-23 (v1.32), same branch, **not ruled**. Demo pages, not in the game: picks (https://claude.ai/artifact/XPmvPdaFCfV8dd7zp6UZLL), a run of maps (https://claude.ai/artifact/QvQjSJUc6UqhfZQnSxXrsJ), what carries over between runs (https://claude.ai/artifact/Po7tWcKdjtg8waRTJQZAhz), the four kits on lanes (https://claude.ai/artifact/WNaUf91v3YNkacWcHSuWvS) Meteor's throw as golf (https://claude.ai/artifact/H1HdeQxCVZ75YD5JkKEm6x) and the lane with sound (https://claude.ai/artifact/XF1umnntEgFBrUfXP8rdnM). Next bits, each after a playtest: picks during a run, a chain of maps, carry-over between runs. Not built: camps, fog, a minimap, the other three kits on lanes, the Summoner. Still yours: the brief's eight calls. The Design Doc, the Narrative Bible and the Phase 2 gate are not yet rewritten for the direction |
| P2-34: The lane has sound (added 2026-12-23, overnight work; pulls a first pass of the Phase 3 audio row forward because on 12-22 he didn't know at first what was killing him). 16 sounds made by script, one of three takes each. Branch `p2-33/lane-sound` over `p2-33/lane-night` | Feature | 🔶 In Progress — built (spec v1.31), **not ruled and not heard by anyone yet**; the takes are yours to pick on the sound page (https://claude.ai/artifact/XF1umnntEgFBrUfXP8rdnM), and `node art/sound/lane/src/build.mjs "<the line it copies>"` puts them in |
| Phase 2 gate (final): with every kit distinct and its content in, are the Braize slice and the kept Aspects provably fun, and do hybrids emerge without muddying the loops? | Decision | ⬜ Not Started |

**Phase complete when**: the core loop is provably fun with placeholder art — this is the internal go/no-go gate. *(2026-10-17: that now means the Braize slice plus at least two Aspects are provably fun.)*

---

## Phase 3 — Vertical Slice

| Item | Type | Status |
|---|---|---|
| Content Pipeline doc (data format for authoring new weapons/skills/rooms) | Doc | ⬜ Not Started |
| UI/UX wireframes (HUD, level-up screen, Catalyze UI) | Doc | ⬜ Not Started |
| Enemy Design doc (first roster + attack patterns) | Doc | ⬜ Not Started |
| One fully realized region of the persistent map (swarm + commanders/minibosses + 3 Special Rooms + 1 breaker + its gates) | Feature | ⬜ Not Started |
| Real art pass on that area | Feature | 🔶 In Progress, **paused 2026-12-02** until the kits play right (Design Doc v2.1, P2-29 to P2-31) — started as look-dev of the Shelf (P3-01 to P3-05 below), pulled ahead of the Phase 2 final gate so the game's look is felt before the campaign slices (Art Direction v1.2: 3D rendered as pixels) |
| P3-01: The art workshop (Blendini ported from thatgamejam02 into `tools/blendini`, a Docker box with Blender 5.2.3, Godot 4.7.2 and Python+Pillow; Pixini, a 2D pixel-art agent; `art/palette.json` as the one palette, `data/art/palette.tres` built from it). Branch `art/lookdev` | Feature | ✅ Done — on `art/lookdev`. P3-01 checks pass; the box builds a model and a sprite |
| P3-02: Pixel render pipeline (the world in a low-resolution SubViewport scaled up whole, an orthographic rig snapped to the pixel grid, outlines, stepped and dithered light, Well seams) | Feature | ✅ Done — on `art/lookdev` (spec v1.11 #1–#5). P3-02 checks and all Phase 2 suites pass; ORTHO_SNAPPED at 360 lines picked in P3-05 (#14) |
| P3-03: The Shelf's kit and breaker (Blendini): ten kit pieces (three ridge blocks, wall block, plateau, ledge block, 20° ramp, two crags, pillar) dressing Tier I's CSG, crags and a ninefold pillar ring that block, and the Shelf's breaker standing at its site with seams the site recolours | Feature | ✅ Done — on `art/lookdev` (spec v1.11 #6–#8). P3-03 checks and P2-10, P2-23, P3-02 pass; captured and viewed. Breaker, ring and seal colours ruled (spec v1.11 #13: threat, sky scar, well glow); reviewed in P3-05 (the pillars and crags read only as outlines on unlit ground). Adds a ledge block the kit list didn't name (the ledge needed one) |
| P3-04: Taln and the swarm walker (Blendini), the first pixel layer (Pixini) | Feature | 🔶 In Progress — on `art/lookdev` (spec v1.11 #9–#12). Taln (1,120 triangles, ember mask) and the ash walker (318) are in game; the mote, Settle's dust, the siege ring and the Well pool are pixel sprites and decals. P3-04 checks and the listed suites pass; reviewed in P3-05, where the 100% Agony wash was fixed (spec v1.11 #15) |
| P3-05: Look-dev review (captures, readability, pixel crawl, fps; projection and resolution picked; your playtest) | Feature | ✅ Done — on `art/lookdev`: captures and measurements for all four options; ORTHO_SNAPPED at 360 lines picked 2026-12-02 (spec v1.11 #14). Taln's 100% Agony wash fixed (#15: the ember in palette hues). Art Direction rule 1's value ruled as HSV value (threat #C2185B passes at 76%). The default window is now 1280×720, 360 lines at ×2 (#16; the plan's 1920×1080 doesn't fit a 1080p screen as a window). Playtested 2026-12-02: the look is not the problem to solve first; the kits don't play right, which led to Design Doc v2.1 (P2-28). The projection is reopened with the shared camera (P2-31) |
| Real audio pass on that area | Feature | ⬜ Not Started |
| One Aspect (playstyle) at real fidelity, kit drawn from all three trees (Stoneward / Herald / Ashynite) | Feature | ⬜ Not Started |

**Phase complete when**: the full loop feels good end-to-end at real fidelity — the milestone to show test players or collaborators.

---

## Phase 4 — Production / Alpha

| Item | Type | Status |
|---|---|---|
| Full Content List (every catalyst, skill, enemy, room type, area) | Doc | ⬜ Not Started |
| Meta-Progression Spec (per-skill Agony-cost curve, unlock ordering) | Doc | ⬜ Not Started |
| Balancing doc (living spreadsheet) | Doc | ⬜ Not Started |
| All areas blocked in | Feature | ⬜ Not Started |
| All planned content implemented (rough-but-functional) | Feature | ⬜ Not Started |
| Full run completable start to finish | Feature | ⬜ Not Started |

**Phase complete when**: content-complete at rough quality, one full playthrough possible.

---

## Phase 5 — Beta

| Item | Type | Status |
|---|---|---|
| Test Plan / Known Issues tracker | Doc | ⬜ Not Started |
| Balance Pass log | Doc | ⬜ Not Started |
| Content-complete, feature-complete build | Feature | ⬜ Not Started |

**Phase complete when**: no new systems being added — only balance and bugs.

---

## Phase 6 — Polish / Release Candidate

| Item | Type | Status |
|---|---|---|
| Release Checklist (platform/export requirements) | Doc | ⬜ Not Started |
| Credits/Legal doc (fan-inspired original IP boundary, Stormlight Archive attribution) | Doc | ⬜ Not Started |
| Juice pass (screen shake, hit-stop, VFX timing) | Feature | ⬜ Not Started |
| Performance optimization | Feature | ⬜ Not Started |
| Final audio mix | Feature | ⬜ Not Started |
| Tutorial / onboarding | Feature | ⬜ Not Started |

**Phase complete when**: build is shippable.

---

## Phase 7 — Post-Launch

| Item | Type | Status |
|---|---|---|
| Patch Notes template | Doc | ⬜ Not Started |
| Roadmap doc (continued support) | Doc | ⬜ Not Started |
| Bug-fix patches | Feature | ⬜ Not Started |
| Remaining Ashynite tree content (from Design Doc backlog; the disease core moved to P2-15) | Feature | ⬜ Not Started |
| Any content cut for scope | Feature | ⬜ Not Started |

---

*Current position: Phase 2 open. Core Systems Spec v1.10 (revisions in §15). P2-01 to P2-08 done on branch `phase-2`. The first gate playtest (2026-10-17) set a new direction: four playstyles as Aspects (Earthshaper, Meteor, Doomhunter, Plaguebringer) on one persistent, interconnected Braize, with boons as Sja-Anat's residue. P2-09 wrote the docs for it (Design Doc v2.0 approved). P2-10, the shared Braize slice, is done on branch `graybox/base`. P2-12 Meteor is done. All four playstyles are now built on `graybox/meteor` as one branch (P2-11 Earthshaper, P2-13 Awareness and commanders, P2-14 Doomhunter, P2-15 the disease core and Plaguebringer; spec v1.7) all playtested 2026-10-28 and kept; merged into `phase-2`. P2-16 boons are done (spec v1.8, playtested 2026-10-28). P2-17 to P2-20 made each kit distinct (camera, readouts, content, offers, bots; spec v1.9), playtested 2026-11-21 and merged into `phase-2`. P2-21 to P2-27, the progression pass (pace telemetry, kit-shaped income, gates revealed by breakers and opened with Agony, the meta curve, bots that survive, pace measured per minute, slice income ×0.4; spec v1.10), playtested 2026-12-01 and merged into `phase-2`. In progress on `art/lookdev`: the art pass, pulled forward from Phase 3 (P3-01 to P3-05, look-dev of the Shelf; Art Direction v1.2 renders the 3D world as pixel art), before the final Phase 2 gate. The roadmap and spec are living docs, expanded as the work needs (see CLAUDE.md). Manual checks are tested together via rendered recordings (see CLAUDE.md). Work is built in Claude Code from step-by-step handoffs given in chat (no handoff files in the repo). Project files: unbroken-design-doc-draft.md, claude/unbroken-narrative-bible.md, claude/unbroken-art-direction.md (live Art Direction doc, authoritative: https://claude.ai/code/artifact/a2b626e6-f594-4f80-a75f-ca3a70e59fec), claude/unbroken-core-systems-spec.md. **2026-12-02:** the look-dev art pass (P3-01 to P3-05, branch `art/lookdev`) is done and art is paused; its playtest led to Design Doc v2.1 (gather, then break; spec v1.12). P2-29 (the shared loop's core) and P2-30 (every kit's break) are on `graybox/loop`; next, a playtest per kit.*
