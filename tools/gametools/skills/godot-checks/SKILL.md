---
name: godot-checks
description: How headless Godot check suites are written, declared and run in a game repo that uses gametools - run_suites.py, the [suites] watch lists in gametools.toml that say which suites a change needs, check_base.gd, and what PASS, FAIL, TIME and ERR mean. Use before running, adding or debugging a check suite, and after any gameplay or tooling change to decide what to rerun.
---

# Headless checks

Read `tools/gametools/docs/checks.md` in the repo first (or `${CLAUDE_PLUGIN_ROOT}/docs/checks.md` when the repo has
no `tools/gametools/`). Then `gametools.toml` at the repo root, which lists this repo's suites and what each watches.

## What to run, and when

```
python tools/gametools/godot/run_suites.py --changed     after a change: only the suites that watch what changed
python tools/gametools/godot/run_suites.py               before a PR: everything
python tools/gametools/godot/run_suites.py <filter>      one suite while fixing it
python tools/gametools/godot/run_suites.py --list        what exists and what each suite watches
```

Don't pick suites by reading prose rules; `--changed` reads the watch lists. If it runs nothing for a change that
clearly affects behaviour, a watch list is missing a path: add it in the same commit.

## The gate

With the gametools plugin installed, edits to Godot files are checked in the background and the end of a turn
is held (`GATE HELD`) while a suite this session touched is red. When woken by it, read the `FAIL` lines, fix the
cause, and let the next run go green. If a suite was red before the session started, prove it (run it on the
session's starting commit) and say so; never weaken a check to get past the gate. `python ${CLAUDE_PLUGIN_ROOT}/hooks/gate.py show`
prints the gate's state.

## Reading the result

- `PASS`: exit code 0 and no `FAIL` line.
- `FAIL`: the suite's own checks failed. The `FAIL` lines are printed; the full log path follows.
- `TIME`: killed at its time limit. Usually a suite that never reached `quit()`.
- `ERR`: a script or parse error; the suite was stopped at once. Read the log's backtrace. On a fresh clone, first
  rule out a model that is a Git LFS pointer file.
- Report the runner's last line and every failing suite's `FAIL` lines verbatim. Never summarise a failure as a pass.

## Adding a suite

1. Write `<project>/.../<name>_checks.gd`, extending the project's copy of `check_base.gd` by path.
2. Add `[suites.<name>]` to `gametools.toml` with its `script` and a `watch` list covering every folder whose
   change should rerun it.
3. Run it alone, then run `--list` and read the watch list back.

A check asserts observable behaviour. A check that depends on machine speed says so in its label. A suite never
writes the player's files. What only a person can judge goes to `manual()`.
