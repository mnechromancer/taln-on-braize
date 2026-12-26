#!/usr/bin/env python3
"""gametools' own tests:  python3 tests/test_gametools.py   (needs godot on PATH or $GODOT; no Blender, no Docker)

- run_suites.py against tests/fixture: every way a suite can end, discovery, filters, --changed, --sync-base.
- blendini/entry.sh on the host (BLENDINI_ROOT) with a stand-in for Blender: the commands it would run, per config.
"""
import base64
import json
import os
import shutil
import stat
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FIXTURE = ROOT / "tests" / "fixture"
sys.path.insert(0, str(ROOT / "godot"))
import run_suites  # noqa: E402

GODOT = os.environ.get("GODOT") or shutil.which("godot") or shutil.which("godot4")


def docker_up():
    try:
        return subprocess.run(["docker", "info"], capture_output=True, timeout=20).returncode == 0
    except (OSError, subprocess.TimeoutExpired):
        return False


# blendini.ps1 has no host mode: on Windows the workshop tools only run with Docker up.
WORKSHOP = os.name != "nt" or docker_up()


def copy_fixture(to):
    shutil.copytree(FIXTURE, to, ignore=shutil.ignore_patterns(".godot", "*.uid"))
    return Path(to)


@unittest.skipUnless(GODOT, "no godot on PATH")
class Runner(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.mkdtemp(prefix="gametools-test-")
        cls.repo = copy_fixture(Path(cls.tmp) / "repo")
        cls.out = Path(cls.tmp) / "results.json"
        cls.proc = subprocess.run(
            [sys.executable, str(ROOT / "godot" / "run_suites.py"), "--root", str(cls.repo), "--godot", GODOT,
             "--json", str(cls.out), "--logs", str(Path(cls.tmp) / "logs")], capture_output=True, text=True)
        cls.results = {r["name"]: r for r in json.loads(cls.out.read_text())["results"]}

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.tmp, ignore_errors=True)

    def test_exit_code_is_one_when_a_suite_fails(self):
        self.assertEqual(self.proc.returncode, 1, self.proc.stdout + self.proc.stderr)

    def test_a_passing_suite_counts_its_checks(self):
        self.assertEqual(self.results["passes"]["status"], "PASS")
        self.assertEqual(self.results["passes"]["passed"], 2)

    def test_a_failing_suite_reports_its_fail_lines(self):
        self.assertEqual(self.results["fails"]["status"], "FAIL")
        self.assertEqual(self.results["fails"]["failed"], 1)
        self.assertEqual(self.results["fails"]["exit_code"], 1)
        self.assertIn("this one does not", self.proc.stdout)

    def test_a_suite_that_never_quits_is_killed_at_its_limit(self):
        r = self.results["hangs"]
        self.assertEqual(r["status"], "TIME")
        self.assertLess(r["seconds"], 8)

    def test_a_script_error_stops_the_suite_at_once(self):
        r = self.results["script_error"]
        self.assertEqual(r["status"], "ERR")
        self.assertIn("SCRIPT ERROR", r["detail"])
        self.assertLess(r["seconds"], 10)

    def test_a_skipped_suite_is_not_run_and_not_a_failure(self):
        self.assertEqual(self.results["skipped"]["status"], "SKIP")

    def test_a_discovered_suite_is_named_after_its_project(self):
        self.assertEqual(self.results["proj_a"]["status"], "PASS")
        self.assertEqual(self.results["proj_a"]["script"], "proj_a/tests/run.gd")

    def test_filters_pick_by_name_or_path(self):
        p = subprocess.run([sys.executable, str(ROOT / "godot" / "run_suites.py"), "--root", str(self.repo),
                            "--godot", GODOT, "passes", "proj_a"], capture_output=True, text=True)
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        self.assertIn("2 suites ran", p.stdout)

    def test_ignoring_script_errors_lets_the_time_limit_decide(self):
        conf = run_suites.load_config(self.repo)
        conf["suites"]["script_error"]["script_errors"] = "ignore"
        conf["suites"]["script_error"]["timeout"] = 3
        suite = next(s for s in run_suites.build_suites(self.repo, conf) if s.name == "script_error")
        args = run_suites.argparse.Namespace(timeout=0.0, real_time=False)
        r = run_suites.run_suite(GODOT, suite, conf, args, Path(self.tmp))
        self.assertEqual(r.status, "TIME")


class Selection(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="gametools-test-")
        self.repo = copy_fixture(Path(self.tmp) / "repo")
        self.conf = run_suites.load_config(self.repo)
        self.suites = run_suites.build_suites(self.repo, self.conf)

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def names(self, files):
        chosen, _ = run_suites.select_changed(self.repo, self.conf, self.suites, files)
        return [s.name for s in chosen]

    def test_patterns(self):
        m = run_suites.matches
        self.assertTrue(m("game/data/", "game/data/x.tres"))
        self.assertFalse(m("game/data/", "game/database.gd"))
        self.assertTrue(m("game/project.godot", "game/project.godot"))
        self.assertTrue(m("game/scripts", "game/scripts/a/b.gd"))
        self.assertFalse(m("game/scripts", "game/scripts2/b.gd"))
        self.assertTrue(m("game/**/*.tres", "game/data/boons/x.tres"))
        self.assertFalse(m("game/**/*.tres", "game/data/boons/x.gd"))

    def test_a_watched_folder_selects_its_suite_only(self):
        self.assertEqual(self.names(["proj_b/data/thing.tres"]), ["passes"])

    def test_a_suites_own_script_selects_it(self):
        self.assertEqual(self.names(["proj_b/checks/fails.gd"]), ["fails"])

    def test_a_discovered_suite_watches_its_project(self):
        self.assertEqual(self.names(["proj_a/anything.gd"]), ["proj_a"])

    def test_watch_all_selects_everything(self):
        self.assertEqual(len(self.names(["shared/lib.gd"])), len(self.suites))

    def test_an_unwatched_change_selects_nothing(self):
        self.assertEqual(self.names(["README.md"]), [])

    def test_changed_files_come_from_git(self):
        def git(*a):
            subprocess.run(["git", "-C", str(self.repo), "-c", "user.name=t", "-c", "user.email=t@example.invalid",
                            *a], check=True, capture_output=True)
        git("init", "-q", "-b", "main")
        git("add", "-A")
        git("commit", "-q", "-m", "base")
        git("checkout", "-q", "-b", "work")
        (self.repo / "proj_b" / "data").mkdir()
        (self.repo / "proj_b" / "data" / "new.tres").write_text("x")           # untracked
        (self.repo / "proj_a" / "tests" / "run.gd").write_text("extends SceneTree\n")  # modified
        git("add", "proj_a")
        git("commit", "-q", "-m", "change a")
        files, note = run_suites.changed_files(self.repo, "main")
        self.assertEqual(files, ["proj_a/tests/run.gd", "proj_b/data/new.tres"])
        self.assertIn("since main", note)
        self.assertEqual(self.names(files), ["passes", "proj_a"])

    def test_sync_base_finds_and_fixes_a_stale_copy(self):
        copy = self.repo / "proj_b" / "checks" / "check_base.gd"
        self.assertEqual(run_suites.sync_base(self.repo, self.conf, write=False), [])
        copy.write_text("# old\n")
        self.assertEqual(run_suites.sync_base(self.repo, self.conf, write=True), ["proj_b/checks/check_base.gd"])
        self.assertEqual(copy.read_bytes(), (ROOT / "godot" / "check_base.gd").read_bytes())

    def test_a_watch_path_that_matches_nothing_is_reported(self):
        before = run_suites.stale_watches(self.repo, self.conf, self.suites)
        self.assertNotIn((f"[suites.{self.suites[0].name}]", "proj_b/checks/"), before)
        self.suites[0].watch.append("proj_b/gone/")
        self.assertIn((f"[suites.{self.suites[0].name}]", "proj_b/gone/"),
                      run_suites.stale_watches(self.repo, self.conf, self.suites))

    def test_art_newer_than_the_last_import_prepares_again(self):
        project = self.repo / "proj_b"
        (project / ".godot").mkdir(exist_ok=True)
        cache = project / ".godot" / "global_script_class_cache.cfg"
        cache.write_text("")
        calls = []
        real = run_suites.run_process
        run_suites.run_process = lambda cmd, *a, **k: (calls.append(cmd), ("ok", 0, 0.0, []))[1]
        try:
            self.assertIsNone(run_suites.prepare_project("godot", project, "import", Path(self.tmp)))
            art = project / "new.png"
            art.write_bytes(b"x")
            later = time.time() + 60
            os.utime(art, (later, later))
            note = run_suites.prepare_project("godot", project, "import", Path(self.tmp))
        finally:
            run_suites.run_process = real
        self.assertEqual(len(calls), 1)
        self.assertIn("art changed", note)

    def test_config_mistakes_are_named(self):
        (self.repo / "gametools.toml").write_text('[suites.x]\nscript = "proj_b/checks/missing.gd"\n')
        with self.assertRaises(run_suites.ConfigError) as e:
            run_suites.build_suites(self.repo, run_suites.load_config(self.repo))
        self.assertIn("missing.gd", str(e.exception))


@unittest.skipUnless(shutil.which("bash"), "no bash")
class Entry(unittest.TestCase):
    """entry.sh on the host, with stand-ins for Blender and Godot that print their arguments."""

    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="gametools-test-"))
        self.repo = self.tmp / "repo"
        (self.repo / "tools").mkdir(parents=True)
        shutil.copytree(ROOT / "blendini", self.repo / "tools" / "gametools" / "blendini")
        shutil.copytree(ROOT / "godot", self.repo / "tools" / "gametools" / "godot")
        for proj in ("game", "slices/S1"):
            d = self.repo / proj
            (d / "tests").mkdir(parents=True)
            (d / "project.godot").write_text("config_version=5\n")
            (d / "tests" / "run.gd").write_text("extends SceneTree\n")
            (d / ".godot" / "imported").mkdir(parents=True)
            (d / ".godot" / "imported" / "x").write_text("")
            (d / ".godot" / "blendini_imported").write_text("")
        asset = self.repo / "art" / "rock" / "src"
        asset.mkdir(parents=True)
        (asset / "build_all.py").write_text("")
        (self.repo / "art" / "rock" / "rock.blend").write_text("")
        self.bin = self.tmp / "bin"
        self.bin.mkdir()
        for name in ("blender", "godot"):
            f = self.bin / name
            f.write_text('#!/usr/bin/env bash\nprintf "%s"' % name.upper() + ' ; printf " [%s]" "$@"; echo\n')
            f.chmod(f.stat().st_mode | stat.S_IEXEC)

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def conf(self, text):
        (self.repo / "gametools.toml").write_text(text)

    def run_entry(self, *args):
        env = dict(os.environ, BLENDINI_ROOT=str(self.repo), BLENDINI_DIR="tools/gametools/blendini",
                   BLENDER=str(self.bin / "blender"), GODOT=str(self.bin / "godot"))
        return subprocess.run(["bash", str(self.repo / "tools/gametools/blendini/entry.sh"), *args],
                              capture_output=True, text=True, env=env)

    def test_one_project_repo_leaves_the_project_out(self):
        self.conf('[blendini]\nproject = "game"  # the only one\n')
        p = self.run_entry("check", "game/tools/checks/p2_01_checks.gd", "--", "--seed=1")
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertIn("GODOT [--headless] [--path] [game] [--script] [res://tools/checks/p2_01_checks.gd] [--] [--seed=1]", p.stdout)

    def test_many_project_repo_names_the_project(self):
        self.conf("")
        p = self.run_entry("check", "slices/S1", "tests/run.gd")
        self.assertIn("GODOT [--headless] [--path] [slices/S1] [--script] [res://tests/run.gd]", p.stdout)
        p = self.run_entry("check", "slices/S1", "slices/S1/tests/run.gd")
        self.assertIn("[res://tests/run.gd]", p.stdout)
        p = self.run_entry("check", "tests/run.gd")
        self.assertEqual(p.returncode, 2)
        self.assertIn("name a Godot project folder first", p.stderr)

    def test_test_with_a_project_runs_its_run_gd(self):
        self.conf("")
        p = self.run_entry("test", "slices/S1")
        self.assertIn("GODOT [--headless] [--path] [slices/S1] [-s] [res://tests/run.gd]", p.stdout)

    def test_godot_runs_in_the_default_project(self):
        self.conf('[blendini]\nproject = "game"\n')
        self.assertIn("GODOT [--path] [game] [--version]", self.run_entry("godot", "--version").stdout)
        self.assertIn("GODOT [--path] [slices/S1] [--version]",
                      self.run_entry("godot", "--path", "slices/S1", "--version").stdout)
        self.conf("")
        self.assertIn("GODOT [--version]", self.run_entry("godot", "--version").stdout)

    def test_build_puts_the_kit_on_the_path_and_fails_on_errors(self):
        self.conf("")
        p = self.run_entry("build", "art/rock")
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertIn("BLENDER [-b] [--python-exit-code] [1] [--python-expr]", p.stdout)
        self.assertIn("tools/gametools/blendini/kit", p.stdout)
        self.assertIn("build_all.py", p.stdout)

    def test_lint_and_export_open_the_blend(self):
        self.conf("")
        p = self.run_entry("lint", "art/rock/rock.blend")
        self.assertIn("k.lint_or_exit()", p.stdout)
        p = self.run_entry("export", "art/rock/rock.blend", "out/rock.glb", "force")
        self.assertIn("out/rock.glb', force=True)", p.stdout)

    def test_import_runs_when_art_is_newer_than_the_stamp(self):
        self.conf('[blendini]\nproject = "game"\n')
        p = self.run_entry("check", "x.gd")
        self.assertNotIn("importing", p.stderr)
        stamp = self.repo / "game/.godot/blendini_imported"
        os.utime(stamp, (1, 1))
        (self.repo / "game" / "rock.glb").write_text("")
        p = self.run_entry("check", "x.gd")
        self.assertIn("art changed in game", p.stderr)
        (self.repo / "game" / "tmp").mkdir()
        os.utime(stamp, None)
        os.utime(self.repo / "game" / "rock.glb", (1, 1))
        (self.repo / "game" / "tmp" / "scratch.glb").write_text("")
        self.assertNotIn("importing", self.run_entry("check", "x.gd").stderr)

    def test_a_repo_adds_its_own_subcommands(self):
        self.conf('[blendini]\nproject = "game"\n')
        ext = self.repo / "tools" / "blendini.d"
        ext.mkdir()
        (ext / "audit.sh").write_text('# usage: blendini audit <glb> [flags]\n'
                                      'run "$GODOT_BIN" --headless --path "$DEFAULT_PROJECT" --script res://audit.gd -- "$@"\n')
        p = self.run_entry("audit", "a.glb", "--known")
        self.assertIn("GODOT [--headless] [--path] [game] [--script] [res://audit.gd] [--] [a.glb] [--known]", p.stdout)
        self.assertIn("blendini audit <glb> [flags]", self.run_entry("help").stdout)

    def test_web_export_has_two_names(self):
        self.conf('[blendini]\nproject = "game"\n')
        for args in (("web",), ("web", "debug"), ("web", "game", "debug"), ("export", "debug")):
            p = self.run_entry(*args)
            self.assertIn("GODOT [--headless] [--path] [game] [--export-debug] [Web] [build/web/index.html]", p.stdout, args)
        self.assertIn("[--export-release]", self.run_entry("export", "release").stdout)
        self.assertTrue((self.repo / "game/build/.gdignore").is_file())
        self.assertEqual(self.run_entry("web", "nonsense").returncode, 2)

    def test_another_godot_than_the_pinned_one_is_refused_on_a_host(self):
        godot = self.bin / "godot"
        godot.write_text('#!/usr/bin/env bash\n[ "$1" = --version ] && { echo 4.7.2.stable.official.ed1daf0bf; exit; }\necho "RAN $*"\n')
        self.conf('[godot]\nversion = "4.8"\n[blendini]\nproject = "game"\n')
        for cmd in (("check", "x.gd"), ("import",), ("web",)):
            p = self.run_entry(*cmd)
            self.assertEqual(p.returncode, 2, cmd)
            self.assertIn("this repo is on Godot 4.8", p.stderr)
            self.assertNotIn("RAN", p.stdout)
        self.conf('[godot]\nversion = "4.7.2"\n[blendini]\nproject = "game"\n')
        self.assertIn("RAN", self.run_entry("check", "x.gd").stdout)

    def test_unknown_subcommand(self):
        self.conf("")
        p = self.run_entry("nonsense")
        self.assertEqual(p.returncode, 2)

    def test_wrapper_finds_the_repo_and_runs_on_the_host(self):
        self.conf('[blendini]\nproject = "game"\n')
        env = dict(os.environ, BLENDINI_HOST="1", BLENDER=str(self.bin / "blender"), GODOT=str(self.bin / "godot"))
        p = subprocess.run(["bash", str(self.repo / "tools/gametools/blendini/blendini.sh"), "godot", "--version"],
                           capture_output=True, text=True, env=env, cwd=str(self.tmp))
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertIn("GODOT [--path] [game] [--version]", p.stdout)
        self.assertIn(f"BLENDINI_ROOT={self.repo}", p.stderr)


@unittest.skipUnless(shutil.which("bash"), "no bash")
class Image(unittest.TestCase):
    """Which image the wrappers build and run, with a stand-in for Docker that writes down its arguments."""

    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="gametools-test-"))
        self.repo = self.tmp / "repo"
        shutil.copytree(ROOT / "blendini", self.repo / "tools" / "gametools" / "blendini")
        self.bin = self.tmp / "bin"
        self.bin.mkdir()
        self.calls = self.tmp / "calls"
        f = self.bin / "docker"
        f.write_text(f'#!/usr/bin/env bash\n[ "$1 $2" = "image inspect" ] && exit 1\necho "$*" >> "{self.calls}"\n')
        f.chmod(f.stat().st_mode | stat.S_IEXEC)

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def docker_calls(self, conf, shell="bash"):
        (self.repo / "gametools.toml").write_text(conf)
        self.calls.write_text("")
        env = {k: v for k, v in os.environ.items() if not k.startswith("BLENDINI_")}
        env["PATH"] = f"{self.bin}{os.pathsep}{env['PATH']}"
        folder = self.repo / "tools/gametools/blendini"
        cmd = ["bash", str(folder / "blendini.sh")] if shell == "bash" else [shell, "-NoProfile", "-File", str(folder / "blendini.ps1")]
        p = subprocess.run([*cmd, "versions"], capture_output=True, text=True, env=env, stdin=subprocess.DEVNULL)
        self.assertEqual(p.returncode, 0, p.stderr)
        return self.calls.read_text()

    def test_the_pinned_godot_names_the_image(self):
        out = self.docker_calls('[godot]\nversion = "4.7.2"\nexport_templates = "web"\n')
        self.assertIn("--build-arg GODOT_VERSION=4.7.2 --build-arg GODOT_TEMPLATES=web", out)
        self.assertIn("-t gametools/blendini:godot-4.7.2-web", out)
        first = next(line.split()[0] for line in (ROOT / "blendini/godot-versions.txt").read_text().splitlines()
                     if line and not line.startswith("#"))
        self.assertIn(f"-t gametools/blendini:godot-{first} ", self.docker_calls(""))

    def test_every_listed_godot_has_both_checksums(self):
        for line in (ROOT / "blendini/godot-versions.txt").read_text().splitlines():
            if line and not line.startswith("#"):
                self.assertRegex(line, r"^\d+\.\d+(\.\d+)? [0-9a-f]{128} [0-9a-f]{128}$")

    @unittest.skipUnless(shutil.which("pwsh"), "no PowerShell")
    def test_powershell_asks_docker_for_the_same_things(self):
        for conf in ("", '[godot]\nversion = "4.7.2"\nexport_templates = "web"\n'):
            self.assertEqual(self.docker_calls(conf), self.docker_calls(conf, "pwsh"))


class FindGodot(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="gametools-test-"))
        self.old, self.new = self.stand_in("old", "4.7.2.stable.official.ed1daf0bf"), self.stand_in("new", "4.8.stable.official.6b1d9928d")
        self.env = {k: os.environ.pop(k, None) for k in ("GODOT",)}
        self.path, os.environ["PATH"] = os.environ["PATH"], "/usr/bin:/bin"

    def tearDown(self):
        os.environ["PATH"] = self.path
        os.environ.update({k: v for k, v in self.env.items() if v is not None})
        shutil.rmtree(self.tmp, ignore_errors=True)

    def stand_in(self, name, version):
        f = self.tmp / name
        f.write_text(f"#!/bin/sh\necho {version}\n")
        f.chmod(0o755)
        return str(f)

    @unittest.skipIf(os.name == "nt", "the stand-ins are shell scripts")
    def test_a_godot_of_another_version_is_passed_over(self):
        conf = {"godot": {"version": "4.8"}, "checks": {"godot": [self.old, self.new]}}
        self.assertEqual(run_suites.find_godot(None, conf), self.new)
        self.assertEqual(run_suites.find_godot(self.old, conf), self.old)  # named outright
        del conf["godot"]
        self.assertEqual(run_suites.find_godot(None, conf), self.old)

    @unittest.skipIf(os.name == "nt", "the stand-ins are shell scripts")
    def test_the_wrong_godot_alone_is_an_error_that_names_both(self):
        with self.assertRaises(run_suites.ConfigError) as e:
            run_suites.find_godot(None, {"godot": {"version": "4.8"}, "checks": {"godot": [self.old]}})
        self.assertIn("on Godot 4.8", str(e.exception))
        self.assertIn("4.7.2.stable", str(e.exception))

    def test_a_patch_release_is_another_version(self):
        self.assertTrue(run_suites.is_version("4.8.stable.official.6b1d9928d", "4.8"))
        self.assertFalse(run_suites.is_version("4.8.1.stable.official.0", "4.8"))


sys.path.insert(0, str(ROOT / "scripts"))
import proofs  # noqa: E402


def filtered_png(w, h, n, rows):
    """A PNG whose rows use filter types 0 to 4 in turn, to exercise the reader."""
    import struct
    import zlib
    raw, prev = bytearray(), bytearray(w * n)
    for y, row in enumerate(rows):
        kind = y % 5
        out = bytearray(row)
        for i in range(w * n):
            a = row[i - n] if i >= n else 0
            b = prev[i]
            c = prev[i - n] if i >= n else 0
            if kind == 4:
                q = a + b - c
                qa, qb, qc = abs(q - a), abs(q - b), abs(q - c)
                pred = a if qa <= qb and qa <= qc else b if qb <= qc else c
            else:
                pred = (0, a, b, (a + b) >> 1)[kind]
            out[i] = (row[i] - pred) & 255
        raw += bytes([kind]) + out
        prev = row

    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))

    colour = {1: 0, 3: 2, 2: 4, 4: 6}[n]
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, colour, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(bytes(raw))) + chunk(b"IEND", b""))


def picture(w, h, n=4, box=None):
    rows = []
    for y in range(h):
        row = bytearray()
        for x in range(w):
            inside = box and box[0] <= x < box[2] and box[1] <= y < box[3]
            row += bytes(([255, 0, 0, 255] if inside else [(x * 7) & 255, (y * 5) & 255, (x + y) & 255, 255])[:n])
        rows.append(row)
    return rows


class Proofs(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="proofs-"))
        self.repo = self.tmp / "repo"
        self.store = self.tmp / "store"
        (self.repo / "art").mkdir(parents=True)
        (self.repo / "out").mkdir()
        (self.repo / "art" / "t.png").write_bytes(proofs.png_write(64, 64, 3, picture(64, 64, 3)))
        for cmd in (["init", "-q"], ["add", "art"], ["-c", "user.email=a@b.c", "-c", "user.name=t", "commit", "-qm", "i"]):
            subprocess.run(["git", "-C", str(self.repo), *cmd], check=True, stdin=subprocess.DEVNULL)

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def run_proofs(self, *args):
        r = subprocess.run([sys.executable, str(ROOT / "scripts" / "proofs.py"), *args, "--repo", str(self.repo),
                            "--store", str(self.store)], capture_output=True, text=True, encoding="utf-8",
                           stdin=subprocess.DEVNULL, timeout=120)
        self.assertEqual(r.returncode, 0, r.stderr)
        return json.loads(r.stdout)

    def test_reader_undoes_every_filter(self):
        for n in (1, 2, 3, 4):
            rows = [bytearray(os.urandom(13 * n)) for _ in range(11)]
            w, h, channels, got = proofs.png_read(filtered_png(13, 11, n, rows))
            self.assertEqual((w, h, channels), (13, 11, n))
            self.assertEqual(got, rows)
        self.assertIsNone(proofs.png_read(b"not a png"))

    def test_shrink_keeps_the_shape(self):
        w, h, n, rows = proofs.shrink(1000, 500, 3, picture(1000, 500, 3), 100)
        self.assertEqual((w, h, n, len(rows), len(rows[0])), (100, 50, 3, 50, 300))
        self.assertEqual(proofs.png_read(proofs.png_write(w, h, n, rows))[3], rows)

    def test_shot_and_git_pairs(self):
        out = self.repo / "out"
        (out / "a.png").write_bytes(proofs.png_write(200, 100, 4, picture(200, 100)))
        (out / "same.png").write_bytes(proofs.png_write(20, 10, 4, picture(20, 10)))
        self.assertEqual(self.run_proofs("snap", "--dir", "out")["kept"], 2)
        later = time.time() + 5
        (out / "a.png").write_bytes(proofs.png_write(200, 100, 4, picture(200, 100, box=(0, 0, 100, 50))))
        (out / "b.png").write_bytes(proofs.png_write(30, 30, 4, picture(30, 30)))
        (out / "same.png").write_bytes(proofs.png_write(20, 10, 4, picture(20, 10)))
        for name in ("a.png", "b.png", "same.png"):
            os.utime(out / name, (later, later))
        (self.repo / "art" / "t.png").write_bytes(proofs.png_write(64, 64, 3, picture(64, 64, 3, box=(0, 0, 32, 32))))
        (self.repo / "art" / "photo.jpg").write_bytes(b"\xff\xd8 not really a jpeg")

        got = {p["path"]: p for p in self.run_proofs("pairs", "--thumb", "100")["pairs"]}
        self.assertEqual(sorted(got), ["art/photo.jpg", "art/t.png", "out/a.png", "out/b.png", "out/same.png"])
        a = got["out/a.png"]
        self.assertEqual((a["source"], a["state"], a["changed"]), ("shot", "changed", 25.0))
        self.assertEqual((a["after"]["w"], a["after"]["h"], a["after"]["tw"], a["after"]["th"]), (200, 100, 100, 50))
        self.assertTrue(Path(a["after"]["thumb"]).is_file() and Path(a["before"]["thumb"]).is_file())
        self.assertEqual((got["out/b.png"]["state"], got["out/b.png"]["before"]), ("new", None))
        self.assertEqual(got["out/same.png"]["state"], "same")
        t = got["art/t.png"]
        self.assertEqual((t["source"], t["state"], t["changed"]), ("git", "changed", 25.0))
        self.assertEqual((got["art/photo.jpg"]["state"], got["art/photo.jpg"]["after"]["thumb"]), ("new", None))
        # nothing in the repo was touched
        status = subprocess.run(["git", "-C", str(self.repo), "status", "--porcelain"], capture_output=True, text=True).stdout
        self.assertNotIn("store", status)

    def test_a_failure_still_answers_json(self):
        r = subprocess.run([sys.executable, str(ROOT / "scripts" / "proofs.py"), "pairs", "--repo", str(self.tmp / "nowhere"),
                            "--store", str(self.store)], capture_output=True, text=True, stdin=subprocess.DEVNULL, timeout=60)
        self.assertEqual(r.returncode, 0)
        self.assertEqual(json.loads(r.stdout)["pairs"], [])


class Throttle(unittest.TestCase):
    """gate.throttle() really lowers priority and limits cores (it silently did neither on Windows before 0.3.1)."""

    def test_applies(self):
        code = (
            "import os, sys\n"
            "sys.path.insert(0, sys.argv[1])\n"
            "import gate\n"
            "gate.throttle()\n"
            "if os.name == 'nt':\n"
            "    import ctypes\n"
            "    from ctypes import wintypes\n"
            "    k = ctypes.WinDLL('kernel32')\n"
            "    k.GetCurrentProcess.restype = wintypes.HANDLE\n"
            "    k.GetPriorityClass.argtypes = [wintypes.HANDLE]\n"
            "    k.GetProcessAffinityMask.argtypes = [wintypes.HANDLE, ctypes.POINTER(ctypes.c_size_t), ctypes.POINTER(ctypes.c_size_t)]\n"
            "    h = k.GetCurrentProcess()\n"
            "    pm, sm = ctypes.c_size_t(), ctypes.c_size_t()\n"
            "    k.GetProcessAffinityMask(h, ctypes.byref(pm), ctypes.byref(sm))\n"
            "    print(int(k.GetPriorityClass(h) == 0x4000), bin(pm.value).count('1'))\n"
            "else:\n"
            "    print(int(os.getpriority(os.PRIO_PROCESS, 0) >= 10), len(os.sched_getaffinity(0)) if hasattr(os, 'sched_getaffinity') else 0)\n"
        )
        env = dict(os.environ, CLAUDE_PLUGIN_OPTION_MAX_CORES="1")
        p = subprocess.run([sys.executable, "-c", code, str(ROOT / "hooks")], capture_output=True, text=True, env=env,
                           stdin=subprocess.DEVNULL)
        self.assertEqual(p.stderr.strip(), "")
        low, cores = p.stdout.split()
        self.assertEqual(low, "1", "priority was not lowered")
        if (os.cpu_count() or 1) > 1 and cores != "0":
            self.assertEqual(cores, "1", "cores were not limited")


class Reins(unittest.TestCase):
    """What Claude starts tells the reins kill switch about itself; what a person starts does not."""

    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="gametools-reins-"))
        (self.tmp / "jobs").mkdir()
        self.keep = {k: os.environ.get(k) for k in ("REINS_HOME", "CLAUDECODE", "CLAUDE_PROJECT_DIR",
                                                    "CLAUDE_PLUGIN_DATA")}
        os.environ["REINS_HOME"] = str(self.tmp)
        for k in ("CLAUDECODE", "CLAUDE_PROJECT_DIR", "CLAUDE_PLUGIN_DATA"):
            os.environ.pop(k, None)

    def tearDown(self):
        for k, v in self.keep.items():
            if v is None:
                os.environ.pop(k, None)
            else:
                os.environ[k] = v
        shutil.rmtree(self.tmp, ignore_errors=True)

    def test_a_run_claude_started_is_noted_while_it_runs_and_forgotten_after(self):
        os.environ["CLAUDECODE"] = "1"
        seen = []
        code = "import time; print('up', flush=True); time.sleep(1.5)"
        status, exit_code, _, _ = run_suites.run_process(
            [sys.executable, "-c", code], 30, self.tmp / "log.txt",
            on_line=lambda line: seen.extend(json.loads(f.read_text()) for f in (self.tmp / "jobs").glob("*.json")))
        self.assertEqual((status, exit_code), ("exit", 0))
        self.assertEqual(len(seen), 1)
        self.assertEqual(seen[0]["name"], "gametools")
        self.assertGreater(seen[0]["started"], 0)
        self.assertEqual(list((self.tmp / "jobs").glob("*.json")), [])

    def test_a_run_a_person_started_is_not_noted(self):
        self.assertIsNone(run_suites.reins_register(os.getpid(), "x"))

    def test_nothing_is_written_when_reins_is_not_in_use(self):
        os.environ["CLAUDECODE"] = "1"
        os.environ["REINS_HOME"] = str(self.tmp / "absent")
        self.assertIsNone(run_suites.reins_register(os.getpid(), "x"))
        self.assertFalse((self.tmp / "absent").exists())


@unittest.skipUnless(GODOT, "no godot on PATH")
class Gate(unittest.TestCase):
    """hooks/gate.py as Claude Code calls it: JSON on stdin, verdicts on stdout/stderr and in the exit code."""

    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="gametools-gate-"))
        self.repo = copy_fixture(self.tmp / "repo")
        for args in (["init", "-q"], ["add", "-A"],
                     ["-c", "user.email=t@t", "-c", "user.name=t", "commit", "-qm", "fixture"]):
            subprocess.run(["git", *args], cwd=self.repo, check=True)
        self.env = dict(os.environ, CLAUDE_PLUGIN_DATA=str(self.tmp / "data"), CLAUDE_PROJECT_DIR=str(self.repo),
                        CLAUDE_PLUGIN_OPTION_GODOT=GODOT, CLAUDE_PLUGIN_OPTION_STOP_WAIT="60", GATE_DEBOUNCE="0.2")
        self.hook("start", {})

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def hook(self, cmd, event, **env):
        event = dict({"session_id": "s1", "cwd": str(self.repo)}, **event)
        return subprocess.run([sys.executable, str(ROOT / "hooks" / "gate.py"), cmd], input=json.dumps(event),
                              capture_output=True, text=True, env=dict(self.env, **env), timeout=600)

    def edit(self, rel):
        path = self.repo / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("extends Node\n")
        return self.hook("post", {"tool_name": "Edit", "tool_input": {"file_path": str(path)}})

    def stop(self, active=False, **env):
        return self.hook("stop", {"stop_hook_active": active}, **env)

    def test_a_session_that_edits_no_godot_file_is_not_gated(self):
        p = self.hook("post", {"tool_name": "Edit", "tool_input": {"file_path": str(self.repo / "notes.md")}})
        self.assertEqual(p.returncode, 0)
        self.assertEqual(self.stop().stdout.strip(), "")

    def test_green_suites_let_the_turn_end(self):
        p = self.edit("proj_b/data/x.gd")
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertEqual(self.stop().stdout.strip(), "")

    def test_red_suites_wake_claude_and_hold_the_turn(self):
        p = self.edit("proj_b/other/y.gd")
        self.assertEqual(p.returncode, 2)
        self.assertIn("GATE HELD", p.stderr)
        self.assertIn("this one does not", p.stderr)
        out = json.loads(self.stop().stdout)
        self.assertEqual(out["decision"], "block")
        # Held once and nothing changed: the next stop is let through, with the red result shown.
        again = json.loads(self.stop(active=True).stdout)
        self.assertNotIn("decision", again)
        self.assertIn("GATE RELEASED", again["systemMessage"])

    def test_warn_mode_reports_without_holding(self):
        self.edit("proj_b/other/y.gd")
        out = json.loads(self.stop(CLAUDE_PLUGIN_OPTION_GATE_MODE="warn").stdout)
        self.assertNotIn("decision", out)
        self.assertIn("GATE HELD", out["systemMessage"])

    def test_stop_checks_an_edit_that_was_never_checked(self):
        # The post hook never ran (say the edit came from a tool the matcher does not see): Stop runs the check.
        state = self.tmp / "data" / "gate"
        self.edit("proj_b/data/x.gd")
        sess = next(state.glob("*/sessions/s1.json"))
        st = next(state.glob("*/state.json"))
        obj = json.loads(st.read_text())
        obj["seq"] += 1
        st.write_text(json.dumps(obj))
        (self.repo / "proj_b" / "other").mkdir(parents=True, exist_ok=True)
        (self.repo / "proj_b" / "other" / "y.gd").write_text("extends Node\n")
        self.assertTrue(sess.exists())
        self.assertEqual(json.loads(self.stop().stdout)["decision"], "block")

    def test_an_edit_stop_already_checked_is_not_run_again(self):
        path = self.repo / "proj_b" / "data" / "x.gd"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("extends Node\n")
        post = subprocess.Popen([sys.executable, str(ROOT / "hooks" / "gate.py"), "post"], stdin=subprocess.PIPE,
                                text=True, env=dict(self.env, GATE_DEBOUNCE="3"))
        post.stdin.write(json.dumps({"session_id": "s1", "cwd": str(self.repo), "tool_name": "Edit",
                                     "tool_input": {"file_path": str(path)}}))
        post.stdin.close()
        time.sleep(1)  # post is debouncing; Stop runs the check itself
        self.assertEqual(self.stop().stdout.strip(), "")
        st = json.loads(next((self.tmp / "data" / "gate").glob("*/state.json")).read_text())
        started = st["started"]
        self.assertEqual(post.wait(timeout=120), 0)
        st = json.loads(next((self.tmp / "data" / "gate").glob("*/state.json")).read_text())
        self.assertEqual(st["started"], started)  # no second run

    def test_status_line(self):
        self.edit("proj_b/other/y.gd")
        p = self.hook("status", {"workspace": {"current_dir": str(self.repo)}}, NO_COLOR="1")
        self.assertIn("CHECKS 0/3", p.stdout)
        self.assertIn("fails", p.stdout)


class Mcp:
    """A stdio client for mcp/server.py."""

    def __init__(self, env, cwd):
        self.p = subprocess.Popen([sys.executable, str(ROOT / "mcp" / "server.py")], stdin=subprocess.PIPE,
                                  stdout=subprocess.PIPE, text=True, env=env, cwd=cwd)
        self.n = 0

    def request(self, method, params=None):
        self.n += 1
        self.p.stdin.write(json.dumps({"jsonrpc": "2.0", "id": self.n, "method": method, "params": params or {}}) + "\n")
        self.p.stdin.flush()
        return json.loads(self.p.stdout.readline())

    def tool(self, name, **args):
        return self.request("tools/call", {"name": name, "arguments": args})["result"]

    def close(self):
        self.p.stdin.close()
        self.p.wait(timeout=10)


@unittest.skipUnless(GODOT, "no godot on PATH")
class McpServer(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = Path(tempfile.mkdtemp(prefix="gametools-mcp-"))
        cls.repo = copy_fixture(cls.tmp / "repo")
        (cls.repo / "proj_b" / "checks" / "shoot.gd").write_text(
            "extends SceneTree\n\nfunc _init() -> void:\n"
            "\tvar img := Image.create(8, 8, false, Image.FORMAT_RGB8)\n"
            "\timg.fill(Color(0.18, 0.84, 0.55))\n"
            "\timg.save_png(\"res://../shots/plate.png\")\n"
            "\tquit(0)\n")
        (cls.repo / "py_ok.py").write_text("print('hello from the box')\n")
        (cls.repo / "tools").mkdir()
        link = cls.repo / "tools" / "gametools"  # vendored, as in a game repo
        try:
            link.symlink_to(ROOT, target_is_directory=True)
        except OSError:  # Windows without Developer Mode: a junction needs no privilege
            subprocess.run(["cmd", "/c", "mklink", "/J", str(link), str(ROOT)], check=True, capture_output=True)
        cls.env = dict(os.environ, CLAUDE_PLUGIN_DATA=str(cls.tmp / "data"), CLAUDE_PROJECT_DIR=str(cls.repo),
                       CLAUDE_PLUGIN_OPTION_GODOT=GODOT, GODOT=GODOT, BLENDINI_HOST="1")
        cls.mcp = Mcp(cls.env, str(cls.repo))
        cls.init = cls.mcp.request("initialize", {"protocolVersion": "2025-06-18", "capabilities": {},
                                                  "clientInfo": {"name": "test", "version": "0"}})

    @classmethod
    def tearDownClass(cls):
        cls.mcp.close()
        shutil.rmtree(cls.tmp, ignore_errors=True)

    def test_handshake_and_tool_list(self):
        self.assertEqual(self.init["result"]["serverInfo"]["name"], "gametools")
        names = {t["name"] for t in self.mcp.request("tools/list")["result"]["tools"]}
        self.assertEqual(names, {"checks_list", "checks_run", "gate_status", "blendini", "job_status", "shot"})

    def test_checks_run_returns_json_with_fail_lines(self):
        r = self.mcp.tool("checks_run", filters=["passes", "fails"])
        self.assertTrue(r["isError"])
        head, body = r["content"][0]["text"].split("\n", 1)
        self.assertIn("CHECKS FAIL", head)
        data = json.loads(body)
        ran = {s["name"]: s["status"] for s in data["suites"] if s["status"] != "SKIP"}
        self.assertEqual(ran, {"passes": "PASS", "fails": "FAIL"})
        self.assertIn("this one does not", " ".join(data["failed"][0]["lines"]))

    def test_checks_run_green(self):
        r = self.mcp.tool("checks_run", filters=["passes"])
        self.assertFalse(r["isError"], r)
        self.assertIn("CHECKS PASS", r["content"][0]["text"])

    def test_checks_list(self):
        self.assertIn("passes", self.mcp.tool("checks_list")["content"][0]["text"])

    def test_outside_a_game_repo_is_an_error_not_a_crash(self):
        r = self.mcp.tool("gate_status", repo=str(self.tmp))
        self.assertTrue(r["isError"])
        self.assertIn("no gametools.toml", r["content"][0]["text"])

    @unittest.skipUnless(WORKSHOP, "the workshop needs Docker running on Windows")
    def test_blendini_foreground_and_background_job(self):
        r = self.mcp.tool("blendini", subcommand="py", args=["py_ok.py"])
        self.assertFalse(r["isError"], r)
        self.assertIn("hello from the box", r["content"][0]["text"])
        r = self.mcp.tool("blendini", subcommand="py", args=["py_ok.py"], background=True)
        jid = r["content"][0]["text"].split()[1]
        watch = subprocess.Popen([sys.executable, str(ROOT / "mcp" / "jobwatch.py"), str(self.tmp / "data")],
                                 stdout=subprocess.PIPE, text=True, env=self.env, cwd=str(self.repo))
        try:
            for _ in range(100):
                job = json.loads(self.mcp.tool("job_status", id=jid)["content"][0]["text"])
                if job["status"] != "running":
                    break
                time.sleep(0.2)
            self.assertEqual(job["status"], "done", job)
            self.assertIn("hello from the box", job["tail"])
            line = watch.stdout.readline()
            self.assertIn(f"BLENDINI JOB {jid} DONE", line)
        finally:
            watch.kill()
            watch.wait()

    @unittest.skipUnless(WORKSHOP, "the workshop needs Docker running on Windows")
    def test_shot_returns_the_pictures_as_images(self):
        r = self.mcp.tool("shot", project="proj_b", script="checks/shoot.gd", out_dir="shots", args=["--headless"])
        self.assertFalse(r["isError"], r["content"][0]["text"])
        images = [c for c in r["content"] if c["type"] == "image"]
        self.assertEqual(len(images), 1)
        self.assertEqual(images[0]["mimeType"], "image/png")
        self.assertTrue(base64.b64decode(images[0]["data"]).startswith(b"\x89PNG"))

    def test_shot_refuses_a_folder_outside_the_repo(self):
        r = self.mcp.tool("shot", script="x.gd", out_dir="../elsewhere")
        self.assertTrue(r["isError"])


if __name__ == "__main__":
    unittest.main(verbosity=1)
