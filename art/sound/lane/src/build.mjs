// Writes the picked take of every lane sound to game/art/sounds/lane/<key>.wav.
//   node art/sound/lane/src/build.mjs            builds what picks.json names
//   node art/sound/lane/src/build.mjs "<line>"   takes the line the sound page copies, updates
//                                                picks.json, builds, and prints the levels to
//                                                set in game/data/tuning/lane_sound_tuning.tres
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'

const here = path.dirname(fileURLToPath(import.meta.url))
const picksPath = path.join(here, '../picks.json')
const outDir = path.join(here, '../../../../game/art/sounds/lane')
;(0, eval)(fs.readFileSync(path.join(here, 'synth.js'), 'utf8'))
const { SR, SOUNDS, make } = globalThis.Synth

// Winding up runs on for as long as the throw is held: its last seconds are
// folded over themselves so the end loops. The swarm and the place loop whole.
// Where a sound loops is written into its file, where Godot's import reads it.
const BEDS = ['swarm', 'place']
const HOLD = { charge: { from: 2.2, fold: 0.5 } }

const picks = JSON.parse(fs.readFileSync(picksPath, 'utf8'))
const line = process.argv[2]
if (line) {
	const pasted = {}
	for (const part of line.replace(/^\s*Lane sounds:\s*/i, '').split(';')) {
		const [name, value] = part.split('=').map(s => s?.trim())
		const sound = SOUNDS.find(s => s.name === name)
		if (!sound || !value) continue
		const take = sound.takes.find(t => value === t || value.startsWith(t + ' '))
		if (!take) throw new Error(`${name} has no take called ${value}`)
		picks[sound.key] = take
		pasted[sound.key] = value.slice(take.length).trim()
	}
	if (!Object.keys(pasted).length) throw new Error('No sound of the page is named in that line.')
	fs.writeFileSync(picksPath, JSON.stringify(picks, null, '\t') + '\n')
	for (const [key, level] of Object.entries(pasted)) if (level) console.log(`trim: ${key} ${level}`)
	const reach = line.match(/carries (\d+) m/)
	if (reach) console.log(`carry: ${reach[1]} m`)
}

const hold = (b, { from, fold }) => {
	const n = Math.round(fold * SR), end = b.length - n, start = Math.round(from * SR), out = b.slice(0, end)
	for (let i = 0; i < n; i++) {
		const u = i / n, at = end - n + i
		// The stretch before the end runs into the stretch before the loop's start.
		out[at] = b[at] * Math.cos(u * Math.PI / 2) + b[start - n + i] * Math.sin(u * Math.PI / 2)
	}
	return [out, start]
}

const wav = (b, loop) => {
	const data = 44 + b.length * 2, w = Buffer.alloc(data + (loop === null ? 0 : 68))
	w.write('RIFF', 0); w.writeUInt32LE(w.length - 8, 4); w.write('WAVEfmt ', 8)
	w.writeUInt32LE(16, 16); w.writeUInt16LE(1, 20); w.writeUInt16LE(1, 22)
	w.writeUInt32LE(SR, 24); w.writeUInt32LE(SR * 2, 28); w.writeUInt16LE(2, 32); w.writeUInt16LE(16, 34)
	w.write('data', 36); w.writeUInt32LE(b.length * 2, 40)
	b.forEach((v, i) => w.writeInt16LE(Math.round(Math.max(-1, Math.min(1, v)) * 32767), 44 + i * 2))
	if (loop !== null) {
		w.write('smpl', data); w.writeUInt32LE(60, data + 4)
		w.writeUInt32LE(Math.round(1e9 / SR), data + 16); w.writeUInt32LE(60, data + 20); w.writeUInt32LE(1, data + 36)
		w.writeUInt32LE(loop, data + 52); w.writeUInt32LE(b.length - 1, data + 56)
	}
	return w
}

fs.mkdirSync(outDir, { recursive: true })
for (const { key, takes } of SOUNDS) {
	if (!takes.includes(picks[key])) throw new Error(`picks.json: ${key} has no take called ${picks[key]}`)
	let b = make(key, picks[key]), loop = BEDS.includes(key) ? 0 : null
	if (HOLD[key]) [b, loop] = hold(b, HOLD[key])
	fs.writeFileSync(path.join(outDir, key + '.wav'), wav(b, loop))
	console.log(`${key.padEnd(7)} ${picks[key].padEnd(18)} ${(b.length / SR).toFixed(2)} s${loop === null ? '' : `, loops from ${(loop / SR).toFixed(2)} s`}`)
}
