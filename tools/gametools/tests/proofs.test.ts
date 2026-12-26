import { expect, mock, test } from 'claude-code/testing'
import { frame, headline, pairRow, tail, view } from '../hooks/proofs_view.js'

const side = (file: string, extra = {}) => ({ file, bytes: 300000, w: 1920, h: 1080, thumb: file + '.thumb.png', tw: 480, th: 270, ...extra })
const SNAPSHOT = {
  at: 1,
  repo: 'E:/dev_work/timaeus',
  os: 'nt',
  pairs: [
    { path: 'game/out/meadow.png', source: 'shot', state: 'changed', changed: 9.65, before: side('E:/store/before/meadow.png'), after: side('E:/dev_work/timaeus/game/out/meadow.png') },
    { path: 'game/out/ridge.png', source: 'shot', state: 'new', changed: null, before: null, after: side('E:/dev_work/timaeus/game/out/ridge.png') },
    { path: 'art/rock.png', source: 'git', state: 'same', changed: 0, before: side('E:/store/git/rock.png'), after: side('E:/dev_work/timaeus/art/rock.png') },
  ],
}

const PANE = {
  plugin: 'gametools',
  component: 'Pane',
  requestId: 'shots',
  viewport: { columns: 160, rows: 50 },
  props: { title: 'Shots', isFocused: true, bodyColumns: 100, placement: 'dock', scroll: { offset: 0, bodyRows: 40 }, view: {} },
} as const

// A 1x1 PNG, so an Image has real bytes to draw.
const DOT = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='

test('view: readouts, counts, picture cells', async () => {
  const v = view(SNAPSHOT)
  expect(v.pairs.map(p => p.readout)).toEqual(['CHANGED 9.65%', 'NEW', 'SAME'])
  expect(v.pairs.map(p => p.tone)).toEqual(['amber', 'bfp', 'muted'])
  expect(headline(v, false, '')).toBe('SHOTS · 1 CHANGED · 1 NEW · 1 SAME')
  expect(headline(view(null), false, '')).toBe('SHOTS · NOTHING CHANGED')
  expect(headline(view(null), true, '')).toBe('SHOTS · reading…')
  expect(pairRow({ path: 'a', state: 'resized', before: { w: 64, h: 64 }, after: { w: 128, h: 128 } }).readout).toBe('RESIZED 64×64 → 128×128')
  expect(pairRow({ path: 'a', state: 'changed', changed: 0.001 }).readout).toBe('CHANGED <0.01%')
  expect(v.pairs[0].detail[1]).toBe('before  1920×1080  293 KB  (before the shot)')
  expect(frame({ tw: 480, th: 270 }, 48, 24)).toEqual({ columns: 48, rows: 14 })
  expect(frame({ tw: 100, th: 400 }, 48, 16)).toEqual({ columns: 8, rows: 16 })
  expect(tail('game/out/shots/name.png', 9)).toBe('…name.png')
})

test('a shot keeps the old pictures first, then the pane shows before and after', async ($, on) => {
  const ran: string[][] = []
  const order: string[] = []
  const toasts: string[] = []
  on('command.register', () => ({ value: undefined }))
  on('session.start', () => ({ cwd: '/work' }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('ui.toast', ($, e) => {
    toasts.push(String(e.text))
    return { value: undefined }
  })
  on('fs.read', () => ({ value: { base64: DOT } }))
  on('process.run', ($, e) => {
    ran.push([...e.argv])
    order.push(e.argv[2] ?? e.argv[0])
    return { value: { exitCode: 0, stdout: JSON.stringify(e.argv[2] === 'snap' ? { kept: 1 } : SNAPSHOT), stderr: '' } }
  })
  on('tool.call', () => {
    order.push('tool')
    return { result: 'blendini shot: OK; 2 new pictures' }
  })

  await $.session.start({ surface: 'terminal', isInteractive: true, cwd: '/work' })
  const answer = await $.tool.call({ tool: 'mcp__plugin_gametools_gametools__shot', script: 'tools/shots.gd', out_dir: 'game/out', repo: 'E:/dev_work/timaeus' })
  expect(answer.result).toBe('blendini shot: OK; 2 new pictures')
  expect(order.slice(0, 2)).toEqual(['snap', 'tool'])
  const snap = ran[0]
  expect(snap[0]).toBe('python')
  expect(snap.slice(2)).toEqual(['snap', '--dir', 'game/out', '--repo', 'E:/dev_work/timaeus'])

  // another tool is left alone
  await $.tool.call({ tool: 'Bash', command: 'ls' })
  expect(ran.filter(a => a[2] === 'snap').length).toBe(1)

  await $.command.run({ command: 'shots', args: '' })
  for (const surface of ['terminal', 'desktop'] as const) {
    const ui = await $.ui.mount({ ...PANE, surface })
    await ui.press({ key: 'refresh' })
    expect(await ui.find({ type: 'Text', text: /^SHOTS · 1 CHANGED · 1 NEW · 1 SAME/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /^▸ S01  SHOT/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: 'BEFORE' })).toBeDefined()
    // Pictures: always in the terminal. A desktop surface that cannot draw an Image (Claude Code 2.1.312) drops
    // it, so there the path lines and the two Open buttons are what must be present.
    const after = await ui.find({ key: 'AFTER' })
    if (surface === 'terminal' || after) {
      expect(after?.props.alt).toBe('AFTER game/out/meadow.png')
      expect((await ui.find({ key: 'BEFORE' }))?.props.alt).toBe('BEFORE game/out/meadow.png')
    }
    expect(await ui.find({ type: 'Text', text: /game\/out\/meadow\.png$/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: /before\/meadow\.png$/ })).toBeDefined()
    await ui.press({ key: 'open-before' })
    // the next pair is new: no before
    await ui.press({ key: 'next' })
    expect(await ui.find({ type: 'Text', text: /^▸ S02  SHOT/ })).toBeDefined()
    expect(await ui.find({ type: 'Text', text: 'BEFORE' })).toBe(undefined)
    if (surface === 'terminal') expect((await ui.find({ key: 'AFTER' }))?.props.alt).toBe('AFTER game/out/ridge.png')
    expect(await ui.find({ key: 'BEFORE' })).toBe(undefined)
    expect(await ui.find({ key: 'open-before' })).toBe(undefined)
    await ui.press({ key: 'open' })
    await ui.press({ key: 'pair-0' })
    expect(await ui.find({ type: 'Text', text: /^▸ S01  SHOT/ })).toBeDefined()
    await ui.unmount()
  }
  expect(ran.some(a => a[0] === 'explorer' && a[1] === 'E:\\dev_work\\timaeus\\game\\out\\ridge.png')).toBe(true)
  expect(ran.some(a => a[0] === 'explorer' && a[1] === 'E:\\store\\before\\meadow.png')).toBe(true)
  expect(ran.filter(a => a[2] === 'pairs').every(a => a.includes('--repo') && a.includes('E:/dev_work/timaeus'))).toBe(true)
  expect(toasts).toEqual(['2 pictures changed · /shots'])
})

test('a refused shot pairs nothing, and a collector that cannot run shows why', async ($, on) => {
  const ran: string[][] = []
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('process.run', ($, e) => {
    ran.push([...e.argv])
    return { deny: 'python is not on PATH' }
  })
  on('tool.call', () => ({ deny: 'not allowed' }))
  const answer = await $.tool.call({ tool: 'mcp__gametools__shot', script: 's.gd', out_dir: 'out' })
  expect(answer.deny).toBe('not allowed')
  expect(ran.filter(a => a[2] === 'pairs').length).toBe(0)

  await $.command.run({ command: 'shots', args: '' })
  const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
  await ui.press({ key: 'refresh' })
  expect(await ui.find({ type: 'Text', text: /^SHOTS · could not read the pictures/ })).toBeDefined()
  await ui.unmount()
})
