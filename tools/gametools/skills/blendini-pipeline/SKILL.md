---
name: blendini-pipeline
description: How 3D and 2D art is built, checked and shipped in a game repo that uses gametools - the containerised Blender 5.2 and Godot workshop (tools/gametools/blendini), scripted assets with blendini_kit, per-game lint rules in gametools.toml, repo subcommands, and known tool quirks. Use when touching Blender assets, .glb exports or sprite builds, or running Godot in the container.
---

# The Blendini pipeline

The repo's own `CLAUDE.md` and art README say where assets live and what they must look like. This skill covers the
tools, which are the same in every repo.

Read these files in the repo before running anything; they are the reference and are kept current:

1. `tools/gametools/docs/blendini.md`: every subcommand, the `gametools.toml` keys, repo subcommands, the kit.
2. `tools/gametools/docs/quirks.md`: Godot import cache, glTF exporter and rendering behaviours that cost time to find.
3. `gametools.toml` at the repo root: this game's default project, cache mode and `[lint]` rules.

If the repo has no `tools/gametools/` folder, the same files are in this plugin at `${CLAUDE_PLUGIN_ROOT}/docs/`.

## The short version

```
tools/gametools/blendini/blendini.sh help              every subcommand, plus this repo's own
tools/gametools/blendini/blendini.sh build <asset>     run <asset>/src/build_all.py in Blender
tools/gametools/blendini/blendini.sh lint <x.blend>    this repo's conventions
tools/gametools/blendini/blendini.sh export <x.blend>  lint, then write the .glb
tools/gametools/blendini/blendini.sh py <script.py>    plain Python (Pillow, numpy)
tools/gametools/blendini/blendini.sh test [filters]    the repo's check suites, in the box
tools/gametools/blendini/blendini.sh shot <script.gd>  a windowed Godot script, for pictures
```

On PowerShell use `tools\gametools\blendini\blendini.ps1`. Every command echoes the real line it runs, prefixed `»`;
quote it when reporting.

## Tools and skills in the plugin

With the gametools plugin, the same commands are MCP tools: `blendini` (any subcommand; `background: true` for long
bakes, with a `BLENDINI JOB` line when one ends), `shot` (returns the pictures as images), `checks_run` (results as
JSON), `checks_list`, `gate_status`, `job_status`. The skills `/gametools:build`, `/gametools:lint`,
`/gametools:export` and `/gametools:shot` walk the usual jobs. The tools give the box `max_cores` cores.

## Rules

- Never a host Blender for repo work. If Docker is not running, say so and stop.
- The build script is the source of truth. Commit script, `.blend` and `.glb` together.
- `export` refuses on a lint error. Fix the model; changing `[lint]` is the owner's decision.
- A failing Blender script fails the command. Don't read past a traceback.
- After changing a model, run the checks that cover it and say what they printed.
