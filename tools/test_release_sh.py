#!/usr/bin/env python3
"""Tests for tools/release.sh's stop at the release notes: a tag whose notes cannot be made is never
tagged, since its deploy would publish no release page.

The script runs in a throwaway clone, with stand-ins on PATH for `gh` (the test check is green), `uv`
(the two Python tools it asks) and `git`'s two writes, `tag` and `push`, which are written down and
not done. So no tag is made and nothing is pushed, whatever the script decides.
"""

from __future__ import annotations

import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent

GH = """#!/bin/sh
case "$1" in
    repo) echo owner/repo ;;
    api) echo success ;;
esac
"""

# `uv run --quiet python <script> <arguments>`: the fourth word is the script, what follows is its own.
UV = """#!/bin/sh
case "$4 $5" in
    */release-tags.py\\ latest) ;;
    */release-tags.py\\ next) echo v0.1.0 ;;
    */release-tags.py\\ root) echo v0.0.0 ;;
    */release-notes.py\\ *)
        if [ -n "$NOTES_FAIL" ]; then echo "refusing: no notes" >&2; exit 1; fi
        echo "## Game" ;;
    *) exit 64 ;;
esac
"""

GIT = """#!/bin/sh
case "$1" in
    tag|push) echo "$1" >> "$GIT_WRITES" ;;
    *) exec "$REAL_GIT" "$@" ;;
esac
"""


class ReleaseScriptTests(unittest.TestCase):
    def setUp(self) -> None:
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        stubs = root / "bin"
        stubs.mkdir()
        for name, text in (("gh", GH), ("uv", UV), ("git", GIT)):
            (stubs / name).write_text(text)
            (stubs / name).chmod(0o755)
        real_git = shutil.which("git")
        assert real_git
        self.writes = root / "git-writes"
        self.env = dict(
            os.environ,
            PATH=f"{stubs}{os.pathsep}{os.environ['PATH']}",
            REAL_GIT=real_git,
            GIT_WRITES=str(self.writes),
            GIT_AUTHOR_NAME="t",
            GIT_AUTHOR_EMAIL="t@example.com",
            GIT_COMMITTER_NAME="t",
            GIT_COMMITTER_EMAIL="t@example.com",
        )
        self.env.pop("NAPPY_AGENT_ROLE", None)

        origin = root / "origin"
        (origin / "tools").mkdir(parents=True)
        for name in ("release.sh", "lib_agent_role.sh"):
            shutil.copy2(TOOLS / name, origin / "tools" / name)
        for args in (("init", "-q", "-b", "main"), ("add", "-A"), ("commit", "-q", "-m", "a commit")):
            subprocess.run([real_git, *args], cwd=origin, env=self.env, check=True)
        self.clone = root / "clone"
        subprocess.run([real_git, "clone", "-q", str(origin), str(self.clone)], env=self.env, check=True)

    def release(self, *args: str, notes_fail: bool) -> subprocess.CompletedProcess[str]:
        env = dict(self.env, NOTES_FAIL="1" if notes_fail else "")
        return subprocess.run(
            [str(self.clone / "tools" / "release.sh"), *args],
            env=env,
            capture_output=True,
            text=True,
            timeout=60,
            check=False,
        )

    def git_writes(self) -> list[str]:
        return self.writes.read_text().split() if self.writes.exists() else []

    def test_notes_that_cannot_be_made_stop_the_release_before_the_tag(self) -> None:
        for args in (("minor",), ("minor", "push")):
            with self.subTest(args=args):
                result = self.release(*args, notes_fail=True)
                self.assertNotEqual(result.returncode, 0, result.stdout)
                self.assertIn("refusing: tools/release-notes.py could not make the notes for v0.1.0", result.stderr)
                self.assertIn("Nothing was tagged", result.stderr)
                self.assertEqual(self.git_writes(), [])

    def test_with_notes_the_same_run_goes_on_to_the_tag_and_the_push(self) -> None:
        result = self.release("minor", "push", notes_fail=False)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.git_writes(), ["tag", "push"])


if __name__ == "__main__":
    unittest.main()
