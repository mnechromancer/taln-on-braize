#!/usr/bin/env python3
"""gametools' own tests:  python3 tests/test_gametools.py   (needs godot on PATH or $GODOT; no Blender, no Docker)

- run_suites.py against tests/fixture: every way a suite can end, discovery, filters, --changed, --sync-base.
- blendini/entry.sh on the host (BLENDINI_ROOT) with a stand-in for Blender: the commands it would run, per config.
"""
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


if __name__ == "__main__":
    unittest.main(verbosity=1)
