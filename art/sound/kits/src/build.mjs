// Writes every sound of the four-kit run to game/art/sounds/kits/<key>_<n>.wav.
//   node art/sound/kits/src/build.mjs           all of them
//   node art/sound/kits/src/build.mjs bank pop  these alone
// Then let Godot import them: --headless --editor --quit --path game.
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'

const here = path.dirname(fileURLToPath(import.meta.url))
const outDir = process.env.OUT || path.join(here, '../../../../game/art/sounds/kits')
for (const file of ['../../lane/src/synth.js', 'sounds.js']) (0, eval)(fs.readFileSync(path.join(here, file), 'utf8'))
const { SR, SOUNDS, make } = globalThis.KitSounds
// A quiet end that nobody hears is left out of the file.
const SILENT = 0.0012
// How much of the winding up is folded over itself so that its end loops.
const FOLD = 0.5

const hold = (b, from) => {
	const n = Math.round(FOLD * SR), end = b.length - n, start = Math.round(from * SR), out = b.slice(0, end)
	for (let i = 0; i < n; i++) {
		const u = i / n, at = end - n + i
		out[at] = b[at] * Math.cos(u * Math.PI / 2) + b[start - n + i] * Math.sin(u * Math.PI / 2)
	}
	return [out, start]
}

const cut = b => {
	let end = b.length
	while (end > SR * 0.05 && Math.abs(b[end - 1]) < SILENT) end--
	const out = b.slice(0, end), n = Math.min(Math.round(0.01 * SR), end)
	for (let i = 0; i < n; i++) out[end - 1 - i] *= i / n
	return out
}

// Most of them have nothing up high: those are kept at half the rate.
const WEAK = 0.03
const TAPS = 63
const low = (() => { const h = new Float64Array(TAPS), m = (TAPS - 1) / 2; let sum = 0; for (let i = 0; i < TAPS; i++) { const x = i - m, s = x === 0 ? 0.46 : Math.sin(Math.PI * 0.46 * x) / (Math.PI * x); h[i] = s * (0.42 - 0.5 * Math.cos(2 * Math.PI * i / (TAPS - 1)) + 0.08 * Math.cos(4 * Math.PI * i / (TAPS - 1))); sum += h[i] } return h.map(v => v / sum) })()
const halve = (b, loops) => {
	const m = (TAPS - 1) / 2, smooth = new Float32Array(b.length)
	let lost = 0, all = 0
	for (let i = 0; i < b.length; i++) {
		let y = 0
		for (let j = 0; j < TAPS; j++) { let k = i + j - m; if (loops) k = (k + b.length) % b.length; if (k >= 0 && k < b.length) y += b[k] * low[j] }
		smooth[i] = y; lost += (b[i] - y) ** 2; all += b[i] ** 2
	}
	return Math.sqrt(lost / all) < WEAK ? smooth.filter((_, i) => i % 2 === 0) : null
}

const wav = (b, loop, rate) => {
	const data = 44 + b.length * 2, w = Buffer.alloc(data + (loop === null ? 0 : 68))
	w.write('RIFF', 0); w.writeUInt32LE(w.length - 8, 4); w.write('WAVEfmt ', 8)
	w.writeUInt32LE(16, 16); w.writeUInt16LE(1, 20); w.writeUInt16LE(1, 22)
	w.writeUInt32LE(rate, 24); w.writeUInt32LE(rate * 2, 28); w.writeUInt16LE(2, 32); w.writeUInt16LE(16, 34)
	w.write('data', 36); w.writeUInt32LE(b.length * 2, 40)
	b.forEach((v, i) => w.writeInt16LE(Math.round(Math.max(-1, Math.min(1, v)) * 32767), 44 + i * 2))
	if (loop !== null) {
		w.write('smpl', data); w.writeUInt32LE(60, data + 4)
		w.writeUInt32LE(Math.round(1e9 / rate), data + 16); w.writeUInt32LE(60, data + 20); w.writeUInt32LE(1, data + 36)
		w.writeUInt32LE(loop, data + 52); w.writeUInt32LE(b.length - 1, data + 56)
	}
	return w
}

const only = process.argv.slice(2)
for (const key of only) if (!SOUNDS.some(s => s.key === key)) throw new Error(`There is no sound called ${key}`)
fs.mkdirSync(outDir, { recursive: true })
let bytes = 0, files = 0, halved = 0
for (const { key, many, loop } of SOUNDS) {
	if (only.length && !only.includes(key)) continue
	for (let i = 0; i < many; i++) {
		let b = make(key, i), at = loop ?? null
		if (at > 0) [b, at] = hold(b, at)
		else if (at === null) b = cut(b)
		const half = at > 0 ? null : halve(b, at === 0)
		const w = wav(half ?? b, at, half ? SR / 2 : SR)
		halved += half ? 1 : 0
		fs.writeFileSync(path.join(outDir, `${key}_${i + 1}.wav`), w)
		bytes += w.length; files++
	}
}
console.log(`${files} files, ${(bytes / 1e6).toFixed(1)} MB, ${halved} of them at half the rate`)
