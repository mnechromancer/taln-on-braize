# Unbroken: Taln on Braize
### Core Systems Spec — v1.10 (v1.0–v1.2 approved; v1.3 rows for review at the Phase 2 gate; v1.4 rows follow Design Doc v2.0; v1.5 from P2-10; v1.6 from P2-12; see §15; v1.7 from P2-11/13/14/15; v1.8 from P2-16; v1.9 from P2-17 to P2-20; v1.10 from P2-21 to P2-24)

*Phase 2 deliverable. Parent documents: Design Doc v1.1 (governs mechanics intent), Narrative Bible v1.1 (governs fiction), Art Direction v1.1 (governs visuals). This document turns their intent into numbers, state machines and system boundaries that the prototype can be built against. Every number here is a **starting value for the prototype**, not a balance commitment; the Phase 4 Balancing doc supersedes them.*

*Tags: **[DD]** restates a Design Doc rule (do not change here) · **[PROPOSED]** originated in this spec (all approved in v1.0; see §14) · **[NINE]** a place where Braize's nine-centricity (Narrative Bible §3.3, decision 4) is carried structurally.*

---

## 0. Scope

**In scope:** run structure and pacing; Investiture economy and leveling curve; Agony meter, Welcome the Agony, catalyst costs and Catalyze flow; Toa'uma (peakspren) risk model; health, damage, mitigation and Return (death); movement, stance and camera values; enemy scaling and spawn budget; technical architecture boundaries (Godot / GDScript / C++); performance and light budgets.

**Out of scope (owned elsewhere):** individual skill/weapon/catalyst content and Cataclysm effects (Phase 4 Full Content List); final meta cap-raise curve (Phase 4 Meta-Progression Spec — §9 here is provisional); enemy roster and attack patterns (Phase 3 Enemy Design doc); data authoring format (Phase 3 Content Pipeline doc — §11.4 here defines only the fields systems depend on); Ashynite mechanics (Design Doc §9 backlog), except the disease core that Design Doc v2.0 pulls forward (§15 v1.4).

**Units:** distance in meters (1 Godot unit = 1 m), time in seconds, speeds in m/s, rates per second unless stated.

---

## 1. Run Structure and Pacing

### 1.1 Hierarchy [PROPOSED]

> **v1.4:** stations become the nine regions of one persistent map, and a cycle crosses one region per tier by route. §1.1–1.3 hold for the gray-box stand-in until P2-10 replaces them. See §15 v1.4 #4.

| Level | Name | Definition |
|---|---|---|
| Run | **Cycle** | One session, one torture-cycle. Target 25–35 min standard; 20–40 min envelope [DD]. |
| Area | **Station** | One of **nine** areas [NINE]. A cycle visits **three** stations. |
| Segment | **Wave** | A station's standard swarm is **nine waves** [NINE], ~45 s each. |

**Why three of nine:** nine full stations cannot fit a 20–40 min session with three Special Rooms and a breaker each. Three stations × three Special Rooms = nine Special Rooms per cycle [NINE].

**Station selection:** the nine stations are grouped into three tiers of three. A cycle draws one station from Tier I, then Tier II, then Tier III (seeded per cycle). Swarm-dominant vs boss-leaning weighting is a per-station property [DD].

### 1.2 Station timeline

| Phase | Duration (target) | Contents |
|---|---|---|
| Waves 1–9 | ~6.75 min | Continuous swarm, escalating per wave. **Minibosses spawn at the start of waves 4 and 7.** |
| Lull | player-paced | Swarm drops to a trickle (15% of wave-9 spawn budget). All three Special Rooms unlock [DD]. Breaker site activates. |
| Special Rooms | ~45–75 s each | Area-specific, random, progress-conditional [DD]. Player may skip any. |
| Breaker | ~90–150 s | **Player-triggered** by entering the breaker site. One breaker per station, fixed per station [DD]. |
| Overstay (optional) | open-ended | After the breaker, the player may keep fighting: waves resume at wave-9 intensity +9% per overstay wave; an **additional breaker every three overstay waves**, drawn from the rotating cast of nine [DD][NINE]. Leaving is available between overstay waves. |

Standard cycle: 3 × (6.75 + ~2.5 rooms + ~2 breaker) ≈ 34 min at the long end; ~26 min if rooms are skipped quickly.

### 1.3 Cycle end — no win, no loss [PROPOSED]

A cycle ends in exactly one of two ways, and **neither is framed as victory or defeat** (Narrative Bible §2.3, Pillars 1 and 3):

- **Held:** the third station's breaker falls and the player leaves (or leaves overstay). Fiction: the Fused rotate him to the next cycle.
- **Closed:** Taln Returns (dies) for the **ninth** time in the cycle [NINE]. Fiction: the cycle closes over him; same outcome as Held, different beat.

Both routes keep every banked Agony point and unlocked lore. Held adds a station-clear lore fragment per station cleared; Closed does not. The between-run screen never says "win," "lose," "game over" or "victory."

---

## 2. Investiture (in-run resource)

### 2.1 Role [DD]

Primary in-run resource; fully independent of Agony. Spent on (a) manual Surge use and (b) leveling owned skills toward their current cap. Sources: on-kill, Braize ambient (the Well), and the peakspren bond.

Investiture is held in one reservoir with no cap. **Using Surges and leveling draw from the same pool** — that tension is intended.

### 2.2 Station value multiplier

All Investiture income is multiplied by the station's value: **v = 1 / 2 / 3** for the first / second / third station of the cycle. On the Braize slice, v is further multiplied by its income scale (0.4; v1.10 #16).

### 2.3 Sources

| Source | Base amount (×v) | Notes |
|---|---|---|
| Swarm kill | 1 mote | Mote must be collected. Pickup radius 2.5 m; motes inside radius fly to Taln at 18 m/s. Motes persist 30 s, then sink into the ground (lost to the Well). |
| Elite kill | 9 | Single large mote. |
| Miniboss kill | 90 | Burst of motes. |
| Breaker kill | 270 | Burst of motes; auto-collected. |
| **Ambient Well** | 0.5/s | Always on during waves and overstay. Off during Special Rooms. |
| **Well pools** | 4/s while **Anchored** (§6.3) inside | Up to 3 pools active per station, radius 3 m, each holds 90. A depleted pool relocates after 20 s. Standing in a pool without Anchoring gives 1/s. |
| **Toa'uma: Draw** | 30 | Manual action, 9 s cooldown. Adds Strain (§5). |

Design intent of the Well pools: Braize pays Taln to stand still, and then punishes him for it (§6.4). That is the "ground, not sky" rhythm — plant, hold, relocate.

### 2.4 Leveling [PROPOSED]

- **Player-triggered.** When held Investiture ≥ the next level cost, the level indicator lights. The player presses **Invest** to pause and choose. The player can bank Investiture past the threshold (e.g., to afford Surges through a breaker) and level later. Level costs are not refunded by waiting — there is no interest.
- **Offer:** up to three options, drawn from **owned skills below their current cap** (weighted toward skills with fewer levels). No new skills are offered at level-up; new kit comes from Special Rooms and encounter drops [DD]. If fewer than three are eligible, fewer are shown.
- **Cost of the nth level-up in the cycle (n = 0, 1, 2, …):**

  `C(n) = round(54 × 1.1^n)`

  | n | 0 | 4 | 8 | 13 | 17 | 22 | 26 |
  |---|---|---|---|---|---|---|---|
  | C(n) | 54 | 79 | 116 | 186 | 273 | 440 | 644 |

- **Pacing target:** ~9 level-ups per station, ~27 per standard cycle [NINE]. **Measured per minute of play (v1.10 #15): ~9 Invest presses per 10 minutes** (27 over a ~30-minute standard cycle), so the target holds whatever a region's length. Check against income (median player, ~35% of income spent on Surges):

  | Station | Est. gross income | Net for leveling | Cost of 9 levels | Result |
  |---|---|---|---|---|
  | 1 (v=1) | ~1,450 | ~940 | 733 (n 0–8) | ~10 levels |
  | 2 (v=2) | ~4,100 | ~2,650 | 1,729 (n 9–17) | ~10 levels |
  | 3 (v=3) | ~7,700 | ~5,000 | 4,077 (n 18–26) | ~10 levels |

  Assumes kill rate ~100/min (S1) → ~180/min (S2) → ~250/min (S3), plus elites, two minibosses, the breaker and ambient Well; Well pools excluded. Estimate lands at ~30 levels, slightly over target: trim via mote value or the 1.1 growth rate once real telemetry exists. The prototype must log kill rates; this table is the first thing the Balancing doc replaces.

- **Level-up heal:** each level-up restores 9% of max Health [NINE].
- **Capped out:** if Invest is pressed and every owned skill is at cap, the player may **Consolidate** instead: spend C(n) to restore 25% max Health. C(n) still advances n. Early meta (low caps) hits this often; that is the felt pressure to spend banked Agony on caps.

### 2.5 Skill slots and taxonomy [PROPOSED]

| Kind | Occupies slot | Levels | Input |
|---|---|---|---|
| **Weapon** | Yes | Yes | Auto-fires; no Investiture cost |
| **Surge** (Cohesion/Tension abilities; Voidlight skills) | Yes | Yes | Manual; costs Investiture; max 3 bound at once |
| **Perk** | Yes | Yes | Passive |
| **Modifier** | No | No | Passive; alters a tagged skill or set of skills. The synergy glue (Pillar 5) |
| **Catalyst** | — | — | Not a kind: a **tag** on any Weapon, Surge, Perk or Modifier, with a cost tier (§4.3) |

- **Nine skill slots per cycle** [NINE], no per-tree limit.
- Taln starts each cycle with one Weapon, one Surge, and the innate Heraldic cost-reduction skill (§4.4), which does not use a slot.
- Each skill starts at level 1 when acquired. **Starting cap: 3.** Maximum cap: **9** [NINE]. Caps are raised only between cycles with banked Agony [DD].

---

## 3. Agony — the meter

### 3.1 Structure [DD + NINE]

One meter. Internally 0–900; displayed as **nine segments ("ninths")** with notches, 100 per ninth. Catalyst costs are expressed in ninths (§4.3).

### 3.2 Gain

| Source | Agony | Notes |
|---|---|---|
| Damage taken | 1 per 1% of max Health lost, post-mitigation | A full health bar of damage = 100 = one ninth |
| **Return** (death) | 300 (three ninths) | §6.6 |
| Endurance | 1/s | Always, during waves, lull and overstay. Time on Braize is itself the hardship |
| Pressed | +2/s | While ≥ 9 enemies are within 6 m [NINE] |
| Breaker phase | +1/s | While a breaker is alive |

- **Target cadence:** one full fill every ~3 min for a median player → **~9 fills per standard cycle** [NINE].
- **Self-correcting:** struggling players take more damage and Return more, fill faster, and bank more. Strong players bank less per cycle but survive longer. This is deliberate: the meta economy favors endurance, not skill ceiling (Pillar 1).
- **Anti-farming guard:** Returns grant Agony but cost held Investiture, escalate pressure (§6.6) and count toward the ninth-Return close. No invulnerable damage sources may exist in the arena.
- Gain is suspended during Special Rooms, level-up pause, and the Return sequence.

### 3.3 On reaching 900

The meter locks at 900; further gain is discarded until it resolves.

**Case A — no Cataclysm possible** (no catalyst owned, Catalysis not yet unlocked, or the cheapest owned catalyst costs more than nine ninths — impossible by §4.4 but checked anyway): the point **auto-banks**. Non-pausing notice. Meter → 0.

**Case B — Cataclysm possible:** the **Welcome the Agony** prompt fires [DD].

### 3.4 Welcome the Agony — state machine [PROPOSED timing]

```
FILLED ──► PROMPT  (time scale 0.1×, 6.0 s real-time window)
            ├─ Decline / timeout ──► BANK   (+1 banked point, meter → 0)
            └─ Welcome ──────────► CATALYZE (time scale 0.1×, 9.0 s real-time window)
                                     ├─ commit ≥1 catalyst, then Release or budget exhausted
                                     │      ──► FIRE (all committed Cataclysms fire together; meter → 0; no point banked)
                                     └─ window expires with 0 committed
                                            ──► BANK (+1, meter → 0)   ← accepting is never a trap
```

- **Timeout defaults to Bank.** Declining is the conservative choice and costs nothing but the Cataclysm.
- **Commit input:** hold-and-click on the catalyst's icon for **0.6 s real-time** [DD activation]; gamepad: hold A on the focused icon. The icon fills in Agony hue while held; its cost appears as notches consumed on the meter (Art Direction, Catalyze UI).
- **Committed catalysts fire together on Release**, so combinations resolve as one event. Firing order within the event is by cost tier, cheapest first.
- **Unspent ninths are discarded.** The budget is one fill; there is no remainder carry. Packing the budget is the skill expression.
- **Accessibility option:** full pause instead of 0.1× dilation for both windows.

---

## 4. Catalysts and Cataclysm Budget

### 4.1 Gate [DD]

Catalysis requires a full meter (9/9). Cheap catalysts work as soon as Catalysis is unlocked.

### 4.2 Catalysis unlock [PROPOSED]

Catalysis unlocks on the player's **first banked Agony point** ever. Before that, fills auto-bank (Case A). Rationale: the first-ever fill teaches banking; the second teaches the choice.

### 4.3 Cost tiers

Every catalyst belongs to one tier. Costs are in ninths, set by the level of the Heraldic skill (§4.4).

| Tier | Intent |
|---|---|
| **Lesser** | Cheap; available from the start; the combination fodder |
| **Greater** | Mid |
| **Grand** | Expensive; fills the whole budget at base |

### 4.4 The Heraldic cost-reduction skill

Working name **Bearer of Agonies** (a canon title of Taln's; name open). Innate — owned every cycle, no slot, starts at level 1. Levels in-run with Investiture like any skill, capped by its meta cap. **Starting cap: 2** (so early meta allows one catalyst per fill only [DD]).

| Level | Lesser | Greater | Grand | Largest combinations under 9 |
|---|---|---|---|---|
| 1 | 5 | 7 | 9 | any one [DD start state] |
| 2 | 5 | 7 | 8 | any one |
| 3 | 4 | 6 | 8 | **two Lesser** [DD "two cheap"] |
| 4 | 4 | 6 | 7 | two Lesser |
| 5 | 4 | 5 | 7 | Lesser + Greater |
| 6 | 3 | 5 | 6 | three Lesser · Lesser + Grand |
| 7 | 3 | 4 | 6 | Greater + Greater · Lesser + Grand |
| 8 | 3 | 4 | 5 | Greater + Grand |
| 9 | 2 | 4 | 5 | four Lesser · Lesser + Lesser + Grand |

Costs are a table, not a formula, so each level can be tuned to unlock a specific combination shape. Combination has no premium [DD]; it is whatever fits.

---

## 5. Toa'uma — Voidlight risk model

### 5.1 Surge routing [PROPOSED]

Taln's Surges run through one of two channels:

- **Toa'uma (default):** every Surge cast and every Draw routes Voidlight through the gem and adds **Strain**.
- **Honorblade (once acquired from its Special Room, for the rest of that cycle [DD]):** Cohesion/Tension Surges route through the Blade and add **no Strain**. Skills explicitly tagged *Voidlight* always route through Toa'uma.

This makes Sja-Anat's advice literal (Design Doc §3, Narrative Bible §5.3): the Blade is the predictable channel; the spren is the one that bites.

### 5.2 Strain

Per-cycle value, 0–9 [NINE]. **No decay within a cycle**; resets to 0 at cycle start. Displayed only diegetically (gem pulse, per Art Direction), plus an optional HUD pip row.

| Action | Strain |
|---|---|
| Draw (§2.3) | +1.0 |
| Surge cast via Toa'uma | +0.25 × the Surge's Investiture cost ÷ 25 |

### 5.3 The three flavors of unpredictable [DD: all three in scope]

**Random side effects** — on every Toa'uma-routed use, roll `p = 0.05 + 0.05 × Strain` (max 0.50). On a hit, draw from a weighted table. The table is mixed (volatile, not purely punitive). Initial table:

| Effect | Weight | Result |
|---|---|---|
| Overcharge | 3 | The Surge fires at 200% magnitude |
| Voidlight burn | 3 | Taln takes 6% max Health (feeds Agony normally) |
| Misfire | 2 | The Surge fires at a random direction within ±45° of aim (a 90° cone) |
| Lurch | 2 | Local gravity spike: Taln and enemies within 6 m slowed 40% for 2 s |
| Echo | 1 | The Surge fires again 1.0 s later at no cost |
| Speaks | 2 | A Toa'uma line; no mechanical effect |

A Draw can't Misfire or Echo; those results are rerolled. An Overcharged Draw grants double Investiture.

**Escalating risk** — carried by `p` rising with Strain.

**Drawing attention** — at Strain **3, 6 and 9**, a **Notice** event: an elite hunter pack (Enemy Design doc defines them) spawns on the arena edge and targets Taln directly. Placeholder pack sizes until that doc lands: 3 hunters at Strain 3, 5 at Strain 6, 9 at Strain 9. Hunters from the Strain 3 and 6 Notices die after 30 s if not killed; at Strain 9, the hunters persist until killed and Voidlight side-effect weights shift toward Burn and Misfire.

---

## 6. Taln: Health, Damage, Stance, Return

### 6.1 Core stats (base, before skills)

| Stat | Value |
|---|---|
| Max Health | 150 |
| Health regen | 0 (regen only from skills/perks) |
| Armor | 0 |
| Move speed | 6.0 m/s |
| Crit chance / multiplier | 5% / 1.5× |

### 6.2 Damage model

- **Mitigation:** `damage_taken = raw × 100 / (100 + Armor)` — diminishing returns, never immune.
- **Damage types:** **Kinetic** (Stoneward, Honorblade), **Void** (Toa'uma and all enemy Voidlight), **Blight** (Ashynite; reserved, backlogged). Enemies carry per-type resistance multipliers; Taln's Armor applies to all types.
- **Contact damage:** each enemy may damage Taln at most once per 0.75 s. After any hit, Taln has 0.2 s of global invulnerability (prevents swarm frame-stacking).
- **Knockback:** enemies have **Mass** (swarm 1, elite 4, miniboss 20, breaker ∞). Knockback distance = force ÷ Mass. Taln's knockback received is ignored while Anchored.

### 6.3 Stance: Anchored [PROPOSED — Pillar 2]

> **v1.4:** §6.3 and §6.4 move behind the Earthshaper Aspect. See §15 v1.4 #2.

- **Enter:** no movement input for **0.6 s**.
- **While Anchored:** +40 Armor; immune to knockback; Well-pool draw 4/s (§2.3); Stoneward skills may key off the state.
- **Exit:** any movement input or a Shoulder charge. Re-entering requires another 0.6 s, counted from when input stops or the charge ends.

### 6.4 Fracture — Braize punishes stillness

Art Direction: "stillness is punished visually before mechanically." Timeline for continuous stillness within a 3 m radius:

| Stationary time | Effect |
|---|---|
| 0–6 s | None |
| 6–9 s | Ground darkens and cracks around Taln (visual only) |
| 9 s + | **Fracture:** 3% max Health per second as Kinetic damage, rising 1% per further second, until Taln moves > 3 m |

The Fracture timer resets after Taln has been > 3 m from the spot for 3 s. Net rhythm: plant for ~6–9 s of Anchored benefit, then relocate.

### 6.5 Shoulder (base mobility) [PROPOSED]

> **v1.4:** still no base jump. Air time comes from the ground. See §15 v1.4 #3.

**No jump.** Taln is infantry; the ground is the game (Pillar 2). Base mobility is a heavy charge:

| Parameter | Value |
|---|---|
| Distance | 4.5 m over 0.25 s |
| Cooldown | 3.0 s |
| Effect | Knocks back swarm-Mass enemies in path (force 12); 0.25 s invulnerability during charge |
| Terrain | Walls hit within 60° of head-on stop the charge; shallower hits slide along the wall. Crosses gaps up to 1 m; over a wider gap the charge ends just past the edge and Taln falls in. Off a drop (no ground at the same level beyond the edge) the charge carries on through the air |
| End | Taln stops dead when the charge ends. Momentum carry is reserved for upgrades |

### 6.6 Return (death)

- **Trigger:** Health reaches 0.
- **Sequence:** fixed-timing Return beat per Art Direction (ash, reassemble, one breath). **4.5 s** first viewing; skippable to **1.5 s** thereafter. Enemies do not act during it.
- **On reform:** full Health; a **reform shockwave** kills swarm-tier enemies and knocks back elites within 9 m [NINE] (prevents instant re-death); **+300 Agony**; **Braize takes one third of held Investiture** (sinks to the Well); **pressure step:** spawn budget +9% for the rest of the station.
- **Position:** Taln reforms in place, unless in a hazard or out of bounds, then at the nearest safe navmesh point.
- **Ninth Return closes the cycle** (§1.3).

---

## 7. Movement and Camera

### 7.1 Character controller

| Parameter | Value |
|---|---|
| Collider | Capsule, height 2.0 m, radius 0.45 m |
| Move speed | 6.0 m/s |
| Acceleration / deceleration | 40 / 55 m/s² (≈0.15 s to full speed; weighty but responsive) |
| Turn rate | 720°/s, faces movement direction; upper body faces aim during Surge casts |
| Max slope | 40° |
| Step height | 0.35 m |
| Gravity | 20 m/s² (ledge drops only; no jump) |
| Movement frame | Camera-relative on the ground plane |

Swarm speeds are set relative to Taln (§8.2) so kiting is always possible without Shoulder, but not comfortable.

### 7.2 Camera [PROPOSED]

Third-person, high and far enough to read the swarm (Megabonk readability reference, Art Direction).

| Parameter | Value |
|---|---|
| Rig | SpringArm3D on a yaw pivot following Taln |
| Default distance | 10 m |
| Default pitch | −40° |
| Pitch range | −25° to −65° |
| Zoom range | 7–14 m (player setting) |
| FOV | 70° vertical |
| Follow | Position lerp, 12/s; no lag on yaw |
| Orbit | Mouse / right stick, 180°/s at full stick; free 360° yaw |
| Collision | Spring arm margin 0.3 m; geometry between camera and Taln fades to 30% opacity instead of pulling the camera in (keeps swarm framing stable) |
| Shake | Trauma model (0–1, decays 1.5/s; offset ∝ trauma²); global scale in settings. Juice pass (Phase 6) owns values |

**Per-Aspect profiles** (v1.9 #1–#5). Blank cells keep the table above.

| Profile | Aspects | Distance | Pitch | Zoom | FOV | Mode |
|---|---|---|---|---|---|---|
| Default | Unaspected | | | | | Follow |
| Overhead | Earthshaper | 14 m | −60° (−70° to −45°) | 10–18 m | 65° | Free cursor; structures place at it |
| Lock | Doomhunter (Shade, Bastion) | | | | | Lock a commander (30 m), frame both |
| Follower | Meteor | | | | | Yaw eases behind speed past 7 m/s; pull-out; landing lead |
| Observer | Plaguebringer | 13 m | −45° (−65° to −30°) | 9–18 m | 72° | Framing only |

### 7.3 Aiming

- **Weapons** auto-target (nearest, or per-weapon rule).
- **Surges:** one scheme for both KB+M and gamepad: camera-forward projected on the ground with a **30° soft-lock cone** to the densest cluster within the Surge's range. While a Surge is ready, a ground reticle shows its area.
- **Per Aspect (v1.9 #2, #3):** with the Earthshaper's free cursor, Surges aim at the cursor and placed things go there; under the Doomhunter's lock, Surges aim at the locked commander.

---

## 8. Enemies — scaling and spawning (system level only)

Roster, families and attack patterns belong to the Enemy Design doc. This section defines the numbers the spawner and the stat system need.

### 8.1 Tiers

| Tier | Base HP | Base contact dmg | Speed (m/s) | Simulation (§11) |
|---|---|---|---|---|
| Swarm | 12 | 6 | 3.2–4.6 | SwarmServer (data, C++) |
| Elite | 120 | 14 | 3.0–5.0 | SwarmServer, flagged |
| Miniboss | 2,500 | 20 + attacks | 2.5–4.0 | Scene nodes (GDScript) |
| Breaker | 9,000 | attacks | varies | Scene nodes (GDScript) |

### 8.2 Scaling

- **HP multiplier:** `(1 + 0.12 × w) × S_s`, with w = wave index 0–8 and **S = 1.0 / 2.2 / 4.5** by station.
- **Damage multiplier:** `(1 + 0.05 × w) × D_s`, **D = 1.0 / 1.5 / 2.1**.
- Overstay continues w past 8 at the same slopes.
- Top swarm speed never exceeds 80% of Taln's current move speed.

### 8.3 Balancing target: time-to-kill, not DPS

Weapon numbers are set in content docs, but they are tuned against these targets for a median build at each point:

| Target | Station 1 W1 | Station 1 W9 | Station 3 W9 |
|---|---|---|---|
| Swarm TTK (single target, primary weapon) | 0.4 s | 0.5 s | 0.6 s |
| Elite TTK | 3 s | 3.5 s | 4 s |
| Miniboss TTK | — | 40 s | 45 s |
| Breaker TTK | 90–150 s at station end | | |

Flat TTK across a cycle is the contract: power growth should roughly match enemy scaling, with the felt escalation coming from **density**, not bullet-sponge enemies.

### 8.4 Spawn budget

- Each enemy type has a **cost** (swarm 1, elite 9 [NINE]).
- **Budget per second:** `B = B0 × (1 + 0.15 × w) × P_s × (1.09 ^ returns_this_station)`, with **B0 = 2.0**, **P = 1.0 / 1.6 / 2.2** by station.
- Spawns occur on a ring 18–26 m from Taln, outside camera frustum where possible, never inside walls or hazards.
- **Alive cap:** 400 swarm-tier (prototype target); stretch 800 (§12). When at cap, budget accumulates up to 5 s of spending, then is discarded.

---

## 9. Meta-Progression hooks (provisional — Phase 4 owns the final curve)

- **Banked Agony** is the only meta currency [DD].
- **Cap raise cost:** raising a skill's cap from c to c + 1 costs **c − 1 points**. Standard skill 3 → 9: 2 + 3 + 4 + 5 + 6 + 7 = **27 points** [NINE]. Heraldic skill 2 → 9: 28.
- **Expected banking:** 0–9 per cycle; median ~5 (players will Welcome some fills).
- **Open for Phase 4:** total time-to-full-caps target (depends on pool size); whether unlocking new skills into the pool costs Agony; Special Room variant unlock costs.

---

## 10. Nine-centricity ledger

Narrative Bible decision 4 says to carry nine wherever the spec can hold it. Carried here:

| Place | Status |
|---|---|
| Nine stations; nine breakers | Strong — structural |
| Agony meter in ninths; catalyst costs in ninths | Strong — core math |
| Nine Returns close a cycle | Strong — defines the run end |
| Nine Special Rooms per cycle (3 × 3) | Strong — falls out of structure |
| Skill cap max 9; 27-point cap cost | Medium |
| Nine waves per station | **Weak — first to drop** if pacing tuning fights it |
| Nine skill slots | **Weak — second to drop** if the small pool makes nine feel empty |
| 9% level heal, 9% Return pressure, 9 m shockwave, 9 elite cost, ≥9 enemies for Pressed | Cosmetic — tune freely |

The player should notice the counting eventually; the spec should never force a bad number to preserve it.

---

## 11. Technical Architecture

### 11.1 Engine and language [PROPOSED]

> **v1.55:** the pinned version is Godot 4.8. See §15 v1.55.

> **v1.4:** the flow field becomes a window that follows Taln, and the swarm's target becomes a known position. See §15 v1.4 #5–6.

- **Godot 4.8** (4.7.2 until v1.55). Pin the exact version in the repo; upgrade only between milestones.
- **Renderer:** Forward+ (clustered lighting; required by the light budget in §12).
- **GDScript** for everything whose design is still moving: game flow, run/station state, Agony and Investiture logic, Welcome/Catalyze state machine, skills, minibosses, breakers, UI.
- **C++ via GDExtension (godot-cpp)** for things whose design is settled and whose cost scales with entity count:
  1. **SwarmServer** — swarm and elite simulation as data (struct-of-arrays), not nodes: steering, separation, spatial hash, flow-field following, contact-damage queries, death events, mote spawning.
  2. **Projectile/hit resolution** — weapon projectiles and area queries against the SwarmServer spatial hash.
  3. **Flow field** — per-station navigation field toward Taln, rebuilt locally when Cohesion edits terrain.
  4. Later, if profiling demands: Cohesion terrain edits (heightfield modification + collision rebuild).
- **Rule:** nothing goes to C++ until its GDScript interface exists and is stable, except SwarmServer, which is known from day one to need it. C++ is for throughput, not for design iteration.

### 11.2 Why this boundary changes system design (why this section belongs here)

Because swarm enemies are **rows in arrays, not scene nodes**:
- Swarm enemies cannot have per-instance scripts. Behavior is parameterized: a swarm type is a data record (speed, HP, Mass, steering weights, contact damage, family, behavior enum).
- Swarm rendering is **MultiMeshInstance3D with vertex-shader animation** (matches Art Direction technical constraints: instanced, shared material, shader animation).
- Swarm collision with Taln and projectiles is **distance queries in the spatial hash**, not physics bodies.
- Anything with bespoke behavior (minibosses, breakers, Notice hunters if they get unique AI) is a normal scene with GDScript and physics.

### 11.3 Signals and API between layers

SwarmServer exposes a narrow API to GDScript: `spawn(type_id, position)`, `apply_damage_in_radius(...)`, `apply_damage_in_cone(...)`, `query_count_in_radius(...)`, `apply_impulse_in_radius(...)`, plus signals `enemy_died(type_id, position)` and `taln_contacted(damage, type)`. Everything else (Agony, Investiture, loot) reacts to those signals in GDScript.

### 11.4 Data records systems depend on

Authored as Godot `Resource` files (`.tres`). The Content Pipeline doc owns the full format; these fields are required by systems in this spec:

- **Skill:** `id`, `kind` (Weapon/Surge/Perk), `tree` (Stoneward/Herald/Ashynite), `tags[]`, `investiture_cost` (Surges), `routing` (Toa'uma / Blade-eligible / Voidlight-only), `level_params[1..9]`, `catalyst_tier` (none/Lesser/Greater/Grand).
- **Modifier:** `id`, `target_tags[]`, `effects[]`, `catalyst_tier`.
- **Swarm type:** `id`, `family` (one of nine), `hp`, `contact_damage`, `speed`, `mass`, `resist{Kinetic,Void,Blight}`, `spawn_cost`, `behavior`.

### 11.5 Persistence

Meta state (banked points, per-skill caps, unlocks, lore flags) saved to `user://` as versioned JSON with a schema version field. Each cycle has a **seed** that drives station selection, Special Room draws and side-effect rolls, logged for bug reports.

---

## 12. Performance and Light Budgets

Target hardware (provisional): mid-range desktop GPU (GTX 1660 / RX 6600 class), 60 fps at 1080p.

| Budget | Value |
|---|---|
| Swarm-tier alive | 400 at 60 fps (prototype gate); 800 stretch |
| Physics tick | 60 Hz; SwarmServer steps at 30 Hz with render interpolation |
| Dynamic lights, non-shadow (OmniLight3D/SpotLight3D) | ≤ 32 visible |
| Shadow-casting lights | ≤ 2 (Taln's own light; one breaker/hazard source) |
| Swarm enemies as lights | **Never.** Enemy eyes and Voidlight are emissive + glow post-process only |
| Well pools / Taln cracks / gem / Honorblade | One light each, counted against the 32 |
| Decals (telegraphs, stains) | ≤ 64 visible |
| Draw calls | Swarm: one MultiMesh per swarm type visible |

No directional light exists in any scene (Art Direction v1.1).

---

## 13. Prototype Build Order (Phase 2 features against this spec)

> **v1.4:** steps 1–7 are done (P2-01 to P2-08). The playstyle graybox order is in §15 v1.4 #9.

1. **Gray-box arena:** one flat-plus-ramps station, heightfield ground, three Well pools. Camera and controller (§7), Anchored and Fracture (§6.3–6.4), Shoulder (§6.5).
2. **SwarmServer v0 (C++):** one swarm type, seek + separation, spatial hash, MultiMesh rendering, contact damage (§6.2), alive cap (§8.4).
3. **One Weapon + one Stoneward Surge** routed through Toa'uma with Strain (§5). Suggested prototype Surge: a Cohesion ground-cone that roots swarm for 2 s and deals Kinetic damage — tests "control the ground under the swarm" without terrain deformation.
4. **Investiture loop:** motes, pickup, ambient Well, pools, Invest/level-up with C(n) (§2).
5. **Agony meter + Welcome prompt** with a stub catalyst (Lesser) that only flashes the screen (§3–4).
6. **Return** sequence and ninth-Return close (§6.6, §1.3).
7. **Telemetry:** kill rate/min, Investiture income by source, level-up times, Agony fills and choices, Returns, Strain curve. The go/no-go gate is judged partly on these numbers.

---

## 14. Decisions Log

All twelve approved 2026-09-25 as recommended.

| # | Decision | Ruling | Where |
|---|---|---|---|
| 1 | Cycle structure | 3 of 9 stations per cycle, one per tier | §1.1 |
| 2 | Cycle end | Held or Closed (ninth Return); no fail state, no win/lose framing | §1.3 |
| 3 | Leveling trigger | Player-triggered (Invest), not automatic | §2.4 |
| 4 | Skill slots | Nine, no per-tree limit; revisit when pool size is known | §2.5 |
| 5 | Welcome/Catalyze timing | 0.1× time dilation; full-pause accessibility option | §3.4 |
| 6 | Unspent ninths on Catalyze | Discarded | §3.4 |
| 7 | Catalysis unlock | On first banked Agony point | §4.2 |
| 8 | Honorblade routing | Removes Strain from Cohesion/Tension Surges; Voidlight skills always route through Toa'uma | §5.1 |
| 9 | Mobility | No jump; Shoulder is base mobility. v1.4: stands; air time comes only from the ground (Design Doc v2.0 Pillar 2) | §6.5 |
| 10 | Stance rhythm | Anchored bonus + Fracture punishment | §6.3–6.4 |
| 11 | Heraldic cost-reduction skill name | "Bearer of Agonies" as working name; final name open for Content List | §4.4 |
| 12 | Tech stack | Godot 4.8 (4.7.x until v1.55), Forward+, GDScript + C++ (GDExtension) boundary as specified | §11 |

---

## 15. Revisions

### v1.1 — 2026-09-26 (from the P2-01 gray-box playtest)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Shoulder no longer stops at every edge: off a drop it carries on through the air; over a gap wider than 1 m it ends just past the edge and Taln falls in. Gaps up to 1 m are still crossed | §6.5 | Taln should use the environment to fling himself around |
| 2 | Shoulder stops only at walls hit within 60° of head-on (`shoulder_wall_stop_angle_deg`); shallower hits slide along the wall | §6.5 | A little sliding reads better than dead stops on glancing contact |
| 3 | Clarified: the charge stops dead when it ends. Momentum carry is an upgrade surface, not base behavior | §6.5 | Movement feel is meant to be a build-defining axis |
| 4 | Anchored also ends on a Shoulder charge; its 0.6 s timer restarts when the charge ends | §6.3 | Came from the P2-01 handoff; accepted in playtest |
| 5 | Clarified: Fracture damage lands in once-per-second pulses (3% at 9 s, then +1% each pulse) rather than continuously. Base behavior; expected to be modified by upgrades | §6.4 | Keeps damage events and Health signals readable |

### v1.2 — 2026-09-26 (P2-03 step 0)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Surge aiming is unified for both inputs: camera-forward on the ground plane with a 30° soft-lock cone toward the densest cluster in range. A ground reticle shows the Surge's area while it's ready | §7.3 | The camera captures the mouse (P2-01), so there's no cursor ground-point to aim at |
| 2 | Draw can't Misfire or Echo; those results are rerolled. An Overcharged Draw grants double Investiture | §5.3 | Those side effects only make sense for Surges |
| 3 | Notice pack sizes are placeholders: 3 hunters at Strain 3, 5 at Strain 6, 9 at Strain 9. The Enemy Design doc replaces them | §5.3 | Notice needs a pack size to spawn before the Enemy Design doc exists |
| 4 | Clarified: Misfire turns the Surge within ±45° of its aim, a 90° cone | §5.3 | "Within 90° of aim" could be read as ±90° |
| 5 | Hunters from the Strain 3 and 6 Notices die after 30 s if not killed (not a kill: no kill rewards). Strain 9 hunters still persist until killed | §5.3 | The spec said only Strain 9 hunters persist, without saying when the others go. 30 s is about 6 s to close from 26 m plus ~24 s of hunting, and shorter than a wave, so packs rarely stack |

### v1.3 — 2026-09-26 (P2-04 to P2-08)

Rows marked **(ruled)** restate design rulings given in the P2-04–P2-08 handoff; the rest are clarifications made while building.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **(ruled)** Flow field: a Dijkstra field over the station ground's cells toward Taln's cell, 8 neighbors, no diagonal corner-cutting past closed cells. Rebuilds when Taln changes cell, at most 10 Hz (`flow_rebuild_interval`), and on every ground change. Enemies follow it; within 3 m of Taln (`flow_direct_range`), or with a clear grid line of sight to his cell, they seek directly; where his cell can't be reached they seek directly. Notice hunters follow it too; rooted enemies ignore it | §11.1 | The spec named the field but not its rules; the P2-04 handoff set them |
| 2 | Clarified: "rebuilt locally when Cohesion edits terrain" is met by a full rebuild on every ground change. A full 128×128 rebuild costs ~0.6 ms in the unoptimized dev build; a Dijkstra field can't be patched locally anyway, since one edit can change distances anywhere. Rebuilds run on a physics tick with no simulation step, so the two costs never share a tick | §11.1 | The handoff's full rebuild and the spec's "locally" read as a conflict; they aren't, once "locally" means in place at runtime |
| 3 | Clarified: the 3 m direct-seek range is measured along the field (path distance), not in a straight line. A closed cell Taln stands on still seeds the field | §11.1 | Straight-line, an enemy at the foot of a cliff Taln stands on is "within 3 m" and would seek into the cliff; along the field it walks to a ramp. Path distance is never shorter than straight-line, so this only removes direct seeks that can't work |
| 4 | **(ruled)** A station context holds `station_index`; v = 1 / 2 / 3 by index (tuning). Every §2.3 income source is multiplied by v, **including Draw** (the table's ×v applies to it). The debug grant isn't | §2.2, §2.3 | Handoff P2-05 |
| 5 | **(ruled)** `enemy_died` gains a third argument, `rewarded`. Deaths that aren't kills (a Notice hunter's time running out; later the Return shockwave) are `rewarded = false`: they drop nothing and don't count as kills. The swarm type record gains `investiture_drop` (swarm 1, Notice hunter 9, one large mote) and a `tier` (Swarm / Elite) so elite motes count as elite income | §11.3, §11.4, §2.3 | Handoff P2-05; `tier` so income by source can tell §2.3's swarm and elite kills apart |
| 6 | Clarified motes: they live in C++ (MoteServer, beside SwarmServer, per §11.1). Pickup is measured from a point 1 m above Taln's feet to the mote, which hovers 0.35 m up; a mote that has started flying keeps flying until collected, even if Taln moves out of range; one left 30 s sinks and fades over 1 s and can't be collected while sinking. v is applied when a mote is collected | §2.3, §11.1 | "Fly to Taln once inside" needed a rule for Taln leaving the radius; heights were unstated |
| 7 | Clarified: the ambient Well pays only while the spawner is running a wave (not while it's paused, and not in the between-station lull; §2.3 names waves and overstay only) | §2.3 | The P2-07 stand-in cycle adds a lull the spec's table doesn't mention |
| 8 | **(ruled)** Pools: 3 active; 4/s while Anchored inside, 1/s inside otherwise; each holds 90; the disc shrinks and dims as it drains; a drained pool reappears 20 s later at a random spot whose 3 m disc is fully unblocked, ≥ 12 m from Taln and ≥ 15 m from the other pools. Clarified: capacity counts base Investiture, so a pool pays 90 × v and lasts 22.5 s Anchored at any station; the disc's cells must also sit within 0.2 m of each other (a pool is flat); the 3 m trigger stays full size while the disc shrinks | §2.3 | Handoff P2-05; capacity in paid units would drain three times faster in station 3 |
| 9 | **(ruled)** Leveling: Invest is Tab / gamepad Back; with C(n) held the game pauses fully and offers up to 3 owned skills below cap, drawn without replacement with weight 1 / current level; pick with 1–3, a click, or D-pad and A; a pick spends C(n), advances n, levels the skill and heals 9%; with every owned skill capped the only option is Consolidate (C(n), n + 1, heal 25%). Clarified: Invest again closes the menu without spending; picks in the first 0.2 s (real time) are ignored so a key held from play can't pick; A confirms through Godot's built-in `ui_accept` in paused menus only, so the game's action table still leaves A unbound | §2.4 | Handoff P2-05; the spec didn't say whether the menu can be backed out of |
| 10 | **(ruled)** A cycle starts with 0 Investiture (`debug_start_investiture` = 0); Ctrl+4 still grants 100 | §2.1, §2.4 | Handoff P2-05 |
| 11 | **(ruled)** Breaking Stroke and Settle are defined to level 9 by continuing each parameter's L2→L3 step, as placeholders: Stroke's interval floors at 0.5 s, Settle's cone caps at 120°. A cap beyond a skill's defined levels clamps to them with a warning | §2.5 | Handoff P2-05; caps can reach 9, the P2-03 tables stopped at 3 |
| 12 | **(ruled)** Meta state is an autoload persisted to `user://meta.json` with `schema_version: 1`: per-skill caps (starting 3; Bearer of Agonies 2), banked Agony, `catalysis_unlocked`, `return_seen`; saved on every change. Clarified: it also keeps `banked_total` (every point ever banked) for the between-run screen's "in total" | §9, §11.5 | Handoff P2-05 |
| 13 | **(ruled)** Voidlight Burn ignores invulnerability (`Health.damage(..., ignore_invulnerability)`) | §5.3, §6.2 | A Shoulder or post-hit invulnerability window could otherwise cancel Burn's cost |
| 14 | Clarified Agony gain: the damage gain counts every source after mitigation (Burn and Fracture included), and only the Health actually lost (a killing blow's overkill doesn't count); gain is suspended during Special Rooms (none exist yet), the Invest pause, the Welcome/Catalyze windows and the Return sequence; the breaker gain is a hook until breakers exist | §3.2 | The spec's list named Special Rooms, the Invest pause and the Return; the windows follow from §3.3's lock |
| 15 | **(ruled)** Bearer of Agonies: Herald Perk, innate (no slot), level 1 each cycle, cap from meta state (starting 2), offered at Invest like any skill; its §4.4 cost table lives in its `.tres` | §4.4, §2.5 | Handoff P2-06 |
| 16 | **(ruled)** Placeholder Cataclysms, magnitudes in the skills' `.tres`: Settle (Lesser) 360° within 9 m, 40 Kinetic, root 3 s; Breaking Stroke (Greater) within 9 m, 80 Kinetic, knockback force 12. Pulled forward from §13 step 5's flash-only stub so the gate can judge the Welcome/Bank choice (roadmap). Their visuals fade within 0.6 s so they never hide telegraphs for more than a moment | §4, §13 | Handoff P2-06; Art Direction VFX rule |
| 17 | **(ruled)** Welcome/Catalyze: 0.1× time with windows in real time (prompt 6 s, Catalyze 9 s), or a full pause with `catalyze_full_pause` (off by default); the mouse is free during both; Welcome = 1 / pad A / click, Bank = 2 / pad B / click, timeout banks; commit by holding the mouse on a catalyst's icon for 0.6 s real time, or D-pad focus and hold A; Release = R / pad Y / click; Catalyze also fires by itself when nothing uncommitted still fits the budget | §3.4 | Handoff P2-06 |
| 18 | Decided on ambiguity, **for confirmation at the Phase 2 gate**: a Catalyze window that runs out with something committed fires it (the spec covers only running out with nothing committed, which banks). During both windows Taln can still walk but can't Shoulder, cast or Draw, and Invest is shut. An A press that Welcomed doesn't also commit: A has to come up first. "Real time" is unscaled frame time, so headless runs behave like played ones | §3.4 | Committing is a clear intent to fire; walking keeps agency in the slow-down while the choice keys stay unambiguous (pad B is also Shoulder, clicks also cast) |
| 19 | **(ruled)** Phase 2 stand-in cycle: three consecutive nine-wave stations on the gray-box map; `station_index` advances 0 → 1 → 2, taking v, S, D and P with it; between stations a 15 s lull with the spawner at 15% of the wave-9 budget; after station 3's ninth wave the cycle ends Held. **Replaced when real stations, Special Rooms and breakers exist** | §1.1–1.3 | Handoff P2-07: the gate needs the whole loop before those exist |
| 20 | **(ruled)** A CycleDirector (autoload) owns the cycle's seed, logs it, and seeds every random stream in the station from it (spawner, swarm, Toa'uma, motes, pools, leveling); it counts Returns (0–9) and the cycle's stats, and a cycle starts with every in-run value reset (Investiture 0, skills level 1, n = 0, Strain 0 with Notices re-armed, Agony 0, Returns 0, wave 0, station 0, Fracture cleared) | §1.3, §11.5 | Handoff P2-07 |
| 21 | **(ruled)** The Return replaces the P2-01 Health refill. It lasts 4.5 s the first time ever (`return_seen`); after that any press skips it once 1.5 s have passed. During it the swarm is frozen (no movement or contact damage; it still draws), and so are the spawner, Agony, Investiture income, motes, the Well and Fracture. On reform: full Health; `kill_in_radius` kills swarm-tier enemies (mass ≤ 1) within 9 m, unrewarded, and the heavier ones take knockback force 12; +300 Agony (a fill opens the prompt once control is back); Braize takes a third of held Investiture; `returns_this_station` rises (spawn pressure); Taln reforms in place, or at the nearest open cell if his cell is closed or off the ground. The ninth Return has no reform: the cycle ends Closed | §6.6, §1.3 | Handoff P2-07; "nearest safe navmesh point" is the nearest open ground cell here |
| 22 | Decided on ambiguity, **for confirmation at the Phase 2 gate**: during the Return Taln is invulnerable and can't move or act (his skills stop); the world stops at once rather than first slowing (the handoff also asks for it frozen, and §6.6 says enemies don't act); a Welcome or Catalyze window open when he dies banks the point, even with catalysts committed; a killing blow that fills the meter holds its prompt until he reforms; he reforms with a fresh Fracture timer. Placeholder beat: the body sinks into ash-dark, the screen drains to black and lifts as he reassembles | §6.6 | "Time slows" (Art Direction) and "frozen" (handoff) pull opposite ways; firing Cataclysms from a corpse, or reforming into an escalated Fracture, would read wrong |
| 23 | **(ruled)** The between-run screen states Held or Closed plainly, the cycle's time, kills, Returns, fills Welcomed vs Banked, and Agony banked this cycle and in total; banked Agony raises caps there at c − 1 points per step for Breaking Stroke, Settle and Bearer of Agonies; "Begin the next cycle" loads the station again with a new seed. Placeholder dark panel, framed later as Taln's memory | §1.3, §9 | Handoff P2-07 |
| 24 | **(ruled)** Telemetry: a TelemetryRecorder (autoload) writes each cycle as JSON Lines to `user://telemetry/cycle_<timestamp>_<seed>.jsonl`: kills (with `rewarded`), Investiture income by source and spends, level-ups (time, n, choice), Agony fills (choice, committed catalysts), Returns, Strain changes, Notices, side effects, wave and station changes; a snapshot every 10 s (alive, kill rate, held Investiture, Health, Agony, Strain) and a summary line at cycle end. `tools/telemetry_report.gd` prints kill rate per wave, income by source per station, the level-up timeline beside the C(n) prediction, fills per station and the choice split, Returns and the Strain curve | §13 step 7 | Handoff P2-08 |
| 25 | Telemetry details. Clarified: every line carries `t`, seconds of game time into the cycle (pauses excluded); income is summed per second by source and stamped with its station (flushed at every wave, lull and station change) rather than logged per mote or per frame; Strain is logged when it changes; a Return logs its reform; a fill logs what was committed as well as what fired; a cycle freed before its end gets an `abandoned` line; check scripts record nothing unless a check turns it on. Report: kill rates are per minute of running waves (Return freezes and lulls left out); station averages are over the cycles that reached that station. Decided on ambiguity, **for confirmation at the Phase 2 gate**: the "C(n) prediction" anchors each station at its logged start and spreads §2.4's net leveling income for that station evenly over its nine waves, spending it on C(0), C(1), … in turn; that net includes miniboss and breaker income the stand-in doesn't have, so the prediction runs early | §13 step 7 | Per-frame income (ambient, pools) would swamp the file; the spec gives a pacing table, not a timeline |

### v1.4 — 2026-10-17 (Phase 2 gate playtest → Design Doc v2.0 draft)

Rows marked **(ruled)** restate the project owner's rulings of 2026-10-17 (Design Doc v2.0). The rest are proposals for the playstyle grayboxes to test. Their numbers are set in the milestone that builds them and logged as later revisions. Nothing here changes built behavior until that milestone lands.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **(ruled)** **Aspects.** Chosen between cycles. An Aspect sets the starting Weapon and Surge and grants an Aspect passive that takes no slot. In-run picks can drift a run toward hybrids. Four Aspects: Earthshaper, Meteor, Doomhunter, Plaguebringer | §2.5 | Design Doc v2.0 §10: the gate loop is one playstyle, not the base loop |
| 2 | **(ruled)** Anchored (§6.3: its Armor bonus, knockback immunity and the 4/s Anchored pool rate) and Fracture (§6.4) move behind the **Earthshaper** Aspect. Without it, Taln never Anchors or Fractures, and Well pools pay the unanchored 1/s. Pools stay as map features for every Aspect | §6.3, §6.4, §2.3 | Plant / hold / relocate is Earthshaper's loop. Fracture would tax stealth waiting (Plaguebringer) and constant motion (Meteor) for no reason |
| 3 | **(ruled)** Decision 9 stands: base Taln has no jump. Air time comes only from the ground: launch terrain (catapults, Tension-stiffened ramps), Cohesion pillars, and Shoulder off a drop (already built, v1.1 #1). Landing damage scaled by fall speed and height belongs to the Meteor Aspect; its numbers are set in P2-12 | §6.5 | Design Doc v2.0 Pillar 2, "the ground is the weapon" |
| 4 | **(ruled)** **One persistent map.** The nine stations are the nine regions of one hand-built, interconnected Braize, grouped into three tiers by depth, the same every cycle. Routes between regions pass **gates** that open through meta-progression. [PROPOSED] A cycle drops Taln at a Tier I entry and crosses **one region per tier**, chosen by route (still three of nine, still nine Special Rooms). v = 1 / 2 / 3 and S, D, P follow the region's tier. Inside a region, a **difficulty clock** replaces the nine timed waves: it advances w one step per wave length (45 s), so §8.2 and §8.4 carry over unchanged. Special Rooms are placed in the region. The breaker is found and player-triggered, and its fall opens the routes onward. Held = the Tier III breaker falls and Taln leaves; Closed is unchanged. Staying past a breaker is overstay (§1.2). Region size, gate rules and session fit are open until P2-10 | §1.1–1.3, §10 | Design Doc v2.0 §4–5. Nine waves were already first to drop (§10); the clock keeps the scaling math |
| 5 | [PROPOSED] **Windowed flow field.** The field covers a window of cells (start: 128 × 128, today's whole station) that recenters on Taln when he comes within a margin of its edge. A recenter is a full rebuild, as in v1.3 #2. Spawns stay inside the window. A swarm enemy outside it seeks directly, and one beyond a despawn distance is removed unrewarded | §11.1, §8.4 | A 512 m map has ~16× the cells of today's 0.6 ms field, and the swarm only ever lives near Taln (spawn ring 18–26 m) |
| 6 | [PROPOSED] **Awareness.** SwarmServer's flow target becomes a **known position** set from GDScript instead of Taln's node. An Awareness system (GDScript) updates it from sightings (spotters with line of sight to Taln) and noise (Toa'uma use, kills, landings), and lets it go stale when nothing reports. Until P2-13 lands, the known position is Taln's every tick, so behavior is unchanged | §11.3, §5.3 | Doomhunter's stealth approach and Plaguebringer need enemies that can lose Taln. Toa'uma's Notice already models "drawing attention" |
| 7 | [PROPOSED] **Commanders.** A swarm-type flag for elites and minibosses that buff swarm within an aura (speed, damage, resist; numbers in P2-13) and act as spotters for Awareness (#6) | §8.1, §11.4 | Design Doc v2.0 §10, Doomhunter |
| 8 | **(ruled)** The **Ashynite disease core** is in scope: Blight damage (§6.2, reserved until now), seeding, spread by swarm density, and infected enemies that are buffed until the disease takes them. The rest of the Ashynite tree stays backlogged. [PROPOSED] Spread runs in SwarmServer over its spatial hash, as per-enemy infection data. Plaguebringer's full-map play presses on the 400 alive cap, so §12's 800 stretch becomes a P2-15 target | §0, §6.2, §11.1, §12 | Design Doc v2.0 §9, §10 |
| 9 | [PROPOSED] **Graybox build order** (replaces §13 for Phase 2): P2-10 shared base slice (2–3 regions, one gate stub, windowed field, difficulty clock, Aspect scaffold, Anchored/Fracture behind an Aspect flag) → P2-11 Earthshaper → P2-12 Meteor → P2-13 Awareness + commanders (shared) → P2-14 Doomhunter → P2-15 Ashynite disease core + Plaguebringer → P2-16 boons. Each playstyle is built on its own branch off the shared base and kept, reworked or cut on its own playtest | §13 | Roadmap Phase 2 rows |
| 10 | **(ruled)** **Boons** are Sja-Anat's residue, not contact (Narrative Bible §4.5): offers of **one of three**, each tagged with its source (Toa'uma or the culture), given in Special Rooms and after some encounters. [PROPOSED] A boon takes no skill slot and ends with the cycle. Whether boons level is open until P2-16 | §2.5 | Design Doc v2.0 §11 |
| 11 | [PROPOSED] **New records.** `AspectDef`: `id`, `starting_weapon`, `starting_surge`, `passive`, `flags` (e.g. `anchored`, `fracture`), `tags[]`. `BoonDef`: `id`, `source` (Toa'uma / culture), `tags[]`, `effects[]`, `bane` (culture boons). `Region`: `id`, `tier`, `station_value`, `gates[]`. `Gate`: `id`, `kind`, `unlock` (meta condition), `links` (two regions). The swarm type gains `commander` (aura radius, buff, spotter). Meta state gains `opened_gates[]` and `aspects_unlocked[]` | §11.4, §11.5 | The fields the systems in #1–#10 depend on |
| 12 | Clarified: `StationGround` keeps one walkable surface per cell (the top one). Graybox regions stay within that: ledges, drops and ramps, no paths under paths. True multi-level ground is an open question (Design Doc v2.0 §8) | §11.1 | Persistent-map verticality would otherwise outrun the ground model silently |
| 13 | Editorial: removed a duplicated, headerless copy of the decisions table that followed §14 | §14 | Stray paste from v1.0 |

### v1.5 — 2026-10-17 (P2-10, the Braize slice)

Rows marked **(ruled)** restate the project owner's P2-10 rulings; the rest are clarifications made while building.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **(ruled)** **Breaker stand-in: a siege at the site.** Each region's breaker site is a tall beacon (emissive and unfogged, no light) with a 4.5 m trigger ring. Walking in starts a 60 s siege at 2× spawn budget, with a 9-hunter Notice-type pack that expires after 90 s if not killed. Breaker Agony gain (§3.2) runs during the siege. When the siege ends the breaker falls: 270 × v breaker income (§2.3), auto-collected, logged as source `breaker`. The siege clock holds while the Return freezes the world. Numbers in `region_tuning.tres`. **Replaced when real breakers exist** | §1.2, §2.3, §3.2 | No breakers exist yet. The cycle needs one per region to pace the tiers |
| 2 | **(ruled)** **Exits are sealed until the region's breaker falls.** Seals are barriers in the ridges' passages; the swarm treats them as walls. When the breaker falls they drop and the ground under them is resampled. The gated route needs both its seal and its gate open | §1.2 (v1.4 #4) | Keeps tier pacing: no walking past a breaker |
| 3 | **(ruled)** **The gate opens with banked Agony** on the between-run screen (stub cost 3 points, competing with cap raises) and stays open every later cycle. MetaState gains `aspect` and `opened_gates`. They're optional keys, so `schema_version` stays 1 and older files still load | §9, §11.5 (v1.4 #11) | Design Doc v2.0 §8 left the gate condition open. This is the stub to play against |
| 4 | **(ruled)** **Aspects in the slice: Earthshaper and Unaspected.** Both start with Breaking Stroke and Settle. Earthshaper has Anchored and Fracture; Unaspected has neither. The between-run screen picks the next cycle's Aspect (default Earthshaper). Starting skills move from `loadout_tuning` to the Aspect | §2.5 (v1.4 #1–2) | Lets the shared spine be played on the big map without Earthshaper's rhythm, and proves the pick works. P2-11 builds the real Earthshaper |
| 5 | Clarified: the flow window is 128 × 128 cells, recentering when Taln is within 24 cells of an inner edge. It's clamped onto the ground, so at the ground's edge it doesn't move. A recenter rebuilds on a tick with no simulation step, like any rebuild. On a ground no larger than the window (the 128 m gray-box station) the window is the whole ground, as before. Swarm-tier enemies beyond 70 m (XZ) of Taln are removed unrewarded; elites never are | §11.1 (v1.4 #5) | The numbers v1.4 left open. A full rebuild of the window costs ~0.4 ms in the dev build |
| 6 | Clarified: **the slice's layout.** 256 m, three regions stacked by depth: The Shelf (Tier I, the entry, south), Ninefold Descent (II) and Where He Kept the Count (III, north). They're split by 4 m ridges with 8 m passages: one from I to II; from II to III, an open route far west and a gated shortcut by the Tier II site (~115 m against ~300 m from the Tier II site to the Tier III site). The ground model's one-surface-per-cell rule (v1.4 #12) holds: plateaus, ledges, ramps and walls only. Generated by `tools/build_braize_slice.gd` | §1.1 (v1.4 #4) | "2–3 connected regions with one gate" needed a concrete shape |
| 7 | Clarified: **region flow.** A region's tier sets the station index (v, S, D, P). The clock (w) restarts at 0 on entering a deeper region and rises with no last wave (overstay slopes, §8.2). Walking back into a shallower region keeps the deeper tier. After a breaker falls the spawner runs a lull (15% budget at the current w) until Taln enters the next tier. Spawns and new Well-pool spots stay inside the region Taln stands in, and pools within 60 m of him (`max_distance_taln`). On entering a region every pool moves into it, refilled. The Tier III breaker falling ends the cycle Held at once (the stand-in has no "leaves") | §1.2, §2.3, §8.4 (v1.4 #4) | A big map needs spawns and pools to follow Taln. The seals already keep him in the region |
| 8 | Clarified: cycles load the slice (`cycle_tuning.station_scene`), and it's the main scene. The 128 m gray-box station stays for the P2-01 to P2-08 checks and the economy bot, unchanged | §13 | Keeps the earlier checks and the bot's baselines valid |
| 9 | Clarified: telemetry logs `region` (entered), `siege` and `breaker_fell` events with the region's id and tier, and the cycle header names the `map`. The report prints each region's entry, siege and breaker times | §13 step 7 | The slice's gate question is about roaming. Time to find the breaker is its first number |
| 10 | **(ruled)** **Breaker drop (encounter-drop kit, pulled forward).** A felled breaker short of the last tier offers up to 3 skills, drawn without replacement (cycle-seeded) from a placeholder pool, leaving out skills Taln owns. Taln takes one, at level 1. It opens in a full-pause menu like Invest, once play allows (not under a Welcome or Catalyze window, the Return or the Invest menu). There's no declining, and nothing is offered once every slot is taken. Logged as `kit_offer` and `kit_take`. Pulled forward from Phase 3 Special Rooms so the slice has in-run kit growth; **replaced by Special Rooms and boons** | §2.4, §2.5, Design Doc §5 | Playtest: with only the starting two skills capped at 3, a run had no progression. §2.4 already names encounter drops as a kit source |
| 11 | **(ruled)** **Placeholder kit pool** (Stoneward unless noted, levels 1–9, every number a stand-in until the Content List). **Shardfall** (Weapon): strikes the nearest enemy within 12 m, burst 1.5 m, 20 Kinetic every 1.2 s. **Tremor** (Weapon): pulses 12 Kinetic within 4.5 m of Taln every 1.6 s while an enemy is in range. **Upheave** (Surge, Blade-eligible, 30 Investiture, 6 s): 30 Kinetic within 3.5 m of a point 6 m along the aim, knockback force 14. **Stone Skin** (Perk): +10 Armor. **Second Wind** (Perk, Herald): 0.5 Health/s. None are catalysts. Their caps can be raised on the between-run screen | §2.5, §6.1 | Two Weapons, a Surge and two Perks give each drop a real choice of kind |

### v1.6 — 2026-10-17 (P2-12, the Meteor graybox)

Rows marked **(ruled)** restate the project owner's P2-12 rulings; the rest are clarifications made while building. P2-12 was built before P2-11 at the owner's call.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **(ruled)** **Meteor Aspect.** Starts with **Impact** (Weapon) and **Heave** (Surge), with no Breaking Stroke: landings are the main damage, so Meteor has to keep launching. No Anchored or Fracture. The between-run screen lists Earthshaper, Meteor and Unaspected, and can raise Impact's and Heave's caps | §2.5 (v1.4 #1) | Design Doc v2.0 §10: "crash through it" |
| 2 | **(ruled)** **Heave** (Stoneward, Cohesion, Blade-eligible): a pillar shoves up under Taln and throws him along the aim, soft-locked toward the densest cluster within its distance. **From the ground only**: refused while airborne, and an Echo that arrives mid-flight does nothing. The arc peaks `apex` up and lands `distance` out on level ground: 4.5 m / 9 m at level 1, rising to 6.5 m / 13 m at level 9. Overcharge multiplies the distance. Cooldown 1.6 s. Decided on ambiguity, **for confirmation**: **cost 0 Investiture**, because Meteor starts with no weapon and no Investiture, so a paid launch could leave it stuck. Placeholder numbers | §2.5, §5.1, §6.5 (v1.4 #3) | The ruled launch tool. "The ground launches you" |
| 3 | **(ruled)** **Impact** (Weapon): any landing at 6 m/s or faster deals Kinetic damage of 24 + 3 per m/s over 6, within 3 m + 0.2 m per m/s over 6 (capped at 7 m), knockback force 10. Level 1 numbers; damage +6 and +0.5 per m/s each level. It counts Heave landings, pad landings and ledge drops alike (a 3 m drop lands at ~11 m/s). Placeholder numbers | §2.5, §6.2 (v1.4 #3) | "Jumps and landings both deal major area damage." Making it a Weapon lets it level with Investiture like any skill |
| 4 | **(ruled)** **Air steering**: while launched, horizontal acceleration toward the input is 12 m/s² (30% of the ground's 40) with no braking. Horizontal speed can't exceed the launch's own or `move_speed`, whichever is higher. Shoulder still works in the air as before | §7.1 | "Some steering": a launch commits you, but you can adjust the landing |
| 5 | Clarified: Taln gains `launch(velocity)` and a `landed(fall_speed, at)` signal. He counts as airborne whenever he's off the ground, however he left it, and a landing reports his downward speed at touchdown. The Return clears the air state, so a reform never lands as an Impact | §7.1, §6.6 | The systems above need one landing event for every way of leaving the ground |
| 6 | Clarified: **swarm contact needs height**. Enemies push Taln and deal contact damage only within 1.6 m of his feet (`contact_height`, C++). A launched Taln passes over the swarm untouched, for every Aspect | §6.2, §11.3 | Contact was measured on XZ only, so flying over a crowd took its damage |
| 7 | Clarified: **launch pads**, the launch terrain of v1.4 #3. There are 8 in the slice, each landing inside its own region (onto plateaus and ledges, or across the region). Stepping onto one (1.5 m, on the ground, within 0.6 m of its height) throws Taln on a ballistic arc to its target, peaking at its set height. It rearms after 1 s. Pads throw every Aspect; only Impact turns the landing into damage. Numbers in `launch_tuning.tres`; targets and apexes are placed by the builder | §6.5 (v1.4 #3) | Ground-sourced air time that costs nothing and teaches routes |
| 8 | Clarified: the slice's **ridges, seals and gate are 12 m tall** (were 4 m), so no launch can clear them. The longest Heave (level 9, Overcharged) peaks at ~6.6 m | v1.5 #2, #6 | Launches would otherwise skip a breaker by flying over its seal |
| 9 | Clarified: the camera pulls out 3 m while Taln is airborne (3 m/s each way), and landings faster than 6 m/s add 0.03 trauma per m/s over that, for every Aspect. Numbers in `camera_tuning.tres` | §7.2 | "Camera at speed": the landing zone needs to stay in view, and a hard landing should be felt |
| 10 | Clarified: telemetry logs every `landing` (fall speed) and every `impact` (fall speed, hits), and the cycle summary carries `airtime`. The report prints air time as a share of play, landings, Impacts and hits per Impact | §13 step 7 | P2-12's gate question is whether traversal itself is the weapon |
| 11 | **(ruled)** **Aspect pick at launch.** When the slice is the session's first scene, its cycle waits, paused, on a start screen listing every Aspect (focus on the last chosen). Picking Taln's current Aspect begins the cycle at once. Picking another saves it and reloads the slice, because his kit comes from the Aspect. Later cycles in the session skip the screen; the between-run screen still changes the Aspect. Scenes that check and bot scripts add by hand never wait | §2.5 (v1.4 #1) | Playtest: reaching Meteor meant ending a cycle first |

### v1.7 — 2026-10-22 (P2-11 Earthshaper, P2-13 Awareness and commanders, P2-14 Doomhunter, P2-15 the disease core and Plaguebringer; the Meteor mass ruling)

Rows marked **(ruled)** restate the project owner's rulings; the rest are clarifications made while building the four playstyle grayboxes on one branch (`graybox/meteor`, after P2-12), so the launch pick offers every Aspect in one build.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **(ruled)** **Meteor mass.** Taln has a mass (`base_mass` 1.0). Impact's levels add to it (1.0 at level 1 to 1.4 at level 9): Impact's damage and knockback are multiplied by it, and Heave's distance is divided by it. Launch pads are unaffected | §6.2, §7.1, v1.6 #2–3 | "Mass may be a nice factor": heavier landings hit harder and wider, and the launch tool pays for it |
| 2 | **Earthshaper's kit** (P2-11): Breaking Stroke, **Bulwark**, **Sentinel** and **Warden** (three Surges on the three bindings). **Settle moves to the breaker drop pool**, so it stays in every Aspect's reach and remains Unaspected's starting Surge. Decided on ambiguity, **confirmed 2026-10-28**: the roadmap row named "the Settle rhythm", but with three bindings the kit can't hold Settle and the summoner half | §2.5 (v1.5 #4) | Design Doc v2.0 §10: fortify it, towers and walls plus a construct |
| 3 | **Bulwark** (Stoneward, Cohesion, Blade-eligible; 25 Investiture, 5 s): raises a 7 × 2.5 × 1 m stone wall across the aim 4 m out, standing 20 s (+3 s and +0.5 m width per level; Overcharge lengthens it). At most 3 stand; a fourth crumbles the oldest. A wall joins the ground's wall group and rebuilds the ground's blocked cells on both ends of its life, so the flow field routes the swarm around it. Nothing attacks a wall. Placeholder numbers | §6.5, §11.1 | Walls are the "ground as the weapon" made literal: a wall is a flow-field edit |
| 4 | **Sentinel** (Stoneward, Cohesion, Blade-eligible; 35 Investiture, 7 s): raises a 220-Health tower 5 m out for 25 s that drops a shard on the nearest enemy within 10 m every 0.8 s (14 Kinetic in a 1.2 m burst; +3 damage, +30 Health, +3 s per level). At most 3 stand. **Structures are lures** (C++): enemies within a tower's pull radius (7 m) hunt it instead of Taln, are pushed out of its body (0.8 m) and hit it with their contact damage on the contact cooldown; at 0 Health it crumbles, lost to the swarm | §6.5, §11.3 | TD needs the swarm to attack the towers; a lure is one extra seek target per enemy, no second flow field |
| 5 | **Warden** (Stoneward, Cohesion, Blade-eligible; 40 Investiture, 10 s): calls a 320-Health stone construct up beside Taln for 35 s. It walks (4.5 m/s, over the sampled ground, through nothing) to its rally point 8 m along the aim and holds it, striking everything within 2.2 m for 12 Kinetic every 0.9 s (+3 damage, +40 Health, +4 s per level); a lure with an 8 m pull and 0.7 m body. One at a time. **While one stands, casting Warden again costs nothing** (0.5 s cooldown) and moves its rally point 8 m along the new aim | §6.5, §2.5 | The RTS half: one unit, one rally order |
| 6 | Clarified: a new cycle takes every structure down. Structures stand through Returns. Telemetry logs each one raised and lost (and whether the swarm broke it), sums what each kind struck into the summary, and logs Fracture's state changes, for the land / set up / move cadence | §13 step 7 | P2-11's gate question |
| 7 | **(ruled, v1.4 #6)** **Awareness** (P2-13), built as proposed. SwarmServer hunts a **known position** (`use_awareness`), set every physics frame by the Awareness node: Taln is **seen** by any enemy within 5 m (`close_sight`), or by a **spotter** within its `sight_range` with a clear straight line over the ground's blocked cells. Unseen, the swarm keeps hunting the last known position for 6 s (**Searching**), then loses him (**Unseen**) and wanders at 35% speed in random directions. **Noise**: a Voidlight use through the gem (any routed Surge, a Draw) is heard by enemies within 12 m, a landing of 6 m/s or faster within 10 m; the swarm then hunts where the noise came from for 5 s. Contact, despawning and spotting always use Taln's real position. The Aspect's `detection_mult` scales both sight ranges. The gray-box station has no Awareness node, so P2-01 to P2-08 run as before | §5.3, §11.3 | Doomhunter's stealth approach and Plaguebringer's waiting need enemies that can lose Taln |
| 8 | **(ruled, v1.4 #7)** **Commanders** (P2-13): the **ash commander**, an elite (360 Health, mass 6, cost 30, dropping 27) with a 9 m aura: enemies in it move ×1.35 (past the 80% speed cap) and hit ×1.5, lingering 1.5 s after they leave it or it dies. Commanders and Notice hunters are spotters (26 m and 20 m). A region spawns one 25 s after Taln enters and every 50 s after, with 6 swarm escorts around it, never past 3 alive. Buffed enemies' eyes burn orange. Placeholder numbers | §8.1, §8.4, §11.2, §11.4 | Design Doc v2.0 §10: every Aspect meets them; Doomhunter is built around them |
| 9 | **Doomhunter** (P2-14) is **two Aspects** for the graybox: **Doomhunter (Shade)**, `detection_mult` 0.5 (seen at half every range), and **Doomhunter (Bastion)**, +30 Armor all cycle. Both start with **Rend** and **Lunge**, no Anchored or Fracture. Decided on ambiguity, **confirmed 2026-10-28**: the Design Doc leaves the approach to "drift or a passive variant"; two pick-screen rows test both at once, and can fold into one Aspect plus boons at P2-16 | §2.5 | Design Doc v2.0 §10: stealth or tank, the player's preference |
| 10 | **Rend** (Stoneward Weapon): every 1 s strikes the nearest **elite** within 5 m, else the nearest enemy within 3 m (+1 m acquire), for 40 Kinetic in a 0.6 m burst (+8 per level). Single-target by design. **Lunge** (Stoneward, Tension, Blade-eligible; 20 Investiture, 4 s): from the ground, throws Taln on a low arc (1.2 m apex, 8 m, +0.5 m per level; Overcharge stretches it) **at the nearest commander within 30 m**, landing on it when it's nearer than a full lunge (otherwise along the soft-locked aim); he lands striking 30 Kinetic within 2 m (+6 per level). Refused mid-air, like Heave. Placeholder numbers | §2.5, §6.5 | A hunt: find the head, get to it over the crowd, cut it |
| 11 | Clarified: the HUD's third line reads **Unseen / Seen / Searching**, points to the nearest commander with its distance, and shows standing structures and the infected count when there are any, for every Aspect. Telemetry logs every seen-state change, commanders spawned and killed (and the first kill's time), and the summary's seen and unseen seconds | §7.2, §13 step 7 | The stealth read and the hunt need to be legible before they can be judged |
| 12 | **(ruled, v1.4 #8)** **The Ashynite disease core** (P2-15), in SwarmServer as per-enemy infection data: an infected enemy is **buffed** from infection (×1.25 speed past the cap, ×1.25 contact damage; its body sickens green), takes nothing for a 4 s incubation, then **3 Blight per second** (through `resist_blight`) until it dies, and each second infects each uninfected neighbor within 1.6 m with probability 0.6 (so it **spreads by density**). The disease's kills are **rewarded** (motes, kills) and flagged (`enemy_blighted`). Placeholder numbers; the alive cap stays 400 (the 800 stretch is untested) | §6.2, §11.2, §11.3, §12 | Design Doc v2.0 §9–10: the swarm is the fuel |
| 13 | **Plaguebringer**: `detection_mult` 0.6, no Anchored or Fracture; starts with **Culture**, **Spore Burst** and **Fade** (Ashynite tree). **Culture** (Weapon): every 1.5 s (−0.1 s per level) infects the nearest enemy within 3.5 m; no damage, no noise. **Spore Burst** (20 Investiture, 8 s): infects everything within 6 m (+0.5 m per level; Overcharge widens it) of a point 5 m along the aim. Decided on ambiguity, **confirmed 2026-10-28**: it routes through Toa'uma like any Surge (so it is loud and adds Strain), though the culture isn't Voidlight. **Fade** (Blade-eligible; 15 Investiture, 12 s): Taln is hidden from every eye for 4 s (+0.5 s per level; Overcharge lengthens it) at ×1.4 speed; Awareness loses him at once. Through the gem the cast itself is heard first | §2.5, §5.1 | Outlast it: seed, hide, let it spread, evade the buffed until it takes them |
| 14 | Clarified: telemetry counts the disease's kills and the infected peak (snapshots carry the infected and commander counts) | §13 step 7 | P2-15's gate question: does waiting and evading pay off? |
| 15 | Clarified: a **Gate build** Aspect (`gate_build.tres`: Breaking Stroke + Settle, Anchored, Fracture) keeps the P2-01 to P2-08 loop as data. It isn't offered in play; the P2-01 to P2-08 checks and the economy bot pin it as the default | §2.5, §13 | Those checks and the bot are about the shared spine and the old rhythm, not Earthshaper's new kit |

### v1.8 — 2026-10-28 (P2-16, boons as Sja-Anat's residue)

Rows marked **(ruled)** restate the Design Doc v2.0 §11 and Narrative Bible §4.5 rulings; the rest are clarifications made while building. Everything here is placeholder content until the Content List.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **(ruled, v1.4 #10)** **Bargains** (the UI's word for boons, in the neutral register). `BoonDef`: `id`, `display_name`, `source` (Toa'uma / the culture), `line` (one line on the offer), `tags[]`, `effects{}` and `bane{}` (effect keys to numbers; multipliers default 1, amounts 0). Run-scoped, no slot, no levels: they end with the cycle. Toa'uma's bargains carry their cost in what they do (Strain, noise, attention); the culture's carry a separate bane (Narrative Bible §6.4: each paired with what it needs from him) | §2.5, §11.4 (v1.4 #11) | Design Doc v2.0 §11 |
| 2 | **Offers**: **one of three**, drawn from the pool without replacement (never one owned) on the cycle's seed, **when a commander dies** (the encounter stand-in; Special Rooms don't exist yet). The offer menu waits behind any other pause, the breaker drop included, pauses fully, and must be answered. Eight bargains in the pool; offers dry up once all are held | §2.4, §13 | "Offered in Special Rooms and after some encounters": commanders are the encounter every Aspect meets |
| 3 | **Toa'uma's bargains** (Voidlight): **Overcharged Stone** (every manual Surge ×1.3 magnitude, +0.25 Strain on top of its routing), **Loud Landing** (landings of 6 m/s or faster burst 20 Void within 4 m; noise ×2), **Deeper Draw** (the Draw ×1.5, heard ×1.5 as far), **Hunter's Mark** (elites take ×1.5; detection ×1.3). Numbers in `data/boons/` | §2.5, §5 | Loud, volatile, leaning on Strain and attention; the drift toward Meteor and Doomhunter |
| 4 | **The culture's bargains** (Ashynite), each with its bane: **Carrier** (a tenth of weapon hits infect; seen ×1.25 further), **Rot in the Stone** (enemies that touch a structure are infected; structures stand with 75% Health), **Spore Step** (landings of 6 m/s or faster infect within 3 m; −15 Armor), **Patient Culture** (the disease's damage and spread ×1.5; damage taken ×1.25) | §2.5, §6.2 | The drift toward Plaguebringer from every other kit, and the price of carrying her culture |
| 5 | Clarified: the hooks the effect keys push into. Surges: the Loadout's `surge_magnitude_mult` and `surge_strain_add` (SurgeBehavior applies them after the Overcharge roll). Toa'uma's `draw_mults`, Awareness's `detection_mults` and `noise_mults` (multiplied with the Aspect's), Health's `set_damage_mult` and the `boons` armor bonus (Armor can go below 0: 100/(100+Armor) still holds). SwarmServer (C++): `set_tier_damage_mult`, `set_hit_infect_chance` (rolled in `_hit`), `set_lure_infects` (on a lure's contact hit) and `set_blight_mults`. Structures' `hp_mult` scales each new structure's Health. Landings are the Boons node's own listener | §11.3 | One place to add the next effect key |
| 6 | Clarified: the HUD's third line lists the bargains held; telemetry logs `boon_offer` and `boon_take` (with the source) and the summary lists the bargains held; the report prints them | §7.2, §13 step 7 | P2-16's gate question: do hybrids emerge without muddying the loops? |

### v1.9 — 2026-10-29 (P2-17 to P2-20, each kit made distinct)

Rows marked **(ruled)** restate rulings you made while planning this pass (2026-10-28); the rest are clarifications made while building. Numbers are placeholders.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **(ruled)** **Camera profiles.** An Aspect carries a `CameraProfile` (`data/tuning/camera/*.tres`); null keeps the default rig. Five modes: **Follow** (default), **Overhead + free cursor** (Earthshaper), **Target lock** (Doomhunter; Shade and Bastion share it), **Velocity follower** (Meteor), **Observer** (Plaguebringer). A profile may override the §7.2 framing; motion, shake and airborne numbers stay shared. Applied when a cycle starts | §7.2 | Each kit's camera should frame its playstyle |
| 2 | **(ruled)** **Free cursor** (amends v1.2 #1 and §7.3 for the Earthshaper only): the mouse is confined to the window, not captured. Mouse motion moves the cursor, not the camera; the camera orbits by middle-mouse drag or the D-pad (45° a press), and the right stick moves a ground reticle (12 m/s, within 12 m of Taln). The cursor's ground point is a physics ray from the camera, falling back to the plane at Taln's feet. Placed things (Bulwark, Sentinel, the Warden's rally) go at the cursor, pulled in to the skill's own distance if it's farther; other Surges aim straight at it with no soft-lock. A menu's hard capture on close turns back into confined | §7.3 | Placing structures where you point is the Earthshaper's RTS half |
| 3 | **(ruled)** **Target lock**: `lock_target` (F / right-stick click) takes the nearest live commander within 30 m, or lets go. Locked, the yaw turns to face it at 240°/s (orbit input moves pitch only), the camera looks 35% of the way from Taln to it and pulls out 0.15 m per meter between them (up to +4 m). The lock drops when the commander dies. Surges aim at it; Lunge hunts it and Rend strikes it over any nearer elite while it's within their reach. The HUD's field line reads Locked with its distance | §7.2, §7.3 | The Doomhunter hunts one head at a time |
| 4 | **(ruled)** **Velocity follower** (relaxes §7.2's "no lag on yaw" for Meteor only): past 7 m/s of flat speed the yaw eases behind Taln's velocity (3/s); any orbit input holds it off for 1.5 s. The camera pulls out 0.3 m per m/s past the threshold plus 1 m per second aloft (up to +5 m) and pitches down 1.5° per m/s (up to −15°), easing at 3/s. Airborne, it looks ahead along the flat velocity for 0.6 s or until the landing, whichever is sooner. Walking (6 m/s) never triggers it | §7.2 | Meteor is about reading speed and landings |
| 5 | **(ruled)** **Observer**: 13 m at −45° (−65° to −30°), zoom 9–18 m, fov 72°; no mode behavior | §7.2 | The Plaguebringer waits and watches the spread |
| 6 | Clarified: the movement frame keeps turning with the camera under the lock and the follower (camera-relative as in §7.1); judged in playtest. Cursor mode keeps WASD camera-relative too | §7.1 | Simplest first; changes if the playtest says so |
| 7 | Clarified: **HUD readouts** (from the P2-16 playtest: the Draw's purpose wasn't legible). The abilities panel shows a row per Surge binding (name, Investiture cost, key: LMB / RT, RMB / LT, Q / Y; an empty binding shows its key only), the Draw's row with what a Draw gives before the station value (base × every bargain's multiplier) and its key, and the side effect Toa'uma just rolled beside the Strain pips (Overcharge, Burn, Misfire, Lurch, Echo, Speaks; marked Draw or Surge) for the notice time | §5.3, §7.2 | The Draw is a flat Investiture grant for Strain; the HUD now says how much |
| 8 | Clarified: **bargain text** reads as stat lines, not prose: "Surge magnitude ×1.3. +0.25 Strain per Surge." `BoonDef.bane_line` carries the culture's price, shown on its own "Bane:" row on the offer | §11.4 (v1.8 #1) | P2-16 playtest: the lines read mystical where they should read technical |
| 9 | **(ruled)** **Affinity and leaning offers.** An Aspect's `tags` are its affinity set; a skill or bargain sharing a tag with it is on-Aspect (`Affinity.has_affinity`). Earthshaper gains `structure`, Meteor `launch`. The breaker drop draws on-Aspect pool skills at weight 3, the rest at 1, with no guarantee. Bargain offers draw one off-Aspect bargain first (while any are left), fill the other two at 3:1, and put the off-Aspect one at a seeded row. Unaspected has no tags, so its offers are uniform. All draws stay on the cycle's seed | §2.4, §2.5 | Kits feel their own without closing off drift |
| 10 | **(ruled)** **Kit content** (placeholders, 9 levels each, in the breaker pool after the P2-10 six; numbers in `data/skills/`). Earthshaper: **Rampart Pulse** (Weapon: every standing structure strikes around itself), **Palisade** (Surge: three short walls on an arc through the placement point), **Mend Stone** (Surge: standing structures regain Health and time; refused with none standing). Meteor: **Aftershock** (Weapon: hard landings root and strike around Taln), **Skyfall** (Surge: straight up, apex 6–10 m, a little drift), **Spring Stone** (Surge: a temporary launch pad, the ruling over a mid-air slam). Doomhunter: **Harrow** (Weapon: ranged strikes on the lock, else the nearest elite, else the nearest enemy; ×1.5 on the lock), **Scatter** (Surge: a burst under the locked or nearest commander that throws the escort off), **Pitfall** (Surge: roots around the locked or nearest commander). Plaguebringer: **Miasma** (Weapon, the ruling: a haze that infects what stays within 3.5–5 m for 1.5–0.75 s, sampled every 0.25 s), **Carrion Call** (Surge through Toa'uma: an unbreakable lure stone the swarm clumps on), **Spore Cloud** (Surge: a zone that infects every 0.5 s for 4–7 s) | §2.5 | One Weapon and two Surges per Aspect: enough to feel each kit's identity and test hybrids |
| 11 | **(ruled)** **Kit bargains** (placeholders, three per Aspect; pool of 20). Earthshaper: Standing Stone (T: structure Health ×1.5, +0.25 Strain per Surge), Deep Foundations (C: structure lifetime ×1.5; bane detection ×1.2), Hardened Walls (T: Armor +15, noise ×1.3). Meteor: Heavier Still (T: mass +0.3, +0.25 Strain per Surge), Long Arc (T: launch ×1.25, detection ×1.2), Rooted Landing (C: landings at 6+ m/s root within 3 m for 1.5 s; bane Draw ×0.75). Doomhunter: Cold Trail (T: lock range ×1.5, noise ×1.3), Blood Scent (C: elites take ×1.25; bane damage taken ×1.15), Shade's Patience (C: detection ×0.8; bane Surge magnitude ×0.9). Plaguebringer: Spore Draw (T: each Draw infects within 4 m, noise ×1.2), Silent Culture (C: noise ×0.7; bane Blight damage ×0.8), Fever Pitch (T: Surge magnitude ×1.2, 5% of weapon hits infect, +0.25 Strain per Surge). New effect keys: `structure_lifetime_mult`, `mass_add`, `launch_mult` (Heave, Lunge, Skyfall), `landing_root_radius` / `landing_root_duration`, `lock_range_mult`, `draw_infect_radius` | §2.5, §11.3 (v1.8 #5) | Three bargains that lean each way, so hybrids can form |
| 12 | **(ruled)** Settle stays the neutral pool skill: untagged for affinity, in the pool and in Unaspected's kit (an owned skill is never offered) | §2.5 | Every Aspect can still find the old rhythm |
| 13 | Clarified: **mass from a bargain** extends v1.7 #1 to a second source. Impact's level sets Taln's base mass; bargains add to it by source (`Taln.mass_adds`) | §6, v1.7 #1 | Heavier Still |
| 14 | Clarified while building: Palisade's walls are their own kind with their own max (6), apart from Bulwark's, so casting one never crumbles the other's. Hunting Surges (Scatter, Pitfall) take the lock if it's within their reach, else the nearest commander within reach, else a point along the aim. Spring Stone's pad and Carrion Call's stone are structures (lifetimes, counts, cleared with the cycle); neither has Health | §2.5 | Simplest behavior that reads as the ruling |
| 15 | Clarified: **progression telemetry**. `cycle_begin` logs the cycle's Aspect; `kit_offer` and `boon_offer` log each item's affinity, `kit_take` and `boon_take` the taken one's. The analysis adds each tier's times (entered to siege, siege to the breaker's fall, fall to the next region), the gaps between level-ups (count, mean, median) and the on- and off-Aspect counts, and groups cycles by Aspect; the report prints a per-Aspect table | §13 step 7 | First pass at in-run progression structure: per-Aspect numbers to compare |
| 16 | Clarified: **per-Aspect bots** on the slice (`run_bot.gd --slice --aspect=<id|all>`): each takes the first breaker skill and the first bargain, heads for the site, kites through the siege, walks the opened way to the next region, and plays its kit (Earthshaper places stone through the cursor, Meteor Heaves into packs, Doomhunter locks and Lunges, Plaguebringer bursts spores and Fades; Unaspected Settles). Their telemetry goes to `user://telemetry_bot/<aspect>`. They report; they never tune | §13 step 7 | Numbers for every kit without a person playing each one |

### v1.10 — 2026-11-21 (P2-21 to P2-24, the progression pass)

Rows marked **(ruled)** restate rulings you made while planning this pass (2026-11-21); the rest are clarifications made while building. Numbers are placeholders.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **(ruled)** **The pace target counts Invest presses.** A level-up and a Consolidate both advance n in C(n), and both count toward ~9 per region (~27 per cycle). Every Aspect aims at that target, reached through its own kit's mechanics rather than a flat discount. Telemetry and the report keep the two apart | §2.4 | At starting caps a two-skill kit can take only ~5 real level-ups a cycle (each skill 1 → 3), so most early presses are Consolidates, the pressure the spec already intends; raised caps turn presses into level-ups over cycles |
| 2 | Clarified: **pace telemetry**. A commander's mote carries its own tag and logs as `commander` income (it was `elite`); mote value that sinks uncollected logs as `lost` on the income line and `motes_lost` in the summary; a Return logs its region and the seconds since Taln entered it. The report adds a pace table per Aspect: presses per region reached (overall and by tier) against ~9, then per-cycle real level-ups, Consolidates, Investiture spent on Surges and on levels, value lost, and Returns | §13 step 7 | To see where each Aspect's pace goes before tuning it |
| 3 | **(ruled)** **Structures gather motes** (Earthshaper). Every 0.25 s each standing structure (wall, tower, warden, palisade, lure stone) sends the motes resting within 6 m of it flying to Taln, as if he stood beside them. An Aspect field (`structure_mote_radius`, 0 = off); only the Earthshaper sets it | §2.3, v1.4 #1 | Building shouldn't starve leveling: kills a tower makes far from Taln still pay |
| 4 | Clarified (my call, cheap to change): **blight kills pay at range** (Plaguebringer). A blight kill sends the motes within 2 m of it to Taln (`blight_mote_radius`). Built on the same `MoteServer.attract_in_radius` | §2.3, v1.7 disease rows | The kit kills at a distance by design; its motes sank where the disease took them |
| 5 | Clarified: **no pace numbers moved yet.** With rows 3–4 the sweep's mote value lost fell (Earthshaper 189 → 95 a cycle, Plaguebringer 45 → 12) and Earthshaper's presses per region rose 0.7 → 1.5, but every bot cycle still closes on its ninth Return within 2–9 minutes, and Earthshaper's bot spends what it gains on Surges (660 → 900). Kill rates already run 1–2× §2.4's assumption. The gap is survival and bot habits, not income, so mote value and C(n) stay until the bots survive like a player or playtest telemetry shows the pace | §2.4, §13 step 7 | Tuning income against bots that die nine times in a region would mistune it |
| 6 | **(ruled)** **Gates are revealed by breakers and opened with banked Agony** (amends v1.5 #3, where a gate could be bought from the first cycle). A `GateDef` names the region whose breaker reveals it (`revealed_by`) and what blocks it (`kind`: ledge, chasm or broken ground; a label for now). The first time that breaker falls the gate is revealed for good (MetaState `revealed_gates`, an optional key) and the HUD says "A way can open: <name>  (<cost> Agony)". Only a revealed gate can be opened, between cycles, with banked Agony, so gates compete with cap raises; an opened gate starts open every later cycle. The between-run screen hides unrevealed gates | §9, v1.4 #4, v1.5 #3 | Breakers mark progress through the map; Agony turns that progress into a way through it |
| 7 | **(ruled)** **A second gate: the Shelf's drop** (`shelf_drop`, 2 Agony, a ledge, revealed by the Shelf's breaker). A second passage in the Tier I ridge at x = −80, straight south of the Shelf's breaker site, behind its own seal (opened by that breaker like the main one) and the gate just past it. It cuts the way from the Shelf's site into the Descent from ~120 m to ~40 m. The short way down (3 Agony) is revealed by the Descent's breaker | §1.1, v1.5 #6 | The cap-or-gate choice comes up twice in the slice |
| 8 | **(ruled)** **Every Aspect is available from the start**; meta grows each kit (caps, gates) rather than gating access. Closes v1.4 #11's proposed `aspects_unlocked` | v1.4 #11, Design Doc §8 | Matches how the Aspects are played and tested now |
| 9 | Clarified: **the meta log.** Between-cycle choices (a cap raised: skill, new cap, cost; a gate opened: id, cost; an Aspect picked) append to `meta.jsonl` beside the cycle files, each stamped with the cycle seed just played; the report sums them. A gate's reveal is a `gate_reveal` event in the cycle file | §13 step 7 | The meta curve can't be measured without them |
| 10 | Clarified (my call, cheap to change): **cap rows for known skills.** MetaState keeps every skill Taln has owned (`known_skills`, an optional key). The between-run screen shows a cap row for a known skill or one in the next cycle's Aspect's starting kit; the rest stay hidden. Rows keep the pool's order | §9 | Thirty rows, most never owned, buried the few that matter |
| 11 | Clarified: **cycles in a row for the bots.** `run_bot.gd --slice --cycles=<n>` keeps MetaState across a seed's n cycles; after each, a bot `MetaPolicy` opens the cheapest revealed gate it can afford, then raises the cheapest caps in its Aspect's starting kit, through the screen's own rows. The runner prints a table by Aspect and cycle index: Agony banked and spent on caps and gates, presses, real level-ups, Consolidates, furthest tier, outcomes | §13 step 7 | To watch the meta curve without five playtests per kit |
| 12 | Clarified: **first meta curve, no meta numbers moved.** Five cycles × three seeds per Aspect: the bots bank 2–4 Agony a cycle (§9 expects a median of ~5); both gates open by cycle 2–3 wherever the Tier I breaker falls; Consolidates fall to 0 by cycle 3–4 and real level-ups rise (Meteor 9 → 13, Bastion 5.7 → 9.7, Shade 5.3 → 7). Earthshaper (~2) and Plaguebringer (5.3 → 1) don't climb: their bots still close every cycle on nine Returns inside Tier I or II. Phase 4 owns the final curve | §9, §13 step 7 | The caps-and-gates loop works for the kits whose bots survive; the rest need survival first |
| 13 | Clarified: **bots that survive** (P2-25). The slice bots escape threats by the emptiest open heading (crowd ahead counted, closed ground skipped, a commander's aura weighed heavily, since its crowd outruns Taln at ×1.35), lean toward the objective only above 40% Health, Shoulder out of crowds, keep their Surges' Strain under the 9 Notice and Draw only when it won't cross the next Notice; the Doomhunter closes only to 60% of Lunge's hunt range and hunts commanders only while healthy. Bot habits, no game numbers | §13 step 7 | The old bots closed every cycle on nine Returns, so their pace measured dying, not play |
| 14 | **Flagged for you: region length, not income, sets pace per region.** With surviving bots, 11 of 18 cycles end Held and a whole three-region cycle takes 5–8 minutes (about 2 a region: ~25 s to the site, the 60 s siege, ~30 s to the next). Presses per region are 3.6–5.9 against ~9, but per 10 minutes of play they are 17–37 against the spec's ~9 (27 over a ~30-minute cycle). The §2.4 target assumed ~11-minute stations; the slice's regions are a fifth of that. Either regions grow (more to do per region: Special Rooms, longer sieges, more ground) or the target is restated per minute. No numbers moved | §1.1, §1.2, §2.4, Design Doc §8 (region length) | It's a design call: how long a region should take |
| 15 | **(ruled)** **The pace target is per minute of play: ~9 Invest presses (level-ups and Consolidates) per 10 minutes**, from 27 over a ~30-minute standard cycle (§1: ~26–34). Closes #14: region length stays a content question, not a pace one. The pace table leads with presses per 10 minutes against ~9, overall and per tier (a tier's presses over its time, from entering its region to entering the next or the cycle's end); presses per region stay beside it as a count. The table by cycle index shows presses per 10 minutes too. Measured on the P2-25 sweep (three seeds per Aspect): Bastion 19.7, Shade 20.7, Earthshaper 17.6, Meteor 18.8, Plaguebringer 37.5, Unaspected 17.3; Tiers I–II run 13–47, Tier III 4–24 as C(n) climbs. Every Aspect presses about twice the target (Plaguebringer four times). No numbers moved: whether to trim income or C(n)'s growth (§2.4's note) waits on your playtest, since bots aren't the median player | §2.4 | A region on the slice is ~2 minutes against a station's ~11, so per-region counts can't be compared to the spec |
| 16 | **(ruled)** **Slice income ×0.4.** `RegionTuning.income_scale` (0.4) multiplies v for every Investiture source on the Braize slice (kills, elites, commanders, the breaker, the ambient Well, pools, the Draw); the base amounts in §2.3 stay, and the gray-box station keeps ×1. Why: the slice runs a whole cycle in ~6 minutes against ~30, and the breaker's 270 × v, sized for an ~11-minute station, was 40–60% of income on a ~2-minute region. Sweep (three seeds per Aspect), presses per 10 minutes before → after: Bastion 19.7 → 6.9, Shade 20.7 → 6.7, Earthshaper 17.6 → 6.2, Meteor 18.8 → 10.6, Plaguebringer 37.5 → 12.5, Unaspected 17.3 → 7.6 (median 7.3, all inside 9 ± 3). Consolidates fell to 0, so every press is now a real level-up. Held cycles 11 → 9 of 18 (Plaguebringer 3 → 1); every cycle still reaches Tier III | §2.2, §2.3, §2.4 | Pace was about twice the per-minute target for every Aspect |

### v1.11 — 2026-12-01 (P3-02, the pixel render; P3-03, the Shelf's kit and breaker; P3-04, Taln, the walker and the first pixel layer; P3-05, the look picked, Agony's ember and the default window)

Art Direction v1.2 (ruled 2026-12-01) renders the 3D world as pixel art; rows 1–5 set its engine numbers; they live in `game/data/tuning/render_tuning.tres`. The projection and internal height were placeholders until P3-05 picked them (#14). Rows 6–8 are the Shelf's dressing and breaker (P3-03).

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Clarified: **internal resolution.** The world renders in a SubViewport at window ÷ s, where s is the whole number that brings the internal height nearest **360** lines (1080p → ×3, 640×360; 720p → ×2; 1440p → ×4), shown with nearest-neighbour sampling. The window's own 3D rendering is off, so the world is drawn once. The HUD and every other CanvasLayer stay at native resolution | §12, Art Direction v1.2 | Every pixel a crisp square at any common window size |
| 2 | Clarified: **the camera.** `projection` ORTHO_SNAPPED (placeholder; PERSPECTIVE is the other choice): the rig's camera is orthographic, sized 2 × arm length × tan(fov / 2) so every Aspect's framing keeps its look at Taln. A mirror camera snaps to the internal pixel grid in its own plane, and the image is shifted back by the leftover (a 2-pixel margin hides the edge), so still geometry never crawls and motion stays smooth. Picking (the cursor, placement) uses the rig's camera, unchanged | §7.2, P2-17 | Perspective at low resolution shimmers as the camera moves |
| 3 | Clarified: **outlines.** A full-screen pass on the internal image: a neighbour farther by ≥ 0.5 m makes a silhouette pixel in sky; a normal turning by ≥ 0.5 (1 − dot) makes a crease, lifted toward bone by 0.35 × how lit the pixel already is | Art Direction v1.2 | Shapes read against black; only Invested light catches an edge |
| 4 | Clarified: **stepped light.** Environment surfaces (`braize_flat.gdshader`: the ground and raised geometry) show **ground base** unlit and add **ground mid** under Invested light, so lit faces climb the palette and nothing unlit goes black (fog still takes them with distance). The light comes in **4** steps, with a 4×4 ordered dither of strength 0.6 at the band edges, at internal-pixel scale. Signals and characters keep their own shaders | Art Direction v1.2 | Pixel-art light falloff without banding mush |
| 5 | Clarified: **Well seams.** The ground glows in well glow (×0.25) along a world-space Voronoi crack net: 7 m cells, 0.1 m cracks, 12% of edges lit (the first capture's ×0.6 and 35% read as bright wire lines). Placeholder for the Well's pattern until the Shelf's kit (P3-03) | Art Direction (Braize environment, Lighting) | The Well is the base light layer, lit from below |
| 6 | Clarified: **a breaker model at its site** (P3-03). A site's child named `Breaker` is its model: its `Breaker_Seam` surfaces share the site's state material with the ring and the beacon (waiting, siege, fallen), and the beacon then rises from the model's top to `beacon_height` (40 m), a distant marker above it rather than a column through it. The Shelf's breaker stands **12.4 m** (6.2 × Taln), feet **6.6 m** from the site's centre and its hanging spike's tip **3.4 m** up, so the 4.5 m trigger ring stays walkable; its three feet block (nine-sided CSG cylinders, radius 0.42 m, in the raised geometry). Its colours are ruled in #13 | v1.4 #4, §12 | Art Direction: breakers are architectural silhouettes 3.0+ × Taln; a column through the model would hide it |
| 7 | Clarified: **the Shelf's obstacles** (P3-03). Four crags, off every route: crag A at (−108, 50) and (118, 51), crag B at (−118, 122) and (112, 121); and a ring of nine pillars of radius 7 m round (−100, 108), each pillar's height drifting ×0.85–1.2. Each blocks through nine-sided CSG cylinders inside its model in the raised geometry (crags 0.85–2.0 m radius, pillars 0.3 m), so the ground's probes block their cells like any raised ground | v1.4 #4 (the slice, P2-10) | Accretion and the Nine (Art Direction, Geometry); what is drawn must block |
| 8 | Clarified: **dressing tolerances** (P3-03). Kit faces sit **5–8 cm** outside the CSG they dress and only drift further out; walkable tops (plateau, ledge, ramps) sit **2.5–5 cm** above the CSG's, which keeps collision. The kit's Well seams show as the ground's do: ground base + well glow × `seam_glow` | #4, #5 | Hidden CSG faces and no z-fighting, with feet still on the visible ground |
| 9 | Clarified: **Taln's model and his ember.** Taln is a model (`art/blender/taln`, 1,120 triangles), not a capsule; his collision capsule is unchanged. His own light sits inside him, so each plate shows **0.85** of its palette colour unlit (`self_light`), with the stepped light on top; glowing parts (the vessel's seep) show their full colour. Agony's ember is lit through a vertex mask on the model, not on the whole body: joint seams from stage 1 (25%), spreading cracks from stage 2 (50%), bright cracks from stage 3 (75%), all other armour from stage 4 (100%) at **0.4** of the cracks' energy; the vessel and visor never. Stage energies 0 / 0.6 / 1.0 / 1.6 / 2.6 (were 0 / 0.1 / 0.35 / 1.1 / 2.6 on the capsule, too faint on thin seams at pixel scale). Emissive only, no lights (§12) | §12, Art Direction (VFX: the Agony table) | Agony reads as cracks spreading through his armour, and he stays the brightest thing near him |
| 10 | Clarified: **the ash walker.** The basic walker is a model (`art/blender/ash_walker`, 318 triangles), 1.28 m tall (0.68 × Taln). Its eyes come from a vertex mask on the model (`eye_from_mask` in its material) rather than the shader's eye band, which stays for the placeholder commander and hunter. The MultiMesh custom data (phase, flash, age, rooted) and the vertex bob are unchanged | §11, Art Direction (Silhouette language) | Spindly, hunched silhouettes that read at 400 on screen |
| 11 | Clarified: **sprites in the world.** Sprites are drawn at one sprite pixel per internal pixel, billboarded and snapped to the internal pixel grid, never scaled; a sheet's frame timing lives in its JSON. Sheets import lossless, with nearest filtering and no mipmaps. The mote is an 8×8 Honor shard of 4 frames at 7 fps; Settle throws a one-shot dust burst (48×32, 8 frames at 14 fps) **2.0 m** ahead of Taln, drawn after the crack cone | Art Direction v1.2 (2D pixel layer) | Pickups and bursts stay crisp at the same pixel size as the 3D world |
| 12 | Clarified: **ground decals.** Telegraphs and stains are projected Decals at **0.05 m** per sprite texel (sheet size × 0.05 = the decal's side: the 180 px siege ring covers the 4.5 m site radius, the 120 px Well pool the 3 m pool radius), 1 m deep, filtered nearest. The siege ring shows its site's state as a frame (waiting, siege, fallen) with glow 1.0; the Well pool glows 0.6 and shrinks as it drains | Art Direction v1.2 (2D pixel layer) | A decal's texels land near one internal pixel at the default framing |
| 13 | **(ruled)** **Breaker, ring and seal colours** (palette roles, read from `palette.tres`). A breaker is the enemy's: waiting and under siege, its beacon, seams and ring are **threat** (#C2185B); the ring's shape tells the two apart (held diamonds, then teeth closing in), the beacon does not. Fallen, the beacon and seams go to **ground base** and the ring to a broken **sky** scar, findable on unlit ash. Seals are **well glow** (#6F7486); gates stay **Voidlight core**. Were: waiting Voidlight (violet and teal), siege Agony orange, fallen ring ground base, seals #3A2F4A | v1.4 #4, #6, #12 | Art Direction: Agony is Taln's alone, threat is the enemy's, enemy Voidlight reads as threat; every colour from the palette |
| 14 | **(ruled)** **The look: ORTHO_SNAPPED at 360 lines** (P3-05, ruled 2026-12-02); #1 and #2 are no longer placeholders. Measured at 1920×1080 on the Shelf with 400 walkers (RX 6700 XT): pixels changing between frames while the camera follows Taln, after the best whole-pixel realignment, ortho 360 / 270 **0.001%** each, perspective 360 **0.23%**, 270 **0.48%**; frame time with ~370 walkers alive, vsync off, 1.3–1.4 ms mean (725–773 fps), p99 ≤ 2.3 ms, for all four; Taln the brightest 48 px box in 15 of 16 swarm frames at ortho 360. In grayscale the environment sits at a median luma of 0.14 (93% within 0.05–0.45), Honor motes at 0.78; threat pixels (eyes, ring) at a median of 0.36, because #C2185B itself is luma 0.39; rule 1's 60% is HSV value (Art Direction v1.2, ruled 2026-12-02), where #C2185B is 0.76, so it passes | #1, #2, §12 | Orthographic is the only option without measurable crawl and costs nothing in frame time; 360 keeps more of Taln's and the walkers' detail than 270 |
| 15 | Clarified: **Agony's ember in palette hues** (P3-05; revises #9). The ember **replaces** Taln's colour where it reaches instead of adding to it: a stage's energy (0 / 0.45 / 0.7 / 0.85 / 1.0, were 0 / 0.6 / 1.0 / 1.6 / 2.6) is how far a reached pixel turns to the ember colour, so cracks top out at exactly agony dark (stages 1–2) or agony light (3–4) and reached pixels take no light. At 100% all other armour turns **fully** to agony dark (share 1.0, was 0.4 of the cracks' energy), with the cracks in agony light above it. The full-meter desaturation (×0.55) moves from the screen-wide environment adjustment to the environment's surfaces (`braize_world_saturation`, read by `braize_flat`), so Taln and the signals keep their colour; and the outline pass's crease lift spares saturated pixels (saturation 0.3–0.6 fades it out), so signal hues keep theirs | #3, #9, Art Direction (VFX: the Agony table) | P3-05's capture showed Taln a flat peach blob at 100%: added energy clipped to pale yellow, the screen-wide desaturation and the crease lift washed it further, and grey armour mixed partway to orange reads as peach |
| 16 | Clarified: **the default window is 1280×720** (`[display]` in `project.godot`; was Godot's 1152×648, 324 lines). At ×2 it gives exactly 360 internal lines, as 1920×1080 fullscreen does at ×3; maximized on a 1080p screen gives about 336. The plan named 1920×1080, but a window that size doesn't fit a 1080p screen's work area | #1 | The ruled 360 lines from the first launch, in a window that fits |

### v1.12 — 2026-12-02 (Design Doc v2.1: gather, then break)

Rulings from the look-dev playtest (Design Doc §12). They are design in force but **not yet built**: until each lands (Meteor first, roadmap P2-29), the sections named under Where still describe the build, and their numbers stand. New numbers get their own rows as they are tested.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **(ruled)** **The shared loop.** Every Aspect plays gather, then break: the kit shapes where the swarm gathers; a break is one deliberate press with an instant result whose payoff scales with the enemies it catches; its kills drop their motes together where it happened. Breaks: Meteor's landing, Earthshaper collapsing his structures, a commander's crowd collapsing with it, Plaguebringer's bloom on his call | §1, §2.2, v1.7 | Playtest: the kits didn't play right; the fun that exists is this one shape |
| 2 | **(ruled)** **Surges cost a cooldown only.** Investiture pays for levels and Consolidates and nothing else | §2.4, §2.5, every Surge's cost | Investiture did two jobs, so pressing a button cost a level |
| 3 | **(ruled)** **The Draw is cut** | §2.3, §5.2, v1.9 #7 | It played as a free top-up; its income job is gone with #2 |
| 4 | **(ruled)** **Toa'uma is the overcharge.** Holding a Surge overcharges it through the gem. Strain comes only from overcharges; side effects and Notice follow Strain as before, each announced where it happens. The Honorblade overcharges without Strain | §5.1–5.3 | The spren's gamble belongs on the action, where the player chooses it and sees it |
| 5 | **(ruled)** **Button roles.** The three skill buttons are Set, Move and Break in every kit; every pool skill and bargain carries a role tag | §2.5, v1.9 #9–#12 | A skill from another kit fills a role the player already knows |
| 6 | **(ruled)** **One camera behaviour.** The per-Aspect modes become framing and aim aids on one rig. Projection is reopened; #14 of v1.11 stands until it is decided | v1.9 #1–#6, v1.11 #2, #14 | A hybrid run must never switch control schemes |
| 7 | Clarified while building (P2-29): **the loop is switched on per Aspect** (`AspectDef.shared_loop`), so each kit moves onto it as its break lands and the others keep today's rules until then | #1–#5 | The kits are rebuilt in parallel; a half-moved kit must not break the others |
| 8 | Clarified: **the break payout** (`BreakPayout`, numbers in `loop_tuning.tres`). A kit opens a break at its centre and reach; rewarded kills inside that reach over the next **0.3 s** count toward it, and one bonus mote drops at its centre worth **1.0 × kills × min(kills ÷ 10, 3)** Investiture (before station value and `income_scale`), so 10 kills add 10 and 20 add 40. Aspects without the loop count but get no bonus | #1 | "Pays more the more it catches", visible where it happened |
| 9 | Clarified: **the overcharge.** Tap a Surge's key and it casts plain on release: no Investiture, no Strain, no side-effect roll, no noise. Hold it **0.35 s** (real time) and it casts at once, overcharged: × `overcharge_mult` (2.0), **+1.0 Strain** (none with the Honorblade), one side-effect roll at the current Strain (never a second Overcharge), and Voidlight noise. The HUD row shows the key, "hold: overcharge" and the charge | #4, §5.2–5.3 | The spren's gamble on the fun button, chosen each time |
| 10 | Clarified: **Toa'uma's consequences, announced.** Every use of the gem shows its noise as a Voidlight-rim ring at the noise's reach (12 m) for 0.6 s; a Notice pack is announced "Toa'uma was heard: N hunters"; a side effect is named "(Toa'uma)"; the gem's resting glow rises by 0.3 per point of Strain | #4, §5.3 | Costs the player can see where they happen |
| 11 | Clarified: **F2 switches the look** (`toggle_look`): off, the window draws the world at full resolution through the rig's perspective camera (the pre-art-pass view); on, the pixel render and its tuned projection return | v1.11 #1, #2, #14 | Judge a kit apart from the look, while the projection is reopened (#6) |

### v1.13 — 2026-12-02 (P2-30: every kit's break)

Each kit's break, built in parallel sessions on the v1.12 core and merged on `graybox/loop` at your call (2026-12-02). Meteor, Earthshaper, both Doomhunters and Plaguebringer now play the shared loop (`shared_loop = true`); the gate-build Aspect does not. Numbers are placeholders until each kit's playtest.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Meteor's break is the landing.** A landing hard enough for Impact to strike opens a break over the strike radius, before its damage, so its kills count. Impact reaches **0.1 m** further per enemy already under it, at most **+1.5 m** (`crowd_radius_per_enemy`, `crowd_radius_max` per level in `impact.tres`); its damage doesn't change. A landing too soft to strike opens nothing | §12, Meteor kit (Impact) | The landing is Meteor's one deliberate press; landing in a gathered crowd reaches more of it |
| 2 | When an Impact break pays a bonus, an Honor ring (**1.5 m**, **0.45 s**) shows at the landing | Impact VFX | The payoff needs a sign at the moment it lands |
| 3 | **Earthshaper's break, Collapse** (Surge, no Investiture, **8 s** cooldown; not ready while nothing stands). One press brings down every standing structure at once. Each deals **60** Kinetic within its own size + **1.5 m** + **0.15 m** per enemy within **2.5 m** of it, the crowd's extra reach capped at **4 m**; each fall opens a break there and removes the structure (a wall's ground opens again). Overcharge raises damage and reach. Spring Stone launch pads stay standing. The stone tips and sinks over **0.35 s** with dust out to the burst's edge | §12, Earthshaper kit | "Structures collapse on what is attacking them"; the payoff grows with the crowd on them |
| 4 | **Earthshaper's kit is Breaking Stroke, Bulwark, Sentinel, Collapse** (Set, Set, Break). **Warden leaves the kit for the breaker pool**: its button means two things, it walks off the ground the player picked, and it kills on its own beside the break. The pool rule becomes one Weapon and two Surges per Aspect, three Surges for the Earthshaper. Fracture stays, to retune after the playtest | §10 kit table, breaker pool, P2-19 rule | Room for the break under one grammar (§12) |
| 5 | **The Doomhunter's break: a commander's crowd collapses with it.** When a commander dies to a kill, every enemy inside its aura (**9 m**) takes Kinetic **min(40 + 4 × held, 160)**, *held* being the enemies in the aura as it fell, and a break opens over the aura's radius. Any kill counts, whoever dealt it (SwarmServer keeps no killer, and every kill in a run comes from Taln's kit); deaths that aren't kills (timeouts, despawns, `kill_in_radius`) collapse nothing. It is damage, not `kill_in_radius`, so its kills drop their motes and count toward the break. A collapse can finish a weakened second commander and chain; a fresh one (360 Health) survives the cap. Numbers in `collapse_tuning.tres` | §12, Doomhunter kit | "The commander's crowd collapses with it" |
| 6 | The collapse rides on Rend's scene and takes no slot; it acts only for an Aspect on `collapse_tuning`'s list with `shared_loop` on, so Rend picked up from the pool doesn't bring it | Doomhunter kit | No per-Aspect passive hook outside shared files yet |
| 7 | **Plaguebringer's break, Bloom** (Surge, Ashynite, through Toa'uma, no Investiture, **14 s** cooldown). Every infected enemy within **16 m** of Taln bursts: **6 + 1.5** per second infected (counted up to **8 s**) as Blight to itself, and half that to every other enemy within **1.5 m**. Bursts within **3 m** of each other form one patch, which opens one break at its centre reaching its farthest burst plus the splash. The infection is used up (a survivor must be seeded again); bloom kills are blight kills, so the mote passive pays them. Overcharge doubles damage and splash radius. Levels 2–9 add +1 m reach, +1 base and +0.125 m splash each. Kit: Culture, Spore Burst, Fade, Bloom | §12, Plaguebringer kit, disease core | "Bloom the spread": the wait pays in one press |
| 8 | **The slow drain no longer kills while Bloom is held**: it stops at **25%** of an enemy's Health (`drain_floor`). Spread and the infection buff are unchanged; a carrier without Bloom keeps the lethal drain | Disease core (P2-15) | Otherwise the crowd you let spread dies before the press, and income goes back to passive kills |
| 9 | A break's bonus mote drops at its centre, unless that is inside Taln's mote pickup radius (a landing is under his feet): then it drops **0.5 m** beyond that radius (`break_bonus_clearance`), along the line from Taln through the centre, or ahead of him when it is at his feet | v1.12 #8, `BreakPayout` | It was collected unseen the moment it dropped |
| 10 | Placeholder flash rings draw after the pixel render's outline pass (render priority 1), which had covered every kit's rings | v1.11 (pixel render), `FlashRing` | No kit's ring showed in play |
| 11 | **Meteor takes the cursor camera** (Earthshaper's overhead profile: 14 m at −60°, the mouse free, the right stick's reticle on a gamepad). **Heave flies at the cursor**, not camera-forward, and isn't pulled toward a crowd elsewhere; its distance is unchanged. The velocity follower (the yaw easing behind a fast flight, its pull-out and lead) no longer frames any Aspect; it stays in the rig until P2-31 settles the one camera | v1.9 (P2-17) Meteor's follower, Heave (P2-12), Design Doc §12 Camera | Playtest 2026-12-04: the follower turned the camera after every launch, so camera-forward kept moving and Heave went where the player hadn't picked; first step of the one camera behaviour, taken early for Meteor at your call |
| 12 | **Heave: tap to the cursor, hold to aim** (your design, 2026-12-04). A **tap** lands Taln at the cursor, no nearer than **2 m** (`min_reach`) and no farther than his reach (the level's distance × launch and bargain multipliers ÷ mass; 9 m at level 1). A **hold** past the overcharge threshold (0.35 s) opens the **aim view**: the camera blends (rate **10/s**) to **5 m** behind Taln at **−8°**, fov **60**, looking **2.0 m** above his feet and **1.2 m** over his right shoulder, in perspective whatever the render's projection. Dots (**20**, **0.25 m**) trace the flight and a ring marks the landing at Impact's strike radius there. The mouse turns the throw (**0.2°/px**) and moves the landing nearer or farther (**0.03 m/px**, up is farther); the right stick does both (**120°/s**, **10 m/s**). Release throws; the view eases back to the yaw from before the hold. If Taln leaves the ground the aim closes without a throw. Numbers in `heave_aim_tuning.tres` and `camera_tuning.tres` | Heave (P2-12), §12 button roles | Steering a launch from behind Taln, as the user asked; a view that can grow as Meteor throws higher and farther |
| 13 | **Meteor's overcharge is a throw past reach** (§12's hold-to-overcharge, for Heave only). In the aim view the landing can be pulled out to reach × overcharge_mult (×2); past reach the arc and ring turn Toa'uma's colour (`voidlight_rim`) and the release is the overcharge (+1 Strain, one side-effect roll); the apex rises in proportion to the distance past reach, so the landing falls faster and Impact strikes harder and wider. A tap never overcharges; Heave's other Surges, and every other kit, keep hold-to-overcharge | §12 (v1.12 #3), Heave | The hold is Heave's aim, so its overcharge lives where the player sees it: on the arc |

### v1.14 — 2026-12-13 (P2-31, first part: role tags; the Draw's bargains moved onto the overcharge)

Builds v1.12 #5 (button roles) and the Draw bargains' rework (your call, 2026-12-13: rework onto the overcharge, not drop). Placeholder numbers until the Content List.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Skills' roles** (`SkillDef.role`: NONE, SET, MOVE, BREAK). **Set**: Bulwark, Sentinel, Palisade, Mend Stone, Warden, Settle, Pitfall, Carrion Call, Spore Cloud, Spore Burst. **Move**: Heave, Lunge, Skyfall, Spring Stone, Fade. **Break**: Collapse, Bloom, Upheave, Scatter, and the Weapons that carry a kit's break: Impact (Meteor's landing), Rend (the Doomhunter's commander collapse), Aftershock. Passives: see #7. **None**: only the innate Bearer of Agonies. Every shared-loop Aspect starts with a Break | v1.12 #5, §2.5 | "Every pool skill carries a role" |
| 2 | **Bargains' roles** (`BoonDef.role`), by the button the bargain feeds. **Set**: Carrier, Rot in the Stone, Spore Step, Patient Culture, Standing Stone, Deep Foundations, Hardened Walls, Rooted Landing, Spore Charge. **Move**: Long Arc, Cold Trail, Shade's Patience, Silent Culture. **Break**: Overcharged Stone, Loud Landing, Deeper Charge, Hunter's Mark, Heavier Still, Blood Scent, Fever Pitch | v1.12 #5, v1.8 #3, v1.9 #11 | Every bargain carries a role |
| 3 | **The roles are shown.** On the shared loop a Surge's HUD row leads with its role ("Set  Bulwark  [LMB / RT]  hold: overcharge"); a breaker's offer adds it after the kind ("Palisade   Surge · Set"), a bargain's after its name ("Toa'uma   Long Arc   Move"). A role of None shows nothing. Off the loop the rows are unchanged. The bindings are not yet ordered by role (Earthshaper holds two Sets) | HUD (P2-18), offer menus | A role the player can't see can't carry from one kit to the next |
| 4 | **Deeper Draw becomes Deeper Charge** (Toa'uma): an overcharged Surge's magnitude ×**1.3** on top of `overcharge_mult` (Heave: the throw past reach goes ×1.3 farther, ×2.6 its reach); noise ×**1.5** as before. New key `overcharge_magnitude` (Loadout `overcharge_magnitude_mult`) | v1.8 #3, v1.12 #3–#4 | The Draw is cut; Toa'uma's gamble now lives on the overcharge |
| 5 | **Spore Draw becomes Spore Charge** (Toa'uma): every overcharge infects within **4 m** of Taln; noise ×1.2 as before. New key `overcharge_infect_radius`, on Toa'uma's new `overcharged` signal (Honorblade or not); `draw_infect_radius` is gone | v1.9 #11, v1.12 #3 | Same |
| 6 | **Each role has its button** on the shared loop: Set binds to the first (LMB / RT), Move to the second (RMB / LT), Break to the third (Q / Y). A Surge whose button is taken binds to the first free one; bindings never move once made. Meteor's Heave and the Doomhunter's Lunge move to the second button; Earthshaper's Sentinel keeps it (the free one); Plaguebringer is unchanged. Off the loop a Surge takes the first free button as before | v1.12 #5, Loadout | "The three skill buttons are Set, Move and Break in every kit" (your call to fix, 2026-12-13) |
| 7 | **Passives carry a role too**, by what they do for the loop. Weapons that strike are **Break** (Breaking Stroke, Harrow, Shardfall, Tremor); what seeds or holds ground is **Set** (Culture, Miasma, Rampart Pulse, Stone Skin); Second Wind is **Move**. They take no button; the role shows in the breaker's offer ("Shardfall   Weapon · Break") | #1, v1.12 #5 | The ruling covers every pool skill |
| 8 | **Rooted Landing's bane** becomes launches ×**0.9** (`launch_mult`, distance and height) instead of the Draw ×0.75, which cost nothing once the Draw was cut | v1.9 #11, v1.12 #3 | A culture bargain must cost something on the loop |

### v1.15 — 2026-12-14 (P2-31, second part: one camera)

Builds Design Doc §12 Camera ("one camera behaviour for every Aspect; an Aspect changes only its framing and aim aids") on v1.13 #11, which took the cursor camera for Meteor as the first step. The projection (orthographic, v1.11 #14, reopened by P3-05) is not decided here.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Every shared-loop Aspect plays on the cursor camera**: the mouse is free and confined to the window, the cursor (or the right stick's reticle) is a point on the ground, every Surge aims and places at it, middle-drag and the D-pad orbit. `CameraProfile.Mode` is FOLLOW (the default rig, for Aspects off the loop) or CURSOR; a profile now carries only the framing, the cursor's numbers (the same in every profile) and the aim aids | v1.9 #1–#6 (P2-17), v1.13 #11, Design Doc §12 Camera | One behaviour, so a hand trained on one kit works in the next |
| 2 | **Framing per Aspect is unchanged**: Earthshaper and Meteor 14 m at −60°, fov 65 (`overhead.tres`); the Doomhunters 10 m at −40°, fov 70 (`lock.tres`, the default rig's numbers, now its own); Plaguebringer 13 m at −45°, fov 72 (`observer.tres`) | v1.9 #1 | "An Aspect changes only its framing and aim aids" |
| 3 | **The Doomhunter's lock is an aim aid** (`CameraProfile.lock_aid`): F / right-stick click still takes the nearest commander within 30 m; Lunge, Rend, Harrow and Pitfall still take the locked commander; the HUD still reads Locked; the camera still leans 35% of the way to it and pulls out with the distance. **It no longer turns the camera** (was 240°/s toward the target, orbit input ignored): the yaw is the player's in every kit. With nothing to hunt, Lunge aims at the cursor | v1.9 #3–#4 | A lock that swings the view moves the cursor's ground point under the hand, and was a second camera behaviour |
| 4 | **Plaguebringer gets the cursor**: Spore Burst, Fade and Bloom's kit aim and place at it, at the observer's wide framing | v1.9 #6 | Same |
| 5 | **The velocity follower is removed** from the rig and the profiles (`follower.tres`, the yaw ease, the speed pull-out and pitch, the landing lead). The shared airborne pull-out (+3 m, P2-12) and Heave's aim view stay | v1.9 #5, v1.13 #11 ("stays in the rig until P2-31 settles the one camera") | No Aspect has used it since 2026-12-04 |

### v1.16 — 2026-12-14 (P2-31, third part: the kits' gaps)

Design Doc §12: "Gaps in today's kits (Earthshaper has no Move, Meteor and Doomhunter no Set) are filled". Placeholder picks and numbers, built ahead of the Meteor proof on your instruction to continue P2-31 (2026-12-13); each is yours to keep, swap or drop. The picks are yours (2026-12-14: "Pool picks, Sentinel to pool").

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Meteor's Set is Cairn** (new Surge, Stoneward, Cohesion, Blade-eligible, **8 s** cooldown): a lure stone at the cursor, at most **9 m** out (a level-1 tap of Heave reaches it). The swarm within **8 m** bunches on it instead of chasing Taln for **5 s**; it can't be broken; one at a time. Levels 2–9 add +0.5 m pull and +0.5 s each; overcharge lengthens its life. It is Carrion Call's behaviour in stone (both raise a `LureStone`). Meteor's kit: Impact, Cairn (LMB / RT), Heave (RMB / LT) | §12, Meteor kit, v1.14 #6 | "He picks where it bunches": a Set that makes the crowd the next landing falls on |
| 2 | **The Doomhunters' Set is Pitfall**, from their own pool entries (v1.9 #9): roots everything within 3 m of the locked or nearest commander within 14 m for 2 s, or 6 m along the aim. Kit: Rend, Pitfall (LMB / RT), Lunge (RMB / LT). Pitfall stays in the breaker pool for the other Aspects; an Aspect is never offered what it holds | §12, Doomhunter kit, v1.9 #9 | It holds the commander's crowd together under it, which is what the kill collapses |
| 3 | Meteor and the Doomhunters keep the Break button (Q / Y) free: their breaks are the landing and the kill. A Break Surge from the pool (Upheave, Scatter) binds there | v1.14 #6 | Unchanged; stated because the kits now fill two buttons |
| 4 | **Earthshaper's Move is Spring Stone; Sentinel leaves the kit for the breaker pool** (as Warden did, v1.13 #4). Kit: Breaking Stroke, Bulwark (LMB / RT), Spring Stone (RMB / LT), Collapse (Q / Y): Set, Move, Break. Spring Stone's numbers are unchanged (a pad 3 m out throwing 10 m, 8 s, two at once, 6 s cooldown) and Collapse still spares its pads (v1.13 #3). It stays in the pool for Meteor. The pool is 20 skills; the Earthshaper's side of it is one Weapon and four Surges (Palisade, Mend Stone, Warden, Sentinel), so its offers show its own skills about half the time (was a third) | §12, Earthshaper kit, v1.13 #4, v1.9 #9 and #13 | Three buttons: the second Set gives way to the Move |

**Open call, closed by v1.18.** A pool Surge whose role's button is taken bound to the first free button, and to none when all three were taken, so it couldn't be cast. Ruled 2026-12-14: with every button taken it replaces the Surge on its role's button, which is benched.

### v1.17 — 2026-12-14 (P2-31, fourth part: the pace retuned)

The shared loop made Surges free and breaks the main income (v1.12), so the ×0.4 of v1.10 #16 now runs fast. Bot sweeps, 3 seeds per Aspect on the kits of v1.16, Invest presses per 10 minutes of play against the ~9 target (v1.10 #15):

| `income_scale` | Earthshaper | Meteor | Shade | Bastion | Plaguebringer | Median |
|---|---|---|---|---|---|---|
| 0.4 (v1.10 #16; Earthshaper and Plaguebringer on the v1.14 kits) | 17.5 | 16.0 | 5.5 | 12.3 | 21.3 | 16.0 |
| 0.2 | 8.4 | 7.7 | 5.2 | 7.9 | 12.1 | 7.9 |
| **0.23** | 9.5 | 9.5 | 10.3 | 9.3 | 15.3 | 9.5 |
| **0.23**, the Earthshaper on its v1.16 #4 kit (Spring Stone in, Sentinel out) | 12.1 | | | | | 10.3 |

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Slice income ×0.23** (`RegionTuning.income_scale`, was 0.4). Base amounts, level costs and the gray-box station (×1) are unchanged | v1.10 #16, §2.2 | Meteor and both Doomhunters land within 1.3 of ~9 presses per 10 minutes; the Earthshaper read 9.5 with Sentinel in its kit and 12.1 without |

**Open, not changed.** The Plaguebringer stays fast at any one scale (15.3 at ×0.23, 22.5 in Tier III): Bloom's breaks pay more than the other kits' as the crowd grows. That is a kit number (Bloom's reach or damage, or the break's crowd factor for it), not the slice's income, and wants your playtest first. Per tier the pace still falls in Tier III for the Earthshaper, Meteor and the Doomhunters (4.4–6.6), as the level cost outgrows the income. Three seeds a cell: Shade moved from 5.2 to 10.3 between ×0.2 and ×0.23, which is seed noise, not the scale. The Earthshaper's two rows are the same three seeds on two kits; its bot now walls and collapses without towers, and one cycle of the three took 10 presses. The scale was not moved again for it. Bots, not players; they report and tune nothing by themselves.

### v1.18 — 2026-12-14 (P2-31: the pool rule; **REPLACE ruled** 2026-12-14)

v1.16's open call, built three ways so it could be picked. **You picked REPLACE ("Replace, with a bench", 2026-12-14)**; `LoopTuning.pool_surge_rule` in `loop_tuning.tres` is set to it. The other two stay behind the switch.

| # | Rule | What the player meets | Cost |
|---|---|---|---|
| 1 | FIRST_FREE (v1.14 #6, until this ruling) | With every button taken, a Surge from a breaker is owned and levelled but has no button | Dead picks: every Surge offer for the Earthshaper and the Plaguebringer, and for Meteor and the Doomhunters after one more Surge |
| 2 | **(ruled)** **REPLACE** | With every button taken, the new Surge takes its role's button; the Surge there is **benched** (still owned, keeps its level, off the buttons). The offer says so: "Sentinel   Surge · Set   replaces Bulwark". While a button is free nothing is replaced (v1.14 #6 as before) | A kit's own skill can be pushed out, its break included (a Break from the pool replaces Collapse or Bloom); a benched Surge can't come back this cycle. §12's reading: "a skill from another kit fills a role the player already knows" |
| 3 | NO_OFFER | A breaker never offers a Surge that would have no button; its three options come from the rest of the pool (Weapons, passives, and Surges while a button is free) | The Earthshaper and the Plaguebringer never see a pool Surge, so their hybrids come only from Weapons, passives and bargains |

Not built: **a swap key** on top of REPLACE (benched Surges cycle back onto their role's button on a press). It needs an input per role or a held modifier, which is an input-map decision; say so and it is the next step after REPLACE. Also not decided here: whether a benched Surge should still be offered levels on the Invest menu.

### v1.19 — 2026-12-14 (P2-32: the playtest pass)

Found by watching each kit's bot play in a rendered window and reading its telemetry. Nothing here changes a kit, a number or the design; it makes the loop show itself and be measured.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | A kit whose break takes no button names it on the HUD's Break row with what sets it off: "Break  Impact  land on a crowd" (Meteor), "Break  Rend  kill a commander" (the Doomhunters). A Surge taken onto that free button shows as any Surge row. Heave's row says "hold: aim" (v1.13 #13), not "hold: overcharge" | `hud.gd`, `ui_text.gd`, `Loadout.passive_break()` | Both kits showed an empty "— [Q / Y]" row, so nothing on screen said what their break was; Heave's row named a hold it doesn't have |
| 2 | A break that caught kills says so on the HUD's field panel for the notice time ("Break  12 caught"). Its bonus mote carries its own tag (`BreakPayout.MOTE_TAG`) and is logged as `break` income, apart from `kill`. Telemetry gains a `break` event (kills, bonus) and the summary a `breaks` entry (opened, kills, bonus dropped, bonus that sank); the bot runner prints a break table per Aspect | `break_payout.gd`, `graybox_station.gd`, `hud.gd`, `telemetry_recorder.gd`, `telemetry_analysis.gd`, `run_bot.gd` | The payout that the whole loop turns on (v1.12 #1) was neither shown to the player nor recorded: it was counted as kill income, so no report could say whether a kit's break pays |
| 3 | A benched Surge (v1.18) isn't offered a level on the Invest menu | `leveling.gd` | It is on no button and there is no swap key, so a level there was a dead pick |
| 4 | The Surge rows sit right of the status panel when that panel reaches under them, and a notice sits under the field panel however many lines it has | `hud.gd` | At the project's window size the "Invest [Tab / Back]" mark ran under the Strain row, and a notice was drawn over the field panel's third line |
| 5 | The slice bots can walk to motes (`run_bot.gd --collect`; off by default) | `slice_bot.gd`, `run_bot.gd` | See below |

**What the break table shows (3 seeds per Aspect, income ×0.23, the bots of v1.17).** Per cycle, the bots of v1.17 on the merged kits:

| Aspect | Breaks that caught kills | Kills per break | Bonus that sank | Income: breaker's fall / kills / break bonus / ambient | Presses per 10 min |
|---|---|---|---|---|---|
| Meteor | 75 | 9 | 75% | 68% / 9% / 10% / 10% | 9.5 |
| Earthshaper | 16 | 22 | 77% | 49% / 22% / 11% / 13% | 7.0 |
| Doomhunter, Shade | 3 | 18 | 8% | 26% / 38% / 12% / 10% | 5.8 |
| Doomhunter, Bastion | 3 | 26 | 7% | 31% / 38% / 12% / 10% | 8.6 |
| Plaguebringer | 15 | 47 | 56% | 36% / 39% / 7% / 5% | 17.6 |

Three things stand out. The break's bonus is 7–12% of what any kit earns, while the flat payment for a breaker's fall is 26–68%: under the bots, walking the route pays more than the loop does. The kits that break at range or leap away (Meteor, Earthshaper, Plaguebringer) leave more than half of the bonus to sink; the Doomhunters, who stand where the commander falls, lose under a tenth but break three times a cycle. And the Plaguebringer's pace comes from its kills (v1.11's blight income), not from Bloom's bonus. Shifting income from the breaker's fall to the break (`breaker_income` down, `break_bonus_per_kill` up) is a change to where the reward sits, so it is yours to call; nothing is changed here. The presses differ from v1.17's table (Earthshaper 12.1, Shade 10.3 there): those were measured before REPLACE (v1.18), and three seeds leave a wide spread.

**What that means for the pace (v1.17).** The slice bots pick up only the motes that lie on their way, and the bonus mote is dropped outside the pickup radius on purpose (v1.12), so most of it sinks. v1.17's ×0.23 was tuned on those bots. A player who walks through what a break dropped collects more than they do, so a player's pace is above the table's by an amount no bot run gives: the bot that walks to motes (#5) dies more and earns little more, so it isn't a better model yet. The scale is left at 0.23 until a playtest says where a player lands.

### v1.21 — 2026-12-21 (P2-33: the lane map, first playable of the single-player MOBA direction)

**Direction ruled 2026-12-20**: Taln goes "more like a single-player MOBA" (Meteor with golf-style mechanics; the Doomhunter replaced by a summons kit; the Plaguebringer running between lanes and infecting minions; the Earthshaper blocking lanes with construction Health). This version builds only the smallest test of it, beside the slice and changing nothing on it. Every number is a first-playable placeholder in `lane_tuning.tres`. (v1.19 is P2-32's; v1.20, its income shift in PR 10, was closed unmerged 2026-12-21.) The Design Doc's loop, the Narrative Bible's picture of Taln alone against an endless swarm, and the Phase 2 gate are **not** rewritten here: those are flagged decisions.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The lane map**: a flat 128 m gray box. The Well's heart in the south, three breaker sites in the north, a 20 m lane from each down to an open court before the Well, and 2 m high ground between and beside the lanes that blocks the swarm and that Taln reaches only by a Heave. No outposts, camps, gates or launch pads. It is not the main scene | `scenes/lane_map.tscn` (generated by `tools/build_lane_map.gd`), `LaneMap` extends `BraizeSlice`; each lane is a `Region` | The brief's first playable: does choosing a lane make a run tense? |
| 2 | **Waves**: 8 s in, then every 30 s, every standing breaker sends a wave down its lane: 8 walkers, +1 per wave already sent, a commander with every 4th, at the spawner's clock multipliers. The spawn budget is off; nothing despawns | `LaneMap.send_wave`, `LaneTuning` waves group | A lane is a place where a crowd is known to be, moving in a known direction |
| 3 | **The swarm walks to the Well, not to Taln**: no Awareness node; the lane map gives the swarm the heart as its known position every frame. A walker within 7 m of Taln turns on him only while he stands at lane level (within 1 m of the floor, not airborne); on the high ground he draws nothing | `LaneMap._point_swarm`, `_move_scent` (a lure that follows him) | Lanes need a goal that is not the hero; the high ground is a safe tee |
| 4 | **The Well's heart has Health** (900). Each enemy that reaches it hits it once for its contact damage and is spent (no mote, not a kill). Broken by the swarm, the cycle ends **Closed** | `WellHeart` (a `Structure`), `LaneMap._on_heart_crumbled` | A base to lose; Health reads as walkers let through |
| 5 | **A breaker falls to holding**: 25 s of Taln standing in its site, in all (leaving keeps what was done). A kit break made inside the site takes 0.5 s off per kill. It pays the breaker income and offers kit as on the slice, and its lane sends no more waves. All three fallen ends the cycle **Held** | `LaneMap._wear`, `_fell`, `_on_break_closed` | A way to end a lane that every kit has; landing on a fresh wave at the breaker is Meteor's best play there |
| 6 | **Heave's charged shot, on the lane map only**: held, no aim view. The throw follows the cursor and its landing runs out from 2 m at 9 m/s, through reach and into the overcharge (still Toa'uma's colour, still its Strain), until release. A charged shot's arc peaks at apex × (distance / reach), no lower than 0.35 of apex, so power is height and height is the landing's weight; the ring shows Impact's strike at that landing. A tap still lands at the cursor at the full arc. On the slice Heave keeps v1.13 #12 | `Heave.charge_rate`, `charge_min_apex`, `_charge`, `apex_for`; set by `LaneMap.reset_for_cycle` | The brief's golf shot: hold for power, read the green. Timed meter or hold-to-charge is still an open call |
| 7 | **The landing's weight, on the lane map only**: a striking landing leaves a crater 0.7 of its strike's radius for 6 s and shows its count ("8 struck") for 1.4 s; hitting 4 or more holds the world at 0.05 speed for 0.07 s of real time. Presentation only | `LandingWeight`, `LaneTuning` landing group | The playtest called Meteor "fine"; its landings had no weight |
| 8 | **HUD on the lane map**: the Well's Health and the next wave's countdown; a row per lane with its crowd, how far its nearest walker is from the Well, and what its breaker still needs; the lane Taln is in is marked and shows the way to its breaker | `Hud._lane_lines`, `UiText.LANE_*`, `LaneMap.pressure` | There is no minimap yet; which lane needs him has to be readable |
| 9 | **A map launched by hand loads itself again** for its next cycle | `Cycle.scene_override`, set by `LaneMap._ready` when it is the session's scene | The between-run screen would otherwise load the slice |

Not built, and not decided: allied minions, outposts, camps, fog of war, a minimap and a wider camera, the respawn delay at the Well (a Return still plays as on the slice), the Earthshaper, Plaguebringer and Summoner on lanes, and a pace: the plain bot (`tools/bots/run_lane_bot.gd`) reports, it does not tune.

### v1.22 — 2026-12-21 (P2-33: the far shot, a view to test)

**Asked for after the first lane-map playtest (2026-12-21)**: "I want to see the whole map when I charge up for heave. I want to move FAR. Right now we should try testing out that view, but later we can build it into progression." This is that test: on from the start for every Meteor on the lane map, behind `lane_tuning.tres`. Earning the view and the reach through progression is not built. Every number is a placeholder.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The wide view**: while Heave charges on the lane map the camera pulls out until the whole map is in frame (pitch −75°, 8% room around it, blended at 5 /s), centred on the map and not on Taln. It holds through the flight and comes back to him when he lands, or at once if the charge is cancelled. The cursor still aims the throw | `CameraRig.begin_wide_view`, `end_wide_view`, `_wide_arm`; `CameraTuning` wide view group; `Heave._wide`, set from `LaneMap.map_bounds` when `LaneTuning.heave_charge_wide_view` | A shot that crosses the map has to be aimed on a view of the map |
| 2 | **The far shot** (changes v1.21 #6): the landing's rate starts at 9 m/s and grows by 25 m/s² while held, to at most 180 m, and never past 1 m inside the map's edge. It is no longer capped at the overcharge's reach; past reach it is still the overcharge, in Toa'uma's colour, with its Strain | `Heave.charge_accel`, `charge_max_reach`, `charge_bounds`, `charge_limit`, `_inside_bounds`; `LaneTuning` Heave group | "I want to move FAR": a short hold is still a short hop, a long one crosses the map |
| 3 | **The arc stops rising at 14 m**: a charged shot's apex is still apex × (distance / reach), but no higher than 14 m, so Impact's strike tops out where a 14 m fall puts it (v1.21 #6 had no ceiling because the reach had one) | `Heave.charge_apex_cap`, `apex_for` | Uncapped, a 150 m shot would peak 75 m up and its landing would clear a lane by itself |
| 4 | **Markers grow with the view**: the arc's dots, the landing ring, the cursor's reticle and a disc on Taln (shown only in the wide view) scale with how far the camera has pulled out; the ring is never smaller than that scale and stays at the landing through the flight. Presentation only | `CameraRig.marker_scale`, `Heave._show_arc`, `_show_mark` | At 128 m across, Taln and an unscaled ring are a pixel or two |

### v1.23 — 2026-12-21 (P2-33, third part: one lane, the Well's constructs; from the first hands-on look)

**Ruled 2026-12-21** on seeing the lane map: "we need some minions on our team as well, minions should be balanced. We can also just do one lane for now". Also asked: the whole map in view while Heave charges and a far longer shot (v1.22), and, not built, setups in the manner of a tower defense rather than RTS building placement. Numbers are placeholders in `lane_tuning.tres`.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **One lane** (v1.21 #1 had three): "The Run", 28 m wide, the breaker at its north end, high ground 50 m deep on both sides. The rules still take any number of lanes (`LANES` in the builder) | `tools/build_lane_map.gd`, `scenes/lane_map.tscn` | Ruled: one lane for now, and build particular setups on it |
| 2 | **The Well's constructs**: with every wave the Well sends 4 constructs (+0.5 per wave already sent) down each standing lane, mustered 8 m in front of it. A construct has 48 Health, walks at 3.6 m/s to the breaker, closes on any enemy within 7 m and strikes toward it once a second for 8 in a 40° cone 1.4 m long. Walkers within 4 m attack it. Its kills drop motes as any kill does. Each construct standing in a breaker's site wears it 0.05 s a second | `AllyConstruct` (a `Structure`), `LaneMap._send_allies`, `LaneTuning` allied group | Ruled: minions on Taln's side, balanced |
| 3 | **What balanced means here**: with Taln away the line holds on the enemy's half for about 8 minutes (one run: the foremost construct 59 to 87 m from the Well, the Well untouched, the breaker worn 21 of 60 s), then the waves' faster growth (+1 a wave against +0.5) wins and the Well falls at about 12 minutes. Measured on one seed with a throwaway probe; not a tuned pace | `lane_tuning.tres` | The hero is the difference; Braize's clock is the pressure |
| 4 | **The breaker's hold is 60 s** (v1.21 #5 had 25) | `lane_tuning.tres` | One breaker ends the cycle now; constructs wear it too |
| 5 | **The HUD's lane row** adds the Well's constructs on the lane and how far the foremost has got | `Hud._lane_lines`, `UiText.LANE_OURS`, `LaneMap.pressure` | The line's place is the thing to read |

With one lane a fallen breaker ends the cycle, so the kit offer and "a fallen lane sends no wave" are not reached on this map and their checks are gone with the other lanes.

### v1.24 — 2026-12-21 (P2-33, fourth part: setups on fixed spots, raised by landing on them)

**Ruled 2026-12-21**: "focus on adding in particular setups. Maybe not as RTS in terms of building placement, but more of a tower defense", and, of three forms offered, "Land a Heave on the spot". Every number is a placeholder in `setup_tuning.tres`.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Six fixed spots** on the lane, two each for a tower, a wall and a mending stone, 40 to 75 m from the Well. A spot is a 3.5 m ring; its setup stands beside the ring, not in it | `SetupSpot`, `SPOTS` in `tools/build_lane_map.gd` | Ruled: setups in fixed places, no free placement |
| 2 | **Landing is building**: a landing inside the ring does work, 1 for a fall of 23 m/s or more within 1.2 m of the middle, less in proportion to a softer fall and down to 0.4 of it at the ring's edge. Level 1 takes 0.5 (one good plain Heave), level 2 another 1.5, level 3 another 2.5. A spot rests 8 s after a landing. It costs no Investiture | `SetupTuning.work_for`, `SetupSpot.land` | The far shot gets greens to aim at: accuracy and height both count, and the rest sends him to the next spot |
| 3 | **A landing repairs** 0.6 of the setup's Health per 1 work; a level raised is raised whole. The swarm breaking a setup takes its spot back to bare ground | `SetupSpot.land`, `_on_crumbled` | Upkeep is the same act as building |
| 4 | **The setups**: the tower strikes the nearest enemy within 14 m every 1.4 s for 10, 16 or 24 by level in a 1.6 m burst; the wall is four posts sharing 360, 600 or 900 Health that hold walkers near it while the Well's constructs walk through; the mending stone gives every construct within 10 m 2, 3.5 or 5 Health a second. All are lures with Health | `SentinelTower`, `SetupWall`, `MendingStone` | Kill, hold, sustain: the smallest set where the pairing matters |
| 5 | **Names on the spots**: setup, level, how far the next is, its Health when hurt, at the window's resolution in the play view and the whole-map view | `SetupLabels`, `UiText.SETUP_*` | The far shot is aimed by them |
| 6 | **A commander the constructs or a tower kill offers no bargain** (changes v1.23, which left it): it still counts and drops its mote. Only Taln's own kill is a `commander_killed` | `LaneMap._on_died`, `Structure.striking` | The offer paused the run wherever he was, for a kill he had no part in |
| 7 | **The whole-map view is as bright as the play view** (changes v1.22 #1): the fog thins as the camera pulls out and comes back with it | `CameraRig._thin_fog`, `CameraTuning.wide_clears_fog` | Fog hides by distance; from the far camera it hid the walls, the constructs and the lane's edges |
| 8 | **Waves are 10 walkers, +1.5 a wave** (v1.21 #2 had 8, +1), and **a construct wears a breaker 0.02 s a second** (v1.23 #2 had 0.05) | `lane_tuning.tres` | On one seed in two the constructs felled the breaker by themselves in 7 minutes with Taln away; the line has to need him |
| 9 | **The far shot charges slower** (ruled 2026-12-21, "Slow it down"; changes v1.22 #2): its rate grows by 8 m/s² (was 25). A setup ring 30 m off is in range for about 0.3 s, and the whole map takes about 5 s | `lane_tuning.tres` | At 25 a ring that far off was in range for 0.2 s |

**Measured, with Taln himself away** (a throwaway probe, placeholders not a tuned pace): with no setups the Well fell at 7:08 and 8:00 on seeds 1 and 3. With one middling landing every 15 s on the neediest spot (0.65 of a fall's full speed, 1.8 m off the middle) the Well still stood at 15:00 on seeds 1 and 2, down to 119 and 274 of 900 Health, with 33 and 38 setups broken on the way. Neither case fells the breaker (at most 17 of its 60 s worn). How it plays with a person fighting is not measured.

### v1.25 — 2026-12-22 (P2-33, fifth part: outposts before the breaker)

**Ruled 2026-12-22**: after a run that felled the breaker in 85 s with no setup raised ("Was v easy"), "We can build things out slowly", and, of the bits offered, "Outposts on the lane" first. Every number is a placeholder in `lane_tuning.tres`.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Two outposts** stand on the lane, 66 and 86 m from the Well along it, on alternate sides, each with setup spots before it. **The breaker can't be worn while either stands** (changes v1.21 #5), by holding, by a kit break or by constructs | `LaneOutpost`, `OUTPOSTS` in `tools/build_lane_map.gd`, `LaneMap.is_open` | Walking straight to the breaker skipped the map |
| 2 | **An outpost is shut until a construct stands in its 6 m ring.** It has 90 Health. Open, a landing in the ring wears it by up to 14 (a fall of 23 m/s on the middle; softer in proportion, 0.4 of it at the edge), then it rests 4 s; each construct there wears it 0.1 a second. What is worn stays worn. They fall in order, the one nearer the Well first, and each pays 90 Investiture before `income_scale` | `LaneOutpost.land`, `tick` | The line has to get there, and Taln has to be there with it |
| 3 | **Outposts and standing breakers strike**: every 1.5 s, within 10 m, they mark a 1.8 m circle under the nearest construct, or under Taln when none is in range, and strike it 0.7 s later for 12 on constructs and 18 on Taln. He is safe in the air, on the high ground and out of the mark | `LaneGuard` | Constructs draw the fire, so going in without them costs; the mark can be stepped out of |
| 4 | **Constructs march to the outpost in front** and hold there, up the lane's middle, and on to the next when it falls (changes v1.23 #2) | `LaneMap._route`, `AllyConstruct.march` | The front is where the next thing to break is |
| 5 | **The HUD's lane row and the names on screen** give the outpost in front, its Health and what it needs: "bring constructs", or "land on it" | `UiText.LANE_OUTPOST`, `OUTPOST_*`, `SetupLabels` | The rule has to be readable in play |
| 6 | **The telemetry** adds landings on outposts and setup spots, an outpost's fall, and to the lane map's snapshots where Taln is, the Well's Health, the outpost in front and the hold left | `TelemetryRecorder` | The 85 s run could not say where he stood |

**Measured with the lane bot and Taln unhurt** (`--unhurt`, so a bot's clumsiness doesn't end the run; plain Heaves only, seeds 1 and 2): following the constructs, Held at 10:10 on both, the Well at 717 and 757 of 900. Going straight to the breaker and staying (`--rush`), Closed at 12:02 and 10:03 with one outpost down. Without `--unhurt`, at earlier outpost numbers, the bot died out in 3.5 to 5 minutes either way. A person's time is not measured; the target is 8 to 10 minutes.

### v1.26 — 2026-12-22 (P2-33, sixth part: what strikes him is shown, constructs come more often)

**From Jamison's run of v1.25** (3:59, three Returns, the near outpost down at 3:45, no setup raised): "Wasn't sure why I was dying at first, and minions are a bit slow in coming. Might want a few more or for them to spawn more frequently", and "In general a good addition to the loop". The log shows most of his Health going in steps of 18, an outpost's strike, while he waited beside it for constructs; each group of constructs died to the same strikes at one moment. Numbers are placeholders in `lane_tuning.tres`.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **A strike shows where it comes from**: while an outpost or a breaker marks, a line runs from its top to the mark and the mark fills | `LaneGuard._show_mark` | A ring alone did not say what was hitting him |
| 2 | **What strikes him is named**: "Outpost struck you -18" as it lands, "strikes you until constructs come" on the outpost while it has no construct in reach, and, standing up from a Return, what struck him since the last one, most first | `LaneMap.taln_struck`, `taln_stood_up`, `UiText.STRUCK_*`, `Hud` | Dying has to be readable |
| 3 | **Constructs come on a clock of their own**: 4 every 15 s from the start of the cycle, +0.5 for each wave already sent (changes v1.23 #2, with each wave) | `LaneTuning.ally_send_interval`, `LaneMap._run_map` | Asked for |
| 4 | **They hold apart**: abreast up the lane, then 2.3 m from each other on the Well's side of an outpost's ring, so one strike hits one of them (until a group outgrows the arc) | `LaneMap._route`, `ally_hold_spacing` | One strike hit the whole group, so a bigger group would have died as fast |
| 5 | **Rebalanced for twice the constructs**: waves grow by 2.2 (v1.24 #8 had 1.5), an outpost has 120 Health (v1.25 #2 had 90) and a construct wears it 0.03 a second (had 0.1) | `lane_tuning.tres` | With the old numbers the map fell to 3:30 and going straight to the breaker worked again |
| 6 | **A commander his landing hit in the last 10 s is his kill**, whoever ends it (changes v1.24 #6) | `LaneMap._on_landed_by_commander`, `assist_seconds` | He fought one for 10 s and a construct took the last blow and the bargain |
| 7 | **Every enemy that reaches the Well costs it a hit** (fixes v1.21 #4): one that came in on the same tick as another was spent without its hit counting | `WellHeart.take_damage` | A check caught it, once in five runs |
| 8 | **The telemetry** adds what struck him, in the snapshots and as he stands up | `TelemetryRecorder` | The log could only suggest what killed him |

**Measured with the lane bot** (one cycle a seed, plain Heaves only, Taln unhurt). Following the constructs: Held at 7:23, 11:23 and 9:09 on seeds 1 to 3. Going straight to the breaker and staying: Closed at 14:05 on seed 1, Held at 12:10 on seed 2, so slower than playing the lane and needing him never to be hurt there. With Taln away the Well falls at 9:07 (seed 1). The spread between runs is wide, and a person's time is not measured.

### v1.27 — 2026-12-22 (P2-33, seventh part: enemies that need setups)

**Ruled 2026-12-22** (Jamison): "Build enemies first", over playing v1.26 again, then of the playable demo of this part (https://claude.ai/artifact/2z6ou87ggivoowp8i5QuBs) "Okay ay that's fun I like it". The game's numbers are not the demo's: with the demo's wave sizes the Well fell in 3 to 5 minutes here. Every number is a placeholder in `lane_tuning.tres`, `setup_tuning.tres` and `game/data/swarm/`.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **A wave walks out over 14 s**, 4 walkers at a time across 20 m of the lane (changes v1.21 #2: all at once). It is 10 walkers, +1.5 a wave (v1.26 #5 had 2.2), a commander with every 5th (had 4th) | `LaneMap.send_wave`, `LaneTuning.wave_spread`, `wave_group`, `wave_half_width` | One landing cleared a whole wave, so nothing else was needed |
| 2 | **The brute**: 200 Health, 2.2 to 2.4 m/s, 3 times its damage to structures (48 a blow), 48 to the Well. It never turns on Taln. The tower answers it | `brute.tres`, `SwarmType.structure_damage_mult`, `ignores_lures` | Too much Health for one landing |
| 3 | **The runner**: 20 Health, about 8 m/s, faster than Taln, 20 to the Well. It passes Taln and the constructs; only a wall, a tower or a mending stone stops it, and it hardly wears them (0.08 of its damage). The wall answers it | `runner.tres`, `SwarmType.outruns` | Gets past him while he is elsewhere |
| 4 | **The slinger**: 30 Health, stops 11 m short of a structure, a construct or the Well and throws every 1.5 s for 7. It never throws at Taln. The mending stone answers it | `slinger.tres`, `SwarmType.throw_range`, `throw_interval`, `SwarmServer.enemy_threw`, `LaneThrows` | Wears down what stands without coming near it |
| 5 | **The waves are planned**: which enemies come with each of the first ten; after those the last three come round again, a tenth larger each time. Wave 2 is the first runners, 3 slingers, 4 brutes | `LaneTuning.wave_plan`, `plan_repeat`, `plan_growth`, `LaneFoe` | Each is met alone before they mix |
| 6 | **The HUD tells the next wave and the one after**, each enemy with the setup that answers it, and a bare spot that answers the next wave turns the threat colour | `UiText.wave_text`, `SetupSpot.wanted` | Time to choose what to build |
| 7 | **Setups are stronger** (changes v1.24): tower 300/450/650 Health and 20/30/45 damage in 2.2 m; wall 800/1300/2000 Health, drawing enemies from 9 m (had 5); mending stone 240/360/520 Health, 4/7/10 a second within 16 m (had 10) | `setup_tuning.tres` | At the old numbers a built lane lasted no longer than a bare one |
| 8 | **Constructs walk in ranks of at most 8**, and each wave already sent adds 1 to a group (v1.26 #3 had 0.5) | `LaneTuning.ally_abreast`, `LaneMap._send_allies` | A late group was wider than the lane and stood stuck at its walls |
| 9 | **An outpost has 100 Health and a construct wears it 0.04 a second** (v1.26 #5 had 120 and 0.03) | `lane_tuning.tres` | With the new enemies the second outpost was out of reach |
| 10 | **What an enemy takes off the Well is its own** in the table of foes; the others as before | `LaneFoe.well_damage`, `WellHeart.hit_of` | A brute has to cost more than a walker |

**Measured with the lane bot.** Taln away, seeds 1 and 2: the Well falls at 6:52 and 5:14 with nothing built, at 9:45 and 10:10 with all six setups given at level 2 and never mended. Playing, Taln unhurt, never building: Held at 6:43 on seed 1, Closed at 8:11 on seed 2. Playing and building (`--build=all`), stopped at 13:08 and 14:08: the Well at 740 and 580 of 900, one outpost down on each. So building keeps the Well up, and this bot spends so long building that it doesn't finish the push. Whether a person has to build, and whether the choice of spot matters, is not measured.

### v1.28 — 2026-12-23 (P2-33, eighth part: the lane can be read, walls draw from across it)

**Not ruled.** Made on a branch of its own while Jamison was away, for him to take or leave after he plays v1.27. The looks can be compared on real stills at https://claude.ai/artifact/SPNo5kdY5wKFsR3czNScEW. Numbers are placeholders in `render_tuning.tres` and `setup_tuning.tres`.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The lane's floor is lighter than the high ground beside it**: 0.35 of the way from ground base to ground mid, its lit colour 0.15 of the way from ground mid to bone. **The lane map has no fog** (it had the station's, 0.02) | `RenderTuning.lane_floor_lift`, `lane_floor_lit_lift`, `lane_fog_density`, `tools/build_lane_map.gd` | Floor, high ground and walkers were all near black: the lane had no edge and walkers showed only in Taln's light |
| 2 | **The HUD draws the lane** in place of three lines of text (changes how v1.21 to v1.27 show it): the Well's Health at the left, the breaker at the right, as far as the constructs reach, the swarm where it is thick, the outposts with their Health, the setup spots by letter (in the threat's colour while the next wave calls for one, filled once raised) and Taln. Over it the next wave, under it the one thing to do next | `LaneStrip`, `Hud.lane_strip` (off gives the text back), `UiText.STRIP_*` | The text covered the outpost ahead and had to be read number by number |
| 3 | **The HUD tells only the next wave**, not the one after (changes v1.27 #6) | `UiText.STRIP_WAVE` | One line that can be read in a fight |
| 4 | **A wall draws enemies from 14 m** (v1.27 #7 had 9), so from anywhere across its lane | `setup_tuning.tres` | At 9 m building walls did worse than building nothing: runners went by on the other side |

The lane bot's counts that stood here were made with a bot that stops throwing at Strain 9. v1.30 has them again.

### v1.29 — 2026-12-23 (P2-33, ninth part: the whole map clear, setups say how they are built, one number for the waves)

**Not ruled**, like v1.28 and on the same branch. Nothing here changes how the lane plays: `wave_scale` is 1.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **While the whole map is up, the field panel and the Surge rows are gone**; Health, Agony and Investiture stay. They come back as the camera does | `Hud.wide_view_panels` (0; 1 leaves them) | They lay over the breaker at one end of the lane and the Well at the other, in the view meant for aiming across it |
| 2 | **In that view the Well, with its Health, and the breaker have names**, as the outposts and setups already did | `SetupLabels`, `UiText.MAP_WELL`, `MAP_BREAKER` | The drawn lane is out of the way then |
| 3 | **A bare setup spot says "land here"** until a first setup stands, and after that only while the next wave calls for it; otherwise its name alone (changes v1.24, which showed "Tower 0%") | `SetupLabels.text_for`, `UiText.SETUP_LAND` | No setup has been raised in any run a person has played, and 0% did not say how |
| 4 | **One number for the size of every wave**, walkers and the others alike. The lane bot's `--crowd` sets it | `LaneTuning.wave_scale` | Making the lane harder took a dozen edits |

The lane bot's counts that stood here are in v1.30, made again.

### v1.30 — 2026-12-23 (P2-33, tenth part: the camera looks up the lane, Strain says what it did, the bot's runs counted again)

**Not ruled**, like v1.28 and v1.29 and on the same branch.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **On the lane map the camera looks 3.5 m up the lane past Taln.** Not in the aim view or the whole-map view | `LaneTuning.look_ahead` (0 centres him again), `CameraRig.look_ahead` | What was coming sat under the top panel, and as much of the screen went to the ground behind him |
| 2 | **What Toa'uma did to him shows over Taln for 2 s on the lane map**: Burn, Misfire, Lurch, Echo, each with what it does in three words | `SetupLabels.felt_time`, `UiText.EFFECTS_FELT` | A throw can land up to 45° off the aim (Misfire, spec §5.3), and the only sign was a word beside the Strain pips |
| 3 | **The lane bot throws at any Strain** | `LaneBot`, `strain_budget` | It kept the slice bots' limit of 9. Nothing takes Strain off in a run and some bargains add it on every cast, so late in a run it stopped throwing for good and died |
| 4 | **The lane bot can make far throws**, off unless asked for | `LaneBot.far_from`, `far_pack`, `far_near` | It only tapped, so nothing measured the throw the map is built around |

**Measured with the lane bot** (Taln can be hurt, setups raised to level 1 and mended, seeds 11 to 20, 15 minutes at most, no far throws). These replace every count v1.28 and v1.29 gave, except the run straight for the breaker, which the fault did not touch:

| Waves | It builds | Held | Median time when held | Well at the end, of 900 | Returns used |
|---|---|---|---|---|---|
| As they are | Nothing | 7 of 10 | 6:44 | 632 | 6.1 |
| As they are | Towers and mending stones | 10 of 10 | 3:55 | 898 | 2.1 |
| As they are | Everything, walls at 14 m | 9 of 10, one still going | 5:15 | 791 | 2.4 |
| As they are | Walls alone at 14 m | 9 of 10 | 5:56 | 691 | 3.1 |
| As they are | Walls alone at 9 m | 3 of 10, three still going | 6:48 | 160 | 4.9 |
| 15% bigger | Nothing | 2 of 10 | 8:07 | 527 | 7.8 |
| 20% bigger (added later that night) | Nothing | 0 of 10 | | 473 | 9.0 |
| 20% bigger (the same) | Towers and mending stones | 10 of 10 | 4:45 | 851 | 2.5 |
| 30% bigger | Nothing | 0 of 10 | | 440 | 8.4 |
| 30% bigger | Towers and mending stones | 8 of 10, one still going | 5:59 | 587 | 3.7 |
| 30% bigger | One tower and one mending stone, nearest the Well | 2 of 10 | 7:51 | 607 | 8.1 |
| 30% bigger | One tower and one mending stone, farther up the lane | 4 of 10 | 6:14 | 349 | 6.0 |
| 50% bigger | Nothing | 0 of 10 | | 468 | 8.6 |
| 50% bigger | Towers and mending stones | 4 of 10 | 6:17 | 201 | 6.0 |
| As they are | Nothing, and goes straight for the breaker (seeds 11 to 18) | 0 of 8 | | 739 | 9.0 |

So: building pays at every size of wave, towers and mending stones most. A wall that draws from 14 m is worth building and one that draws from 9 m is worse than none. Between 15% and 30% bigger is where the bot has to build and still can; the waves stay as they are until a person has played v1.27. Two setups are not enough at 30% bigger, wherever they stand, and ten runs do not settle which spots are better. A run the bot holds takes 4 to 7 minutes, short of the 8 to 10 planned. A person's runs are not measured.

**The same with far throws** (`bot.far_from=35`: 35 m off and up, it throws itself at the setup spot it wants, at six or more enemies or any within 30 m of the Well, or at an outpost it can wear; 50 runs, the same seeds):

| Waves | It builds | Held, far throws | Held, none | Median time when held | Far throws a run |
|---|---|---|---|---|---|
| As they are | Nothing | 4 of 10, one still going | 7 of 10 | 10:07 | 7 |
| As they are | Towers and mending stones | 10 of 10 | 10 of 10 | 4:28 | 2 |
| 30% bigger | Nothing | 0 of 10 | 0 of 10 | | 3 |
| 30% bigger | Towers and mending stones | 7 of 10 | 8 of 10, one still going | 6:01 | 11 |
| 50% bigger | Towers and mending stones | 2 of 10 | 4 of 10 | 5:20 | 16 |

A far throw gains the bot nothing anywhere and may cost it a little; ten runs of each are too few to say how much. Two things work against it. Winding up, flying and waiting for the next Heave take about as long as walking 25 to 30 m (30 m: 4.5 s against 5.0; 60 m: 5.6 against 10; 100 m: 6.7 against 16.7), and each one past the overcharge's reach adds 1 Strain that nothing in a run takes off. Whether Strain should come off is open.

### v1.31 — 2026-12-23 (P2-34: the lane has sound)

**Not ruled**, and on a branch of its own over v1.30's. No spec section defined sound; the Art Direction gives three words to each skill tree (Tree visual identities, "Sound cue") and those are kept to.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The lane map plays 16 sounds.** Taln: winding up a throw, the throw, the landing, being struck, going down. His side: a setup raised, a tower's throw, a construct's blow, a setup broken, an outpost or the breaker falling, the Well hit. The swarm: a wave setting out, an outpost marking the ground, an enemy dying, and a noise of its own that grows with how many are near. And the wind | `LaneSounds`, `game/art/sounds/lane/`, `LaneSoundTuning` | He died at the first outpost not knowing why, and a hit on the Well while he is up the lane had no sign but a number |
| 2 | **Distance and side are heard.** A sound is half as loud 45 m off and leans to the side of the screen it is on. The Well, an outpost falling and a wave setting out are heard whole from anywhere | `LaneSoundTuning.carry`, `side_distance`, `side_most` | The lane is longer than the screen |
| 3 | **A strike's sound rises for as long as the ground is marked and lands with the blow** | `LaneGuard.marked`, `LaneMap.guard_marked`, `LaneSounds.STRIKE_LANDS` | It can be stepped out of by ear |
| 4 | **A longer fall lands louder and lower**, and a full one quiets the swarm and the wind for a moment | `land_speed_from`, `land_speed_full`, `duck_share` | The landing is Meteor's break |
| 5 | **Many deaths at once are heard as eight at most**, spread over 0.13 s; brutes and commanders die lower | `kills_heard`, `kills_spread`, `big_types` | One landing can kill forty |
| 6 | **M turns the sound off and on** | `toggle_sound`, the Lane bus | There is no settings menu |
| 7 | **The swarm gets dry sounds** (a skitter, drums, a rising whine), not wet, hissing or breathing ones | `art/sound/lane/picks.json` | The Art Direction keeps those for the Ashynite tree, and the Plaguebringer will stand on this lane |

Every sound is made by arithmetic in `art/sound/lane/src/synth.js`, no recordings. Each has three takes; which one the game plays is in `picks.json`, chosen on the sound page (https://claude.ai/artifact/XF1umnntEgFBrUfXP8rdnM). The takes and their levels are guesses until Jamison has heard them: they were measured, not listened to. Not covered: Toa'uma's side effects, the menus, the slingers' throws, the other three kits, the slice, any music.

### v1.32 — 2026-12-23 (P2-33, eleventh part: the end screen says how the run went, the launch pick is clear of the HUD)

**Not ruled**, like v1.28 to v1.30 and on the same branch. (v1.31 is the lane's sound, on its own branch.) Found by playing v1.27 through with nothing but keys and the mouse, from the launch pick to the end screen and into the next run.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **How the cycle went stands over the between-run screen's rows, and "Begin the next cycle" under them; only the rows scroll.** The whole panel still keeps to 85% of the screen's height | `BetweenRunScreen._build`, `fixed_height` | The button takes the focus and the panel scrolled down to it, so in the default window the screen opened with the outcome, the time and the Returns out of sight above |
| 2 | **After a run on the lane map it also says what ended it** (the breaker fell, the Well fell, or the last Return closed it), the wave, outposts fallen, setups raised from nothing and the Well's Health, **and what struck Taln over the whole run**, most first | `LaneMap.summary_lines`, `struck_in_all`, `setups_raised`, `UiText.LANE_END_*`, `LANE_SUMMARY` | A player asked why he was dying (v1.26 #1). The line after a Return is up for 6 s; this one can be read |
| 3 | **The HUD is off while the launch pick or the between-run screen is up, and the map behind the pick is covered** | `Hud._process`, `StartScreen._backdrop` | Behind the pick it showed "Station 1 / 3  Wave 1 / 9", the first Aspect's kit and an unplaced camera's view, none of it true of the run to come. Behind the between-run screen its lines ran through the summary's |

### v1.33 — 2026-12-23 (P2-33, twelfth part: the setups' names keep clear of the HUD)

**Not ruled**, on the same branch as v1.28 to v1.30 and v1.32. Seen in stills of every menu a run can bring: "Wall, land here" was half under the lane strip, and two more names lay under the panels at the bottom.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **A name over a setup spot or an outpost moves the shortest way clear of the HUD's panels**, 72 px at most. If its ring is itself under a panel or off the screen, or it would have to go further, it isn't shown | `SetupLabels.clear_of`, `CLEAR`, `CLEAR_MOST`, `Hud.covers` | A name behind a panel can't be read and muddles what the panel says. Far from its ring it would name bare floor |

### v1.34 — 2026-12-23 (P2-33, thirteenth part: a held Surge let go out of hearing)

A fault fix, on the same branch. Found by playing the lane with keys and the mouse alone.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **A Surge let go under a menu that pauses the game is dropped, uncast. One still held goes on** | `Loadout._notification`, `_drop_holds`, `SurgeBehavior.cancel_aim` | The Loadout hears no button while the game is paused. Afterwards a throw went on charging by itself with the whole map up, and a tapped Cairn was cast overcharged, for 1 Strain |
| 2 | **What he holds as he is struck down is dropped at once**, and the whole-map view with it | The same | The same during the Return: he stood up charging a throw nobody held |

### v1.35 — 2026-12-23 (P2-33, fourteenth part: his Health is over him)

**Not ruled.** On the same branch. A page to try it first, against three other screens: "What hit you", https://claude.ai/artifact/QnCyfxPabZDSzcm1GrNJTQ.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **While Taln is hurt, his Health is also a bar over his head on the lane map.** Under a third of it the bar blinks. Not in the whole-map view, and not while he is down | `TalnPlate` (`shown`, `low_share`) | On the first lane run the player didn't know why he was dying, and the only sign was a bar in the corner. Art Direction puts Taln's Health second in the readability order |
| 2 | **What struck him shows beside the bar for 1.1 s**, the swarm too: "-18 Outpost". Blows from one source add up | `TalnPlate.blow_time`, `UiText.BLOW` | The swarm's blows were not told at all |
| 3 | **The line under the lane no longer tells a strike**, on the lane map only. What struck him down is still told there as he stands up | `Hud.struck_line` | One strike was told in two places |

### v1.36 — 2026-12-23 (P2-33, fifteenth part: the landing's count)

**Not ruled.** On the same branch.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **How many a landing struck stands under the landing**, not at the top of the screen, and stays there as the camera moves on. It has a dark outline | `LandingWeight.count_at_landing` (off puts it back), `COUNT_UNDER` | At the top it covered the outpost's name and Health, which is what a landing up the lane is aimed at |

### v1.37 — 2026-12-23 (P2-33, sixteenth part: where to land)

**Not ruled.** On the same branch.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **A bare setup spot the next wave calls for turns gold**, on the ground and on the HUD's lane (changes v1.27 #6 and v1.28 #2, which had it in the threat's colour) | `SetupSpot.TINT_WANTED`, `LaneStrip.LAND` | A pink ring with a pink middle is also how an outpost marks where it will strike: one says land here, the other says get off. The Art Direction keeps that colour for the enemy (signal rules 2 and 5) |
| 2 | **An open outpost's ring is gold while a landing wears it**, and pale while it rests from the last one (it was pale the whole time it was open) | `LaneOutpost.TINT_OPEN`, `TINT_HELD` | Gold on the ground now always means that a landing there counts. The 4 s rest had no sign |

### v1.38 — 2026-12-23 (P2-33, seventeenth part: the breaker's mark)

**Not ruled.** On the same branch.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The breaker's diamond on the HUD's lane empties from the top as it is worn** | `LaneStrip.diamond` | v1.28 meant it to, and it stayed full until the end. The seconds left stand under the lane; the mark shows them at a glance |

### v1.39 — 2026-12-23 (P2-33, eighteenth part: when to land again)

**Not ruled.** On the same branch.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **While an outpost rests from a landing, its name and the HUD say "land again in 3 s"** instead of "land on it" | `UiText.outpost_need`, `OUTPOST_RESTS` | A landing in those 4 s wears nothing. Its ring already goes pale (v1.37 #2) while the words still sent him back |

### v1.40 — 2026-12-23 (P2-33, nineteenth part: the map's end)

**Not ruled.** On the same branch.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Near the map's edge the camera stops and he walks up the screen**, with 5.5 m past the edge in view at most, about what the lane's panel covers | `CameraRig.view_bounds`, `past_edge`; `LaneTuning.view_keeps_to_map`, `view_past_edge` | A first throw held up the lane to its limit lands him 1 m from the edge, behind the breaker. The camera went on 3.5 m past him (v1.30): two thirds of the screen was black and the breaker lay under the bottom panels. In the wide view and on the slice nothing changes |

### v1.41 — 2026-12-23 (P2-33, twentieth part: what a first look didn't tell)

**Not ruled.** On the same branch. Five fresh readers were shown nine stills of a run, from the launch pick to the end screen, and asked what they would do. Rows 2 to 7 are what most of them got wrong.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **On the lane a commander's offer leaves out bargains that would give this kit nothing there**, and lists no bane that asks nothing. For Meteor: Cold Trail, Shade's Patience, Silent Culture, and Patient Culture until something of his infects | `Boons.only_what_acts`, `gives`, `asks`; `LaneTuning.bargains_must_act` | Nothing searches for Taln on the lane, he has no lock and no blight. Shade's Patience was a cost alone, and so was Patient Culture. The slice's offers are as they were. Still open: noise and detection are also what some of Toa'uma's bargains cost, so on the lane those cost less than they say |
| 2 | As a run begins the HUD says for 6 s: "Take the breaker at the far end. Keep the Well standing." | `UiText.LANE_GOAL`, `Hud` | None of the five could say what there was to do. All three later readers could |
| 3 | The end screen's first line says both halves: "The breaker fell and the Well stands", "The Well fell. The breaker still stands", "No Returns left. The breaker still stands" | `UiText.LANE_END_*` | All five read "Held" and couldn't tell whether it had gone well. Held and Closed stay |
| 4 | "Your constructs, walking to the outpost" over the first of them, until an outpost has fallen; an outpost "needs your constructs" instead of "bring constructs" | `SetupLabels`, `UiText.OUTPOST_SHUT` | They were read as enemies, and "bring" as something to carry. Shown the new words, three other readers knew whose they were; how they get to an outpost was the one thing none of the three knew, so the label says it |
| 5 | Beside his Health: "Outpost hit you -18" instead of "-18 Outpost" | `UiText.BLOW` | It read as the outpost's loss |
| 6 | Heave's row on the lane: "jump; hold: farther" instead of "hold: aim". Beside the empty Strain pips, until the first fills: "far throws add to it, then some go wrong". The next wave's enemies: "2 brutes (build a tower)" instead of "(tower)" | `UiText.SURGE_ROW_LOOP_CHARGE`, `STRAIN_HINT`, `FOE_COUNT` | Nobody knew what landing meant or what Strain did, and most guessed at the brackets |
| 7 | The launch pick lights one row, the one Enter begins. The mouse takes it along once it has moved | `StartScreen` | A mouse at rest lit a second row |

### v1.42 — 2026-12-23 (P2-35, a test: a full bar of Agony makes Meteor a falling star)

**Not ruled, and off.** `LaneTuning.star_on`, or `--star` after `--` on the command line. Its own branch, on top of v1.41; with it off nothing below happens. Its small version to try first is the demo page "What a full Agony bar does".

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **A full bar isn't banked. It waits, and Meteor's next held Heave is a falling star**: no charge, the landing goes straight to the cursor anywhere on the map, 26 m up and down at three times his weight in 1.9 s, no Strain | `FallingStar`, `Heave.star_ready`, `Catalysis.keep` | On the lane no Meteor skill is a catalyst and no kit offer comes before the breaker falls, so every full bar banked itself (§3.4) and Agony did nothing he could see. A tap is still a plain Heave and keeps the star |
| 2 | It strikes within 10 m as hard as the fall makes it (171 at Impact's first level, 212 at its second, never less than 90), counts for two landings on an open outpost, resting or not, and the ground burns for 10 s at 4 a second | `LaneTuning.star_*`, `Impact.star_strike`, `LaneOutpost.land` | It has to be worth the bar. A brute has 200 Health and lives only through an early one. A closed outpost still takes nothing: constructs come first (v1.27) |
| 3 | While it is on Agony comes 5 times as fast | `LaneTuning.star_agony_mult`, `AgonyMeter.gain_mult` | At the usual rate a bar takes longer than most runs. At 5 the lane bot throws one every minute or so |
| 4 | A star not thrown by the end of the cycle banks its bar after all | `Catalysis.bank_kept` | Keeping it is never worse than having none |
| 5 | A kit without Heave and Impact is as before: its bar banks, or asks to be Welcomed, and its waves are the usual size | `FallingStar` | This is Meteor's own answer; each other kit would get its own |
| 6 | While it is on every wave is 35% bigger | `LaneTuning.star_wave_scale`, `wave_times` | One landing that clears the lane at the right moment wins this map: the constructs walk on and take the outposts. As first built (13 m, 220, four landings, Agony 8 times as fast, the usual waves) the lane bot held 10 of 10 runs with nothing built against waves 20% bigger, and 9 of 10 at 50%. As it is now it holds 9 of 10 with towers and mending stones and 2 of 10 with nothing. The same waves without the star: 2 of 10 with towers and mending stones |
| 7 | The fire is 23 small fires, 15 of them round its rim, and under the landing's count stands "The fire burns them, not you" | `FallingStar.EDGE`, `UiText.STAR_COUNT` | It was 46 lone spikes. Three of three fresh readers took them for enemies, and none could tell whether the fire hurts him |
| 8 | The notice goes once he points | `FallingStar.pointing` | It stood over the far half of the lane he points at |
| 9 | When the first star of a run has burnt out the HUD says once: "Agony fills again when you are hit, or with a crowd round you" | `FallingStar.burnt_out`, `UiText.NOTICE_STAR_AGAIN` | None of three fresh readers could say how the bar fills again |
| 10 | The telemetry logs each star: where it fell and how many it struck | `TelemetryRecorder` | |

### v1.43 — 2026-12-23 (P2-33: the count keeps clear of the HUD)

v1.42 is the falling star's, a test on its own branch.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | "N struck" stands above a HUD panel its landing has slid under (or below one at the top) | `LandingWeight.hud`, `Hud.covers` | He walks on up the lane, the landing goes down the screen, and the count was written across the Surge rows, readable in neither |

### v1.44 — 2026-12-23 (P2-33: what to pick up)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Beside the Investiture count on the lane map, until 20 are in: "pick up the white sparks" | `Hud.investiture_hint_until`, `UiText.INVESTITURE_HINT` | Three of three fresh readers of the screen took the motes for enemies and would have walked away from them |

### v1.45 — 2026-12-23 (P2-36, a test: the last breaker gets up and walks for the Well)

**Not ruled, and off.** `LaneTuning.risen_on`, or `--walk` after `--` on the command line. Its own branch, on top of v1.44; with it off nothing below happens. Its small version to try first is the demo page "How the breaker falls".

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Once both outposts are down the breaker takes 3 s to get up and walks to the Well at 1.5 m/s**, its ring, its strikes and its waves with it. Standing in its ring wears nothing any more | `RisenBreaker`, `LaneMap.risen` | A lane ended with a minute of standing still, the one part of a run where nothing is thrown and nothing built counts |
| 2 | It has 2600 Health. A landing strikes it for what Impact does to anything, half of that at the edge of its reach; a tower in reach shoots it before the swarm; a construct with no swarm near strikes it for a quarter of its blow | `LaneTuning.risen_*`, `SentinelTower`, `AllyConstruct` | Each thing he did in the run counts against it. The lane bot at the usual waves, 10 runs each: with towers and mending stones it holds 10 of 10 and stops it about 6 to 42 m from the Well; with nothing built it holds 4 of 10, and those stop it at 4 to 20 m. At 1400 both stopped it well up the lane, 10 and 8 of 10; at 2000, 10 and 8 |
| 3 | Each construct at its feet slows it (four of them to two thirds). A wall draws it from as far as it draws the swarm, and it breaks whatever setup stands in its way, 90 a second, before it goes on | `RisenBreaker` | What was built buys time as well as damage |
| 4 | At the Well it strikes the heart, 90 a second, until one of them falls | `RisenBreaker` | The lane closes as it always has: when the Well falls |
| 5 | It is the Shelf's breaker at 62% of its size. Until it gets up it squats in the ground at the lane's end; walking, it tips from foot to foot as a tripod is walked across a floor. Its bowl goes thin while he is behind it, and the beacon goes out | `RisenBreaker`, `BreakerSite.show_beacon` | It is one mesh with no bones, and a walk needs none for a test. The beacon ran through its middle, and he vanished behind its bowl |
| 6 | The HUD says it walks, how much is left of it and which way it is; on the strip its mark comes down the line; its name stands over it with what a landing just did | `Hud`, `LaneStrip`, `SetupLabels` | Three of three fresh readers of its stills said what it is, that it goes for the Well and that landing on it brings it down. None could say what happens when it gets there |
| 7 | The telemetry logs when it gets up, each landing on it and how far it has to go | `TelemetryRecorder` | |

### v1.46 — 2026-12-23 (P2-37, a test in two ways: Strain comes off within a run)

**Not ruled, and both ways off.** On its own branch, on top of v1.44 (v1.45 and v1.47 are other tests on theirs); with both off nothing below happens. §5.2 says Strain does not come off within a cycle: taking either way for good changes that, and is the user's call. The small version to try first is the demo page "What a far throw costs".

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **An outpost that falls takes all Strain off** (`LaneTuning.outpost_clears_strain`, or `--clear` after `--` on the command line), and the HUD says "Strain cleared" | `LaneMap._on_outpost_fell`, `Toauma.ease_strain` | Each far throw adds 1 and nothing took it off, so a player who throws far is at 9 for most of a run |
| 2 | **Or Strain wears off**: 1 comes off once 20 s have gone by since it last changed (`LaneTuning.strain_fades`, `strain_fade_seconds`, or `--fade`) | `LaneMap._fade_strain` | Added after the bot's first runs with #1, which did little |
| 3 | A Notice already given stays given: each pack still comes once a cycle | `Toauma.ease_strain` | Otherwise less Strain would bring more hunters |
| 4 | The line beside the empty Strain pips says which is on: "far throws add to it, a fallen outpost clears it", "far throws add to it, then it wears off" | `UiText.STRAIN_HINT_*` | |

**Measured with the lane bot** throwing far (`bot.far_from=35`), towers and mending stones to level 3, waves 35% bigger, seeds 11 to 20:

| Strain | Runs held | Time at 9 | Burn, Misfire and Lurch a run | Runs where the pack of nine came |
|---|---|---|---|---|
| Stays, as now | 8 of 10 | 59% | 6.0 | 10 |
| Clears when an outpost falls | 6 of 10 | 53% | 6.7 | 10 |
| Wears off | 8 of 10 | 22% | 3.7 | 7 |

Clearing at an outpost comes at the wrong times: the first falls at 73 to 85 s, with no Strain yet in nine runs of ten, and the second when the run is nearly over, or never. Wearing off does what was wanted, and holds no more runs, so it costs the waves nothing. The runs held are too few to tell apart, and the same seed does not play out the same twice.

### v1.47 — 2026-12-23 (P2-38, a test: a look down the lane before a run)

**Not ruled, and off.** `LaneTuning.first_look_on`, or `--look` after `--` on the command line. Its own branch, on top of v1.44 (v1.45 and v1.46 are other tests on theirs); with it off nothing below happens. Its small version to try first is the demo page "The first two minutes".

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Before a run begins the camera stands at the breaker and comes back down the lane to Taln in 7.6 s**, stopping at the breaker, the outposts, the rings nearest the Well and the Well, with a name and one line for each | `FirstLook`, `LaneTuning.first_look_*` | A run began on an empty floor with 88 m of lane out of sight. What he had to take, and what he could build, he found by walking into it |
| 2 | Nothing moves until it is over: no wave comes nearer, no construct leaves, Taln stands, the HUD is away | `LaneMap.is_looking` | The look costs him nothing |
| 3 | Any press ends it, and does nothing else | `FirstLook._input` | It comes before every run, and the tenth time nobody wants it |
| 4 | The camera stands 1.6 times as far off as in play meanwhile, and frames the ground 4 m nearer the Well than what it shows, clear of the words | `CameraRig.look_elsewhere` | Both outposts, or four rings, in one picture |
| 5 | The telemetry logs how long he looked and whether he cut it short | `TelemetryRecorder` | |

**Two fresh readers of its four stills and one who saw only the first moment of play** (Haiku; stills, not play). Both with the look said the outposts come first and the breaker after, that the Well's fall closes the lane, that a ring is landed on and what goes up, and that constructs open an outpost before a landing counts. The one without it named the breaker and the Well from the notice, and did not know how an outpost comes down, what ends a run, or that anything could be built. All three still stumble on Strain, Set, Move and Break, and the strip's T, M and W.

### v1.48 — 2026-12-23 (P2-33: four small faults, and the waves by hand)

**Not ruled.** v1.45 to v1.47 are tests on branches of their own.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **A gamepad's A confirms in the paused menus**: the input table sets `ui_accept` to Enter, keypad Enter, Space and A. It confirms there only, as v1.3 #9 meant | `setup_input_map.gd`, `project.godot` | Godot 4.7.2's own `ui_accept` holds no gamepad button, so nothing could be picked with a pad: not the Aspect, a level or a bargain. The check pressed the action, not the button |
| 2 | On the lane's strip each setup is a small picture, a tower, a brick wall or a cross, where its first letter stood; two abreast stand further apart | `LaneStrip.setup_mark`, `SETUP_GAP` | T, W and M told new readers nothing |
| 3 | Over a setup that stands: "Tower, level 1", and under it "land here for level 2  40%" | `UiText.SETUP_LEVEL`, `SETUP_NEXT` | It was "Tower 1  next 40%". Three fresh readers took "Level 2: 40% built" for something that builds itself; three others read this one right. One begun says "Wall, land here  74%" where it said "Wall  74%" |
| 4 | When every random try for a Notice's pack lands off the lane, the ring round him is searched for a place | `SpawnDirector._sweep_point` | The lane is narrow: 5 of 140 packs asked for along it found none, so the HUD said hunters were coming and none did |
| 5 | `--waves=1.2` after `--` on the command line makes every wave that many times as big for that start of the game, in place of `LaneTuning.wave_scale` | `LaneMap.waves_asked` | The first playtest was "v easy". A run that is too easy can be tried bigger at once, without a new build |
| 6 | The telemetry's first line logs what the game was started with and the wave size | `TelemetryRecorder` | A run is worth nothing later if it doesn't say what was on |
| 7 | "Your constructs, walking to the outpost" stands over one that is walking, not over one that has got there | `SetupLabels` | Seen in a run filmed with the bot: it stood over constructs already at the outpost |
| 8 | On the lane a bargain's line leaves out what does nothing there: "Armor +15." and not "Armor +15. Noise radius ×1.3." | `Boons.line_for`, `STAT_WORDS` | No one listens for him on the lane (v1.41 #1). Six bargains cost noise or detection alone, so on the lane they are free: still open |

### v1.49 — 2026-12-23 (P2-33: from his run of 2026-12-23)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | On the lane map, when a level can be bought the notice in the middle says so: "A level is ready. Tab stops the game while you pick" | HUD, `UiText.NOTICE_LEVEL` | In the run of 2026-12-23 the first level could be bought at 2:10 and was at 7:22, with up to 147 Investiture held. The mark in the corner was the only sign |
| 2 | The telemetry logs where a structure was lost | `TelemetryRecorder`, `structure_lost`'s `at` | The swarm broke all 7 walls of that run, and the log couldn't say which wall stood how long |

### v1.50 — 2026-12-23 (P2-39: the breaker's fall, and an even zoom)

His words after the run of 2026-12-23: "A little janky with the transition and I feel like it'll need more juice in the final bit."

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The camera goes out to the whole map and back in even steps**, 0.6 s each way: every moment makes the view so many times as big (changes v1.22 #1, blended at 5 /s) | `CameraRig`, `CameraTuning.wide_out_seconds`, `wide_back_seconds` | Grown metre by metre, the view doubled in its first two frames |
| 2 | Thrown under the whole-map view, the camera starts back 0.4 s before he lands (v1.22 had it wait for the landing) | `Heave.CLOSE_BEFORE` | It is most of the way back on him when he strikes |
| 3 | **A held run on the lane map ends with the fall.** The world all but stops for 0.35 s, the breaker goes into the ground, the camera pulls out to the whole lane, a light runs from the breaker to the Well in 1.6 s and takes every enemy, "Held" stands over it, and then the end screen comes: 5 s in all. Any press after 0.5 s cuts it short. The run is held and counted on the frame the breaker falls; what the light takes pays and counts for nothing, and nothing harms him meanwhile | `LaneFall`, `BetweenRunScreen`, `LaneTuning`'s fall group | The end screen covered the game on the very frame the breaker fell |
| 4 | **The breaker stands on the lane**: the Shelf's model, at 0.55 of its size, behind the ring he holds. No collision | `LaneBreaker` | There was only a ring and a thin beacon, so nothing was seen to fall |
| 5 | As each third of its hold goes the breaker shakes, leans further back and a ring flashes | `LaneMap.breaker_cracked`, `LaneFall.crack` | Holding the ring for 60 s showed no progress outside the HUD's line |

### v1.51 — 2026-12-23 (P2-34, P2-39: the end is heard)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Two more sounds, three takes each: the breaker cracks as each third of its hold goes, the second time lower; and the light down the lane swells for the 1.6 s it takes and lands as it reaches the Well. A press that cuts the fall short cuts it too | `LaneSounds`, `crack.wav`, `light.wav`, `LaneFall.light_left` | v1.50 was made on a branch without sound, so the end had only the breaker's fall and then nothing |
| 2 | While the breaker falls the swarm and the place are held to 0.35 of their level | `LaneSoundTuning.fall_share` | The world has all but stopped |

### v1.52 — 2026-12-24 (P2-40: a pause, and a bug report that files itself)

His words, 2026-12-24: "build in bug reports to rivermaker, taln, and night box (and pause option for each)".

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Esc, P or the pad's Start stops the game** on every map and shows Go on, Report a bug, Start over and Quit; the same button goes on. Pressed during the Return, a Welcome or Catalyze window or the breaker's fall, it stops as soon as that is over. Under another paused menu it does nothing. Esc still frees the mouse where the game can't stop | `PauseMenu`, made by the station; input actions `pause`, `report_bug` | The game could only be stopped by opening Invest, which needs the Investiture for a level |
| 2 | Start over loads the same map and asks for a kit again. It and Quit take a second press within 4 s. Agony still in the meter is not banked; what was banked stays | `PauseMenu.press`, `Cycle.begin_next_cycle(seed, pick)`, `ReportTuning.arm_seconds` | Both throw the run away |
| 3 | **Report a bug** (also F1, over any paused menu or in play): a box for the player's words, with what goes along shown under it before it is sent: the commit, map, kit, seed, time, how the run stands, frame rate, screen, system, graphics card and the last three error lines, with no name and no folder of the player's machine. The form says that it goes on GitHub where anyone can read it. What was written stays until it has been sent, through closing the form and starting over | `BugReport`, `ReportFacts`, `GrayboxStation.report_facts` (maps add theirs), `ErrorLog`, started by `Telemetry` | A report without the seed and the build can't be followed up |
| 4 | It is sent to an address that files the issue and holds the key to GitHub, so the game carries none. At most 16 KB, 5 an hour from one player and 40 a day for the game; past that the form says so and keeps the text | `ReportTuning` (`report_tuning.tres`) | A key inside a game that is handed out is a key handed out |

### v1.53 — 2026-12-26 (P2-40: a report isn't published)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | A bug report is filed where only the game's maker sees it, no longer as a public issue (changes v1.52 #3). The form says: "This goes to the game's maker. It isn't published." What goes with it and how it is sent stay the same | `UiText.REPORT_WHERE`; the address in `ReportTuning` files it, so nothing else in the game changed | The address was changed on 2026-12-25: what a stranger types shouldn't appear in public under the maker's name |

### v1.54 — 2026-12-26 (P2-41: every kit on one Taln)

Builds Design Doc §13. His words, 2026-12-25: "for now let's get this into the actual game, and we can test it there". It is a run of its own, `game/scenes/kit_run.tscn`; the slice and the lane map keep their rules. Its numbers live in `game/data/tuning/kits/`, and they win over any written here.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **A run of its own**: a map 180 m long with two roads, an outpost on each, and the breaker at the end. Waves of 8 to 24 come down both roads every 16 s, for the Well. Both outposts down opens the breaker; at 60% it gets up and walks to the Well along the road he isn't on. Held: the breaker falls. Closed: the Well is empty, or the breaker reaches it | `KitRun`, `kit_run_tuning.tres`, `build_kit_run.gd` | The demo page's run, which he played and liked, at the game's size |
| 2 | **Four kits on one Taln.** One is in his hand; one he puts away goes on by itself until he tells it to wait. By itself a kit never moves him, turns the view or slows the world | `Kit` and its four kits, `KitHands` | "we have the abilities switch to auto-mode when you switch out the kit"; "Auto bots should be good but still not impede on the player's control" |
| 3 | **Buttons** (on this run only; elsewhere each role keeps its button, v1.14 #6): Left basic, Right special, Q E R F the kit's abilities, Shift held under the map, Tab the whole map and back, the wheel changes kits, 1 to 4 a kit's auto, Space out of there | `setup_input_map.gd` (`kit_*`), `KitHands` | His list of 2026-12-25 |
| 4 | **Meteor**: a throw goes as far as his speeds add up to (their squares), up to 50 m/s; he comes off stone with most of his speed; landing and strike hurt by the square of his speed. A throw let go in the first moments after a landing keeps all of it. A cairn throws him on | `MeteorKit`, `kit_meteor_tuning.tres` | Momentum is Meteor's, and only Meteor's |
| 5 | **Plaguebringer**: a thorn that flies 150 m/s and hurts most in the eye; the sight zooms and walks him at 0.42 of his pace; an illness goes from one to the next; spores on the ground; a burst that chains. The burst waits 12 s, and 26 s when the kit does it by itself | `PlagueKit`, `kit_plague_tuning.tres` | "well-placed shots from a distance". With 12 s by itself, a run nobody played lost nothing at the Well in 8 minutes |
| 6 | **Earthshaper**: spikes, walls drawn along a line (from under the map too), a wall that slides until it meets stone and crushes whoever is in between, three towers on seams, towers that get up and walk; stone they break gets up and fights. **He can raise towers from the start** | `EarthKit`, `KitWall`, `KitTower`, `kit_earth_tuning.tres` | "strategic placement and minion/tower defense". A bot that started with him and no towers rarely got an outpost down |
| 7 | **Summoner in the Doomhunter's place**: shields, hounds, slings, bulls and lanterns, sent as a line with the right button; a giant made of them; the fallen get up near a lantern | `SummonKit`, `KitUnit`, `kit_summon_tuning.tres`, `kits/units/` | "summoner can be more real-time tactics", with more kinds |
| 8 | **Twelve named pairs** of what two kits do together. The first time, a card says what happened | `KitRun.combo`, `KitText.COMBOS` | He asked for the kits to be interwoven |
| 9 | **How things come**: one kit at the start, another with each outpost, the last before the breaker gets up. New things are at least 30 s apart and kits at least 60 s; after 150 s without an outpost down he gets the next kit anyway. Nothing new comes before he has used the last thing (45 s at most). A fifth row on the start screen gives all four at once, with outposts and breaker 1.8 times as tough | `KitProgress`, `kit_run_tuning.tres` | "things are introduced a bit too fast". The progression pass (Design Doc §13) replaces this |
| 10 | **Off on this run**: Agony and Catalysis, Strain and overcharge, Investiture levels, bargains, gates, awareness | `KitRun` | They wait for the progression pass, so that he can test the kits first |
| 11 | **Views**: behind the shoulder, the sight, the whole map while a throw is aimed, over the map and under it, all in perspective and one moving into the next. The view turns only when he turns it, except along a throw he aimed on the map (changes v1.15 and v1.11 #14 on this run) | `KitCamera`, `kit_camera_tuning.tres`, `kit_render_tuning.tres` | "a base over-the-shoulder third person view", and the views he named for each kit |
| 12 | **One enemy at a time in the swarm**: strike, blast, stagger, slow, lift, infect and move one, who a line goes through (and whether it is the eye), who stands in a box. An enemy type has a body height and an eye height | `src/swarm` (`SwarmServer`, `SwarmType`) | Thorns, walls and hounds each hit somebody in particular. **The library has to be rebuilt for this version** |
| 13 | `run_kit_bot.gd` plays whole runs through the same buttons and menus. Numbers 5, 6 and 9 come from it. Runs it plays take 5 to 9 minutes | `game/tools/bots/` | He asked for end-to-end testing before the next steps |

### v1.55 — 2026-12-26 (P3-01: Godot 4.8 and the shared workshop)

His words, 2026-12-25: "let's start working on those mismatches and consolidate what needs consolidation".

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Godot 4.8 in place of 4.7.2**, for the project, the checks and the art workshop. `[godot] version` in `gametools.toml` pins it, and the check runner and the workshop refuse another version. The swarm library stays as it is: godot-cpp 10.0.0 is built against the 4.7 API, and 4.8 loads it | `gametools.toml`, `project.godot`, §11.1 | The other games that share the workshop are on it, so one box and one set of tools serve them all |
| 2 | gametools 0.5.0 in place of 0.1.1 | `tools/gametools/` | Four versions of fixes: the checks run at low priority on few cores, a suite can't hang the runner, the cloud can build the art |

### v1.56 — 2026-12-26 (P2-42: how the four-kit run looks)

His pick on 2026-12-26, from four looks on a demo page: light from the cracks below. Then: "Let's have that graphics pass focus on Godot (especially 4.8)". Nothing here changes a rule or a number of play. Its numbers live in `game/data/tuning/kits/kit_place_tuning.tres`.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The light comes out of the ground**: cold through a net of cracks, red within 30 m of an outpost and 40 m of the breaker, cold again once one falls. Stone is lit at its foot and lost higher up. There is next to no light from elsewhere, but Taln's own | `KitPlace`, `kit_stone.gdshader`, `kit_place.gdshaderinc`, `kit_cracks.gdshaderinc` | His pick; Art Direction, Lighting: "light from below" |
| 2 | **Nine-sided columns** in the place of the boxes and cylinders, a row round the map and others far off, tall stones for the outposts, the Shelf's breaker for the breaker. The plain shapes stay, unseen: they are what stops him and the swarm. Past the map's edge the camera looks through what stands in its way | `KitDress`, `KitStone`, `KitFoeStone` | Art Direction, The Nine: "repetition with drift" |
| 3 | **Ice under the map**: from below the ground is dark ice with the cracks lit in it, and everybody leaves steps on it: Taln ochre, his army teal, enemies red, the ill green | `kit_ice.gdshader`, `kit_step.gdshader`, `KitPlace` | He likes the view under the map and wants it worked on |
| 4 | **Struck ground**: where Taln lands hard the ground splits, and his own light comes out of it and goes cold in 6 s. It shuts in 20 s. It shows from under the map too | `KitMarks`, `kit_strike.gdshader` (Godot's `DrawableTexture2D`) | A landing should leave something behind |
| 5 | **Haze over the cracks, a glow round what is bright, dark corners, everybody's shadow in the outposts' light, the Well's pool as one light, a black sky** | `kit_haze.gdshader` (volumetric fog), the run's Environment (glow, ambient occlusion with 4.8's multi-bounce), `AreaLight3D`, `kit_sky.gdshader` | The engine's own light in the place of flat colour |
| 6 | **Ribbons** behind thrown stones and behind Taln when he is fast | `KitLook.trail`, `kit_trail.gdshader` (4.8's `Trail3D`) | What flies is easier to follow |
| 7 | **Pixels that belong to the surface**: the ground, the ice and every stone are cut into squares of 3 cm, each one lit and shaded at its middle, so no pixel crawls when the view turns. Far off the squares double until one covers a pixel of the screen. The picture is drawn at about 720 lines (540 before) and scaled up whole: with fewer, a square is one line here and two there | `kit_pixels.gdshaderinc`, `KitPlaceTuning` (Pixels), `PixelView.set_lines` | "I do want to try to get a pixel shader working too. [...] I'm still looking for that 2.5 pixelated feel". In a slow turn 0.015% of the picture flickers from one frame to the next, against 0.006% with no pixels on the surfaces |
| 8 | **Specks in the wind** that sink into the cracks: cold, red near an outpost | `kit_speck.gdshader`, `KitPlace` | Narrative Bible, Braize: strong winds, and Investiture that pools |
| 9 | **The map is drawn as the figures are.** Squares go together in chips, rows of small stones with uneven edges, some with a lit edge and a dark one; light goes from one step to the next round whole chips, with no pattern of dots. An edge of stone steps by squares, as a sprite's does, and the line along it is one square thick. The ground is dark under everybody, in two steps, less the higher he is. Rings on the ground are cut into its squares | `chip` in `kit_pixels.gdshaderinc`, `square` in `pixel_outline.gdshader`, `kit_shade.gdshader`, `kit_ring.gdshader`, `KitPlace` | "Might want to work on a smoother juxtaposition between the map and the sprites". Ruled 2026-12-26 from a page with a switch for each part: all of it on |
| 10 | **A figure on a card is lit as the stone is**: the same light from the cracks and from struck ground, the same steps, the same line. The outline pass knows a card by a roughness of 0 and leaves it its own | `kit_card.gdshader`, `kit_card.gdshaderinc` (the pictures and who draws them: P2-44) | The same words of his |
| 11 | **The look before** comes back with `light`, `stones` and `under` in the tuning, or for one run with `--look=plain` after `--`. `--look=fast` leaves out #5's haze, glow, corners and shadows and #8's specks; `--texel=0` takes the pixels off, `--lines=360` draws half as many, and so does F2 in play | `KitPlaceTuning` | Easy to change until he has played it |

**Not measured yet**: what a frame costs on a graphics card. Drawn by a processor (the cloud has no card) a frame takes 131 ms with the look before, 320 ms with `--look=fast` and 501 ms with everything, in a window of 1280 by 720.

### v1.57 — 2026-12-26 (P2-43: what comes when on the four-kit run)

His words, 2026-12-25: "loop feels fun to play, still a bit scrambled in terms of progression and things are introduced a bit too fast". Measured first, with the bot: 15 new things in 324 s, 15 s apart at the closest, and going from one kit to another and back (cairn, Summoner, hounds, Plaguebringer, call, Earthshaper, sling, spores). **Ruled 2026-12-26: between the waves (#1), and one more kit each time (#3).** He hasn't played it in the game. Until he has, every way below stays, one number each, and all of them are on a demo page ("What comes when").

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Between the waves** (`comes` = 1, on now; ruled 2026-12-26): three waves 16 s apart, then 34 s until the next three. The quiet spell begins 12 s after the third wave, once fewer than 8 of them are within 16 m of him, or after 28 s. He gets one new thing in it: a kit if an outpost has fallen, or an ability of the kit in his hand, or that kit hits harder. Light costs nothing here | `KitProgress`, `KitRun._send_waves`, `kit_run_tuning.tres` | He can look at one new thing with nobody on him, about once a minute |
| 2 | The other two ways: **as they come** (0, v1.54 #9) and **when he asks** (2: light fills the bar, F stops the game and shows him two, he picks one) | the same; `KitMenu.ask_offer` | So that he can compare them in the game |
| 3 | **One more kit each time** (`many` = 2, on now; ruled 2026-12-26): his first run has two kits, and every run he has Held adds one, up to four. An outpost that falls when there is no kit left for him makes one of his hit harder instead. The start screen says how many this run has, the end screen what the next has. "All four" stays on the start screen and counts for nothing. The other two: always four (0), always two (1) | `KitProgress`, `Meta.kit_runs_held` (optional key in `meta.json`) | Fewer things to learn at once, and a first thing that stays between runs |
| 4 | Sizes to go with it: the first three waves have 0.6 of the walkers and runners, the next three 0.9, then 1.15 and 1.25. A run of two kits has 0.8 of them, one of three 0.9. The outposts and the breaker have 1.1 times their Health with three kits and 1.2 times with four | `set_sizes`, `waves_by_kits`, `stones_by_kits` | With quiet spells and v1.54's Health, a bot broke the first outpost before anything new had come |
| 5 | He is told of a shared button (Space, Shift, Tab, the wheel, 1 to 4) once ever, at most one while a set of waves comes, and never of one he has used | `KitProgress`, `Meta.kit_hints` | Hints were half of what came at him |
| 6 | The card of a new ability stays until he has used it, 25 s at most | `KitHud` | It was gone after 7 s, in the middle of a fight |
| 7 | **The Summoner by itself fills 3 places of its army**, not all 8 | `auto_room` in `kit_summon_tuning.tres`, `SummonKit.help` | Nobody playing, it kept the Well at 100% for 10 minutes; now about half is left by then. Without an army the Well goes in 2 |
| 8 | A bug report from this run says what came when, and when he used it first | `KitRun.report_facts` | To see from a report whether something came too fast |

### v1.58 — 2026-12-26 (P2-44: Taln, the enemies and the army, in pixels)

His words, 2026-12-26: "we can also make another thread for refurbishing the models"; "Bareheaded is good, but I do want to try to get a pixel shader working too. [...] I'm still looking for that 2.5 pixelated feel"; then, from two demo pages: "Taln in pixels: Sprites, 3 cm a pixel, 32 sides, smooth poses, map in pixels. Enemies: Empty." Nothing here changes a rule or a number of play. Its numbers live in `game/data/tuning/kits/kit_figure_tuning.tres`.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **New models**: Taln bareheaded, his arms bare, patched plate on the rest (2,130 triangles). The enemies are Empty: carapace plates round red light, and nobody inside (380 to 586). The army is stones piled on each other with his Voidlight's rim in the joints (six kinds), the Well's guards in Honor's light, wardens in Stoneward ochre (628 to 756) | `art/blender/taln`, `kit_foes`, `kit_army`, `common/figures.py` | His rulings on Taln and the enemies. He made none on the army: stacked stones are the pick on the demo page |
| 2 | **Taln's new body is in every scene**, as a mesh where nothing below applies. His skin is a new palette colour, #614333 (Art Direction v1.3) | `game/scenes/taln.tscn`, `art/palette.json` | One Taln |
| 3 | **On the four-kit run nobody sees a mesh.** Each figure is a card with a picture on it, 3 cm a pixel, from 32 sides and every 12 degrees up and down. A pixel holds which colour it is, which way it looks and how far it stands out, so the picture is lit like the ground (v1.56 #10) | `FigurePictures` (C++), `kit_card.gdshader` | "Sprites, 3 cm a pixel, 32 sides" |
| 4 | **The pictures are drawn while playing**, the first time somebody is seen from that side in that pose, and kept. No picture is on disk: 32 sides by 24 poses by every height for 13 figures would be over 100 MB. One takes 0.2 to 0.45 ms. The swarm's are drawn together on up to eight cores, the nearest first, and a frame waits 1.5 ms for them (`ms_a_frame`): whoever comes too late keeps the picture he had. Nobody out of sight gets one. 256 layers of 256 by 256 hold them (`layers`, 64 MB), and the oldest go first, never one that is on the screen | `FigurePictures`, `KitFigureTuning` | He can change a model or a pose and see it at once |
| 5 | **Smooth poses**: 24 for a stride. An enemy's legs go by the metre, so no foot slides. He stands, walks, strikes and hangs limp when thrown. Taln has thirteen: stand, run, aim, wind up, rise, fly, fall, slam, land, slide, raise, strike and down, each reached by a few pictures in between | `FigurePoses`, `KitTalnCard`, `SwarmServer` | "smooth poses" |
| 6 | Far off the pixels double in width, up to three times, so none is smaller than a line of the picture | `FigurePictures.view` | A pixel smaller than a line flickers |
| 7 | An enemy type has a `figure` and a `stride` (metres). A type without one is drawn as before, as in every other scene | `SwarmType`, `SwarmServer.set_pictures` | The slice stays as it is. **The library has to be rebuilt for this version** |
| 8 | **The look before** comes back with `on` = false in the tuning, or for one run with `--look=plain` after `--` | `KitFigureTuning`, `KitFigures` | Easy to change until he has played it |

**Not measured yet**: a frame on a graphics card. In the cloud (three cores drawing, 720 lines) with 200 enemies walking at him, after the first second, a frame waits 0.6 ms for new pictures on average and 1.4 ms at worst, and nobody waits for his; with all 200 round him and the view turning fast, it is 2.9 ms at worst and fewer than one in ten of those in sight are a frame or two late.

### v1.59 — 2026-12-26 (P2-45: what the log of a four-kit run says)

No rule and no number of play changes. The four-kit run logged kills, landings and his Health, and nothing of what his next playtest is about: whether new things come too fast.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | The log of a run says **what he was given, when, and when he used it first**; which kit was in his hand and which wait for him; the waves and quiet spells; when the outposts fell and the breaker opened and got up; when he went down; each first combo | `KitRunLog`, owned by the TelemetryRecorder; `KitRun.began` | To hold his words about the pace against his run |
| 2 | A snapshot also has where he is, his view, the Well, Braize's stones, what he and his kits used since the last one, and **how long the frames took** (mean, p99, worst, how many over 33.4 ms), pauses left out. The summary has the sums | the same | No graphics card has drawn this look yet, and a slow spot should show without a second run |

### v1.60 — 2026-12-26 (P2-42: the first frame times, and the lines in a full screen)

The four-kit run's look was timed on a graphics card for the first time (Radeon RX 6700 XT, Ryzen 5 5600X, `game/tools/bots/time_kit_run.gd`). In a full screen of 1920 by 1080, with 200 enemies in front of him, a frame took 2.1 ms, 3.0 ms at 95% and 5.5 ms at worst; while the bot played a late wave, 2.3 ms, 4.2 ms at 95% and 10.7 ms at worst. No part of the look took enough to be worth leaving out. That was at 540 lines, before row 1.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Changed (v1.56 #7): the four-kit run's picture has **720 lines or more, never fewer**: 1080 in a full screen of 1920 by 1080 (was 540), 720 at 1280 by 720, 2560 by 1440 and 3840 by 2160. Other scenes keep the nearest whole scale (v1.11 #1) | `PixelView.set_lines`, `RenderTuning.scale_leaving` | "About 720" was rounded to 540 on his screen, coarser than the pictures he picked from |
| 2 | A square, and a pixel of a figure, is as big in the picture in every window: they double at the distance where one covers a line of 720, however many lines there are | `PixelView.finer`, `kit_finer`, `KitFigures` | More lines make the edges cleaner and the pixels no smaller |

### v1.61 — 2026-12-26 (P2-46: Thunderclasts and Fortresses)

Jamison, after the first four-kit run on his PC: "let's rename breakers to Thunderclasts [...] and enemy towers to Fortresses".

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Every breaker is a **Thunderclast** and every outpost a **Fortress**, wherever the player reads it: the slice, the lane map and the four-kit run. Both are written with a capital | `UiText`, `KitText`, the four-kit run's builder | His ruling |
| 2 | "Breaker" and "outpost" stay in the code, the tuning, the log's events, a bug report's facts and the older sections of this spec. They mean the same two things | everywhere else | Old logs and the tools that read them keep working |
| 3 | Taln's own towers, the ones he raises, are still towers | `UiText`, `KitText` | Only the enemy's were renamed |

### v1.62 — 2026-12-26 (P2-47: a map for each kit, and one for all of them)

Jamison, after his first run ("expand the map") and three maps to try on a page: "Three roads is closer to what we want, but we want to make sure we're considering each build kit when making this map. [...] let's try to make something that will give us more insight into how the maps should be made both for an individual build and for a general build." These are test maps: they are there to find out what ground each kit wants. The two-road map (v1.54) stays as it was.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | A map of the four-kit run is a **layout**: the ground, the roads with an outpost on each, what stands there, and what is different about a run on it. One builder makes a scene from each | `KitMapLayout`, `KitRoad`, `game/data/map/kits/`, `build_kit_run.gd` | The roads were written into the run's code |
| 2 | Four **kinds of ground**, one for what each kit does: **stones** (Meteor: pillars about 10 m apart to come off, 5 m rocks to throw himself from), a **long view** (Plaguebringer: a straight road, shelves 3 m up on both sides), **gaps** (Earthshaper: walls across the road with one 12 m gap each), an **open field** (Summoner: 76 m wide, room round both sides) | layouts' `stretches` | His kits: pinball, shots from far off, placement, real-time tactics |
| 3 | **Four maps for one kit each**, 178 m long, one road, one outpost, the breaker 148 m out, all of it one kind of ground. A run there has one kit, any of the four, and doesn't count for the next run's kits (v1.57). Three times as many walkers and runners come down the one road (`crowd`) | `stones`, `view`, `gaps`, `field` | What one kit makes of one kind of ground, with nothing else in the way |
| 4 | **Three roads**, 116 by 248 m, an outpost on each, the breaker 214 m out. Left: a long view, then stones. Middle: open field, then gaps. Right: stones, then gaps. Open field before the breaker | `three` | Every kit has ground that suits it and ground that doesn't |
| 5 | There, a wave comes down **two of the three roads**, and each road is left out in its turn. The small map lights the two for 5 s | `roads_a_wave`, `KitHud` | As many enemies as on two roads; a choice to make |
| 6 | There, **under a road whose outpost is down he goes twice as fast** (24 m/s, within 9 m of the middle of it) | `under_pace`, `under_near`, `KitTaln.under_pace` | The way back to the Well is long, and he hardly went under the map |
| 7 | The breaker takes the road farthest from Taln, and about as long to the Well on every map (1.9 m/s on the three roads) | `farthest_road`, `walk_pace` | A longer road would only be more time to bring it down |
| 8 | Counted on every kind of ground, by the kit in his hand: seconds, who fell, what he lost. In the log's summary (`grounds`), and on the end screen of a map with more than one kind | `KitRun.by_ground`, `KitRunLog`, `KitMenu` | The insight he asked for, from his own runs too |
| 9 | The start screen has a row for the map | `KitMenu` | He can go from one to the next without a command line |

### v1.63 — 2026-12-26 (P2-48: friend and enemy colors, and the Thunderclast's body)

Jamison, 2026-12-26: "I think we could do with a slight bit more merging in graphics style between map/sprite/effect but we're getting there. Distinguishing between friendly and enemy colors would be good. You could use the Rayse, Stormlight, and Voidlight articles on coppermind". Only the four-kit run changes. No number of play does but row 6. He picked "Violet, heavy Thunderclast" on 2026-12-26, from a page with violet and red for the enemy and two bodies to try (Art Direction v1.4).

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Theirs**: black stone, violet light that is dark in the middle and bright at the rim, and red only in their eyes, their cracks and the splits of a Fortress. New signal colours `void_light`, `void_dark` and `void_crack`; `rayse_gold` is what an elite wears (v1.64 #12): paler than Taln's ochre (`KitLook.elite_gold`). The enemies' models still say `threat` and `bone`: `KitLook.worn` says what those show as on this run | `KitSidesTuning`, `kit_sides_tuning.tres`, `KitLook`, `art/palette.json` | Everything of theirs was one pink, on stone as pale as his army's |
| 2 | **His**: the army is pale stone with white-blue light, `honor`, brightest in the middle. It was teal. The Summoner's colour goes with it; the other three kits keep theirs | the same | Stormlight against Voidlight |
| 3 | Everybody has a line round him. An enemy's has some violet in it, everyone else's is black (`foe_line`) | `kit_card.gdshader` | Far off a figure is mostly its line |
| 4 | **Effects in the map's squares**: chips, sparks, spikes, shots, spores, beams, rings, trails and the Well are drawn in 3 cm squares, in a few flat shades with a dark line, as the stone and the figures are. A mark of theirs on the ground has teeth pointing in; his rings are plain | `kit_bit`, `kit_streak`, `kit_glow`, `kit_pool`, `kit_ring`, `kit_trail` (`game/shaders/`), `KitFx`, `KitShots` | They were smooth flat shapes over a picture made of pixels |
| 5 | **The Thunderclast has a body**: a giant of boulders with a mane of splinters, 3,492 triangles, 15 parts with joints. It kneels while it is shut, gets up when the last Fortress falls, turns its face to him, lifts an arm before a throw, walks with the standing foot in place, and falls apart into rubble that stays. | `KitClast`, `art/blender/kit_clast`, `kit_clast_tuning.tres` | It was the Shelf's breaker on three legs, in pink |
| 6 | Its three eyes are on the body (two in the face, one in the chest) and go where it goes, so a shot has to follow them. How wide a hit counts and how long an eye is open stay as they were. Its throw leaves from its hand, at the height it did | `KitFoeStone.eye_at`, `KitRun` | An eye has to be where he sees it |
| 7 | "Off" beside a kit on the HUD is grey, not the enemy's colour | `KitHud` | It isn't theirs |

### v1.64 — 2026-12-26 (P2-49: enemies with a trade, three elites, and better minions on a road he has cleared)

Jamison, after his first run: "start thinking about more minion variety (especially elites)", and in a report from the game: "Defeating enemy contructions should give rewards in the form of better minions in that lane". Nine were tried on a page ("Taln's new enemies"); these five came first there because in his run he shot thorns nearly all the time and was under the map for 0.9 s. (v1.63 belongs to the colors of friend and enemy, P2-48.)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Shieldbearer** (24 HP, 2.3 m/s): three side by side behind slabs. From the front, a blow under 30 does nothing; a harder one breaks the slab, gets 0.4 of itself through and staggers it for 0.8 s. It keeps its front to him within 22 m and turns at 2 rad/s. A quick thorn bounces off; one drawn all the way goes through, one in the eye goes over | `kit_bearer.tres`, `SwarmType.plate_breaks`, `PlagueKit._pierce` | Quick thorns answered everything |
| 2 | **Lamplighter** (12 HP): 0.45 s after it is brought down it goes off, 4 m wide: 60 to its own, 26 to Taln, 45 to what is his. Beside Taln (1.7 m) or anything of his it goes off by itself, and nobody is paid for it | `kit_lamp.tres`, `KitFoes` | Where he kills somebody should matter |
| 3 | **Duelist**, an elite (240 HP, 5 m/s): goes only for Taln. It steps 1.9 m aside from a quick thorn, at most every 0.35 s. From 3.2 to 17 m it crouches 0.75 s (the ring goes along with him for the first 0.45 s), leaps 0.5 s, and lands 2.6 m wide for 30 (40 to what is his). Then it is stuck for 1.6 s and takes three times as much | `kit_duelist.tres`, `KitFoes` | An elite that asks him to move |
| 4 | **Student**, an elite (420 HP): 65 damage from one kit, and it shuts to that kit for 8 s: a tenth of its damage gets through. His army, towers and the disease count for their kits. It never comes to who has one kit | `kit_student.tres`, `SwarmServer.set_striker`, `set_enemy_dull` | An elite that asks him to change kits |
| 5 | **Porter**, an elite (750 HP, 1.35 m/s): plates let 0.15 through, except to the light under its belly. 150 there, or Taln coming up within 2.4 m beneath it (250 more), and it lies tipped over for 5 s without plates. A blow of 55 makes it stand still for 1.2 s. It has eight walkers in it: with him within 40 m it kneels every 12 s and lets out four; who is left comes out when it falls. It treads on what is under it (14 a second to his army, 40 to towers, 60 to walls) | `kit_porter.tres`, `KitFoes` | An elite that asks him to go under |
| 6 | They come every third wave: bearers from 6, elites from 8 (in turn; two at a time from 20), lamplighters from 10, on top of who came before. What one costs the Well: 2, 8, 12, 15 and 25 | `kit_foes_tuning.tres` | At most one new kind a wave; he had 21 waves in 7:45 |
| 7 | An elite counts as big for light, motes and stone, like a brute | `KitRun.is_big` | It should pay |
| 8 | **With an outpost down, a shield, a sling and a bull join the guards on that road**, at once, and whoever fell is back with the next wave. They take no room in his army and no orders. They leave the breaker alone until it walks | `KitRun._send_won`, `KitFoesTuning.won` | His report. Left to themselves they wore the breaker down until it got up, with nobody playing |
| 9 | One of the swarm can have a mind of its own: a goal past every lure, a leap, a pose, another figure, a blow's worth, and what each kit did to it. All of it goes with that enemy. A ray's hit on a wide enemy counts for its eye if it goes on into it | `SwarmServer` ("one with a mind of its own") | Elites are told what to do from GDScript; the swarm stays the only one that moves, draws and hurts enemies |
| 10 | The first of a kind has a card, once for each player; later its name is said. An elite he has met has a bar under the others, and a gold square on the small map | `KitHud`, `KitText.FOES` | He can't be asked to answer what he wasn't told |
| 11 | The log has `met`, `elite_fell` (after how long, with which kit in his hand), `student_shut` and `road_won`; the summary who came and who fell | `KitRunLog` | To see on his next run whether he answered them |
| 12 | An elite may wear **gold**, in its parts, its blow and its bar. Nobody else of the enemy does (Jamison, 2026-12-26, asked about rule 5 of the Art Direction: "That sounds good") | Art Direction rule 5, `KitLook.elite_gold` | He sees at once which one is an elite |

Kit bot, 24 whole runs each way (every start, seeds 1 to 6, `--held=1`): held 21 of 24 with them, 23 of 24 without. Every run that closed started as Meteor or Plaguebringer, at 448 to 559 s. The Summoner is through in 196 to 239 s and meets one elite; the bot never goes under the map. The numbers stay until Jamison has played it.

### v1.65 — 2026-12-26 (P2-50: the kits he has put away look at what he is doing)

Jamison, 2026-12-25: "Auto bots should be good but still not impede on the player's control"; after his first four-kit run: "smarten the bots further". He played the demo page "Kits on auto" and ruled "Yes, put it in". The aim is better choices, not more strength: how often a kit does something by itself, and how hard, is as it was unless a row says so.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | The kits he has put away **know what he is doing**: the strip he aims along, where his camera stands, which way he walks, where a throw will come down, and whether he has shot in the last 3 s | `KitSense`, `kit_auto_tuning.tres` | They went by the nearest or the thickest and never looked at him |
| 2 | **Whom they go for**: everybody counts 1, more near the Well, behind him, close to him, for whoever throws and for a big one; whoever he shoots at is his | `KitSense.worth`, `best_crowd` | The same blow does more where he isn't looking |
| 3 | **What a kit uses by itself leaves his own wait alone** (Spores, Burst, Cairn, the giant): whenever he takes the kit it is as ready as he left it. Each has a wait of its own for what it does by itself | `Kit.by_itself` | He took Plaguebringer and its Burst was gone for up to 26 s |
| 4 | **Meteor**: the stone falls where it matters most, never on whoever he shoots at or is about to land on, and it leads them as they walk. If he turns to them while it falls it hurts them and doesn't throw them about. It looks 30 m out (was 24) | `MeteorKit.help` | It scattered whoever he had in his sight |
| 5 | **Plaguebringer**: a thorn at whoever matters most, only with nothing of stone between, and first of all where he is about to land. Spores go 1.3 s ahead of a crowd that isn't ill yet, never as a cloud close before his eyes. A burst when some of the sick are near him, behind him or near the Well, and never while he comes down on them himself | `PlagueKit.help` | Thorns broke on stone, and a burst took his Splash from him |
| 6 | **Earthshaper**: no wall where he looks, walks or lands, and none where his camera stands: the wall at his back is 9.5 m off (was 5). One of its own walls that comes to stand in his way, or that nobody has come near for 7 s, **goes down again** and gives half its stone back; nobody gets up out of it. Walls he raised himself stay | `EarthKit.help`, `sink`, `KitWall.is_auto` | Old walls stood before his eyes and in his line |
| 7 | **Summoner**: with another kit in his hand the army walks **to either side of him and behind**, goes round behind him instead of through what he aims at, and goes first for whoever is on him. Hounds come first while somebody throws at him. They step out of a marked circle in any case | `SummonKit._give_flanks`, `detour`, `fancy`, `KitUnit` | They walked in front of him, into his shots and his view |
| 8 | Changed (v1.54): once the breaker walks, the army goes for it **but for those he has placed himself**, and it stands before it on its road, left and right of the middle, and stays put while it throws. The giant isn't made of those he has placed either | `KitUnit.is_placed`, `SummonKit._go_for_breaker`, `KitRun.breaker_way`, `bind` | His orders were undone every 2 s |

The bot, whole runs with every kit to come (`--held=2 --manners`), before and after: 37 of 42 held before, 29 of 34 after; the same kills a minute (101 and 99) and the same cost of a tick (2.3 ms, 5.5 at the 99th percentile). Starting as Plaguebringer, abilities weren't ready 7.4 times a run before, never after. His army stood in his aim 1.9% of the time with Plaguebringer in hand, now 0.3%. Walls the kit had raised by itself were in his view for less than 0.05% of the time after; before, all walls together were in it for 6%, the bot's own among them. Starting as the Summoner, 15 of 17 before and 10 of 14 after: the bot places its army and never calls it back, and those it has placed no longer go for the breaker (row 8). A first version sent the army round the breaker's far side; it walked to the Well, and Meteor's runs fell to 5 of 11 held. With the army on its road it is 11 of 12.

### v1.66 — 2026-12-28 (P2-51: Taln's stations, the first four)

Jamison, 2026-12-26: "and then we can really get going on heavy story progression". He played the demo page "Taln, nine stations" and ruled, on 2026-12-27, **"A fork in each part"**: one station a run, and at some points he picks which of two comes next. Only that is ruled. What is asked of him for strength (memories, on the page), how much Taln talks, and every line of copy wait for him; the numbers wait for his run.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Stations**: a run of the four-kit game can be a station of his story. A station is a map, the kit he comes to there, how many of its abilities he gets, and one thing he has to do without. The Shelf is open first; then The Long Watch and The Gates, in either order; The Quiet Field once he has Held both | `KitStation`, `game/data/map/kits/stations/`, `KitStoryTuning`, `kit_story_tuning.tres`, `KitStory` | His ruling |
| 2 | **Kept between runs**: the stations he has Held, and a mark for every run at one, Held or not. A run he didn't Hold takes nothing from him: he goes to the same station again. A run he leaves is no mark | `MetaState.stations_held`, `station_marks` (optional keys) | The count is what he keeps |
| 3 | Changes v1.57 at a station: he begins with its kit alone. The kits of stations he has Held come back when the Fortress falls, with all they could do there, going on by themselves. No kit is picked, and no kit hits a third harder in the end. At most three new abilities a station | `KitProgress.give_back`, `abilities_of` | He asked for kits to come in slower than on the maps |
| 4 | **The Shelf** (Meteor, map Stones): where he has thrown himself he falls through. A hole 2.6 m wide each way for 7 s, after 0.6 s to get off it; 12 damage and 1.6 s under the map, and that hole is gone | `KitStory`, `shelf.tres` | He loses his footing |
| 5 | **The Long Watch** (Plaguebringer, map Long view): the wait after a set of waves is as short as the others (16 s, not 34). What a quiet spell would have brought comes 12 s after the set's last wave | `KitProgress.wave_wait`, `watch.tres` | He loses his sleep |
| 6 | **The Gates** (Earthshaper, a new map, Three gaps): the first wall has three ways through, 8 m wide, and one is always shut by a stone of theirs. Which one changes with every second wave, after 3 s of teeth on the ground; whoever stands there is put outside it. The Thunderclast and the Well's guards take one that is open. The map does so in free play as well. Gaps stays as it was: one way through each wall can't be shut | `KitGates`, `KitMapLayout.gates`, `gates.tres`, `kit_run_gates.tscn` | He loses his way out |
| 7 | **The Quiet Field** (Summoner, map Open field): a wave comes from one of five places, never twice in a row from the same. His map shows only who is within 22 m of him, and the wave's call isn't heard from farther off | `KitStation.wave_places`, `sees`, `quiet_field.tres` | He loses his warning |
| 8 | A station's waves and stones, against the same map without the story: The Shelf 0.7 and 0.65, The Long Watch 0.65 and 0.75, The Gates 1.2 and 1, The Quiet Field 0.6 and 0.7 | `KitStation.crowd`, `stones` | From the bot; he does better than it |
| 9 | **Three lines a run**, which stop nothing: Taln as he begins, Toa'uma when the Fortress falls, Taln on the end screen | `KitStory.spoke`, `KitText.STATIONS`, `KitHud` | Draft copy |
| 10 | "Taln's stations" is the first row of the start screen, and the kits come after it. Free play is as it was | `KitMenu` | He picks which |
| 11 | The log says which station a run was (`at_station`), when he fell through (`fell_through`) and which way was shut (`gate`) | `KitRunLog` | To read his run |

This stands against three older rules, for a station only: how many kits a run has (v1.57), one connected Braize with three regions a cycle (Design Doc §4 and §5), and Agony as what is kept between runs (§6). None of them is taken back; Design Doc §13 says so.

Kit bot, whole runs with every station before it Held (`--station=`): The Shelf held 4 of 4 (191 to 218 s), The Long Watch 4 of 4 (218 to 253 s), The Gates 5 of 6 (149 to 375 s; the other closed at 537 s), The Quiet Field 5 of 6 (137 to 224 s; the other closed at 181 s). At first, with the maps' own numbers, The Long Watch closed every time and The Quiet Field three times of four. Not played by Jamison, and not run on Windows.

### v1.67 — 2026-12-27 (P2-52: a shorter middle)

(v1.66 is the stations', P2-51.) Jamison's second four-kit run was Held at 11:40. Both outposts were down at 2:37 and the breaker got up at 10:56. For five of the minutes between he stood 20 to 50 m from it, where every wave comes out, and it lost less than a third of its Health. Asked about those minutes: "They drug a bit, but otherwise it wasn't too bad."

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **While the breaker kneels and can be hurt, the next set of waves comes 46 s after the last one** (34 s before and once it walks) | `set_interval_open`, `KitProgress.wave_wait` | He was there and had no time for it: the waves came out beside him |
| 2 | **It gets up by itself 180 s after it could first be hurt**, and is then no healthier than the share it gets up at when hurt (60%) | `kneels_most`, `KitRun.kneels_left` | An end to the middle, and the same last fight as before. At full Health it was too much for the bot |
| 3 | The HUD's aim counts the last 45 s down | `kneels_told`, `KitText.AIM_BREAKER_SOON` | He should know before it comes |
| 4 | The log's `breaker_rose` says whether it was `by_itself` | `KitRunLog` | To see on his next run |

Kit bot, three seeds a start, `--held=1`: held 10 of 12 with the change, 11 of 12 without. It goes for the breaker at once, so its runs get no shorter. Told to keep to the waves until the breaker comes (`--set=bot.stays_back=true`), it holds 2 of 4, the breaker up 180 s after it opened every time; in the one run it was given without the change the breaker never got up and the Well fell at 714 s.

At a station (v1.66) row 2 and row 3 hold as well, and so does row 1, except on The Long Watch: every wave there still comes 16 s after the last. Kit bot at the stations with all of it in: held 20 of 20 (The Shelf and The Long Watch 4 each, The Gates and The Quiet Field 6 each), the breaker up before the 180 s every time. Keeping to the waves until it comes: 7 of 8, two seeds a station, up 180 s after it opened every time; The Gates closed once, at 379 s.

---

*v1.0 approved 2026-09-25. Numeric values remain prototype starting points; the Phase 4 Balancing doc supersedes them. Copy into the repo as `docs/core-systems-spec.md` at scaffold time; after that, the repo copy is authoritative and changes are logged as revisions.*

### v1.68 — 2026-12-28 (P2-53: a controller, and a Mac app)

Jamison, 2026-12-28: "I'd like to make mac builds with controller support", and "I'd also like to make sure we include gyro support for relevant mechanics". The four-kit run had buttons on a controller since v1.54, but no way to turn a kit's auto, to aim on the whole map or over it, and every text named keys.

| # | Change | Where | Why |
|---|--------|-------|-----|
| 1 | The D-pad has a way for each kit: up Meteor, right Plaguebringer, down Earthshaper, left Summoner. Tapped, he takes it; held 0.4 s, that kit's auto goes on or off. In the sight, up and down zoom. The mouse keeps the wheel and 1 to 4 | v1.54, controls | One press for any kit, and the auto had no button |
| 2 | The right stick turns the view (a small push slowly; right over for 0.35 s, half as fast again; 45% slower while he looks at an enemy or a stone), moves the ring on the whole map, and moves a cursor of its own over the map, where the left stick moves the map | v1.54, camera | Two of the four views could only be aimed with a mouse |
| 3 | The gyro turns the same three things. It counts while he aims: down the sight, placing a landing, drawing a wall or a line, setting a tower down, hanging on a stone, over the map. He can set it to always or off, and its speed. The turn round the line straight up is what counts, however the controller is tipped. On the whole map it waits for 3 degrees, so the ring still goes out with the wind-up | New | Asked for. Everything it does the stick does too, since many controllers have none |
| 4 | The left stick pressed: the view comes back level, the ring straight ahead, the cursor to the middle | New | Hands drift while they aim by gyro |
| 5 | Texts and the HUD name the buttons of what he used last: keys, or the controller's by its maker (Xbox, PlayStation, Nintendo) | v1.54, words | A hint that says Shift helps nobody with a controller |
| 6 | The pause menu has a Controller page while one is plugged in: gyro, its speed, stick speed, which way is up, shaking. Kept in `user://controller.json`. B goes back in every menu. A controller that goes away stops the game | v1.52 | |
| 7 | A stays free on this run, as the spec reserves it for Welcome and Catalyze; the leap is B | v1.48 | Open: many players expect the leap on A |

The numbers are guesses. No real controller has been tried, nor its gyro.


### v1.69 — 2026-12-29 (P2-54: they talk, and what he can give up)

Jamison, 2026-12-29: "Go hard on these tonight, especially on dialogue. I want you to run tests until the smaller models can't tell if it's AI or not", with progression as the second priority. Nothing below is ruled: how much they talk, every line, and memories as the price for strength wait for him.

| # | Change | Where | Why |
|---|--------|-------|-----|
| 1 | **Taln and Toa'uma talk at his stations.** 20 long talks (113 pieces) are told a piece at a time when it is quiet round him: at most 3 enemies within 15 m for 1.2 s, and nobody has touched him for 2.5 s. 11 s between two pieces. With 9 of them on him they stop, and go on there later ("Where was I?" "Horse."), in the next run if they have to. Cut short twice, a piece is told to its end. A station has a talk of its own; the others come in an order | `KitTalk`, `KitTalkText`, `kit_talk_tuning.tres` | In place of row 9 of v1.66, three lines a run |
| 2 | What happens is called out: the Thunderclast on its knees and up again, he is back on his feet, the Well under 35%, each trade and elite he meets. 12 s between two calls, 50 s before the same one. A call cuts in on a talk | `KitTalk.call_out` | They are in the fight with him |
| 3 | Each station has its own words as he begins, when the Fortress falls, and on the end screen, several ways each. No piece comes twice before all of its kind have been used | `KitTalkText`, `MetaState.talk_used` | He plays a station more than once |
| 4 | Between two runs the station screen tells the next piece, one after each run | `KitMenu` | Time to read it |
| 5 | The pause menu sets how much they talk: all of it, only calls, or not at all. Kept when he begins the story again | `MetaState.talk_much` | Not everybody wants it |
| 6 | **Memories**: after a run that Held a station for the first time he may give up one of up to three memories, once all of that talk is told. One kit hits a third harder for good (`Kit.step`), and he doesn't know the thing any more: now and then Toa'uma tells him about it. His name is asked for last, after six others, and is for all four kits. He may keep them all. `memories_on` turns it off | `KitTalk.memories_to_give`, `MetaState.memories_given`, `memories_due` | The demo page "Taln, nine stations" tried it; what makes him stronger between runs was open |
| 7 | With three memories gone or five stations Held somebody else speaks with Toa'uma's voice now and then: he is kind, and his grammar is right. Toa'uma says it wasn't him. With six gone Taln loses his way in what he says | `other_*`, `far_*` | Narrative Bible §5.2: unreliable about who is speaking |
| 8 | The log says what was told (`talk`) and where it was cut (`talk_stopped`) | `KitRunLog` | To see how much of it he heard |

Every line went through blind tests: a sheet of 12 short exchanges, 3 of ours and 9 from novels and game scripts by people, and a judge who isn't told how many are which. First drafts were called AI nine times of ten. What was called AI was rewritten or thrown out, over ten rounds. Fresh judges on the pieces that are left, a random 108 of them: Sonnet called 15% of ours AI and 10% of what people wrote; Haiku called none of 15 and 9% of people's. The pieces had been picked by earlier rounds with Sonnet, which helps them.

Kit bot, the whole story in one go (`--story --talk`), four seeds: all four stations Held in four runs each; 6 to 10 pieces and 4 to 6 calls a run with 7 s between pieces, which is 11 s now.


### v1.70 — 2026-12-29 (P2-55: icons)

Jamison, 2026-12-29: "we still want those basic loops and QoL/UI to be tight tight tight. You could start making icons to build out a well-balanced visual UI that's not all text."

| # | Change | Where | Why |
|---|--------|-------|-----|
| 1 | **88 icons of 16x16 and 5 faces of 24x24**, in the palette's colors, drawn from maps of letters: the kits and their abilities, the Well, a Fortress, the Thunderclast, the enemies with a trade and the elites, his memories, what is different at each station, every row of a menu | `art/pixel/icons`, `KitIcons` | Asked for |
| 2 | On the HUD an ability is its icon, dark while it isn't ready and filling up from below, with its button over it and its name under it. After more than 1 s of waiting it lights up once. The two mouse buttons are drawn | `KitHud`, `KitIcon` | A bar under a word was slower to read |
| 3 | Of his kits only the one in his hand is named; the others are an icon, their count, whether they go on or wait, and an arrow for each time they hit harder | `KitHud` | Four names stood there all the time |
| 4 | What is new comes on a card with its icon. A long card has two lines and keeps clear of the kits | `KitHud` | It lay over them at 1280x720 |
| 5 | Whoever talks has his face beside his line, with the line before it over it. Taln's face goes by how many memories he has given up (3, 6), and whoever has Toa'uma's voice doesn't look like him | `KitHud.face_of` | In a fight a line is missed easily, and the second voice was hard to notice |
| 6 | A menu's row has its icon, and the line about it stands in the same box | `MenuLook.button` | It wasn't clear which row a line belonged to |
| 7 | The station screen draws his stations as a path: Held, open, not yet | `StoryPath` | It was a list of names |
| 8 | The end screen's facts are icons with a word or two | `KitMenu.end_facts` | |

Every screen fits a window of 1280x720. The other maps (slice, lane map) keep their HUD.


### v1.71 — 2026-12-29 (P2-56: stations five to nine)

Jamison, 2026-12-29: "Progression is the second priority." His story had four of its nine stations; it has all nine now. None of these five has been played by a person.

| # | Change | Where | Why |
|---|--------|-------|-----|
| 1 | **The Parting** (two roads, Summoner): half of a wave isn't there. Those look like the rest, fall at one touch, count for nothing, do nothing to the Well and go when a Fortress falls. Nine figures stand far off; whoever he gets within 17 m of is gone | `KitStory.one_of`, `KitWatchers`, `ghosts` | His design: he can't be certain there |
| 2 | **Ninefold Descent** (its own map: four steps down, one gap in each, Summoner): dark. He sees 10 m round himself, 22 m round the Well, 13 m round a lantern, 9 m round a tower, 7 m round a standing Fortress, and 3 m round a hard landing for 3.5 s. His map shows no more than that. He gets the lantern bearer there | `KitDark`, `PixelView.set_dark`, `pixel_outline.gdshader`, `sight_*` | |
| 3 | **The Muster** (three roads, Summoner): a soldier stands for 14 s and costs half. Giants, bulls and what was there before keep their own time | `unit_seconds`, `unit_cost` | |
| 4 | **The Unlettered Stair** (its own map: a stepped middle between two roads, all four kits): nothing has its name, only its icon, and the kit in his hand changes by itself every 26 s. The next one blinks for 3 s first, and it waits for a held button | `KitStory._tick_names`, `kit_seconds`, `kit_warning` | |
| 5 | **Where He Kept the Count** (its own map: open, with his wall, all four kits): neither the Well nor the Thunderclast has a bar, nobody calls out that the Well is low, and the end screen doesn't say. His marks are on the wall, one for every run, and someone else's on another wall | `KitTally`, `tally_at`, `others_at` | |
| 6 | The path forks twice: the Quiet Field leads to the Parting and the Descent, both of those to the Muster and the Stair, both of those to the Count | `after` in `game/data/map/kits/stations/` | He picks which first |
| 7 | A station's kit may be empty: he has all four from the start | `KitStation.kit` | The last two |
| 8 | A station gives a list of abilities, `gives`, the first after 9 s and the others as he fills his waves; what earlier stations gave he has from the start | `gives`, `gift_after` | It was one ability a station |
| 9 | Where he begins with one kit, the others come back with the Fortresses, spread over as many as there are | `KitStory` | Three Fortresses gave one kit each and left one out |
| 10 | A station's own map is on the map menu only once it is Held; that menu has two columns | `KitMenu.maps` | Ten maps |

Kit bot, every earlier station Held, three seeds a station: it Held all 15, so there are more enemies now (`crowd`: Parting 1.6 to 2.1, Descent 0.7 to 0.9, Muster 0.8 to 1.0, Stair 0.9 to 1.25, Count 1.0 to 1.4). With those, two seeds a station: 9 of 10 Held, in 152 to 508 s; the Count lost its Well once after 634 s.

### v1.72 — 2026-12-29 (P2-57: Roshar, before)

Jamison, 2026-12-29: "I'm considering adding previous desolations to taln [...] I'm thinking we could get a lot of map variety from Roshar. Would be interesting to have that juxtaposition between Roshar and Rayse. Let's consider making a few maps/mechanical considerations for tomorrow playtest." "Rayse" is taken as Braize. Three runs to try, apart from the nine stations. Nobody has played them.

| # | Change | Where | Why |
|---|--------|-------|-----|
| 1 | A row on the start screen, "Roshar, before", with three runs. All are open from the first start, each has its own map, and he has all four kits and everything they do. What he gave up counts for nothing there: back then he had all of it | `KitStoryTuning.past`, `KitPast`, `KitMenu.ask_past` | He asked for a few to try, not for a place in the story |
| 2 | They are kept apart: no station is Held, no mark goes on his wall, no memory comes due, the next run gets no kit for them. Only the best of each is kept, `past_best` | `MetaState.mark_past`, `KitStory.is_past` | |
| 3 | `past_on` in `kit_story_tuning.tres`: off, the row is gone and nothing else changes | | He is considering it |
| 4 | **Eleven Years**: a town instead of the Well, and a storm out of the east every 52 s, 10 s after the horizon goes dark. It takes everybody who stands in the open, his own army too (60% of their Health), and costs him 45. Out of it is who stands west of a stone, a wall or a tower, as far as 2.2 times its height, under the map, or in the town | `KitStorm`, `storm_*`, `lee_*` | Weather is what Roshar has and Braize doesn't. It is both the danger and the best weapon on the map |
| 5 | In the air the front carries him west at 14 m/s and doesn't hurt him. After it, 12 s of rain: every ability is ready again, motes come down, and standing stones lose 20 Health | `storm_carry`, `rain_*` | A jump at the right moment is worth more than a hiding place |
| 6 | **The Night Before**: things that look like him. They go where he goes, mirrored: he goes north, they come south. A stone in their way holds them. Where he lands, each leaps 14 m toward the town; whatever he does with a kit, each does its own of it (at most every 3.5 s). One in the town costs it 15. The first two come after 12 s, then one every 17 s, 6 at once at most | `KitCopies`, `copy_*`, `kit_copy.tres` | His ask was for mechanics; this one makes every step he takes a decision |
| 7 | **The Ferry**: 120 people, a boat for ten that waits 11 s and is away 9 s. Whoever gets to the landing takes 1.4 people for each point of the Well. Every boat brings the next wave 25% sooner, down to 5 s. With the last of them away the Thunderclast gets up, waves come every 3 s, every hit hurts him 6% more for each second, and he goes down once. That is the end of the run, and the end screen says how many got over | `KitFerry`, `people`, `boat_*`, `wave_*` | He picked the stands nobody walks away from (Bible §5.2a). It is the one run that always ends with him on the ground |
| 8 | A map's `goal` says what stands where the Well does: the Well, a town, or something the run makes itself. A map may have its own look (`place`) | `KitMapLayout.goal`, `KitTown` | |
| 9 | Day on the four-kit run: a sun, shadows, colored ground, no light from below, and no outline on ground that only goes away from the camera | `KitPlace`, `kit_place_{day,night,dusk}.tres`, `kit_day` | Art Direction v1.5 |
| 10 | They talk about each place there and nowhere else (37 pieces, in the book), and calls about the Well have their own words there | `KitTalkText.TOPICS` with `past`, `past.*` | |

Kit bot: with four full kits nobody got to the landing until enemies had four times the Health, so a station may set it (`tougher`: 2 on the first two, 4.5 on the Ferry). With that, Eleven Years was Held in 409 s with the town at 81, and storms took 87. The Night Before was Held in 519 s with the town at 60, 18 copies broken and none in the town. On the Ferry 116, 90 and 120 of 120 got over (three seeds), and he went down 20 to 22 s after the last boat. The bot uses its abilities faster than a person does, so it says little about how hard they are.

### v1.73 — 2026-12-29 (P2-58: Three roads with one kit, a row to try any station)

The bot had Held Three roads in 10 of 24 runs, never when it began as Earthshaper or Plaguebringer (0 of 12). One kit without Meteor's reach can't be on two roads of that length.

| # | Change | Where | Why |
|---|--------|-------|-----|
| 1 | Until he has a second kit a wave there takes one road, each in its turn. From the second kit on it takes two again. A station keeps to two | `KitMapLayout.roads_alone` (0: no difference) | He learns the roads one after the other, and Jamison wants the kits "even more slowly" |
| 2 | Twice as many of the Well's own guards on each road, 12 at most | `guards_times` | Somebody has to stand where he isn't |
| 3 | 0.9 times as many walkers and runners. The Muster, on the same map, has 1.35 of its own to make up for both | `crowd` | |
| 4 | No dark line along the lower edge of the picture | `pixel_outline.gdshader`, `repeat_disable` | Near the edge the pass looked round to the top of the picture, where the sky is, and drew an outline of 1 to 8 pixels |
| 5 | On his path a row "Try any of the nine": he has what the stations before it give, and nothing of the run is kept. `try_on` in `kit_story_tuning.tres` takes it away, which a build for players needs | `KitStory.is_trying`, `KitMenu.ask_try` | The last five stations are eight runs away, and Jamison wants to review them today |
| 6 | A number key or the controller's B on a row that goes to another map no longer closes a finished build | `KitMenu`: the press is marked as used before the row is answered. Checked by key in p2_51 | The menu asked for its viewport after the map had changed under it. The editor's build writes an error and goes on, a finished one crashes. In every Mac build so far |

Kit bot, four kits: Meteor 1 of 1, Summoner 1 of 1, Plaguebringer 1 of 2, Earthshaper 1 of 3, the lost ones after 328 to 531 s. The Muster was Held in 249 s with the Well at 100, so it could be harder still.

### v1.74 — 2026-12-29 (P2-59: what pictures of whole fights showed)

Seventeen pictures of the bot playing the three runs on Roshar, start to end. Three faults (1 to 3), and a body for him there (4).

| # | Change | Where | Why |
|---|---|---|---|
| 1 | One of his army within 3.2 m of the eye is only an outline (`see_through`; as at 60 degrees, so within about 9 m through the sight at three times), in a lighter line than usual (`army_line_near`). Theirs and he himself stay as they are | `kit_card.gdshader`, `KitFigures`, `kit_figure_tuning.tres`, `kit_sides_tuning.tres` | A shieldbearer filled the Plaguebringer's sight. Kits on auto keep out of his aim (v1.65), but whoever stands beside him is in it as soon as he turns |
| 2 | It rains after a storm in Eleven Years: drops that stay where they are in the world as he walks, rings where they land, only where the storm has been | `kit_rain.gdshader`, `KitStorm` | The bar said Rain for 12 seconds and nothing fell |
| 3 | A line over the middle goes under what they say while they talk, however long that is | `KitHud` | "It's over. Everything is ready again" stood on top of the second line of the talk |
| 4 | On Roshar he looks as he did then: no scars, one whole suit of plate, short beard, hair tied back, a cloak in the colour the people there wear. The edges of his plate light with his speed, where the cracks do on Braize. The copies of him have the same body. `before` in `kit_figure_tuning.tres` takes it back. Proposed, not ruled: he was ruled as he is on Braize on 2026-12-26 | `taln_before.glb` (`art/blender/taln_before`), `KitFigures` | He is what a player sees all the time, so he says best that this was long ago |

### v1.75 — 2026-12-29 (P2-60: what they say on Roshar, tested again)

The lines of the three runs on Roshar were called AI 31% of the time by the last judges, people's lines 12%. So 83 more versions were written and judged by 55 Sonnet judges (one sheet each: 3 of ours, 9 by people). The 21 below that changed were called AI 7 times in 44 by the last 25 judges, who said it of people's lines 65 times in 225. They were picked in part by those same judges, so that is a little kinder than fresh ones would be. All of the book: 254 of 288 exchanges judged, 49 of 453 answers said AI.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | 21 exchanges are new or changed: most of the talks of Eleven Years, The Night Before and The Ferry, and one each about the horse, the soldiers and the rain, and at five stations | `KitTalkText` | The ones judges caught had a small image or a reversal at the end. What passes is logistics, numbers and bickering |
| 2 | On Roshar they say something about what only happens there: a storm on the way, a storm that has gone over, a full boat that leaves, a copy that leaps within `copy_range` of him. In one run nobody says any of it twice: a call comes at most as often as it has pieces. The usual gaps between calls apply | `KitTalk.there`, `KitPast.happened`, `KitTalkText` (`past.storm`, `past.storm_over`, `past.boat`, `past.copy`) | They talked through a storm as if there was none. The grass going in is also how a player who doesn't look at the bar learns that one is coming |

### v1.76 — 2026-12-29 (P2-61: Three roads again, and a warning for the Well)

After v1.73 the bot Held Three roads in 2 of 8 runs begun as Earthshaper or Plaguebringer. Nearly every point off the Well was a big one that walked in while he was about 100 m away, and nothing told him. That map has three Fortresses where the first one has two.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Whoever is within `watch_range` of the Well is counted by what they would take off it. The end of the Well's bar shows that part in red | `KitWatch`, `KitHud._show_well` | He sees what is about to happen, not what has |
| 2 | At `watch_cost` points or more, with him farther off than `watch_far`, he is told: a sound, Toa'uma or Taln says so (`bark.at_well`, six of them, `past.at_well` on Roshar), the Well's icon beats, a ring goes out from it on his map, and an arrow at the edge of the picture shows which way it is and how far. It stops once he is near or they are gone, and he is told again after `watch_again` at the earliest | `KitWatch.warned`, `KitPointer`, `KitTalk` | A run of eight minutes shouldn't end over something nobody mentioned |
| 3 | Nothing of it at Where He Kept the Count, at The Quiet Field, or on the Ferry once they are away | `KitStory.tells_of_well` | Nobody counts, nothing warns him, nobody is left |
| 4 | On Three roads a wave takes one road until his third kit, before it was his second | `KitMapLayout.alone_until` | |
| 5 | Its three Fortresses have 0.7 of a Fortress's Health. A station there keeps its own (`stones`) | `KitMapLayout.fortress_times` | Together about what the two on the first map have |

Fewer enemies didn't help: at 0.8 of a wave Earthshaper Held 0 of 4. With 4 and 5 the bot Held 11 of 16: Plaguebringer 8 of 8, Earthshaper 3 of 8. The first map with the same starts: 6 of 8. Earthshaper is still the hard way to begin there: three of its losses came after the third Fortress was down or nearly down, with the Thunderclast on its way.

### v1.77 — 2026-12-29 (P2-62: The Pass)

A fourth run in "Roshar, before", and the first where what they go for moves. Jamison: "I'm thinking we could get a lot of map variety from Roshar." Sixty people leave a valley and walk 227 m north to a pass with Auntie, an animal like a small hill. He clears the road before them. What counts is how many get there.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | The Well's place is where Auntie is, so every kit, the warning (v1.76) and the enemies go by it as they are | `KitWalk`, `KitMapLayout.goal` `WALKERS`, rule `WALK` | One new thing on the map instead of a second set of rules |
| 2 | She walks by herself at `walk_pace`. She stops `stops_at` before a Fortress that stands, and while `stops_for` or more of them are within `stops_near` of her head. The line under the bars says which it is, how many people are left and how far it is | `KitWalk._why`, `shown` | He can see at any time what he has to do for her to go on |
| 3 | He comes down hard within `run_hears` of her: she runs for `run_seconds`, over whoever is before her (`run_hurts`), and not again for `run_rest`. Never past a Fortress | `KitWalk.frighten` | Meteor's own way to help her, and a way to spend a landing on something else than enemies |
| 4 | Whoever reaches her takes some of them: `people_a_point` for each point of the Well, what is left over kept for the next one | `takes_hit` | |
| 5 | The Thunderclast kneels behind them and gets up after `clast_wakes`. It walks after her at 0.8 of its pace, takes `clast_takes` of them once it is there, stands for `clast_rests`, and she runs. With every third of its Health it goes down on its knees for `clast_kneels`. Bringing it down is worth it and doesn't end the run | `KitWalk.breaker_goes`, `breaker_came`, `goes_on` | Whoever is slow at a Fortress feels it coming, and can choose to turn round for it |
| 6 | A wave comes from past the next Fortress and out of the two nearest side valleys. With the last Fortress down nobody comes from ahead, she goes at `last_pace`, and they all come after her | `wave_from` | The end is a run for the pass |
| 7 | Up to six people with spears walk beside her in the place of the Well's guards, and so does whoever he won at a Fortress | `sends_guards`, `post_of` | |
| 8 | He can stand on her. Walls and towers in her way give in. He comes back beside her | `KitAuntie`, `_clear_before_her` | |
| 9 | 28 exchanges for it. Sonnet judges said AI for 7 of 30 in the first round and of people's lines for 12 of 90. Those seven are new and got 1 of 15 in the second, people's 14 of 45 | `KitTalkText` (`pass`, `past.behind`, `past.runs`) | |

The kit bot, four seeds: 33, 47 and 54 of 60 there after 283 to 330 s, once nobody, with the second Fortress standing when the Thunderclast came. The numbers are the bot's; a person who sees what stops her should do better.

### v1.78 — 2026-12-29 (P2-63: a Fortress shows how much of it is left)

Jamison wants "a well-balanced visual UI that's not all text". A Fortress was two posts, a box and some thin stones, the same on every road, and looked the same at a tenth of its Health as whole. Looks only: no number of the run changes.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Three models of our own instead of one shape made in code: a column split by what burns in it, a hood of rocks for its eye, nine stones leaning in round it. Two on a map next to each other are never the same kind | `art/blender/kit_fort`, `KitFort`, `KitFoeStone.fort` | |
| 2 | **Its nine stones are its Health.** One falls for every ninth it loses, the one nearest to where it was struck, with a crack and dust, and leaves a red stump. He counts what stands and needs no bar for it, from above as from behind | `KitFort.standing`, `KitFoeStone.broke` | A bar at the top of the screen is far from where he looks |
| 3 | Red cracks spread over it and its halves lean apart, up to `apart` | `kit_fort_tuning.tres` | |
| 4 | It comes down in pieces. After `ruin` seconds they are gone into the ground and only the stumps are left, dark | `KitRubble`, shared with the Thunderclast | One can see later on which roads they stood |

`on` = false in `kit_fort_tuning.tres` brings the old one back. Checks: `p2_63`.

### v1.79 — 2026-12-29 (P2-64: what breaks off a Fortress)

Begun as Earthshaper, the bot Held Three roads 3 of 8 times (v1.76). The first Fortress fell after a minute, the second only after three to five: with the push learned he needs five stone a wall, and gets 0.22 a second.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Each of the nine stones that breaks off a Fortress is `stone_per_ninth` (3) stone for the Earthshaper, whichever kit he has in hand. It says so over the Fortress ("+3 stone") | `EarthKit._on_loosened`, `KitFoeStone.loosened` | He builds out of what he breaks, and the longer he is at it the better it goes |
| 2 | Where it comes down, `comes_down` seconds later, it does `crush` (40) to whoever of them stands within `crush_radius`. Never to him or his | `KitFoeStone.broke`, `kit_fort_tuning.tres` | Something to see becomes something to use: strike it on the side they come from |
| 3 | Which of the nine goes is said by `KitFoeStone`, not by the picture, so it is the same with `--look=plain` | `KitFoeStone.nine` | |
| 4 | The bot goes up to a Fortress when it has no wall and no stone for one | `kit_bot.gd` | Its spikes cost nothing |

The bot, Three roads begun as Earthshaper with two runs Held before, seeds 1 to 8: Held 6 of 8 in 288 to 536 s. With 2 and 4 but without 1: 2 of 4.

### v1.80 — 2026-12-29 (P2-65: the cards out of his way)

Jamison: "we still want those basic loops and QoL/UI to be tight tight tight". A card that says what is new (an ability, somebody he meets, what he won) lay over his buttons, and so over his legs and whoever was at his feet, for 7 to 25 seconds.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Cards are in the bottom right corner, under the small map and beside his Health. They come in from the side | `KitHud._build_card`, `CARD_WIDE` 288 | Nothing else is there, on any map |
| 2 | The button of the ability a card is about glows until he has used it | `KitHud._show_slots` | The card is no longer right over it |

### v1.81 — 2026-12-29 (P2-66: pillars come down)

"Stones" was meant as Meteor's ground (v1.62), and its pillars were worth nothing: a bot that threw itself at them and picked the way out was no faster there than one that ignored them (about 245 s a run either way, Held 3 of 4 against 4 of 4). All numbers are in `kit_pillar_tuning.tres`.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Taln comes into a pillar at 12.5 m/s or more over the ground (a throw from about 14 m), and it breaks over its foot and falls the way he was going. It lands 0.7 s later: 60 to everybody under it, 70 to a Fortress or the Thunderclast. He comes off it as before | `KitPillars`, `MeteorKit._meet` | A stone in front of them is a reason to throw himself at it |
| 2 | Its pieces go on for 7 m more and spread, from 2.1 m to each side at its foot to 4.4 m at the end: 24 to whoever they meet. Nobody is struck twice by one pillar | the same | A wave goes round a pillar on both sides; a straight strip hit 6 of 30, this one 18 |
| 3 | A stump of 0.9 m stays, and the swarm goes round it as before. After 40 s the pieces sink and the pillar grows again in 1.8 s, but not while he is within 4 m | the same, `KitStone.cut` | The map isn't bare after three minutes |
| 4 | While he aims he sees where each pillar on his way would lie | `KitFx.show_falls` | He can choose |
| 5 | A wall the Earthshaper pushes into a pillar brings it down too. Every pillar that comes down is 3 stone for him, whoever did it | `KitWall._stop`, `EarthKit`, `kit_earth_tuning.tres` | The same rule for the kit that moves stone |
| 6 | On "Stones" nine pillars stand beside the road where it bends, so one falls across it | `stones.tres` | There they were off in the corners |
| 7 | They don't fall on the plain (they are cover from the storm) and in the ring (they are his nine) | `KitMapLayout.pillars_fall` | |

Bot, first map as Meteor, eight runs each: Held 6 with it and 6 without, so the map is as hard as it was. "Stones", four runs each: with the pillars Held 4, about 220 s; ignoring them Held 3, about 230 s. Too few runs to call that a difference; what one throw does to a wave is (18 of 30).

### v1.82 — 2026-12-29 (P2-67: up on a stone)

"Long view" has shelves to shoot from, and the Plaguebringer couldn't get up on them: they were 3 m high, he leaps 1.8 m and comes up out of the ground 1.3 m.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Coming up from under the map below a pillar or high ground, he stands on top of it, whatever kit he has. Before, he was moved to the nearest free place beside it | `KitTaln.rise`, `KitRun.stone_over`, `KitStone.stand_on` | One rule for every stone on every map, and a second use for a button he has from the start |
| 2 | Up high the Plaguebringer draws twice as fast, as on a tower. "Perch" still needs a tower | `KitRun.is_up_high` | A reason to be there with one kit |
| 3 | The shelves of "Long view" are 4.5 m, not 3 | `view.tres` | From 4 m up nobody comes for him (v1.54): they walk on to the Well. That is what it costs |

Bot, "Long view" as Plaguebringer, four runs each: from the road the Fortress falls after 82 s and he goes down three times a run; from up high after 61 s and never, but the Well is Held 3 of 4 times, not 4 of 4.

### v1.83 — 2026-12-29 (P2-68: four ways to begin)

The bot began the first map with each kit, eight runs as Summoner and four each as Earthshaper and Plaguebringer: Summoner took 171 s and never went down, Earthshaper 327 s, Plaguebringer 424 s and went down three to four times. A player who picks the wrong one first shouldn't have more than twice the work.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | The army hurts stone less: 0.35 of its blow, not 0.5, and a bull's charge 20, not 38 | `kit_summon_tuning.tres` | Both Fortresses were down after 84 s and he had nothing to do with it. Now about 107 s, a run 209 s. Fewer motes or a smaller army changed almost nothing |
| 2 | A thorn into an open eye does 40, one fully drawn 74 (24 and 44 before). Into its stones as before | `kit_plague_tuning.tres` | It pays to wait for the eye and hit it. A run is about 400 s, 488 before from the same place |
| 3 | As Plaguebringer the bot stands 32 m from a Fortress, not 24 (`bot.thorns_from`) | `kit_bot.gd` | It stood where the Fortress throws, 25 m, and went down there every time. From 32 m it never does, so most of what looked like a weak kit was that |

With all four kits (`--held=2`, one run for each first kit, before and after): 238, 599, 390, 551 s and 273, 609, 419, 518 s. His stations take as long as before.

### v1.84 — 2026-12-29 (P2-69: the start screen)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | The start screen has three parts: his stations and Roshar as two big rows, then one run with the kits beside each other as tiles, then the map and Quit. The line under the tiles is about the one he is on. The numbers on the keys stay the same | `KitMenu.ask_start`, `MenuLook.tile` | It was nine rows of one weight under "Pick a kit", and the first two weren't kits |
| 2 | His stations' row says how many he has Held | `KitText.STORY_LINE_HELD` | |
| 3 | Every map is shown by its plan: its ground in the colour of the kit it suits, its stones, roads, Fortresses, the Well and the Thunderclast. It is drawn from the layout | `KitPlan` | Two roads and Three roads had the same icon. A changed map or a new one needs nothing here |
| 4 | The maps' screen has Back, and Escape goes back from every screen that has one | `KitMenu.GO_BACK` | |
| 5 | A row beside a higher one keeps its name over its line, and its icon in the middle | `MenuLook._settle` | On "Try any of the nine", The Long Watch's name lay on its line |

### v1.85 — 2026-12-29 (P2-70: a word about what happens to him)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | At his stations they say something now and then about six more things: a pillar that comes down on 6 or more, one of a Fortress's nine on 2 or more, a landing on 12 or more, coming up on a stone with 4 or more near, a giant he has bound, less than 30% of his Health | `KitTalk.remark`, `kit_talk_tuning.tres` | What is new since v1.78 passed without a word |
| 2 | A remark is less than a call: at least 30 s between two, at most 2 in a run about the same thing, none when they are set to "Only calls", and a call he needs cuts it short. None on Roshar, where Toa'uma never was | the same | He has to hear that somebody is at the Well |
| 3 | 25 exchanges. Two blind rounds of 33 with 22 judges (Sonnet, three of ours among nine of people's): they said AI for 11 and for 10 of 33, and for 13 and 20 of people's 99. The eleven from the first round were written again; in the game are those with the lowest scores | `KitTalkText.BOOK` | The short, neat ones were found out ("You said it after."), the plain ones weren't |

### v1.86 — 2026-12-29 (P2-71: his own stone out of his view)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | A wall or a tower he raised doesn't draw the camera in, and an aim goes past it when it is nearer to the camera than he is. In front of him both are as before | `KitCamera._ray`, `is_his` | An Earthshaper stands with his back to his own walls. In stills from the bot's runs the camera was in his shoulder, and the rest of the picture was the wall |
| 2 | Between the camera and him only the foot of it is drawn, 0.3 m high, a whole block at a time. All of it is there again when the camera looks over it, and in the views from far off | `kit_stone.gdshader` (`raised_by_him`), `kit_him` | He sees where the wall is and what comes at him |
| 3 | "They broke a tower of yours" | `KitText.TOWER_FELL` | It said "You lost a tower" |

### v1.87 — 2026-12-29 (P2-72 and P2-73: what a player sets for himself)

Only a controller had settings. A mouse had one speed, sound was on or off, and text on a big screen was as small as on a little one.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Settings**, from the pause and from the start screen: full screen, size of text and icons, glow and haze and dust, how much he sees, whether the view shakes, sound, mouse speed, which way is up. Each row counts at once and is kept in `settings.json` | `SettingsMenu`, `PlaySettings` | |
| 2 | F11 or Alt+Enter: full screen and back, any time | `toggle_full` | |
| 3 | Text and icons grow with the window from 900 lines on: 1.2 times at 1080, 2.4 at 2160. He can have them smaller or up to 1.45 times that, never so big that a screen no longer fits. The world is drawn as before, in the window's own pixels, and the mouse turns the view as far as his hand goes | `PlaySettings.scale_in`, `Window.content_scale_factor`, `PixelView` | At 2160 lines a line of text on the HUD was 13 of them |
| 4 | An icon keeps whole pixels at every size | `KitIcon._draw` | |
| 5 | **Keys**: every key and mouse button of the run, but for the numbers, Esc, P, M and the function keys. A key that is taken changes places with the old one. Texts and the HUD name the new key, by what is written on his own keyboard | `KeysMenu`, `KeySettings` | Shift under the little finger isn't for everybody, and on a French keyboard the game said Q for the key with an A on it |
| 6 | The Controller page has the same rows, with arrows and steps | `SettingsPage`, `SettingValue` | |

### v1.88 — 2026-12-29 (P2-74: The Lake)

A fifth run in "Roshar, before", and the first whose ground changes while he is on it. Jamison: "I'm thinking we could get a lot of map variety from Roshar." The map lies under warm water no deeper than a knee. Again and again the lake drains through its holes and comes back up out of them. While it is out, the people of the huts fetch the fish that lie about. What counts is how many baskets get home.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | In the water they walk at `lake_slow` and a sickness spreads `lake_sick` times as fast. He walks as always | `KitLake`, rule `LAKE` | Plaguebringer has his time while the lake is in |
| 2 | A hard landing in the water sends a ring out `wave_reach` far that shoves and stuns whoever it passes | `_run_rings`, `KitRun.landed_hard` | Meteor's is as well |
| 3 | The lake goes for the first time after `lake_first`, then every `lake_every`. It takes `lake_goes` to drain, is out for `lake_out` and takes `lake_comes` to come back. The line under the bars counts all of it down | `KitLake`, `shown` | He can plan for it from the second time on |
| 4 | While it drains, whoever is within `hole_reach` of a hole is drawn to it, and whoever gets there goes down. He is drawn too, more weakly, and is never taken. Giants aren't either | `_draw_in` | Drive them to a hole at the right moment and a whole wave is gone |
| 5 | When it comes back, water shoots up out of the holes for `gush_seconds`. It throws whoever stands there, and him, at `gush_throws` | `_gush` | A free launch for Meteor, to the second |
| 6 | There is a hole under each Fortress, shut until that falls | `open_holes`, `KitText.LAKE_SAY_HOLE` | Every Fortress changes the lake |
| 7 | While it is out, up to `fishers` people go for fish, as long as no enemy is within `fisher_dares` of it and they can be back in time. One who sees an enemy runs, one who is caught is gone and so is whoever caught them | `_send_out`, `_watch_folk` | Where he clears the mud, they fetch more. The bot had 14 to 20 baskets each time it was out |
| 8 | Some seconds after it went out, a small group comes for them from the sides. A wave comes just before the lake goes, so that the holes have something to draw | `_raid`, `wave_wait` | A whole wave from the sides was in the huts within 8 s |
| 9 | The Thunderclast is stuck while the lake is out, and hits count `clast_stuck` times. In the water they count `clast_wet` times | `breaker_goes`, `KitFoeStone.takes` | The mud is the time to go for it |
| 10 | Huts whose roofs are old boats, racks, poles, boats that float and lie on their side in the mud, fish, baskets | `art/blender/lake`, `kit_lake.gdshader` | |
| 11 | 40 exchanges. Two blind rounds with 17 judges (Sonnet, three of ours among nine of people's): they said AI for 9 of 39 and then for 2 of the 12 rewritten ones, and for 21 of people's 153. All that were called AI are out | `KitTalkText` (`lake`, `past.goes`, `past.out`) | |

The kit bot, four seeds before `people` went from 60 to 70: two Held after 399 and 447 s with 45 and 70 baskets, one Closed at 396 s with the Thunderclast at the huts, one still going at 461 s.

### v1.89 — 2026-12-29 (P2-75: people on Roshar)

Up to 120 people stood about on Roshar as one plain mesh each: a cloak, a head, no legs. Beside Taln they were the last smooth thing in the picture. Now they are pixel figures as he is.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Eight models: a woman in a robe, a man in a coat, an old one with a stick, a child, one with bedding and a pot on the back, a fisher in a reed hat, the same with a basket on the head, one with spear and shield. Each but the last in four dyes | `art/blender/kit_people`, `KitPeople.DYES` | |
| 2 | They walk, run, stand in three ways, breathe, talk with their hands, sit, duck and pick things up. Whoever has a crowd says where each one is and what they do, and `KitPeople` does the rest | `KitPeople` | |
| 3 | In a frame no more than `people_a_frame` of them take another picture, the nearest first, and no more than `people_ms` goes into drawing new ones | `kit_figure_tuning.tres` | 120 people who all turn at once would cost 20 ms and more |
| 4 | At the ferry whoever gets on walks down to the boat at `boarding_pace` and sits in it on the way over. It comes back empty. While enemies are at the landing the others duck. What counts is as before | `KitFerry` | The boat used to leave without anybody in it |
| 5 | The town has 22 people. They go between their doors, the street and the field, pull up weeds and talk. With enemies within 26 m or a storm on its way they run in, and they come out after 5 quiet seconds. There are fewer the more of the town is gone. They only show | `KitTownsfolk` | He sees whom it is about |
| 6 | The Well's guards are people with spears on Roshar | `KitFigures._read_army` | |
| 7 | One of them right before the camera is only an outline, as his army is | `kit_card.gdshader`, `see_through` | On The Pass he stands in the middle of them |

### v1.90 — 2026-12-29 (P2-76: back at a station he has Held)

Jamison, 2026-12-29: "Progression is the second priority". After a station was Held nothing led back to it, and after the ninth there was only the story from the beginning. A memory he gave up was gone for good. Not ruled: whether he goes back, and whether anything comes back to him.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | From two Held stations on he can **go back to one**. He does without its thing as before, and **without one more**, which he knows from another station he has Held. With all nine Held there are 62 ways | `KitStory.things_for`, `stations_again`, `KitMenu.ask_again`, `ask_also` | Every station is worth going to more than once, and what he learned at one goes along to the others |
| 2 | The other station's numbers go for the other thing (`KitStory.by(rule)`). The walls of The Gates stay there. The dark and the empty map don't go together, for he sees nothing on the map in the dark anyway. Soldiers who fall need the Summoner, and kits that change by themselves need two | `KitStory.ONLY_THERE`, `THE_SAME` | |
| 3 | He has **all the kits he had** from the start, with all they could do. `again_crowd` (1.6) times as many come, and the Fortress and the Thunderclast have `again_stones` (1.4) times the Health | `KitProgress.begin`, `kit_story_tuning.tres` | At 1.4 and 1.3 the bot Held 21 of 22, at 2.2 and 2.0 it Held 2 of 5. At these numbers it Held 21 of 24 on the first six stations, one seed each |
| 3b | A station has its own part of that: `again_crowd` and `again_stones` where he needs long as it is (The Muster 0.65 and 0.7, The Unlettered Stair 0.7 and 0.7, Where He Kept the Count 0.7 and 0.8), `also_crowd` where its thing goes along to another (Sleep 0.7, since they never stop coming) | `KitStation`, `stations/*.tres` | The bot was still going after 7 minutes in 6 of 6 there. Now it Holds 7 of 9 on those three, 4:26 to 7:28 a run; both others were without Sleep |
| 3c | Where He Kept the Count, the first time too: `crowd` 1.25 (was 1.4), `stones` 0.8 (was 1.15) | `stations/count.tres` | The bot needed 8 to 10 minutes and Held 1 of 3. Now 4 of 4, 4:35 to 7:05 |
| 4 | The first time he Holds a station without a thing he hasn't done without there, **a memory he gave up comes back**, his choice of the last three. **What he got for it stays.** They talk about it first of all in the next quiet moment. Taln's face and the fog go by what is still gone | `MetaState.stations_again`, `memories_back`, `KitTalk.memories_to_come_back` | A way back that asks more of him than the way there |
| 5 | On his path a dot under a station stands for each thing he has Held it without | `StoryPath` | Seen, not read |
| 6 | "Begin the story again" asks first, and a hasty press keeps his marks | `KitMenu.ask_over` | It wiped everything with one press |
| 7 | Testers: "Try any of the nine" has a page for one more thing as well | `KitMenu.ask_try` | |
| 8 | 30 new pieces: eight for going back, two for each of the eleven memories. In two blind rounds Sonnet named ours 26 of 36 times beside one by a person (guessing: 18); six it was surest of were rewritten | `KitTalkText.BOOK` | |
| 9 | `again_on` takes it all away. The kit bot goes back with `--also=<station,station>` or `each` | `kit_story_tuning.tres`, `run_kit_bot.gd` | |

### v1.91 — 2026-12-29 (P2-77: the runs on Roshar shorter, the copies counted right)

After so much had changed around them the bot played every station and every Roshar run again. On the nine it Held 24 of 30, most in 3 to 6 minutes. Four of the five on Roshar were too long or too hard.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The Night Before**: `crowd` 0.7 (was 0.8), `tougher` 1.6 (2.0), `stones` 0.45 (0.8), a copy every 22 s (17), at most four of them (6) | `stations/night.tres` | Whenever he went for the Thunderclast the copies went for the town, so it knelt all of its 180 s in most runs. The bot Held 1 of 3 in 6 to 9 minutes, now 4 of 4 in 4:31 to 5:47 |
| 2 | **Eleven Years**: `crowd` 1.35 (was 1.6), `tougher` 1.7 (2.0), `stones` 0.75 (1.0) | `stations/eleven.tres` | 1 of 3 in 7 to 10 minutes, now 4 of 4 in 5:00 to 8:30 |
| 3 | **The Pass**: `tougher` 1.6 (was 2.0). **The Lake**: `tougher` 1.5 (was 1.8) | `stations/pass.tres`, `lake.tres` | The Pass was Held 1 of 3, now 3 of 3 with 55, 9 and 35 people there. The Lake 2 of 4 before; the seed it lost longest is Held now |
| 4 | Fixed: the end of The Night Before said hundreds of copies had got into the town. The warning for the Well (v1.76) asks all the time what somebody would cost, and each question counted as one who got in | `KitPast.got_in`, `KitCopies` | |

### v1.92 — 2026-12-29 (P2-78: the first ten minutes of a new player)

Jamison, 2026-12-29: "we still want those basic loops and QoL/UI to be tight tight tight". The first run of the story was filmed as somebody plays it who has slow hands and no save, from the start screen to the second station.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The two buttons of the kit he begins with** are on a card each, once ever. A card stays until he has used that button (2 to 14 s), the button glows meanwhile, and one he has found himself isn't told. A kit he takes on the way is told the same way. The Earthshaper's Tower and the Summoner's Raise, which those have from the start, are told too: they never had a card (`Kit.from_the_start`). The station's own card comes after them | `KitHud._introduce`, `TEACH_*` | At The Shelf the first card said he falls through where he landed. Nothing said that he can throw himself |
| 2 | **Where the Fortress is** that he is told to break, or the Thunderclast: its picture in a ring with the distance, over it or at the side it lies on. For 14 s when it is new, and again once he hasn't struck it for 30 s, only from 40 m off, never while the Well needs him or over the whole map. On The Pass it is the next one in their road. At Where He Kept the Count there is no distance | `KitGoalMark`, `KitRun.goal_stone`, `goal_told`, `goal_idle`, `goal_near` in `kit_run_tuning.tres` | "Break the Fortress." stood at the top, and the Fortress was somewhere behind the pillars |
| 3 | At a fork each station says **which kit he gets there**, with its picture | `MenuLook.tag` | The rows had only what Taln says about it |
| 4 | At the end of a run the HUD is gone from behind the menu | `KitMenu._on_ended` | A card and the bars stood half dimmed round it |
| 5 | The pointer to the Well and the new mark write their distance over the ring when they point back at him | `KitPointer._draw` | Under it, it stood behind his buttons, and behind him is where the Well mostly is |
| 6 | Without names, what he has to break is **counted by what stands on the map**: "Break that one.", "Break both of those.", "Break all three of those.", then "Break the other one." or "Break the other two." | `KitText.NAMELESS`, `KitRun._nameless_aim` | Back at a station with one Fortress or three (v1.90) it still said both |

### v1.93 — 2026-12-29 (P2-79: what they have said)

They tell their talks in pieces over many runs, in the middle of a fight, and a piece that goes by unheard was gone.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | A page, **What they've said**, from the pause and from the stations screen: this run's talk with its calls, and every talk as far as they have told it, also a piece they were cut short in. It opens from the screen where he may give a memory up too, to look at them once more. A picture for each with a bar for how much is told, a shadow for one they haven't begun. A press goes further down, so do the wheel, Page Down and the right stick | `SaidMenu`, `KitTalk.heard`, `KitTalk.told_of` | Nothing could be looked up |
| 2 | **Once he has given a memory up**, his own lines are gone from it (". . .") and Toa'uma's are still there. They are back when the memory comes back (v1.90) | `SaidMenu._piece` | The price is there to see. Before, only a few remarks told of it |
| 3 | The talks that are no memory have a name and a picture too: Whose left, His grandmother's pot, Toa'uma's cousin, The marks on the wall, Guessing, Who brought Toa'uma, The tooth, When Toa'uma was big, The nine | `KitText.TALKS`, `art/pixel/icons/src/story.txt` | The page shows them all |

The names in row 3 are proposals.

### v1.94 — 2026-12-29 (P2-80: a place he comes to again)

He comes to a station again after it is Closed, and since v1.90 after it is Held, and several stations had one piece for the end and one for a Fortress.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Once a station's own pieces for its beginning, a Fortress down, Held and Closed are used, they say one of 33 that are right anywhere, and nothing twice before all of them. Not on Roshar | `KitTalk._or_more`, the pools `more.*` | Three runs at The Gates ended with the same four lines |
| 2 | 22 new calls: the Thunderclast going down on its knees and getting up, the Well low, a quiet moment | `bark.opens`, `.rises`, `.well_low`, `.quiet` | He hears these in every run, and there were three to six of each |
| 3 | Where nothing has a name, neither do the cards for his buttons and for two kits together, the lines about a kit, a Fortress or the Thunderclast, or the Earthshaper's hint | `KitRun.called`, `KitHud._title` | The Unlettered Stair said "Left button   Strike" |
| 4 | The Earthshaper's hint names the button he has set for a tower. It always said Q | `EarthKit.hint_text` | Keys can be changed since v1.87, and a controller has no Q |
| 5 | It is darker behind the lines at the top of the screen | `KitHud._build_shade` | A Fortress's eye and crystals stand right behind them when he is near, and a bright sky on Roshar |
| 6 | Back at the last four and The Parting: less Health for the Fortresses and the Thunderclast (`again_stones` The Parting 0.75, The Muster and Where He Kept the Count 0.6, The Unlettered Stair 0.5, and there fewer of them, `again_crowd` 0.6), and half as many where he doesn't sleep (`also_crowd` 0.5) | the stations' `.tres` | The bot's runs there took 6 to 9 minutes. Now 2:40 to 5:50, without Sleep 3:30 to 8:20, and one of the last fifteen Closed (The Quiet Field without Sleep) |

The 55 pieces were written as 71, judged blind by Sonnet (3 of ours among 12, the others by people): 15 of 66 called an AI's, people's 25 of 198. The 16 most suspected went. The other 50 with fresh judges: 10 of 51 called an AI's, people's 31 of 153.

### v1.95 — 2026-12-29 (P2-81: the whole way)

With all nine Held the story had no end, only stations to go back to. Now he can go from the first to the last in one go. `KitMarch` in the code; its numbers are in `kit_march_tuning.tres`, and `on` there takes it away.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | "The whole way" is the first row of the stations screen once all nine are Held. He goes through all nine in order. At six of them any one Fortress has to come down, at the third, sixth and ninth the Thunderclast, which kneels from the start | `KitMarch`, `goals` | A place is over in one to three minutes, so nine of them fit in one sitting |
| 2 | One Well does for all nine. It gets 12 % back between two places (`well_back`). Whoever leaves in the middle of a place comes back to the Well as low as it was | `KitMarch.tick`, `leg_over` | It is the one thing he carries through |
| 3 | He has all four kits with everything from the start, and the rule of the place he is at | `KitStory.has_all` | He has Held all of them |
| 4 | Between two places he picks one of three things to do without from there to the end (P2-76's eight). Each comes with a kit that hits a third harder from then on. What the next place takes anyway isn't among them. The same three are there if he looks again. By the ninth place all eight are gone | `KitMarch._offer`, `KitMenu.ask_without`, `KitStory.without` | A choice every two minutes that he feels for the rest of the way |
| 5 | He can stop between two places and go on another day. From the fourth and the seventh place he can begin again, with at least 60 % in the Well. If the Well goes dark the way is over, and those two stay | `MetaState.march`, `march_third` | Fifteen minutes shouldn't have to be fifteen minutes in one go |
| 6 | He arrives with waves behind him (`waves`), so runners, slingers and big ones come at once. The first two waves of a place are nearer, and all of them come a quarter sooner after one another | `near_waves`, `wave_wait`, `KitRun.first_wave` | In two minutes a run's slow beginning would be all there is |
| 7 | At the top of the screen: which of the nine he is at, and a small picture for everything he does without | `KitHud._card_of_way` | Eight things are more than he remembers |
| 8 | When the last Thunderclast is down it doesn't end. Nobody is there and nobody comes, the dark goes off the place, and the screen empties. A mark shows where on his wall the next stroke goes. He strikes three times (F), and the count is one more. Then it is quiet for a while. Then they are all there again, the picture goes up over the wall, and it goes dark | `KitMarch._tick_quiet`, `KitTally.show_fresh`, `KitCamera.lifted` | The Bible: the end stays inside the cycle, and the best there is is still holding. No scene out of his hands: it stays quiet as long as he stays away from the wall |
| 9 | Each time he has gone the whole way, there are 20 % more of them the next time. The quickest way is kept | `more_each_time`, `MetaState.march_best` | Something to come back for |
| 10 | 69 pieces for it: as he sets out, for each thing he goes without, between two places, far down (from the seventh place on he is far gone), the Well dark, and six at the wall | the pools `way.*` | |
| 11 | "Try any of the nine" has a row for it, from the first, fourth, seventh or ninth place; nothing is kept | `KitMenu.ask_march_try` | Testers needn't Hold nine stations first |

The 69 pieces, judged blind by Sonnet (3 of ours among 12, the others by people): 18 of 69 called an AI's in the first round, people's 25 of 207. The 19 most suspected were written again. With fresh judges: 9 of 69, people's 20 of 207.

The bot with a good player's hands went the whole way three times out of three, in 15:18, 16:05 and 17:59 (about a minute of each at the wall), with 100, 48 and 58 % in the Well at the end and as low as 22 % on the way. With slow hands (`--beat=1.1 --skill=0.6`) it got through seven and eight places before the Well went dark, two of two, at stones about a tenth harder than now.

### v1.96 — 2026-12-29 (P2-82: a clear picture, and buttons that answer)

The bot now looks at the screen as well (`--screen`, `KitScreen`): ten times a second it asks what stands before Taln and which parts of the HUD lie on him or on each other, at 1280x720. Over 18 runs, what pops up in the world lay on the talk box up to 18 % of the time, the ability row covered more than a third of him 2 to 8 % (nearly always as Meteor, falling), and the mark over the goal lay on something 1 to 2 %. Stone hid him at most 0.3 %, so nothing changed there.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | What pops up at a place in the world ("13 burst") and the marks over the Fortress and the Well step aside, by the shortest way, for whatever else is on the screen, and for each other. A mark that had to go still points at its place | `HudRoom`, `KitHud.taken`, `KitPointer.box` | Two texts on each other are none |
| 2 | The camera comes down no more than 0.3 m after him when he falls (`fall_behind`), and stands 0.6 m higher while he is in the air, not 0.9 (`air_lift`) | `kit_camera_tuning.tres` | He fell behind his own buttons just when he aims a landing |
| 3 | An ability pressed up to 0.3 s before it is ready goes off as soon as it is (`press_early`). The same with the leap, also pressed that long before he lands. Another kit in his hand, and it is forgotten | `KitHands`, `kit_body_tuning.tres` | Until now such a press did nothing, and he had to press again |
| 4 | Pressed earlier than that, the button shakes and doesn't light | `KitHands.refused` | It lit as if it had worked |
| 5 | Beside his Health: his leap (in the air with Meteor his: the drop) and the way under the map, each filling up again until it is ready. The Health bar is shorter for it | `KitHud._show_ways_out` | They take 5 and 4 s, and nothing on the screen said so |
| 6 | The left button held goes on when he takes another kit | `KitHands.take` | Every kit strikes with it |

Measured again over seven runs: 0.1 % at most on him, and 0.1 % on each other, but for one run with 1.3 % (a pop half off the top of the screen).

### v2.90 — 2027-01-01 (P2-179: what two bug hunts found in the three modes)

Two readers went through v2.87 to v2.89 looking for what a player would run into. Nobody had played it yet.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | "Will you break?" takes no answer for 1.3 s, and its rows are faint until then. Numbers and Space do nothing there, only a click, Enter or a controller | `KitMenu.wait_for_him`, `NO_KEYS`, `waits` in `kit_final_tuning.tres` | The Well goes dark in the middle of a fight. 4 turns a kit's auto on there, and was "Yes" here |
| 2 | Whoever leaves while he is asked is asked again. Years count once a place is over. His trees are as they were when the Final began | `KitFinal.State` `asked`, `tree` | Leaving was a way round the question, starting over made years, and points moved in between gave back what he had given up |
| 3 | A Thunderclast at the Well takes as much in the Final as anywhere. Only those who get in cost twice | `KitRun._watch_well`, `_hurt_well` | The goal said three blows, and the second one was the end |
| 4 | Nothing is bought, offered or given up without what it needs: Muster the call, Burst and There and back the push, Twice the Cairn | `KitTree.NEEDS` | They did nothing without it |
| 5 | In a Desolation run, people who know every lesson don't wait for another. At the last place nothing is promised for after it. A Fused shows him nothing he has picked already | `KitRogue.go_to`, `places`, `KitCycle.ways_for` | A very good run stood still before the fifth place, and three of five rewards there never came |
| 6 | A run that ended early isn't one he has been through. Its last screen is there again if he closes the game on it. The lesson somebody wrote down is for one run. "Begin" keeps his level | `KitRogue.finish`, `KitCycleScreens` | The screen said other things than the game did |
| 7 | A level counts on Braize too | `KitHold` | It said "all of them" |
| 8 | No "Start over" in the pause of a Desolation run or the Final | `PauseMenu._goes_on_from_it` | A fight begun again until it suits him can't go wrong |
| 9 | The story from the beginning leaves the other two modes alone | `MetaState._forget_modes` | It took his levels and his longest, and didn't say so |
| 10 | What can't be picked can't be picked with its number either, and the trees take no numbers | `KitMenu.press` | 9 began The Count on a new save |
| 11 | At The Gates the goal says to put a point into Push until he has it | `KitStory.how_text` | It told him to press a button that did nothing yet |
| 12 | Falling stars come down a little ahead, on whoever is within 4 m of where one would land, and hit harder (0.5 to 0.7 of his landing) | `star_ahead`, `star_finds`, `star_share` in `kit_knack_tuning.tres` | He goes on from where he landed, and most of them fell behind him |

### v2.96 — 2027-01-01 (P2-185: what two logs of build 42 showed)

Jamison played a Desolation run and the Final Desolation on the Mac (build 42). The logs of his first place and the hold after it showed the first two.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | In a Desolation run a Fortress that falls gives him no kits. He has what he picked, whatever he has Held on Braize | `KitStory._on_outpost_fell` | He began with one kit and had all four after 46 seconds: the rule that gives him his other kits back at a station did it there too. Bots and checks begin with nothing Held, so none of them ever saw it |
| 2 | The marks on the ground that are only made in the middle of a run (a lane, the ring of the one under the ground, a turning Fortress's) and every kind of shape the HUD draws are got ready by the graphics card before a run begins | `KitWarm` | One picture took 628 ms, in the ten seconds in which the first Skater marks its lane. The engine's own count says that the card got one thing ready right then, and none with this. That it was the same on his Mac isn't measured |
| 3 | A log says which mode a run was and what he had in it, each picture that took longer than 120 ms and what was on, each point he earned, when he was asked whether he breaks and what he gave up | `KitRunLog` | From the two logs nobody could tell a place of a Desolation run from a run on its own, or a hold from the Final Desolation |
| 4 | "Begin the story again" tells him again how things work, and says before it that the other two modes stay as they are | `MetaState.begin_story_again`, `KitText.STORY_AGAIN_LINE` | "Would like to start from scratch for that." The goal of the first station wouldn't have said how to get a Fortress down, since he knew it once |

### v2.95 — 2027-01-01 (P2-184: twice as many of them, for one more point)

He asked for a campaign with payoffs he can feel. Bots that play like somebody new Held 27 of 27 stations at the first try, and he himself was never down in nine runs, so what he buys had nothing to show itself against. A first version, not ruled. `twice` in `kit_tree_tuning.tres`; 1 takes it away.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Over the campaign's map he can set whether twice as many of them come, from his first station on. It stays until he takes it back. Their Fortresses and the Thunderclast have 1.5 times the Health then | `MetaState.twice`, `KitChapter.twice`, `KitCampaignScreens`, `twice`, `twice_stones` in `kit_tree_tuning.tres` | He said that The Shelf was too hard once, so harder has to be his own choice. With twice as many alone he was through before the crowd got to matter |
| 2 | Each of the fourteen chapters gives one more point the first time he Holds it like that: 65 at most, where everything costs 83 | `KitTree.Point.TWICE`, `KitTree.bits_in` | What he does for it goes into his kits |
| 3 | Where he goes back to a station with that on, the first row is the station as it was the first time | `KitMenu.ask_also` | He could only go back with one thing less, so two hard things came together |
| 4 | After a Well that closed there is a row for the same again with as many as usual, and the pause says that there are twice as many | `KitMenu.ended`, `PauseMenu._show_here` | He may have forgotten that he had set it |

Measured with `--story --new=0|1 --twice=<x>,<y>` (two seeds; bots that play like somebody new). Twice as many alone: the first three stations and the last four as before, the Well closed at The Quiet Field and The Parting in 3 of 5. With 1.5 times the Health for their stones: 20 runs, 9 of them closed, eight of those at The Quiet Field (these bots keep the Summoner in their hand there, whatever they have) and one at The Gates; runs take 150 to 490 s instead of 90 to 260.

### v2.94 — 2027-01-01 (P2-183: a kit that hits harder shows it)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | For each step a kit hits harder (the first four) there is 16 % more light and there are 16 % more bits on whoever it strikes, and more dust where he lands. From the second step on a landing has a ring in its ring. It only shows | `KitHits.grown`, `step_times`, `steps_most` in `kit_hits_tuning.tres`, `MeteorKit._show_landing` | "Harder" is in every tree and was the dullest thing in it: nothing of it was to be seen but a number |
| 2 | With "Gleaning" a light in the Summoner's color goes from whoever burst to him, as a Fused's lights do. It only shows | `PlagueKit.burst_at`, `glean_wide` in `kit_pair_tuning.tres`, `KitPair`, `KitFusedLights.rise` | His motes went up and he didn't see from where |
| 3 | With "Anvil" there is a light on everybody who is crushed, a line from him to each stone they are crushed against (six at most) and how many it were, as with a wall he pushes | `KitPair._crush`, `anvil_shows`, `anvil_streak` in `kit_pair_tuning.tres` | In the film of it nobody could tell it from a landing |
| 4 | The tile of a Desolation run that waits says where, how long and how many, and no more what a run is | `KitCampaignScreens.start` | The last line went past the tile's edge |

### v2.93 — 2027-01-01 (P2-182: what two kits do together, in a Desolation run)

He asked for a roguelite. A first version, not ruled. Numbers in `kit_pair_tuning.tres`; `on` takes all six away.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Six rare picks, one for each two of the four kits. One of them is among the three from the moment he has two kits until he has taken one, the others come by weight (1.6) | `KitPair`, `KitRogue.offers`, `run_weights` | Nothing he could pick changed how two kits play together, so a run was three kits beside each other |
| 2 | Sown ground (Meteor, Plaguebringer): a cloud of 3.4 m for 4.5 s where he lands at 18 m/s or more, at most every 1.4 s | `KitPair._on_landed` | The sick are where he comes down next, and they burst under him (Splash) |
| 3 | Anvil (Meteor, Earthshaper): at 16 m/s or more, 34 to whoever is between him and a wall or a tower of his within 13 m, 24 degrees to either side. The wall takes nothing | `KitPair._crush` | A wall is worth raising before he throws himself |
| 4 | Levy (Meteor, Summoner): two hounds for 20 s for a landing that strikes ten, six at most. They take up no room | `KitPair._levy` | A full crowd is something to land in |
| 5 | Moss (Plaguebringer, Earthshaper): whoever comes within 2.1 m of a stone of his walls or a tower falls sick | `KitPair._moss` | They all come to his walls |
| 6 | Gleaning (Plaguebringer, Summoner): 0.4 motes from each who bursts, beside what he gets for who falls | `KitPair._on_burst` | An army that grows with a chain of bursts |
| 7 | Garrison (Earthshaper, Summoner): two shields and two slings by each new tower for 50 s | `KitPair._on_tower`, `EarthKit.tower_raised` | A tower is a place then |
| 8 | What each did is counted like everything else he picks. Muster, which counted nothing since v2.91, does now | `KitWorth`, `KitUnit.worth_as`, `KitCloud.worth_as` | The twelve who come to his call belong to no kit, and nobody asked them |

### v2.92 — 2027-01-01 (P2-181: what a choice costs him)

From two first looks at the new screens by somebody who had never seen them. Interface only.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | In a Desolation run the screens he picks on say how many people he has and with how few it is over, and where he goes next how many days he has there | `KitCycleScreens._who_is_left` | It is what he can lose, and he couldn't see it as he chose |
| 2 | "Three others" instead of the three before him: once at the beginning and once more for each place behind him. None of those he has just seen, as rare as they were, kept with the run | `KitRogue.see_others`, `run_others`, `run_others_more` | Three he had no use for were a pick for nothing |
| 3 | A card says what of his it goes with, and that it is rare | `KitCycleScreens._goes_with` | The gold edge alone told nobody |
| 4 | Shorter, plainer words for what is harder at a place and what he gets there | `KitText.TWISTS` | Two of them went past the edge of their card, "takes a third more" could be anything |
| 5 | Between two rows of a tree stands a lock with how many points more open it, or a line once it is open, and over the trees what a square is | `KitTreeScreen._step_to` | He had to point at something shut to find out why |
| 6 | "Will you break?" is alone on the screen. No says how much of the Well he gets back. Yes says how many years it was, and his longest | `KitFinalScreens._ask_break`, `yes_line` | The first card of the run stood beside it, and neither answer said what it gives |
| 7 | Beside the biggest thing he has, he is asked for two that did something for him (20 or more) before any he has no use for. The same three if he leaves and comes back | `KitFinal.asks_for`, `asks_from`, `State.asking` | What he never uses is no price |
| 8 | After a chapter "Go on" says how many points he has to spend, and where the Well closed there is a row for them | `KitMenu._on_ended` | What he had earned was a line among others |
| 9 | The end of a run and of the Final says his best where he didn't beat it | `KitCycleScreens._done`, `KitFinalScreens._done` | A number alone is neither good nor bad |

### v2.91 — 2027-01-01 (P2-180: what his points did, and trying them out)

His words for the campaign: "let players invest in specific kits and feel the payoffs". A first version, not ruled.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Each thing in the trees counts what it did: who fell to it, and for Spores, Clouds, In the eye and Sick stones who fell ill, for the Lantern whom it mended. Wider counts only those he wouldn't have reached, Harder only those who would have stood. Quicker, Deeper, Bigger army and the call count nothing | `KitWorth` (`run.worth`), `SwarmServer.set_worth`, `set_worth_without`, `take_worths` | A point that is in a kit was only a number on a screen |
| 2 | The end of a chapter shows the three that did most. So do the ends of the Final and of a Desolation run, over all their places | `KitWorth.facts`, `KitCampaignScreens.did` | The same |
| 3 | The trees say of each thing he has what it has done so far, in the campaign and the Final together. It stays if he takes the point back | `MetaState.worth`, `KitTreeScreen.state_of` | He can tell what was worth it before he moves points |
| 4 | "Will you break?" says under each thing he could give up what it has done since he came | `KitFinalScreens._has_done` | It is a harder question then |
| 5 | "Try them out", beside the trees between two runs: practice with a crowd and his kits as they are, where everything in the trees is free and needs no row over it, only what it needs to do anything. F opens the trees. He can put his points in the way he has it there, if he has enough of them | `KitTree.begin_trial`, `KitPractice.trial_kits`, `KitProgress.is_trial`, `KitTreeScreen` | Somebody who saves eight points for the thing at the foot of a tree wants to have seen it |

### v2.89 — 2027-01-01 (P2-178: the Desolation run)

Jamison: "Ok that last desolation is nuts. But good so far. Let's split things into a campaign mode …, a desolation run mode (roguelite), and a final desolation mode". The split is ruled. How each of the three works is a first version, nothing of it ruled. The five Desolations of v2.84 are the Desolation run now.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | He begins with one of three kits and one thing it does. Everything else he gets on the way: twice one of three as he begins, twice after each place, once after each hold. A thing is an ability, a step up, a way, a kit's small one, a kit's big one (from five things for that kit on) or another kit, three kits at most | `KitRogue`, `run_*` in `kit_cycle_tuning.tres` | Every run had the same four kits with everything they can do |
| 2 | He picks where the next Desolation is: three places, the first as it always is, the others with something harder and what he gets for it: a third more of them (two things more), stones with half as much Health again (a day more), a day less (one thing more, a rare one), two more Fused (two ways from them), each a third tougher (200 people more) | `KitRogue.places`, `TWISTS`, `go_to` | The five came in one order with one difficulty each |
| 3 | Fewer than 150 people after a place, and the run is over. Once he is through all five, the next level is open: 12 % more of them, 8 % tougher and 12 % more Health for their stones for each, nine levels. One lesson he picks gets written down, and people know it as the next run begins | `KitRogue.is_over`, `finish`, `MetaState.cycle_level`, `cycle_keeps` | A run couldn't end early, and nothing of one was there in the next |
| 4 | The Ferry has half as many of them against the other places, whenever it comes. The fourth and the fifth Desolation are easier: crowds 1.7 and 1.85 (from 1.9 and 2.1), toughness 1.25 and 1.35 (1.4 and 1.55), stones 1.35 and 1.5 (1.5 and 1.8), four Fused in the fifth instead of six, two days before it instead of one | `place_crowds`, `crowds`, `toughers`, `stones`, `fused_at`, `days` | "That last desolation is nuts." The kit bot had 3,307 of them down there in 259 s, 554 at once; 1,045 at the place before it |
| 5 | A Fortress and the Thunderclast have two thirds of their Health while he has nothing, and all of it once he has ten things | `KitRogue.stones`, `run_stone_bare`, `run_gains_usual` | With one kit and one ability he has to get through the first place |
| 6 | What he has stands on its screens as pictures, a kit with all he has for it beside it | `KitBuild` | He picks by it |

`KitRogue.on` = false (or `rogue` in the tuning) brings back the five in their order with all of his kits; `p2_173` and `p2_174` play them like that.

### v2.88 — 2027-01-01 (P2-177: the Final Desolation)

Jamison: "a final desolation mode (endless on braize, not for the faint of heart. \"Will you break?\")". A first version, nothing beyond those words is ruled. He never breaks himself (Narrative Bible): the player is asked.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | His nine places on Braize one after the other, in another order each time, each with what he does without there. One thing has to come down at each: any one Fortress, or at three of them the Thunderclast, which kneels from the start. It doesn't end | `KitFinal`, `goals` in `kit_final_tuning.tres` | Braize without an end |
| 2 | One Well for all of it. It is at the next place as the last one left it, and a tenth of it comes back on the way | `well_back` | One thing that runs out |
| 3 | 13 % more of them at each place than at the one before, twice as many at most, and 10 % tougher without an end, and the waves begin two further on. Each that gets in costs twice as much. From the third place on Fused come too, with more lights the farther he is | `crowd_grows`, `tougher_grows`, `waves_more`, `toll`, `fused_*` | "Not for the faint of heart" |
| 4 | He has all four kits as he has made them in the campaign. Between two places he takes one of three: something new for a kit, a step up, a third of the Well, or one of the things he gave up. None of it changes the campaign's trees | `KitFinal.offers_for` | What he put into his kits pays here |
| 5 | The Well goes dark: everything stands still, and "Will you break?". No: he gives up one of three things he has, the Well burns again with half of what it can have, every one of them on the map is gone, and the waves begin again as small as they were when he came here. Yes: it is over. With nothing left to give there is no question | `KitFinal.asks`, `go_on_without`, `KitFinalScreens._ask_break` | His question |
| 6 | It is counted in years, half a year a second. His longest is kept, and one he is in the middle of waits for him | `years_a_second`, `MetaState.final`, `final_best` | How long he held out |
| 7 | As hard for everybody, as if he had it on "as it was" | `KitRun.how_hard`, `hard` | The years of two runs can be compared |
| 8 | Open once all nine are Held, and to a tester before that (`try_on`) with all four kits and every button; then nothing is kept | `KitFinalScreens.is_open` | It is for the end |

### v2.87 — 2027-01-01 (P2-176: the campaign, a tree for each kit)

Jamison: "a campaign mode (lean more RPG, let players invest in specific kits and feel the payoffs) where the abilities are learned/unlocked". A first version, nothing beyond those words is ruled.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | The start screen has three modes on it: Campaign, Desolation run, Final Desolation. Free play, practice and the settings stand under them | `KitCampaignScreens.start` | Everything stood in one list |
| 2 | The campaign's chapters are his nine stations and the five places on Roshar, which open between them: after The Shelf, after The Watch and The Gates, after The Quiet Field, after The Parting and the Ninefold Descent, after The Muster and The Stair. Each has its own crowd, toughness and stones for when it comes | `CampaignMap`, `roshar_after`, `roshar_*` in `kit_tree_tuning.tres` | Roshar was a list apart from his story |
| 3 | A chapter gives a point each for the first quiet spell, the first Fortress (or the third quiet spell), and for getting through; a station another one for going back there with less. What he has got he keeps if the Well closes. Whoever Held a station before has its three | `KitChapter`, `KitTree.Point`, `MetaState.chapters` | Something to get in every run, also in one that goes wrong |
| 4 | Each kit has a tree of four rows: its abilities and a small one; three steps up and more abilities; its ways; one big one. A row opens once he has 2, 4 and 8 points in the rows above. An ability or a small one costs 1, a way 2, the big one 4, the steps 1, 2 and 3. All the points there are buy about two thirds of everything. Between two runs he can take any of it back for nothing | `KitTree`, `KitTreeScreen`, `MetaState.tree` | "Invest in specific kits" |
| 5 | In a chapter he has every kit he has come to from the first minute, with what he bought for it. Nothing comes by itself there. A point he gets in a run he can spend at once (F): the trees open, and what he takes is his | `KitProgress.is_settled`, `KitChapter.give_more` | Before, a kit's things came in a fixed order for nothing |
| 6 | The four big ones. Meteor, nine stars: a landing at 26 m/s or more brings nine stones down round him, every 5 s. Plaguebringer, outbreak: what bursts reaches three times as far, and whoever it kills bursts too. Earthshaper, keep: his towers are higher and wider, take 2.6 times as much and throw three stones. Summoner, muster: his call brings twelve soldiers for 16 s | `KitKnack.BIG`, "The big one" in `kit_knack_tuning.tres`, each kit | "Feel the payoffs" |
| 7 | The four small ones: a landing a quarter wider, thorns a third faster, 60 % more stone, room for five soldiers more | `KitTree.more`, `Kit.plain` | One more thing in the first rows |
| 8 | 1 % more of them for each point he has, 0.6 % tougher, 0.8 % more Health for their stones | `crowd_a_point`, `tougher_a_point`, `stones_a_point` | The later chapters were made for fewer kits at a time |

`on` = false in `kit_tree_tuning.tres` takes the three modes away: the start screen and his stations are as before.

### v2.86 — 2026-12-31 (P2-175: what his blows look like, and the ground of Braize)

Jamison: "Then we can work further on QoL, juice, and facelifting." Second round, over the rest of the game. In the logs of his nine runs 2,361 of 2,586 presses were the left button, 1,198 of them Plaguebringer's thorn and 600 Summoner's bolt, and both were a line a few pixels wide with three sparks at its end. A first version, nothing of it ruled. It only shows: no blow takes more or less than before.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Plaguebringer's thorn is a dart with three leaves that turns on its way, from his hand as he holds it out, with a line behind it and light at his hand (none with the sight, where it would stand before whom he aims at). It stays in whoever it struck while they are ill, 6 s at most | `KitHits.shoots`, `stays_in` | He looks along it, so a thin line was a dot to him; nobody could see who had one |
| 2 | Summoner's bolt goes from side to side on its way, with two that branch off. It ends on whoever it strikes, who may be a little beside where he aims (`bolt_pad`) | `KitHits.bolt` | As in 1; and it ended beside them |
| 3 | A sign over the one his bolt has marked | `KitHits._show_sign` | His army goes for that one, and nothing said whom |
| 4 | Meteor's fist leaves one crescent as long as his reach, by turns from the left and from the right, in place of twelve short lines. Earthshaper's spikes break the ground where they come up | `KitHits.swing`, `breaks`, `kit_slash.gdshader` | The short lines didn't look like one blow |
| 5 | Light where a blow of his strikes, at six of them at most, wider if they go down, about two thirds of it for a kit on auto. "White flashes" in the settings makes it smaller and less white | `KitHits.strikes`, `HIT` in `kit_bit.gdshader` | A blow that struck one of twenty looked like one that struck nobody |
| 6 | What he raises comes up in dust: a wall, a tower, a Cairn, a giant. A wall on its way leaves dust and open ground behind it. Where it stops hard dust goes up over it, with a light for whoever it crushed, and the view shakes more for each, up to 0.3 | `KitHits.rises`, `slides`, `slams` | A wall that crushed 21 of them against a ledge said so in words and showed nothing |
| 7 | Loose stone goes in to a Cairn from as far as they hear it | `KitHits.draws` | Its pull was a number in the text |
| 8 | Spores are thrown in a husk with points, whoever bursts goes off with light, whoever is called comes up in a line of light | `KitShots`, `PlagueKit.burst`, `KitHits.comes` | Spores were a green ball as big as his chest, and Burst was thin rings on the ground |
| 9 | Loose stone lies on the ground of every map of Braize, broken off that map's own rock: 4.5 heaps in 100 m², half of them at the foot of something, none on a road or round the Well. Nothing stops at it | `KitDress.loose_of`, `KitPlace._lay_loose`, `loose*` in `kit_place_tuning.tres`, `loose` in a `KitLand` | Roshar has grass; Braize's ground had nothing on it to see his speed by |
| 10 | A script error for one frame after the last hold of the five Desolations is gone | `KitHold.years` | Found by the kit monkey; he saw nothing of it |
| 11 | Spikes stand left and right by turns, eight of them, as wide as what they strike (1.7 m) | `EarthKit.spikes` | The row goes away from him in a straight line, so he stood before all of it but its end |
| 12 | A ribbon behind something that flies is never wider than about a twentieth of the picture's height, and light at his hand isn't drawn where the eye stands right behind him | `kit_trail.gdshader`, `KitHits.AT_HIS_HAND` | A slinger's stone that went past close to the eye was a white slab over half of the picture |
| 13 | While a warning stands in the middle, a combo he knows isn't named, and the name of one goes when a warning comes. The first time of each it is a card, as before | `KitHud._on_combo`, `warn` | Four texts stood round him at once where he had to get out of a ring |

### v2.85 — 2026-12-31 (P2-174: comfort and looks, first round, on the five Desolations)

Jamison: "Then we can work further on QoL, juice, and facelifting." A first version of the first round, nothing of it ruled. No new line is said in it.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | The days before each of the five are spent at the place itself. The camera stands before it, people go about, and the lessons stand beside it. After each lesson a day goes by in 1.1 s: the sun goes down and comes up on the other side, and what they learned is there in the morning. Nobody comes, it is no time he has fought, and the pause stays shut. Then it is dark for a quarter of a second and he is there | `KitDays` (`run.cycle.days`), `days_*` and `day_goes` in `kit_cycle_tuning.tres`, `KitPlace.turn_the_day` | He picked from eight tiles in front of an unrelated map of Braize, and saw what a lesson does only in the fight |
| 2 | Something stands there for the five lessons that showed nothing: a forge and a rack of spears, a cloth over a bed, hatches in the ground, tablets, and fires on poles along the roads. One piece more when they know it well. None of it is solid | `KitTaught`, `kit_lessons.glb` | A place he has taught for looked like one he hadn't |
| 3 | Signal fires say which road: when somebody sees a Fused, the fires along the road it will come down are lit, the farthest first, 0.35 s apart, until it is down, and they are on the small map. A Fused comes in on its road, 46 m out, no longer in a straight line toward where waves begin | `KitTaught.light`, `KitMap.draw_fire`, `KitLegend`, `KitCycle._send_fused`, `_on_the_way`, `fire*` in the tuning | He was told that one comes in 12 s, never from where |
| 4 | A fault of v2.84: the masons' walls stood at the far end of each road, 110 m or more away. They stand 15 and 23 m before the place now, as they were meant to | `KitCycle._along` | A road's points begin at the near end |
| 5 | A Fused that is down leaves its lights to him: they jump up, each in the color of the kit that put it out, hang there for half a second and go to him wherever he is, each with a higher note. It only shows | `KitFusedLights`, `home_*` in `kit_fused_tuning.tres` | It was over with a puff, and he picks what he learned from it only after the run |
| 6 | While one of the five waits for him, the start screen says so in gold on the Roshar row, with the place, the days left and how many people there are. On the Roshar screen the first row goes straight on | `KitMenu.ask_start`, `ask_past`, `KitCycleScreens.where`, `waits` | It took four screens to get back into it, and nothing said that there was one |
| 7 | By day the land goes on to the horizon beyond the map | `land` in `kit_sky.gdshader` | From higher up the hills hung in the sky |
| 8 | "1 day until they come" | `KitText.ONE` | It said "1 days" |
| 9 | After a Desolation there is a row of 45 people under the title: those who are gone go dark one after the other in 1.4 s, and the number in the title goes down with them. After a hold the row gets longer while the years go by. Once each time he comes to that screen | `PeopleLeft`, `KitCycleScreens._people` | How the thirty minutes go is all in that number, and it was one line of text |

### v2.84 — 2026-12-31 (P2-173: five Desolations in a row, Fused with lights, six ways learned from them)

Jamison after build 36 on the Mac: "Finished with Taln. Not bad. We need to work further into Roshar and the Desolation Cycle, I think that'll get us a lot of good progression and ability depth. Then we can work further on QoL, juice, and facelifting." In the logs of those nine runs 91 % of all presses were the left button, his Health was full in every snapshot and the Well was under full at two stations. Ruled on a card the same day: between two Desolations there is a short hold on Braize, and the longer it lasts the more people there are afterwards. Everything else here is a first version of mine, not ruled.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Five Desolations in a row: the town, the lake, the pass, the night before and the ferry (v1.72 to v1.88), with four holds on Braize between them. A row on the Roshar screen, about 30 minutes of play. It is kept after every part, so he can stop between two | `KitCycle` (`run.cycle`, null everywhere else), `KitCycle.State` in `MetaState.cycle`, `kit_cycle_tuning.tres`, `KitCycleScreens`, `CyclePath` | The five runs had nothing to do with each other |
| 2 | Before each one he has three, three, two, two and one days, a day more from 1,200 people on, and teaches one thing a day: bronze (they hit harder and take more), a drill (some with spears go with him), masons (walls on the roads), slings before what he guards, surgeons, cellars (whoever gets in costs less), signal fires (a Fused is seen coming and has a light less), letters (they forget less). Each can be taught twice | `KitCycle.LESSONS`, `KitText.LESSONS` | What he decides before a run is seen in it |
| 3 | 1,000 people at first. How much of the place stands at the end says how many of them live, a quarter to 92 %. More people are more guards. They forget one lesson, and three more for all of them gone, and he picks which | `lives`, `forgets` | Somebody other than him has something to lose |
| 4 | On Braize there is no Fortress and no Thunderclast. The Well's nine lights go out by themselves, one in 12 s at first and twice as fast after 200 s, and sooner for whoever gets in. A Fused down brings one and a half back. Once all are dark so many years have gone by: 310, 140, 62 and 9 for 100 s, and six tenths more people for each 100 s | `KitHold`, `hold_*` | Ruled: a short hold. A bot is there for 97 to 140 s |
| 5 | Three Fused, ours and not canon's: the Skater goes round him and comes down a lane it has marked, the Diver goes under the ground and comes up in a ring, the Lifter hangs in the air and throws up whoever is in its ring. Each has two to four lights and heals while one is lit. A light goes out only for a way to hit it that hasn't put one out yet, by his own hand. With none lit it is open for 8 s and takes 2.4 times as much | `KitFused` (`run.fused`), `kit_fused_tuning.tres`, `KitLights`, `SwarmServer.set_art` | Nothing asked for more than the left button |
| 6 | A Fused down in a Desolation: he picks one of three ways to do something, two of which it did itself, and has it until the end. Slide: {space} held as he comes down fast, along the ground through whoever is there. Hang: {right} held in the air, he stops and picks where he goes. Up with stone: spikes round where he comes up. Burst: {e} again while a wall slides. Change places: {space} looking at a soldier. Husk: one stays where he goes under. To a Fused each is one more way to hit it | `Kit.ways`, `KitKnack.LEARNED`, "Learned from Fused" in `kit_knack_tuning.tres` | More to do with the buttons he has, no new button |
| 7 | Two kits for the first, a third for the second, all four from the third on | `kits` in `kit_cycle_tuning.tres` | Four at once is a lot for the first |
| 8 | Crowds 0.8, 1.1, 1.5, 1.9 and 2.1 times those of the single runs, each with 0.7 to 1.55 of its Health, Fortresses and Thunderclasts with 0.7, 0.95, 1.25, 1.5 and 1.8 of theirs. Up to 12,000 people | `crowds`, `toughers`, `stones`, `people_most` | With crowds of up to 1.7 a bot with good hands kept 91 to 100 % of the place everywhere, and 4,000 people, the most there were at first, were there by the fourth. With these numbers and "easier" it keeps 90 to 100 % and needs 30 to 31 minutes for all of it |
| 9 | The Roshar screen has tiles, with what a place is about under them | `KitMenu.ask_past` | Six rows were higher than the window |
| 10 | Nothing in it is said by Taln or Toa'uma but what they say on those maps already | — | No new line until he has judged the ten samples |
| 11 | A Lifter that hangs above the picture has its lights at the upper edge, with a tip up to it | `KitEliteMarks.above` | It throws him up from where he doesn't see it |
| 12 | "How hard" (v2.83) stands on the screen before the first one too. It is the same setting | `KitCycleScreens.ask`, `PlaySettings.hard` | He Held all nine stations without going down once on "easier", and that is what it stands on |
| 13 | By day the clouds go round without a line down the sky. The pieces of a wall are as bright as the wall was, and those of one that bursts fly 3.6 times as fast. A stone between the eye and him at the map's edge is cut off in pieces, no longer every other pixel, each with a black line | `kit_sky.gdshader`, `kit_stone.gdshader`, `by_day`, `burst_hard` and `burst_on` in `kit_chunks_tuning.tres` | Seen on the films of the six ways |

### v2.83 — 2026-12-30 (P2-172: The Shelf for somebody new, how hard it is, only calls in a run)

Jamison played it on the Mac (build of 6:15 PM MT) and didn't get past The Shelf's Fortress: "Dang that's hard. Minions aren't very balanced between my side and the enemies... not sure what I was doing wron", and about the talk: "The dialogue is still AI-heavy, if not moreso. And it's more distracting than helpful." The kit bot had Held that station every time, so it says nothing about somebody new. All numbers here are mine, measured with a bot that clicks and walks (`KitNovice`), not played by a person.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | The first time at The Shelf: 0.85 times as many of them, only walkers and runners, nobody with a trade and no elite, twice as many of the Well's guards a wave, blows at him count six tenths, the Fortress has seven tenths of its Health and rests 1.8 times as long between two stones. Back there, on the whole way and in free play none of it | `KitStation` "The first time" (`fewer`, `taken`, `guards`, …), `KitStory.is_first_time` | Eight, 13 and 19 of them came against two guards. The Fortress's stones took most of his Health |
| 2 | The first time at The Long Watch, The Gates and The Quiet Field: blows count 0.7, 0.7 and 0.8, 0.7, 0.7 and 0.8 times as many of them, twice as many guards, and their Fortresses rest 1.4, 1.4 and 1.2 times as long | The stations' `.tres` | With nobody playing the Well was dark after 165 s at The Shelf and after 139, 115 and 136 s at these three. Now, with easier set too, after 320 to 329, 244, 210 and 234 s |
| 3 | At The Shelf the ground breaks under him only once the Fortress is down | `rule_waits` | One new thing at a time |
| 4 | The goal says how a Fortress is broken, at the station where he gets each kit: "Hold right button, put the ring on the Fortress, let go.", close to it "Now throw yourself away from it."; shoot the eye that opens; a wall before it, then push it in; shoot it and the army goes for it. Gone for good once he has broken one with that kit | `KitStory.how_text`, `how_near`, `how_fast`, `wall_near` in `kit_story_tuning.tres`, `KitText.HOW` | "not sure what I was doing" |
| 5 | A row in the settings, How hard: easier, as it was, harder. It begins with easier: blows count 0.7, eight tenths of them come, twice as many guards, stones have 0.85 of their Health. Harder: 1.3, 1.25, the same guards, 1.2 | `PlaySettings.hard`, `hard_*` in `kit_run_tuning.tres` | It is for every run, also beside what a station does |
| 6 | "After a good run: more of them" (v2.70) is off until he turns it on | `PlaySettings.answers`, kept as `more_after` | It made a hard game harder |
| 7 | They only call out in a run, one short line of Toa'uma's each, and only what he can do something about. No talks, remarks, bets or last words unless he sets "They talk: all of it" in the pause. No new line was written: the calls are lines that were there | `MetaState.talk_first`, pools `short.*` in the book | His words above |
| 8 | A fault: with rock behind him the camera could leave him under the picture's edge (112 of 8214 ticks of a run at the Descent). Drawn in by stone it goes along with him and comes down far enough to keep his head in | `KitCamera._behind_him`, `near_head` | Seen in pictures of a first run |

### v2.82 — 2026-12-30 (P2-171: nine more whole conversations)

The sixteen of v2.75 are what passes best, and from the third station on there were only seven of them. My lines, none of them reviewed.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Nine more, eighteen lines or so each: whether Toa'uma is cold (from one station Held), he hates it under the ice (two), how Taln holds a sword and where they stand (three), Taln needs a wash and Toa'uma wants to go there first (four), who decides (five), Toa'uma wants to be told if it gets too much, and what is behind there (six). Still one in a run | `KitTalkText.TOPICS`, `BOOK` | Blind test v197, cut anywhere: Sonnet gives them 15, 15 and 22 of 100, and finds 11 of 30 beside Hemingway, none of his |
| 2 | A picture of its own for each of them, and for four older ones that shared one | `art/pixel/icons/src/story.txt`, `KitText.TALKS` | On the page with what they've said one looks for a talk by its picture |
| 3 | That page's tiles are 44 high instead of 52 | `SaidMenu.TILE` | It has to fit into 720 |

### v2.81 — 2026-12-30 (P2-170: what he built comes down)

Since v2.78 whoever falls breaks apart, but a wall of four metres, a tower and a Cairn were there in one picture and gone in the next, with a few sparks where they had been. My idea, not ruled.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | A block of a wall that they break falls apart into six stones, the way they pushed it. A tower's post and head do too, and a Cairn he comes down on bursts into twelve. They bounce once, lie there for 1.2 s, then the ground takes them | `KitChunks`, `kit_chunks_tuning.tres` | One sees which block is gone and from where they come through |
| 2 | What is only taken down goes back into the ground whole, in 0.35 s: a wall that a kit on auto lowers, the Cairn before the new one, a gate that opens | `KitChunks.sink` | It came out of the ground too |
| 3 | A fault: a shield that had stepped before him and then went into the giant was asked for its place later, which gave an error each time they thought | `KitRun.lose_unit` tells `KitRanks.forget` | Found by pressing at random |

### v2.80 — 2026-12-30 (P2-169: how white they get is up to the player; whose line is whose)

With v2.78 a landing among thirty turns thirty of them white at once. My idea, not ruled.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | A row on the Picture page, "They flash white when hit": no, a little (0.4), yes. It counts for everybody who is struck, for Taln and for the pieces of whoever fell | `PlaySettings.flashes`, `kit_flash`, `card_flash` in `kit_card.gdshaderinc` | Some people can't look at flashes, and nothing said how to turn them down |
| 2 | Whoever is more than 2.4 m high breaks apart less white, as he already flashed less | `flash_big` for the pieces | A Fortress guard before the eye was a white wall |
| 3 | A fault since v1.89: one of theirs had their violet line for 1.5 seconds and a dark one after that. The shader takes an age over 1.5 for one of the people on Roshar, who have no side. The swarm says no more than 1 now | `SwarmServer::shown_age`, `get_enemy_shown_age` | v1.63 gave each side its own line so that he can tell them apart in a crowd |
| 4 | A fault since v2.74: his pale plate had their line round it, since an elite with that plate on came first and the two shared an ink. No ink goes over from one side to the next | `FigurePictures.next_side`, `KitFigures` | The same |

### v2.79 — 2026-12-30 (P2-168: a blow at him shows in his body)

A Brute's fist took a sixth of his Health and all one saw of it was a pale flash. When he went down he was on one knee from one picture to the next. My idea, not ruled.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **A blow of 8 or more shows in him**: his back gives and his arms come after, or he is thrown forward, by where it came from, and the side it came on goes back. A third of a second. A walker's bite (5) doesn't | `KitMoves.struck`, `struck_behind`, `struck_from` | He sees that it hit him, and from where |
| 2 | It never takes anything off him: his legs go on, a blow of his own goes first, he isn't slowed or held up | `KitTalnCard.what` | His buttons answer |
| 3 | **He goes down in steps**: back, onto both knees, over, onto one fist. At the Well he gets up from there in 0.6 s, or is off at once if he walks | `KitMoves.down`, `back` | |
| 4 | Fixed: when a shield that stood before him fell, the army's shields stopped going where they were needed until the next look, and it said so in the log each time (since v2.73) | `KitRanks.forget` | Seen in a played story |
| 5 | Eleven lines said more plainly: a sheet of what four played stories said got 27 on average (Sonnet, 0 people to 100 model; 14 to 57) and these were named | the book | Dialogue first |

### v2.78 — 2026-12-30 (P2-167: whoever falls breaks apart)

Looked at in twelve pictures in a row, whoever fell to a blow of his was there in one and gone in the next. A crowd of seven was simply not there any more. My idea, not ruled.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Whoever falls comes apart in six pieces** of the very picture that was shown of him, white for the first 0.07 s. They go the way the blow went, turn, come down, bounce once and lie there. 1.5 s, the last 0.5 of it going texel by texel | `KitPieces`, `kit_card_piece.gdshader`, `kit_pieces_tuning.tres` | It is what his blow was for |
| 2 | Their light goes out within 0.7 s, and the light of the line round them. After that they are dark stone | `light_lasts` | Pieces on the ground mustn't look like somebody who still stands |
| 3 | One of his soldiers comes apart too. A giant doesn't: he gets up again as soldiers | `SummonKit._on_unit_gone` | |
| 4 | Whoever wasn't there (The Parting) leaves nothing, and whoever is only taken away or out of sight doesn't either | `enemy_broke` | |
| 5 | All of it is said once, as somebody falls, and worked out on the graphics card from then on. 90 bodies at once, then the oldest goes | `KitPieces.apart` | A landing among forty |

### v2.77 — 2026-12-30 (P2-166: whoever strikes draws back first)

A walker that ran at him struck out of its run, and the ones round him all looked alike until one of them had already hit him. My idea, not ruled. No number of the fight is changed: who strikes, how often and how hard is as before.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Each of theirs draws back for the last 0.3 s before its blow**: arms over its head (walker, brute, Student), the stone behind it (slinger), down in front (runner), the blade back (Duelist) | `FigurePictures.DOING_READY`, `kDrawsBack`, `KitFigures._foe` | He sees which of five is next, in time to leave |
| 2 | **On its way to him it does so while it runs**, from 1.6 m before it can reach him, and as long as it could strike at once | `DOING_RUSH`, `kRushes` | The first blow is the one he never saw |
| 3 | Its blow begins where it had drawn back to, and is there after one picture instead of three | `FigurePoses.through` | |
| 4 | Whoever stands right at him or at a wall stands there. Before, its legs went on walking on the spot | `strikes_soon` | |
| 5 | His army does the same | `KitUnit._strikes_soon`, `KitFigures.pose_of` `ready`, `rush` | |
| 6 | Whoever only waits round him (v2.72) doesn't, and it costs nothing more: about 9600 pictures in 20 s among 96 of them with the view turning all the time, before and after | measured | |

### v2.76 — 2026-12-30 (P2-165: his blows move)

Looked at in eight pictures in a row, each blow of his was the same: one stiff arm for a third of a second, his legs still while he ran on, and Plaguebringer's shot had no movement at all. "Basic loops and QoL/UI to be tight tight tight" (Jamison, 2026-12-29). My idea, not ruled.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Each kit's left button is a move of its own**, three or four poses in 0.38 s: Meteor cuts from one side to the other, Plaguebringer lets go of a string, the Earthshaper lifts with both hands, the Summoner points. What is raised or called has him down for it and up with it | `KitMoves`, `KitTalnCard.GESTURES`, `gesture_seconds`, `move_blend` | One look at him says which kit he has |
| 2 | None of them draws back first: the blow is there the moment he presses, and he is in what comes after | `KitMoves` | A press isn't slowed down for a picture |
| 3 | **He turns with it**, up to 49 degrees, and Meteor's next blow comes from the other side with the other hand. The arc before him goes round in 0.08 s from the same side, broad in the middle | `KitTalnCard.face`, `turn_speed`, `KitFx.swing`, `from_right` | It was all there at once and always the same |
| 4 | Whoever strikes as he runs goes on running: his legs are the run's, the rest is the move's | `KitTalnCard._step` | He slid |
| 5 | Drawing back for a throw goes lower the longer it takes (1.1 s to the lowest). A landing is a fist on the ground, a look up and getting up, 0.38 s; where he runs on it is over after 0.23 s | `KitMoves` `wind`, `land`, `wind_full`, `land_seconds`, `RUNS_ON` | One pose each before |
| 6 | It costs 0.4 ms for each picture drawn for the first time, one a frame at most, about seventy in the first two seconds of blows | measured in a debug build | |
| 7 | The gray horse can be given up after three pieces instead of four, and on the screen between two runs they go on with the memory that needs least until he can | `KitTalkText.TOPICS`, `KitTalk._nearest` | With whole conversations in between (v2.75) the first memory came after the fifth station. It was the third before |

### v2.75 — 2026-12-30 (P2-164: talks that run on until something cuts them)

"Especially on dialogue. I want you to run tests until the smaller models can't tell if it's AI or not" (Jamison, 2026-12-29). A harder test was made: ten of our pieces and ten by people on a sheet, numbered, and the judge says which ones a model wrote. Beside Hemingway and Remarque, Sonnet took 27 of 30 of ours and none of theirs. Written flatter, 20 of 30. Written as whole conversations and cut anywhere, 4 to 10 of 30. The same conversations cut into closed little pieces: 23 of 30. So the closed piece is what gives it away. My idea, not ruled.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **A talk may run on** (`runs`): one conversation of 13 to 22 lines about something one of them wants, in one piece. It goes on for as long as it is quiet. Whoever comes cuts it at whatever line it is, up to five times (a piece: twice) | `KitTalkText.TOPICS`, `KitTalk`, `runs_cuts` | The fight cuts it, not whoever wrote it |
| 2 | **Picked up where it was cut**: within 45 s at the next line. Later than that somebody says that he goes on, and they are at it two lines before, not at the beginning | `KitTalk._back_to`, `runs_back` | Twenty lines aren't said twice |
| 3 | Never on the screen between two runs: there a piece of another talk is shown, and the one that was cut keeps its place | `KitTalk.tell_a_piece` | Too long for it |
| 4 | **Sixteen of them**: who was behind him, saying thank you, one who fell over by himself, left or right, too quiet, his back, Toa'uma scared, Toa'uma hitting the wall, something to eat, sleep, climbing him, stopping for an hour, getting out of the pot, where the nine are, his dream, what they would do after | `KitTalkText`, four new icons, names in `KitText.TALKS` | |
| 5 | One of them comes before the other talks, once they have told three pieces of the others for each they have told already, and never two in a run. After it what belongs to the station, then what he can give up, which is also what they tell on the screen between two runs, always | `KitTalk.topic`, `open_talks`, `wholes`, `whole_after` | With 170 to 300 s a run there is time for two or three talks. Before this the bot heard none of them in 17 runs. One in every run left his memories so far behind that after seven runs he could give up one at most |
| 6 | 45 older pieces written flatter: no turn at the end | `KitTalkText` | The ones the judge was surest of |
| 7 | The page of what they have said has eight tiles in a row instead of six | `SaidMenu` | 53 talks |
| 8 | Haiku can't tell: beside a fantasy game of 1997 it takes 1 of 20 of the older pieces for a model's, and 4 of 20 by people. Sonnet can: 39 of 40 of the older ones, 21 to 28 of 30 written the new way, none by people | blind tests v177 to v192 | Nothing here says that nobody can tell |
| 9 | After what they say as a run begins they wait 2 s instead of 11 | `gap_after_begin` | A talk began just as the first of them came, and was cut after a line or two |
| 10 | Heard as a player hears them, 14 pieces in a row out of 39 bot runs, Sonnet gives twelve sheets 9 to 40, 20 on average (0: by people, 100: by a model); people's games got 6 to 22. Six lines that stood out are written again | `KitTalkText` | It was 24 before these, over twelve sheets, so not very different |
| 11 | Cut for longer than `goes_on`, they go back to a line of four words or more | `KitTalk._back_to`, `runs_words` | "Two." says nothing to anybody who has fought for a minute |

### v2.74 — 2026-12-30 (P2-163: one of them takes a plate of his)

Nothing an enemy did went from one run into the next. "Progression is the second priority" (Jamison, 2026-12-29) and "ambitious and out-of-the-box": so one of them can get away with something of his, and he can go and get it back. My idea, not ruled. The Art Direction keeps scars and wear off the next run for Taln himself; what goes on here is on the enemy.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **It takes one.** The first Duelist or Student whose blow takes 8 or more off him tears a plate off: it flies over in 0.55 s, he goes on in the next worn body (v2.48), and it wears the plate on its chest and one shoulder, in his colors. One theft a run | `KitThief`, `kit_thief_tuning.tres`; `KitDuelistPlate`, `KitStudentPlate` in `kit_trades` | The two elites that come for him |
| 2 | **It has a name**, after one of the men he told Toa'uma about (the recruits): Harran, Edrin, Mott for a Duelist, Dob, Harl, Mett for a Student, never the one before. Over its head, in its bar and in what he is told, with a plate beside it. Where nothing has a name it is "It" | `KitText.THIEVES`, `KitEliteMarks` | He has to know which one |
| 3 | **Brought down, it gives it back**: all his Health, a whole body again, and a blow takes a fifth less until he goes down. Also if it falls while the plate is still on its way | `KitThief._put_on`, icon `plate` beside his heart | Worth going after |
| 4 | **Still there at the end, it gets away.** On a run he Holds it is the only one that doesn't burst: it leaps off over the stones. The end screen says so | `KitThief.finish`, `END_THIEF` | |
| 5 | **It comes back on the next run**, with the fourth wave (a Student once he has two kits), the same name, his plate on, 35 % more Health for each run it got out of (three count), and leaps again after 0.7 of the time. Nobody else takes one while it is out there | `MetaState.thief` | |
| 6 | None of it in practice, on Roshar and on the quiet end of the whole way. Where he tries a station nothing is kept | `KitThief.is_on`, `keeps` | |
| 7 | 28 pieces in `thief.took`, `back`, `down`, `away` | `KitTalkText` | Blind test v175: 17, 15 and 45. With the question worded another way the same judge says 58 to 68 for ours and 6 to 22 for people's |
| 8 | Measured with the bot, 12 runs each on the same maps and seeds: without it 11 Held, he takes 74 a minute; with it 12 Held, 71 a minute, a plate taken in 8 of the 12 and back in all 8; begun with one still out there 12 Held, 94 a minute, down five times instead of once, and it got away in one of the 12 | `run_kit_bot.gd --hurt --thief=kit_duelist` | |

### v2.73 — 2026-12-30 (P2-162: his army looks after itself)

The other half of "smarten the bots further" (Jamison, 2026-12-26). His soldiers went for whoever was nearest, six at the same one, and stayed there until they fell. None of what is new goes against him: whom he has placed stays where he placed them, whoever he hit is still the one they all go for, and with another kit in his hand nobody steps into what he looks at (v1.65).

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **They share out.** One of theirs counts as 5 m farther off for each soldier who goes for it already. A big one is the shields' and no hound's | `KitRanks.worth`, `kit_ranks_tuning.tres` | Six hounds bit the same walker |
| 2 | **A shield steps before him.** A big one, or a pack that comes for him (v2.72), within 26 m: the nearest shield stands between them, 3.2 m from him, its shield up, and goes with him. One shield for each. Those that came up at the Well do the same before the Well, 7 m out, and go back | `KitRanks._share_out` | A shield stood in a row whatever came |
| 3 | **The badly hurt go to a lantern.** Under 35 % of its Health, with a lantern within 26 m: it kneels beside it until 85 % and strikes only whoever comes up to it there. A sling throws from there | `KitUnit.rests_at` | A lantern mended whoever happened to stand near |
| 4 | **They step out from under a stone**, 1.1 s before it comes down, and not from under one into another. A shield stays and takes it | `KitShots.clear_of` | |
| 5 | A sling throws where no other sling's stone is on its way, and sooner at a big one, at one who throws and near the Well | `KitRanks.worth_a_stone` | Three slings threw at one walker |
| 6 | They say something about it: ten pieces in `before_him`, `mended` | `KitTalkText` | Blind test v169: 18, 18 and 18, a sheet by people 28 |
| 7 | Measured with the bot, the Summoner first on Two roads, Plaguebringer first on Three roads and Ninefold Descent, 14 runs with it and 13 without: 20 of his soldiers fall a run instead of 29, the crowd takes 21 of his Health instead of 27, every run Held both ways | | They are to look after each other, not to win it for him |

### v2.72 — 2026-12-30 (P2-161: what the crowd does about him)

He can be hurt, and hardly anybody does it. In Jamison's first run of the four kits 92 of his Health went in 7:45, and he was never down in the first or the second. The bot says the same: with quick hands he has less than half for no more than 3 seconds a run, and the whole crowd takes 5 to 30 of it. Three times as many of them change nothing about that (the bot on The Shelf: Well 100, 38 taken by the crowd), since they are after the Well and whoever comes past him walks at him one behind the other. On 12-26 Jamison asked for the bots to be smartened further. That was done for his kits and not for them.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **They stand round him.** Of those within 9 m the nearest 5 go up to him. The others take a place 4.2 m off, on all sides, and look at him. One goes and the next one comes | `KitMinds`, `kit_minds_tuning.tres` | He is in the middle of something, and whatever he does next catches a lot of them |
| 2 | **One of them jumps.** Every 2.6 s one of those round him crouches for half a second, with a ring where he is about to be, and comes down there for 14. Whoever walks out of the ring is out of it. It is down for 0.9 s then, and a blow counts twice. Struck while it crouches, it doesn't jump. Behind the camera only one in four tries | | A blow he can see coming and do something about |
| 3 | **Some leave the road for him.** From the third wave on, every 22 s, up to 5 runners between 10 and 34 m off that can see him. They give up after 8 s, or when he goes under the map or up high | | Somebody who strikes from far off was never touched. Whoever is after him isn't at the Well |
| 4 | A stone a slinger throws at him comes down where he is going, two thirds of the way and at most 5 m on | `KitMinds.leads` | It hit only somebody who stood still |
| 5 | His stations come to it in turn: The Shelf has only the first of these, the second one jumps too, from the third on there is all of it. Free play, Roshar and the whole way have all of it. After good runs (v2.70) one jumps a tenth sooner for each step | `jumps_from`, `pack_from`, `leads_from`, `jump_quicker` | Somebody new learns one thing at a time |
| 6 | Who has a soldier, a wall or a tower nearer than him does as ever, and so do brutes, slingers and everybody with a trade. One of those who aren't there does all of it and hurts nobody | | |
| 7 | They say something about it: fourteen pieces in `round`, `jumped`, `turned` | `KitTalkText` | Blind test v168: 22, 17 and 62, a sheet by people 15. The piece behind the 62 is written again |
| 8 | Measured with the bot, The Gates (quick and slow hands) and Two roads (each of the four kits first), 18 runs with it and 18 without: the crowd takes 67 of his Health a run instead of 52, he goes down 3 times instead of 6, 18 runs Held instead of 17, the Well ends with 87 % instead of 84 % | | It is to feel different, not to be harder; they differ a lot from run to run |
| 9 | The test keys Ctrl+1, Ctrl+0 and F4 do nothing in the program a player is given | `KitRun._unhandled_input` | Ctrl+0 ended a run as Held |

### v2.71 — 2026-12-30 (P2-160: a Fortress of the rock its map is of)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The Fortress in three kinds of rock.** Spikes, as before. Tusks that bend in over it, with horns at its brow. Columns with six sides, cut off flat. Three of each, so two roads never have the same one | `art/blender/kit_fort`, `KitFort.KINDS` | He breaks one in every run, and it was the same one on twelve maps. The rock and the Well's stones differ since v2.10 and v2.54 |
| 2 | Which rock a map has is what its Well's stones are of. Tusks: Stones, Long view, Gaps, All round. Columns: Three roads, Open field, The stair. Spikes everywhere else, and on Roshar | `KitLand.well`, `KitFoeStone.be_of_rock` | |
| 3 | As wide and as high as before, its eye at the same place, nine stones that are its Health and fall as they did. The one whose nine go round it stays as it is | | How it plays doesn't change |

### v2.70 — 2026-12-30 (P2-159: they answer how he does)

The first thing Jamison said about a run of Taln was "v easy", and the bot still says so: with slow hands (`--beat=1.2`) it keeps 92 % or more of the Well at The Shelf, The Long Watch, The Gates and Ninefold Descent with half again as many of them as come there. A number that fits it would be too much for somebody new, so the number goes by how he does.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **After a run that went well 1.2 times as many of them come on the next one**, up to six times in a row (2.99 times as many). Well: Held, with 85 % or more left in the Well, and he went down once at most | `KitAnswer`, `kit_answer_tuning.tres`, `MetaState.goes_well` | Only how many. What each of them, a Fortress or the Thunderclast takes stays as it is: a run gets fuller by it, not longer |
| 2 | Held with less than 40 %: one step fewer the next time. The Well closed: two. In free play it goes under the first time too, by two steps at most; at a station it doesn't, since one whose Well closed sends a tenth fewer itself (v2.23) | the same | In free play nothing got easier for somebody whose Well closed |
| 2b | At The Quiet Field and at The Parting 0.4 of that (`answers` in a station) | `KitStation.answers` | There more is soon too many. The Quiet Field: with 2.2 times as many the bot's Well closed, with 1.3 as well. The Parting: with 2.07 times as many and slow hands it closed after 528 s, and half of those who come there aren't even there |
| 3 | In free play and at his stations. Not on the whole way, on Roshar, in a run that goes on, in practice or at a station he only tries | `KitAnswer.counts` | Each of these has its own way to get harder, or none on purpose |
| 4 | The end screen says it: "More of them come the next time", or "Fewer" | `KitMenu.end_facts` | It was only said after a Well that closed at a station |
| 5 | Settings, "After a good run": "more of them come" or "as many as before" | `PlaySettings.answers` | Whoever likes it as it was turns it off |
| 6 | At a station the two of them say something about it when the third wave comes (pool `grew`, seven pieces, blind round v167) | `KitTalk.GREW` | |

My idea, not ruled. The bot, all his stations in a row with this on:

| | Shelf | Watch | Gates | Quiet Field | Parting or Descent | Muster | Stair |
|---|---|---|---|---|---|---|---|
| Quick hands, seed 101: times as many | 1 | 1.2 | 1.44 | 1.24 | 2.07 | 2.07 | 2.07 |
| its Well at the end | 100 % | 100 % | 89 % | 100 % | 100 % | 92 % | 100 % |
| Slow hands, seed 102: times as many | 1 | 1.2 | 1.2 | 1.24 | 2.07, before 0.4 there | | |
| its Well at the end | 96 % | 92 % | 100 % | 85 % | closed | | |

With 1.3 for each step instead of 1.2 it closed at The Gates and at The Quiet Field, with quick hands and with slow ones: that was too fast. And with slow hands, 0.9 s late out of every mark besides, he went down at most once a run at The Shelf and The Gates. The bot always knows where to stand, so a player will have less left in the Well than these numbers say.

### v2.69 — 2026-12-30 (P2-155 to P2-158: small things between runs, an army of different ones, and why the Well closed)

Three guards stood at the Well in the first picture of every run, and all three were the same stone man.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **His army in more than one body.** Shields: the pile of slabs, one tall slab with a point, a millstone held on edge. Hounds: a third with ears and a tail that stands up, a third with slabs along its back. Slings: the spoon, or a fork over the other shoulder. The Well's guards: a slab before one arm, a stone on a pole, a flat stone for a hat. Wardens: some still carry the stone over a door. Same joints, Health and pace, and each still known by what its sort is known by | `art/blender/kit_army`, `army` in `kit_figure_tuning.tres` | "Further model/map work" (2026-12-29). The enemies have had it since v2.51 |
| 2 | Who gets up has the body that fewest of its sort on the map have, so three of a sort are never two alike. Not by a hash like the enemies': there are three to eight of his, and two alike beside each other are seen at once | `KitFigures.next_body`, `KitRun.add_unit` | |
| 3 | One that a lantern gets up again, or that he left on one knee on this map, is the same one | `SummonKit.wake`, `KitRemains` (`body` in what is kept) | |
| 4 | On Roshar whoever guards a town is a person with a spear, as before | `KitFigures._ally` | |
| 5 | **After a Well that closed at a station the end screen has a row to his stations.** | `KitMenu._on_ended` | Where two are open, he got to the other one only by way of the start screen |
| 6 | It is dark while the map loads that he picks on the start screen, too | `KitMenu._go_to` | The old one stood still under it |
| 7 | **Under "The Well closed" it says why**: "You were far from the Well for 38 of the 51 who got in", or that he was down for most of them (far: more than `watch_far`, 40 m). After it, what would help, by the kit he has: "Soldiers you send there stay there." If the Thunderclast struck the last blow it says how much of its Health was left. Nothing where nobody counts, on Roshar, or if most of them got in past him | `KitMenu.why_closed`, `KitRun.got_in_far`, `got_in_down`, `KitText.GUARDS` | The kit bot with slow hands Held every station but The Quiet Field, where the Well went from 76 to 0 % in seven seconds while it stood 110 m off. The screen only said how many got in |
| 8 | **Whoever stands at the Well stays there when he sends the others off** (his place within 18 m of it). Call brings them back, and he can send all of them to the Well at once. If nobody stands anywhere else, those go. My idea, not ruled: until now Send took everybody, so he couldn't leave some behind | `SummonKit.who_goes`, `at_well` in `kit_summon_tuning.tres` | Row 7's advice was not true without it: the next Send took them away again |
| 9 | The Quiet Field says so before he begins: "… nobody warns you about the Well. Leave soldiers there." Its crowd stays 0.6 | `KitText.STATIONS` | Slow hands (`--beat=1.2`) Held it 4 times of 11, more seldom than any other station. With three soldiers left at the Well (`--set=bot.leaves=3`) 6 times of 6 |

### v2.68 — 2026-12-30 (P2-154: from one run to the next)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **"Go again" after a run in free play begins it at once**, on the same map with the kit he began with, or with everything. The start screen has a row of its own there | `KitMenu.go_again`, `KitRun.began_with` | It led to the start screen, where he had to pick the same thing once more. At a station it always began at once |
| 2 | **"Start over" in the pause starts over**: the same run in free play, the same station with the same things he does without, the same place on the whole way, without the same things and with as much in the Well as there is by then. "Start screen" is a row of its own; both take two presses. The lane map stays as it was, and so does practice | `PauseMenu._leave`, `UiText.PAUSE_ROWS` | It said Start over and went to the start screen from everywhere |
| 3 | **Dark from the press until the next map stands, then up over 0.3 s** | `KitCurtain`, `KitRun.leave` | The old picture stood still while the next map loaded, and that map's first picture was a bright daylight sky: nobody had set its light yet |
| 4 | **The ground is measured before the start screen stops the game** (at most 30 ticks more) | `KitMenu.ask_start`, `KitRun.has_ground` | It takes a fifth of a second and comes at the third tick. From the second run on the game stood still by then, so it stopped him at his first step: 230 ms, now 13 |
| 5 | In practice the bar at the left fills until the next one comes and says so. While one is there it says how to stop | `KitPractice.again_share`, `KitText.PRACTICE_BAR` | Somebody who had never seen the game waited after the first one fell, and didn't see a way out |
| 6 | His kits in the corner keep their width (136 for the line under them) | `KitHud.LIGHT_WIDE` | They were up to 19 wider or narrower with every wave |

### v2.67 — 2026-12-30 (P2-153: nothing moves in jerks)

Measured with four pictures to a tick, on what everybody and everything visible did in each.
A screen with 60 pictures a second has one to a tick and shows only rows 3 and 4.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The Thunderclast that runs and the one from below are drawn once between two ticks, not twice.** They stood in a node that already is, and added the same way again: a step and a half forward, then half a one back, at every tick | `KitRam`, `KitGrasp`, `KitClast._here` | On a quick screen they shook as they came |
| 2 | **What shows where something of his would go or stand is worked out in every picture**, after the camera has moved: a throw's ring, a wall's places, his army's, a tower on its way | `KitAims`, `Kit.shows` | They came at the ticks. The view turns in every picture, so the rings hung behind it |
| 3 | **The name and picture over an elite, and the dark spot under everybody, are where they are drawn.** They went by the swarm's steps, 30 a second, and ten while he looks from above | `SwarmServer.get_enemy_seen`, `KitFoes.seen`, `KitEliteMarks`, `KitPlace` | A name jerked over somebody who ran evenly |
| 4 | The swarm goes on evenly between two ticks while the world is slow | `SwarmServer._seen_alpha` | It counted the time since the last tick as if the world went at its own pace |
| 5 | Fingers that close, a step, the turn under the ground: between two ticks too | `KitClast.between` | They came at the ticks |
| 6 | The red arcs round him, his face over him from far off, the light round him in the dark go with him as he is drawn | `KitLook.seen` | The same |

### v2.66 — 2026-12-30 (P2-152: practice on every map, and quicker)

Found by somebody who presses everything at random, who practises now too (`--practice`).

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **On a map with only round Fortresses, "Fortress" goes to one that has the other kind.** Nothing stood there, and the game went on with an error | `KitPractice.map_for` | Six of the maps have round ones |
| 2 | **A Fortress and a Thunderclast have 0.7 times what the run's tuning gives them**, on every map (560 and 1,820). They had 1.8 times, what a run with everything from the start has | `KitPracticeTuning.stones`, `KitRun.full_health` | He uses one kit at a time there. My bot needed two minutes with one kit where it brought one down at all, and nobody learns from one try in two minutes. His fastest is the same thing on every map now |
| 3 | **The line at the top says his name only where he has no bar** (the crowd, the ones with a trade). For the others "Practice", then "3 down" and his fastest | `KitPractice.has_bar`, `KitText.practice_aim` | "Duelist" stood on the screen four times |

### v2.65 — 2026-12-30 (P2-151: from a closed Well to practice and back)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **When the Well has closed, the end screen has a row "Practice: Duelist".** It is the Thunderclast that got in, or whoever brought him down most; one of the many is "A crowd". None if nobody did, none after a run he Held, on Roshar, on the whole way, or where nothing has its name | `KitPractice.due`, `KitMenu._on_ended`, `due_downs` | He has just been told who it was. Until now he had to know that there is practice, and find it |
| 2 | **The pause in practice has "Back to The Shelf"** if he came from a station: that station once more, as he played it | `KitPractice.back_to`, `KitMenu.back_to_station`, `PauseMenu._show_practice` | One minute with the one who beat him, then the next try |
| 3 | In practice "Start over" says where it goes, to the start screen, and needs one press | `PauseMenu._called` | There is no run he could end by mistake |

### v2.64 — 2026-12-30 (P2-150: practice, one fight at a time)

Faults, found by pictures of the new screens and by pressing every button of his and then picking somebody else.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Nothing of his stands there for the next one.** A cloud of spores was still there, and a giant came apart into its four soldiers as he was taken away with the rest | `PlagueKit._reset`, `KitRun.clears_away`, `SummonKit._on_unit_gone` | Whoever comes next was ill before he had done anything, and his time was no time of his |
| 2 | **At the top there is only the bar of the one he practises on**, none for a crowd or for those with a trade, and nobody tells him that he can hurt the Thunderclast now | `KitHud._leave_out` | The Well takes no harm there, and the others do nothing |
| 3 | A picture has a number only where a key picks it, so the tenth and the eleventh have none | `KitMenu._tile` | |
| 4 | **He comes back before the stone he practises on**, not at the Well | `KitPractice._on_came_back` | It can be ninety metres off, and he wants to try again |

### v2.63 — 2026-12-30 (P2-149: what he has is safe)

A fault, found by reading. His file was emptied and then written, so a game or a computer that died in that moment took everything he had Held with it. A file that couldn't be read was dropped without a word, and the next save wrote over it.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **What he has is written beside the old file and then takes its place.** One of the two is always whole. The one before it stays as `meta.json.before` | `SaveFile`, `MetaState.save` | Hours of a story are in it |
| 2 | **A damaged file is put aside** (`meta.json.broken`), and he has the one from just before it. The start screen says so until he begins a run | `SaveFile.read`, `KitText.DAMAGED` | He should know, and somebody can still look at it |
| 3 | His settings and the controller's are written the same way | `PlaySettings`, `PadSettings` | |
| 4 | **A save of another build** can name a memory, a station or a way this one doesn't have. Those go, and all the rest stays | `MetaState._forget_unknown` | The stations screen didn't come up with such a name in it |

### v2.62 — 2026-12-30 (P2-148: what he feels of his own blows)

My idea, after "tight tight tight". Not ruled. `on = false` in `kit_feel_tuning.tres` takes it away. I measured all 18 buttons in practice: the blow and its sound come in the same frame everywhere, but nine of them gave nothing back to the view or the controller, among them Meteor's fist, a thorn in an eye and a chain of forty bursts.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The view and the controller shake a little** with his fist (0.18, 0.02 more for each one more it strikes), the spikes, the bolt, a thorn as it goes (three times as much when it is drawn all the way) and in an eye, each burst of a chain, and a Cairn as it stands. A landing, a wall or a Fortress shake it two to four times as much, as before | `KitFeel` (`run.feel`), `kit_feel_tuning.tres` | He should know in his hands that he struck |
| 2 | Many in a row don't add up: these alone never shake the view above 0.42. A burst 45 m off isn't felt | `top`, `far` | Forty bursts had it at 0.9 |
| 3 | **Everything stands still for two frames** when his fist, the spikes or a thorn in an eye strike somebody (0.02 to 0.03 s). A landing has had 0.09 s at the most since v1.54 | `stops` | A blow with weight |
| 4 | **Four strokes round the mark** say that he struck somebody, longer and in the kit's color when one of them went down | `KitHud.KitCross` | With a crowd before him he couldn't see which |
| 5 | None of it for a kit on auto, his soldiers or a tower | `KitFeel`, `PlagueKit._by_him` | It would shake for things he didn't do |

### v2.61 — 2026-12-30 (P2-147: practice)

My idea, after "we still want those basic loops and QoL/UI to be tight tight tight". Not ruled. `on = false` in `kit_practice_tuning.tres` takes it off the start screen. Until now somebody who wanted to try one thing on a Duelist had to play for some minutes until one came.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **A row "Practice" on the start screen** leads to eleven tiles with their pictures: a crowd, the five with a trade or an elite's name, both Fortresses, the three Thunderclasts. Under them: what to do about the one he is on, and his fastest | `KitMenu.ask_practice`, `KitText.PRACTICE`, `FOES` | Pictures, not a list |
| 2 | **It stands before him within a second**, 19 m off on a road and in his view, or he stands 24 m before it. He begins 34 m from the Well, so nobody is in it before he has struck once. The crowd is fifty without slingers, who would keep their distance and never let it end. He has all four kits with everything. The kits he has put away do nothing by themselves until he says so | `KitPractice` (`run.practice`), `kit_practice_tuning.tres` | It is about him. An elite there has as much Health as the first one of a run, since he is alone with one kit: in 1,026 runs of the bot half of the Duelists were down within 29 to 35 s, whatever kit he had in his hand |
| 3 | Once it is down he reads how long it took ("6.4 s, your fastest"), and after 2.2 s there is another. After a Fortress or a Thunderclast (5 s) he begins again where he stood, with the same kit in his hand. The line at the top counts them: "Duelist: 3 down.  Your fastest: 6.4 s" | `KitPractice.tick`, `KitText.practice_aim` | Again at once, and a number to beat |
| 4 | No wave comes, the other Fortresses don't throw, and nothing takes anything off the Well: whoever gets in is gone and has no time. A Thunderclast gets up by itself after 25 s, walks to the Well and strikes it for nothing | `KitRun._send_waves`, `_hurt_well` | He can try things as long as he likes |
| 5 | "Someone else" in the pause leads back to the tiles, and whom he picks there stands before him without a new map. The round Fortress isn't on every map: then the first map that has one is loaded for it | `PauseMenu`, `KitPractice.map_for` | |
| 6 | **It is no run.** No log, nothing for his next kit, no light, nothing left on the map, no hint used up: whatever he is told for the first time he is still told in his first run | `MetaState.hints_rest`, `KitRun.begin(…, for_practice)` | |
| 7 | How many of each he has brought down, in runs too, is on its tile ("31 down"). Those he hasn't met in a run have a dark picture and no name, and can't be picked. While `try_on` is set (v1.90) testers can pick all of them | `MetaState.downed`, `practice_best`, `KitPractice.is_met` | A little to collect |
| 8 | On the start screen the map and how long a run goes on are one line, and Practice, Settings and Quit the next | `KitMenu.ask_start` | The first two are about the run he picks above |

### v2.60 — 2026-12-30 (P2-146: up on a Thunderclast that walks)

My idea, after his "ambitious and out-of-the-box". Not ruled. `on = false` in `kit_ride_tuning.tres` takes all of it away. Until now a Thunderclast that walks was something to run beside and hit. Now it is somewhere to be.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **He gets up on it.** By coming down on it, or by coming up through it from under the map, which costs it 40 more. Every kit can. It carries him, he can go about on its back, and he doesn't run off its edge by accident: a leap or the way under the map takes him off | `KitRide` (`run.ride`), `kit_ride_tuning.tres` | The three layers are what this game has and others don't. Here all three are used on one enemy |
| 2 | Whatever hurts it hurts it half again as much while he is up there, his kits on auto and his army too | `KitFoeStone.ridden`, `takes` | Being up there is worth the way |
| 3 | **What it does goes where he looks.** The first one's stones come down there and strike its own people (40, and they fly). Such a mark, and the lane it runs down with him, has the colour of the kit in his hand: only violet ones are to get out of. The one that runs goes that way, 22 m at once and at most 75° off its road, with him on it | `KitRide.throws_to`, `runs_to`, `KitCharge` | Their strongest one works for him for five seconds |
| 4 | If the one that runs meets stone it is stuck as ever (v1.99), and he flies on over its front | `flings_on`, `flings_up` | |
| 5 | **After five seconds it throws him off**, for the last one it shakes. He goes about 12 m up, unhurt, and as Meteor he can come down on it from there with all of it | `holds`, `shakes`, `throws_up`, `MeteorKit.came_off` | A rhythm: up, hit, thrown, down on it again. A beginner's first good landing with no aiming |
| 6 | With nobody of theirs under the cursor what he throws from up there goes into its neck, since he can't look at what he stands on | `KitRide.at_neck` | |
| 7 | He is told once, on a card the first time one walks, right after the one about the Well and before all that wait: "Get up on it". Up there the line at the top says "You're on its back. Its stones go where you look." (or "It runs where you look."). The first two times it shakes: "It's throwing you off". How to get out of the way of the one that runs he is told only while he stands before it | `KitText.RIDE_CARD`, `RIDE_AIM`, `RIDE_SHAKES`, `KitHabit.told` | |
| 8 | How many its stone struck pops up where it came down, and the most in a run can be the film beside the end screen ("12 under a stone", each worth 1.3 like a wall's 1.2) | `KitMoment.THEIRS` | |
| 9 | Six remarks as he gets up there and six short talks after a run in which he was up there again and again (blind round v166: the remarks 10 and 30 of 100 for a model's by Haiku and Sonnet, the talks 45 and 30. Two talks out, two changed) | `bark.up_on_it`, `was.on_it`, `KitNoticed.ON_IT` | |
| 10 | A tower the Earthshaper raises by himself comes up nowhere near him, measured along the ground: he may stand high above it | `EarthKit.help` | It threw him off the Thunderclast |

Not on the one that comes up from below (v2.00): it is under the ground half of the time and has a way of its own to be broken open.

Bot, somebody's very first free run (Two roads, two kits), the same seeds as v2.59: hands of 0.45 s Held 6 of 6 where 4 of these 6 were before, up on it five to eight times for 15 to 28 seconds, and it never got to the Well. Slow hands (1.2 s) 2 of 4, 1 of 4 before. A first run with three kits 3 of 3. All nine of his stations and all five on Roshar, one seed each, Held. Two strangers (Sonnet, Haiku) looked at seven pictures of it: both knew how he got up there and what he can do there. "It throws where you look" was changed after one of them asked what it throws. `--set=bot.rides=false` is the bot that doesn't know it.

### v2.59 — 2026-12-30 (P2-145: a Thunderclast at the Well has to strike it three times)

My idea, not ruled: it changes how a run ends. `stone_blows = 0` in `kit_run_tuning.tres` takes it back.

Found with the bot in somebody's very first free run (two kits). In three of six runs the Thunderclast walked into the Well with 653, 123 and 60 of its Health left, and the run was over at once with the Well at 93 to 100 %. A Well that he had kept whole for six minutes was worth nothing in the last second.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **A Thunderclast that gets to the Well stays there and strikes it.** Each blow takes a third of a whole Well, three of its nine stones, the nearest first. The first comes after 2.4 seconds, the others 3.3 apart, so a whole Well gives him nine seconds more and one with a third of it left gives him two | `KitRun.breaker_at_well`, `_strike_well`, `stone_blows` and three more in `kit_run_tuning.tres` | What he kept of the Well is worth something at the end, and the last seconds are his to turn |
| 2 | He can hurt it there like anywhere. It throws nothing at him meanwhile. If it comes down between two blows the run is Held | `KitRun._run_slams` | |
| 3 | All three kinds do it with their own body: the first one's arm comes over, the one that runs puts its front into the Well and pulls it out again, the one from below closes round it. That one lies open for a while after it has come up (v2.00) and strikes only after that | `KitClast.winds_for_well`, `strikes_well`, `KitRam`, `KitGrasp` | He sees from afar what it is doing |
| 4 | Nobody has to guess. As it gets there: "It's at the Well". At the top, in red: "Bring it down now. 2 more blows and it's over." On the Well's bar the part beats that the next blow takes, from the moment it is near. Where nobody counts there is no number, and where nothing warns him (v1.66) nothing does | `KitText.STONE_THERE`, `AIM_WALKS_THERE`, `KitWatch` | |
| 5 | The card for the first time it walks: "At the Well it breaks a third of it with each blow. You can hurt it on the way there, and while it stands there." It said that the run is over as it gets there | `KitText.walks_card` | |
| 6 | Five new shouts of Toa'uma's and Taln's, three on Roshar (blind round v165, eight of them on a sheet: Haiku 20 of 100 for a model's, Sonnet 57; three that sounded like one or weren't clear are out, two were changed) | `bark.stone_there`, `past.stone_there` | |
| 7 | "The Thunderclast got into the Well" at the end, and what they say about it, only if one of its blows was the last | `KitRun.stone_got_in` | |

Not on The Pass (v1.77), where it takes some of Auntie's people and stands for a while, as before. A town on Roshar takes three like the Well.

Bot, somebody's very first free run (Two roads, two kits, hands of 0.45 s): Held 6 of 12, and 2 of the 6 same ones before it. One of the six was turned at the Well, with 110 of its Health left as it got there. The six that closed had it there with 300 to 700 left. With a tenth less Health on the stones 4 of 12, so that isn't what decides it, and it stays as it is.

### v2.58 — 2026-12-30 (P2-144: a run in free play that goes on until the Well closes)

My idea, after his "progression is the second priority" and "ambitious and out-of-the-box". Not ruled. Every other run ends with its Thunderclast. This one asks how many.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The start screen has a row "Ends: a Thunderclast falls". One press, and it says "Ends: the Well closes".** The line over the kits says what that means, and his longest on this map stands under it. It stays as he set it. Never at his stations nor on Roshar | `KitMenu._how_long`, `MetaState.goes_on`, `KitOnward` | A run of free play was over just as he had everything. The choice is one row, not a mode with a menu of its own |
| 2 | A Thunderclast that comes down ends nothing then. Whoever is left of theirs is gone, and nobody comes for 14 seconds. What is left of it goes into the ground, a heap of its stones stays on the map for the Earthshaper (v2.08) | `KitOnward.takes`, `KitRun._goes_on`, `KitRemains.leave_heap` | He sees it lie there, then he has a moment |
| 3 | **After five seconds the Fortresses come up out of the ground again, one after the other, and behind them the next Thunderclast**, on its knees. Until one stands nobody can hurt it. The swarm goes round it from then on. Where a ring turns (v2.56) it is theirs again and whole | `KitOnward._raise`, `KitFoeStone.come_up`, `KitTurns.give_back` | Their side of the map grows back in front of him: its light comes back into the cracks and its columns |
| 4 | **If Taln stands where one comes up, it throws him 11 m into the air**, unhurt. His soldiers go to the side, a wall or a tower there breaks | `throws_up` | The places are known, so as Meteor it is a start for a landing |
| 5 | The next Thunderclast is of another kind: the one that throws, the one that runs, the one from below, in turn, beginning with the map's own | `KitOnward.next_kind`, `KitRun.make_clast` | Three to learn, and one run shows all of them |
| 6 | Each time Fortresses and Thunderclast have 25 % more than the time before, and 25 % more of theirs come | `kit_onward_tuning.tres` | It has to end |
| 7 | **The waves begin lower again after each**: the first one is as big and as strong as about the tenth of any run, six later for each one more that fell, and they grow from there | `KitOnward.counts_as`, `KitRun._send_waves` | Waves get bigger and stronger by their number (v1.54). That number went on: in the second round 60 to 160 of them were there at once, against 50 in the first, and a bot took eight minutes for one Fortress |
| 8 | Some of the Well comes back over six seconds, in whole stones of its nine: three after the first Thunderclast, then two, one, none. They stand up again and have their light | `KitOnward.well_back`, `KitWell._come_back` | With the same amount each time a bot with all four kits went on for 40 minutes and seven Thunderclasts |
| 9 | Each time he gets another kit, up to four, where the map takes more than one, and every kit can go one step farther up than in another run | `KitProgress.goes_on` | Without steps nothing new came after ten minutes |
| 10 | One of the nine lights behind the map goes out for each, while he plays. None comes back at the end, unless none fell | `KitOnward._turn_a_light` | A run like this always ends with the Well dark |
| 11 | The bar at the top says "Thunderclast 2". As one falls: "That's one down. The Well gets 3 stones back" (or "nothing back now"), and from the second on that it is his most here. As they stand: "The Fortresses stand again, with another Thunderclast" | `KitHud`, `KitText.ONWARD_FELL` | |
| 12 | The end screen has the Thunderclasts as the first of its three big numbers. His longest on each map (how many, then how long) is under the maps and among what he did best. It is written down as each one falls, so quitting in the middle takes nothing from him. With one down it counts as a run he has Held for the kits of the next | `KitMenu.end_facts`, `MetaState.longest` | |
| 13 | A sound for what comes up: stone that drags for two seconds and stands | `comes_up` in `art/sound/kits` | |

Bot on Two roads, as somebody who has Held two runs (four kits by the end), one or two runs a line, so only a rough idea:

- Waves whose number goes on, 25 % harder each time: none or one down, closed after 8 to 13 minutes, the second round eight minutes for one Fortress.
- Waves that begin lower again (#7), 20 % harder each time, four stones back at first: one, two, and more than four down, after 19, 25 and more than 30 minutes. With all four kits from the start seven down after 34 minutes and still at it. Too long.
- So 25 % and three stones. `--onward`, `--limit=3600`; `--set=onward.<key>` changes one number.

### v2.57 — 2026-12-30 (P2-143: what two strangers didn't get on Turning walls)

Two judges who know nothing about the game looked at eight pictures of a run on the new map.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **He is told while he stands where a stone comes in**: "A stone comes in here. Get out of the gap", in the place where warnings stand, once each time a ring goes. It goes away as soon as he is out | `KitTurns._tell_him`, `KitText.RING_COMES` | Asked how they would know that a ring is about to go, both said they didn't. It shakes, but he looks at whoever comes through |
| 2 | The card says what a ring does: a stone comes into each gap, strikes any of them in there, and throws him. And a ring he takes: "The outer ring is yours. It goes when they stand in a gap" | `KitText.TURNS_CARD`, `RINGS` | "It gets whoever does", "it turns on them now": crushed, pushed, turned against? |
| 3 | **The camera goes through a Fortress and the Thunderclast at his back** as it does through Auntie (v2.43): they get a hole he is seen through. It stays 4.4 m behind him there, before it was 2.6 m at a Fortress and less than 2 m between the Thunderclast's legs | `KitCamera.opens_up` | "My own character's giant back covers the lower left and the kit list" |

### v2.56 — 2026-12-30 (P2-142: Turning walls, a map whose walls go round)

A free-play map, my idea after his "further model/map work" and "ambitious and out-of-the-box". Not ruled.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Two rings of stone stand round the Well, nine places and eighteen, and some have no stone: the ways in.** With the waves a ring goes on by one or two places, the inner one against the clock and the outer one with it, and the ways go along. Each second wave turns the outer ring as they get to it, the others the inner one | `KitTurns`, `KitRing` (`rings` in a layout), `KitRingStone`, `kit_turns_tuning.tres` | On every other map the ways they come are fixed. Here he has to look again with each wave, and a spot that was good is not for long |
| 2 | A ring says it before: it shakes for four seconds, light comes into its cracks, and teeth lie where a stone will come in. The first time a card says what it does | `KitTurns.warn` | Whatever hurts says so first (v1.66's gates) |
| 3 | **Whoever stands in a gap when it goes is caught by the end of a stone**, theirs and his alike: theirs take 90 and are pushed on, his soldiers are pushed out, walls and towers of his there break. He himself is thrown in toward the Well and loses no Health. On top of a stone he rides round with it | `KitTurns._catch`, `_carry_him` | A thing to use: hold them up in a gap and wait |
| 4 | **Each Fortress turns one ring** (both are the kind whose stones go round, v2.05). **Once it is down that ring is his**: its cracks shine white, and it goes on by one place whenever four of theirs are in its gaps, not while he stands in one, and not again for nine seconds. He is told which one he took | `KitRing.road`, `KitTurns._go_for_him`, `KitText.RINGS` | So which Fortress comes first is a choice, and what he gets for it can be seen. A ring that only stood still from then on was no more use, and both stood after two minutes |
| 5 | The Thunderclast (the one that runs, v1.99) goes straight for the Well and **through both rings**. What it breaks stays broken, and is one more way in. Running at him into a stone of a ring it breaks that and is stuck as at high ground | `KitMapLayout.breaker_points`, `KitTurns.go_through`, `KitCharge` | The rings are theirs, not a wall for him to sit behind |
| 6 | The roads lead in by whichever ways are nearest to their Fortress now, for the Well's guards, the small map and the plan | `KitTurns._lead_the_roads`, `way_in` | They walked into the stones |
| 7 | Its land: flat round stones in piles and on their edges, cracks in wide rings, and nine millstones on one another behind it, each with a piece out of it and a light in there | `lands/turns.tres`, `KitDress` (`MILLS`), `kit_lands` | Every map of Braize has its own (v2.10) |
| 8 | Nothing he leaves on that map is kept where a ring goes round | `KitRemains` | It would stand inside a stone |
| 9 | Three sounds of its own: a ring that shakes for four seconds and gets louder, one that goes, somebody caught. One that is his doesn't shake, it goes after 0.4 s | `ring_shakes`, `ring_goes`, `ring_caught` in `art/sound/kits` | He has to hear it behind his back |
| 10 | Fewer of theirs come than on Two roads (`crowd` 0.9), the Fortresses and the Thunderclast have less Health (0.8), and it walks slower (0.7) | `turns.tres` | They stand at two sides of the Well and it is close to everything. With all of theirs a bot Held none of five and the Well closed a minute after the Thunderclast got up. With 0.8 and 0.7 it was 8 of 8 with good hands (three to five minutes), with these numbers 4 of 4 with slow ones |

### v2.55 — 2026-12-30 (P2-141: what two strangers didn't get on the newest screens)

Two judges who know nothing about the game looked at eight pictures: a run with all four kits, the Well from both sides, the pause, two end screens, the stations and the wall of best moments.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The first time one of the Well's nine stones goes dark a card says what that means**: they got a ninth of it, and it is on the side they came in on. Once ever, and not where nobody counts for him | `KitWell.went_dark`, `KitText.WELL_STONE_CARD` | "They could just be decoration", 30 % sure at best |
| 2 | On the end screen he put out one of the nine lights up there. Before, one "went out" | `KitText.LIGHT_OUT`, `LIGHT_LAST`, `LIGHT_BACK` | "This sounds bad, but it is listed under winning". Since v2.54 a stone of the Well that goes dark is bad, so the two may not sound the same |
| 3 | "New station: The Gates, with Earthshaper", "New: The whole way, all nine in a row", "111 m/s at a landing" | `KitText.GAIN_*`, `END_FASTEST_YET` | "The Gates is open" isn't English, nobody knew which way, and 111 of what |
| 4 | Under each film of the wall it says what it shows in words, "nothing yet" where there is none. At the end of the whole way, where they are smaller, it is still the picture and the number | `KitMomentWall` | "11 of what?" |
| 5 | Under the stations' pictures: Parting and Muster without their article | `KitText.STATIONS_SHORT` | The two names touched |
| 6 | The pictures of the two mouse buttons are dark but for the one he presses | `things.txt` | At their smallest nobody could tell left from right |

### v2.54 — 2026-12-30 (P2-140: the Well has a body)

What the whole run is about was a flat pool with nine gray blocks round it. How much of it is left stood in a bar at the top and nowhere else.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Nine stones round the Well with its light in them.** Three kinds: slabs that lean outward (Two roads, Gates, Descent, The count), horns (Stones, Long view, Gaps, All round) and stumps of columns (Three roads, Field, Stair). None is in anybody's way, and one that stands before him is cut down to its foot | `art/blender/kit_well`, `KitWell`, `KitLand.well` | Art Direction: areas differ "from ground material, landform and Well pattern". Until now every map had the same Well |
| 2 | **One goes dark for each ninth that is gone**: it burns in their light for half a second, goes out, leans farther out and is dark from then on, with a sound of its own. First goes the one on the side they came in on | `kit_well_tuning.tres`, `KitRun.got_in_at` | He sees from anywhere on the map how the Well is, and which side he left open. Also at the station where nobody counts for him, since he can count these himself |
| 3 | Where all of it goes at once they go out one after the other, a quarter of a second apart. On the whole way as many are dark from the start as he brought along | `KitWell` | |
| 4 | Only the look: how much each of them takes off the Well is as it was | | |
| 5 | The best moment of a run (v2.53) is a Fortress only where he looks at it, from 32 m at most. The piece of the picture has both of them in it, and it goes on for 1.2 s, until it is down | `KitMoment`, `kit_moment_tuning.tres` | The first film of one was a dark heap far off, and nothing moved |

### v2.53 — 2026-12-30 (P2-139: the best moment of a run, once more)

The end screen was a list of numbers. Thirty of them under one landing was one line in it.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The best moment of a run is filmed while it happens and goes on beside the end screen**, over and over, a third slower than it was. Which one: the landing with the most of them under it (six at least), the wall that crushed the most (five; each worth a fifth more), the sick ones that went off together (eight; each worth a fifth less), or a Fortress coming down where nothing beat nine | `KitMoment`, `KitMomentView`, `kit_moment_tuning.tres` | "Ambitious and out-of-the-box is the goal … a well-balanced visual UI that's not all text" (2026-12-29). My idea, not ruled |
| 2 | Fifteen times a second a piece of the picture around him is laid on a sheet of twenty-four, on the graphics card. A better blow lets it go on for 0.6 s, then that sheet is kept and the other one is used. One pixel of the film is one of the picture, in a big window two by two | `KitMoment` | No picture comes back from the card while he plays |
| 3 | **"Your best moments" on the stations screen**: a wall with the best one of each of the nine, all of them going on at once, the ones he hasn't got in the dark. Another one for the five on Roshar. A better one takes its place, Held or not | `KitMomentWall`, `MetaState.moments`, `<file>_moments/<station>.webp` | What he did at a place was a name with a mark. Now it is a picture of him there |
| 4 | **At the end of the whole way the nine of that way** stand where the path stood | `KitMenu._march_ended` | All of it at one look |
| 5 | Nothing of a tester's try is kept, nothing of free play. Beginning the story again leaves the wall as it is. Where nobody counts there is no number | `KitMoment.kept_as` | |

### v2.52 — 2026-12-30 (P2-138: pressed once instead of held)

Under the map he can stay as long as he likes, and with the sight he looks for his mark for seconds. Both took a finger that stays down, on Shift and on L1.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **A row in the settings: "Under and sight: hold the button" or "press once".** With the second a press is enough, and one more ends it. The game comes with the first, as he ruled it on 2026-12-25 | `PlaySettings.stays`, `KitHands._stays` | "QoL/UI to be tight tight tight" (2026-12-29). A finger that stays down is what most often keeps somebody from a game |
| 2 | Space brings him up from under the map for good. A leap or a stone ends the sight as before | the same | Else he would go down again where he lands |
| 3 | A press while he can't go under yet is forgotten | the same | Up to four seconds later he no longer thinks of it |
| 4 | What he is told says "Press" and "Press it again" then | `KitText.PRESSED_ONCE` | |

### v2.51 — 2026-12-30 (P2-137: a crowd of different ones, and up out of the ground at the end)

Every walker was the same walker. A wave of thirty looked like one of them thirty times.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Three walkers, two runners, two brutes.** Each has kept another part of what it was: one tall horn and a spined back; a long face, a belt and nothing for a chest; a ridge and a tail; one horn and one great arm. Same joints, height, light, Health and pace, so a kind still reads as that kind | `art/blender/kit_foes`, `others` in `kit_figure_tuning.tres` | "Further model/map work" (2026-12-29). The outline is what differs, since a plate more on a chest is nothing at 40 pixels |
| 2 | Which body somebody has goes by its number, through a hash and by no dice. Whoever isn't there at The Parting comes in the same bodies in the same parts | `KitFigures.dress`, `body_of`, `KitRun.send` | The same seed goes the same, and he can't tell by the body who is there |
| 3 | Room for 512 layers of pictures, 256 before (128 MB) | `KitFigureTuning.layers` | Three bodies are three times the pictures. 136 of them round a camera that never stops turning for 30 s: 15,900 drawn; in the old room 29,500, since it threw away what it needed again |
| 4 | **At the end of the whole way the ground is whole.** Nothing breaks under him any more, and if he has just fallen through he comes up | `KitStory.mend_ground`, `KitMarch.begin_quiet` | A run of random presses lay under the map there until it happened to press for it |

### v2.50 — 2026-12-30 (P2-136: what each of his buttons does, in the pause)

With four kits he has up to 25 things he can do. The HUD shows those of the kit in his hand, and what one of them does stood on a card once, the first time.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **The pause shows his buttons**: a row for each kit he has, a picture for each thing it can do with its key under it, then what it has without a key (the kinds in his army, the way he picked), and the three he has with every kit. The one he points at says below what it does | `KitButtons` in `PauseMenu` | His words of 2026-12-29: "a well-balanced visual UI that's not all text", "QoL/UI to be tight tight tight" |
| 2 | None of it at The Unlettered Stair, where nothing has a name, and none at the end of the whole way | the same | It would tell him what he goes without there |
| 3 | With five things or more to go without, the pause shows them in two columns | `PauseMenu.HERE_TWO` | So that both fit on 720 lines |
| 4 | A page of its own has the screen to itself: the pause and the settings aren't seen behind it. Every panel lets less through | `PauseMenu._process`, `SettingsMenu._process`, `MenuLook.PANEL` | Halves of words stood round every page |
| 5 | "it has none" for a controller without a gyro | `UiText.PAD_NO_GYRO` | It was cut off |
| 6 | The kit bot says with `--pace` how long at a stretch nothing went on round him | `KitPace` | "They drug a bit" (2026-12-27). Over ten runs of the stations 4 to 23 % of the time, the longest wait 16 s, at the start as Summoner |

### v2.49 — 2026-12-30 (P2-135: their talk without the comeback at the end)

Judges of v2.47's stories named the same thing in most sheets: "neat last turns". 463 of 1,250 pieces ended on a line of at most five words after another line, and in part of them somebody only asked back what he had just been told.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **139 pieces stop before their last turn.** Where the first line says it all, it stands alone | the book, `bark.*`, `more.*`, the stations' own, `bet.*`, `was.*`, `left.*`, `land.*`, `light.*` and others | It is what they named. Four stories as a player hears them, judged blind: 24 of 100 on average over twelve sheets, none over 50, where it was 27 before. People's on the same day: 8, 8, 12, 22 and 22. So it did no harm, and the gain is small |
| 2 | **54 more where somebody only asked back** ("What copper?") say it in one line or answer | mostly `part.*` and `way.*` | Half of the pieces about how he is by now had that shape |
| 3 | What a call has to tell (where, which one, what helps) stays in its first line | | It is what he needs to hear |

Not measured by a person. Seven pairs, ours beside another game's by people, names off: Haiku took ours for the model's in 1 of 14 readings (each pair both ways round), Sonnet in 7 of 7 ("uniformly polished").

### v2.48 — 2026-12-30 (P2-134: what blows take off him)

Art Direction, "Taln character art": "Aura, scars and armor wear accumulate as he survives and all reset on death". On the four-kit run he looked the same in the first second and in the sixth minute.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **Plates come off him.** What he has taken since he last came back is counted. At 120 the lower two plates of his shoulder, the plate on his right thigh, a kneecap and a corner of his breastplate fly off, at 300 most of the rest. Then he has a shard of the breastplate where the gem sits, both shoulders bare, one greave, rags, and eleven more scars, which light with his speed like the old ones | `KitWear` (`run.wear`), `kit_wear_tuning.tres`; `art/blender/taln_worn` | The Art Direction asks for it, and it is seen from behind, where he is looked at |
| 2 | When he goes down and comes back he is whole again, and it is counted from there | the same | "All reset on death". Nothing of it is kept from one run to the next, so it says nothing about how far he is in his story |
| 3 | On the whole way it goes along from one place to the next, since that is one long run with one Well | `KitMarch.State.took` | Somebody who never goes down gets to his wall in rags |
| 4 | The pieces fly off to the side they were on, fall, bounce once and lie there for 25 s. They are in nobody's way. A sound of its own | `KitRubble`; `plate_off` in `art/sound/kits` | One sees that something went |
| 5 | It only shows: his Health, his speed and what a blow does are as before | | A blow has its price already |
| 6 | One of them may say something about it, 14 pieces in three pools, only while it is quiet and within 12 s | `wear.1`, `wear.2`, `wear.whole` in the book | Blind-tested: 14 of 100, mixed with older ones 10, people's 18 |
| 7 | Of what he remembers they go on with the talk that is nearest to being told far enough to give up. The station's own comes before it only until it is begun | `KitTalk.open_talks` | In one of two played stories the first memory came after the fifth station instead of the third: with one piece to go, two other talks were begun first |
| 8 | Not on Roshar: there he has another body (v1.74), and that one stays whole | `KitWear.is_on` | He is remembering it |

Measured with the bot (hands of 0.8 s) at the nine stations: he takes between 30 and 412 a run without going down. Eight of nine runs saw the first of it, three the last.

### v2.47 — 2026-12-30 (P2-133: how he is by now, and three more strangers)

Narrative Bible §2.3 has four movements: duty, realization, instrumentality, erosion. On the whole way they were there from the seventh place on. At the nine stations most of what a player hears (calls, remarks, stories) was the same at the first and at the last.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | **How he is by now**: 33 pieces in four pools that come in the order they are written, one from the second quiet moment of a run on, then one after every four. With 0, 2, 4 and 6 stations Held the next pool begins. He leaves a side clear for Chana and wants to tell Ishar in order. Then he stops doing both, and works out how he gets round by himself. Then he sleeps while he walks and speaks of his own foot as somebody's. Last he says things over to nobody, out of order: nine of copper and one of tin, spears first, how far from the river. Toa'uma knows them by heart before he does | `KitTalk.PARTS`, `part`, `part_from`, `part_first`, `part_every`; `part.*` in the book | §2.3: "The player recognizes them before he does." None of it is canon text. Blind round 155, three sheets of fourteen: 14, 16 and 18 of 100 for a model |
| 2 | The last of them begins again once all of it is said. On the whole way there is one piece of it, and on Roshar none | the same, `way.deep` | It is what he says over |
| 3 | **The pause says where he is and what he goes without there**, with the pictures the HUD has: a line for each, or on the whole way with more than three of them only the name of each | `PauseMenu._show_here` | The third stranger at the ninth place of the whole way: eight pictures of 16 pixels, "none of them explained" |
| 4 | Where nobody counts he is told now that the Thunderclast has got close to the Well, without a number: "It's nearly at the Well. Stop it", and Toa'uma calls. On the whole way at every place. At The Quiet Field nobody warns him, as before | `KitStory.tells_of_stone`, `KitWatch`, `KitText.AIM_WALKS_NEAR` | A quarter of an hour ended while Toa'uma told him how to get past the stones of a Fortress |
| 5 | With less than 35 of 100 left the Well's bar says how much, in red | `KitHud._show_well`, `KitText.WELL_LOW` | "A tiny stub without a number": the run was over and he had looked at the Thunderclast's metres |
| 6 | Nothing asks him to pick something while they are getting into the Well: a quiet spell begins once they aren't, or after 28 s as before | `KitProgress._look_for_spell` | A card with two ways to throw himself came up in the middle of it |
| 7 | "3 sick" for "3 of theirs ill", and sick everywhere. "You keep your speed, 2 in a row". "6 of them burst". "Can't be hurt with this one now". "You won't get through that stone he has in front". "From The Shelf" says that it is all nine once more | `KitText`, the book | Of whom? Two of what? Leave what? |

### v2.46 — 2026-12-30 (P2-132: talk that isn't all one shape)

What a player hears in a whole run was 34 of 100 for a model (blind round 140), with people's games at 16. The reason each time: "every exchange equally clipped, deadpan, neatly capped".

| # | Change | Where | Why |
|---|---|---|---|
| 1 | About 340 of the 1,200 pieces written again in place: calls that aren't urgent, remarks, what he finds again, memories, the whole way, bets, lights, lands, and 62 pieces of the stories. A long line second or in the middle, two of them talking past each other, one line alone, a plain dull answer. Urgent calls stay short | `KitTalkText.BOOK` | On their own (rounds 143 to 146, 150, 151): 19 of 24 sheets got 8 to 30 of 100, five 55 to 68. Those were full of "and, and then" up to an odd last detail, so 28 pieces were made plainer |
| 2 | One of them only asking back ("What hat?") in 146 pieces instead of 246 | the same | The strict judges named that rhythm most |
| 3 | "Begin the story again" says on its row what it clears | `KitText.STORY_AGAIN_ROW` | A stranger only found out on the next screen |
| 4 | "2 waves, then quiet" | `KitText` | "A break for whom?" |

Measured after it, two whole stories by the bot, calls included (round 147): 12, 18, 18, 18, 18, 22, 22 and 45 of 100, none of eight over 50. People's games: 8, 12, 12. **Side by side with a game by people it is still found**, 11 of 15 times (rounds 148, 149), 6 of 7 (152) and, with every name taken off, 7 of 7 (153). The reason there: ours is polished and even, the other has slips and loose jokes.

### v2.45 — 2026-12-30 (P2-131: the screens between two runs, and The Pass)

A stranger got the pictures of all fourteen screens between two runs, in the order somebody comes to them, and said for each what they would press and why.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Where he can give up a memory it stands beside its row how he told it, up to eight lines. The same where one comes back | `KitMenu._tell_beside`, `beginning_of` | The worst of the fourteen: "a permanent sacrifice with no description of what is lost" |
| 2 | "One kit hits harder for good, and you forget it. Toa'uma won't. Hold the Well at a station you go back to, and you remember it" | `KitText.GIVE_LINE`, `GIVE_LINE_BACK` | "Know what?" And nobody said that it can come back |
| 3 | The ten stones have a name, "What you remember", and those he hasn't told yet are light enough to see | `KitMenu._stones`, `MemoryStones` | "Completely opaque", on four screens |
| 4 | A key to the plans of the maps: Fortress, Thunderclast, the Well, lights that still burn | `KitPlanKey`, `KitText.PLAN_KEY` | "I can't tell them apart" |
| 5 | On the whole way a card's foot has two rows, and what is next wraps | `MenuLook.card`, `KitMenu.ask_without` | "Meteor hits a third harder" ran out of its card, and Plaguebringer by a good deal more |
| 6 | "Hold the Well, and a memory comes back to you." "You play this run with two kits. Break a Fortress, and you pick the second." How long the whole way takes and that he can stop after any place | `KitText` | "Hold it": what? "On the way": when? |
| 7 | **The Pass**: `tougher` 1.3 (was 1.6) | `stations/pass.tres` | The bot Held 1 of 4 with everything newer than v1.91, now 3 of 4 with 86, 91 and 100 of 100 people there |
| 8 | 53 more pieces of talk for the nine stations (`begin`, `fortress`, `held`, `closed`), each in another shape, and eleven older ones written again | `KitTalkText.BOOK` | What a player hears in a whole run (blind round 140, calls too): 34 of 100 for a model against 16 for people's games, because "every exchange is clipped and neatly capped". The first draft of the 53 all had one shape, a long line and a short capper (round 141: 22, 68, 18). The second: 22, 30, 12 on sheets of their own, 42, 62, 17 mixed with the game's older ones |

### v2.44 — 2026-12-30 (P2-130: The Long Watch, The Gates, two runs on Roshar, and 116 pieces of talk)

Four more strangers, one each, got the pictures of a whole run at The Long Watch, The Gates, Eleven Years and The Night Before. All nine stations and all five runs on Roshar but The Shelf have been looked at like this now.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Once a run is over nothing says any more what he should do | `KitRun.aim_text`, `KitHud` | "Bring it down. It has 71 m left to the town" stood over the Thunderclast as it lay there |
| 2 | "An eye opens on your left. Shoot it", for the nearest one only, and neither that nor its arrow with a wall between | `KitRun.has_a_shot_at`, `KitEyeMark`, `KitText.EYE_OPENS` | One stood before a wall and was told to shoot an eye, another saw none anywhere |
| 3 | At a town the end screen says "The town stands" or "They took the town" | `KitText.TOWN_HELD`, `TOWN_CLOSED`, `KitMenu` | "The Well stands", and there was none |
| 4 | The first bet's card comes at once, before whatever else waits | `KitHud` | Its bar ran while another card was up, and what a bet is came after that |
| 5 | The card about a kit that is his again goes once he takes that kit, and doesn't come where he has it already | `KitHud._is_taken` | "It fights by itself until you take it" (v2.42), and it was in his hand |
| 6 | "2 waves, then a break", and in it "A break. Nobody comes" | `KitText.WAVES_LEFT`, `LAST_WAVE`, `SPELL` | "Then quiet": two asked what that changes |
| 7 | "Student knows this kit. Scroll to change kits." "3 copies, the nearest 114 m from the town." "4 of theirs ill." "Where the left Fortress was you get a shield, a sling and a bull now." "You missed Toa'uma's bet. 1 stone in his pot." "The Well stands, so one of the nine lights behind it went out. 8 to go." What the storm does, who the copies are, that the five runs are their own | `KitText` | "Take another": take what? "4 of them": of whom? "In his pot": whose? The light is the seventh stranger's question about it |
| 8 | At The Gates Toa'uma says first that there are three gaps | `gates.begin` | "One of them is shut." Of what? |
| 9 | 116 new pieces of talk, each with one long, uneven line in it: what he has told and what comes back, the whole way, after a run, places and their lights, what he left, bets, the quiet | `KitTalkText.BOOK` | Blind rounds 137 to 139, a judge a sheet, fourteen pieces of one work each: with them 3 of 22 sheets are called a model's, mean 20 of 100, people's 7. The whole book is at 22, before at 28 |

### v2.43 — 2026-12-30 (P2-129: the way down, the ferry, the pass and the lake)

Four more strangers, one each, got the pictures of a whole run at Ninefold Descent, The Ferry, The Pass and The Lake.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | A warning or a line in the middle that would reach into what they tell each other comes in two rows. It stays between 420 pixels from either edge | `KitHud._fit_middle` | "It comes after you under the ground. Get out of the purple ring" lay right over Toa'uma's line |
| 2 | The camera goes through Auntie, and she gets a hole he is seen through, as a Fortress does | `KitCamera.opens_up`, `KitAuntie` | She walks up to his back, and then the camera stood inside her and all there was to see was brown |
| 3 | Whoever presses him through the ground: he stands beside it again | `KitTaln.LOWEST` | Under her he fell without end. No run has done it, a test did |
| 4 | An arrow to the hole of The Lake that draws him, and how far it is. The one to the Fortress waits so long | `KitKeepMark`, `KitPast.keep_from` | "Keep away from the holes", and from where he stands a hole is a turn in the water |
| 5 | His best of each run on Roshar: beside its name in the list, and at the end of a run | `KitMenu`, `KitStory.past_before`, `KitText.PAST_BEST` | It was written down since v1.72 and shown nowhere. Three of the four asked what they got for it |
| 6 | The picture beside what he should do is of that thing: the boat, Auntie, a Fortress, the Thunderclast | `KitRun.aim_icon`, `KitPast.aim_icon` | "Break the Fortress" stood beside the Thunderclast's head |
| 7 | "Bring it down. It has 112 m left to the Well." "Break the Fortress ahead of Auntie." "60 people waiting, 20 across." "A light behind the map went out, one for each run you hold here." And who Auntie is, what the fish are for, when the ferry is over | `KitText` | "Bring it down. 112 m to the Well" was read as: bring it to the Well. "20 over" as: too many. Six strangers now have asked what light and where |

### v2.42 — 2026-12-30 (P2-128: four stations nobody new had looked at)

Four strangers, one each, got the pictures of a whole run at The Quiet Field, The Muster, The Unlettered Stair and Where He Kept the Count.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | At The Quiet Field Toa'uma doesn't call either when the Well is nearly out, and after a run that closed there he doesn't say that he had | `KitTalk.tick`, `quiet_field.closed` | The station's card says nobody warns him about the Well, and then he did |
| 2 | What Toa'uma bets has "Bet:" before it | `KitText.bet_on`, `KitBetChip` | "Stay off the ground 4 s" was taken for an order. Three of the four asked what that was |
| 3 | A kit that is his again "fights by itself until you take it" | `KitText.KIT_BACK` | The card stood there while he had it in his hand |
| 4 | "Where a Fortress is gone, hold Shift and you go along that road under the ground twice as fast" | `KitText.HINT_CLEAR` | It said "on this road" when he was on the next one already |
| 5 | At The Unlettered Stair the elites have no names either: not over them, not beside their bars, not on their cards | `KitHud.names_things`, `KitEliteMarks`, `KitText.state_alone` | Nothing has its name there (v1.71), only they had since v2.38 |
| 6 | Whoever he calls at The Muster doesn't wait there for his next run | `KitRemains._his_soldiers` | They fall within seconds, and the end screen said "3 soldiers" under "They're finished" |
| 7 | "Student knows this kit. Take another". Plainer words for the lantern, for spores on a tower, for the ring he may stay in, for a Fortress whose stones are stuck. After a run he Held the row says "Go on to the stations" | `KitText` | "Student take another kit" had come back. Nobody knew whose light it was, or where "Go on" goes |

Twelve runs one after another in one program (the bot, 45 s each): memory, objects and nodes are the same after each.

### v2.41 — 2026-12-30 (P2-127: what a first run looks like every two seconds)

A first run on The Shelf in pictures, one every two seconds, by a bot with slow hands to whom everything is new. And what happens when he goes to another window.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | The run stops as soon as its window isn't in front any more, as if he had pressed Esc. Nothing stops on the start screen, under a menu, after the end or for a bot | `PauseMenu.looks_away` | Without that the run goes on while he answers a message |
| 2 | Numbers in the world step aside for the gauge round the mark, its speed and its "×2"; names over elites for the words there | `KitHud.KitCross.boxes`, `words`, `KitEliteMarks` | "41" stood right before "21 m/s": 4121 m/s |

Looked at and left as it is: a battle as color-blind eyes see it (three kinds). Theirs and his army stay further apart than Meteor and Earthshaper are for everybody else. His kits' four colors come close to each other, and each has its picture beside it.

### v2.40 — 2026-12-30 (P2-126: longer breath)

The judges of the talk were asked the way a player would ask: 14 pieces out of one game, who wrote them. For ours 3 of 15 said a model, for its stories none of 5, for games and novels by people none of 6. What stood against ours most was "uniformly clipped".

| # | Change | Where | Why |
|---|---|---|---|
| 1 | 64 small pieces, most of them with one long line that goes on and corrects itself: 18 for the beginning at any station, 23 for a Fortress, 12 for the end, 11 for the quiet. On a sheet of their own 2 of 9 judges said a model | `KitTalkText.BOOK`, `more.*`, `bark.quiet` | Nearly every line in the book was five words long |
| 2 | A line stays up to 9.5 s (8 before) | `line_most` in `kit_talk_tuning.tres` | The longest have 180 letters |
| 3 | Talk turned off in the pause while Toa'uma has a bet on: as if he hadn't bet. Turned on again, he bets as before | `KitBets._take_back` | An error in every frame from then on, and no bet for the rest of the run. The monkey found it |

### v2.39 — 2026-12-30 (P2-125: through his own walls)

The Gates and Eleven Years, one run each in pictures, shown to two strangers. In most pictures with Earthshaper a wall stood before whoever it was for.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Whoever of theirs stands behind a wall or a tower he raised shows through it: the line round them in their light, and a little of what is inside it. Stone that was there before hides them, and so does the dark on Ninefold Descent (`behind_line`, `behind_fill`) | `kit_card_behind.gdshader`, `KitFigures`, `kit_figure_tuning.tres` | He pushes a wall into them and couldn't see whom it would take along |
| 2 | What he is told he lacks goes from the screen as soon as he has it, or takes another kit | `KitHud._see_what_he_lacks` | "No wall close in front of you" stood over the wall he had just raised |
| 3 | A kit that is his again after a Fortress is said to come from an earlier station | `KitText.KIT_BACK` | "You have this kit again", and nobody knew since when |
| 4 | How far he is with a bet has a word: "best 2", or "6 so far" where it is time | `KitBetChip` | "Crush 4 with one wall  2" |
| 5 | A storm that is over: "The storm is past" | `KitText.STORM_OVER` | "It's over", with the bar still on "Rain" |
| 6 | The Student learns the kit that hits it, and he can't hurt it with that one for a while | `KitText.FOES` | "It shuts to that kit" said nothing to them |
| 7 | 29 more small pieces of two or three lines without a story in them: 17 for the quiet, 12 for his stations | `KitTalkText.BOOK` | Of the ones tried in the last round, no judge took these for a model's |

### v2.38 — 2026-12-30 (P2-124: what they are called, where they stand)

What was left of the two strangers' notes from v2.36, and one thing out of a run on "All round" in pictures.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | An elite has its name over it for the first 8 s he can see it. While the card about a Shieldbearer or a Lamplighter is up, the nearest one of them has its picture and name | `KitEliteMarks` | "Which one is the Porter?" The card named it, and five kinds of them stood there |
| 2 | The speed under his mark has its unit in his first three runs: "15 m/s" (`speed_told`) | `KitHud.KitCross` | A bare number, and nobody could say of what |
| 3 | A kit that goes by itself has a play sign, one that waits the pause sign it had | `icons.png`, `auto` | Two arrows in a circle looked like "press to change" |
| 4 | Beside the bar of an elite stands what to do, not what the line in the middle has just said: "take another kit", "is on its side. Hit it now" | `KitText.STATE_*` | "It has learned Meteor" and "knows this kit" at the same time |
| 5 | The first card about the Thunderclast on its way is called "Don't let it in" | `KitText.WALKS_CARD` | The warning in the middle says "It goes for the Well" already |
| 6 | When the Fortress whose stones go round it falls, its warning goes | `KitRun._on_stone_fell` | "The stones fly out. Get in close" stood over its rubble |

### v2.37 — 2026-12-30 (P2-123: the Well in the middle)

Every map so far was a road, or two or three, up to the Thunderclast with the Well at his back. "All round" is a map for one run with another shape. His words of 2026-12-29: "Ambitious and out-of-the-box is the goal". Proposed, not ruled.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | A map of 152 by 152 m with the Well in the middle, a Fortress on the left, on the right and at the back, and the Thunderclast up the map. Four walls stand round the Well like a pinwheel, 3 m high, with a way through at each corner | `data/map/kits/round.tres`, `scenes/kit_run_round.tscn` | He has to turn round. On every other map all of them come from in front |
| 2 | A wave comes from two of the three sides, from one until he has three kits. Once a Fortress is down nobody comes from its side any more: those come past the Thunderclast, as they do everywhere | `wave_from_far` | It gets quieter behind him, side by side, and the end is up the map again |
| 3 | Each side is another kit's ground: pillars on the left, gaps on the right, shelves with a long view at the back, open ground up the map. The Fortress at the back is the one whose stones go round it | the layout's stretches | He picks the side that suits his kit first |
| 4 | The Fortresses look at the Well (`faces_well`), and the Thunderclast have 0.7 of their Health (`fortress_times`, `clast_times`) | `KitMapLayout`, `tools/build_kit_run.gd` | The waves keep him away from both |
| 5 | The way under a road to its Fortress is found for any direction (`KitRoad.to_outpost`) | `KitRun.is_way_clear`, the small map | It took roads for going up the map |
| 6 | The place lies at the bottom of something: the lining of a well as wide as a town, 121 m from the middle, in nine pieces up to 75 m high with a light each. Its stones are drums, its ground goes round in rings, and its edge is laid like a wall (`Rock.LINING`) | `KitLand`, `KitDress`, `art/blender/kit_lands` | Every map of Braize has a look of its own (v2.10), and here he looks every way |
| 7 | The first look turns once round the whole place in 5.5 s, past all three Fortresses, and ends up the map. The last look goes to the light that goes out, wherever that is. On the plan in the menu the nine lights are round it | `KitLandView`, `KitLandmark.looks_at`, `KitPlan` | One picture of one side would show him a third of it |

With good hands the bot Held it in 6 of 7 runs, each kit first, in 266 to 381 s, with 13 to 91 % in the Well. The seventh had the Thunderclast in the Well, so it has a little less Health since (0.8, now 0.7). Before row 2, with a Fortress's side still open after it fell, it was 4 of 16, whatever we changed in how many there were and how strong. "Three roads" with the same hands: 3 of 3, 93 to 100 %. This one is the hardest of the maps with more than one road.

### v2.36 — 2026-12-30 (P2-122: what a button would do, and what two strangers didn't see)

Two whole runs in pictures, The Gates (28) and The Unlettered Stair (38), looked at by us and by two judges who had not seen the game.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | A button that is ready but has nothing to work on is faint: Push without a wall, Tower without a seam or the stone for it, Walk without a tower, Burst with nobody ill, an army of nobody, too few for a giant. Pressed anyway it says why, in the same words (`Kit.lacks`) | the HUD, every kit | "No wall close in front of you" stood there with a wall in the picture, and Burst with nobody ill said nothing at all |
| 2 | What a press would take stands out: the wall he would push is half as bright again (`meant_light` 1.5), so is the tower that would get up, and the ring round the seam grows (`meant_grow` 1.2) | `EarthKit._point_out` | The same |
| 3 | Push takes the wall under his mark from up to 11 m (`push_look`). Without looking at one it is still the nearest before him, up to 5.5 m | Core loop, Earthshaper | A wall comes up at up to 16 m |
| 4 | Under 35 % of his Health (`last_share`) the edges of the picture stay red, redder the less he has, and beat with his heart, which he hears (`heart`), up to 1.4 times as fast | the HUD, `KitSounds` | "Health is a sliver and the screen has no red tint. I could die without noticing" |
| 5 | No mark over the Fortress while the line at the top says that they are at the Well | `KitGoalMark` | "The order is about the Well, but the only marker in the world points at the Fortress" |
| 6 | Where his kits change by themselves, how long he still has this one runs along the foot of its row. The next one still shows 3 s before | The Unlettered Stair | "No timer is visible" |
| 7 | A rock right behind him: the camera goes 0.4 m higher and 0.45 m nearer to straight behind him, the more it is drawn in | `kit_camera_tuning.tres` | "My own character is enormous. It covers the kit list, the ability bar and a third of the view" |
| 8 | A blow whitens whoever is over 2.4 m high less, from 4 m on by three tenths | `flash_big` | Under spikes the Porter was a white wall over a quarter of the picture |
| 9 | One of his army right before the eye is gone from 1.4 of his heights on (was 1.1), so his bare outline shows only between 2.7 and 3.2 m | `line_gone` | "Looks like a missing model" |
| 10 | "The Fortress on the right is down" (was "The right Fortress"), "1 stone in his pot" the first time (was "One more"), a line of Toa'uma's about the second Fortress that could come once both were down | words | "Right" reads as "correct" as easily |
| 11 | The box they talk in shrinks when the next line needs fewer rows | the HUD | It was twice too high for one line |

### v2.35 — 2026-12-30 (P2-121: talk about right now)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Three short talks between fights that are about nothing but the moment: the strap slips, there is something in his hand, something in his boot. Thirteen pieces, two or three lines each, no story in them | `strap`, `palm`, `sole` in `KitTalkText`, their names and pictures | 240 more lines out of the book were judged blind, the ones about before were picked out most ("a neat little story with an odd detail"). Of 67 new ones about the moment these got past nearly everyone. They push nothing out: the talks that aren't memories take turns |

### v2.34 — 2026-12-30 (P2-120: a line round what stands in the dark)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Without daylight, stone has a thin gray line round it where no light is: brightest near him, less than half as bright from 90 m on. None round anybody. The line goes as the dark goes, while the camera is up at what stands behind the map and at the end of the whole way | `pixel_outline.gdshader`, `dark_edges` in the station | Strangers who saw pictures of it took it for a broken screen. He still doesn't see who is there, only where he can walk |
| 2 | "It goes for the Well" when the first Thunderclast is on its feet, as with the other two, was "It gets up". Where they go for something else, it says so | `BREAKER_ROSE`, `KitRun._rise` | Toa'uma says "It's getting up again." at the same moment |

### v2.33 — 2026-12-30 (P2-119: what a run gives him, first on the end screen)

Two judges who know nothing of the game saw pictures of a run back at a station he had Held and of the end of the whole way. The fight was clear to both. Why one goes back, and what one gets for it, was to neither.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Under the three big numbers: "What it gives you". A station that is open now and the kit that is there, the whole way, a memory that comes back or can be given up, one of a kit's two ways to pick. Only where he Held one of his stations, and only what is really there once he goes on | `KitMenu.end_gains`, `KitStory.opened`, `opened_way` | He was asked about a memory on the next screen, and nothing before had said so |
| 2 | "Your best yet" is one line with a picture for each. At his stations his fastest landing stands there only when it is his best. Shorter lines for the rest, the two ways out beside each other. Should all of it still be too high, the last lines go | `end_best`, `_fit`, `KitText` | It was up to 910 pixels high with everything on it |
| 3 | Back at a station the end screen says what he Held it without | `END_WITHOUT` | |
| 4 | Where he picks a station to go back to, each says in a word what it takes from him ("No sleep"), not "You haven't been back." nine times. The next screen says what he picks and that a memory comes back | `KitText.TAKES`, `ALSO_NOTE`, `ALSO_NOTE_BACK` | |
| 5 | On the whole way, with one thing left to give up: "You go on without this." What he gets for it: "hits a third harder" | `MARCH_ASK_ONE`, `MARCH_THING` | It asked a question with one answer |
| 6 | Specks in the wind are never wider than 4 pixels of 720 | `kit_speck.gdshader` | Close by they were gray blocks, "they look like glitches" |
| 7 | The Earthshaper's R is "Walk" ("The tower gets up and walks there"), was "Get up". "16 of them ill", was "16 ill". "You put out a light up there. 8 of 9 left". "Go back to a station", was "Go back to one" | `KitText` | |
| 8 | The ring that says where the Fortress is asks for the room he takes up in the picture also from under the map, where his head can be below his feet | `KitPointer._him` | It was a box of less than nothing, and the log filled with it |

### v2.32 — 2026-12-30 (P2-118: they talk about what stood out in the run)

After a run at one of his stations they said the next piece of that station's own, however the run had gone. Now they talk about the run first, if something in it was unlike his others.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Twenty-four things can stand out. What happened to him: he went down three times and some got in, one kind of enemy took more than 45 % of what he lost or threw him down twice, hardly anything hit him. What he did: a landing on many at once, one kit in his hand for three quarters of the run, into stones, under the map. The Well: hardly any light left in it, or nearly all of it. The Thunderclast within 14 m of it. A run much longer or shorter than his others, many elites, a Duelist and a Porter at once, a station that closed twice, every 1,000, 2,500, 5,000 and so on he has broken in all | `KitNoticed` (`run.noticed`), `kit_noticed_tuning.tres` | "Progression is the second priority": what he does is remembered |
| 2 | How many stones, how many times under, how big a landing, how many elites, how long and how much he took are measured against his own last runs (`usual`), from his fourth run on. Before that nobody knows what is unusual for him | `MetaState.usual`, `usual_runs`, `learn_usual` | A player who falls into stones all the time would hear about it after every run |
| 3 | They talk about whatever stood out farthest, never the same thing twice in a row, and each piece once ever. Where nothing did, or all of it is said, the station's own piece comes as before. A station Held for the first time keeps its own words unless something stood out a lot (`first_time`) | `KitTalk.last_words` | What the station says at its first end belongs to the story |
| 4 | Not on Roshar, not on the whole way, not where he kept the count | `KitNoticed.is_on` | They have words of their own, or nobody counts |
| 5 | His best is kept: the most under one landing, one wall and one burst of the sick. Beaten, it is a line on the end screen with that picture. Nothing the first time | `MetaState.most_ever`, `KitMenu.end_facts` | |
| 6 | What strikes him says who it is: a brute's blow and a slinger's stone have pictures of their own | `KitRun`, `kit_brute`, `kit_slinger` | They were "they" like everybody else |
| 7 | Fifty new pieces for it. Each was judged alone among people's talk at least twice (ten rounds, v101 to v110) | `KitTalkText.BOOK`, `was.<what>` | On the last two rounds ours were called a model's 11 times of 76, people's 10 of 304. Better than before, not even |

Three stories played by the bot with slow hands, 31 runs: something stood out in 25. In 24 he Held a station for the first time, and in 7 of those it stood out far enough to be talked about.

### v2.31 — 2026-12-30 (P2-117: what two strangers found at The Gates and on Three roads)

Pictures of two bot runs, every 20 s, shown to two judges who know nothing of the game.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | While they are at the Well, "Get them away from the Well." with the Well's picture stands where "Break the Fortress." stood, and pulses red. That is so from the moment one gets in while more are near (what is near costs 5 or more), or once what is near costs 25. It is over when nobody got in for 4 s, or fewer than half are left. The Thunderclast on its last metres still comes first. Nothing of it where nothing warns him, where kits have no names, or on Roshar runs with a line of their own | `KitWatch.presses`, `KitRun.says_well`, `watch_crowd`, `watch_since_in` | The Well went dark under "Break the Fortress." |
| 2 | No stories and no bets then either | `KitTalk.is_urgent` | |
| 3 | What they tell each other, and a bet, stand below an elite's bar while there is one | `KitHud._put_talk` | They lay over the left one of two |
| 4 | A menu over the run: what was just said over the middle goes while it is up | `KitHud._notification` | It stood behind the menu's title |
| 5 | A Fortress or a Thunderclast that comes between the camera and him gets a hole of 1.1 m along that line, in pieces of 20 cm. Only then: a hole that is always there tears up stones that hide nothing | `KitLook.make_room`, `hides_him`, `him_room` in the shaders | He was gone behind a foot of the Fortress. The camera comes in for the middle of a stone, not for what sticks out of it |
| 6 | Through the sight nothing of theirs is drawn within 6 m of the eye (2.5 m otherwise) | `eye_room_sight` | Aiming from under a Fortress was a picture of one stone |
| 7 | "An eye opens. Shoot it", was "An eye opens" | `KitText.EYE_OPENS` | |
| 8 | The end screen in free play without its four lines about kinds of ground. The log keeps them | `KitMenu`, `KitRun.by_ground` | Nobody asked what they were for, and they pushed the buttons down |

### v2.30 — 2026-12-30 (P2-116: Toa'uma bets that Taln can't)

At his stations, from the second one on. Nothing of it is needed to Hold a station.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Up to twice a run, when it is quiet, Toa'uma bets Taln a stone that he can't do something. Eight things: so many under one landing, landing at such a speed, off the ground for so long, so many of the sick bursting in one go, so many under one wall, a giant, the next elite down in so many seconds, so long among them without a blow. The first comes after 55 s, the next 90 s after the one before is over | `KitBets`, `kit_bets_tuning.tres` | Something to try in every run beside Holding the Well, out of what he can do already, and a reason for them to talk about right now |
| 2 | Taln does it: Toa'uma shouts as soon as eight of them are near (after two minutes at the latest). Whoever is within 14 m staggers for 2.5 s and is pushed off, every button is ready, and so are his leap and the way under the map | `KitBets._shout` | It helps at once, and one can see and hear it |
| 3 | The time is up (90 to 120 s): a stone goes into the pot. Each stone, up to 25, and Toa'uma is heard 0.4 m farther | `pot_stones`, `reach_each` | Nobody is punished. Whoever pays more often gets more when Toa'uma pays |
| 4 | Done, and he asks for a fifth more of that the next time; not done, for 15 % less. At least one more or fewer, within bounds | `KitBets.many_after`, `bet_next` | It goes to where somebody does every second one, a beginner as well as an old hand |
| 5 | Never on the first station, back on Roshar, in free play, where nobody counts, at the end of the whole way, or with their talk turned down. Where the kits have no names only the two that need none. An elite that doesn't come costs nobody anything | `KitBets.is_on`, `open_bets` | |
| 6 | What he bets stands at the left with how far he is and a bar for the time. What they say about it stands under it | `KitBetChip`, `KitHud._put_talk` | The words can be missed in a fight |
| 7 | 41 pieces about it, with the numbers of this run in them ("I've had thirteen", "Thirteen isn't twenty"), nine shouts, and four pieces about the stones once there are 3, 7, 12 and 20 | `KitTalkText`, `KitTalk.fills` | Judged one by one among people's: 17 of 40 found, those written again 7 of 18, then 1 of 9. Only what wasn't found is in |
| 8 | The end screen says what came of it, the stations screen how many stones are in the pot | `KitMenu.end_facts`, `ask_story` | |
| 9 | The Ferry: "They're away. Stay up as long as you can." once the last boat is gone | `KitText.FERRY_ALONE` | Two strangers didn't know what to do then |
| 10 | Roshar, when what he guards is gone: the end screen has what happened there and how long it took, no Health of it at 0 % and no count of who fell | `KitMenu.end_facts` | "Score-screen trivia right under them kills it" |
| 11 | "24 burst in one go", was "24 of the sick burst". An elite that has learned a kit is told of once over the middle, without what to do about it: its bar says that | `KitText.BURST`, `SHUT_TO` | A stranger at The Lake read the first as broken English, one at The Night Before saw the second three times at once |
| 12 | The Lake: nobody says "You can hurt the Thunderclast now" while it stands in water | `KitHud.set_up` | The line at the top says that hits count for less there |

Three stories the bot played with slow hands, 31 runs: no bet at the first station, then one or two a run, 25 all told. Taln did 9 of them, 11 cost him a stone, one elite never came and four were open when the run ended. Toa'uma waited 30 s with his shout then, and 5 of 9 shouts met nobody, so he waits longer now.

### v2.29 — 2026-12-30 (P2-115: what two more strangers found at The Muster and Where He Kept the Count)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | What they tell each other stands at the left, under the bars and no wider than 320 pixels of words. What he has to hear stays in the middle, with its gold edge | `KitHud._put_talk`, `STORY_AT`, `STORY_WIDE` | "Story chatter and warnings stack over the action" |
| 2 | A blow of 7 and more has the picture of whoever it came from beside its red arc | `KitTaln.take_blow(…, by)`, `struck_by`, `KitBlows._show` | Both lost Health and didn't know to what. The arc says only where from |
| 3 | Nothing of a Fortress or a Thunderclast is drawn nearer the eye than 2.5 m, nothing of the turning Fortress's stones nearer than 6 m while he looks through the sight | `eye_room` in `kit_stone.gdshader`, `kit_glow.gdshader`, `kit_sides_tuning.tres` and `kit_wheel_tuning.tres` | One picture was the inside of a stone and nothing else |
| 4 | A giant of his is only a line from 1.5 of his heights off, was 1.2 | `see_through_high` | He filled a third of the picture |
| 5 | No lines about the kinds of ground on the end screen of a station. Free play keeps them | `KitMenu.ground_lines` | Four lines both would skip, and "Quit" didn't fit under them |
| 6 | "That light up there is out. 8 of 9 left" | `KitText.LIGHT_OUT` | 8 of what? |

### v2.28 — 2026-12-30 (P2-114: seven loud talks)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Seven new talks, 28 pieces: what Toa'uma shouts at them, one end of a door, who came to look at Toa'uma, a barrel of eels, the cook and his thistles, a bet with Tam, not the chicken. None of them is a memory he can give up | `KitTalkText`, `KitText.TALKS` | Judged alone, quiet talks written for this were called a model's 19 times in 26, these 6 times in 16, talk by people 5 times in 16. And they are the first ones that are funny out loud |
| 2 | Seven icons for them | `story.txt` | Each talk has its picture in "What they've said" |
| 3 | "What they've said" has six pictures beside each other instead of five | `SaidMenu.BESIDE` | With 37 talks it was 760 pixels tall |
| 4 | Every station has one talk that isn't a memory: shouting at The Shelf, going up at The Long Watch, a door at The Gates, a bet at The Quiet Field, the woman at The Parting, eels at Ninefold Descent, thistles at The Muster, the nine and the wall as before. The others take turns, four pieces each | `KitTalkText.TOPICS`, `KitTalk.open_talks`, `turn` in `kit_talk_tuning.tres` | In three stories the bot played nobody ever got to a new one: "Is it the pot you're in" alone has ten pieces and stood before them |
| 5 | Why he is down here at all is the second piece about going up, was the fourth | `KitTalkText`, `day` | It is what somebody new wants to know |

### v2.27 — 2026-12-30 (P2-113: what three strangers didn't understand at The Long Watch, Ninefold Descent and The Unlettered Stair)

Three judges who don't know the game looked at 21 to 35 pictures of a bot's run each.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | A warning goes a quarter of a second after what it warns of is over | `KitRun.settle`, `KitHud._settle` | "Get out of the purple ring" stood over "The Thunderclast is stuck. Hit it now" |
| 2 | No number pops up over the goal, the bars at the top or an elite's bar | `KitHud._bars_at_top` | It stepped aside and stood beside a bar as if it were the bar's. Two of three took a 9 for something else |
| 3 | Where kits change by themselves, "Next" stands left of his buttons instead of over them. Over them only where big letters leave no room | `KitHud._show_next_up` | It lay on his feet and on whoever was there |
| 4 | While he looks from above, a list beside the small map says what its marks are, only those that are on it just now, and none with a name where nothing has one | `KitLegend`, `KitText.LEGEND` | Three of three couldn't read the small squares and the cross. In a fight nobody has the time for a list |
| 5 | At a dark station 60 % of the dark is off while the camera is up at what stands behind the map, and it gets dark on the way down to him | `KitStation.dark_goes`, `KitDark` | The first look and the last look at Ninefold Descent were black, and the end screen spoke of a light nobody had seen |
| 6 | His screen comes after the first look once the black above and below is gone | `KitFirstLook.covers` | The bars and buttons stood half in the black |
| 7 | "A Fortress is down, so you have this kit again", "You can't pick your kit here", "Your kits have no names here" | `KitText` | "You have it back" didn't say why, "It doesn't come when you ask" didn't say what, and Fortress and Well do have names there |
| 8 | What they say about something under the map ends with the line on the screen once he is up again, and begins after 0.9 s down there instead of 0.5 | `KitTalk.leave_it`, `kit_roots_tuning.tres` | "That's Well, there, with strings on" was said over the map |

### v2.26 — 2026-12-30 (P2-112: what hangs under the map)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Under each Fortress hang nine roots of its stone, 5 to 10 m down into the dark, and one lets go and sinks with each of its nine stones. Seen only from under the map, and nobody runs into them | `KitRoots`, `kit_roots_tuning.tres`, `art/blender/kit_roots` | Both strangers at The Quiet Field were lost in pictures from under the map: nothing down there said where he was or what stood over him |
| 2 | Under the Thunderclast hang nine more while it kneels. They let go one after another, by its time or by its Health, whichever is nearer to its getting up, and when the last one goes it gets up. The next to go shakes | `KitRoots.keeps_it` | From above nobody sees how long it will still kneel |
| 3 | Under the Well hang nine strands of light, up to 21 m long. One goes out for each ninth of it that is gone, and grows down again when it comes back | `KitRoots.stays` | He sees from down there where the Well is and how it stands |
| 4 | Nothing of any of them is drawn within 1.7 m of the line from the eye to him | `kit_before_him` in `kit_place.gdshaderinc`, `clear` | He goes right through under a Fortress |
| 5 | Down there one of them may say something about it: about a Fortress's, about one that has just let go, about the Well's, and about the Thunderclast's when five are left. Remarks, so rare. Six pieces written, five not taken for a model's | `KitRoots.says_of`, `roots.*` in the book | A thing nobody mentions looks like decoration |
| 6 | Eleven Years: the warning says "A storm is coming. Stand on the stripes", and the card before the run that the ground gets stripes where he is out of it | `KitText.STORM_COMES`, `PAST` | A stranger saw the stripes and took them for a fault, or for where it strikes |

### v2.25 — 2026-12-30 (P2-111: what two strangers at The Quiet Field didn't understand)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Whoever gets into the Well shows on its bar: what they took stays violet for 0.45 s, and its picture turns that color with it. At The Quiet Field too, where nobody warns him beforehand | `KitLost`, also for his Health; `KitHud._show_well` | The Well went dark there and both strangers hadn't seen it lose anything |
| 2 | The Quiet Field says before the run that nobody warns him about the Well, and that his map does show who is near him | `KitText.STATIONS`, `ALSO` | "You can't see them on the map", and there they were on the map |
| 3 | The bar over his kits counts down to the quiet spell: "2 more waves, then quiet", "Last wave, then quiet". Where it never gets quiet it says which wave it is | `KitProgress.share_text` | "Wave 1 of 3", "Wave 2 of 3", "Wave 1 of 3": it looked like it started again and again |
| 4 | The small map has a dark of 0.92 under it, before 0.72 | `KitHud.DARK_MAP` | Soldiers, walls and the Fortress showed through, brighter than its marks |
| 5 | Through the Plaguebringer's sight a quarter of the haze is left | `haze_sight` in `kit_place_tuning.tres` | From so low the whole ground was one pale grey, with those he aims at in it |

### v2.24 — 2026-12-30 (P2-110: the program's own picture, and what two listeners and two more strangers found)

| # | Change | Where | Why |
|---|---|---|---|
| 1 | The Mac app, the Windows program and the window have Taln's face for a picture, and while the engine starts it stands there with his name in the game's letters | `config/icon` and `boot_splash/*` in `project.godot`, `art/pixel/app`, `modify_resources` in `tools/mac/export_mac.sh` | The first thing a player saw was the engine's logo, twice: in the Dock and in the window |
| 2 | On its way down to him after the first look, and up from him at the end, the camera goes over what stands on the map: in the middle 0.13 of the whole way higher than the straight line | `KitCamera.lifted_over`, `KitLandmarkTuning.look_over` | It flew through stone on five maps of ten; at The Gates half the picture was one violet wall |
| 3 | A piece cut short in a run is gone on with in the next one, by "Where was I?", and what stands on the screen between them is a piece of the other talk. Whoever says a line again says so first ("What I was going to say.", "I was talking.") | `KitTalk.tell_a_piece`, `_again`, `MetaState.tell_beside`, `KitTalkText.AGAIN` | Two listeners read nine stations each. Both heard the same words twice within a minute and took it for a fault |
| 4 | Eight pieces name what they are about in their first words: Honor, the nine, the first lot, the starter. All eight blind among forty by people: none was taken for a model's | `KitTalkText` | "To him!", "Your nine", "this tied round her here": neither listener knew who or what |
| 5 | They broke a tower of his: he is told in words twice a run, then the small map and the sound tell him | `fell_told` in `kit_earth_tuning.tres` | Five times in one run across the middle of the picture, with nothing he could do about it |
| 6 | The mark of a goal behind him keeps off himself, at his side | `KitPointer._him` | At The Gates it stood on his own feet |
| 7 | "Student knows this kit. Take another", "No wall close in front of you", "No room for it there", "9 of the sick burst" | `KitText` | "Student take another kit" and "9 of the ill burst" read like faults; there was a wall in front of him, only too far off to push |

### v2.23 — 2026-12-30 (P2-109: what the next two strangers saw, and talks about right now)

Two more judges got 22 pictures of a first run after v2.22. Neither minds where the buttons are any more. What came first now: rings on rings, a red screen, one of his own soldiers over him, a yellow row that says "Duelist stuck", two numbers for his speed, and "It gets up" from three sides at once.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Ground that is open is a hole: black right to a broken edge, and nothing regular about it. His own ring is a line of 0.18 m however wide it gets. What is wide and has teeth is theirs | `kit_ring.gdshader`, `own_ring` in `kit_sides_tuning.tres` | Rings on rings were the first thing both named |
| 2 | A blow is red at the edges of the picture, in its squares, farther in the harder it was, and gone in 0.9 s. Nothing over the middle | `kit_hurt.gdshader`, `KitHud._hurt_much` | Red over all of it drowned the picture |
| 3 | Whoever gets between him and the eye, theirs or his, at most 7 m before him: he is drawn before them. His card is where it was, only its depth is nearer | `KitFigures.ahead_of`, `him_ahead` in `kit_card.gdshader`, `ahead_most`, `ahead_wide` | His own bull stood over him |
| 4 | From more than 24 m off his face stands over him in a ring of his color, and the small map has an edge | `KitEliteMarks._see_him`, `KitMap` | In the picture from high up neither of them found him |
| 5 | A Duelist's row says "is stuck. Hit it now" | `KitText.STATE_STUCK` | Neither knew what the row wants of him |
| 6 | How fast he is stands in the gap of the gauge and nowhere else, how many in one go beside it as "×2". The lines about it have no number any more | `KitCross._draw_gauge`, `KitText.SPEED`, `CHAIN` | Two numbers for one thing |
| 7 | When a Thunderclast gets up for the first time a card says what that means and Toa'uma says nothing. From then on he does | `KitTalk` | The same three words three times in one second |
| 8 | His Health is 18 pixels high, was 14. A name whose ability isn't ready stays easier to make out. "You fell through and hurt yourself", "That light up there is out", "on your wall" | `KitHud`, `KitText` | A thin bar, faint words. Falling through could have been damage or something he can do |
| 9 | Of the two talks they are at one is something he can still give up, the other isn't | `KitTalk.open_talks`, `_is_memory` | In nine stations played in a row he had one to three memories to give up. |
| 10 | Three talks about what goes on right now: there is a crack in the pot (from his second station on), somebody knocks under the ice (third), whose turn it is to keep watch (fifth). Four more small ones | `KitTalkText`, `KitText.TALKS`, three icons | All they had was about before. Told that one of two pages is a person's and one a model's, Sonnet picks ours in 43 of 50 pairs, whatever the pages are about. Piece by piece among twenty by people a sheet it is less sure: of 64 pieces written for these talks it took 40 for a model's, and only the ones it didn't are in |
| 11 | Taln slides off an edge too steep to stand on, whatever it belongs to, and the line that shows where he will come down knows it | `KitTaln._off_edge` | Coming down on the rim of a pillar, a Fortress or a Thunderclast he hung there for good, unless he steered away: in the pictures of this very run his gauge said 223 and half a minute later 729 |
| 12 | What is left of a Fortress, and an arm of a Thunderclast, isn't drawn where it lies between the eye and him, piece by piece | `KitFort._cut_for_him`, `cut_high`, `stumps_high`, `own_middle` in `kit_stone.gdshader` | Once a Fortress is down nothing keeps the camera out of it: half the picture was stone and he was behind it |
| 13 | Each time in a row the Well closes at a station a tenth fewer of them come there the next time and what is made of stone has a tenth less Health, never under seven tenths. He is told on the end screen, and Toa'uma counts them. Not on the whole way, not on Roshar, not when trying a station | `closed_eases`, `closed_least`, `KitStory.eases`, `MetaState.stations_closed`, `KitText.END_FEWER`, `# fewer.begin` | Somebody with slow hands (the bot answers 0.8 s late) Held his first station in 6 of 8 runs. The other two would have had the same station again, as hard. With a tenth fewer he Held it in 8 of 8, the same eight |

### v2.22 — 2026-12-30 (P2-108: what two strangers saw in pictures of a first run)

Two judges who had never heard of the game got 22 pictures of a first run at The Shelf, one of them as a player, one as somebody who reviews screens. Both put the same thing first: the buttons and his Health stood where he lands. After that came the view from under the ice (he is a dark spot), a gray Health bar that looks switched off, "speed" that nobody shows, a crosshair one can't find, and a stock font over a picture made of pixels.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | His buttons are one low row: what each does as a picture, under it the key and the word. Leap and Under are two more of the same kind, apart from the others. His Health is one bar under it. All of it is 92 pixels high, was 149. The mouse's buttons and a PlayStation's four shapes are drawn | `KitHud._build_tile`, `PAD_PICTURES` | He lands right behind it |
| 2 | His Health is in his own orange, what is missing is gray and not black, and what a blow has just taken stays pale for 0.45 s | `_show_struck_off` | "Gray looks disabled", "the bar just looks shorter" |
| 3 | The mark in the middle is a small ring. Round it, as Meteor, a gauge for how fast he is, with one mark where a landing breaks one of the many and one where it breaks a big one. His last landing stays on it for a moment, and beside it stands how many he has done in one go. "You keep your speed" and "3 in one go" are said in words three times in a run, then only shown | `KitHud.KitCross`, `kept_said` | "What makes a hit strong?" And the middle of the picture is free |
| 4 | Under the map he is nearly twice as bright as anybody else there, with a line in his own color round him. He leaves no steps over himself, and everybody's are in the ice's squares. The first way out is "Up" there, and what is said stands under him. Fallen through, a ring shows how long that takes, and the line says that {space} takes him up at once | `him_below`, `him_below_line`, `kit_step.gdshader`, `KitStory.fallen_share` | "This happens a lot and there is nothing to do" |
| 5 | A place's name, and what became of its light, stand in the dark under the picture | `KitLandView` | The name lay across the Thunderclast |
| 6 | The end screen has time, how many and the Well as three big numbers. His fastest landing is kept, and one that beats it says so | `KitMenu.end_facts`, `MetaState.fastest_landing` | Seven small lines of the same size |
| 7 | Letters of the game's own for titles, places, goals, warnings, a card's name and numbers: 80 of them, drawn as rows of pixels and made into a font. What has to be read at length stays as it was | `art/pixel/font`, `MenuLook.title`, `in_slab` | Both: "the boxes and the font don't share its style" |
| 8 | The start screen has a big name and a line about him. Stations he can't go to yet are lighter, the small map lets more through and its columns are fainter | `START_LINE`, `StoryPath`, `KitMap` | |
| 9 | From the listeners after v2.21: "stuck" is called once a run and most of its calls no longer end on "Hit it!". The sword can be given up after four pieces, the recruits and the bread after three. The kit bot's `--talk` log has the piece between two runs | `KitTalk.call_out`, `KitTalkText` | "Worst line, in every form". In nine runs one memory had come up |
| 10 | A talk about who is who (`who`, from his third station on, five pieces): Chana, Jezrien and Ishar, Pailiah, Vedel, Battar. Two more pieces about the woman who brought Toa'uma, three more about the hill he was | `KitTalkText`, `KitText.TALKS`, an icon | Six listeners wanted more of these. Twelve pieces that each ended on a joke were found by Sonnet every time (24 of 24). Written plainer they were called AI 10 times in 24, people's pieces 14 times in 120. The two that both judges found are not in |

### v2.21 — 2026-12-30 (P2-107: a talk for each station, nothing said twice, the stations screen)

The whole story as a bot played it after v2.20 went to two new readers. Both now know why he stays, both noticed by themselves what he had given up and named "Did I use to have a dog?" among the best of it. Neither knew what Toa'uma is. What they liked least were lines that came word for word twice ("Again! Do it again!") and "Fortress is down", four times.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Each station has a talk of its own: the horse, Toa'uma when he was big (Long Watch), the sword, the recruits, whoever brought Toa'uma (Parting), the pot (Descent), the oath (Muster), the nine (Stair), the marks on the wall (Count) | `KitTalkText.TOPICS`, `at` | The last ones stood behind so many others that nobody heard them the first time through |
| 2 | Toa'uma's talk comes at the second station instead of the seventh, with three new pieces: is it the pot he is in or the stone, "I am hill!", and the goat who stood on him | `body` | Who is he? |
| 3 | A remark whose pool is used up isn't said in the next four runs in which it would have come. Calls, which he needs, begin again as before | `KitTalk._rested`, `remarks_rest`, `MetaState.talk_rests` | Word for word again is worse than nothing |
| 4 | What he has just given up is missed first thing in the next run | `KitTalk._aside` | One of them gave up the recruits, and in that run nobody mentioned them |
| 5 | A remark no longer breaks into a story | `KitTalk.remark` | "Look, steps" isn't worth a cut |
| 6 | Going on after a cut, they never say a line again, also where there was no time to read it: it stands over the next one | `KitTalk._say` | It sounded like a stutter (v2.20 said it again) |
| 7 | "Fortress is down" is said at one station, not at three. Nine new pieces, each before two judges among 120 by people: ours called a machine's 9 times in 24 with the three that stay out, people's 4 in 120 | `*.fortress`, `body`, `after.recruits`, `gates.begin`, `watch.begin` | |
| 8 | The stations screen: what they say stands on a plate of its own at the right, so all rows are in the window. Every station has its short name under its picture, and the one whose row he is on has a second frame. Gray text on every menu is lighter | `KitMenu._talk_beside`, `StoryPath`, `MenuLook.DIM` | With four stations Held and a long piece the last two rows were under the window's edge. The check looked at one that has fewer |

### v2.20 — 2026-12-30 (P2-106: what two listeners and two strangers at The Muster didn't understand)

Two readers got everything that is said on the way through all nine stations, as a bot played it, twice. They wanted to know more about the horse and the recruits. Neither knew at the end what the Well is or why Taln doesn't just leave. They read "Where was I?" and the same line three times over after three interruptions, neither noticed that the sword was gone (its first line said "it"), and the same shouts about the same enemy were the worst thing in it. Two others got pictures of a run at The Muster: they took a warning for praise, and didn't know why their soldiers fell.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | A talk that was cut short goes on at its next line if that is within 45 s, and the line before it is shown over it. If there was no time to read that one, it is said again. Later than that they begin it anew as before | `KitTalk._say`, `picks_up`, `goes_on` | One line three times |
| 2 | What to do about one kind of enemy is said in each of its ways once, and then never again | `KitTalk.call_out` (`bark.kit_*`) | By then he knows, the card and the picture stay |
| 3 | The first line of a piece names what it is about: the mare, Nale, the sword, the bread, the thirty-six | `KitTalkText.BOOK` | A piece can come ten minutes after the one before |
| 4 | A new talk, "One day off": they go in at the Well and come up in somebody's field, one of the ten has to be down here or they all go up, last time it took eleven years | `day` | What the Well is and why he stays was said nowhere. Three blind rounds, seven pieces: six stay |
| 5 | Five exchanges are gone (how big a wheel, whether that was one mountain, steps for whom) and one is new | `land.*`, `*.fortress` | Both readers skipped them |
| 6 | What he has to get out of, and what goes for the Well, has a place of its own over the middle: a purple edge and the sign of the rings' card, for 3 s. What he did well is said under it | `KitRun.warn`, `KitHud.warn` | "It gets up" was gone after a fifth of a second for "6 of the ill burst" |
| 7 | A soldier who has only so long shows it: his light goes down with his time, and flickers for the last 3 s | `KitUnit.light_left`, `kit_card.gdshader` | "Why do mine keep dying?" |
| 8 | A broken Fortress is crossed out in the top row, as on the small map | `KitIcon.crossed` | It was nearly invisible, and so was how many there had been |
| 9 | Plainer: "2 Fortresses to go", "The Fortress on this road is gone. Hold Shift here, and you go along under the ground twice as fast", "Get out of the purple ring as it leaps" | `KitText` | "2 Fortresses left: left and right" |
| 10 | Taln says that he'll have to keep more of them coming, and tells nobody to get them up | `muster.begin` | Nobody is there to tell (v2.13) |

### v2.19 — 2026-12-30 (P2-105: what strangers didn't understand where nothing has a name)

Two strangers got 19 pictures of a run at The Unlettered Stair. One was told to be a player in the seventh station, the other somebody who reviews screens for a living. Both put "Student   shut to this one" first: they didn't know what it means or what to do.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | The kit the Student is shut to is a picture with a lock beside its bar, crossed out over its head, and a lock in that kit's row. While it is the one in his hand, "take another kit". Where he can't, "leave it for now" | `KitHud._show_elites`, `_show_kits`, `KitEliteMarks`, `KitFoes.state_text` | Works without a name as well |
| 2 | "It knows that one now. Do something else." comes once the Student has learned what is in his hand. It came as the Student did, before it knew anything, and also where he can't change kits | `KitTalk` | A mistake since v1.69, found in the pictures |
| 3 | The kit that comes next by itself stands over his buttons for the 3 s before, with a bar that runs out | `KitHud._show_next_up` | A row that blinked in the corner told nobody |
| 4 | "Nothing has a name here, and you can't pick your kit. Every half minute you have another one in your hand." | `KitText.STATIONS`, `ALSO` | "They change without you" could mean that the others fight by themselves |
| 5 | The small map: roads on every map, Taln in his orange with a black edge, a broken Fortress stays there crossed out, a tower they broke is crossed out for 6 s, and less of what is behind it comes through | `KitHud.KitMap` | "A grey slab with dots", drawn over whoever stood there |
| 6 | "They broke a tower of yours behind you" (ahead of you, on your left, on your right) | `KitRun.from_him` | It didn't say where |
| 7 | "The left one is down" where nothing has a name | `KitText.NAMELESS_FELL` | |
| 8 | What they say stands on a plate as wide as the words, in steps of 130 | `KitHud._fit_talk` | It covered the top of a Fortress for four words |
| 9 | What two kits did together the first time waits for its card until nobody calls him | `KitHud._next_card` | A card, a call and a line at once |
| 10 | Plainer: his way under the map, a wall he bounced off, who carries the lantern | `KitText.HINT_UNDER`, `COMBOS` | Nobody knew about a lantern |

### v2.18 — 2026-12-30 (P2-104: how to tell who isn't there)

Two new strangers got 19 pictures of the same station after v2.17. They saw the eye, named the four kits and noticed who wasn't there. Both asked how to tell them apart before hitting them. There was no way: "You find out when you hit them."

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Whoever isn't there has no shadow. From under the map he leaves no steps either, which is where it is plain to see | `KitPlace._show_shades`, `_show_steps`, `KitText.STATIONS`, `ALSO` | A thing to look for, and a use for going under. My idea, not ruled |
| 2 | "Your other kits fight by themselves. To stop one, or set it going again: 1 to 4." | `KitText.HINT_AUTO`, `HINT_SWITCH`, `KIT_BACK` | The words of v2.17 were hard to follow too |
| 3 | "The Thunderclast is stuck", not "It" | `KitText.HABITS` | With a Duelist there nobody knew which |
| 4 | Small talk has no gold edge. That is for what he needs to hear | `KitTalk.is_call` | "Sit down a minute" had one |
| 5 | A number that would be half off the screen isn't shown | `KitHud._show_pops` | |

### v2.17 — 2026-12-30 (P2-103: what strangers didn't understand in his fifth run)

Three strangers (Sonnet) got 17 pictures of a run at The Parting, with all four kits by its end. They were asked what goes on, what they would do and what they don't understand.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | A bit of light or stone in the air isn't drawn where it would fill more than half of the picture (`in_the_eye`, 0.6 m wide a metre off). An eye always is | `kit_bit.gdshader` | A ball of theirs right before the camera covered the upper left third with flat squares. All three took it for a fault |
| 2 | Every kit in the corner has its name, not only the one in his hand. Meteor's speed is there only while he is Meteor, how many are ill only when somebody is | `KitHud._show_kits`, `count_text` | "1  6 m/s" and "2  0 ill" said nothing |
| 3 | "1 to 4: that kit stops and waits for you. Again, and it goes on by itself." Whoever gets a kit back is told that he scrolls to it | `KitText.HINT_AUTO`, `HINT_SWITCH`, `KIT_BACK` | They thought 1 to 4 takes a kit |
| 4 | An arrow goes to an eye that has opened within 60 m and that he doesn't see: beside him, over him or on the other side of the stone. Only with the kit that shoots at eyes | `KitEyeMark` | "An eye opens", and no eye in the picture |
| 5 | "3 not there" over the ones he went right through at The Parting, a wider puff and a pale ring | `KitRun._say_gone`, `KitText.NOT_THERE` | Nobody had noticed one go: "it felt like flavour text" |
| 6 | "It runs down the purple lane. Get out of it", "the purple ring", "Stand behind a pillar and it gets stuck in it", "19 of the ill burst" | `KitText` | Orange is his, purple theirs, and "marked" said neither |

### v2.16 — 2026-12-30 (P2-102: two talks side by side, and none to its neat end)

Jamison's order for the night was to test the talk until smaller models can't tell. Sheets of single lines were near that already. Whole runs weren't: beside a person's story Sonnet found ours 14 times in 14.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Two talks go on side by side, a piece out of each in turn; the station's own comes first, then what they have begun. Cut short, they stay with that one | `KitTalk.topic`, `open_talks`, `at_once` in `kit_talk_tuning.tres` | One story in pieces through a run was found 11 times in 14 |
| 2 | All twenty talks are shorter or plainer, and about sixty pieces of the other pools lost their last line | `KitTalkText.BOOK` | What gave ours away was the neat last line |
| 3 | A memory can be given up once enough of it is told (`enough` in `TOPICS`: the horse 4 of 7, the sword 5 of 6, the bread 4 of 5, the soldiers 5 of 7, Nale 4 of 7). The row says "He hasn't told all of it." He doesn't go on with it until he knows it again | `KitTalk.is_known`, `is_left`, `KitMenu.ask_memory`, `KitMusic` | With several talks at once the first memory came at the seventh station. Now it comes at the fourth or fifth, three or four in all nine |

How it was measured: the same shouts about the fight in both versions, and between them ours or a person's talk (names changed), one Sonnet judge a pair, who thinks first. Mixed talks: found 19 times in 32 as drafts, then 7 in 12 taken straight from two played stories; guessing would be 22 in 44. Beside other games' dialogue it was 2 in 7, beside Hemingway and Hammett 5 in 5. Whole runs beside one long story by a person are still found.

### v2.15 — 2026-12-30 (P2-101: no Well on Roshar)

On the five runs on Roshar the HUD and their calls still spoke of the Well now and then. There is none: they go for a town, a landing, people or huts.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | "Bring it down before it gets to the Well" and the two lines that count down to it name what they go for on that map | `KitText.of_well`, `KitRun.aim_text` | |
| 2 | Calls of their own there for when he goes down and when the Thunderclast is nearly there | `past.down`, `past.stone_near` in the book | They said "the Well" too |

Slow hands (the kit bot, 0.9 s a decision, right half of the time) went through all nine stations in a row four times: 9 of 9 Held in 9, 10, 11 and 9 runs. The Gates closed twice and The Long Watch once, always with one kit. No number changed.

### v2.14 — 2026-12-30 (P2-100: where that came from)

The screen went red when somebody got him and said nothing about where from. Both rounds of strangers pointed at it.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | A blow at him leaves a red arc round him for 1.1 s, on the side it came from: thin for a bite, thick for a slam. Bites from one side are one arc. One from right under him is a whole ring | `KitBlows` | He turns to it, or away |
| 2 | Whoever strikes him says from where: a thrown stone from whoever threw it, a slam from the Thunderclast, not from where it came down | `KitTaln.take_blow`, `struck`; `KitRun.hurt_around` | |
| 3 | A card about a button of a kit waits while he has another one in his hand, and comes again when he takes that one back | `KitHud._next_card`, `_put_card_aside` | "Left button: Strike" stood there while the left button made spikes |

### v2.13 — 2026-12-30 (P2-99: who is he talking to)

All that somebody hears in one run of each of the nine stations, written down as one text (the kit bot's `--talk`), went to blind judges as a whole for the first time. Reading them that way showed something no check of single lines had: Taln gives orders to people who aren't there. He is alone on Braize but for Toa'uma, who sits in a pot on his back and goes where he goes.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Fourteen calls and remarks changed: "Quick, get over there", "Everyone back!", "Get back to the Well" are Toa'uma's now, or gone. On Roshar, where there are people, they stay | `KitTalkText.BOOK`: `bark.opens`, `rises`, `well_low`, `ram_*`, `hand_*`, `kit_bearer`, `kit_duelist`, `quiet`, `left.soldier`, `muster.begin` | Whom does he mean? |

Judged (Sonnet, one judge a text). Each text alone, by a person or by an AI: 2 of our 9 called AI, 1 of 9 by people. That test alone says little: of four texts written by a model with the same brief and none of our rules it caught two. So in pairs, one of each, "which is the AI's?": of ours it found 3 of 9, of the four others all 4. **That was wrong:** those judges answered before they thought. Asked to think first (v55), they found ours 14 times in 14, the five runs on Roshar among them: each small exchange is shaped and ends on a neat turn, where people's talk is untidy, repeats itself and belongs to something that is going on. Haiku says a person wrote it to all of them. The changed exchanges in single form (v51): 5 of 18, people's 12 of 54.

### v2.12 — 2026-12-30 (P2-98: the second three)

The same first run, filmed again after v2.11, went to three new judges. All three knew the goal from picture 4 (the first three: picture 15), why the run was over, how Health comes back and what the small map shows. What was still dark: what speed is for, whose ring is whose, whether the Thunderclast can still be hurt once it is up, that it takes the whole Well in one step, and which of them the bar "Duelist" is about. PROPOSAL: all of it, until he has played it.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | The first time he keeps his speed a card says what for: twice as fast hits four times as hard. The line over the middle says "7 in one go   34 m/s" | `KitText.SPEED_CARD`, `IN_A_ROW`, `MeteorKit.kept_speed` | "7 times without stopping" of what? |
| 2 | The first time one of their marks is under him, or within 1.5 m, he is told whose it is: rings with teeth are theirs | `KitText.RINGS_CARD`, `KitShots.marked` | Four kinds of rings and no word about any |
| 3 | The first time the Thunderclast goes for the Well a card says that the run is over if it gets there, however full the Well is, and that it can still be hurt. What he is to do says "Bring it down", not "Stop it" | `KitText.WALKS_CARD`, `AIM_WALKS_LEFT` | |
| 4 | Those two cards come at once, before any others. The one they push away comes again, if he still needs it | `KitHud.card_now` | |
| 5 | What a station takes comes on the second card, after his first button | `KitHud.set_up` | He fell through before he was told that he would |
| 6 | Over each elite that has a bar at the top stands the same picture in a gold ring, clear of the HUD | `KitEliteMarks` | |
| 7 | The card about his Health comes at 70%, not 40% | `KitHud.HEALTH_LOW` | It came when it was nearly too late |
| 8 | The small line over what somebody says is only ever from the same talk | `KitHud`, `KitTalk.began` | "No, no, she was the company's" stood over "It's getting up again" |
| 9 | The small map is darker behind and its enemies are three pixels wide, not two | `KitHud.KitMap` | |

### v2.11 — 2026-12-30 (P2-97: what somebody new didn't understand)

Eighteen pictures of a first run at The Shelf, from the start screen to the end screen, went to three judges who knew nothing of the game. All three were lost at the same places. The worst was the Well: they saw it at picture 15, nobody had said that it counts, the Thunderclast walked into it without a word, and the end screen talked about small ones who had got past him. Then his Health, which dropped and came back for no reason they could see, then falling through the ground, which looked like going under it, and the dots on the small map. PROPOSAL: all of it, until he has played it.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | The first card he ever sees is the Well: what it is, where it is, and that the run is over when it goes dark. Once for each player | `KitText.WELL_CARD`, `KitHud.set_up` | Nobody knew what he was there for |
| 2 | Once the Thunderclast walks, what he is to do says how many metres it has left to the Well. With less than 30 (`watch_stone`) those words blink red, the Well's picture beats, all of its bar shows as about to go, the small map has a ring there, a warning sounds and one of them calls, also where he stands beside it. Not where nobody counts | `KitWatch.stone_left`, `stone_is_near`, `stone_came_near` | It cost him the run without a warning |
| 3 | When the Well is dark the end screen says first who got in: the Thunderclast, or how many of them one by one. "Well at 0%" is gone | `KitRun.stone_got_in`, `got_in`, `KitMenu.end_facts`, icon `they` | He blamed the wrong ones |
| 4 | They talk about that too: 9 short calls while it comes near on legs, 3 for the one that comes underground, 5 and 7 pieces for afterwards | `bark.stone_near`, `bark.hand_near`, `stone.trod`, `stone.closed` in the book | |
| 5 | While his Health comes back its end shines and the heart beats. The first time he is under 40% of it a card says how to get it back | `KitTaln.is_mending`, `KitHud._show_mending`, `KitText.HEALTH_CARD` | |
| 6 | His two ways out have their names beside the button: Leap (Drop in the air), Under | `KitText.WAYS_OUT` | They took falling through for going under |
| 7 | Where the ground breaks under him at The Shelf the ring is the ground's own color, it cracks until he falls, and there is sky in it. The words say that he comes up by himself | `KitStory`, `kit_ring.gdshader` (`broken`), `KitText.FELL_THROUGH` | It looked like one of their marks |
| 8 | The small map shows the Well, the Fortresses and the Thunderclast with the pictures of their bars. Whoever can't be hurt yet has a lock at the name instead of the word "shut" | `KitHud.KitMap._picture`, `lock` | |
| 9 | No stories while the Thunderclast walks or somebody is about to get in, and one that is being told stops. What he needs to hear has a gold edge | `KitTalk.is_urgent`, `is_call` | They talked about a horse while it walked into the Well |
| 10 | Meteor begins with the card for Throw, then the one for his weapon | `Kit.shown_first` | It is how he plays Meteor |
| 11 | Plainer words: "You keep your speed", "times without stopping", "of them down". The light's bar goes once there is nothing left to come | `KitText`, `KitHud` | |
| 12 | The stations screen says what it is the first time, and shows no stones and no marks before he has one | `KitMenu.ask_story` | |
| 13 | The start screen shows him from behind with what stands beyond the map, and stands at the left of it. From there the camera goes straight on to him in 0.9 s. When a run is over the camera goes up every time, also where no light turns, and turns aside for the end screen. What he is asked in a run stays in the middle | `KitLandView.show_title`, `KitMenu._stand`, `KitLastLook`, `title_*`, `beside*` in `kit_landmark_tuning.tres` | A box stood over the only thing worth looking at |

The lines: 24 written, eight judges (Sonnet, one sheet each, three of ours beside nine by people). One of the 24 called AI, none of the 72 by people. They called nearly everything human, so this says that ours don't stand out among people's, not that they can tell. One word was changed after that (yards to paces).

### v2.10 — 2026-12-30 (P2-96: each place its own)

All ten maps of Braize were the same columns on the same net of cracks, with the same black hills behind them. He knew where he was by the walls. Now each has ground, stones and air of its own, and something behind it that no other map has. That has nine lights, and they say how often he has Held there. PROPOSAL: all of it, until he has played it. No color is new: places differ by ground, landform and pattern, as the Art Direction says.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Every map of Braize has a `KitLand`: how the ground is cracked (a net, rows, rings, or one wide seam from end to end), how big a slab is, where pale ash lies, what the pillars and the edge are (columns, needles, fins, stubs, halves, terraces, steps, ranks, strokes), how thick the air is and which way it goes | `KitLand`, `data/map/kits/lands/`, `KitDress`, `kit_cracks.gdshaderinc`, `kit_stone.gdshader` | One look tells him where he is |
| 2 | Far behind each stands something it was once: a piece of the ground on its side (Stones), nine bent claws (Long view), nine frames in each other (Three gaps), a broken wheel (Open field), a mountain in two halves with nine stitches (Two roads), nine terraces (Descent), stones lined up in nine squares (Three roads), nine steps that stop (Stair), a wall with nine lit strokes (Count), a fallen bridge (Gaps). Nobody says what they were | `KitLandmark`, `art/blender/kit_lands`, up to 5500 triangles, and a map shows one | Something to walk toward |
| 3 | Each has nine lights. A run he Holds puts one out, from the ground, for good. When the Well closes one comes back. The end screen says so, and the small plan of a map shows how many are left. Nothing in a fight changes by it. Not on Roshar, and not where a tester tries a station | `MetaState.turn_light`, `lights_out`, `KitPlan._draw_lights`, `KitText.light_line` | What he did there can be seen the next time |
| 4 | The first time he is on a map he is shown it: from close by for 3.4 s, its name under it, then the camera comes down to him in 1.1 s. Any button ends it. No wave comes and nobody talks before that. Once for each map | `KitFirstLook`, `KitRun.show_place`, `MetaState.looked_at` | He sees it before he has his hands full |
| 5 | When a run is over he sees them fall for 1.2 s, then the camera goes up (1 s) and the light goes out while he looks. The end screen comes 4.8 s after the last blow (2.6 s before), with the place behind it. Once the camera is up a button brings it at once, before that none does: he was still hitting something | `KitLastLook`, `KitLandmarkTuning.last_waits`, `up_seconds`, `last_seconds` | The end of a run was a box over whatever he stood in front of |
| 6 | Once a run, when it is quiet and he looks that way, they say something: about a light that went out or came back since he was here last, or else about what stands there. 44 short exchanges, each of them once in all his runs | `KitTalk._see_the_place`, `land.*` and `light.*` in the book, `MetaState.light_news` | |
| 7 | What he left there and his two ways count as remarks too now, so a call he needs cuts them short | `KitTalk.is_remark` | They were taken for calls, and a real one waited for them |

The lines: 84 written, before 28 judges (Sonnet, one sheet each, twelve on a sheet, three of them ours). 40 of the 84 called AI, 12 of the 252 by people. The 44 that none of them called AI are in, so they were picked by these judges and the next one may see more in them.


### v2.09 — 2026-12-30 (P2-95: two ways to do a thing)

A kit whose abilities he had all got came again and again as "Hits harder". The number went up and he played as before. Now he picks one of two things first, and each changes what he does with something he has. PROPOSAL: all of it, until he has played it.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | In free play the first step up of each kit is a pick between its two ways, one a kit and run. The ones after it hit harder as before. He is asked once he stands and sees himself from behind | `KitProgress.knack_due`, `KitMenu.ask_knack`, `KitKnack` | Eight things to try for one that says "a third more" |
| 2 | **Meteor, Twice:** his Cairn takes two landings. After the first it stands there crooked. **Straight on:** a landing at 15 m/s or more throws everyone in a line 13 m long and 3.4 m wide ahead of him, for half of what the landing does, and a wall of his in that line slides on | `KitCairn.crack`, `MeteorKit._go_ahead` | One for who flies about in one place, one for who comes from far off |
| 3 | **Plaguebringer, Clouds:** whoever bursts leaves a cloud of 2.3 m for 2.6 s, six at most and none in another. **In the eye:** a full thorn in an eye makes everyone within 5 m ill | `PlagueKit._leave_cloud`, `_they_saw` | It spreads by itself, or by his aim |
| 4 | **Earthshaper, There and back:** a wall he pushed 3 m or more comes back to where it stood, over whoever is behind it by then. It stops 1.5 m short of him. **Loose stone:** a stone of his wall that they break falls on them, 26 within 2.6 m | `KitWall._come_back`, `EarthKit._falls_on_them` | A push that hits twice, or a wall that is worth something once it breaks |
| 5 | **Summoner, Last blow:** whoever of his falls strikes everyone within 2.6 m once more for 16. **Sick stones:** his bolts and his slings' stones make them ill | `SummonKit._last_blow`, `KitRun.throw_ours` | Cheap soldiers in front are worth it, or the Plaguebringer has something to burst from the start |
| 6 | At his stations nobody asks him in a run. The first time he Holds a station he went back to he picks one for that station's kit, and has it at every station from then on. The next such pick can swap it. A station without a kit of its own is for a kit that has none yet. Not on Roshar | `MetaState.knacks_due`, `KitMenu.ask_knack_for_good`, `KitStory.knack_kit` | Going back gives him something he can use |
| 7 | An icon for each, beside its kit in the corner, in the pick, on the stations screen ("Your ways") | `icons`, `KitHud._build_kit`, `KitMenu._ways` | |
| 8 | At his stations they say something when one of them does something worth a word (two or more struck or ill at once), 19 short exchanges | `Kit.did`, `knack.*` in the book, `worth_a_word` | |
| 9 | A cloud, small or big, is there at once, thicker, and the ground under it is green | `KitCloud` | A small one was a thin ring and five specks |

The lines: 27 before nine new judges (Sonnet), 11 called AI against 12 of 81 by people. Eight written new for the worst, with four of the others: 7 of 12 against 1 of 36. The 19 that no judge called AI are in. So they were picked by the judges, and the next judge may see more in them.

The bot with slow hands (a beat of 0.9 s), five runs on each kit's own map, how long a run took on average:

| | without | first way | second way |
|---|---|---|---|
| Meteor, Stones | 274 s, one Closed | Twice 257 s | Straight on 254 s |
| Plaguebringer, Long view | 187 s | Clouds 175 s | In the eye 197 s |
| Earthshaper, Gaps | 191 s | There and back 162 s | Loose stone 183 s |
| Summoner, Open field | 218 s | Last blow 154 s | Sick stones 167 s |

Every run but that one was Held. The Summoner's two are worth the most, so Last blow came down from 3 m and 22 after this. The bot doesn't aim for any of them on purpose.

The icons before six judges who had never seen them: 36 of 54 matched to the right words, three of the nine drawn anew halfway. The words stand beside each of them wherever he picks.


### v2.08 — 2026-12-30 (P2-94: what he left)

Every run on a map began as if nobody had ever been there, though it is the same ground and the same Taln for thousands of years. What he leaves on a map of Braize is there now the next time he plays that map, one kind for each kit. It is worn, it is little, and it is his. PROPOSAL: all of it, until he has played it.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | At the end of a run, Held or Closed, the map keeps: his last two walls of three blocks or more, his last Cairn, up to three soldiers who fell in this run or stood at its end, the place where he last went down, and the last three Thunderclasts he broke. What he finds and doesn't use stays. What he uses is gone, and what he makes new takes its place | `KitRemains.keep`, `kit_remains_tuning.tres`, `MetaState.left_there` | A map he knows should know him |
| 2 | **Earthshaper:** his old wall is a row of stumps, nothing anybody bumps into. A tap on Right on it raises it again for half the stone (`wall_share`), every block of it at once | `EarthKit.raise_again` | A wall for half the price, where he once thought it was worth one |
| 3 | **Meteor:** his old Cairn, slipped. They don't go for it. He comes down on it and it bursts and throws him on, as his own does | `KitCairn.is_old` | One throw for nothing at the start |
| 4 | **Summoner:** his soldiers wait on one knee, gray. He comes within 4 m and they get up with 0.7 of their Health, for nothing, as long as he has room for them | `SummonKit.stand_again` | The first soldiers cost no motes |
| 5 | **Plaguebringer:** where he last went down something has grown, thorns with three pods. They go for it, and it bursts among them like a husk of 5 m | `KitBush` | Where he was at his worst something helps him |
| 6 | The stones of a Thunderclast lie beside the road it came down on, each of the three out of its own model, cold. They are solid: he and they go round. Earthshaper finds 6 stone in a heap, once a run | `KitHeap`, `KitRemains.HEAPS` | One sees how often he has been here |
| 7 | Each of it works only with its kit, and only once he has that kit in this run | `KIT_OF` | A kit that comes late finds something waiting |
| 8 | He is told what a kind is for the first time he comes near one, once ever. The small map and the plans in the menu mark it, under the plans a row of icons says what of his is on the map he looks at, and so does the end screen ("Still here when you come back") | `KitText.REMAINS_USE`, `STAYS`, `KitPlan`, `KitMenu._yours_there` | He should want to go back to one |
| 9 | They say something about it, twice a run at most: 42 short exchanges. Once he has given up three memories (`far_given`) he doesn't know it is his, and Toa'uma tells him | `left.*` in the book | What memory costs him shows on the ground, not only in talk |
| 10 | Not on Roshar, not on a station he only tries, and gone when his story begins anew. A file from before it is read as it was | `is_here`, `_forget_story` | |

The lines before they went in: 21 of 51 of the first draft were called AI by seventeen Sonnet judges, 10 of 153 by people. The worst twenty written anew, with twelve of the others: 6 of 33 against 5 of 99, and those six are out.

### v2.07 — 2026-12-29 (P2-93: a look at every station)

The bot played every station and every run on Roshar, and 36 pictures of each were looked at.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | What they say, who says it and the line before stand on something darker (0.8), the names lighter. The line over the middle and the hint under it have a plate of their own (0.5) | `KitHud`, checks in `p2_82` | On Roshar a bright sky came through between the letters. The line before was gray on gray |
| 2 | **Earthshaper:** a tap on Right at a wall of his that is short of a block's worth or more (`mend_from`) mends it, for as much stone as is missing, the worst block first. A hint says so with its cost. It doesn't matter whether he looks at its foot or at the wall itself. One the kit had raised is his from then on. Drawing a line is always for a new wall. PROPOSAL | `EarthKit.mend_wall`, `kit_earth_tuning.tres` | "No room there" was all he was told at his own wall. Coming up beside one was the only way to mend it |
| 3 | A Windows build is made on Linux: MinGW compiles the swarm, the same script packs the game. Started in Wine: start screen, Settings, a run, the pause | `tools/windows/cross_windows.sh`, `tools/mac/export_mac.sh <folder> windows` | His PC had to compile and export for every build, which took it away from him |
| 4 | **Summoner:** a giant takes up as many places as those in it did: three hounds are one, not three. A fallen hound can be woken in the place its pack still has. The row counts a place as taken once a pack has no room in it | `SummonKit.taken`, `place_of`, `fallen_near` | "10 of 8", and with a giant made of hounds he could raise nobody |
| 5 | The Muster says "They cost half the motes" for "You can call twice as many" | `KitText.STATIONS`, `ALSO` | He has as many places there as anywhere |
| 6 | One of his own right before the eye thins out to his line by his own height (`see_through_high` 1.2), so a giant does from 4 m and a hound as before from 3.2 m. Nearer still his line goes too (`line_gone` 1.1), and each over 0.15 m, not 0.4 (`thins_over`) | `kit_card.gdshader`, `KitFigureTuning`, checks in `p2_44` | A giant before the camera left gray steps right across the picture, and half of a bull is only noise |
| 7 | A figure's card knows how much steeper the camera looks than its picture was drawn from (`leans_in`), so each texel is as far off as it would be. Taln goes only within 1.1 m of the eye (`him_gone`), on the camera's way into the sight | `kit_card.gdshader` | With stone at the camera's back he was cut open or gone: the picture is drawn from where the eye is, the card faces the way the camera looks, and a metre off that put his head behind the camera |
| 8 | Twelve icons drawn anew: works by itself (two arrows in a ring, was a clock), how often he was down (a broken heart), the whole way (a road to a flag), a blow (a fist), a thorn, Call (a horn), a tip (a finger that presses), under the map, no quiet spells (the moon struck out), the dark (a candle), Nale's hay, the third Thunderclast (a hand). The README says how they are tested | `art/pixel/icons` | Somebody who had never seen them matched each to what it means: 130 of 155 right at first, 41 of the 43 hardest at the end. The clock beside a kit was taken for "not ready yet" |

### v2.06 — 2026-12-29 (P2-92: far ground is ground)

The same moment in all three sizes of pixels, side by side, showed it: far off the ground of Braize turned into a black band, thin with the smallest pixels and as high as a wall with the biggest, which a slow computer now gets by itself (v2.03).

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Ground that only goes on away from the eye is no edge and gets no line, at night as by day. What the next pixel's distance would be is worked out from the last one's (along something flat 1 / distance goes in even steps), in place of a rule of thumb that only day had | `pixel_outline.gdshader`, `goes_on` | So flat, one pixel of ground is metres from the next, and the line pass took each for the edge of a stone. Where a wave comes from was the blackest part of the picture |

### v2.05 — 2026-12-29 (P2-91: a Fortress whose nine stones go round it)

Every Fortress stood still and threw stones, and the answer to all of them was to get near. On four roads (The Quiet Field and the free Summoner map, the free Earthshaper map, the middle of Three roads and so The Muster, the right road of Where He Kept the Count) one stands now that throws nothing. Its nine stones go round it, off the ground, and near isn't enough: he has to be in between them, and out again in time. PROPOSAL: all of it, until he has played it.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | The nine go round a boulder that burns, 6.4 m from its middle, 1.8 m of room between two of them. Whoever is in their way is struck (12 from him, 14 from a soldier of his) and thrown off the ring on the side he is on, in or out | `KitWheel`, `kit_wheel_tuning.tres` | Walking in at the right moment is something to learn, and a miss is cheap |
| 2 | For their own people each goes up as they come, so he can walk through with a wave | `lets_through`, `sees_own` | The waves have to get out, and he can use that |
| 3 | Every 6 s with somebody there, the ground says for 1.6 s what comes next. They close **in** (nobody within 5.3 m), if more of his are inside, he counting for three, or they fly **out** (nobody from 5.5 to 11.8 m). 28 from him, 28 from a soldier. Then they stand in the ground for 1.8 s with every eye open | `warns`, `in_reach`, `out_from`, `out_to`, `KitFx.show_wheel` | In or out, one look says which. The one who read it gets to hit |
| 4 | They are its Health, as every Fortress's nine are. With each one gone there is a gap, and the others go faster, from 0.36 to 0.95 rad/s | `slow`, `fast` | It gets easier to get in and harder to stay |
| 5 | **Earthshaper:** a wall in their way keeps them stuck for 5 s, costs the Fortress 45, every eye is open and a hit counts 1.6 times. Then they break it and go the other way, and for 7 s nothing keeps them. A tower the same. **Summoner:** a giant for 3.5 s, for 60 of its Health | `stuck`, `stuck_giant`, `takes`, `free_for` | The things that stop two of the Thunderclasts stop this as well |
| 6 | **Meteor:** thrown into one of them at 14 m/s or more he isn't struck. It costs the Fortress 0.7 of a landing, they turn round, and he flies back. **Plaguebringer:** a shot into one of them counts on the Fortress but doesn't get to an eye, one between two of them does | `knock`, `knock_speed`, `KitRun.ring_hit` | Each kit has its own way in |
| 7 | His army gets out of what is marked, his kits' own thorns see the ring | `KitRun.clear_of_marks` | What goes on by itself has to know it too |
| 8 | Its body is a boulder in three claws with an eye on three sides, 2190 triangles. A stone between the camera and him is cut down to its point | `art/blender/kit_wheel`, `KitRound` | It has to be told from the others from far off, and mustn't be in his way |
| 9 | Its own picture beside its Health, two sounds, three hints (in, out, stuck, twice each and only near it), 13 exchanges | `icons`, `sounds.js`, `KitText.WHEEL`, `bark.round_*` | |
| 10 | Which road has one is the layout's to say | `KitRoad.fort` | His first map stays as it is |
| 11 | The Summoner's giant is made of whoever stands closest together, wherever the rest of his army is; of two such lots the one nearer to him | `SummonKit._closest_lot` | It went by the middle of all of them. With four here and four at the other end of the road the middle was empty, and he was told "Four or more, close together" while he stood beside four |

Of 15 exchanges five new judges (Sonnet) called 4 a machine's, and 7 of 45 by people. The four aren't in; two calls of one line are.

The bot, the same seeds against this one and against the one that throws: The Quiet Field 6 of 7 Held and 6 of 7, the Fortress down after 90 and 92 s, the Well at 43 and 52 % at the end (with 22 and 45 to a soldier it was 5 of 7 and 23 %, so those came down). Three roads with all four kits 3 of 3 each in 427 and 400 s, the free Summoner map 3 of 3 each in 158 and 169 s, Where He Kept the Count 2 of 2 each in 340 and 428 s. The bot stays outside and never gets in between on purpose, so none of this says how good it is to be in there.

### v2.04 — 2026-12-29 (P2-90: a DualSense's light and touchpad)

He plays with a DualSense on the Mac. Two things it has weren't used. PROPOSAL.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Its light has the color of the kit in his hand: orange, green, yellow, pale blue. Meteor's and the Earthshaper's are pulled apart, since a lamp shows both of them as one orange | `KitPad.light_now`, `kit_pad_tuning.tres` (`light_hues`) | He sees which kit he has without looking at the bar |
| 2 | It is low under the map, on his way back, in a pause and while he plays by the mouse. Below 35 % Health it goes down and up. While somebody is about to get into the Well it goes from his color to their red and back | `KitPad.light_now` | What he has to know, once more, off the screen |
| 3 | The Controller page has a row for it, only with a controller that has a light | `PadMenu`, `PadSettings.light` | Some want it off for the battery |
| 4 | A press on the touchpad is the map from above, as Create still is, and that is what hints call it | `setup_input_map.gd`, `KitText.BUTTONS` | It is the biggest button there is, and Create is hard to find by touch |

### v2.03 — 2026-12-29 (P2-89: a Picture page, and a game that helps itself on a slow computer)

Nobody can see here how fast it runs on his Mac, and a player whose computer is too slow had one switch to find. PROPOSAL.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Settings has a Picture page: the window, text and icons, pixels, glow, how much he sees, whether it shakes. Settings itself has the four pages and the mouse, six rows for ten | `PictureMenu`, `SettingsMenu` | Ten rows were too many, and there was no room for pixels |
| 2 | Pixels: small (as before), bigger (0.66 of the lines), big (0.5), or by itself, as it comes. In a window of 1080 lines that is 1080, 540 and 360, whole pixels each time | `PlaySettings.PIXELS`, `KitPlace.set_lines` | It costs a quarter and a ninth to draw, and some will like it better |
| 3 | By itself: while he plays the game looks at how long a picture usually takes, 3 s at a time, not in the first 8 s of a run. Two looks in a row under 42 a second and it goes one step: bigger pixels, big ones, then no glow, haze and dust | `KitSpeed` | One at a time, the one that shows least first |
| 4 | After each step it looks whether a picture takes 7 % less now. If it does, a card says what is different and where to put it back. If it doesn't, the picture isn't what is slow: it goes back, says nothing and leaves it alone | `KitSpeed.helped`, `KitText.PLAINER`, `NO_GLOW` | Nobody should lose the glow for nothing |
| 5 | Pictures that hang for more than 0.2 s don't count. What it did is forgotten when the game closes. What he sets himself always stays | `KitSpeed.HITCH`, `PlaySettings.slower` | A window he moves isn't a slow computer |
| 6 | A bug report says how many lines the picture had and whether the game had gone a step | `KitRun.report_facts` | So it can be told from the outside |

### v2.02 — 2026-12-29 (P2-88: small words he can read)

Pictures out of real fights, one every few seconds, with each kit and at six places. What was hard to read in them:

| # | Change | Where | Why |
|---|---|---|---|
| 1 | His Health, his two ways out and the wave stand on dark plates like his buttons. The kit in his hand has a solid one in its color | `KitHud._backed`, `_build_bottom`, `_build_kits` | Rings, cracks and grass came by right behind "Space", "Shift" and the numbers |
| 2 | On Roshar by day the top of the screen is darker (0.9 for 0.62) and farther down, behind the storm's bar too. The names of the bars are brighter everywhere, the line in the middle has a wider edge | `KitHud.SHADE_DAY`, `SHADE_HIGH_DAY`, `NAME` | The names were gone against a bright sky |
| 3 | One mote is "1 mote", one storm "1 storm", and so on | `KitText.counted` | It said "1 motes" |

### v2.01 — 2026-12-29 (P2-87: music for the four-kit run)

The run had sounds and no music. Now it has seventeen loops on one beat, made by script like the sounds. Theirs count in nines, his in tens. Over them go ten notes, one for each who swore, and nine of those are what he remembers. PROPOSAL: all of it. He hasn't asked for music and hasn't heard it, and it can only be measured here.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | All parts begin together and go on, from one run to the next as well; only how loud each is changes | `KitMusic`, `AudioStreamSynchronized`, `kit_music_tuning.tres` | Nothing has to be cut or faded into anything, whatever he does |
| 2 | Theirs count in nines: the ground always (0.8, on Roshar 0.4), drums from 2 of them within 38 m up to 34, the Thunderclast at 0.3 on its knees and whole on its feet | `ground`, `crowd_*`, `clast_*` | He hears how many there are without looking |
| 3 | His count in tens: a part for each kit he has. The one in his hand at 0.5, up to 1 while he strikes (0.05 for each he breaks, gone after 9 s), there within 0.25 s of a change; the others at 0.22 | `hand_*`, `others`, `heat_*` | It gets fuller with every kit he gets, and a change of kit is heard at once |
| 4 | Ten notes over ten beats: 0.3 while he fights, whole in a quiet spell, 0.8 on the screens before and after | `tune_*`, `beats`, `steps` | A tune for the breaks, out of the way in a fight |
| 5 | At his stations the nine others are his memories, in the order they are told: one told adds its note (louder for its first 16.5 s), one given up falls silent, one that comes back sounds again. The roofs and the rain share one. The tenth is his own and goes only with his name | `notes`, `with`, `his`, `KitMusic.remembered` | Giving a memory up costs something he can hear |
| 6 | Free play, the start screen and Roshar have all ten | `KitMusic.remembered` | Whoever knows the tune hears what is missing later |
| 7 | On the whole way one note goes with each thing he gives up. At his wall there is only his. Their ground comes back as they do, then nothing | `KitMusic.remembered`, `_is_still` | The nine go one by one there too |
| 8 | The stations screen and the two screens about memories show the ten as stones, each as high as its note, lit as it sounds. Not told: a shadow. Given up: broken off. While he looks at a memory he could give up, its note is silent | `MemoryStones`, `KitMusic.suppose` | He hears what it costs before he does it |
| 9 | Less while they talk (0.45), farther off in the pause (0.5, nothing over 900 Hz), muffled under the map with everything else | `talk_share`, `paused_*`, the `Music` bus | Words first |
| 10 | Settings has a Sound page: all of it, the music (7 of 10 as it comes), their voices | `SoundMenu`, `PlaySettings.music` | The Settings page had no room for another row |

Measured with the bot, 80 s each with the same seed: the sounds alone -22.6 dB RMS, the music alone -31.6 dB (-27 in a quiet spell), both -21.7 dB, no sample near the limit.

### v2.00 — 2026-12-29 (P2-86: a third Thunderclast, which comes up out of the ground)

The first one asks how far away he is, the second one where he stands. The third one asks when. At Ninefold Descent and The Unlettered Stair nine fingers of stone stand in a ring round a palm. They go into the ground, come after him, and close round where he is. He can get out, or he can be in there on purpose and break it open. PROPOSAL: all of it, until he has played it.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | It stands shut like a dome until the last Fortress is down. Then it opens like a crown, for 2.6 s at a time, and picks somebody within 28 m, him seven times in ten if he is one of them | `KitGrip`, `kit_grip_tuning.tres` | It has no arm and throws nothing |
| 2 | It goes into the ground (0.6 s) and comes after them at 15 m/s, as nine tips and a ring of 5 m. Nothing can hurt it from above then. After 3.5 s at most, or once it has them, the ring stays for 1.0 s | `sinks`, `pace`, `follows`, `warns`, `KitFx.show_grip` | He sees it come, and can choose where it closes |
| 3 | It comes up and closes in 0.3 s. Whoever is in there is thrown out: 36 Health from him, 60 from a soldier of his, 40 from its own | `closes`, `damage`, `ally_damage`, `own_damage` | The same prices as the second one's |
| 4 | Closed, it is stuck for 2.8 s with every eye open, and a hit counts 1.5 times | `stuck`, `takes` | That is when he hits it |
| 5 | **From below.** He holds `go under` in the ring and is under the map when it closes. When he comes up in the middle of it he breaks it open: 110 times his kit's strength, it lies open for 4.6 s, a hit counts twice, and he goes up out of it | `burst`, `lies_open`, `takes_open`, `KitTaln.rose_from` | The way under the map was only ever a way out. Every kit has it |
| 6 | **From above.** Meteor, landing in the middle at 14 m/s or more while it closes or up to 0.9 s later, opens it as well, for twice what the landing would do | `palm_speed`, `palm_after`, `palm` | His own answer, harder to time and worth more |
| 7 | Something hard in the ring keeps it shut for 4.2 s: a wall of the Earthshaper's (90 to it), a pillar (which comes down on it), the Summoner's giant. The Earthshaper he has put away puts a wall into the ring behind him by himself | `stuck_met`, `wall_damage`, `KitHabit.wall_for` | The same things stop it that stop the second one |
| 8 | It never goes under high ground, nor more than 36 m from where it lay, and goes back there when nobody is near. For the Well it goes 12 m of its road at a time | `from_home`, `dash`, `waits_walking` | It can't close somewhere he can't see |
| 9 | What the second and the third do has one shape now: wait, say where, do it, be stuck | `KitHabit`, `run.habit` | A fourth needs only what it does |
| 10 | Four sounds, its own icon, three hints (one each time), 30 exchanges | `sounds.js`, `icons`, `KitText.HABITS`, `bark.hand_*` | Told once on the screen, then by Toa'uma |

The 30 exchanges are what was left of 51 after two rounds with thirteen new judges (Sonnet). In the first 15 of 24 on their sheets were called a machine's, and 10 of 72 by people; the second, with 15 rewritten, 6 of 15 against 5 of 45. The 19 least doubted went in. The other 11 are calls of one line, too short for a judge to say anything about.

The bot with slow hands, half a second late out of every ring, three seeds each at Ninefold Descent and The Unlettered Stair: 6 of 6 Held in 174 to 423 s against this one, 6 of 6 in 210 to 467 s against the first one at the same places. Of its 87 rings 5 closed round him, 29 on a wall or the giant, and 52 on nothing. The bot that goes under the map on purpose broke it open 7 times in two runs at the Stair, Held after 296 and 430 s.

### v1.99 — 2026-12-29 (P2-85: a second Thunderclast, which runs)

On every map the same Thunderclast stood at the end and threw stones. At The Parting, The Muster and on Three roads another one lies there now: four legs, low, as wide as the lane it runs down. It asks for the other half of what he can do: where he stands counts, more than how far away he is. PROPOSAL: all of it, until he has played it.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | It lies at the end of the roads until the last Fortress is down, like the first one. Then it picks somebody within 26 m, every 2.4 s, him two times in three if he is one of them | `KitCharge`, `kit_charge_tuning.tres` | It has no hands and throws nothing |
| 2 | It marks a lane 5.6 m wide on the ground, 9 m past whoever it is after. For 0.6 s the lane goes with him, then it is set, and 1.0 s later it runs, at 26 m/s | `warns`, `follows`, `KitFx.show_lane` | One look says where to stand, and it can't turn |
| 3 | In the lane it costs him 36 Health and throws him out at the side. A soldier of his takes 60, those of its own 40: he can have it run through a wave | `damage`, `ally_damage`, `own_damage` | It is a danger that he can point |
| 4 | At the end it is stuck: 2.6 s after nothing, 3.2 s after high ground, 4.2 s after something of his. Every eye is open then, and a hit counts 1.5 times | `stuck`, `stuck_ledge`, `stuck_met`, `takes` | That is when he hits it |
| 5 | A pillar or a big stone in its lane stops it, and the pillar comes down on it | `KitPillars` | The stones he hides behind are worth something once more |
| 6 | Each kit has its answer. **Meteor**, thrown at it at 16 m/s or more while it runs at him, stops it for twice what a landing there would do, and flies back the way he came. **Earthshaper's** wall stops it and costs it 90. **Plaguebringer** and whoever is 7 m up are over it. **Summoner's** army gets out of the lane by itself | `head_on`, `wall_damage`, each kit's `help` | A kit on auto has to know it as well: the Earthshaper he has put away puts a wall in its lane, never one between the camera and him |
| 7 | When it gets up it walks a little over half as fast as the first one, and runs 10 m of the road every 8 s, so both come to the Well at about the same time | `walks`, `dash`, `waits_walking` | A new enemy, not a new clock |
| 8 | Which one a run has is the station's to say, or its map's | `KitStation.clast`, `KitMapLayout.clast` | The Shelf and what follows it stay as they are |
| 9 | Six sounds, its own icon, three hints (one each time), 28 exchanges | `sounds.js`, `icons`, `KitText.RAM_*`, `bark.ram*` | Told once on the screen, then by Toa'uma |

The 28 exchanges are what was left of 35 after seven new judges (Sonnet): 7 of 21 on their sheets called a machine's, and 5 of 63 by people. The seven they doubted aren't in.

The bot with slow hands, three seeds each at The Parting, The Muster and on Three roads: 9 of 9 Held in 215 to 397 s against this one, 8 of 9 in 259 to 450 s against the first one at the same places. Of its 131 runs 10 went over him and 102 ended in nothing: the bot steps aside, it lures nobody into a pillar. With good hands 9 of 9 Held.

### v1.98 — 2026-12-29 (P2-84: the four-kit run's own sounds)

The four-kit run still had the lane map's twenty sounds. Enemies broke without one, a blow at him was silent, and the winding-up sound went on after the throw. It has 117 of its own now, made by script (`art/sound/kits`), so none of them is a recording. PROPOSAL: all of it, until he has heard it.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Every ability of the four kits, every kind of blow, death and warning has a sound. Up to seven deaths of one moment are heard, a big one louder | `KitSounds`, `kit_sound_tuning.tres` | What he does has to answer, also when he looks elsewhere |
| 2 | Whatever is his is tuned to one scale (D F G A C). Pillars he flies off and enemies who burst go up a note each time, up to ten. Whatever is theirs lies between those notes | `KitSounds.up`, `art/sound/kits` | A good row can be heard, and so can whose something was |
| 3 | The place, all of them near him, the air past him, the ground he slides on and the wind-up follow what is there in every frame | `KitSounds._follow_beds` | A sound that somebody starts and somebody stops can stay on |
| 4 | Under the map everything above is muffled (620 Hz), and he hears the ground | `under_cutoff`, bus `World` | He knows with his eyes shut that he is down there |
| 5 | An ability that took 3 s or more says when it is back, a press that does nothing says so | `ready_least`, `KitHands.refused` | Until now only the HUD did |
| 6 | The Well is heard whole wherever he stands, and what is there all the time gives way to it | `ducks`, `worth` | In 5 of 8 cases a fight covered it |
| 7 | Taln and Toa'uma have voices without words: a syllable for each of the line on the screen, by its vowel, 5 a second for Taln, 4 for Toa'uma, up at a question. Cut short, they stop | `KitVoices`, Settings: "Their voices" | In a fight he hears that somebody talks, and what it was is there to read |
| 8 | Menus answer: from row to row, a press, the way back, a card with something new | `UiSounds`, `MenuLook` | Before, silence |
| 9 | Each place has its own air: Braize, the dark on the way down, day and night on Roshar | `KitPlaceTuning.sound` | They looked different and sounded alike |

Measured on recordings of the game with a bot playing: −20 to −24 dB on average, peaks at −3 dB, nothing at the limit. Nobody has heard it yet, the one who made it can't.

### v1.97 — 2026-12-29 (P2-83: whatever he holds down lets go)

A new bot, `run_kit_monkey.gd`, plays with every button at random, the menus, the pause and its pages too, with keys or with a controller, on every map, station and run on Roshar and along the whole way. Once a second it asks whether something is stuck: a view, a slow world, a button, Taln himself.

| # | Change | Where | Why |
|---|---|---|---|
| 1 | Meteor winds up while he is still fast from a landing and runs into a stone: he hangs there as ever, the wind-up ends and he is seen from behind | `MeteorKit._stop_winding` | The view stayed on the map, and his aim with it, until he threw himself again |
| 2 | Six short exchanges are new (`more.held`, `way.watch`, `way.deep`, `again.begin`, `parting.begin`, `past.storm`) | `KitTalkText.BOOK` | Judges had called the old ones a machine's |

The book as it stands, 90 pieces by lot before 30 new judges (Sonnet): 17 % of ours called a machine's, and 6 % of what people wrote. The 72 most doubtful or not yet judged once more: 26 % and 18 %. Of 12 exchanges written new for the worst of them the judges called two in three a machine's, so three of those went in and the old ones stay.
