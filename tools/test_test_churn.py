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

    def git(self, *args: str) -> None:
        env = ["-c", "user.name=t", "-c", "user.email=t@example.com", "-c", "commit.gpgsign=false"]
        subprocess.run(["git", *env, *args], cwd=self.root, check=True, capture_output=True)

    def commit(self, *names: str) -> None:
        for name in names:
            path = self.root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            with path.open("a") as f:
                f.write("x\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "c")


class TestChurnTests(unittest.TestCase):
    def setUp(self) -> None:
        scratch = tempfile.TemporaryDirectory(prefix="test-churn-test-")
        self.addCleanup(scratch.cleanup)
        self.repo = Repo(Path(scratch.name))

    def rows(self, mass: int = 50) -> dict[str, Any]:
        rows, _, _, _ = tool.measure(90, mass, self.repo.root)
        return {r.test: r for r in rows}

    def test_a_test_is_counted_against_the_module_it_is_named_for(self) -> None:
        self.repo.commit("src/a/thing.gd", "tests/test_thing.gd")
        self.repo.commit("tests/test_thing.gd")
        self.repo.commit("src/a/thing.gd")
        row = self.rows()["tests/test_thing.gd"]
        self.assertEqual((row.test_commits, row.alone, row.module_commits), (2, 1, 2))
        self.assertEqual(row.modules, ("src/a/thing.gd",))

    def test_a_test_changing_without_its_module_is_alone(self) -> None:
        self.repo.commit("src/thing.gd")
        for _ in range(3):
            self.repo.commit("tests/test_thing.gd")
        row = self.rows()["tests/test_thing.gd"]
        self.assertEqual(row.smells(3), ["alone"])
        self.assertEqual(row.smells(4), [])

    def test_a_test_and_its_module_changing_together_often_is_both(self) -> None:
        for _ in range(3):
            self.repo.commit("src/thing.gd", "tests/test_thing.gd")
        row = self.rows()["tests/test_thing.gd"]
        self.assertEqual(row.smells(3), ["both"])

    def test_a_mass_commit_is_left_out_of_every_count(self) -> None:
        self.repo.commit("src/thing.gd", "tests/test_thing.gd", *[f"docs/{i}.md" for i in range(5)])
        self.assertEqual(self.rows(mass=4)["tests/test_thing.gd"].test_commits, 0)
        self.assertEqual(self.rows(mass=50)["tests/test_thing.gd"].test_commits, 1)
        _, _, dropped, counted = tool.measure(90, 4, self.repo.root)
        self.assertEqual((dropped, counted), (1, 0))

    def test_a_tools_test_finds_its_script_by_either_spelling(self) -> None:
        self.repo.commit("tools/do-it.py", "tools/test_do_it.py", "tools/lone.py", "tools/test_orphan.py")
        rows, unmapped, _, _ = tool.measure(90, 50, self.repo.root)
        self.assertEqual([(r.test, r.modules) for r in rows], [("tools/test_do_it.py", ("tools/do-it.py",))])
        self.assertEqual(unmapped, ["tools/test_orphan.py"])


if __name__ == "__main__":
    unittest.main()
