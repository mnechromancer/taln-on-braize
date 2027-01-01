# The four-kit run's sounds (P2-84)

136 sounds, 255 files, all made by arithmetic in `src/sounds.js` with the lane's tools (`../lane/src/synth.js`):
no recordings, no packages. The same two files run in the page where each can be heard.

```
node art/sound/kits/src/build.mjs            all of them, to game/art/sounds/kits/<key>_<n>.wav
node art/sound/kits/src/build.mjs bank pop   these alone
```

Then let Godot import them: `--headless --editor --quit --path game`.

- Whatever is his is tuned to one scale, D F G A C, so that a good fight sounds together: a pillar he flies off, one
  who bursts, each in a row is a note higher (`KitSounds.up`). Whatever is theirs stands between those notes.
- Every sound is brought to one loudness, so `levels` in `game/data/tuning/kits/kit_sound_tuning.tres` is the mix. A new
  sound needs its level there and somebody who plays it, or `p2_84` says so.
- A sound always comes out the same: its seed is its name and number. Several of one kind take turns.
- Most have nothing up high and are kept at 22.05 kHz, the others at 44.1. Mono, 16 bit, loop points in the file.
- Wet, hissing and breathing sounds are the Ashynite tree's (Art Direction), so only Plaguebringer has them.
- Taln's and Toa'uma's voices are syllables without words, a vowel each: `KitVoices` in the game knows which file has
  which vowel. Change their order here and change it there.

## Taln himself

| Key | What | When | Files |
| --- | --- | --- | --- |
| `step` | A step | He walks | 4 |
| `leap` | A leap | Space | 2 |
| `drop` | A drop | Space in the air | 2 |
| `down` | He comes down | After a leap | 3 |
| `under` | He goes under | Down into the ground | 2 |
| `rise` | He comes up | Out of the ground again | 2 |
| `below` | A blow from under the ground | The left button while he is under | 2 |
| `rush` | Air past him | The faster he goes, the louder | 1 |
| `skid` | He slides | Over the ground on what is left of a throw | 1 |
| `heart` | His heart | While he has little Health left | 1 |
| `hurt` | He is struck | Every time it costs him Health | 3 |
| `plate_off` | A plate comes off him | After so many blows (P2-134) | 2 |
| `gone` | He goes down | His body gives out | 1 |
| `back` | He stands again | At the Well | 1 |
| `notyet` | Not ready | A button pressed too early | 1 |
| `ready` | Ready again | An ability is back | 1 |
| `auto_on` | It goes on by itself | A kit set to auto | 1 |
| `auto_off` | It stops by itself | Auto off | 1 |

## Meteor

| Key | What | When | Files |
| --- | --- | --- | --- |
| `take_meteor` | Meteor in hand | Key 1 | 1 |
| `fist` | Strike | His fist finds somebody | 3 |
| `swing` | A strike into the air | His fist finds nobody | 3 |
| `wind` | Winding up | While he holds the throw | 1 |
| `throw` | The throw | He throws himself | 2 |
| `bank` | Off a stone | Each one in a row a note higher | 3 |
| `caught` | Caught on a stone | The world slows down | 1 |
| `land` | The landing | Lower and louder the faster he was | 3 |
| `comet` | His stone out of the sky | Meteor on auto | 2 |
| `cairn` | A cairn | Three stones set on each other | 1 |
| `shatter` | The cairn bursts | He bounced off it | 2 |
| `bowl` | Straight through them | Faster than a run | 3 |

## Plaguebringer

| Key | What | When | Files |
| --- | --- | --- | --- |
| `take_plague` | Plaguebringer in hand | Key 2 | 1 |
| `thorn` | Thorn | The left button | 4 |
| `sight` | Looking down the thorn | The right button | 1 |
| `drawn` | Drawn all the way | Now it goes farther and deeper | 1 |
| `stuck` | A thorn goes in | He falls ill | 3 |
| `eye` | In the eye | A thorn in the eye | 2 |
| `pop` | One bursts | Each in a row a note higher | 4 |
| `burst` | Burst | He lets all of them burst | 1 |
| `lob` | Spores thrown | Out of his hand | 1 |
| `spores` | Spores open | Where they came down | 2 |
| `husk` | His husk bursts | What he left behind when he leapt | 1 |

## Earthshaper

| Key | What | When | Files |
| --- | --- | --- | --- |
| `take_earth` | Earthshaper in hand | Key 3 | 1 |
| `spikes` | Spikes | Four, one after the other | 3 |
| `wall` | A wall comes up | The right button | 2 |
| `push` | He pushes it | The wall slides | 1 |
| `slam` | It meets something | A pushed wall stops | 2 |
| `chunk` | A block breaks | They got through | 3 |
| `sink` | A wall goes back down | Its stone comes back to him | 1 |
| `tower` | A tower comes up | Out of a seam | 1 |
| `tower_fell` | A tower falls | One of his is gone | 1 |
| `tower_walk` | A tower gets up and walks | He sent it somewhere | 1 |
| `cannon` | A tower throws | Every second or so | 3 |
| `pound` | A tower pounds the ground | On whoever is beside it | 2 |
| `toll` | A tower tolls | Whoever hears it goes slower | 1 |
| `thud` | A stone of his lands | From a tower or a sling | 3 |

## Summoner

| Key | What | When | Files |
| --- | --- | --- | --- |
| `take_summon` | Summoner in hand | Key 4 | 1 |
| `bolt` | Bolt | The left button | 3 |
| `told` | He tells them where | The right button | 2 |
| `call` | He calls them back | All of them | 1 |
| `getup` | A soldier gets up | Out of whoever fell | 3 |
| `clink` | Soldiers strike | Small and often | 5 |
| `sling` | A sling lets go | From behind the shields | 3 |
| `bull` | A bull sets off | It stamps, then runs | 1 |
| `ram` | A bull runs into something | It stops there | 2 |
| `giant` | The giant gets up | Out of all who are there | 1 |
| `stomp` | The giant stamps | On whoever is there | 3 |
| `clay` | A soldier breaks | One of his is gone | 3 |

## Two kits at once

| Key | What | When | Files |
| --- | --- | --- | --- |
| `pair` | Two kits work together | A pair of his | 1 |

## Those who come

| Key | What | When | Files |
| --- | --- | --- | --- |
| `dies` | One of them breaks | The more at once, the fuller | 5 |
| `dies_big` | A big one breaks | Brutes and those like them | 2 |
| `wave` | A wave sets out | From the far end | 1 |
| `hurl` | A stone is thrown at him | From a Fortress or a slinger | 2 |
| `lands` | Their stone lands | Beside him, if he moved | 3 |
| `marks` | The ground is marked | It comes down in the circle when this ends | 1 |
| `slams` | The Thunderclast strikes the ground | In the marked circle | 2 |
| `plate` | It comes off a plate | This does nothing to it | 3 |
| `unplate` | The plate breaks | Now it hurts | 1 |
| `fuse` | The lamplighter burns | Get away from it | 1 |
| `boom` | It goes up | Everybody near it, theirs too | 2 |
| `crouches` | The Duelist crouches | It is about to leap | 1 |
| `leaps` | It leaps | At him, or out of the way | 2 |
| `comes_down` | It comes down | Its blade is stuck now | 1 |
| `shuts` | The Student shuts itself | It has learned one of his kits | 1 |
| `opens` | It opens again | He can hurt it with everything | 1 |
| `kneels` | The Porter kneels | It is about to let some out | 1 |
| `tips` | It tips over | He struck it hard enough | 1 |
| `elite_fell` | An elite falls | The one with the gold on it | 1 |
| `stride` | The Thunderclast walks | Each step | 3 |
| `roars` | The Thunderclast gets up | And again, lower, when it walks for the Well | 1 |
| `scrapes` | It scrapes the ground | The one that runs, before it does | 3 |
| `runs` | It runs | Down the lane that was marked | 1 |
| `gallops` | Its feet | While it runs | 3 |
| `digs_in` | Its front goes into the ground | At the end of a lane: now it is stuck | 2 |
| `rams` | It runs into something | A wall of his, a pillar, high ground, or him | 2 |
| `runs_over` | It runs him over | He stood in the lane | 2 |
| `sinks` | It goes into the ground | The one with nine fingers: they go down one after the other | 2 |
| `burrows` | It comes under the ground | While its ring goes after him | 3 |
| `grabs` | It comes up and closes | Nine fingers, and then the fist | 2 |
| `breaks_open` | He breaks it open | Up through the middle of it, or down into its palm | 1 |
| `kneeling` | It goes down on its knees | On the pass, with every third of its Health | 1 |
| `loosens` | One of the nine comes loose | Look up | 2 |
| `ninth` | It comes down | On whoever stood there | 2 |
| `fort_fell` | A Fortress falls | All nine are down | 1 |
| `clast_fell` | The Thunderclast falls | All of it | 1 |
| `eye_opens` | An eye opens | A mark for a thorn | 1 |

## The Well, the map, the run

| Key | What | When | Files |
| --- | --- | --- | --- |
| `well` | The Well is hit | The one he must not miss | 1 |
| `warns` | They are at the Well | Go back | 1 |
| `cracks` | A pillar breaks | He was fast enough | 2 |
| `topples` | It comes down | On whoever stood there | 2 |
| `grows` | It grows again | Later | 1 |
| `gate` | The gate moves | The other way is open now | 1 |
| `gift` | He gets something new | A kit or an ability | 1 |
| `stronger` | A kit hits harder | He has it already | 1 |
| `held` | It is Held | The end of a run | 1 |
| `closed` | It is Closed | The other end of a run | 1 |
| `chisel` | He makes his mark | On his wall | 3 |

## Always there (loops)

| Key | What | When | Files |
| --- | --- | --- | --- |
| `braize` | Braize | Under everything | 1 |
| `dark` | The dark | On the way down | 1 |
| `day` | Roshar by day | Open air, grass | 1 |
| `night` | Roshar by night | Something small in the grass | 1 |
| `below_all` | Under the map | While he is down there | 1 |
| `swarm` | All of them | Louder the more there are near him | 1 |

## Voices

| Key | What | When | Files |
| --- | --- | --- | --- |
| `uma` | Toa'uma | A syllable for each of his words | 8 |
| `taln` | Taln | The same, for him | 8 |
| `other` | Somebody else | Whoever else speaks | 8 |

## Menus

| Key | What | When | Files |
| --- | --- | --- | --- |
| `ui_move` | From row to row | Arrow keys, the stick, the mouse | 1 |
| `ui_press` | A row pressed | It is taken | 1 |
| `ui_back` | Back | Out of a page | 1 |
| `ui_card` | Something new to read | A card comes up | 1 |
