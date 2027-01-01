// Every sound on the lane, made from arithmetic: no recordings. Runs in the page
// and in Node, where wav.mjs writes the same samples as files for the game.
{
const SR = 44100, TAU = Math.PI * 2
let sd = 1
const R = () => (sd = sd * 48271 % 2147483647) / 2147483647, N = () => R() * 2 - 1, mix = (a, b, f) => a + (b - a) * f
const buf = s => new Float32Array(Math.ceil(s * SR))

// A tone that falls from f0 to f1 and dies away: weight. Its second and third
// partials are what a laptop or a phone can play of it.
const thump = (b, { at = 0, f0 = 120, f1 = 45, drop = .05, dec = .25, amp = 1, att = .003 }) => {
  let ph = 0
  for (let i = Math.round(at * SR), n = 0; i < b.length; i++, n++) {
    const t = n / SR; ph += TAU * (f1 + (f0 - f1) * Math.exp(-t / drop)) / SR
    const e = Math.min(1, t / att) * Math.exp(-t / dec); if (t > att && e < 2e-4) break
    b[i] += (Math.sin(ph) + .42 * Math.sin(2 * ph + .4) + .26 * Math.sin(3 * ph + 1)) * e * amp
  }
  return b
}
// A struck thing: partials of [hertz, loudness, seconds to die away].
const modes = (b, list, { at = 0, amp = 1, att = .001, bend = 0 } = {}) => {
  for (const [f, a, d] of list) {
    let ph = R() * TAU
    for (let i = Math.round(at * SR), n = 0; i < b.length; i++, n++) {
      const t = n / SR, e = Math.min(1, t / att) * Math.exp(-t / d); if (t > att && e < 2e-4) break
      ph += TAU * f * (1 + bend * Math.exp(-t / .03)) / SR; b[i] += Math.sin(ph) * e * a * amp
    }
  }
  return b
}
// Noise through a filter whose middle moves: f, q and e are functions of 0 to 1.
const wash = (b, { at = 0, len, f, q = 1, e, amp = 1, kind = 'bp', src = N }) => {
  let z1 = 0, z2 = 0; const n = Math.round(len * SR), s = Math.round(at * SR)
  for (let i = 0; i < n && s + i < b.length; i++) {
    const u = i / n, g = Math.tan(Math.PI * Math.min(f(u), SR * .45) / SR), k = 1 / q, a1 = 1 / (1 + g * (g + k)), v0 = src(i / SR), v3 = v0 - z2, v1 = a1 * z1 + g * a1 * v3, v2 = z2 + g * a1 * z1 + g * g * a1 * v3
    z1 = 2 * v1 - z1; z2 = 2 * v2 - z2
    b[s + i] += (kind === 'bp' ? v1 * k : kind === 'lp' ? v2 : v0 - k * v1 - v2) * e(u) * amp
  }
  return b
}
// Many small knocks, rate a second: gravel, crackle, a slab dragged over stone.
const grains = (b, { at = 0, len, rate, f, spread = .4, dec = .01, e = () => 1, amp = 1 }) => {
  let t = 0
  while (t < len) {
    const u = t / len; t += -Math.log(1 - R() * .999) / Math.max(rate(u), .5); if (t >= len) break
    const v = Math.min(.999, t / len), h = f(v) * Math.exp(N() * spread), a = (.35 + .65 * R()) * e(v) * amp
    modes(b, [[h, a, dec * (.6 + R() * .8)], [h * 1.73, a * .5, dec * .5], [h * 2.61, a * .3, dec * .35]], { at: at + t, att: .0004 })
  }
  return b
}
// The open ground giving a little back.
const room = (b, wet = .16, size = 1, damp = .45) => {
  const out = new Float32Array(b.length)
  for (const ms of [31.7, 38.9, 43.1, 49.3]) { const d = Math.round(ms * size * SR / 1000), l = new Float32Array(d); let lp = 0; for (let i = 0, j = 0; i < b.length; i++, j = (j + 1) % d) { const y = l[j]; lp += (y - lp) * (1 - damp); l[j] = b[i] + lp * .72; out[i] += y * .25 } }
  for (const ms of [5.3, 1.9]) { const d = Math.round(ms * SR / 1000), l = new Float32Array(d); for (let i = 0, j = 0; i < b.length; i++, j = (j + 1) % d) { const y = l[j], x = out[i] + y * .6; l[j] = x; out[i] = y - x * .6 } }
  for (let i = 0; i < b.length; i++) b[i] += out[i] * wet
  return b
}
// How loud it sounds, roughly: the loudest twentieth of a second, low notes counted less.
const loud = b => {
  let lp = 0, m = 0, sum = 0; const w = Math.round(.05 * SR), a = 1 - Math.exp(-TAU * 180 / SR), sq = new Float32Array(b.length)
  for (let i = 0; i < b.length; i++) { lp += (b[i] - lp) * a; const h = b[i] - lp * .75; sq[i] = h * h; sum += sq[i]; if (i >= w) sum -= sq[i - w]; m = Math.max(m, sum / Math.min(w, i + 1 < w ? w : w)) }
  return Math.sqrt(m)
}
const finish = (b, { drive = 1, level = .16, tail = .03, loop = 0 } = {}) => {
  let x1 = 0, y1 = 0, pk = 0
  for (let i = 0; i < b.length; i++) { const y = b[i] - x1 + .9965 * y1; x1 = b[i]; y1 = y; b[i] = y; pk = Math.max(pk, Math.abs(y)) }
  for (let i = 0; i < b.length; i++) b[i] = Math.tanh(b[i] / pk * 1.4 * drive)
  if (loop) { // The end runs into the beginning.
    const n = Math.round(loop * SR), m = b.length - n, o = b.slice(0, m); for (let i = 0; i < n; i++) { const u = i / n; o[i] = b[i] * Math.sin(u * Math.PI / 2) + b[m + i] * Math.cos(u * Math.PI / 2) } b = o
  }
  const g = level / Math.max(loud(b), 1e-6); pk = 0; for (let i = 0; i < b.length; i++) pk = Math.max(pk, Math.abs(b[i] * g))
  const h = pk > .97 ? g * .97 / pk : g, n = Math.round(tail * SR)
  for (let i = 0; i < b.length; i++) b[i] *= h * (loop ? 1 : Math.min(1, (b.length - 1 - i) / n))
  return b
}
const out = (p = 1) => u => (1 - u) ** p, hill = (c = .5, p = 1) => u => (u < c ? u / c : (1 - u) / (1 - c)) ** p
const STONE = f => [[f, 1, .11], [f * 1.67, .6, .08], [f * 2.41, .45, .055], [f * 3.9, .25, .03]]
const BELL = (f, d) => [[f, 1, d], [f * 1.5, .45, d * .8], [f * 2.02, .5, d * .65], [f * 2.98, .25, d * .4], [f * 4.2, .14, d * .25]]

// key, whose it is, its name, when it plays, its three takes, how loud.
const LIST = [
  ['charge', 0, 'Winding up', 'While he charges a throw', .1, {
    Rumble: () => { let p = 0; const b = wash(buf(3.2), { len: 3.2, f: u => 60 + 260 * u * u, q: .8, kind: 'lp', e: u => .3 + u * 1.4, amp: 3 }); for (let i = 0; i < b.length; i++) { const u = i / b.length; p += TAU * (34 + 44 * u * u) / SR; b[i] += (Math.sin(p) + .6 * Math.sin(2 * p) + .4 * Math.sin(3 * p)) * (.12 + u * .6) } return finish(b, { level: .12, drive: 1.2 }) },
    Ratchet: () => finish(room(grains(wash(buf(3.2), { len: 3.2, f: u => 90 + 140 * u, q: 1.2, e: u => .1 + u * .5, amp: 1.2 }), { len: 3.2, rate: u => 6 + 46 * u * u, f: u => 420 + 800 * u, spread: .16, dec: .016, e: u => .4 + u * .6 })), { level: .12 }),
    Hum: () => { const b = buf(3.2); let p = 0, q = 0, lp = 0; for (let i = 0; i < b.length; i++) { const u = i / b.length, f = 62 + 110 * u ** 1.6; p = (p + f / SR) % 1; q = (q + f * 1.006 / SR) % 1; const x = p + q - 1; lp += (x - lp) * (1 - Math.exp(-TAU * (160 + 900 * u * u) / SR)); b[i] = lp * (.25 + u * .75) } return finish(b, { level: .1 }) } }],
  ['throw', 0, 'The throw', 'The ground lifts him', .17, {
    Crack: () => finish(room(thump(wash(grains(buf(.7), { len: .13, rate: () => 240, f: () => 1500, spread: .45, dec: .009, e: out(1) }), { len: .16, f: u => 1600 - 1300 * u, q: .7, kind: 'lp', e: out(2), amp: .9 }), { f0: 120, f1: 48, drop: .04, dec: .13, amp: 1.5 })), { drive: 1.4 }),
    Grind: () => finish(room(thump(grains(wash(buf(.8), { len: .42, f: u => 190 + 380 * u, q: 1.6, e: hill(.75, .8), amp: 1.8 }), { len: .42, rate: u => 60 + 140 * u, f: u => 260 + 420 * u, spread: .35, dec: .014, e: hill(.8, .7), amp: .7 }), { at: .36, f0: 110, f1: 46, dec: .14, amp: 1.2 })), { drive: 1.3 }),
    Thud: () => finish(room(wash(thump(buf(.8), { f0: 110, f1: 44, drop: .06, dec: .2, amp: 1.4 }), { len: .14, f: () => 520, q: .7, kind: 'lp', e: out(2), amp: 2.4 }), .1), { drive: 1.8 }) }],
  ['land', 0, 'The landing', 'Louder and lower the farther he flew', .26, {
    Slab: () => finish(room(grains(wash(modes(thump(buf(1.7), { f0: 120, f1: 42, drop: .07, dec: .28, amp: 1.5 }), STONE(138), { amp: .9 }), { len: .3, f: u => 2600 * (1 - u) ** 2 + 140, q: .7, kind: 'lp', e: out(2.4), amp: 1.7 }), { at: .05, len: 1.1, rate: u => 130 * (1 - u) ** 2 + 5, f: u => 1100 - 500 * u, spread: .6, dec: .012, e: out(1.4), amp: .34 }), .2, 1.2), { drive: 1.7 }),
    Boom: () => finish(room(wash(thump(buf(2.4), { f0: 96, f1: 38, drop: .12, dec: .55, amp: 1.5 }), { len: 1.3, f: u => 900 * (1 - u) ** 2 + 90, q: .7, kind: 'lp', e: out(1.8), amp: 2.4 }), .32, 1.5), { drive: 2.2, tail: .4 }),
    Crunch: () => finish(room(wash(grains(thump(buf(.9), { f0: 150, f1: 58, drop: .03, dec: .12, amp: 1.5 }), { len: .26, rate: u => 620 * (1 - u) + 40, f: () => 950, spread: .5, dec: .01, e: out(1.2), amp: .5 }), { len: .2, f: u => 1500 - 900 * u, q: .8, e: out(2), amp: 1.3 }), .1), { drive: 1.6 }) }],
  ['hurt', 0, 'He is struck', 'So you know it when it happens', .2, {
    Knock: () => finish(room(modes(thump(buf(.5), { f0: 210, f1: 95, drop: .02, dec: .09, amp: 1.5 }), STONE(310), { amp: .5 }), .08), { drive: 1.4 }),
    Crack: () => finish(room(thump(grains(buf(.45), { len: .07, rate: () => 420, f: () => 2300, spread: .3, dec: .007, e: out(.8) }), { f0: 170, f1: 80, dec: .07, amp: 1 }), .08), { drive: 1.3 }),
    Ring: () => finish(modes(thump(buf(.8), { f0: 180, f1: 85, dec: .07 }), [[466, .7, .2], [659, .5, .16], [932, .3, .1]], { amp: .7, bend: .05 }), { drive: 1.2 }) }],
  ['gone', 0, 'He goes down', 'His body gives out, then he forms again at the Well', .24, {
    'Runs out': () => { const b = wash(buf(2.4), { len: 1.7, f: u => 1500 * (1 - u) ** 2 + 120, q: 1.1, e: out(1.5), amp: 1.6 }); let p = 0; for (let i = 0; i < 1.9 * SR; i++) { const u = i / (1.9 * SR); p += TAU * (196 - 118 * Math.min(1, u * 1.25) ** .8) / SR; b[i] += (Math.sin(p) + .5 * Math.sin(2 * p) + .25 * Math.sin(3 * p)) * Math.min(1, u * 40) * (1 - u) ** 1.3 * .8 } return finish(room(thump(b, { f0: 130, f1: 52, dec: .16, amp: 1.2 }), .3, 1.4), { drive: 1.2, tail: .4 }) },
    Collapse: () => { const b = grains(buf(1.7), { at: .1, len: 1.1, rate: u => 150 * (1 - u) + 4, f: u => 620 - 300 * u, spread: .6, dec: .015, e: out(1.2), amp: .6 });[0, .17, .31].forEach((at, i) => { thump(b, { at, f0: 150 - i * 20, f1: 50, dec: .13 + i * .03, amp: 1.1 + i * .2 }); modes(b, STONE(230 - i * 40), { at, amp: .5 }) }); return finish(room(b, .2, 1.2), { drive: 1.4 }) },
    'Held breath': () => { const b = wash(buf(1.9), { len: .62, f: u => 260 + 900 * u * u, q: 1.6, e: u => u ** 2.2, amp: 2.6 }); thump(b, { at: .62, f0: 100, f1: 46, drop: .09, dec: .4, amp: 1.1 }); return finish(room(b, .34, 1.5), { drive: 1.3, tail: .4 }) } }],
  ['raise', 1, 'Something is built', 'A tower, a wall or a mending stone goes up', .18, {
    'Three stones': () => { const b = buf(1.1); [[0, 190], [.13, 240], [.27, 310]].forEach(([at, f], i) => { modes(b, STONE(f), { at, amp: .8 + i * .15 }); thump(b, { at, f0: 130, f1: 60, dec: .07, amp: .8 + i * .3 }) }); return finish(room(b), { drive: 1.2 }) },
    Ring: () => finish(room(modes(modes(thump(buf(2), { f0: 120, f1: 60, dec: .08, amp: .8 }), BELL(523, .8), { amp: .55, att: .004 }), BELL(784, .7), { at: .09, amp: .4, att: .004 }), .25), { tail: .3 }),
    'Drawn up': () => finish(room(modes(thump(grains(wash(buf(1.3), { len: .62, f: u => 180 + 520 * u, q: 2, e: hill(.85, .8), amp: 1.6 }), { len: .62, rate: u => 40 + 120 * u, f: u => 320 + 520 * u, spread: .25, dec: .013, e: hill(.9, .6), amp: .7 }), { at: .6, f0: 130, f1: 55, dec: .12, amp: 1.5 }), STONE(260), { at: .6, amp: .8 })), { drive: 1.2 }) }],
  ['shot', 1, 'A tower throws', 'Every second or so for each tower', .1, {
    Stone: () => finish(room(wash(modes(buf(.4), STONE(430), { amp: .9 }), { len: .16, f: u => 700 + 1500 * u, q: 1.4, e: hill(.3), amp: .9 }), .1)),
    Snap: () => finish(room(modes(wash(buf(.3), { len: .035, f: () => 3200, q: .8, e: out(2), amp: 1.4 }), [[720, .6, .03], [1310, .4, .02]]), .12)),
    Bell: () => finish(room(modes(buf(.8), [[880, 1, .2], [1332, .5, .14], [2230, .3, .08]], { att: .002 }), .2), { tail: .1 }) }],
  ['ally', 1, 'Constructs strike', 'Small and often', .055, {
    Clink: () => finish(modes(buf(.3), [[1760, .7, .07], [2650, .5, .05], [3970, .3, .03]])),
    Tap: () => finish(modes(wash(buf(.2), { len: .012, f: () => 2400, q: .7, e: out(1), amp: .8 }), [[610, .9, .035], [985, .5, .025], [1720, .25, .015]])),
    Chime: () => finish(modes(buf(.6), [[1046, .8, .2], [1571, .4, .14], [2093, .2, .09]], { att: .003 }), { tail: .08 }) }],
  ['broke', 1, 'Something you built falls', 'One of yours is gone', .22, {
    Rubble: () => { const b = grains(buf(1.6), { len: 1.3, rate: u => 210 * (1 - u) ** 2 + 6, f: u => 700 - 300 * u, spread: .6, dec: .018, e: out(1.1), amp: .7 });[0, .12, .2, .37, .55].forEach((at, i) => { thump(b, { at, f0: 130 - i * 8, f1: 52, dec: .09, amp: 1.2 - i * .15 }); modes(b, STONE(170 + R() * 120), { at, amp: .5 }) }); return finish(room(b, .2), { drive: 1.4 }) },
    Snap: () => { const b = grains(buf(1.1), { len: .08, rate: () => 520, f: () => 1900, spread: .4, dec: .009, e: out(.8) });[.22, .34, .52].forEach((at, i) => modes(b, STONE(340 - i * 60), { at, amp: .5 - i * .1 })); return finish(room(thump(b, { f0: 160, f1: 60, dec: .12, amp: 1.3 }), .16), { drive: 1.3 }) },
    Groan: () => { const b = buf(1.5); let p = 0, lp = 0; for (let i = 0; i < .75 * SR; i++) { const u = i / (.75 * SR); p = (p + (150 - 80 * u + 6 * Math.sin(i / SR * 41)) / SR) % 1; lp += (p * 2 - 1 - lp) * .05; b[i] += lp * hill(.4)(u) * 1.4 } return finish(room(grains(thump(b, { at: .7, f0: 120, f1: 42, dec: .22, amp: 1.7 }), { at: .7, len: .6, rate: u => 130 * (1 - u), f: () => 520, spread: .5, dec: .014, e: out(1), amp: .5 }), .2), { drive: 1.3 }) } }],
  ['fell', 1, 'An outpost falls', 'One of theirs is gone. The breaker too', .27, {
    'Fall and bell': () => { const b = grains(buf(3.2), { len: 1.5, rate: u => 260 * (1 - u) ** 2 + 5, f: u => 620 - 280 * u, spread: .65, dec: .02, e: out(1), amp: .7 });[0, .16, .3, .52].forEach((at, i) => thump(b, { at, f0: 125 - i * 9, f1: 46, dec: .16, amp: 1.4 - i * .18 })); modes(modes(b, BELL(392, 1.1), { at: .5, amp: .5, att: .004 }), BELL(588, .9), { at: .74, amp: .36, att: .004 }); return finish(room(b, .28, 1.3), { drive: 1.4, tail: .5 }) },
    'Long fall': () => { const b = grains(buf(3), { len: 2.3, rate: u => 40 + 330 * hill(.3)(u), f: u => 560 - 330 * u, spread: .7, dec: .024, e: u => hill(.28, .8)(u), amp: .8 });[.35, .55, .7, .95, 1.3].forEach((at, i) => { thump(b, { at, f0: 115 - i * 8, f1: 42, dec: .2, amp: 1.5 - i * .2 }); modes(b, STONE(120 + R() * 70), { at, amp: .5 }) }); return finish(room(b, .32, 1.5), { drive: 1.6, tail: .4 }) },
    'Let go': () => { const b = thump(buf(2.6), { f0: 120, f1: 44, drop: .08, dec: .35, amp: 1.5 }); for (let j = 0; j < 5; j++) { const w = 420 + R() * 380; wash(b, { at: .06 + R() * .1, len: 1.7 + R() * .4, f: u => w * (1 - u) ** 1.3 * 2.2 + 130, q: 2, e: hill(.08, 1.5), amp: 1 }) } return finish(room(grains(b, { len: .5, rate: u => 260 * (1 - u), f: () => 700, spread: .5, dec: .014, e: out(1.2), amp: .5 }), .34, 1.5), { drive: 1.3, tail: .4 }) } }],
  ['well', 1, 'The Well is hit', 'The one you must not miss', .24, {
    'Low bell': () => finish(room(modes(thump(buf(3), { f0: 120, f1: 60, dec: .1, amp: .6 }), [[196, 1, 1], [197.3, .6, .9], [294, .45, .8], [417, .5, .6], [590, .3, .4], [884, .16, .22]], { att: .003 }), .25), { tail: .6 }),
    Crack: () => finish(room(modes(grains(buf(1.4), { len: .16, rate: u => 420 * (1 - u) + 20, f: () => 3300, spread: .4, dec: .012, e: out(1), amp: .7 }), [[311, .8, .3], [439, .6, .26], [741, .4, .16]]), .25), { tail: .2, drive: 1.2 }),
    Moan: () => { const b = buf(1.8); let p = 0; for (let i = 0; i < b.length; i++) { const t = i / SR, u = t / 1.8; p += TAU * (250 - 95 * Math.min(1, u * 1.6) + 5 * Math.sin(t * 33)) / SR; b[i] = (Math.sin(p) + .4 * Math.sin(2 * p) + .18 * Math.sin(3 * p)) * Math.min(1, t / .05) * (1 - u) ** 1.6 } return finish(room(b, .3), { tail: .3 }) } }],
  ['wave', 2, 'A wave sets out', 'From the far end, every 30 seconds', .19, {
    Breath: () => { const b = buf(3); for (let j = 0; j < 7; j++) { const w = 200 + R() * 260, a = R() * .3; wash(b, { at: a, len: 2.3 + R() * .3, f: u => w * (1 + 2.1 * Math.sin(Math.PI * u ** .7)), q: 2.4, e: hill(.35 + R() * .15, 1.4), amp: 1 }) } return finish(room(b, .4, 1.5), { tail: .4 }) },
    Drums: () => { const b = buf(2.6);[0, .5, .95, 1.33, 1.62, 1.85].forEach((at, i) => { thump(b, { at, f0: 125, f1: 62, drop: .05, dec: .17, amp: .8 + i * .14 }); wash(b, { at, len: .09, f: () => 520, q: .8, kind: 'lp', e: out(2), amp: 1.5 + i * .2 }) }); return finish(room(b, .5, 1.6), { drive: 1.3, tail: .4 }) },
    Horn: () => { const b = buf(3.1); let z = 0; const ph = [0, 0, 0]; for (let i = 0; i < 2.5 * SR; i++) { const u = i / (2.5 * SR), f = 73.4 * (u < .12 ? .94 + .5 * u : 1); let x = 0;[1, 1.004, 1.498].forEach((m, j) => { ph[j] = (ph[j] + f * m / SR) % 1; x += (ph[j] * 2 - 1) * (j === 2 ? .5 : 1) }); z += (x - z) * (1 - Math.exp(-TAU * (130 + 620 * hill(.45)(u)) / SR)); b[i] = z * Math.min(1, u / .08) * Math.min(1, (1 - u) / .35) } return finish(room(b, .5, 1.6), { tail: .4 }) } }],
  ['strike', 2, 'An outpost strikes', 'It winds up for 0.7 seconds, then hits', .15, {
    'Hiss, then crack': () => finish(room(thump(grains(wash(buf(1.3), { len: .7, f: u => 2400 + 4200 * u, q: 1.3, e: u => .1 + u * u * .7, amp: .8 }), { at: .7, len: .1, rate: () => 420, f: () => 1700, spread: .4, dec: .01, e: out(1), amp: .9 }), { at: .7, f0: 170, f1: 58, dec: .13, amp: 1.7 })), { drive: 1.2 }),
    'Breath, then slap': () => finish(room(thump(wash(wash(buf(1.2), { len: .68, f: u => 380 + 1100 * u * u, q: 3, e: u => u ** 1.3, amp: 1.5 }), { at: .7, len: .13, f: u => 1700 - 1300 * u, q: .8, kind: 'lp', e: out(1.6), amp: 2 }), { at: .7, f0: 190, f1: 75, dec: .08, amp: 1.2 })), { drive: 1.2 }),
    'Rising whine': () => { const b = buf(1.4); let p = 0; for (let i = 0; i < .7 * SR; i++) { const u = i / (.7 * SR); p += TAU * (260 + 640 * u * u) / SR; b[i] += (Math.sin(p) + .35 * Math.sin(2.01 * p)) * (.08 + .4 * u * u) } return finish(room(modes(thump(b, { at: .7, f0: 180, f1: 60, dec: .1, amp: 1.5 }), [[277, .8, .2], [415, .5, .15], [713, .3, .1]], { at: .7 })), { drive: 1.2 }) } }],
  ['kill', 2, 'An enemy breaks', 'Up to twenty at once under a good landing', .1, {
    Husk: () => finish(room(grains(wash(buf(.3), { len: .05, f: () => 3000, q: .8, e: out(2), amp: .5 }), { len: .085, rate: () => 330, f: () => 2300, spread: .4, dec: .007, e: out(.8) }), .08)),
    Wet: () => finish(room(thump(wash(buf(.32), { len: .15, f: u => 1500 * (1 - u) ** 1.5 + 260 + 420 * u * u, q: 2.6, e: hill(.12, .8), amp: 1.7 }), { f0: 260, f1: 110, drop: .02, dec: .035, amp: .8 }), .08)),
    Cinder: () => finish(room(modes(wash(buf(.42), { len: .3, f: u => 5600 - 3000 * u, q: .9, kind: 'hp', e: out(3), amp: .8 }), [[1240, .5, .012], [2310, .3, .01]]), .08)) }],
  ['swarm', 2, 'The swarm', 'Always there, louder with every enemy on the lane', .06, {
    Breathing: () => { const b = buf(7); for (let j = 0; j < 9; j++) { const w = 300 + R() * 520, per = 1.1 + R() * 1.4, o = R(); wash(b, { len: 7, f: u => w * (1 + .35 * Math.sin(TAU * (u * 7 / per + o))), q: 3, e: u => Math.max(0, Math.sin(TAU * (u * 7 / per + o))) ** 1.6, amp: 1 }) } return finish(b, { loop: 1 }) },
    Hiss: () => { const b = buf(7); for (let j = 0; j < 5; j++) { const w = 1700 + R() * 2200, per = .7 + R() * 1.9, o = R(); wash(b, { len: 7, f: () => w, q: 1.8, e: u => .35 + .65 * Math.sin(TAU * (u * 7 / per + o)) ** 2, amp: 1 }) } return finish(b, { loop: 1 }) },
    Skitter: () => finish(grains(buf(7), { len: 7, rate: u => 62 + 30 * Math.sin(u * 29), f: () => 2900, spread: .35, dec: .004 }), { loop: 1 }) }],
  ['place', 3, 'Braize', 'Under everything', .05, {
    Wind: () => { const b = buf(12); let g = .4, to = .5; const gust = new Float32Array(121).map(() => (to = R(), g += (to - g) * .3, g)); for (const [f, q, a] of [[230, 1.1, 1], [520, 2, .5], [900, 3, .22]]) wash(b, { len: 12, f: u => { const i = u * 119, k = i | 0; return f * (.7 + .8 * mix(gust[k], gust[k + 1], i - k)) }, q, e: u => { const i = u * 119, k = i | 0; return .3 + mix(gust[k], gust[k + 1], i - k) }, amp: a }); return finish(b, { loop: 2 }) },
    'Low hum': () => { const b = wash(buf(12), { len: 12, f: () => 110, q: .8, kind: 'lp', e: () => .5, amp: .8 }); for (let i = 0; i < b.length; i++) { const t = i / SR; b[i] += .5 * Math.sin(TAU * 55 * t) + .4 * Math.sin(TAU * 55.4 * t) + .3 * Math.sin(TAU * 82.6 * t) * (.6 + .4 * Math.sin(t * .9)) + .12 * Math.sin(TAU * 165.3 * t) } return finish(b, { loop: 2 }) },
    'Far stone': () => { const b = wash(buf(12), { len: 12, f: () => 170, q: .8, e: () => .35, amp: 1 }); for (let j = 0; j < 7; j++) grains(b, { at: .6 + j * 1.45 + R(), len: .5 + R() * .5, rate: u => 50 * (1 - u) + 4, f: () => 300 + R() * 300, spread: .4, dec: .02, e: out(1), amp: .16 }); return finish(room(b, .7, 1.7), { loop: 2 }) } }],
  ['storm_far', 3, 'A storm is coming', 'Far off, seconds before it gets there', .2, {
    'Far thunder': () => { const b = wash(buf(4.6), { len: 4.6, f: u => 90 + 130 * u, q: .8, kind: 'lp', e: u => .25 + .75 * u * (1 - u ** 8), amp: 1.6 });[0, .22, .5, .95, 2.3, 2.6].forEach((at, i) => { thump(b, { at, f0: 74 - i * 4, f1: 34, drop: .16, dec: .55, amp: 1.5 - i * .16 }); wash(b, { at, len: .9, f: u => 420 * (1 - u) + 90, q: .7, kind: 'lp', e: out(1.6), amp: 1.1 - i * .12 }) }); return finish(room(b, .3, 1.6, .4), { drive: 1.4, tail: .4 }) } }],
  ['storm', 3, 'The storm', 'While it crosses the map', .3, {
    Wall: () => { const b = buf(7.5); const e = u => (u < .16 ? (u / .16) ** 1.6 : (1 - (u - .16) / .84) ** 1.1); wash(b, { len: 7.5, f: u => 180 + 900 * e(u), q: .6, kind: 'lp', e, amp: 3 }); for (const [w, q, a] of [[310, 3, .9], [540, 4, .6], [820, 5, .35]]) { const p = R(); wash(b, { len: 7.5, f: u => w * (1 + .3 * Math.sin(TAU * (u * 5 + p)) + .5 * e(u)), q, e: u => e(u) * (.6 + .4 * Math.sin(TAU * (u * 9 + p))), amp: a }) } grains(b, { at: .7, len: 4.6, rate: u => 210 * (1 - u) + 12, f: u => 900 - 300 * u, spread: .8, dec: .012, e: out(.9), amp: .5 });[.95, 1.15, 2.4, 3.9].forEach((at, i) => thump(b, { at, f0: 92 - i * 7, f1: 36, drop: .12, dec: .5, amp: 1.7 - i * .3 })); return finish(room(b, .22, 1.4, .4), { drive: 1.7, tail: .8 }) } }],
  ['crack', 1, 'The breaker cracks', 'As each third of its hold is worn away', .24, {
    Split: () => { const b = grains(buf(2), { len: .1, rate: () => 460, f: () => 1500, spread: .45, dec: .011, e: out(.8) }); thump(b, { f0: 140, f1: 44, drop: .05, dec: .3, amp: 1.6 }); modes(b, STONE(118), { amp: .9 }); modes(b, STONE(164), { at: .11, amp: .5 }); grains(b, { at: .12, len: 1.2, rate: u => 90 * (1 - u) ** 2 + 4, f: u => 760 - 340 * u, spread: .6, dec: .015, e: out(1.3), amp: .4 }); return finish(room(b, .28, 1.3), { drive: 1.5, tail: .3 }) },
    Groan: () => { const b = buf(2.2); let p = 0, lp = 0; for (let i = 0; i < 1.1 * SR; i++) { const u = i / (1.1 * SR); p = (p + (92 - 40 * u + 5 * Math.sin(i / SR * 37)) / SR) % 1; lp += (p * 2 - 1 - lp) * .06; b[i] += lp * hill(.35)(u) * 1.5 } grains(b, { len: 1.1, rate: u => 30 + 90 * hill(.4)(u), f: () => 420, spread: .5, dec: .018, e: hill(.4, .8), amp: .5 }); thump(b, { at: .42, f0: 120, f1: 42, dec: .26, amp: 1.5 }); modes(b, STONE(104), { at: .42, amp: .8 }); return finish(room(b, .28, 1.3), { drive: 1.4, tail: .3 }) },
    'Deep bell': () => finish(room(modes(thump(grains(buf(2.8), { len: .12, rate: () => 300, f: () => 1200, spread: .4, dec: .01, e: out(1), amp: .6 }), { f0: 130, f1: 48, drop: .06, dec: .22, amp: 1.4 }), BELL(130.8, 1), { amp: .8, att: .003 }), .3, 1.4), { drive: 1.4, tail: .5 }) }],
  ['light', 1, 'The light down the lane', 'The breaker is gone: it takes 1.6 seconds to reach the Well', .25, {
    'Rise, then bell': () => { const b = wash(buf(4.2), { len: 1.7, f: u => 260 + 2300 * u ** 1.6, q: 1.3, e: hill(.93, 1.5), amp: 1.5 }); const ph = [0, 0, 0]; for (let i = 0; i < 1.62 * SR; i++) { const u = i / (1.62 * SR), f = 98 * 2 ** (u * u); let x = 0;[1, 1.5, 2.004].forEach((m, j) => { ph[j] += TAU * f * m / SR; x += Math.sin(ph[j]) * [1, .6, .5][j] }); b[i] += x * u ** 1.4 * .5 * Math.min(1, (1 - u) * 40) } thump(b, { at: 1.6, f0: 130, f1: 42, drop: .08, dec: .45, amp: 1.6 });[[196, 1.6, .8], [294, 1.4, .5], [392, 1.3, .55], [588, 1, .3]].forEach(([f, d, a]) => modes(b, BELL(f, d), { at: 1.6, amp: a * .7, att: .004 })); return finish(room(b, .36, 1.5), { drive: 1.3, tail: .6 }) },
    'Rush by': () => { const b = buf(3.4); for (let j = 0; j < 4; j++) { const w = 360 + R() * 420; wash(b, { at: R() * .06, len: 2.3, f: u => w * (1 + 3.2 * hill(.55, 1.2)(u)), q: 1.7, e: hill(.6, 1.6), amp: 1 }) } grains(b, { len: 1.6, rate: u => 20 + 170 * u, f: u => 1500 + 900 * u, spread: .5, dec: .008, e: u => u, amp: .35 }); thump(b, { at: 1.6, f0: 110, f1: 40, drop: .1, dec: .5, amp: 1.7 }); return finish(room(b, .36, 1.5), { drive: 1.5, tail: .5 }) },
    'Held chord': () => { const b = buf(4.2), fs = [98, 147, 196, 247, 294], ph = fs.map(() => 0); for (let i = 0; i < 2.9 * SR; i++) { const t = i / SR, up = Math.min(1, t / 1.6) ** 1.8, down = t < 1.6 ? 1 : Math.exp(-(t - 1.6) / .55); fs.forEach((f, j) => { ph[j] += TAU * f * (1 + .003 * Math.sin(TAU * (4.1 + j * .3) * t + j)) / SR; b[i] += (Math.sin(ph[j]) + .4 * Math.sin(2 * ph[j]) + .2 * Math.sin(3 * ph[j])) * up * down * .22 * Math.min(1, Math.max(0, t * 5 - j)) }) } thump(b, { at: 1.6, f0: 120, f1: 42, dec: .4, amp: 1.3 }); return finish(room(b, .4, 1.6), { drive: 1.1, tail: .6 }) } }],
]
const SOUNDS = LIST.map(([key, side, name, when, level, takes]) => ({ key, side, name, when, level, takes: Object.keys(takes), make: takes }))
// The same take always comes out the same: its seed is its name.
const make = (key, take) => { const s = SOUNDS.find(q => q.key === key); sd = [...key + take].reduce((h, c) => (h * 31 + c.charCodeAt(0)) % 2147483647, 7) || 7; return s.make[take]() }
globalThis.Synth = {
  SR, SOUNDS, make, loud,
  // What art/sound/kits builds its own from.
  seed: name => { sd = [...name].reduce((h, c) => (h * 31 + c.charCodeAt(0)) % 2147483647, 7) || 7 },
  tools: { TAU, R, N, mix, buf, thump, modes, wash, grains, room, finish, out, hill, STONE, BELL }
}
}
