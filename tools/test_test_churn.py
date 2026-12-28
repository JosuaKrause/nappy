"""tools/test-churn.py against a scratch git repository, never this one's history."""

import datetime
import importlib.util
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
TOOL = ROOT / "tools/test-churn.py"

spec = importlib.util.spec_from_file_location("test_churn", TOOL)
assert spec is not None and spec.loader is not None
tool = importlib.util.module_from_spec(spec)
sys.modules["test_churn"] = tool
spec.loader.exec_module(tool)


class Repo:
    def __init__(self, root: Path) -> None:
        self.root = root
        self.git("init", "-q")

    def git(self, *args: str) -> str:
        env = ["-c", "user.name=t", "-c", "user.email=t@example.com", "-c", "commit.gpgsign=false"]
        done = subprocess.run(["git", *env, *args], cwd=self.root, check=True, capture_output=True, text=True)
        return done.stdout

    def commit(self, *names: str, text: str = "x\n", subject: str = "c") -> None:
        for name in names:
            path = self.root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            with path.open("a") as f:
                f.write(text)
        self.git("add", "-A")
        self.git("commit", "-q", "-m", subject)


class TestChurnTests(unittest.TestCase):
    def setUp(self) -> None:
        scratch = tempfile.TemporaryDirectory(prefix="test-churn-test-")
        self.addCleanup(scratch.cleanup)
        self.repo = Repo(Path(scratch.name))

    def report(self, mass: int = 50, exclude: str | None = None, since: str | None = None) -> Any:
        start = tool.window_start(None if since else 90, datetime.date.fromisoformat(since) if since else None)
        return tool.measure(start, 0.1, mass, self.repo.root, re.compile(exclude) if exclude else None)

    def rows(self, mass: int = 50) -> dict[str, Any]:
        return {r.test: r for r in self.report(mass).rows}

    def test_a_test_is_counted_against_the_module_it_is_named_for(self) -> None:
        self.repo.commit("src/a/thing.gd", "tests/test_thing.gd")
        self.repo.commit("tests/test_thing.gd")
        self.repo.commit("src/a/thing.gd")
        row = self.rows()["tests/test_thing.gd"]
        self.assertEqual((row.test_commits, row.alone, row.module_commits), (2, 1, 2))
        self.assertEqual((row.pairing, row.modules), ("name", ("src/a/thing.gd",)))

    def test_a_plural_name_is_paired_by_its_singular(self) -> None:
        self.repo.commit("src/event_scheduler.gd", "tests/test_events_scheduler.gd")
        row = self.rows()["tests/test_events_scheduler.gd"]
        self.assertEqual((row.pairing, row.modules), ("name", ("src/event_scheduler.gd",)))

    def test_a_rust_test_is_counted_against_the_module_it_stands_beside(self) -> None:
        here = "game/crates/her/src"
        self.repo.commit(f"{here}/lib.rs", f"{here}/walk.rs", f"{here}/walk/tests.rs", f"{here}/tests.rs")
        self.repo.commit(f"{here}/walk/tests/turns.rs", "game/crates/her/tests/old_game.rs", text="pub fn a() {\n")
        self.repo.commit(f"{here}/walk.rs")
        rows = self.rows()
        walk, turns = rows[f"{here}/walk/tests.rs"], rows[f"{here}/walk/tests/turns.rs"]
        self.assertEqual(
            (walk.pairing, walk.modules, walk.test_commits, walk.module_commits), ("name", (f"{here}/walk.rs",), 1, 2)
        )
        self.assertEqual(turns.modules, (f"{here}/walk.rs",))
        self.assertEqual(rows[f"{here}/tests.rs"].modules, (f"{here}/lib.rs",))
        self.assertEqual(rows["game/crates/her/tests/old_game.rs"].modules, (f"{here}/lib.rs", f"{here}/walk.rs"))
        self.assertNotIn(f"{here}/walk.rs", rows)
        self.assertEqual(tool.count_patch("+pub(crate) const fn a() {\n-fn b() {\n")[:2], (1, 1))

    def test_a_rust_test_file_named_for_what_it_tests_is_a_test(self) -> None:
        here = "game/crates/her/src"
        self.repo.commit(f"{here}/walk.rs", f"{here}/walk/turn.rs", f"{here}/walk/turn_tests.rs")
        self.repo.commit(f"{here}/walk/step_tests.rs", text="pub fn a() {\n")
        rows = self.rows()
        self.assertEqual(rows[f"{here}/walk/turn_tests.rs"].modules, (f"{here}/walk/turn.rs",))
        self.assertEqual(rows[f"{here}/walk/step_tests.rs"].modules, (f"{here}/walk.rs",))

    def test_a_suite_is_paired_with_the_modules_its_header_names_and_counts_them_together(self) -> None:
        self.repo.commit("src/a/door_planner.gd", "src/b/event_manager.gd", "src/c/other.gd")
        header = (
            "extends RefCounted\n## The door: `DoorPlanner`, `src/b/event_manager.gd` and `tests/test_x.gd`.\n\nvar x\n"
        )
        self.repo.commit("tests/test_checkpoints.gd", text=header)
        self.repo.commit("src/a/door_planner.gd")
        self.repo.commit("src/b/event_manager.gd")
        row = self.rows()["tests/test_checkpoints.gd"]
        self.assertEqual(row.pairing, "header")
        self.assertEqual(row.modules, ("src/a/door_planner.gd", "src/b/event_manager.gd"))
        self.assertEqual((row.test_commits, row.alone, row.module_commits), (1, 1, 3))

    def test_a_collaborator_only_a_later_paragraph_mentions_is_not_paired(self) -> None:
        self.repo.commit("src/a/city.gd", "src/b/door_planner.gd")
        header = "## The door: `DoorPlanner`.\n##\n## It reads `City.buildings()` for the sites.\n\nvar x\n"
        self.repo.commit("tests/test_door.gd", text=header)
        row = self.rows()["tests/test_door.gd"]
        self.assertEqual(row.modules, ("src/b/door_planner.gd",))

    def test_a_suite_with_only_a_later_paragraph_naming_a_module_is_unpaired(self) -> None:
        self.repo.commit("src/a/city.gd")
        header = "## The four kinds of placement.\n##\n## It reads `City.buildings()` for the sites.\n\nvar x\n"
        self.repo.commit("tests/test_kinds.gd", text=header)
        row = self.rows()["tests/test_kinds.gd"]
        self.assertEqual((row.pairing, row.modules), ("none", ()))

    def test_a_gd_suite_is_never_paired_with_a_tools_script(self) -> None:
        self.repo.commit("tools/scene-recipes.sh", "src/a/recipe.gd")
        header = "## A recipe, run by `tools/scene-recipes.sh` and `Recipe`.\n\nvar x\n"
        self.repo.commit("tests/test_recipe_task.gd", text=header)
        row = self.rows()["tests/test_recipe_task.gd"]
        self.assertEqual(row.modules, ("src/a/recipe.gd",))

    def test_a_suite_whose_header_names_no_module_is_unpaired_and_still_counted(self) -> None:
        self.repo.commit("src/a/thing.gd")
        self.repo.commit("tests/test_whole.gd", text="## Nothing named here.\n")
        self.repo.commit("tests/test_whole.gd")
        row = self.rows()["tests/test_whole.gd"]
        self.assertEqual((row.pairing, row.modules, row.test_commits), ("none", (), 2))

    def test_a_test_changing_without_its_module_is_alone(self) -> None:
        self.repo.commit("src/thing.gd")
        for _ in range(3):
            self.repo.commit("tests/test_thing.gd")
        row = self.rows()["tests/test_thing.gd"]
        self.assertEqual(row.smells(tool.Cutoffs(test=1, alone=1, module=2)), ["often", "alone"])
        self.assertEqual(row.smells(tool.Cutoffs(test=4, alone=4, module=1)), [])

    def test_a_test_and_its_module_changing_together_often_is_both(self) -> None:
        for _ in range(3):
            self.repo.commit("src/thing.gd", "tests/test_thing.gd")
        row = self.rows()["tests/test_thing.gd"]
        self.assertEqual(row.smells(tool.Cutoffs(test=3, alone=1, module=3)), ["often", "both"])

    def test_often_is_the_top_share_of_the_counts(self) -> None:
        self.assertEqual(tool.percentile_cutoff(list(range(1, 21)), 0.1), 19)
        self.assertEqual(tool.percentile_cutoff([0, 0, 0], 0.1), 1)
        self.assertEqual(tool.percentile_cutoff([], 0.1), 1)

    def test_a_mass_commit_is_left_out_of_every_count(self) -> None:
        self.repo.commit("src/thing.gd", "tests/test_thing.gd", *[f"docs/{i}.md" for i in range(5)])
        self.assertEqual(self.rows(mass=4)["tests/test_thing.gd"].test_commits, 0)
        self.assertEqual(self.rows(mass=50)["tests/test_thing.gd"].test_commits, 1)
        window = self.report(mass=4).window
        self.assertEqual((window.mass, len(window.commits)), (1, 0))

    def test_a_pull_request_merged_with_a_merge_commit_counts_once(self) -> None:
        self.repo.commit("src/thing.gd", "tests/test_thing.gd")
        main = self.repo.git("branch", "--show-current").strip()
        self.repo.git("checkout", "-q", "-b", "side")
        for _ in range(3):
            self.repo.commit("tests/test_thing.gd")
        self.repo.git("checkout", "-q", main)
        self.repo.commit("docs/other.md")
        self.repo.git(
            "-c", "user.name=t", "-c", "user.email=t@example.com", "merge", "-q", "--no-ff", "-m", "m", "side"
        )
        row = self.rows()["tests/test_thing.gd"]
        self.assertEqual((row.test_commits, row.alone), (2, 1))

    def test_a_tools_test_finds_its_script_by_either_spelling(self) -> None:
        self.repo.commit("tools/do-it.py", "tools/test_do_it.py", "tools/lone.py", "tools/test_orphan.py")
        rows = self.rows()
        self.assertEqual(rows["tools/test_do_it.py"].modules, ("tools/do-it.py",))
        self.assertEqual(rows["tools/test_orphan.py"].pairing, "none")

    def test_a_commit_whose_subject_matches_is_left_out_of_every_count(self) -> None:
        self.repo.commit("src/thing.gd", "tests/test_thing.gd", subject="[tests] conversion of every suite (a)")
        self.repo.commit("tests/test_thing.gd", subject="[tests] a new case")
        report = self.report(exclude=r"conversion of every suite")
        row = {r.test: r for r in report.rows}["tests/test_thing.gd"]
        self.assertEqual((row.test_commits, row.module_commits, report.window.excluded), (1, 0, 1))
        self.assertEqual(self.rows()["tests/test_thing.gd"].test_commits, 2)

    def test_a_window_starting_after_a_date_leaves_out_the_commits_before_it(self) -> None:
        self.repo.commit("tests/test_thing.gd")
        today = datetime.date.today()
        self.assertEqual(self.report(since=today.isoformat()).rows[0].test_commits, 1)
        self.assertEqual(self.report(since=(today + datetime.timedelta(days=2)).isoformat()).rows[0].test_commits, 0)

    def test_since_and_days_together_start_at_the_later_of_the_two(self) -> None:
        now = datetime.datetime.now().astimezone()
        long_ago = datetime.date.today() - datetime.timedelta(days=400)
        self.assertLess(abs(tool.window_start(10, long_ago) - (now - datetime.timedelta(days=10))).total_seconds(), 5)
        self.assertEqual(tool.window_start(None, long_ago).date(), long_ago)

    def classified(self, subject: str) -> Any:
        report = self.report()
        report.rows[:] = [r for r in report.rows if r.test == "tests/test_thing.gd"]
        found = [c for c in tool.classify(report, self.repo.root) if c.commit.subject == subject]
        self.assertEqual(len(found), 1)
        return found[0]

    def test_a_commit_that_touched_a_flagged_test_is_classified(self) -> None:
        self.repo.commit("src/thing.gd", "tests/test_thing.gd", "tests/test_other.gd")
        self.repo.commit("tests/test_thing.gd", text="func test_a() -> void:\n\tpass\nvar x == 3\n", subject="new")
        c = self.classified("new")
        self.assertEqual((c.flagged, c.test_files, c.test_lines), (("tests/test_thing.gd",), 1, 3))
        self.assertEqual((c.funcs_added, c.funcs_removed, c.seeds), (1, 0, 0))

    def test_a_new_seed_constant_counts_nothing(self) -> None:
        self.repo.commit("tests/test_thing.gd", text="const SEEDS := 50\nvar golden_walk = 3\n", subject="new seeds")
        self.assertEqual(self.classified("new seeds").seeds, 0)

    def test_a_seed_edited_in_place_counts_once_per_name(self) -> None:
        self.repo.commit("tests/test_thing.gd", text="const SEED := 7\nconst OTHER_SEED := 1\n")
        (self.repo.root / "tests/test_thing.gd").write_text("const SEED := 9\nconst OTHER_SEED := 1\nvar golden = 2\n")
        self.repo.git("add", "-A")
        self.repo.git("commit", "-q", "-m", "re-picks the seed")
        self.assertEqual(self.classified("re-picks the seed").seeds, 1)

    def test_a_removed_function_is_counted(self) -> None:
        self.repo.commit("tests/test_thing.gd", text="func test_a() -> void:\n\tpass\n")
        (self.repo.root / "tests/test_thing.gd").write_text("pass\n")
        self.repo.git("add", "-A")
        self.repo.git("commit", "-q", "-m", "drops it")
        self.assertEqual(self.classified("drops it").funcs_removed, 1)

    def test_shell_functions_are_counted_with_python_and_gdscript_ones(self) -> None:
        patch = "diff --git a/x b/x\n+case_a() {\n+function case_b {\n+  echo hi\n"
        patch += "+def test_c(self):\n-func test_d():\n+foo = bar()\n"
        self.assertEqual(tool.count_patch(patch), (3, 1, 0))

    def test_a_signature_line_that_names_a_seed_parameter_is_not_an_assignment(self) -> None:
        patch = (
            "diff --git a/x b/x\n-\t\tseed_value := SEED, doors := 1) -> void:\n+\t\tseed_value := SEED, doors := 1,\n"
        )
        self.assertEqual(tool.count_patch(patch), (0, 0, 0))

    def test_a_name_edited_in_one_file_and_added_in_another_is_not_in_place(self) -> None:
        patch = "diff --git a/x b/x\n-const SEED := 1\ndiff --git a/y b/y\n+const SEED := 2\n"
        self.assertEqual(tool.count_patch(patch), (0, 0, 0))


if __name__ == "__main__":
    unittest.main()
