// /shots: before and after of every picture a shot or an edit changed, side by side.
import { INK, clip, frame, headline, id, tail, view } from './proofs_view.js'

const PANE = 'shots'
const SHOT = /^mcp__.*gametools.*__shot$/

let snapshot = null // the collector's last answer
let loading = false
let error = ''
let picked = 0 // index of the pair on show
let note = ''
const pictures = new Map() // thumbnail path -> base64 PNG, read once

function script($) {
  return $.plugin.root + '/scripts/proofs.py'
}

function why(err) {
  return String(err && err.message ? err.message : err).slice(0, 80)
}

// Reads the thumbnails of the pair on show, so the draw itself reads nothing.
async function load($) {
  const pair = snapshot && snapshot.pairs && snapshot.pairs[picked]
  if (!pair) return
  for (const side of [pair.before, pair.after]) {
    if (!side || !side.thumb || pictures.has(side.thumb)) continue
    try {
      const got = await $.fs.read(side.thumb, { as: 'bytes' })
      pictures.set(side.thumb, got && typeof got.base64 === 'string' ? got.base64 : '')
    } catch {
      pictures.set(side.thumb, '')
    }
  }
  if (pictures.size > 40) for (const k of [...pictures.keys()].slice(0, pictures.size - 40)) pictures.delete(k)
}

// Runs the collector and keeps its answer. Never throws.
async function refresh($, repo) {
  if (loading) return
  loading = true
  $.ui.invalidate('ui.render')
  try {
    const argv = ['python', script($), 'pairs', ...(repo ? ['--repo', repo] : [])]
    const run = await $.process.run(argv, { timeoutMs: 150000 })
    const parsed = JSON.parse(run.stdout)
    snapshot = parsed
    error = parsed.error ? 'collector: ' + parsed.error : ''
    if (picked >= parsed.pairs.length) picked = 0
    await load($)
  } catch (err) {
    error = 'could not read the pictures (' + why(err) + ')'
  }
  loading = false
  $.ui.invalidate('ui.render')
}

async function pick($, i) {
  const n = (snapshot && snapshot.pairs.length) || 0
  if (!n) return
  picked = ((i % n) + n) % n
  await load($)
  $.ui.invalidate('ui.render')
}

async function openFile($, path) {
  const os = snapshot && snapshot.os
  const argv = os === 'nt' ? ['explorer', path.replaceAll('/', '\\')] : os === 'darwin' ? ['open', path] : ['xdg-open', path]
  try {
    await $.process.run(argv, { timeoutMs: 10000 })
  } catch {
    note = 'could not open ' + path
  }
}

export function register(on) {
  let repo = '' // where the last shot ran; empty means the session's directory

  on('session.start', async ($, e, next) => {
    await $.command.register({ name: 'shots', description: 'Before and after of every picture a shot or an edit changed', immediate: true })
    return next(e)
  })

  // A shot is about to overwrite its pictures: keep the old ones, run it, then pair them up.
  on('tool.call', { tool: SHOT }, async ($, e, next) => {
    const at = typeof e.repo === 'string' && e.repo ? e.repo : ''
    if (typeof e.out_dir === 'string' && e.out_dir) {
      try {
        await $.process.run(['python', script($), 'snap', '--dir', e.out_dir, ...(at ? ['--repo', at] : [])], { timeoutMs: 20000 })
      } catch (err) {
        $.ui.log('shots: could not keep the old pictures (' + why(err) + ')')
      }
    }
    const result = await next(e)
    if (!result.deny) {
      repo = at
      // Not awaited: Claude gets the shot's answer now, the pane fills in after.
      refresh($, repo).then(() => {
        const v = view(snapshot)
        if (v.changed + v.fresh) $.ui.toast((v.changed + v.fresh) + ' picture' + (v.changed + v.fresh === 1 ? '' : 's') + ' changed · /shots')
      })
    }
    return result
  })

  on('command.run', { command: 'shots' }, async $ => {
    await $.ui.open({ id: PANE, title: 'Shots', focus: true, closeOnEscape: true })
    refresh($, repo) // not awaited: the pane opens at once and fills in
    return {}
  })

  on('ui.render', { component: 'Pane' }, async ($, e, next) => {
    if (e.requestId !== PANE) return next(e)
    const { Box, Text, Button, Image } = $.ui.resolve(e)
    const width = Math.max(30, e.props.bodyColumns || 60)
    const v = view(snapshot)
    const mono = (text, color, extra) => Text({ color, wrap: 'truncate-end', ...extra, children: [text] })
    const label = text => mono(text, INK.muted, { bold: true })

    const rows = v.pairs.map((p, i) => {
      const line = (i === picked ? '▸ ' : '  ') + id(i) + '  ' + p.source.padEnd(4) + '  ' + tail(p.path, Math.max(12, width - 40)).padEnd(Math.max(12, width - 40)) + '  ' + p.readout
      return Button({
        key: 'pair-' + i,
        label: p.path + ', ' + p.readout.toLowerCase(),
        plain: true,
        children: [Text({ color: INK[p.tone], bold: i === picked, wrap: 'truncate-end', children: [clip(line, width - 2)] })],
        onPress: () => pick($, i),
      })
    })

    const shown = v.pairs[picked]
    const proof = []
    if (shown) {
      const wide = width >= 72 && shown.before
      const columns = wide ? Math.floor((width - 3) / 2) : width - 1
      const picture = (name, side) => {
        const data = side && side.thumb ? pictures.get(side.thumb) : ''
        // Bytes when they could be read here; otherwise the thumbnail's path, which the surface reads itself.
        const source = data ? { png: data } : side && side.thumb ? { file: side.thumb, format: 'png' } : null
        const cell = frame(side, columns, wide ? 24 : 16)
        return Box({
          flexDirection: 'column',
          width: columns,
          children: [
            label(name),
            source
              ? Image({ key: name, source, columns: cell.columns, rows: cell.rows, alt: name + ' ' + shown.path })
              : mono(side ? '(no preview: open the file)' : '(none)', INK.muted),
            // Always the path too: a surface that cannot draw pictures still says where to look.
            mono(tail(side ? side.file : '', columns - 1), INK.muted, { dimColor: true }),
          ],
        })
      }
      const sides = [...(shown.before ? [picture('BEFORE', shown.before)] : []), picture('AFTER', shown.after)]
      proof.push(mono(id(picked) + '  ' + tail(shown.path, width - 6), INK[shown.tone], { bold: true }))
      proof.push(Box({ flexDirection: wide ? 'row' : 'column', columnGap: 2, children: sides }))
      for (const d of shown.detail) proof.push(mono(clip(d, width - 1), INK.muted))
    }

    return Box({
      flexDirection: 'column',
      children: [
        mono(headline(v, loading, error), error ? INK.cherry : v.changed ? INK.amber : INK.gfp, { bold: true }),
        Box({
          flexDirection: 'row',
          columnGap: 2,
          children: [
            Button({ key: 'refresh', label: 'Refresh', hotkey: 'r', onPress: () => refresh($, repo) }),
            Button({ key: 'prev', label: 'Prev', hotkey: 'k', onPress: () => pick($, picked - 1) }),
            Button({ key: 'next', label: 'Next', hotkey: 'j', onPress: () => pick($, picked + 1) }),
            ...(shown && shown.after ? [Button({ key: 'open', label: 'Open after', hotkey: 'o', onPress: () => openFile($, shown.after.file) })] : []),
            ...(shown && shown.before ? [Button({ key: 'open-before', label: 'Open before', hotkey: 'b', onPress: () => openFile($, shown.before.file) })] : []),
          ],
        }),
        ...(note ? [mono(note, INK.bfp)] : []),
        ...proof,
        label('PICTURES'),
        ...(rows.length ? rows : [mono(loading ? '  reading…' : '  no picture differs from HEAD or from before the last shot', INK.muted)]),
      ],
    })
  })
}
