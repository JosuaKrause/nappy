#!/usr/bin/env python3
"""Tests for tools/page-branch.py, each against a throwaway bare repository and a clone of it: never GitHub."""

from __future__ import annotations

import contextlib
import importlib.util
import io
import os
import subprocess
import sys
import tempfile
import threading
import unittest
from collections.abc import Iterator
from pathlib import Path
from typing import Any
from unittest import mock

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))

SPEC = importlib.util.spec_from_file_location("page_branch", Path(__file__).with_name("page-branch.py"))
assert SPEC and SPEC.loader
page_branch = importlib.util.module_from_spec(SPEC)
sys.modules["page_branch"] = page_branch
SPEC.loader.exec_module(page_branch)

FOLDER = "brisk-gecko-a-door-2026-12-28"
ROLE_ENV = ["env", "GIT_AUTHOR_NAME=role[bot]", "GIT_COMMITTER_NAME=role[bot]"]
ROLE_ENV += ["GIT_AUTHOR_EMAIL=role@example.com", "GIT_COMMITTER_EMAIL=role@example.com"]


def picture(shade: int = 0, kind: str = "WEBP", **options: Any) -> bytes:
    """The bytes of a small flat picture, another for another shade."""
    out = io.BytesIO()
    Image.new("RGB", (4, 4), (shade, 0, 0)).save(out, kind, **options)
    return out.getvalue()


def noise() -> bytes:
    """A clean PNG over the cap of a still."""
    out = io.BytesIO()
    Image.frombytes("RGB", (400, 300), os.urandom(400 * 300 * 3)).save(out, "PNG")
    return out.getvalue()


def git(root: Path, *args: str) -> str:
    return subprocess.run(["git", "-C", str(root), *args], check=True, capture_output=True, text=True).stdout.strip()


def as_role(command: list[str]) -> list[str]:
    """The stand-in for the identity wrapper: the same command under a role's name, with no token."""
    return [*ROLE_ENV, *command]


class Page:
    """A bare `origin` with `main` and the page's branch, and a clone of it on `main`."""

    def __init__(self, base: Path) -> None:
        self.origin = base / "someone" / "game.git"
        self.origin.parent.mkdir()
        subprocess.run(["git", "init", "-q", "--bare", "-b", "main", str(self.origin)], check=True)
        seed = self.clone(base / "seed")
        (seed / "game.txt").write_text("game\n", encoding="utf-8")
        git(seed, "add", "-A")
        git(seed, "commit", "-q", "-m", "main")
        git(seed, "push", "-q", "origin", "HEAD:main")
        git(seed, "checkout", "-q", "-b", page_branch.BRANCH)
        (seed / "docs/evidence/old-2026-12-01").mkdir(parents=True)
        (seed / "docs/evidence/old-2026-12-01/a.webp").write_bytes(b"old")
        git(seed, "add", "-A")
        git(seed, "commit", "-q", "-m", "page")
        git(seed, "push", "-q", "origin", page_branch.BRANCH)
        self.seed = seed
        self.work = self.clone(base / "work")
        self.files = base / "files"
        self.files.mkdir()

    def clone(self, to: Path) -> Path:
        subprocess.run(["git", "clone", "-q", str(self.origin), str(to)], check=True, capture_output=True)
        git(to, "config", "user.email", "t@example.com")
        git(to, "config", "user.name", "t")
        return to

    def file(self, name: str, data: bytes) -> Path:
        path = self.files / name
        path.write_bytes(data)
        return path

    def head(self) -> str:
        return git(self.origin, "rev-parse", page_branch.BRANCH)

    def held(self, path: str) -> str:
        return git(self.origin, "show", f"{page_branch.BRANCH}:{path}")

    def move(self, name: str) -> None:
        """Another builder pushes to the page's branch from another clone."""
        git(self.seed, "pull", "-q", "origin", page_branch.BRANCH)
        (self.seed / name).write_text(name, encoding="utf-8")
        git(self.seed, "add", "-A")
        git(self.seed, "commit", "-q", "-m", name)
        git(self.seed, "push", "-q", "origin", page_branch.BRANCH)


@contextlib.contextmanager
def page() -> Iterator[Page]:
    with tempfile.TemporaryDirectory() as raw:
        yield Page(Path(raw))


class PutTests(unittest.TestCase):
    def test_a_file_lands_on_the_branch_and_nothing_is_checked_out(self) -> None:
        with page() as at:
            before_head = git(at.work, "rev-parse", "HEAD")
            before_index = (at.work / ".git/index").read_bytes()
            old = at.head()
            done = page_branch.put(at.work, [at.file("door.webp", b"door")], FOLDER, "the door", as_role)
            self.assertTrue(done.new)
            self.assertEqual(done.commit, at.head())
            self.assertEqual(git(at.origin, "rev-parse", f"{done.commit}^"), old)
            self.assertEqual(at.held(f"docs/evidence/{FOLDER}/door.webp"), "door")
            self.assertEqual(at.held("docs/evidence/old-2026-12-01/a.webp"), "old")
            self.assertEqual(at.held("game.txt"), "game")
            self.assertEqual(git(at.origin, "log", "-1", "--format=%an|%s", done.commit), "role[bot]|the door")
            self.assertEqual(git(at.work, "rev-parse", "HEAD"), before_head)
            self.assertEqual(git(at.work, "status", "--porcelain"), "")
            self.assertEqual((at.work / ".git/index").read_bytes(), before_index)
            self.assertEqual(git(at.origin, "log", "--format=%s", "main"), "main")

    def test_a_sparse_checkout_keeps_every_file_of_the_branch(self) -> None:
        with page() as at:
            git(at.work, "sparse-checkout", "set", "--no-cone", "/*", "!/docs/")
            page_branch.put(at.work, [at.file("door.webp", b"door")], FOLDER, "m", as_role)
            self.assertEqual(at.held("docs/evidence/old-2026-12-01/a.webp"), "old")

    def test_only_the_commit_and_the_push_run_as_the_role_and_the_push_is_never_forced(self) -> None:
        with page() as at:
            seen: list[list[str]] = []

            def recording(command: list[str]) -> list[str]:
                seen.append(command)
                return as_role(command)

            page_branch.put(at.work, [at.file("door.webp", b"door")], FOLDER, "m", recording)
            self.assertEqual([command[1] for command in seen], ["commit-tree", "push"])
            refspec = seen[1][-1]
            self.assertFalse(refspec.startswith("+"))
            self.assertFalse([word for word in seen[1] if word.startswith("--force") or word == "-f"])

    def test_the_same_content_again_makes_no_commit(self) -> None:
        with page() as at:
            door = at.file("door.webp", b"door")
            first = page_branch.put(at.work, [door], FOLDER, "m", as_role)
            again = page_branch.put(at.work, [door], FOLDER, "m", as_role)
            self.assertFalse(again.new)
            self.assertEqual(again.commit, first.commit)
            self.assertEqual(at.head(), first.commit)

    def test_a_delivered_file_is_not_replaced_unless_asked(self) -> None:
        with page() as at:
            page_branch.put(at.work, [at.file("README.md", b"one")], FOLDER, "m", as_role)
            head = at.head()
            changed = at.file("README.md", b"two")
            with self.assertRaisesRegex(page_branch.PageError, "another name"):
                page_branch.put(at.work, [changed], FOLDER, "m", as_role)
            self.assertEqual(at.head(), head)
            page_branch.put(at.work, [changed], FOLDER, "m", as_role, replace=True)
            self.assertEqual(at.held(f"docs/evidence/{FOLDER}/README.md"), "two")

    def test_replace_reaches_the_readme_and_no_delivered_picture(self) -> None:
        with page() as at:
            files = [at.file("README.md", b"one"), at.file("door.webp", b"door")]
            page_branch.put(at.work, files, FOLDER, "m", as_role)
            head = at.head()
            files = [at.file("README.md", b"two"), at.file("door.webp", b"another door")]
            with self.assertRaisesRegex(page_branch.PageError, "door.webp is on the branch already"):
                page_branch.put(at.work, files, FOLDER, "m", as_role, replace=True)
            self.assertEqual(at.head(), head)
            self.assertEqual(at.held(f"docs/evidence/{FOLDER}/door.webp"), "door")

    def test_a_branch_that_moved_before_the_push_is_tried_again_on_its_new_head(self) -> None:
        with page() as at:
            moves: list[bool] = []

            def moving(command: list[str]) -> list[str]:
                if command[1] == "push" and not moves:
                    moves.append(True)
                    at.move("other.txt")
                return as_role(command)

            done = page_branch.put(at.work, [at.file("door.webp", b"door")], FOLDER, "m", moving)
            self.assertEqual(done.commit, at.head())
            self.assertEqual(at.held("other.txt"), "other.txt")
            self.assertEqual(at.held(f"docs/evidence/{FOLDER}/door.webp"), "door")

    def test_a_branch_that_always_moves_gives_up(self) -> None:
        with page() as at:
            count: list[int] = []

            def moving(command: list[str]) -> list[str]:
                if command[1] == "push":
                    count.append(1)
                    at.move(f"other{len(count)}.txt")
                return as_role(command)

            with self.assertRaisesRegex(page_branch.PageError, "moved"):
                page_branch.put(at.work, [at.file("door.webp", b"door")], FOLDER, "m", moving, attempts=2)
            self.assertEqual(len(count), 2)

    def test_a_push_refused_for_another_reason_is_not_retried(self) -> None:
        with page() as at:
            hook = at.origin / "hooks/pre-receive"
            hook.write_text("#!/bin/sh\necho no >&2\nexit 1\n", encoding="utf-8")
            hook.chmod(0o755)
            pushes: list[list[str]] = []

            def counting(command: list[str]) -> list[str]:
                if command[1] == "push":
                    pushes.append(command)
                return as_role(command)

            with self.assertRaisesRegex(page_branch.PageError, "refused"):
                page_branch.put(at.work, [at.file("door.webp", b"door")], FOLDER, "m", counting)
            self.assertEqual(len(pushes), 1)

    def test_a_branch_the_remote_lacks_is_never_made(self) -> None:
        with page() as at:
            with self.assertRaises(page_branch.PageError):
                page_branch.put(at.work, [at.file("a.webp", b"a")], FOLDER, "m", as_role, branch="no-such-branch")
            self.assertEqual(git(at.origin, "branch", "--list", "no-such-branch"), "")

    def test_several_at_once_all_land(self) -> None:
        with page() as at:
            failures: list[BaseException] = []

            def one(index: int) -> None:
                try:
                    path = at.file(f"p{index}.webp", f"picture {index}".encode())
                    page_branch.put(at.work, [path], FOLDER, "m", as_role)
                except BaseException as error:
                    failures.append(error)

            threads = [threading.Thread(target=one, args=(index,)) for index in range(5)]
            for thread in threads:
                thread.start()
            for thread in threads:
                thread.join()
            self.assertEqual(failures, [])
            for index in range(5):
                self.assertEqual(at.held(f"docs/evidence/{FOLDER}/p{index}.webp"), f"picture {index}")

    def test_a_held_lock_is_waited_for_and_then_given_up_on(self) -> None:
        with page() as at:
            lock = at.work / ".git/page-branch.lock"
            with page_branch.locked(lock, 1), self.assertRaisesRegex(page_branch.PageError, "held"):
                page_branch.put(at.work, [at.file("a.webp", b"a")], FOLDER, "m", as_role, lock_wait=0.3)

    def test_the_default_wrapper_is_the_identity_tools(self) -> None:
        command = page_branch.identity_wrap("claude-coder")(["git", "push"])
        self.assertTrue(command[1].endswith("tools/agent-identity.py"), command)
        self.assertEqual(command[2:], ["run", "claude-coder", "--", "git", "push"])


class MainTests(unittest.TestCase):
    def run_main(self, args: list[str], root: Path) -> tuple[int, str, str]:
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            try:
                code = page_branch.main(args, root=root, wrap=as_role)
            except SystemExit as stop:
                code = int(stop.code or 0)
        return code, out.getvalue(), err.getvalue()

    def base(self, at: Page, *files: Path) -> list[str]:
        return ["--role", "claude-coder", "--folder", FOLDER, *[str(file) for file in files]]

    def test_it_prints_a_link_by_the_new_commit(self) -> None:
        with page() as at:
            code, out, err = self.run_main(self.base(at, at.file("the door.webp", picture())), at.work)
            self.assertEqual(code, 0, err)
            commit = at.head()
            self.assertIn(f"pushed: {commit}", out)
            self.assertIn(
                f"https://raw.githubusercontent.com/someone/game/{commit}/docs/evidence/{FOLDER}/the%20door.webp", out
            )

    def test_a_folder_with_no_readme_on_the_branch_is_said(self) -> None:
        with page() as at:
            code, _, err = self.run_main(self.base(at, at.file("a.webp", picture())), at.work)
            self.assertEqual(code, 0)
            self.assertIn("no README", err)
            code, _, err = self.run_main(self.base(at, at.file("README.md", b"r")), at.work)
            self.assertEqual(code, 0)
            self.assertNotIn("no README", err)

    def test_the_message_is_read_from_a_file(self) -> None:
        with page() as at:
            message = at.file("message", b"Evidence: the door\n\nCo-Authored-By: someone <a@b>\n")
            args = ["--message-file", str(message), *self.base(at, at.file("a.webp", picture()))]
            self.assertEqual(self.run_main(args, at.work)[0], 0)
            self.assertIn("Co-Authored-By: someone", git(at.origin, "log", "-1", "--format=%B", at.head()))

    def test_help_is_printed_and_nothing_is_done(self) -> None:
        with page() as at:
            head = at.head()
            for flag in ("--help", "-h"):
                code, out, _ = self.run_main([flag], at.work)
                self.assertEqual(code, 0)
                self.assertIn("usage: tools/page-branch.py", out)
                self.assertIn("never merged", out)
            self.assertEqual(at.head(), head)

    def test_refusals_come_before_any_work(self) -> None:
        with page() as at:
            head = at.head()
            good = str(at.file("a.webp", picture()))
            big = str(at.file("big.webp", b"x" * 1_000_001))
            (at.files / "other").mkdir()
            twin = at.files / "other" / "a.webp"
            twin.write_bytes(picture(9))
            cases = {
                "no role": ["--folder", FOLDER, good],
                "a reviewer": ["--role", "claude-reviewer", "--folder", FOLDER, good],
                "no folder": ["--role", "claude-coder", good],
                "a folder with no date": ["--role", "claude-coder", "--folder", "door", good],
                "a folder with a path": ["--role", "claude-coder", "--folder", f"../{FOLDER}", good],
                "no file": ["--role", "claude-coder", "--folder", FOLDER],
                "a missing file": ["--role", "claude-coder", "--folder", FOLDER, good + ".no"],
                "too big": ["--role", "claude-coder", "--folder", FOLDER, big],
                "two of one name": ["--role", "claude-coder", "--folder", FOLDER, good, str(twin)],
                "an unknown flag": ["--role", "claude-coder", "--folder", FOLDER, "--force", good],
                "a missing message": ["--role", "claude-coder", "--folder", FOLDER, "--message-file", "none", good],
            }
            for label, args in cases.items():
                with self.subTest(label):
                    with mock.patch.object(page_branch, "put") as put:
                        code, _, err = self.run_main(args, at.work)
                    self.assertEqual(code, 2, err)
                    self.assertIn("usage: tools/page-branch.py", err)
                    put.assert_not_called()
            self.assertEqual(at.head(), head)

    def test_a_picture_with_a_place_in_it_is_refused_and_nothing_is_pushed(self) -> None:
        exif = Image.Exif()
        exif[0x8825] = {1: "N", 2: (52.0, 30.0, 0.0), 3: "E", 4: (13.0, 24.0, 0.0)}
        with page() as at:
            head = at.head()
            for name, data, said in (
                ("photo.webp", picture(exif=exif), "EXIF data"),
                ("photo.jpg", picture(kind="JPEG", exif=exif), "EXIF data"),
                ("photo.png", picture(kind="PNG", exif=exif), "EXIF data"),
                ("film.mp4", b"\x00\x00\x00\x18ftypmp42", "cannot be read through"),
            ):
                with self.subTest(name=name), mock.patch.object(page_branch, "put") as put:
                    clean = at.file("a.webp", picture())
                    code, _, err = self.run_main(self.base(at, clean, at.file(name, data)), at.work)
                    self.assertEqual(code, 2, err)
                    self.assertIn(f"{name}: ", err)
                    self.assertIn(said, err)
                    put.assert_not_called()
            self.assertEqual(at.head(), head)

    def test_a_picture_the_check_would_fail_is_warned_of(self) -> None:
        with page() as at:
            code, _, err = self.run_main(self.base(at, at.file("a.png", noise())), at.work)
            self.assertEqual(code, 0)
            self.assertIn("not a WebP", err)
            self.assertIn("over the 300,000-byte cap", err)

    def test_a_failure_is_said_without_a_traceback(self) -> None:
        with page() as at:
            git(at.work, "remote", "set-url", "origin", str(at.files / "gone"))
            code, _, err = self.run_main(self.base(at, at.file("a.webp", picture())), at.work)
            self.assertEqual(code, 1)
            self.assertTrue(err.startswith("page-branch: "), err)


if __name__ == "__main__":
    os.environ.pop("GIT_DIR", None)
    unittest.main()
