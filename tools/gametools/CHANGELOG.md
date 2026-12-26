# Changelog

## 0.5.0 (2026-12-26)

The copies of Blendini two game repos still kept are now all in here, so those repos can drop theirs.

- `[godot] version` in `gametools.toml`: the Godot a repo is on. The image is built with it and named after it
  (`gametools/blendini:godot-4.8`), and the checksums are in `blendini/godot-versions.txt`. The suite runner passes
  over a Godot of another version and says so when it finds only wrong ones; host mode refuses. Default 4.8.
- `[godot] export_templates = "web"` puts the Web export templates in the image. `blendini web [debug|release]`
  exports into `<project>/build/web/`; `blendini export debug` is the same command.
- `blendini/cloud/cloud.sh`: Blender from PyPI in a small image, for cloud sessions that cannot reach
  `download.blender.org`. `BLENDER_BASE` picks a mirror for the full image.
- `blendini_kit.export_glb` writes a mesh's active colour attribute as `COLOR_0`, so tints and masks reach Godot.
- Works with the bash 3.2 a Mac has (empty arrays, no `mapfile`). A changed sound imports again, and `build/` is not
  searched for changed art.
- The old image tag `gametools/blendini:latest` is no longer used; `docker image rm gametools/blendini` frees it.

## 0.4.1 (2026-12-14)

- `/shots`: each picture's path is always shown under it, and `Open before` (`b`) joins `Open after` (`o`), so the
  pane is usable where pictures cannot be drawn. In the mod test on Claude Code 2.1.312 the desktop surface drops
  `Image` elements (the terminal draws them); newer versions list `Image` for the desktop.
- A thumbnail whose bytes cannot be read in the mod is shown by its file path.

## 0.4.0 (2026-12-14)

- `/shots` pane (a mod: `hooks/proofs.js`, `scripts/proofs.py`): before and after of every picture that changed,
  side by side, with the share of pixels that differ. Two sources: a picture the `shot` tool rewrote (the old
  pictures in `out_dir` are kept just before the shot runs) and a picture git reports modified or untracked
  (before = HEAD). `j`/`k` step through, `o` opens the file, `r` reads again. A toast says when a shot changed
  pictures. Thumbnails (480 px, plain 8-bit PNG only) and kept copies live in the plugin's data folder, never in
  the repo; nothing in the repo is written.
- CI: Python tests, `claude plugin validate`, and the mod's tests (`claude plugin test`).

## 0.3.2 (2026-12-14)

- Kill switch: every Godot run the runner starts, and every background workshop job, notes itself for the
  `reins` plugin (`~/.claude/reins/jobs/<pid>.json`), so `/reins:stop` ends gate and MCP check runs too. Only when
  Claude started the run and reins is in use. A Docker container a job started is not ended by this: `docker stop`.
- Tests: `Throttle` no longer needs Godot; the two workshop tests skip on Windows when Docker is not running.

## 0.3.1 (2026-12-14)

- Fix: `gate.throttle()` did nothing on Windows (the process handle was cut to 32 bits, so both calls failed with
  error 6). Check runs now really go at below-normal priority on `max_cores` cores. A failure is reported on stderr.
- Fix: `checks_list` and `checks_run` hung on Windows until the next message arrived: their child process inherited
  the server's stdin. Every child now gets `stdin=DEVNULL`.
- Tests: `Throttle` test; the McpServer fixture falls back to a directory junction where symlinks need privilege.

## 0.3.0 (2026-12-14)

- MCP server (`mcp/server.py`, `.mcp.json`): `checks_run` (results as JSON with FAIL lines), `checks_list`,
  `gate_status`, `blendini` (any subcommand, optionally as a background job), `job_status`, `shot` (returns the
  pictures a shot script wrote, as images). Standard library only. Check runs share the gate's per-repo lock.
- Monitor `blendini-jobs` (`mcp/jobwatch.py`): one line to the session when a background job ends.
- Skills `/gametools:build`, `/gametools:lint`, `/gametools:export`, `/gametools:shot`.
- `BLENDINI_CPUS` caps the box's cores (`docker run --cpus`); the MCP tools set it to 2.
- `gate.execute()`: the gate's runner call, shared with the MCP server.

## 0.2.2 (2026-12-14)

- Gate: an edit the Stop hook already checked is not run again when its background hook wakes.

## 0.2.1 (2026-12-14)

- Gate hooks run `python` directly: a `${user_config.python}` command failed when the option was never saved
  (plugins loaded with `--plugin-dir` don't apply `default`). Gate logs and results go to the plugin's data folder,
  not the system temp folder (C: on Windows).

## 0.2.0 (2026-12-14)

- Check gate: the plugin now ships hooks (`hooks/hooks.json`, `hooks/gate.py`). After a Godot edit the
  suites it needs run in the background (one at a time, low priority, `max_cores` cores) and a red result wakes
  Claude; the end of a turn is held while a suite this session touched is red. `gate_mode` warn/off by option.
  Status line segment: `gate.py status`. See `docs/checks.md`.

## 0.1.1 (2026-12-13)

- `run_suites.py`: a project is imported again when art in it is newer than the last import (a `.glb` swapped
  under a stale `.godot` loaded as null and failed the suite).
- `[suites.NAME] about`: one line on what a suite covers, shown by `--list`.
- `--list` warns about a watch path that matches nothing.

## 0.1.0 (2026-12-13)

First version, merged from the Blendini forks in friendsloppirates, timaeus and taln-on-braize.

- `blendini/`: one image (`gametools/blendini`) for every repo. `entry.sh` takes the default project, cache mode and
  lint rules from the repo's `gametools.toml`, and extra subcommands from `tools/blendini.d/`. Subcommands from all
  three forks: `build`, `export`, `lint`, `run`, `py`, `test`, `check`, `shot`, `import`, plus host mode.
- Every Blender call uses `--python-exit-code 1` (taln's and friendsloppirates' forks let a traceback pass).
- `blendini.ps1` prints `»` again (timaeus's copy printed `>` because it had lost its byte-order mark).
- `blendini_kit`: lint rules are settings (`[lint]`), not timaeus's cell grid hard-coded.
- `godot/run_suites.py`: from friendsloppirates' `run_tests.py` (time limits, stop on script error), plus suites and
  watch lists in `gametools.toml`, `--changed`, discovery, `--jobs`, JSON output.
- `godot/check_base.gd`, `docs/`, `templates/`, the Claude Code plugin, self-tests.
