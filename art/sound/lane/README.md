# The lane's sounds (P2-34)

Eighteen sounds for the lane map, three takes of each, all made by arithmetic in `src/synth.js`: no recordings, no
packages. The same file runs in the sound page (https://claude.ai/artifact/XF1umnntEgFBrUfXP8rdnM), where the takes can
be switched while a small lane plays.

```
node art/sound/lane/src/build.mjs                    build what picks.json names
node art/sound/lane/src/build.mjs "Lane sounds: …"   take the line the page copies: update picks.json, build, and print
                                                     the levels to put in lane_sound_tuning.tres (trims, carry)
```

Then let Godot import them: `--headless --editor --quit --path game`.

| Key | When it plays | Takes |
| --- | --- | --- |
| `charge` | He winds up a throw; holds for as long as he does | Rumble; Ratchet; Hum |
| `throw` | The throw | Crack; Grind; Thud |
| `land` | The landing, lower and louder the longer the fall | Slab; Boom; Crunch |
| `hurt` | He is struck | Knock; Crack; Ring |
| `gone` | He goes down | Runs out; Collapse; Held breath |
| `raise` | A setup is raised | Ring; Three stones; Drawn up |
| `shot` | A tower throws | Stone; Snap; Bell |
| `ally` | A construct strikes | Clink; Tap; Chime |
| `broke` | A setup is broken | Rubble; Snap; Groan |
| `fell` | An outpost or the breaker falls | Fall and bell; Long fall; Let go |
| `well` | The Well is hit | Low bell; Crack; Moan |
| `wave` | A wave sets out | Drums; Breath; Horn |
| `strike` | An outpost marks the ground; the blow is 0.7 s in | Rising whine; Hiss, then crack; Breath, then slap |
| `kill` | An enemy dies | Husk; Wet; Cinder |
| `swarm` | Always, louder the more are near (loops) | Skitter; Breathing; Hiss |
| `place` | Always (loops) | Wind; Low hum; Far stone |
| `crack` | A third of the breaker's hold is worn away | Split; Groan; Deep bell |
| `light` | The breaker is gone and the light runs to the Well, 1.6 s in | Rise, then bell; Rush by; Held chord |

- 44.1 kHz, mono, 16 bit. A take always comes out the same: its seed is its name.
- Every take is brought to one loudness, so the levels in `game/data/tuning/lane_sound_tuning.tres` are the mix.
- `charge`, `swarm` and `place` carry their loop points in the file.
- The Art Direction keeps wet, hissing and breathing sounds for the Ashynite tree, so the picks give the swarm none.
