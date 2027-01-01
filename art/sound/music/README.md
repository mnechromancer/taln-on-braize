# The four-kit run's music (P2-87)

17 loops, all made by arithmetic in `src/music.js` with the sounds' tools (`../lane/src/synth.js`, `../kits/src/sounds.js`):
no recordings, no packages. The same file runs in Node and in a page.

```
node art/sound/music/src/build.mjs               all of them, to game/art/sounds/music/<key>.wav
node art/sound/music/src/build.mjs earth note_4  these alone
```

Then let Godot import them: `--headless --editor --quit --path game`.

- One beat for all of it: 24256 samples of 44100 a second (0.55 s). Every loop is a whole number of beats, and what rings
  past its end is folded onto its beginning (`ring`), so all of them can begin together and go on for as long as it takes.
- Theirs count in nines (4 times 9, or 2), his in tens (4 times 10, over D, C, F and G). They come together every ninety beats.
- His notes are the sounds' D F G A C. The Thunderclast's hum stands between them (E flat, sinking to D).
- The ten notes are ten loops of ten beats with one note each (`TUNE`): D F G A G F D C A D. The first nine end on A, only the
  tenth comes home. The game knows where each stands from `beats` and `steps` in `kit_music_tuning.tres`: change both.
- Every part comes out about as loud as the others (the notes softer, since ten sound together). `levels` in that tuning is the mix.
- Mono, 16 bit, 22.05 kHz, loop points in the file. The width comes from the `Music` bus's reverb.

| Key | Whose | What | When |
| --- | --- | --- | --- |
| `ground` | theirs | A low note that never ends, struck stone on 1 and 6 of nine | Always, less on Roshar |
| `crowd` | theirs | Hide and bone, 3 3 4 3 2 3 halves of a beat | The more of them are near him |
| `clast` | theirs | A large thing hums, two blows | The Thunderclast is up, a little of it while it kneels |
| `meteor` | his | Big skins with a note in them, iron once in ten | In his hand in front, else under it |
| `plague` | his | Dry strings, uneven, a drop here and there | The same |
| `earth` | his | Bars of stone, two at a time | The same |
| `summon` | his | Horns in fifths, clay feet on every beat | The same |
| `note_1` to `note_9` | the nine | A bell and a hum | As far as he remembers (`notes`) |
| `note_10` | his | The same, lower and longer | Always, unless he gives up his name |
