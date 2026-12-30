# Unbroken: Taln on Braize — Art Direction v1.5

*v1.0 approved 2026-09-25; v1.1 is a conformance revision to Narrative Bible v1.0; v1.2 (2026-12-01) renders the 3D world as pixel art; v1.3 (2026-12-26) gives Taln a skin colour and draws everybody on the four-kit run as pixel pictures; v1.4 (2026-12-26) gives friend and enemy on that run a light and a stone each. Live doc: https://claude.ai/code/artifact/a2b626e6-f594-4f80-a75f-ca3a70e59fec — that version is authoritative if the two differ.*

## Purpose & scope

This doc fixes how Unbroken looks: environment, palette, silhouettes, character, VFX, UI and the technical limits on all of them. It builds on Design Doc v1.0 without changing any system in it, and conforms to Narrative Bible v1.0, which governs fiction.

Governing rule: **the environment is quiet so the signals can be loud.** Braize is desaturated and low-contrast; saturated color and bright value are reserved for things the player must read in a dense swarm.

Out of scope: final asset lists (Full Content List, Phase 4), HUD layout (UI/UX wireframes, Phase 3), exact engine settings (Core Systems Spec, Phase 2).

## Visual pillars

| Design pillar | Visual rule | Practical test |
| --- | --- | --- |
| Endurance, not victory | Wear accumulates and only resets on death: Taln's armor and the arena floor degrade as the cycle goes on | A screenshot at minute 30 is distinguishable from minute 2 without the HUD |
| Ground, not sky | Power lives on the ground plane. Stoneward effects deform, crack, raise and settle terrain; nothing of Taln's floats decoratively | Every Stoneward VFX has a ground-contact component |
| Death is a beat | Death and return are a staged, repeatable sequence with fixed timing | Reads the same every time; skippable after first viewing |
| Agony as fuel | Agony is visible on Taln's body, not only in a bar | At 75%+ Agony the player sees it without the HUD |
| Small pool, dense synergy | Every item has one owned color/shape signature; combinations visibly mix signatures | Two combined catalysts identifiable from the effect alone |

Readability (pillar 5) wins conflicts.

## Braize environment

No storms, no color, no life, no sun. Every light on Braize is Invested: magic, hostile, or Taln himself. Nothing ambient, and nothing warm that isn't his.

**Lighting**
- No sun and no directional light. Sky is flat black at all times; horizon fades into same-black fog, so the arena feels bounded without walls.
- **The Well** is the base light layer: Investiture pooled faintly in seams, pits and fractures. Ground is lit from below and inside, never from above; cold, dim, in the environment value range.
- **Taln is a light source.** Agony cracks, the gem's molten facets and the Honorblade cast local light. The screen is brightest where he is; dark closes in behind him.
- Enemy light is hostile light: threat-hue eyes, telegraphs and enemy Voidlight light the ground around them. On the four-kit run it is violet, with red only in their eyes and cracks (v1.4).
- Characters need a rim or emissive edge; rim light comes from the nearest Invested source, not a global key.

**Geometry**
- "Wrong" comes from proportion, not ornament: angles a few degrees off vertical, steps too tall to climb, surfaces too smooth to be natural and too irregular to be built.
- Repetition with drift: near-identical repeated forms (pillars, ridges, pits).
- No vegetation, water or recognisable architecture.
- **Accretion**: some crags were things once; half-legible shapes of what the core pulled in, never nameable.
- **The Nine**: nonagonal plans, ninefold repetitions, groups of nine. The place counts wrong, never explained.

**Hostile, reactive terrain**
- Ground darkens or fractures around Taln over time; stillness is punished visually before mechanically.
- Arena wear persists through a run until the area changes.
- Area variation from ground material, landform and Well pattern, not new palettes. Swarm-dominant areas open and flat; boss-leaning areas enclosed and vertical.

## Palette system

Environment uses a narrow near-neutral range; the signal hues are reserved for gameplay and never appear in environment art. Hex values are final; changes require a revision.

**Environment range**

| Role | Hex | Notes |
| --- | --- | --- |
| Sky / deep shadow | #0B0B0E | Flat, no gradient |
| Ground base | #2A2825 | Neutral ash |
| Ground mid | #5A564F | Faces lit by a nearby Invested source |
| Bone highlight | #A69E8F | Brightest environment value; edges catching Well glow or Taln's light only |
| Well glow | #6F7486 | Pooled Investiture in seams and pits; cold, dim, from below; never a signal |

**Signal hues**

| Signal | Hex | Meaning | Surface quality |
| --- | --- | --- | --- |
| Honor / Herald | #CFE8FF | Honorblade, Herald tree, Investiture pickups; on the four-kit run also his army's light (v1.4) | Clean steady glow; the only "safe" light |
| Stoneward | #8C6A43 → #D9A55B | Stoneward tree; gem's molten facets at rest | Mostly non-emissive; glow only at fracture lines |
| Taln's Voidlight (peakspren) | #6B3FA0 core, #7FE3D6 rim | Voidlight-powered Stoneward skills | Unstable: flicker, inverted glow |
| Ashynite | #9FCB3A | Ashynite tree, afflictions | Bioluminescent, patient; ordered colonies that pool and linger |
| Agony | #E0581F → #FF8A3D | Agony meter, body cracks, Catalyze UI | Ember glowing from inside cracks |
| Enemy threat | #C2185B | Enemy projectiles, telegraphs, hazards, enemy Voidlight; on the four-kit run the next three rows instead | High saturation, hard edges |
| Enemy Voidlight (v1.4) | #A259FF rim, #2B1A4A middle | Their light on the four-kit run: shots, marks on the ground, lamps, bars, the ground's cracks near their stones | Dark in the middle, bright at the rim; a mark on the ground has teeth pointing in |
| Enemy cracks (v1.4) | #F0324A | Their eyes, and what shows between their stones | Small and sharp, never a wide glow |
| Elite (v1.4) | #FFE08A | What only an elite has on it, and its bar | Pale gold, lighter than Taln's ochre |

**Taln's own**

| Role | Hex | Notes |
| --- | --- | --- |
| Skin | #614333 | His face, arms and chest, on nobody else (v1.3). 38% value, inside the environment's range, so his gem, scars and cracks stay brighter than he is |

**Roshar, as he remembers it (v1.5)**

Only on the maps of the past Desolations on the four-kit run (P2-57). Braize is black, cold and lit from below. Roshar is the other way round: daylight from above, color in the ground, things that grow. Warmth still belongs to Taln, because this place is in nobody's head but his. Never on Braize, and no signal: the ground stays under 63% value so that every mark on it reads.

| Role | Hex | Notes |
| --- | --- | --- |
| Sky, high | #54808F | |
| Sky, low, and the light in the air | #C6BB9E | Also what the edge of the map fades into: past it he doesn't remember |
| Rock | #6A574C | In layers, worn round on the side the storms come from |
| Rock in the sun | #A08C78 | |
| Crem | #4E3F38 | What the rain leaves: the foot of everything, houses |
| What grows | #66753F | Far duller than Ashynite |
| Storm | #23262E | |
| Water | #437F7B | |
| Cloth | #86403A | On the people who stand with him |

**Rules**
1. Environment within ~5–45% value; signals above 60%. Grayscale screenshot check: every hazard must read. Value is HSV value (the brightest channel), not grayscale luma: enemy threat #C2185B is 76% value at 39% luma, and passes. The dark middle of enemy Voidlight is below that range; its rim is the signal.
2. Enemy threat is the only magenta-red on screen; no player effect uses it. On the four-kit run the same goes for the red of their cracks (v1.4).
3. Taln's Voidlight and enemy Voidlight are never on screen together in one hue. On the slice and the lane map enemy Voidlight uses threat hue, and Taln's carries the teal rim (Sja-Anat's mark). On the four-kit run violet is the enemy's alone (v1.4); Taln has no Voidlight there, and what his would look like beside theirs is open.
4. Colorblind: threat vs Agony vs Ashynite also differ in shape and motion. On the four-kit run a side also has its own stone, black for the enemy and pale for his army, and its own marks, with teeth or plain (v1.4).
5. Warmth belongs to Taln: Agony ember, Stoneward ochre, the gem's molten facets. No environment or enemy element uses the orange-ochre range. One exception (2026-12-26): an elite wears gold, so that he knows it from the crowd. It is #FFE08A, not his ochre (v1.4).

## Silhouette language

| Tier | Shape language | Scale vs Taln | Read test |
| --- | --- | --- | --- |
| Taln | Wide base, low center of gravity, squared shoulders; planted triangle | 1.0 | Findable in a full swarm within 0.5 s |
| Swarm | Narrow, vertical, spindly or hunched; reaching/crawling limbs | 0.5–0.9 | Reads as texture in groups of 50+ |
| Miniboss | One exaggerated feature per variant; asymmetric | 1.5–2.5 | Type identifiable from footprint alone |
| Breaker | Unique architectural silhouette per breaker | 3.0+ | Recognisable in thumbnail; no shared base shape |

- Invented Fused only; no canon reskins. Family-level shared DNA allowed.
- Invented Fused roster organized in **nine families**, each owning one ground decal shape that is also its telegraph language; the nine shapes are set in the Enemy Design doc.
- **Nine breakers** (called Thunderclasts in the game since 2026-12-26; the name changes, the shapes stay our own) in the rotating cast, named for the pressure they apply. The four-kit run's is a giant of boulders with a mane of splinters, a face like an arrowhead and hands as big as Taln (v1.4). PROPOSAL (2026-12-29, spec v1.99): a second one there, low and wide on four legs, its front a slab with two eyes in it and no face, a third eye behind; and a third (spec v2.00), nine fingers of stone in a ring round a palm with an eye in it, no arm and nothing else, two more eyes on its knuckles.
- **Voidspren read as staff, not wildlife**: uniform, regimented motion. Spindly reaching shapes belong to the Fused swarm.
- Every character gets a rim or emissive edge. Telegraphs are ground-plane decals.

## Taln character art

Functional, heavy, patched, never polished; repaired thousands of times by himself.

- Heavy infantry kit: thick torso/shoulder plates, lighter joints. Weight shows in animation.
- Visible repair history: mismatched plates, bindings, scars; asymmetrical.
- Agony shows as ember cracks through armor and skin, scaling with the meter.
- Aura, scars and armor wear accumulate as he survives and all reset on death; nothing visual carries across deaths or into meta-progression.

| Object | Placement | Visual state |
| --- | --- | --- |
| Peakspren gem | Chest plate or left gauntlet | At rest: the peakspren's molten cracks run through the facets, warm and dim. Used: Voidlight flicker. Erratic pulse as in-cycle risk escalates; pulses with its voice when it speaks. No visual presence outside the gem |
| Ashynite vessel | Hip, strapped and sealed | His grandmother's: ceramic or glass, Ashynite-made, rounded and finished like nothing Rosharan or Braizean. The only object that looks like it came from a living civilization. Faint green seep at seams; brightens when Ashynite skills fire |
| Honorblade | Absent at run start; on the back once acquired | Steady Honor-light edge glow |

Animation: stance over flourish; short, committed, heavy attacks; no spins or flips. Idle is a braced ready stance.

## Tree visual identities

| Axis | Stoneward | Herald | Ashynite |
| --- | --- | --- | --- |
| Material | Stone, dust, metal; matte | Light; clean emissive | Cultured growth: glassy, translucent, bioluminescent |
| Motion | Slam, crack, settle | Linear, precise, instant | Creep, pulse, spread, linger |
| Shape | Angular, faceted, grid-aligned | Lines, arcs, rings | Ordered colonies, radial symmetry, branching veins |
| Ground contact | Always; deforms terrain | Rarely; marks only | Persistent pools and stains |
| Sound cue | Low impact, grinding | High, clear, ringing | Wet, hissing, breathing |
| Emotional read | Endurance, weight | Duty, discipline | A bargain; medical, patient, tended |

Ashynite is never body horror for its own sake: effects look cultivated and kept, like specimens.

Peakspren Voidlight belongs to the Stoneward tree: Voidlight-powered Stoneward skills keep Stoneward material, motion and ground contact, but fracture glow renders in Voidlight (dark core, teal rim) with flicker and glitch-frames. Honorblade-powered Stoneward skills use steady ochre glow.

## VFX language

Priority (lower culls first when busy): 1 enemy telegraphs/projectiles · 2 Taln position/health · 3 Cataclysms and Welcome the Agony prompt · 4 Taln abilities · 5 Investiture pickups · 6 hit feedback, death bursts, ambient.

| Agony | Visual |
| --- | --- |
| 0–24% | None |
| 25–49% | Faint ember seams at joints |
| 50–74% | Cracks spread; slow pulse |
| 75–99% | Bright cracks, heat shimmer, shed embers |
| 100% | Full-body ember glow; Agony-hue edge vignette; world desaturates further |

- Each catalyst owns one signature in its tree's material/shape; combined Cataclysms layer signatures.
- Accept "Welcome the Agony": short consistent charge-up. Decline: brief inward pull of ember.
- Cataclysms may not hide enemy telegraphs for more than a moment.
- Death: time slows, cracks flare, Taln breaks into ash along crack lines, screen drains to black. Return: ash reassembles, cracks close, scars and wear reset, one breath, control resumes. Fixed timing, skippable after first viewing.

## UI/HUD visual direction

- Material: flat dark stone or worn metal at low opacity; no gradients, glass or bevels.
- Type: one condensed heavy display face; one plain sans for numbers/body.
- Iconography: original glyph set, one silhouette per item, tree frames (faceted / ring / organic). No canon Stormlight glyphs.
- Color: HUD uses world signal hues only; Investiture in Honor hue.
- Catalyze UI: hold-and-click on the catalyst icon, which fills with Agony hue; cost as notches on the 100% meter.
- Between-run screen framed as Taln's memory.
- Agony-visions and Herald memories: 2D illustrated panels; flat shapes, hard shadows, environment palette plus one signal hue per panel; original Herald depictions. Sja-Anat only ever in reflection (gem facet, wet stone, blade flat).

## Technical art constraints

Flat-shaded low poly, flat-color materials (color + roughness, no texture maps on models; the 2D pixel layer below is the only exception); detail from faceted edges catching local Invested light.

**Rendered as pixels (v1.2).** The 3D world is drawn as pixel art: low-poly, flat-colored models rendered small and scaled up whole, with a hand-drawn 2D pixel layer on top.

- The world renders at a low internal resolution (around 360 lines; the exact number belongs to the Core Systems Spec) and is scaled up by a whole-number factor with nearest-neighbour sampling, so every pixel is a crisp square.
- Outlines come from depth and normals: silhouettes in sky black, crease highlights in bone only where an Invested light reaches.
- Light falls off in a few hard steps, with ordered dithering at the band edges at internal-pixel scale. Well seams and emissive signals are not stepped, so they keep reading.
- The camera snaps to the pixel grid so still geometry never crawls. Orthographic or perspective projection is chosen in look-dev.
- **The 2D pixel layer**: VFX flipbooks, telegraph and stain decals, pickups, icons and the Agony-vision panels are pixel art in the same palette, drawn at the internal pixel scale. Texture maps are allowed only in this layer.
- **Figures as pictures (v1.3, the four-kit run)**: Taln, the enemies and his army are still low-poly, flat-colored models, but nobody sees the mesh. The game draws a small picture of the figure from 32 sides at 3 cm a pixel and shows that, lit like the ground it stands on. The pictures are made while playing, so there are no texture files.
- **Effects in the map's squares (v1.4, the four-kit run)**: chips, sparks, spikes, shots, beams, rings and trails are cut into the same 3 cm squares as the stone and the figures, in a few flat shades with a dark line. Nothing is a smooth shape over the picture.
- The HUD stays at native resolution for now (provisional until the UI/UX wireframes).

| Asset | Triangle target (provisional) | Notes |
| --- | --- | --- |
| Swarm enemy | ≤ 1,500 | Instanced; shared material; shader animation |
| Miniboss | ≤ 10,000 | Skeletal |
| Breaker | ≤ 30,000 | One on screen |
| Taln | ≤ 20,000 | Highest animation fidelity |
| Arena module | Modular kit | Material swaps across areas |

- Swarm via MultiMesh instancing with shader animation.
- Telegraphs and stains via decals/projected shaders.
- One shared swarm rig; minibosses may have unique rigs.
- No directional light: emissive materials plus a small set of dynamic local lights; per-frame light budget lives in the Core Systems Spec.

## IP boundary

All visual assets original. No reproduction or tracing of covers, interior art, chapter icons, glyphs, maps or licensed art; no canon Fused types or official character designs. Canon art on reference boards for tone only.

## Reference board (16)

- Environment: Giorgio de Chirico (illogical shadows from off-frame sources, empty architecture; not his daylight); Zdzisław Beksiński (doomsday ruins); Fumito Ueda / Shadow of the Colossus (design by subtraction); Death's Door (low-poly mood via lighting).
- Taln: Dendra panoply; lorica segmentata; Mike Mignola (blocky shadow shapes, mass).
- Enemies: H. R. Giger (Fused carapace only, never Ashynite); Scorn (breakers as structures, accreted terrain); Beksiński figures (spindly swarm); Shadow of the Colossus (creature-as-landmark breakers).
- VFX/UI/panels: Hades (per-source color coding; Hades II overload as counter-lesson); Megabonk (low-poly swarm readability); Death's Door death screen; Mignola covers (Agony-vision panels); Ernst Haeckel, Kunstformen der Natur (Ashynite register: ordered, curated, specimen-like).

## Decisions log

| Version | Question | Decision |
| --- | --- | --- |
| v1.5 | The Well's body (2026-12-30, **proposed, not ruled**) | Nine stones round the pool, in three kinds told apart by shape alone: leaning slabs, horns, stumps of columns (`art/blender/kit_well`, spec v2.54). `ground_mid`, darker than the ground, with `honor` in a split down the inside and over the top. One goes dark for each ninth of the Well that is gone, so this light says something. `well_glow` in seams and pits still doesn't |
| v1.5 | What hangs under the map (2026-12-30, **proposed, not ruled**) | Seen only from under the ice: nine roots of black stone with red splits under each Fortress and under the Thunderclast on its knees, nine long strands in `honor` under the Well (`art/blender/kit_roots`, spec v2.26). They go down into black, with nothing below them |
| v1.5 | Each map of Braize its own (2026-12-30, **proposed, not ruled**) | Ten places told apart by ground, landform and pattern, with no new color: how the ground is cracked, what its pillars are, where ash lies, and one big ruin far behind each (`art/blender/kit_lands`, spec v2.10) in `ground_mid` with `bone` edges and nine lights in `well_glow`. The lights are cold and dim and never a signal, as that role says |
| v1.5 | Roshar by day (2026-12-29, **proposed, not ruled**) | Jamison: "Would be interesting to have that juxtaposition between Roshar and Rayse" (read as Braize). Three runs of the four-kit game in older Desolations (four since P2-62, five since P2-74): sun, shadows, colored ground, cloth. Taln himself is unscarred there, in whole plate and a cloak (`taln_before`). This goes against rule 5 and against "no sun" on those three maps only; `past_on` takes them all away |
| v1.5 | A second Thunderclast's body (2026-12-29, **proposed, not ruled**) | Four legs, low and as wide as its lane, splinters on its back, a slab for a front (`art/blender/kit_ram`, spec v1.99). The same black stone with violet and red. Our own shape |
| v1.5 | A third Thunderclast's body (2026-12-29, **proposed, not ruled**) | Nine fingers of three stones each round a palm (`art/blender/kit_hand`, spec v2.00): it stands open like a crown, goes into the ground until only nine tips are out, closes to a fist and lies open when he has broken it. The same black stone with violet and red. Nine for what Braize counts by. Our own shape |
| v1.5 | A Fortress whose stones go round it (2026-12-29, **proposed, not ruled**) | A round boulder that burns inside, held up by three claws over a pit, an eye on three sides, and nine pointed stones round it that touch the ground nowhere (`art/blender/kit_wheel`, spec v2.05). The same black stone with violet and red. Nine for what Braize counts by. Our own shape |
| v1.5 | The Fortresses' bodies (2026-12-29, **proposed, not ruled**) | A split column with an eye and nine stones round it, which fall one by one as its Health goes (`art/blender/kit_fort`, spec v1.78). Black stone with violet and red, as ruled for v1.4. Our own shape |
| v1.4 | Whose light is whose (2026-12-26) | Jamison: "Distinguishing between friendly and enemy colors would be good". Picked from a page with both colors tried: "Violet, heavy Thunderclast". On the four-kit run the enemy is black stone with violet light, dark in the middle, and red in eyes and cracks; his army is pale stone with Honor's white-blue. Changes rules 2 and 3. The slice and the lane map keep magenta-red |
| v1.4 | The Thunderclast's body (2026-12-26) | The same pick: the heavy one of 10 m, over a lean one of 12 m. It kneels like a heap of rock until the last Fortress is down. No picture or model of anybody else's is in it |
| v1.4 | Map, figures and effects in one style (2026-12-26) | Jamison: "a slight bit more merging in graphics style between map/sprite/effect". Effects are drawn in the map's 3 cm squares |
| v1.4 | Gold on elites, against rule 5 (2026-12-26) | Jamison, asked about it: "That sounds good". Elites only. #FFE08A, so it isn't Taln's ochre |
| v1.3 | Taln's head and skin (2026-12-26) | Jamison: "Bareheaded is good". Skin is a new role of his own, #614333 (ruled 2026-12-26: "Merge, skin as it is") |
| v1.3 | How figures become pixels (2026-12-26) | Jamison: "Sprites, 3 cm a pixel, 32 sides, smooth poses, map in pixels" |
| v1.3 | The enemies' bodies (2026-12-26) | Jamison: "Empty". A shell with nobody in it: carapace plates around red light. Invented for Braize; no canon Fused type |
| v1.2 | What rule 1's "value" measures (2026-12-02) | HSV value (the brightest channel), not grayscale luma. Enemy threat #C2185B stays as listed: 76% value, 39% luma |
| v1.2 | Meld of 3D and pixel art (2026-12-01) | 3D rendered as pixels: low internal resolution, whole-number upscale, outlines, stepped and dithered light, grid-snapped camera. A 2D pixel layer (VFX, decals, pickups, icons, vision panels) is the only place texture maps are allowed; models stay flat-colored |
| v1.1 | Light on Braize | No sun, no directional light; every light Invested: the Well, Taln, hostile sources. Warmth belongs to Taln |
| v1.1 | Nine-centricity | Structural: nine-based geometry, nine Fused families and decal shapes, nine breakers |
| v1.1 | Ashynite vessel | His grandmother's; only object from a living civilization |
| v1.1 | Ashynite tone | Medical, patient, tended; never body horror for its own sake |
| v1.1 | Sja-Anat depiction | Reflection only |
| v1.0 | Stylization | Flat-shaded low poly, no texture maps |
| v1.0 | Peakspren Voidlight | Part of the Stoneward tree |
| v1.0 | Peakspren presence | Voice-only, in the gem |
| v1.0 | Appearance progression | Accumulates while surviving, resets on death |
| v1.0 | Agony-visions | 2D illustrated panels |
| v1.0 | Signal hexes | Locked; v1.1 replaced Sun with Well glow |
