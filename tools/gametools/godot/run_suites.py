#!/usr/bin/env python3
"""Run a repo's headless Godot check suites, each one alone, with a hard time limit.

    python run_suites.py                     every suite gametools.toml names or discovers
    python run_suites.py p2_16 meteor        only suites whose name or script path contains one of these
    python run_suites.py --changed           only suites whose watched paths changed (uncommitted work, and commits
                                             since the default branch when it can be found)
    python run_suites.py --changed main      the same, against a branch, tag or commit you name
    python run_suites.py --list              what would run, and what each suite watches
    python run_suites.py --godot PATH        which Godot to use (else $GODOT, [checks] godot, then PATH)
    python run_suites.py --timeout 60        a different limit for every suite, in seconds
    python run_suites.py --real-time         no fixed clock (the default is --fixed-fps from [checks] fixed_fps)
    python run_suites.py --jobs 4            run suites of different projects side by side
    python run_suites.py --prepare           rebuild each project's class cache first
    python run_suites.py --sync-base         refresh the repo's copies of check_base.gd from this folder

A suite is a script that extends SceneTree, prints PASS/FAIL lines and quits with its failure count. A suite that
hits a script error in async code never calls quit(), so Godot would sit there for ever: this runner watches the
output, kills the suite at the first script or parse error, and kills any suite that runs past its limit. It exits
1 if any suite failed, 2 if the configuration is wrong.

The repo's gametools.toml says what the suites are:

    [godot]
    version = "4.8"                       the Godot this repo is on; one of another version is passed over (or, when
                                          named with --godot, used with a note)

    [checks]
    project = "game"                      default Godot project (else [blendini] project, else the repo root)
    godot = ["D:/tools/godot_console.exe"]   places to look for Godot after --godot and $GODOT
    fixed_fps = 60                        0 runs every suite in real time
    timeout = 300                         seconds, per suite
    discover = ["slices/*/tests/run.gd"]  every match is a suite, in the project folder above it
    watch_all = ["src/swarm/"]            a change here reruns everything under --changed
    script_errors = "fail"                "ignore" lets a suite carry on past SCRIPT ERROR lines
    done_marks = []                       when set, a suite passes only if its output contains one of these
    prepare = "import"                    how a project's .godot is built the first time: "import", "editor"
                                          (--headless --editor --quit) or "none"
    base_copies = ["game/tools/checks/check_base.gd"]   copies of check_base.gd this repo keeps inside a project

    [suites.p2_16]
    script = "game/tools/checks/p2_16_checks.gd"       repo-relative, or res:// in the suite's project
    watch = ["game/scripts/boons/", "game/data/boons/"]   paths (a trailing / means a folder; globs work)
    timeout = 600                         optional, as are: project, real_time, args, script_errors, skip = "why"
"""
import argparse
import concurrent.futures
import fnmatch
import glob
import json
import os
import queue
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

try:
    import tomllib
except ImportError:  # Python < 3.11
    sys.exit("run_suites.py needs Python 3.11 or newer (for tomllib).")

HERE = Path(__file__).resolve().parent
ERROR_MARKS = ("SCRIPT ERROR", "Parse Error", "Failed to load script", "Failed to compile")
PASS_LINE = re.compile(r"^\s*PASS\b")
FAIL_LINE = re.compile(r"^\s*FAIL\b")
GRACE = 0.6  # seconds of output kept after a script error, so the log holds its backtrace


class ConfigError(Exception):
    pass


# ---------- configuration ----------

def find_root(start):
    """The nearest folder at or above `start` holding a gametools.toml."""
    p = Path(start).resolve()
    for d in (p, *p.parents):
        if (d / "gametools.toml").is_file():
            return d
    raise ConfigError(f"no gametools.toml at or above {p}")


def load_config(root):
    path = Path(root) / "gametools.toml"
    try:
        with open(path, "rb") as f:
            return tomllib.load(f)
    except tomllib.TOMLDecodeError as e:
        raise ConfigError(f"{path}: {e}")


def project_of(root, script_path):
    """The Godot project folder a script file sits in: the nearest folder above it with a project.godot."""
    d = script_path.parent
    while True:
        if (d / "project.godot").is_file():
            return d
        if d == root or d == d.parent:
            return None
        d = d.parent


class Suite:
    def __init__(self, name, project, res, script_file, watch, timeout, real_time, args, script_errors, skip,
                 about=""):
        self.name = name
        self.project = project          # absolute Path
        self.res = res                  # res:// path of the script
        self.script_file = script_file  # absolute Path
        self.watch = watch              # repo-relative patterns
        self.timeout = timeout
        self.real_time = real_time
        self.args = args
        self.script_errors = script_errors
        self.skip = skip
        self.about = about              # one line on what the suite covers, shown by --list


def rel(root, p):
    return Path(p).resolve().relative_to(root).as_posix()


def build_suites(root, conf):
    """Every suite the config names or discovers, in config order then discovery order."""
    checks = conf.get("checks", {})
    default_project = checks.get("project") or conf.get("blendini", {}).get("project") or "."
    default_timeout = float(checks.get("timeout", 300))
    default_errors = checks.get("script_errors", "fail")
    if default_errors not in ("fail", "ignore"):
        raise ConfigError(f'[checks] script_errors must be "fail" or "ignore", not {default_errors!r}')

    suites = []
    seen_files = set()

    for name, entry in conf.get("suites", {}).items():
        if "script" not in entry:
            raise ConfigError(f"[suites.{name}] has no script")
        script = str(entry["script"])
        project = (root / entry.get("project", default_project)).resolve()
        if script.startswith("res://"):
            res = script
            script_file = project / script[len("res://"):]
        else:
            script_file = (root / script).resolve()
            if "project" not in entry:
                found = project_of(root, script_file)
                project = found or project
            try:
                res = "res://" + script_file.relative_to(project).as_posix()
            except ValueError:
                raise ConfigError(f"[suites.{name}] script {script} is not inside its project {rel(root, project) or '.'}")
        if not (project / "project.godot").is_file():
            raise ConfigError(f"[suites.{name}] project {project} has no project.godot")
        if not script_file.is_file():
            raise ConfigError(f"[suites.{name}] script not found: {script}")
        errors = entry.get("script_errors", default_errors)
        if errors not in ("fail", "ignore"):
            raise ConfigError(f'[suites.{name}] script_errors must be "fail" or "ignore", not {errors!r}')
        suites.append(Suite(name, project, res, script_file, list(entry.get("watch", [])),
                            float(entry.get("timeout", default_timeout)), bool(entry.get("real_time", False)),
                            [str(a) for a in entry.get("args", [])], errors, entry.get("skip"),
                            str(entry.get("about", ""))))
        seen_files.add(script_file)

    found = []
    for pattern in checks.get("discover", []):
        for match in sorted(glob.glob(str(root / pattern), recursive=True)):
            script_file = Path(match).resolve()
            if script_file in seen_files or not script_file.is_file():
                continue
            project = project_of(root, script_file)
            if project is None:
                raise ConfigError(f"[checks] discover matched {rel(root, script_file)}, which is in no Godot project")
            seen_files.add(script_file)
            found.append((project, script_file))
    per_project = {}
    for project, _ in found:
        per_project[project] = per_project.get(project, 0) + 1
    taken = {s.name for s in suites}
    for project, script_file in found:
        if project == root:
            name = script_file.stem
        elif per_project[project] == 1:
            name = project.name
        else:
            name = f"{project.name}:{script_file.stem}"
        if name in taken:
            name = rel(root, script_file)
        taken.add(name)
        # A discovered suite watches its whole project, or nothing (always runs) when the project is the repo root.
        watch = [] if project == root else [rel(root, project) + "/"]
        suites.append(Suite(name, project, "res://" + script_file.relative_to(project).as_posix(), script_file, watch,
                            default_timeout, False, [], default_errors, None))
    return suites


# ---------- choosing what to run ----------

def matches(pattern, path):
    """Does a repo-relative path fall under a watch pattern? 'dir/' is a folder, globs work, anything else is a file
    or a folder named exactly."""
    pattern = pattern.replace("\\", "/")
    if pattern.endswith("/"):
        return path.startswith(pattern)
    if any(c in pattern for c in "*?["):
        return fnmatch.fnmatchcase(path, pattern)
    return path == pattern or path.startswith(pattern + "/")


def git(root, *args):
    r = subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, stdin=subprocess.DEVNULL)
    return r.returncode, r.stdout


def default_base(root, conf):
    base = conf.get("checks", {}).get("base")
    if base:
        return base
    code, out = git(root, "symbolic-ref", "--quiet", "--short", "refs/remotes/origin/HEAD")
    return out.strip() if code == 0 and out.strip() else None


def changed_files(root, base):
    """Repo-relative paths that differ from `base` (commits since the merge base), plus uncommitted and untracked
    work. Returns (files, note)."""
    files = set()
    note = "uncommitted work only"
    if base:
        code, out = git(root, "diff", "--name-only", f"{base}...HEAD")
        if code == 0:
            files.update(out.split("\n"))
            note = f"since {base}, plus uncommitted work"
        else:
            note = f"could not compare with {base}: uncommitted work only"
    for args in (("diff", "--name-only", "HEAD"), ("ls-files", "--others", "--exclude-standard")):
        code, out = git(root, *args)
        if code == 0:
            files.update(out.split("\n"))
    files.discard("")
    return sorted(files), note


def select_changed(root, conf, suites, files):
    watch_all = conf.get("checks", {}).get("watch_all", [])
    for f in files:
        for pattern in watch_all:
            if matches(pattern, f):
                return suites, f"{f} is under watch_all ({pattern}): every suite runs"
    chosen = []
    for s in suites:
        own = rel(root, s.script_file)
        if not s.watch or any(f == own or any(matches(p, f) for p in s.watch) for f in files):
            chosen.append(s)
    return chosen, None


# ---------- running ----------

def godot_version(path):
    """'4.8.stable.official.6b1d9928d' from a Godot binary, or '' when it does not answer."""
    try:
        out = subprocess.run([str(path), "--version"], capture_output=True, text=True, timeout=60,
                             stdin=subprocess.DEVNULL).stdout
    except (OSError, subprocess.TimeoutExpired):
        return ""
    lines = [line.strip() for line in out.splitlines() if re.match(r"\s*\d+\.\d+", line)]
    return lines[0] if lines else ""


def is_version(have, wanted):
    """Is '4.8.stable...' the pinned '4.8'? '4.8.1.stable...' is another version."""
    return have == wanted or re.match(re.escape(wanted) + r"\.[a-z]", have) is not None


def find_godot(given, conf):
    """The Godot to use. With [godot] version set, one of another version is passed over, so an old install that comes
    first on the PATH never runs (or rewrites) a project that has moved on. --godot PATH is taken at its word."""
    wanted = str(conf.get("godot", {}).get("version", ""))
    wrong = []
    for c in (given, os.environ.get("GODOT"), *conf.get("checks", {}).get("godot", []), "godot", "godot4",
              *([f"godot-{wanted}"] if wanted else [])):
        found = c and (str(c) if Path(c).is_file() else shutil.which(c))
        if not found:
            continue
        have = godot_version(found) if wanted else ""
        if not wanted or is_version(have, wanted):
            return found
        if c == given:
            print(f"note: this repo is on Godot {wanted}, but --godot is {have or 'silent about its version'}",
                  file=sys.stderr)
            return found
        wrong.append(f"{found} is {have or 'silent about its version'}")
    if wrong:
        raise ConfigError(f"this repo is on Godot {wanted} ([godot] version), but {'; '.join(wrong)}. "
                          f"Pass --godot PATH, set GODOT, or add the right one to [checks] godot")
    raise ConfigError("no Godot found: pass --godot PATH, set GODOT, or list it under [checks] godot")


def kill_tree(proc):
    """Stop Godot and anything it started. Windows' console build is a launcher with the real engine as its child."""
    try:
        if os.name == "nt":
            subprocess.run(["taskkill", "/F", "/T", "/PID", str(proc.pid)], capture_output=True)
        else:
            os.killpg(proc.pid, signal.SIGKILL)
    except (ProcessLookupError, PermissionError):
        pass
    try:
        proc.kill()
    except ProcessLookupError:
        pass


# ---------- reins: let the kill switch see what we start ----------
# The `reins` plugin ends every process Claude started (`/reins:stop`). A run started from a hook is not
# under a tool shell, so it tells reins about itself: one small file per process in ~/.claude/reins/jobs. Only when
# reins is in use (its folder exists) and only when Claude started this run.

def proc_started(pid):
    """A process's start time in the form reins compares (None if it cannot be read)."""
    try:
        if os.name == "nt":
            import ctypes
            from ctypes import wintypes
            k = ctypes.WinDLL("kernel32", use_last_error=True)
            k.OpenProcess.restype = wintypes.HANDLE
            k.OpenProcess.argtypes = [wintypes.DWORD, wintypes.BOOL, wintypes.DWORD]
            k.GetProcessTimes.argtypes = [wintypes.HANDLE] + [ctypes.POINTER(wintypes.FILETIME)] * 4
            k.CloseHandle.argtypes = [wintypes.HANDLE]
            h = k.OpenProcess(0x1000, False, pid)
            if not h:
                return None
            c, x, kt, ut = (wintypes.FILETIME() for _ in range(4))
            ok = k.GetProcessTimes(h, ctypes.byref(c), ctypes.byref(x), ctypes.byref(kt), ctypes.byref(ut))
            k.CloseHandle(h)
            return ((c.dwHighDateTime << 32) | c.dwLowDateTime) / 1e7 if ok else None
        if os.path.isdir("/proc/self"):
            stat = Path("/proc", str(pid), "stat").read_text()
            return float(stat[stat.rindex(")") + 2:].split()[19])
        out = subprocess.run(["ps", "-o", "lstart=", "-p", str(pid)], capture_output=True, text=True,
                             stdin=subprocess.DEVNULL).stdout.strip()
        return time.mktime(time.strptime(out, "%a %b %d %H:%M:%S %Y")) if out else None
    except (OSError, ValueError):
        return None


def reins_jobs_dir():
    if not any(os.environ.get(v) for v in ("CLAUDECODE", "CLAUDE_PROJECT_DIR", "CLAUDE_PLUGIN_DATA")):
        return None  # a run a person started by hand is not Claude's to end
    d = Path(os.environ.get("REINS_HOME") or Path.home() / ".claude" / "reins") / "jobs"
    return d if d.is_dir() else None


def reins_register(pid, label):
    """Returns the note's path (to remove when the process ends), or None."""
    try:
        d = reins_jobs_dir()
        started = proc_started(pid) if d else None
        if started is None:
            return None
        f = d / f"{pid}.json"
        f.write_text(json.dumps({"pid": pid, "started": started, "name": "gametools", "label": label}),
                     encoding="utf-8")
        return f
    except OSError:
        return None


def reins_forget(note):
    try:
        if note:
            note.unlink()
    except OSError:
        pass


def run_process(cmd, limit, log_path, error_marks=(), on_line=None):
    """Runs cmd, copying its output to log_path. Returns (status, exit_code, seconds, lines) where status is 'exit',
    'timeout' or 'error' (an error mark appeared and the process was stopped)."""
    started = time.monotonic()
    kwargs = {}
    if os.name == "nt":
        kwargs["creationflags"] = getattr(subprocess, "CREATE_NEW_PROCESS_GROUP", 0)
    else:
        kwargs["start_new_session"] = True
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                            text=True, encoding="utf-8", errors="replace", **kwargs)
    note = reins_register(proc.pid, "godot check · " + os.getcwd())
    lines_q = queue.Queue()

    def pump():
        for line in proc.stdout:
            lines_q.put(line)
        lines_q.put(None)

    threading.Thread(target=pump, daemon=True).start()
    lines = []
    status = "exit"
    stop_at = None
    with open(log_path, "w", encoding="utf-8") as log:
        log.write("$ " + " ".join(cmd) + "\n")
        while True:
            now = time.monotonic()
            if stop_at is not None and now >= stop_at:
                kill_tree(proc)
                break
            if now - started > limit:
                status = "timeout"
                kill_tree(proc)
                break
            try:
                line = lines_q.get(timeout=0.1)
            except queue.Empty:
                continue
            if line is None:
                break
            log.write(line)
            line = line.rstrip("\r\n")
            lines.append(line)
            if on_line:
                on_line(line)
            if stop_at is None and any(mark in line for mark in error_marks):
                status = "error"
                stop_at = time.monotonic() + GRACE
        # Whatever was already printed when the process was stopped.
        while True:
            try:
                line = lines_q.get(timeout=0.2 if status != "exit" else 0.0)
            except queue.Empty:
                break
            if line is None:
                break
            log.write(line)
            lines.append(line.rstrip("\r\n"))
    try:
        code = proc.wait(timeout=10)
    except subprocess.TimeoutExpired:
        kill_tree(proc)
        code = None
    try:
        proc.stdout.close()
    except OSError:
        pass
    reins_forget(note)
    return status, code, time.monotonic() - started, lines


class Result:
    def __init__(self, suite, status, seconds, detail="", passed=0, failed=0, fail_lines=(), log=None, exit_code=None):
        self.suite = suite
        self.status = status  # PASS, FAIL, TIME, ERR, SKIP
        self.seconds = seconds
        self.detail = detail
        self.passed = passed
        self.failed = failed
        self.fail_lines = list(fail_lines)
        self.log = log
        self.exit_code = exit_code

    @property
    def ok(self):
        return self.status in ("PASS", "SKIP")

    def as_dict(self, root):
        return {"name": self.suite.name, "status": self.status, "seconds": round(self.seconds, 2),
                "detail": self.detail, "passed": self.passed, "failed": self.failed, "exit_code": self.exit_code,
                "script": rel(root, self.suite.script_file), "log": str(self.log) if self.log else None}


ART_SUFFIXES = {".glb", ".gltf", ".png", ".jpg", ".jpeg", ".webp", ".svg", ".wav", ".ogg", ".mp3", ".ttf", ".otf"}
PREPARE_STAMP = "gametools_prepared"


def newest_art(project):
    """The newest modification time among a project's importable files, or 0 when it has none."""
    newest = 0.0
    for folder, dirs, files in os.walk(project):
        dirs[:] = [d for d in dirs if not d.startswith(".")]
        for f in files:
            if os.path.splitext(f)[1].lower() in ART_SUFFIXES:
                try:
                    newest = max(newest, os.path.getmtime(os.path.join(folder, f)))
                except OSError:
                    pass
    return newest


def prepare_project(godot, project, mode, log_dir, force=False):
    """Build a project's .godot (imports and the class_name cache) when it has none, or when art in the project is
    newer than the last time this ran (a .glb swapped under a stale import loads as null). Returns a note or None."""
    if mode == "none":
        return None
    cache = project / ".godot" / "global_script_class_cache.cfg"
    stamp = project / ".godot" / PREPARE_STAMP
    why = "first run"
    if not force and cache.is_file():
        mark = stamp if stamp.is_file() else cache
        if newest_art(project) <= mark.stat().st_mtime:
            if not stamp.is_file():
                stamp.touch()
            return None
        why = "art changed since the last import"
    cmd = [godot, "--headless", "--path", str(project)]
    cmd += ["--editor", "--quit"] if mode == "editor" else ["--import"]
    log_path = log_dir / f"prepare-{project.name or 'root'}.log"
    status, code, seconds, _ = run_process(cmd, 900, log_path)
    if status == "timeout":
        return f"preparing {project.name} did not finish in 900s (log: {log_path})"
    if (project / ".godot").is_dir():
        stamp.touch()
    return f"prepared {project.name} in {seconds:.0f}s ({'--prepare' if force else why})"


def stale_watches(root, conf, suites):
    """Watch patterns that match nothing on disk: a renamed folder silently stops triggering its suites."""
    out = []
    def exists(pattern):
        return bool(glob.glob(str(root / pattern.rstrip("/")), recursive=True))
    for pattern in conf.get("checks", {}).get("watch_all", []):
        if not exists(pattern):
            out.append(("[checks] watch_all", pattern))
    for s in suites:
        for pattern in s.watch:
            if not exists(pattern):
                out.append((f"[suites.{s.name}]", pattern))
    return out


def run_suite(godot, suite, conf, args, log_dir):
    if suite.skip:
        return Result(suite, "SKIP", 0.0, str(suite.skip))
    checks = conf.get("checks", {})
    fps = int(checks.get("fixed_fps", 60))
    cmd = [godot, "--headless"]
    if fps and not (suite.real_time or args.real_time):
        cmd += ["--fixed-fps", str(fps)]
    cmd += ["--path", str(suite.project), "--script", suite.res]
    if suite.args:
        cmd += ["--", *suite.args]
    limit = args.timeout if args.timeout else suite.timeout
    marks = tuple(checks.get("error_marks", ERROR_MARKS)) if suite.script_errors == "fail" else ()
    log_path = log_dir / (re.sub(r"[^A-Za-z0-9_.-]+", "_", suite.name) + ".log")
    status, code, seconds, lines = run_process(cmd, limit, log_path, marks)

    passed = sum(1 for l in lines if PASS_LINE.match(l))
    fail_lines = [l.strip() for l in lines if FAIL_LINE.match(l)]
    common = dict(passed=passed, failed=len(fail_lines), fail_lines=fail_lines, log=log_path, exit_code=code)
    if status == "timeout":
        return Result(suite, "TIME", seconds, f"killed after {limit:.0f}s", **common)
    if status == "error":
        first = next((l.strip() for l in lines if any(m in l for m in marks)), "script error")
        return Result(suite, "ERR", seconds, first, **common)
    done_marks = checks.get("done_marks", [])
    if code != 0:
        detail = f"{len(fail_lines)} failed" if fail_lines else "no FAIL lines"
        return Result(suite, "FAIL", seconds, f"{detail}, exit code {code}", **common)
    if fail_lines:
        return Result(suite, "FAIL", seconds, f"{len(fail_lines)} FAIL lines but exit code 0", **common)
    if done_marks and not any(m in l for l in lines for m in done_marks):
        return Result(suite, "FAIL", seconds, "ended without a done mark", **common)
    return Result(suite, "PASS", seconds, f"{passed} checks" if passed else "", **common)


def report(result, verbose_fail=True):
    print(f"{result.status:<4}  {result.suite.name:<28} {result.seconds:6.1f}s  {result.detail}", flush=True)
    if not result.ok and verbose_fail:
        for l in result.fail_lines[:12]:
            print(f"        {l}")
        if len(result.fail_lines) > 12:
            print(f"        ... {len(result.fail_lines) - 12} more")
        if result.log:
            print(f"        log: {result.log}")


def sync_base(root, conf, write):
    """Compare (or refresh) the copies of check_base.gd a repo keeps inside its projects. Returns stale paths."""
    source = HERE / "check_base.gd"
    stale = []
    for copy in conf.get("checks", {}).get("base_copies", []):
        target = root / copy
        if target.is_file() and target.read_bytes() == source.read_bytes():
            continue
        stale.append(copy)
        if write:
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source, target)
    return stale


def main(argv=None):
    ap = argparse.ArgumentParser(description="Run headless Godot check suites.", add_help=True)
    ap.add_argument("filters", nargs="*", help="only suites whose name or script path contains one of these")
    ap.add_argument("--root", help="the repo (default: the nearest gametools.toml above the current folder)")
    ap.add_argument("--godot")
    ap.add_argument("--timeout", type=float, default=0.0)
    ap.add_argument("--real-time", action="store_true")
    ap.add_argument("--changed", nargs="?", const="", default=None, metavar="BASE")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--jobs", type=int, default=1)
    ap.add_argument("--fail-fast", action="store_true")
    ap.add_argument("--prepare", action="store_true")
    ap.add_argument("--sync-base", action="store_true")
    ap.add_argument("--logs", help="folder for per-suite logs (default: a folder under the system temp dir)")
    ap.add_argument("--json", help="write the results to this file")
    args = ap.parse_args(argv)

    try:
        root = Path(args.root).resolve() if args.root else find_root(os.getcwd())
        conf = load_config(root)
        suites = build_suites(root, conf)
    except (ConfigError, OSError) as e:
        print(f"run_suites: {e}", file=sys.stderr)
        return 2

    if args.sync_base:
        stale = sync_base(root, conf, write=True)
        print("check_base.gd copies refreshed: " + (", ".join(stale) if stale else "none were stale"))
        return 0
    stale = sync_base(root, conf, write=False)
    if stale:
        print(f"note: stale check_base.gd copies (run with --sync-base): {', '.join(stale)}")

    if args.filters:
        suites = [s for s in suites if any(f in s.name or f in rel(root, s.script_file) for f in args.filters)]
    if args.changed is not None:
        base = args.changed or default_base(root, conf)
        files, note = changed_files(root, base)
        suites, why = select_changed(root, conf, suites, files)
        print(f"--changed: {len(files)} changed paths ({note})" + (f"; {why}" if why else ""))

    if args.list:
        for s in suites:
            watch = ", ".join(s.watch) if s.watch else "(always runs)"
            skip = f"  SKIP: {s.skip}" if s.skip else ""
            about = f"\n{'':<28} {s.about}" if s.about else ""
            print(f"{s.name:<28} {rel(root, s.script_file)}{skip}{about}\n{'':<28} watches {watch}")
        print(f"{len(suites)} suites")
        for where, pattern in stale_watches(root, conf, suites):
            print(f"warning: {where} watches {pattern}, which matches nothing", file=sys.stderr)
        return 0
    if not suites:
        print("no suites to run")
        return 0

    try:
        godot = find_godot(args.godot, conf)
    except ConfigError as e:
        print(f"run_suites: {e}", file=sys.stderr)
        return 2
    log_dir = Path(args.logs) if args.logs else Path(tempfile.gettempdir()) / "gametools-suites" / root.name
    log_dir.mkdir(parents=True, exist_ok=True)

    mode = conf.get("checks", {}).get("prepare", "import")
    for project in dict.fromkeys(s.project for s in suites if not s.skip):
        note = prepare_project(godot, project, mode, log_dir, force=args.prepare)
        if note:
            print(f"note: {note}", flush=True)

    started = time.monotonic()
    results = []
    if args.jobs <= 1:
        for s in suites:
            r = run_suite(godot, s, conf, args, log_dir)
            results.append(r)
            report(r)
            if args.fail_fast and not r.ok:
                break
    else:
        # Suites of one project share its user:// files, so only one of them runs at a time.
        locks = {}
        for s in suites:
            locks.setdefault(s.project, threading.Lock())
        stop = threading.Event()

        def guarded(s):
            with locks[s.project]:
                if stop.is_set():
                    return None
                return run_suite(godot, s, conf, args, log_dir)

        with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
            for fut in concurrent.futures.as_completed([pool.submit(guarded, s) for s in suites]):
                r = fut.result()
                if r is None:
                    continue
                results.append(r)
                report(r)
                if args.fail_fast and not r.ok:
                    stop.set()
        order = {s.name: i for i, s in enumerate(suites)}
        results.sort(key=lambda r: order[r.suite.name])

    bad = [r for r in results if not r.ok]
    skipped = sum(1 for r in results if r.status == "SKIP")
    ran = len(results) - skipped
    total = time.monotonic() - started
    print(f"\n{ran} suites ran in {total:.0f}s: {ran - len(bad)} passed, {len(bad)} failed"
          + (f", {skipped} skipped" if skipped else "")
          + (f", {len(suites) - len(results)} not run" if len(results) < len(suites) else ""))
    if bad:
        print("failed: " + ", ".join(r.suite.name for r in bad))
    if args.json:
        with open(args.json, "w", encoding="utf-8") as f:
            json.dump({"root": str(root), "godot": godot, "seconds": round(total, 2),
                       "results": [r.as_dict(root) for r in results]}, f, indent=2)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
