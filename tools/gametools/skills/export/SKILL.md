---
name: export
description: Lint a .blend and export its .glb in the Blendini box, then reimport and run the checks that cover it. Use when a model is ready to ship to the game.
argument-hint: "<model.blend> [out.glb]"
---

# Export a model

1. `blendini` MCP tool, `subcommand: "export", args: ["<model.blend>"]` (plus an output path if it isn't beside the
   `.blend`). Export lints first and refuses on an error: fix the model, then run it again. `force` skips the lint
   only when Jamison has said so for this model.
2. `checks_run` with `changed: true`, so the suites that watch the model run. Report the runner's last line and every
   FAIL line verbatim.
3. If the model's look changed, take a picture with `/gametools:shot`.
4. Commit the build script, the `.blend` and the `.glb` together.

Node and material names that game code or checks look up are a contract. Never rename them in an export.
