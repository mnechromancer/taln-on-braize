#!/usr/bin/env python3
"""gametools MCP server (stdio, Python standard library only).

Tools, all for the game repo the session is in (the nearest gametools.toml above CLAUDE_PROJECT_DIR, or `repo`):

    checks_list     the suites and what each watches (run_suites.py --list)
    checks_run      run suites, one run per repo at a time, at low priority: results as JSON with FAIL lines
    gate_status     the check gate's last result for this repo
    blendini        run a workshop subcommand (build, lint, export, run, py, test, check, import, versions...);
                    background=true starts it as a job and returns at once
    job_status      a background job's state and the end of its log
    shot            run a windowed Godot script in the box and return the pictures it wrote, as images

Background jobs are written to $CLAUDE_PLUGIN_DATA/jobs; the plugin's monitor (mcp/jobwatch.py) tells the session
when one finishes. The box gets BLENDINI_CPUS cores (CLAUDE_PLUGIN_OPTION_MAX_CORES, default 2).
"""
import base64
import json
import os
import subprocess
import sys
import threading
import time
import uuid
from pathlib import Path

HERE = Path(__file__).resolve().parent
PLUGIN_ROOT = HERE.parent
sys.path.insert(0, str(PLUGIN_ROOT / "hooks"))
sys.path.insert(0, str(PLUGIN_ROOT / "godot"))
import gate  # noqa: E402
import run_suites  # noqa: E402  (for the reins kill-switch notes)

PROTOCOL = "2025-06-18"
IMAGE_TYPES = {".png": "image/png", ".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".webp": "image/webp"}
MAX_IMAGES = 6
MAX_IMAGE_BYTES = 4 * 1024 * 1024
FG_TIMEOUT = 900


# ---------- helpers ----------

def project_root(repo=None):
    start = repo or os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
    root = gate.find_root(start)
    if not root:
        raise ToolError(f"no gametools.toml at or above {start}: not a gametools game repo")
    return root


class ToolError(Exception):
    pass


def jobs_dir():
    d = gate.data_dir().parent / "jobs"
    d.mkdir(parents=True, exist_ok=True)
    return d


def workshop_cmd(root, args):
    """The repo's own wrapper (vendored), else the plugin's, for this OS."""
    base = root / "tools" / "gametools" / "blendini"
    if not base.is_dir():
        base = PLUGIN_ROOT / "blendini"
    if os.name == "nt":
        return ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(base / "blendini.ps1"),
                *args]
    return ["bash", str(base / "blendini.sh"), *args]


def workshop_env():
    env = dict(os.environ)
    env.setdefault("BLENDINI_CPUS", gate.opt("MAX_CORES", "2"))
    return env


def tail(text, n=40):
    lines = text.strip().splitlines()
    return "\n".join(lines[-n:])


def text(s):
    return {"type": "text", "text": s}


# ---------- tools ----------

def t_checks_list(a):
    root = project_root(a.get("repo"))
    p = subprocess.run([sys.executable, str(gate.runner_for(root)), "--root", str(root), "--list"],
                       capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=120,
                       stdin=subprocess.DEVNULL)
    return [text((p.stdout + p.stderr).strip())]


def t_checks_run(a):
    root = project_root(a.get("repo"))
    select = list(a.get("filters") or [])
    if a.get("changed"):
        select += ["--changed"] + ([a["base"]] if a.get("base") else [])
    if a.get("prepare"):
        select.append("--prepare")
    d = gate.repo_dir(root)
    lock = gate.Lock(d)
    deadline = time.time() + 900
    while not lock.acquire():
        if time.time() > deadline:
            raise ToolError("another check run on this repo has held the lock for 15 minutes")
        time.sleep(2)
    try:
        gate.throttle()
        r = gate.execute(root, select, out_name="mcp-run.json")
    finally:
        lock.release()
    word = {"pass": "PASS", "fail": "FAIL", "error": "ERROR"}[r["status"]]
    head = f"CHECKS {word} · {root.name} · {r['passed']}/{r['total']} in {r['seconds']}s"
    body = {k: r[k] for k in ("status", "exit_code", "seconds", "total", "passed", "failed")}
    body["suites"] = [{k: x.get(k) for k in ("name", "status", "seconds", "passed", "failed", "detail")}
                      for x in r["results"]]
    if r["status"] == "error":
        body["output"] = tail(r["output"])
    return [text(head + "\n" + json.dumps(body, indent=1))], r["status"] != "pass"


def t_gate_status(a):
    root = project_root(a.get("repo"))
    d = gate.repo_dir(root)
    st = gate.load(d / "state.json")
    st["running"] = gate.Lock(d).holder_alive()
    st["mode"] = gate.opt("GATE_MODE", "block")
    return [text(json.dumps(st, indent=1))]


def run_workshop(root, args, log_path=None, timeout=FG_TIMEOUT):
    cmd = workshop_cmd(root, args)
    if log_path:
        with open(log_path, "w", encoding="utf-8") as log:
            p = subprocess.run(cmd, cwd=str(root), stdout=log, stderr=subprocess.STDOUT, env=workshop_env(),
                               stdin=subprocess.DEVNULL)
        return p.returncode, Path(log_path).read_text(encoding="utf-8", errors="replace")
    try:
        p = subprocess.run(cmd, cwd=str(root), capture_output=True, text=True, encoding="utf-8", errors="replace",
                           env=workshop_env(), stdin=subprocess.DEVNULL, timeout=timeout)
        return p.returncode, (p.stdout or "") + (p.stderr or "")
    except subprocess.TimeoutExpired as e:
        out = (e.stdout or b"").decode("utf-8", "replace") if isinstance(e.stdout, bytes) else (e.stdout or "")
        return 124, out + f"\nstopped after {timeout}s: run it with background=true"


def t_blendini(a):
    root = project_root(a.get("repo"))
    sub = a.get("subcommand", "").strip()
    if not sub:
        raise ToolError("subcommand is required (blendini help lists them)")
    args = [sub, *[str(x) for x in (a.get("args") or [])]]
    if not a.get("background"):
        code, out = run_workshop(root, args)
        word = "OK" if code == 0 else f"FAILED (exit {code})"
        return [text(f"blendini {' '.join(args)}: {word}\n{tail(out, 60)}")], code != 0
    job = {"id": uuid.uuid4().hex[:8], "repo": str(root), "args": args, "status": "running", "started": time.time()}
    jf = jobs_dir() / f"{job['id']}.json"
    job["log"] = str(jobs_dir() / f"{job['id']}.log")
    gate.save(jf, job)
    # A job runs in its own process, so it finishes even if the session ends first.
    # Windows: no console window, its own process group, below-normal priority.
    kw = ({"creationflags": 0x08000000 | 0x00000200 | 0x00004000} if os.name == "nt"
          else {"start_new_session": True})
    p = subprocess.Popen([sys.executable, str(Path(__file__).resolve()), "job", str(jf)], cwd=str(root),
                         stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, **kw)
    gate.update(jf, pid=p.pid)
    run_suites.reins_register(p.pid, f"blendini {' '.join(args)} · {root}")  # reins drops the note when it ends
    return [text(f"JOB {job['id']} started: blendini {' '.join(args)}\nlog: {job['log']}\n"
                 "You'll be told when it ends (job_status to look sooner).")], False


def run_job(jf):
    job = gate.load(jf)
    root = Path(job["repo"])
    if os.name != "nt":
        try:
            os.nice(10)
        except OSError:
            pass
    code, out = run_workshop(root, job["args"], log_path=job["log"])
    gate.update(jf, status="done" if code == 0 else "failed", exit_code=code, finished=time.time(),
                tail=tail(out, 15))


def t_job_status(a):
    jid = a.get("id", "")
    jf = jobs_dir() / f"{jid}.json"
    job = gate.load(jf)
    if not job:
        raise ToolError(f"no job {jid}")
    if job.get("status") == "running" and job.get("log"):
        try:
            job["tail"] = tail(Path(job["log"]).read_text(encoding="utf-8", errors="replace"), 15)
        except OSError:
            pass
    return [text(json.dumps(job, indent=1))]


def t_shot(a):
    root = project_root(a.get("repo"))
    script = a.get("script")
    out_dir = a.get("out_dir")
    if not script or not out_dir:
        raise ToolError("script and out_dir are required: the script must write its pictures into out_dir")
    out = (root / out_dir).resolve()
    if root.resolve() not in (out, *out.parents):
        raise ToolError("out_dir must be inside the repo (the box only sees the repo)")
    out.mkdir(parents=True, exist_ok=True)
    started = time.time() - 1
    args = ["shot"] + ([a["project"]] if a.get("project") else []) + [script, *[str(x) for x in a.get("args") or []]]
    code, log = run_workshop(root, args)
    pics = sorted((p for p in out.rglob("*") if p.suffix.lower() in IMAGE_TYPES and p.stat().st_mtime >= started),
                  key=lambda p: p.stat().st_mtime)
    content = [text(f"blendini {' '.join(args)}: {'OK' if code == 0 else f'FAILED (exit {code})'}; "
                    f"{len(pics)} new picture{'s' if len(pics) != 1 else ''} in {out_dir}\n{tail(log, 20)}")]
    for p in pics[:MAX_IMAGES]:
        size = p.stat().st_size
        if size > MAX_IMAGE_BYTES:
            content.append(text(f"{p.relative_to(root)}: {size // 1024} KB, too big to attach; Read it instead"))
            continue
        content.append(text(str(p.relative_to(root))))
        content.append({"type": "image", "data": base64.b64encode(p.read_bytes()).decode(),
                        "mimeType": IMAGE_TYPES[p.suffix.lower()]})
    if len(pics) > MAX_IMAGES:
        content.append(text(f"{len(pics) - MAX_IMAGES} more not attached"))
    return content, code != 0 or not pics


REPO = {"repo": {"type": "string", "description": "Path inside the game repo. Default: the session's project."}}
TOOLS = [
    ("checks_list", t_checks_list, "List this game repo's headless Godot check suites and what each watches.",
     {**REPO}),
    ("checks_run", t_checks_run,
     "Run Godot check suites (one run per repo at a time, low priority, few cores) and return results as JSON with "
     "each failing suite's FAIL lines and log path. Give filters (suite name parts), or changed=true for the suites "
     "the working tree's changes need. Can take minutes.",
     {**REPO, "filters": {"type": "array", "items": {"type": "string"}},
      "changed": {"type": "boolean"}, "base": {"type": "string", "description": "branch or commit for changed"},
      "prepare": {"type": "boolean", "description": "rebuild the Godot class cache first"}}),
    ("gate_status", t_gate_status, "The check gate's last result and whether a run is going.", {**REPO}),
    ("blendini", t_blendini,
     "Run a Blendini workshop subcommand in the Docker box (Blender 5.2.3 and the repo's Godot): build, lint, export, run, "
     "py, test, check, import, versions, or a repo subcommand such as bake or audit. Use background=true for "
     "anything longer than a few minutes (bakes, full builds): it returns a job id and the session is told when it "
     "ends.",
     {**REPO, "subcommand": {"type": "string"}, "args": {"type": "array", "items": {"type": "string"}},
      "background": {"type": "boolean"}}),
    ("job_status", t_job_status, "A background blendini job's state and the end of its log.",
     {"id": {"type": "string"}}),
    ("shot", t_shot,
     "Run a windowed Godot script in the box (blendini shot) and return the pictures it wrote into out_dir "
     "(repo-relative) as images you can look at.",
     {**REPO, "script": {"type": "string", "description": "res:// or repo path of the .gd script"},
      "out_dir": {"type": "string", "description": "repo-relative folder the script writes its pictures to"},
      "project": {"type": "string"}, "args": {"type": "array", "items": {"type": "string"}}}),
]
REQUIRED = {"blendini": ["subcommand"], "job_status": ["id"], "shot": ["script", "out_dir"]}


# ---------- JSON-RPC over stdio ----------

def tool_list():
    return [{"name": n, "description": d,
             "inputSchema": {"type": "object", "properties": props, "required": REQUIRED.get(n, [])}}
            for n, _, d, props in TOOLS]


def call(name, args):
    fn = next((f for n, f, _, _ in TOOLS if n == name), None)
    if not fn:
        return {"content": [text(f"unknown tool {name}")], "isError": True}
    try:
        res = fn(args or {})
    except ToolError as e:
        return {"content": [text(str(e))], "isError": True}
    except Exception as e:  # report, never kill the server
        return {"content": [text(f"{type(e).__name__}: {e}")], "isError": True}
    content, is_error = res if isinstance(res, tuple) else (res, False)
    return {"content": content, "isError": bool(is_error)}


OUT_LOCK = threading.Lock()


def send(msg):
    with OUT_LOCK:
        sys.stdout.write(json.dumps(msg) + "\n")
        sys.stdout.flush()


def handle(msg):
    mid, method = msg.get("id"), msg.get("method")
    if mid is None:
        return  # a notification
    params = msg.get("params") or {}
    if method == "initialize":
        result = {"protocolVersion": params.get("protocolVersion", PROTOCOL), "capabilities": {"tools": {}},
                  "serverInfo": {"name": "gametools", "version": (PLUGIN_ROOT / "VERSION").read_text().strip()}}
    elif method == "tools/list":
        result = {"tools": tool_list()}
    elif method == "tools/call":
        result = call(params.get("name"), params.get("arguments"))
    elif method == "ping":
        result = {}
    else:
        send({"jsonrpc": "2.0", "id": mid, "error": {"code": -32601, "message": f"no method {method}"}})
        return
    send({"jsonrpc": "2.0", "id": mid, "result": result})


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "job":
        run_job(sys.argv[2])
        return
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", newline="\n")
        sys.stdin.reconfigure(encoding="utf-8")
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            msg = json.loads(line)
        except ValueError:
            send({"jsonrpc": "2.0", "id": None, "error": {"code": -32700, "message": "parse error"}})
            continue
        # tools/call can take minutes: answer each request on its own thread so ping and others still get through
        threading.Thread(target=handle, args=(msg,), daemon=True).start()


if __name__ == "__main__":
    main()
