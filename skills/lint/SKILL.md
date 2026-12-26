---
name: lint
description: Check .blend models against the repo's [lint] rules in gametools.toml (backface culling, origin at base, cell footprint, triangle budget) in the Blendini box. Use before exporting, after a model change, or when asked whether a model meets the conventions.
argument-hint: "<model.blend> [more.blend ...]"
---

# Lint models

Run the gametools MCP tool `blendini` with `subcommand: "lint", args: ["<model.blend>"]`, once per model. With no
argument, lint every `.blend` that `git status` shows as changed. Without the MCP tool, run
`tools/gametools/blendini/blendini.sh lint <model.blend>`.

Report each model's verdict in one line: `LINT PASS rock.blend · 412 tris`, or `LINT FAIL rock.blend` followed by
each error verbatim. An error means the model gets fixed, through its build script when it has one. Changing a
`[lint]` rule in `gametools.toml` is Jamison's call: propose it, don't make it.
