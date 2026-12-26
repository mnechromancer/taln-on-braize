// What the /shots pane shows, worked out from the collector's answer. No `$` here: plain functions.

export const INK = { gfp: '#2dd68c', amber: '#e8a23b', cherry: '#f0668a', bfp: '#6fa3ff', uv: '#a48cf0', muted: '#8a9c94' }

export function clip(text, width) {
  const s = String(text == null ? '' : text)
  return s.length <= width ? s : width <= 1 ? s.slice(0, width) : s.slice(0, width - 1) + '…'
}

// Keeps the end of a path, which is the part that tells two shots apart.
export function tail(text, width) {
  const s = String(text == null ? '' : text)
  return s.length <= width ? s : '…' + s.slice(s.length - width + 1)
}

export const id = i => 'S' + String(i + 1).padStart(2, '0')

function size(bytes) {
  if (bytes == null) return '-'
  return bytes >= 1048576 ? (bytes / 1048576).toFixed(1) + ' MB' : Math.max(1, Math.round(bytes / 1024)) + ' KB'
}

const dims = side => (side && side.w ? side.w + '×' + side.h : '?')

export function pairRow(p) {
  const state = p.state || 'changed'
  const share = typeof p.changed === 'number' ? p.changed : null
  const readout =
    state === 'new' ? 'NEW' : state === 'same' ? 'SAME' : state === 'resized' ? 'RESIZED ' + dims(p.before) + ' → ' + dims(p.after)
    : share == null ? 'CHANGED' : share < 0.01 ? 'CHANGED <0.01%' : 'CHANGED ' + share + '%'
  return {
    path: p.path,
    source: p.source === 'git' ? 'GIT' : 'SHOT',
    state,
    readout,
    tone: state === 'same' ? 'muted' : state === 'new' ? 'bfp' : 'amber',
    before: p.before || null,
    after: p.after || null,
    detail: [
      'after   ' + dims(p.after) + '  ' + size(p.after && p.after.bytes),
      p.before ? 'before  ' + dims(p.before) + '  ' + size(p.before.bytes) + (p.source === 'git' ? '  (HEAD)' : '  (before the shot)') : 'before  none: this picture is new',
    ],
  }
}

export function view(snapshot) {
  const pairs = ((snapshot && snapshot.pairs) || []).map(pairRow)
  const count = state => pairs.filter(p => p.state === state).length
  return { pairs, changed: count('changed') + count('resized'), fresh: count('new'), same: count('same') }
}

export function headline(v, loading, error) {
  if (error) return 'SHOTS · ' + error
  if (loading && !v.pairs.length) return 'SHOTS · reading…'
  if (!v.pairs.length) return 'SHOTS · NOTHING CHANGED'
  const parts = []
  if (v.changed) parts.push(v.changed + ' CHANGED')
  if (v.fresh) parts.push(v.fresh + ' NEW')
  if (v.same) parts.push(v.same + ' SAME')
  return 'SHOTS · ' + parts.join(' · ') + (loading ? ' · reading…' : '')
}

// Cells for one picture: `columns` wide, rows from the picture's shape (a cell is about twice as tall as wide).
export function frame(side, columns, maxRows) {
  const w = (side && (side.tw || side.w)) || 16
  const h = (side && (side.th || side.h)) || 9
  let cols = Math.max(8, Math.min(255, columns))
  let rows = Math.max(2, Math.round((cols * h) / w / 2))
  if (rows > maxRows) {
    rows = Math.max(2, maxRows)
    cols = Math.max(8, Math.min(cols, Math.round((rows * 2 * w) / h)))
  }
  return { columns: cols, rows }
}
