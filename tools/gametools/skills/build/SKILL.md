---
name: build
description: Build a scripted art asset in the Blendini box (Blender 5.2.3) from its src/build_*.py, or run a repo bake. Use when asked to build, rebuild or bake a model in a game repo that uses gametools.
argument-hint: "<asset folder or .blend> [build_x.py]"
---

# Build an asset

1. Read the asset's build script and the repo's `CLAUDE.md` art rules. Load the `blendini-pipeline` skill if this
   session hasn't.
2. Run it through the gametools MCP tool `blendini`:
   - scripted asset: `subcommand: "build", args: ["<asset folder>"]` (add the script name for one other than
     `build_all.py`)
   - a repo bake (`tools/blendini.d/bake.sh` exists): `subcommand: "bake", args: ["<model.blend>", ...]`
   Use `background: true` when the build is more than a minute or two (bakes, whole kits). You'll get a
   `BLENDINI JOB … DONE/FAILED` line when it ends; carry on with other work meanwhile. Without the MCP tool, run
   `tools/gametools/blendini/blendini.sh build <asset>` (PowerShell: `blendini.ps1`).
3. Report the `»` line the workshop printed, then the numbers: triangles, size, and what lint said.
4. Then `/gametools:lint` the result and run the checks that cover it (`checks_run` with `changed: true`).

A traceback fails the build. Never read past one, and never hand-edit a `.blend` that a script makes.
