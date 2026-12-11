"""tools/test-churn.py against a scratch git repository, never this one's history."""

import importlib.util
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

    def commit(self, *names: str, text: str = "x\n") -> None:
        for name in names:
            path = self.root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            with path.open("a") as f:
                f.write(text)
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "c")


class TestChurnTests(unittest.TestCase):
    def setUp(self) -> None:
        scratch = tempfile.TemporaryDirectory(prefix="test-churn-test-")
        self.addCleanup(scratch.cleanup)
        self.repo = Repo(Path(scratch.name))

    def rows(self, mass: int = 50) -> dict[str, Any]:
        rows, _, _, _ = tool.measure(90, 0.1, mass, self.repo.root)
        return {r.test: r for r in rows}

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
        _, _, dropped, counted = tool.measure(90, 0.1, 4, self.repo.root)
        self.assertEqual((dropped, counted), (1, 0))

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


if __name__ == "__main__":
    unittest.main()
