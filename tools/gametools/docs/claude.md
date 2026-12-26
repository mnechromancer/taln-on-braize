# The Claude Code plugin

Install from the owner's private marketplace: `/plugin marketplace add <marketplace repo>`, then
`/plugin install gametools@<marketplace>`. Everything below works in any repo with a `gametools.toml`; elsewhere it stays
quiet.

## MCP tools (server `gametools`)

| Tool | Does |
|---|---|
| `checks_run` | `run_suites.py` with `filters`, or `changed: true` (`base` optional), `prepare`. Returns `CHECKS PASS/FAIL/ERROR · repo · n/m` and JSON: each suite's status and, for failures, the `FAIL` lines and log path. One run per repo at a time (shared with the gate), below-normal priority, 2 cores |
| `checks_list` | `run_suites.py --list` |
| `gate_status` | the gate's last result, mode, and whether a run is going |
| `blendini` | any workshop subcommand (`build`, `lint`, `export`, `run`, `py`, `test`, `check`, `import`, `versions`, or a repo's own such as `bake`). `background: true` starts a job in its own process and returns its id |
| `job_status` | a job's state and the end of its log |
| `shot` | `blendini shot` with a script that writes pictures into `out_dir` (inside the repo); returns up to six new pictures as images |

The box runs with `--cpus 2` (`BLENDINI_CPUS`). Jobs and logs live in the plugin's data folder
(`~/.claude/plugins/data/gametools-<marketplace>/jobs`) and survive the session that started them.

## Monitor

`blendini-jobs` runs with each session in a game repo and prints one line when a background job for that repo
ends: `BLENDINI JOB 1a2b3c4d DONE · blendini bake rock.blend · 3m12s · log … · last lines`. Monitors don't run
with `claude -p`.

## Skills

`/gametools:build`, `/gametools:lint`, `/gametools:export`, `/gametools:shot`, plus `blendini-pipeline` and
`godot-checks` (reference) and the `blendini` agent.

## Hooks

The check gate: see `checks.md`.

## Python

Hooks, the MCP server and the monitor run `python` from PATH (3.11+), standard library only.
