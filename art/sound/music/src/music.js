// The music of the four-kit run, made from arithmetic with the sounds' tools
// (../../lane/src/synth.js and ../../kits/src/sounds.js, loaded first). Runs in the
// page and in Node.
//
// All of it goes on one beat. Theirs counts in nines, his in tens, so the two are
// never in step for long and come together again every ninety beats. Every part is
// a loop of whole beats: they begin together and only their loudness changes.
{
const { SR, seed, loud, tools: lane } = globalThis.Synth
const { TAU, R, N, buf, thump, modes, wash, grains, room, out, hill, STONE, BELL } = lane
const { tone, drops, throat, choir, drag, BAR, CLAY, PLATE } = globalThis.KitSounds.tools
const C2 = 65.41, D2 = 73.42, F2 = 87.31, G2 = 98, A2 = 110, C3 = 130.81, D3 = 146.83, F3 = 174.61, G3 = 196, A3 = 220
const C4 = 261.63, D4 = 293.66, F4 = 349.23, G4 = 392, A4 = 440, C5 = 523.25
// Between his notes: theirs.
const E1 = 77.9, E2 = 155.6

// A beat in samples: 0.55 seconds, and a whole number at half the rate as well.
const BEAT = 24256
const s = beats => beats * BEAT / SR
// A tone that comes round to where it began: a whole number of turns in the loop.
const whole = (f, beats) => Math.round(f * s(beats)) / s(beats)

// What rings past the end is heard at the beginning, and so is its room.
const ring = (b, beats, wet = 0, size = 1) => {
  const n = beats * BEAT, one = new Float32Array(n)
  for (let i = 0; i < b.length; i++) one[i % n] += b[i]
  if (!wet) return one
  const two = new Float32Array(n * 2); two.set(one); two.set(one, n)
  return room(two, wet, size).slice(n)
}
const part = (beats, tail = 4) => buf(s(beats + tail))
// A skin drum with a note in it.
const skin = (b, f, { at, dec = .3, amp = 1, slap = .25 }) => {
  thump(b, { at, f0: f * 1.7, f1: f, drop: .028, dec, amp, att: .002 })
  return slap ? wash(b, { at, len: .035, f: u => 1500 - 900 * u, q: .7, kind: 'lp', e: out(1.6), amp: amp * slap }) : b
}
// A dry string: it is bright for a moment only.
const string = (b, f, { at, dec = .5, amp = 1 }) => modes(b, [1, 2, 3, 4, 5, 6].map(k => [f * k * (1 + .0006 * k * k), [1, .55, .42, .2, .16, .08][k - 1], dec / (.6 + .55 * k)]), { at, amp, att: .0016 })
// A horn made of something's horn: a note that is pushed.
const horn = (b, f, { at, len, amp = 1 }) => { for (const d of [-.0022, .0026]) tone(b, { at, len, f: u => f * (1 + d) * (1 - .03 * Math.exp(-u * 22)) * (1 + .0025 * Math.sin(TAU * 4.6 * u * len)), e: u => Math.min(1, u / .12) ** .8 * Math.min(1, (1 - u) / .3), amp: amp * .5, h: [1, .62, .5, .26, .16, .08, .04] }); return b }

// --- theirs, in nines --------------------------------------------------------------

// Under everything: one low note that never ends, and struck stone on the first and
// the sixth of nine.
const ground = () => {
  const beats = 36, b = part(beats, 5), n = beats * BEAT
  const low = [[D2, .3, 1], [D2, .2, 3], [A2, .2, 5], [D3, .2, 7], [D3 * 1.004, .17, 4], [A3, .08, 3], [F3 * .985, .06, 5], [D4 * .998, .03, 2]].map(([f, a, w]) => [TAU * whole(f, beats) / SR, a, TAU * w / n, R() * TAU])
  for (let i = 0; i < n; i++) { let x = 0; for (const [w, a, slow, p] of low) x += Math.sin(w * i + p) * a * (.62 + .38 * Math.sin(slow * i + p * 2)); b[i] += x * .42 }
  for (let bar = 0; bar < 4; bar++) {
    const at = s(bar * 9)
    modes(thump(b, { at, f0: 96, f1: 49, drop: .05, dec: .5, amp: 1.15 }), STONE(D3), { at, amp: .4 })
    if (bar !== 2) modes(thump(b, { at: at + s(5), f0: 88, f1: 46, drop: .05, dec: .38, amp: .8 }), STONE(A3), { at: at + s(5), amp: .26 })
    if (bar === 3) thump(b, { at: at + s(7.5), f0: 84, f1: 46, drop: .05, dec: .22, amp: .45 })
  }
  return ring(b, beats, .3, 1.5)
}
// The more of them there are: bone and hide, three and three and four and three and
// two and three halves of a beat.
const crowd = () => {
  const beats = 36, b = part(beats, 3), strong = [0, 3, 6, 10, 13, 15]
  for (let bar = 0; bar < 4; bar++) for (let i = 0; i < 18; i++) {
    const at = s(bar * 9 + i / 2) + (i ? N() * .004 : 0), k = strong.indexOf(i)
    if (k >= 0) { skin(b, k === 0 ? 92 : [104, 118, 97, 126, 112][k - 1], { at, dec: .12, amp: (k ? .74 : 1) * (.94 + .1 * R()), slap: .5 }); if (k % 2 === 0) modes(b, PLATE(E2 * 3.2, .05), { at, amp: .1 }) }
    else if (R() < .55 + bar * .1) { modes(b, [[690 + 260 * R(), .5, .016], [1430 + 300 * R(), .3, .01]], { at, amp: .3 + .16 * R(), att: .0005 }); thump(b, { at, f0: 210, f1: 150, drop: .01, dec: .03, amp: .16 }) }
    if (bar === 3 && i > 14) modes(b, [[760 + 60 * i, .5, .015]], { at: at + s(.25), amp: .34, att: .0005 })
  }
  return ring(b, beats, .16)
}
// The Thunderclast is up: something large hums a note that sinks, and two blows.
const clast = () => {
  const beats = 18, b = part(beats, 4)
  for (let bar = 0; bar < 2; bar++) {
    const at = s(bar * 9)
    throat(b, { at, len: s(8.6), f: u => E1 * (1 - .058 * Math.min(1, u * 1.5) ** 2), v: 'u', w: bar ? 'a' : 'o', e: hill(.22, 1.1), amp: .8, breath: .04, rough: .02, q: 4 })
    throat(b, { at: at + .03, len: s(8.6), f: u => E1 * 1.007 * (1 - .058 * Math.min(1, u * 1.5) ** 2), v: 'o', w: 'u', e: hill(.3, 1.1), amp: .6, breath: .04, rough: .02, q: 4 })
    for (const [k, a] of [[0, 1.5], [.5, .8], [5, 1.3], [5.5, .7]]) { thump(b, { at: at + s(k), f0: 118, f1: 38, drop: .05, dec: .34, amp: a }); grains(b, { at: at + s(k), len: .06, rate: () => 260, f: () => 900, spread: .5, dec: .008, e: out(1), amp: .3 * a }) }
    if (bar) for (const [k, a] of [[7, .6], [7.5, .7], [8, .85], [8.5, 1]]) thump(b, { at: at + s(k), f0: 118, f1: 42, drop: .04, dec: .16, amp: a })
  }
  return ring(b, beats, .22, 1.3)
}

// --- his, in tens --------------------------------------------------------------------

// Four tens go over D, C, F and G, all of it from his five notes.
const ROOTS = [D2, C2, F2, G2]

// Meteor: big skins with notes in them, and iron once in ten.
const meteor = () => {
  const beats = 40, b = part(beats), beat = [[0, 0, 1], [1.5, 0, .55], [2, 1, .7], [3, 0, .9], [4.5, 1, .5], [5, 2, .85], [6, 0, .9], [7.5, 1, .55], [8, 2, .75], [9, 1, .6], [9.5, 1, .7]]
  for (let bar = 0; bar < 4; bar++) {
    const notes = [ROOTS[bar], [A2, G2, C3, D3][bar], [D3, C3, F3, G3][bar]], at = s(bar * 10)
    for (const [k, w, a] of beat) skin(b, notes[w], { at: at + s(k), dec: w ? .3 : .42, amp: a, slap: .3 })
    if (bar === 3) for (const [k, w] of [[8.5, 2], [9.25, 0], [9.75, 0]]) skin(b, notes[w], { at: at + s(k), dec: .16, amp: .5 })
    const f = [D4, C4, F4, G4][bar] * 2
    modes(grains(b, { at: at + s(3), len: .02, rate: () => 400, f: () => 2600, spread: .3, dec: .004, e: out(1), amp: .1 }), [[f, .5, .5], [f * 1.006, .4, .42], [f * 2.41, .22, .2], [f * 3.86, .1, .1]], { at: at + s(3), amp: .2 })
  }
  return ring(b, beats, .2, 1.2)
}
// Plaguebringer: dry strings, quick and uneven, with a drop here and there.
const plague = () => {
  const beats = 40, b = part(beats, 3)
  const run = [[D4, F4, A4, G4], [C4, G4, F4, A4], [F4, C5, A4, G4], [G4, D4, F4, C4]], when = [0, .5, 1.5, 2, 3, 3.5, 4, 5.5, 6, 7, 7.5, 8.5, 9]
  for (let bar = 0; bar < 4; bar++) {
    const at = s(bar * 10)
    when.forEach((k, i) => { if (bar % 2 && i === 6) return; const f = run[bar][(i * 3 + (i > 6 ? 1 : 0)) % 4] * (i % 5 === 4 ? .5 : 1); string(b, f, { at: at + s(k) + N() * .006, dec: .42, amp: (i % 4 === 0 ? .8 : .5) * (.9 + .2 * R()) }) })
    string(b, ROOTS[bar] * 2, { at, dec: .9, amp: .6 }); string(b, ROOTS[bar] * 2, { at: at + s(5.5), dec: .7, amp: .42 })
    drops(b, { at: at + s([4.5, 9.4, 2.5, 6.5][bar]), len: .3, rate: () => 14, f: 620, amp: .16 })
  }
  return ring(b, beats, .14, .8)
}
// Earthshaper: bars of stone in fours, slow, two at a time.
const BELOW = new Map([[D4, A3], [F4, C4], [G4, D4], [A4, D4], [C5, G4], [C4, G3]])
const earth = () => {
  const beats = 40, b = part(beats, 5)
  const lines = [[[0, D4], [2, F4], [3, G4], [5, A4], [7, G4], [8, F4]], [[0, G4], [2, F4], [3, D4], [5, C4], [8, D4]], [[0, F4], [2, G4], [3, A4], [5, C5], [7, A4], [8, G4]], [[0, G4], [2, A4], [3, G4], [5, D4], [9, C4]]]
  for (let bar = 0; bar < 4; bar++) {
    const at = s(bar * 10)
    for (const [k, f] of lines[bar]) { modes(b, BAR(f, .75), { at: at + s(k), amp: .62, att: .0025 }); modes(b, BAR(BELOW.get(f), .6), { at: at + s(k) + .018, amp: .2, att: .003 }) }
    for (const k of [0, 5]) modes(thump(b, { at: at + s(k), f0: ROOTS[bar] * 2.2, f1: ROOTS[bar] * 2, drop: .02, dec: .5, amp: .42 }), STONE(ROOTS[bar] * 2), { at: at + s(k), amp: .34 })
    drag(b, { at: at + s(6), len: s(3.6), f: u => 150 + 90 * u, rate: () => 34, e: hill(.8, .8), amp: .1 })
  }
  return ring(b, beats, .26, 1.3)
}
// Summoner: they come up from far off. Horns in fifths, clay feet on every beat.
const summon = () => {
  const beats = 40, b = part(beats, 4)
  for (let bar = 0; bar < 4; bar++) {
    const at = s(bar * 10), low = [D3, C3, F3, G3][bar], high = [A3, G3, C4, D4][bar]
    horn(b, low, { at, len: s(5.6), amp: .34 }); horn(b, high, { at: at + s(1), len: s(4.6), amp: .26 })
    horn(b, [D3, C3, F3, D3][bar], { at: at + s(6), len: s(1.7), amp: .24 }); horn(b, [F3, D3, A3, F3][bar], { at: at + s(8), len: s(1.8), amp: .26 })
    choir(b, [low, high], { at: at + s(.5), len: s(8.5), v: 'm', w: 'o', e: hill(.45, 1), amp: .36 })
    for (let k = 0; k < 10; k++) { const a = k % 5 === 0 ? .5 : k % 2 ? .2 : .3; for (let j = 0; j < 3; j++) modes(b, CLAY(168 + 26 * R(), .035), { at: at + s(k) + R() * .022, amp: a * .5, att: .001 }); thump(b, { at: at + s(k), f0: 120, f1: 74, drop: .02, dec: .06, amp: a * .9 }) }
    for (const k of [4.5, 9.5]) modes(b, CLAY(196, .03), { at: at + s(k), amp: .14 })
  }
  return ring(b, beats, .3, 1.5)
}

// --- the ten notes -----------------------------------------------------------------------

// Ten people, ten notes, ten beats: up from D to A, down past it, and only the last
// one, which is his, comes home. Each is a loop of its own, so any of them can be missing.
const TUNE = [[0, D4], [1, F4], [1.5, G4], [3, A4], [4, G4], [5, F4], [5.5, D4], [7, C4], [8, A3], [9, D4]]
const note = i => {
  const beats = 10, b = part(beats, 4), [k, f] = TUNE[i], his = i === 9, at = s(k), len = his ? s(3.4) : s([1.6, .9, 2.2, 1.7, 1.6, .9, 2.2, 1.7, 1.8][i])
  modes(b, BELL(f, his ? 1 : .62), { at, amp: his ? .5 : .42, att: .004 })
  // A hum under it, a little different for each of them.
  const v = ['o', 'u', 'a', 'o', 'm', 'a', 'o', 'u', 'm', 'o'][i], w = ['m', 'o', 'o', 'u', 'o', 'u', 'm', 'o', 'u', 'm'][i]
  for (const d of [-.003, .0028]) throat(b, { at: at + .02, len, f: u => f / 2 * (1 + d) * (1 + .004 * Math.sin(TAU * (4.3 + i * .13) * u * len)), v, w, e: hill(.28, 1.1), amp: .3, breath: .1, q: 5, open: .6 })
  if (his) { modes(b, STONE(D3), { at, amp: .3 }); thump(b, { at, f0: 90, f1: D2, drop: .03, dec: .5, amp: .4 }) }
  return ring(b, beats, .3, 1.4)
}

// key: [whose, what it is, when it is heard, beats, how it is made]
const LIST = {
  ground: ['foes', 'The ground', 'Always, under everything', 36, ground],
  crowd: ['foes', 'All of them', 'The more there are near him', 36, crowd],
  clast: ['foes', 'The Thunderclast', 'While it is up', 18, clast],
  meteor: ['meteor', 'Meteor', 'Skins with a note in them', 40, meteor],
  plague: ['plague', 'Plaguebringer', 'Dry strings', 40, plague],
  earth: ['earth', 'Earthshaper', 'Bars of stone', 40, earth],
  summon: ['summon', 'Summoner', 'Horns and feet', 40, summon],
}
for (let i = 0; i < 10; i++) LIST[`note_${i + 1}`] = [i === 9 ? 'taln' : 'nine', i === 9 ? 'His note' : `Note ${i + 1}`, i === 9 ? 'The last of ten' : 'One of nine', 10, () => note(i)]
const PARTS = Object.entries(LIST).map(([key, [side, name, when, beats, how]]) => ({ key, side, name, when, beats, how }))
// All of them come out about as loud, with nothing over the top.
const make = key => {
  seed('music.' + key)
  const b = PARTS.find(q => q.key === key).how(), most = b.reduce((a, v) => Math.max(a, Math.abs(v)), 0)
  let sum = 0; for (const v of b) sum += v * v
  const g = Math.min(.9 / most, (key.startsWith('note') ? .06 : .14) / Math.sqrt(sum / b.length))
  return b.map(v => v * g)
}
globalThis.Music = { SR, BEAT, PARTS, TUNE, make }
}
