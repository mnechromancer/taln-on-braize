# Unbroken: Taln on Braize — Design Doc v2.1 (DRAFT, not ruled)

*Drafted 2026-12-02 from the look-dev playtest. Nothing here is in force: `design-doc.md` v2.0 and the Core Systems Spec stay authoritative until the project owner rules on the items in §8. This draft proposes one shared loop for every Aspect, a simpler economy, and a new job for Toa'uma.*

---

## 1. Why

The 2026-12-02 playtest verdict, in the owner's words: the Draw "feels kinda stupid", none of the kits "are really playing right", and the loop doesn't make sense or flow between kits.

The diagnosis this draft works from:

- **The fun that exists is one shape.** Meteor's landing, a Cataclysm, a commander kill: the crowd gathers, the player does one thing, and a chunk of the crowd is gone at once. Cause and effect are immediate and visible.
- **The parts that aren't fun are management with invisible results.** Strain, noise, side-effect rolls and Notice packs are real but unseen or delayed.
- **Investiture does two jobs.** It pays for Surges and for levels, so pressing a button costs a level. Bot baseline (P2-21): Earthshaper spent 660 on Surges against 36 on levels. The Draw exists to patch this, and plays as a free top-up.
- **Only some kits have a release.** Meteor has the landing. Plaguebringer's is slow. Earthshaper builds and waits. Doomhunter's kill doesn't visibly change the crowd.
- **The kits are four separate games.** Each has its own camera mode (P2-17) and its own meaning for each button, so a hybrid run can't feel fluid.

## 2. The shared loop: gather, then break

Every Aspect plays the same beat at its own tempo:

1. **Gather.** The swarm closes in. The kit shapes where it gathers.
2. **Break.** One deliberate act destroys what gathered. It pays more the more enemies it catches.
3. **Collect and move.** The break's Investiture drops where it happened. Braize answers; the player moves on.

The swarm is the fuel for every kit (today that is only said of Plaguebringer). A bigger crowd is a bigger threat and a bigger payoff, which is the tension the whole game runs on.

| Aspect | Gather | Break | Tempo |
|---|---|---|---|
| **Earthshaper** | Walls, towers and the Warden pull the crowd onto ground he chose | He brings the stone down: structures collapse on what is attacking them | Slow build, big break |
| **Meteor** | The crowd chases him; he picks where it bunches | The landing | Fast, chained |
| **Doomhunter** | A commander holds a crowd together around it | The kill: the commander's crowd collapses with it | A hunt, one big break per target |
| **Plaguebringer** | He seeds the crowd and lets it spread while he stays unseen | The bloom: every infected enemy goes at once, on his call | Longest wait, widest break |

Proposed rules for a break:

- It is always a **deliberate press** with an instant, visible result.
- Its payoff **scales with enemies caught** (damage, reach or income; per kit).
- Its Investiture **drops on the spot**, so the reward is seen next to the act.

## 3. One input grammar

The three skill buttons mean the same kind of thing in every kit:

| Role | What it does | Earthshaper | Meteor | Doomhunter | Plaguebringer |
|---|---|---|---|---|---|
| **Set** | Puts something on the ground that shapes the gather | Bulwark, Sentinel, Warden | (a pad or pillar to launch from) | (a mark or lure) | Culture, Spore Burst |
| **Move** | The kit's way across the map | (open) | Heave | Lunge | Fade |
| **Break** | Releases the payoff | Collapse | Impact (the landing) | The kill | Bloom |

Every pool skill and bargain is tagged with a role. A skill taken from another kit fills a role the player already knows, which is what makes hybrids fluid: a wall (Set) funnels a crowd that a landing (Break) destroys.

Cells marked "(…)" are gaps in today's kits, to be filled only if the Meteor proof (§7) holds.

## 4. Economy

- **Surges cost a cooldown, not Investiture.** Buttons are for pressing.
- **Investiture is for levels only** (and Consolidates). One resource, one job.
- **The Draw is cut.** Its income job is gone, and its risk moves to the overcharge (§5).
- **Breaks are the main income.** Kills from a break drop their motes together where it landed.

The pace target (about 9 Invest presses per 10 minutes, spec v1.10 #15) and `income_scale` would need retuning after this; the bots can measure it.

## 5. Toa'uma: the overcharge

Today the spren's gamble sits on a top-up button and its costs are invisible. Proposed:

- **Hold a Surge to overcharge it.** Voidlight goes through the cast: a bigger version (the side-effect table already has an Overcharge at ×2).
- **Strain comes only from overcharges**, so it is always the player's own choice. It shows on Taln's gem, brighter and less stable as it climbs.
- **The consequences are announced where they happen**: the noise as a ring on the ground, a side effect named as Toa'uma's, a Notice pack arriving as "Toa'uma was heard".
- **The Honorblade** (spec §5.1), when found, lets him overcharge without Strain for that cycle. That gives Sja-Anat's advice a payoff.

This keeps the Narrative Bible's bargain: the spren is the second-choice tool, used when he must.

## 6. What stays, and what else changes

Stays as it is: Agony and Welcome/Bank, Cataclysms, Bearer of Agonies, the Return, the persistent map, regions, breakers and gates, Awareness, commanders, bargains, the meta curve, the pillars.

Also proposed:

- **One camera behaviour, framed per Aspect.** The per-Aspect camera modes (free cursor, lock, follower, observer) become framing and aim aids on one shared rig, so a hybrid run never switches control schemes. To be decided with the perspective-or-orthographic question the playtest reopened.
- **Earthshaper's Fracture.** If the player collapses his own structures, Braize's Fracture may no longer be needed as the "move on" push. Open.

## 7. How to prove it

1. **Meteor first, in the grey box**, since it is closest: Surges on cooldown, no Draw, overcharge on hold, break income dropping on the spot. Playtest. If gather-then-break isn't fun there, this draft is wrong and stops here.
2. If it holds: give Earthshaper its Collapse, Doomhunter its crowd collapse, Plaguebringer its Bloom, one at a time, each with its own playtest.
3. Then the role tags, the shared camera and the retuned pace.
4. Art resumes after the kits play right.

## 8. Rulings needed

| # | Question | Proposed |
|---|---|---|
| 1 | Is gather-then-break the shared loop? | Yes |
| 2 | Do Surges stop costing Investiture? | Yes: cooldown only |
| 3 | Is the Draw cut? | Yes |
| 4 | Does Toa'uma become the overcharge, with Strain only from it? | Yes |
| 5 | Do the three buttons take fixed roles (Set, Move, Break)? | Yes |
| 6 | One camera behaviour for every Aspect? | Yes; projection decided separately |
| 7 | Prove it on Meteor before touching the other kits? | Yes |
| 8 | Does the art pass pause until the kits play right? | Yes |

Items 1–5 change design intent in Design Doc v2.0 §3, §5 and §10 and in the spec's §2.3 (the Draw), §5 (Strain) and its Surge costs. Once ruled, they go into Design Doc v2.1 and a new spec revision batch.
