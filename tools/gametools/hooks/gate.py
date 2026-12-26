#!/usr/bin/env python3
"""The Godot check gate: Claude Code hooks that run a game repo's check suites after Godot edits and hold the end of
a turn while any of them is red.

    gate.py start      SessionStart: remember HEAD, so the gate checks only what this session changes
    gate.py post       PostToolUse (async, asyncRewake): after a .gd/.tscn/.tres/.gdshader edit, wait for edits to
                       settle, run `run_suites.py --changed <session start>`, and wake Claude (exit 2) when red
    gate.py stop       Stop: if this session edited Godot files, wait for a running check, run one if the last edit
                       was never checked, then block the turn while red (or only warn, by option)
    gate.py status     status line segment:  CHECKS 32/32   CHECKS 30/32 p2_14   CHECKS RUN
    gate.py show       print the gate's state for the current repo (for people and the godot-checks skill)

Only repos with a gametools.toml are gated. The runner is the repo's own tools/gametools/godot/run_suites.py
(the vendored copy), else the plugin's. Every run is one at a time per repo, at low priority, on a few cores.

Options come from the plugin's userConfig as CLAUDE_PLUGIN_OPTION_* variables:
    GATE_MODE   block (default) | warn | off
    MAX_CORES   cores a check run may use (default 2)
    STOP_WAIT   seconds Stop waits for a running check (default 420)
    GODOT       path to the Godot console binary; else gametools.toml / $GODOT / PATH
State lives in $CLAUDE_PLUGIN_DATA/gate (else ~/.claude/gametools-gate).
"""
import hashlib
import json
import os
import subprocess
import sys
import time
from pathlib import Path

GODOT_SUFFIXES = (".gd", ".tscn", ".tres", ".gdshader", ".godot", ".cfg")
EDIT_TOOLS = {"Write", "Edit", "MultiEdit", "NotebookEdit"}
DEBOUNCE = float(os.environ.get("GATE_DEBOUNCE", "4"))
HERE = Path(__file__).resolve().parent
PLUGIN_ROOT = Path(os.environ.get("CLAUDE_PLUGIN_ROOT") or HERE.parent)


def opt(name, default):
    v = os.environ.get("CLAUDE_PLUGIN_OPTION_" + name, "")
    return v.strip() if v and v.strip() else default


# ---------- where things are ----------

def data_dir():
    d = os.environ.get("CLAUDE_PLUGIN_DATA")
    base = Path(d) if d else Path.home() / ".claude" / "gametools-gate"
    p = base / "gate"
    p.mkdir(parents=True, exist_ok=True)
    return p


def find_root(start):
    if not start:
        return None
    p = Path(start)
    try:
        p = p.resolve()
    except OSError:
        return None
    for d in (p, *p.parents):
        if (d / "gametools.toml").is_file():
            return d
    return None


def repo_dir(root):
    key = hashlib.sha1(str(root).lower().encode()).hexdigest()[:12]
    d = data_dir() / f"{root.name}-{key}"
    d.mkdir(parents=True, exist_ok=True)
    return d


def runner_for(root):
    own = root / "tools" / "gametools" / "godot" / "run_suites.py"
    return own if own.is_file() else PLUGIN_ROOT / "godot" / "run_suites.py"


# ---------- small json files ----------

def load(path, default=None):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {} if default is None else default


def save(path, obj):
    tmp = f"{path}.{os.getpid()}.tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(obj, f, indent=1)
    for _ in range(20):
        try:
            os.replace(tmp, path)
            return
        except PermissionError:  # Windows: a reader has it open for a moment
            time.sleep(0.05)
    os.replace(tmp, path)


def update(path, **changes):
    obj = load(path)
    obj.update(changes)
    save(path, obj)
    return obj


def read_stdin():
    try:
        raw = sys.stdin.read()
        return json.loads(raw) if raw.strip() else {}
    except ValueError:
        return {}


def git(root, *args):
    try:
        p = subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, timeout=20,
                           stdin=subprocess.DEVNULL)
        return p.returncode, p.stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return 1, ""


# ---------- one run at a time ----------

def pid_alive(pid):
    if not pid:
        return False
    if os.name == "nt":
        import ctypes
        h = ctypes.windll.kernel32.OpenProcess(0x1000, False, int(pid))  # PROCESS_QUERY_LIMITED_INFORMATION
        if not h:
            return False
        code = ctypes.c_ulong()
        ctypes.windll.kernel32.GetExitCodeProcess(h, ctypes.byref(code))
        ctypes.windll.kernel32.CloseHandle(h)
        return code.value == 259  # STILL_ACTIVE
    try:
        os.kill(int(pid), 0)
        return True
    except (OSError, ValueError):
        return False


class Lock:
    def __init__(self, d):
        self.path = d / "run.lock"
        self.held = False

    def acquire(self):
        for _ in range(2):
            try:
                fd = os.open(self.path, os.O_CREAT | os.O_EXCL | os.O_WRONLY)
                os.write(fd, str(os.getpid()).encode())
                os.close(fd)
                self.held = True
                return True
            except FileExistsError:
                if self.holder_alive():
                    return False
                try:
                    os.remove(self.path)  # left by a run that died
                except OSError:
                    return False
        return False

    def holder_alive(self):
        try:
            pid = int(Path(self.path).read_text().strip() or 0)
        except (OSError, ValueError):
            return False
        return pid_alive(pid)

    def release(self):
        if self.held:
            try:
                os.remove(self.path)
            except OSError:
                pass
            self.held = False


def throttle():
    """Low priority and a few cores for this process; Godot inherits both."""
    cores = max(1, int(opt("MAX_CORES", "2") or 2))
    if os.name == "nt":
        import ctypes
        from ctypes import wintypes
        k = ctypes.WinDLL("kernel32", use_last_error=True)
        # Handles are pointer sized: without these, ctypes cuts the pseudo-handle to 32 bits and both calls fail.
        k.GetCurrentProcess.restype = wintypes.HANDLE
        k.SetPriorityClass.argtypes = [wintypes.HANDLE, wintypes.DWORD]
        k.SetPriorityClass.restype = wintypes.BOOL
        k.SetProcessAffinityMask.argtypes = [wintypes.HANDLE, ctypes.c_size_t]
        k.SetProcessAffinityMask.restype = wintypes.BOOL
        h = k.GetCurrentProcess()
        if not k.SetPriorityClass(h, 0x00004000):  # BELOW_NORMAL_PRIORITY_CLASS, inherited by children
            print(f"gametools: could not lower priority (error {ctypes.get_last_error()})", file=sys.stderr)
        total = os.cpu_count() or cores
        if cores < total and not k.SetProcessAffinityMask(h, (1 << cores) - 1):
            print(f"gametools: could not limit cores (error {ctypes.get_last_error()})", file=sys.stderr)
    else:
        try:
            os.nice(10)
        except OSError:
            pass
        if hasattr(os, "sched_setaffinity"):
            try:
                allowed = sorted(os.sched_getaffinity(0))
                os.sched_setaffinity(0, set(allowed[:cores]))
            except OSError:
                pass


# ---------- running the suites ----------

def execute(root, select, out_name="last-run.json"):
    """Run run_suites.py with `select` (filters and flags) at low cost. Returns a result dict; touches no gate state."""
    d = repo_dir(root)
    out = d / out_name
    try:
        out.unlink()
    except OSError:
        pass
    cmd = [sys.executable, str(runner_for(root)), "--root", str(root), "--jobs", "1", "--json", str(out),
           "--logs", str(d / "logs"), *select]
    godot = opt("GODOT", "")
    if godot:
        cmd += ["--godot", godot]
    started = time.time()
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, cwd=str(root), timeout=3600,
                           encoding="utf-8", errors="replace", stdin=subprocess.DEVNULL)
        code, stdout = p.returncode, (p.stdout or "") + (p.stderr or "")
    except subprocess.TimeoutExpired:
        code, stdout = 1, "the check run passed its hour limit and was stopped"
    results = load(out, {}).get("results", [])
    failed = []
    for r in results:
        if r.get("status") in ("FAIL", "TIME", "ERR"):
            failed.append({"name": r["name"], "status": r["status"], "detail": r.get("detail", ""),
                           "log": r.get("log"), "lines": fail_lines(r.get("log"))})
    ran = [r for r in results if r.get("status") != "SKIP"]
    if code == 2 or (code != 0 and not results):
        status = "error"  # configuration problem or the runner itself broke: say so, never call it a pass
    elif failed or code != 0:
        status = "fail"
    else:
        status = "pass"
    return {"status": status, "exit_code": code, "seconds": round(time.time() - started, 1), "total": len(ran),
            "passed": len(ran) - len(failed), "failed": failed, "results": results,
            "tail": "\n".join(stdout.strip().splitlines()[-6:]), "output": stdout}


def run_checks(root, base):
    """Run the suites this session's changes need. Returns the state dict that was saved."""
    d = repo_dir(root)
    seq = load(d / "state.json").get("seq", 0)
    update(d / "state.json", status="running", started=time.time(), run_seq=seq, runner_pid=os.getpid())
    r = execute(root, ["--changed", base or "HEAD"])
    return update(d / "state.json", status=r["status"], finished=time.time(), seconds=r["seconds"],
                  checked_seq=seq, base=base, total=r["total"], passed=r["passed"], failed=r["failed"],
                  tail=r["tail"], runner_pid=None, repo=str(root))


def fail_lines(log, limit=4):
    if not log:
        return []
    try:
        with open(log, encoding="utf-8", errors="replace") as f:
            lines = [ln.rstrip() for ln in f if ln.lstrip().startswith(("FAIL", "SCRIPT ERROR", "Parse Error"))]
        return lines[:limit]
    except OSError:
        return []


def run_until_settled(root, base):
    """Run, and run again while edits arrived during the run. Caller holds the lock."""
    d = repo_dir(root)
    while True:
        state = run_checks(root, base)
        if load(d / "state.json").get("seq", 0) == state.get("checked_seq"):
            return state


# ---------- what people and Claude read ----------

def summary(state, root):
    name = root.name
    if state.get("status") == "error":
        return (f"GATE ERROR · {name} · the check runner could not run\n{state.get('tail', '')}\n"
                "Fix the runner or gametools.toml; an error is never a pass.")
    lines = [f"GATE HELD · {name} · checks {state.get('passed', 0)}/{state.get('total', 0)} red"]
    for f in state.get("failed", [])[:6]:
        lines.append(f"  {f['status']:<4} {f['name']}  {f.get('detail', '')}".rstrip())
        for ln in f.get("lines", [])[:3]:
            lines.append(f"         {ln.strip()}")
        if f.get("log"):
            lines.append(f"         log: {f['log']}")
    lines.append("Fix the failing checks before ending the turn. If a suite was already red before this session, "
                 "say so with the evidence (run it on the session's starting commit).")
    return "\n".join(lines)


def edited_godot_file(event):
    if event.get("tool_name") not in EDIT_TOOLS:
        return None
    ti = event.get("tool_input") or {}
    path = ti.get("file_path") or ti.get("notebook_path") or ""
    if not path.lower().endswith(GODOT_SUFFIXES):
        return None
    if not os.path.isabs(path):
        path = os.path.join(event.get("cwd") or os.getcwd(), path)
    return path


# ---------- hook entry points ----------

def session_file(root, sid):
    d = repo_dir(root) / "sessions"
    d.mkdir(exist_ok=True)
    return d / f"{(sid or 'none')[:64]}.json"


def cmd_start(event):
    root = find_root(os.environ.get("CLAUDE_PROJECT_DIR") or event.get("cwd"))
    if not root:
        return 0
    sf = session_file(root, event.get("session_id"))
    if not sf.exists():
        code, head = git(root, "rev-parse", "HEAD")
        save(sf, {"base": head if code == 0 else "HEAD", "edited": False, "started": time.time()})
    prune_sessions(root)
    return 0


def prune_sessions(root, days=14):
    cutoff = time.time() - days * 86400
    for f in (repo_dir(root) / "sessions").glob("*.json"):
        try:
            if f.stat().st_mtime < cutoff:
                f.unlink()
        except OSError:
            pass


def session_base(root, sid):
    sf = session_file(root, sid)
    s = load(sf)
    if not s:
        s = {"base": "HEAD", "edited": False, "started": time.time()}
    return sf, s


def cmd_post(event):
    if opt("GATE_MODE", "block") == "off":
        return 0
    path = edited_godot_file(event)
    if not path:
        return 0
    root = find_root(os.path.dirname(path))
    if not root:
        return 0
    d = repo_dir(root)
    sf, s = session_base(root, event.get("session_id"))
    s["edited"] = True
    s["last_edit"] = time.time()
    save(sf, s)
    st = load(d / "state.json")
    my_seq = st.get("seq", 0) + 1
    update(d / "state.json", seq=my_seq, edited=time.time())

    time.sleep(DEBOUNCE)  # a burst of edits becomes one run, done by the last edit's hook
    if load(d / "state.json").get("seq") != my_seq:
        return 0
    if load(d / "state.json").get("checked_seq", 0) >= my_seq:
        return 0  # the Stop hook already checked this edit
    lock = Lock(d)
    if not lock.acquire():
        return 0  # a run is going; it reruns itself when it sees a newer edit
    try:
        if load(d / "state.json").get("checked_seq", 0) >= my_seq:
            return 0
        throttle()
        state = run_until_settled(root, s.get("base"))
    finally:
        lock.release()
    if state["status"] == "pass":
        return 0
    print(summary(state, root), file=sys.stderr)
    return 2  # asyncRewake: Claude is woken with the summary


def cmd_stop(event):
    mode = opt("GATE_MODE", "block")
    if mode == "off":
        return 0
    root = find_root(os.environ.get("CLAUDE_PROJECT_DIR") or event.get("cwd"))
    if not root:
        return 0
    sf, s = session_base(root, event.get("session_id"))
    if not s.get("edited"):
        return 0  # this session touched no Godot file: nothing to gate
    d = repo_dir(root)
    lock = Lock(d)
    deadline = time.time() + float(opt("STOP_WAIT", "420"))
    while lock.holder_alive() and time.time() < deadline:
        time.sleep(2)
    if lock.holder_alive():
        state = load(d / "state.json")
        return emit_stop(mode, event, s, sf, d, root, state, running=True)
    state = load(d / "state.json")
    if state.get("checked_seq") != state.get("seq") or state.get("status") in (None, "running"):
        if lock.acquire():
            try:
                throttle()
                state = run_until_settled(root, s.get("base"))
            finally:
                lock.release()
    return emit_stop(mode, event, s, sf, d, root, state)


def emit_stop(mode, event, s, sf, d, root, state, running=False):
    if running:
        reason = (f"GATE HELD · {root.name} · checks still running after {opt('STOP_WAIT', '420')}s\n"
                  "Wait for the result (it wakes you), then end the turn.")
        msg = {"systemMessage": reason} if mode == "warn" else {"decision": "block", "reason": reason}
        print(json.dumps(msg))
        return 0
    if state.get("status") == "pass":
        return 0
    text = summary(state, root)
    if mode == "warn":
        print(json.dumps({"systemMessage": text}))
        return 0
    seq = state.get("seq", 0)
    if event.get("stop_hook_active") and s.get("blocked_seq") == seq:
        # Claude was held once, changed nothing, and is stopping again: let the turn end, loudly.
        print(json.dumps({"systemMessage": "GATE RELEASED with checks red (no edits after the hold)\n" + text}))
        return 0
    s["blocked_seq"] = seq
    save(sf, s)
    print(json.dumps({"decision": "block", "reason": text}))
    return 0


ANSI = {"gfp": "38;2;45;214;140", "amber": "38;2;232;162;59", "cherry": "38;2;240;102;138", "muted": "38;2;138;156;148"}


def paint(channel, text, inverse=False):
    if os.environ.get("NO_COLOR"):
        return text
    return f"\x1b[{'7;' if inverse else ''}{ANSI[channel]}m{text}\x1b[0m"


def cmd_status(event):
    ws = (event.get("workspace") or {}).get("current_dir") or event.get("cwd") or os.getcwd()
    root = find_root(ws)
    if not root:
        return 0
    st = load(repo_dir(root) / "state.json")
    if not st or "status" not in st:
        sys.stdout.write(paint("muted", "CHECKS ·"))
    elif Lock(repo_dir(root)).holder_alive():
        sys.stdout.write(paint("amber", "CHECKS RUN"))
    elif st["status"] == "pass":
        sys.stdout.write(paint("gfp", f"CHECKS {st.get('passed', 0)}/{st.get('total', 0)}"))
    elif st["status"] == "error":
        sys.stdout.write(paint("cherry", " CHECKS ERR ", inverse=True))
    else:
        names = " ".join(f["name"] for f in st.get("failed", [])[:2])
        sys.stdout.write(paint("cherry", f" CHECKS {st.get('passed', 0)}/{st.get('total', 0)} ", inverse=True)
                         + " " + paint("cherry", names))
    if st.get("checked_seq") != st.get("seq") and st.get("status") != "running":
        sys.stdout.write(paint("muted", " (stale)"))
    return 0


def cmd_show(_event):
    root = find_root(os.getcwd())
    if not root:
        print("no gametools.toml at or above this folder: the gate is off here")
        return 0
    st = load(repo_dir(root) / "state.json")
    print(json.dumps({"repo": str(root), "mode": opt("GATE_MODE", "block"), "state": st,
                      "running": Lock(repo_dir(root)).holder_alive()}, indent=1))
    return 0


def main(argv):
    cmd = argv[1] if len(argv) > 1 else ""
    fn = {"start": cmd_start, "post": cmd_post, "stop": cmd_stop, "status": cmd_status, "show": cmd_show}.get(cmd)
    if not fn:
        print(__doc__, file=sys.stderr)
        return 0
    event = read_stdin() if cmd != "show" else {}
    try:
        return fn(event)
    except Exception as e:  # a broken gate must say so, not wedge the session
        print(f"gametools gate: {type(e).__name__}: {e}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
