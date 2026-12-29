// Writes every part of the music to game/art/sounds/music/<key>.wav, a loop each.
//   node art/sound/music/src/build.mjs               all of them
//   node art/sound/music/src/build.mjs earth note_4  these alone
// Then let Godot import them: --headless --editor --quit --path game.
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'

const here = path.dirname(fileURLToPath(import.meta.url))
const outDir = process.env.OUT || path.join(here, '../../../../game/art/sounds/music')
for (const file of ['../../lane/src/synth.js', '../../kits/src/sounds.js', 'music.js']) (0, eval)(fs.readFileSync(path.join(here, file), 'utf8'))
const { SR, BEAT, PARTS, make } = globalThis.Music

// Half the rate is enough for all of it; the filter goes round the loop's end.
const TAPS = 63
const low = (() => { const h = new Float64Array(TAPS), m = (TAPS - 1) / 2; let sum = 0; for (let i = 0; i < TAPS; i++) { const x = i - m, s = x === 0 ? 0.46 : Math.sin(Math.PI * 0.46 * x) / (Math.PI * x); h[i] = s * (0.42 - 0.5 * Math.cos(2 * Math.PI * i / (TAPS - 1)) + 0.08 * Math.cos(4 * Math.PI * i / (TAPS - 1))); sum += h[i] } return h.map(v => v / sum) })()
const halve = b => {
	const m = (TAPS - 1) / 2, out = new Float32Array(b.length / 2)
	let lost = 0, all = 0
	for (let i = 0; i < b.length; i++) {
		let y = 0
		for (let j = 0; j < TAPS; j++) y += b[(i + j - m + b.length) % b.length] * low[j]
		if (i % 2 === 0) out[i / 2] = y
		lost += (b[i] - y) ** 2; all += b[i] ** 2
	}
	return [out, Math.sqrt(lost / all)]
}
const wav = (b, rate) => {
	const data = 44 + b.length * 2, w = Buffer.alloc(data + 68)
	w.write('RIFF', 0); w.writeUInt32LE(w.length - 8, 4); w.write('WAVEfmt ', 8)
	w.writeUInt32LE(16, 16); w.writeUInt16LE(1, 20); w.writeUInt16LE(1, 22)
	w.writeUInt32LE(rate, 24); w.writeUInt32LE(rate * 2, 28); w.writeUInt16LE(2, 32); w.writeUInt16LE(16, 34)
	w.write('data', 36); w.writeUInt32LE(b.length * 2, 40)
	b.forEach((v, i) => w.writeInt16LE(Math.round(Math.max(-1, Math.min(1, v)) * 32767), 44 + i * 2))
	w.write('smpl', data); w.writeUInt32LE(60, data + 4)
	w.writeUInt32LE(Math.round(1e9 / rate), data + 16); w.writeUInt32LE(60, data + 20); w.writeUInt32LE(1, data + 36)
	w.writeUInt32LE(0, data + 52); w.writeUInt32LE(b.length - 1, data + 56)
	return w
}

const only = process.argv.slice(2)
for (const key of only) if (!PARTS.some(p => p.key === key)) throw new Error(`There is no part called ${key}`)
fs.mkdirSync(outDir, { recursive: true })
let bytes = 0
for (const { key, beats } of PARTS) {
	if (only.length && !only.includes(key)) continue
	const b = make(key)
	if (b.length !== beats * BEAT) throw new Error(`${key} is ${b.length} samples long, not ${beats} beats`)
	const [half, lost] = halve(b), w = wav(half, SR / 2)
	fs.writeFileSync(path.join(outDir, `${key}.wav`), w)
	bytes += w.length
	console.log(key.padEnd(8), `${(b.length / SR).toFixed(2)} s, ${(lost * 100).toFixed(1)}% above half the rate`)
}
console.log(`${(bytes / 1e6).toFixed(1)} MB`)
