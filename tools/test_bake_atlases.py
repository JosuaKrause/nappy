#!/usr/bin/env python3
"""What `tools/bake-atlases.sh` does, on a tree of its own.

The script is copied into a temporary repository with a stand-in `cargo`, whose built program writes a
page and the manifest the real one writes. Held here: a bake is made where something has moved and only
there, `--check` builds and bakes nothing, and a bake that does not say what it read fails.
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent

# What `cargo build` leaves behind here: a program that bakes one page and says what it read.
PROGRAM = """#!/usr/bin/env python3
import hashlib, json, sys
from pathlib import Path

root = Path(sys.argv[sys.argv.index("--root") + 1])
into = Path(sys.argv[sys.argv.index("--into") + 1])
into.mkdir(parents=True, exist_ok=True)
read = ["assets/atlases/membership.json", "art/ui/a.svg"]
inputs = {path: hashlib.sha1((root / path).read_bytes()).hexdigest() for path in read}
(into / "ui.png").write_text("page")
(into / "regions.json").write_text("{}")
manifest = {
    "version": 1,
    "mode": "svg" if "--svg" in sys.argv else "png",
    "digest": "sha1",
    "files": ["ui.png", "regions.json"],
    "inputs": inputs,
}
(into / "bake_manifest.json").write_text(json.dumps(manifest))
with (root / "bakes").open("a") as log:
    log.write("bake\\n")
"""

CARGO = """#!/bin/sh
echo "$1" >> "$CARGO_LOG"
mkdir -p "$CARGO_TARGET_DIR/release"
cp "$PROGRAM" "$CARGO_TARGET_DIR/release/bake-without-godot"
"""


class BakeTests(unittest.TestCase):
    def setUp(self) -> None:
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name) / "repository"
        for folder in ("tools", "art/ui", "art/illustrated/svg-transfer/ui", "assets/atlases", "bin"):
            (self.root / folder).mkdir(parents=True)
        for name in ("bake-atlases.sh", "lib_baker_cargo.sh", "lib_disk_headroom.sh"):
            shutil.copy2(TOOLS / name, self.root / "tools" / name)
        (self.root / "tools/game.sh").write_text("RUST=0.0.0\n")
        (self.root / "art/ui/a.svg").write_text("<svg/>")
        (self.root / "assets/atlases/membership.json").write_text(
            json.dumps({"version": 1, "groups": {"ui": {"members": ["art/ui/a.svg"]}}})
        )
        self.executable(self.root / "bin/cargo", CARGO)
        self.executable(self.root / "bin/program", PROGRAM)
        self.env = {
            **os.environ,
            "PATH": f"{self.root / 'bin'}{os.pathsep}{os.environ['PATH']}",
            "NAPPY_RUST_TOOLS": str(self.root / "no-pinned-rust"),
            "NAPPY_HEADROOM_CHECK": "off",
            "CARGO_TARGET_DIR": str(self.root / "target"),
            "CARGO_LOG": str(self.root / "cargo-calls"),
            "PROGRAM": str(self.root / "bin/program"),
        }

    def executable(self, path: Path, text: str) -> None:
        path.write_text(text)
        path.chmod(0o755)

    def bake(self, *flags: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [str(self.root / "tools/bake-atlases.sh"), *flags],
            env=self.env,
            capture_output=True,
            text=True,
            check=False,
            timeout=60,
        )

    def calls(self, name: str) -> list[str]:
        path = self.root / name
        return path.read_text().splitlines() if path.exists() else []

    def test_check_on_a_tree_never_baked_says_so_and_builds_nothing(self) -> None:
        result = self.bake("--check")
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn("no bake manifest", result.stderr)
        self.assertIn("run tools/bake-atlases.sh to rebuild", result.stderr)
        self.assertEqual(self.calls("cargo-calls"), [])

    def test_a_bake_is_made_once_and_forced_again(self) -> None:
        first = self.bake()
        self.assertEqual(first.returncode, 0, first.stdout + first.stderr)
        self.assertEqual(self.bake("--check").returncode, 0)
        again = self.bake()
        self.assertIn("nothing baked", again.stdout)
        self.assertEqual(len(self.calls("bakes")), 1)
        self.assertEqual(self.bake("--force").returncode, 0)
        self.assertEqual(len(self.calls("bakes")), 2)

    def test_a_group_whose_pictures_all_lie_on_other_pages_is_not_missing(self) -> None:
        groups = {name: {"members": [f"art/ui/{name}.svg"]} for name in ("a", "ui")}
        (self.root / "assets/atlases/membership.json").write_text(json.dumps({"version": 1, "groups": groups}))
        self.assertEqual(self.bake().returncode, 0)
        self.assertEqual(self.bake("--check").returncode, 0)

    def test_a_moved_input_a_new_transfer_another_mode_and_a_lost_page_are_stale(self) -> None:
        self.assertEqual(self.bake().returncode, 0)
        page = self.root / "build/bake-without-godot/ui.png"
        transfer = self.root / "art/illustrated/svg-transfer/ui/a.png"
        picture = self.root / "art/ui/a.svg"

        def reason(*flags: str) -> str:
            result = self.bake("--check", *flags)
            self.assertEqual(result.returncode, 1, result.stdout)
            return result.stderr

        self.assertIn("svg mode wanted", reason("--svg"))
        transfer.write_text("new")
        self.assertIn("new transfers", reason())
        transfer.unlink()
        picture.write_text("<svg></svg>")
        self.assertIn("1 changed (art/ui/a.svg)", reason())
        picture.write_text("<svg/>")
        page.unlink()
        self.assertIn("missing output: ui.png", reason())

    def test_a_bake_whose_manifest_does_not_fit_fails(self) -> None:
        program = self.root / "bin/program"
        program.write_text(PROGRAM.replace("hashlib.sha1", "hashlib.sha256"))
        result = self.bake()
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertIn("still stale", result.stderr)


if __name__ == "__main__":
    unittest.main()
