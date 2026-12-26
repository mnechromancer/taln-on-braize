#!/usr/bin/env python3
"""The gametools monitor: one line to the session each time a background blendini job for this repo ends.

    python jobwatch.py <plugin data dir>

Started by Claude Code for each session (monitors/monitors.json); exits at once outside a gametools repo.
"""
import json
import os
import sys
import time
from pathlib import Path


def find_root(start):
    p = Path(start).resolve()
    for d in (p, *p.parents):
        if (d / "gametools.toml").is_file():
            return d
    return None


def main(argv):
    data = Path(argv[1]) if len(argv) > 1 and argv[1] else Path.home() / ".claude" / "gametools-gate"
    root = find_root(os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd())
    if not root:
        return 0
    jobs = data / "jobs"
    began = time.time()
    told = set()
    while True:
        for jf in sorted(jobs.glob("*.json")) if jobs.is_dir() else []:
            if jf.name in told:
                continue
            try:
                job = json.loads(jf.read_text(encoding="utf-8"))
            except (OSError, ValueError):
                continue
            if job.get("status") == "running" or os.path.normcase(job.get("repo", "")) != os.path.normcase(str(root)):
                continue
            told.add(jf.name)
            if job.get("finished", 0) < began:
                continue  # ended before this session
            secs = int(job["finished"] - job["started"])
            word = "DONE" if job["status"] == "done" else f"FAILED exit {job.get('exit_code')}"
            last = " | ".join(ln.strip() for ln in (job.get("tail") or "").splitlines()[-3:] if ln.strip())
            print(f"BLENDINI JOB {job['id']} {word} · blendini {' '.join(job['args'])} · {secs // 60}m{secs % 60:02d}s"
                  f" · log {job['log']} · {last}", flush=True)
        time.sleep(3)


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv))
    except KeyboardInterrupt:
        sys.exit(0)
