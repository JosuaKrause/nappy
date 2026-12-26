"""Cases for `tools/evidence_deletion.py`: a folder that lacks any one proof stays."""

from __future__ import annotations

import dataclasses
import datetime
import tempfile
import unittest
from collections.abc import Mapping
from pathlib import Path

from evidence_deletion import (
    PREFIX,
    File,
    Folder,
    Known,
    Reading,
    digest,
    lacking,
    names_in,
    proven,
    read_readings,
    role,
    versions,
    young,
)

NAME = "quiet-crab-roofs-2026-10-01"
COMMIT = "867d2c4a" + "0" * 32
RUN = "rig-145442-seed4242-v0.16.0-1-g867d2c4a"
COMMAND = "tools/shot.sh out.png 8 --seed 4242 --walk 3n"
PAPER = "The roofs at dusk.\n\n```sh\ntools/shot.sh out.png 8 --seed 4242 \\\n  --walk 3n\n```\n"
LOG = "nappy rig log  2026-10-01T14:54:42  version v0.16.0-1-g867d2c4a\n"
TEXTS = {"README.md": PAPER, f"{RUN}/run.log": LOG}
IN_ORDER = Known(on_github={COMMIT, f"{COMMIT}:tools/shot.sh"})
READING = Reading("", ("rig-*/*.png",), COMMIT, COMMAND, "a proof of the roofs, nobody is asked")


def folder(texts: Mapping[str, str] = TEXTS, *more: str) -> Folder:
    paths = [*texts, f"{RUN}/a.png", *more]
    return Folder(NAME, tuple(File(path, 10, str(hash(path))) for path in paths), texts)


def lacks(held: Folder, reading: Reading | None = READING, known: Known = IN_ORDER) -> list[str]:
    """The numbers of the proofs `held` lacks, read as `reading` has it."""
    if reading is not None:
        stamped = dataclasses.replace(reading, digest=digest(held, known.about.get(NAME, ())))
        known = dataclasses.replace(known, readings={NAME: [stamped]})
    return sorted({lack.split(":")[0] for lack in lacking(held, known)})


class ProofsTest(unittest.TestCase):
    def test_a_folder_with_every_proof_gives_up_the_pictures_its_reading_names(self) -> None:
        held = folder(TEXTS, "sheet.png", f"{RUN}/burst.json")
        self.assertEqual(lacks(held), [])
        self.assertEqual([f.path for f in proven(held, [READING])], [f"{RUN}/a.png"])
        everything = dataclasses.replace(READING, goes=("*",))
        self.assertEqual([f.path for f in proven(held, [everything])], [f"{RUN}/a.png", "sheet.png"], "no text goes")

    def test_without_a_full_recipe_it_stays(self) -> None:
        self.assertEqual(lacks(folder({f"{RUN}/run.log": LOG})), ["1"], "no paper")
        told = {**TEXTS, "README.md": "Taken with tools/shot.sh at dusk."}
        self.assertEqual(lacks(folder(told)), ["1"], "the paper does not write the command that was read")
        self.assertEqual(lacks(folder({**TEXTS, "README.md": "A picture of the roofs."})), ["1"], "no command")
        self.assertEqual(lacks(folder(TEXTS, "sheet.py")), ["1"], "a script whose inputs are not known")
        self.assertEqual(
            lacks(folder(), READING, Known(on_github={f"{COMMIT}:tools/shot.sh"})), ["1"], "no such commit"
        )
        self.assertEqual(lacks(folder(), READING, Known(on_github={COMMIT})), ["1"], "the script is not in the commit")
        for texts in ({f"{RUN}/run.log": LOG}, {**TEXTS, "README.md": "A picture of the roofs."}):
            self.assertEqual(lacks(folder(texts), None), ["1", "read"], "also where nobody has read it")
        vague = dataclasses.replace(READING, command="8 --seed 4242")
        self.assertEqual(lacks(folder(), vague), ["1"], "a command that runs nothing")

    def test_without_a_clean_checkout_it_stays(self) -> None:
        unnamed = Folder(NAME, (File("a.png", 10, "a"),), {"README.md": f"{PAPER} At {COMMIT}, by Godot v4.7.2."})
        self.assertEqual(lacks(unnamed, dataclasses.replace(READING, goes=("a.png",))), ["2"], "no version")
        self.assertEqual(lacks(unnamed, None), ["2", "read"])
        other = dataclasses.replace(READING, commit="1" * 40)
        there = {other.commit, f"{other.commit}:tools/shot.sh"}
        self.assertEqual(lacks(folder(), other, Known(on_github=there)), ["2"], "a version of another commit")
        for path in ("README.md", "before/run.log", "excerpt.txt", "burst.json"):
            texts = {**TEXTS, path: f"{TEXTS.get(path, '')} version v0.16.0-1-g867d2c4a-dirty"}
            self.assertEqual(lacks(folder(texts)), ["2"], path)
        self.assertEqual(lacks(folder(TEXTS, f"{RUN}-dirty/a.png")), ["2"], "a run's name")
        dirty = {path: text.replace("867d2c4a", "867d2c4a-dirty") for path, text in TEXTS.items()}
        only = Folder(NAME, (File("a.png", 10, "a"),), dirty)
        self.assertEqual(versions(only), {}, "a version of a changed checkout is no clean one")
        self.assertEqual(lacks(only, dataclasses.replace(READING, goes=("a.png",))), ["2"])

    def test_what_the_player_was_asked_or_gave_stays(self) -> None:
        self.assertEqual(
            lacks(folder(), READING, dataclasses.replace(IN_ORDER, asked={NAME: "docs/playtests/PLAYTEST-1.md"})), ["3"]
        )
        for path in ("run-170256-seed42/a.png", "nappy-frames-seed67.json", "IMG_2041.png", "x/Screenshot 2026.png"):
            self.assertEqual(lacks(folder(TEXTS, path)), ["3"], path)
        self.assertEqual(lacks(folder({**TEXTS, "x.log": "nappy run log  2026-10-01"})), ["3"])

    def test_what_is_young_or_needed_stays(self) -> None:
        self.assertEqual(
            lacks(folder(), READING, dataclasses.replace(IN_ORDER, held={NAME: "docs/TODO.md names it"})), ["4"]
        )
        day = datetime.date(2026, 10, 9)
        self.assertIsNone(young(NAME, "2026-10-01", day, 7))
        self.assertIsNotNone(young(NAME, "2026-10-02", day, 7), "a file of seven days ago")
        self.assertIsNotNone(young(NAME, "2026-09-01", datetime.date(2026, 10, 8), 7), "the day in the name")
        self.assertIsNotNone(young("merry-elk", "", day, 7), "no known day")

    def test_what_nobody_has_read_as_it_is_now_stays(self) -> None:
        self.assertEqual(lacks(folder(), None), ["read"])
        self.assertEqual(lacks(folder(), dataclasses.replace(READING, goes=("b.png",))), ["read"], "names no picture")
        now = dataclasses.replace(IN_ORDER, about={NAME: ["a record: the player chose it"]})
        for before in (folder(), folder(TEXTS, "b.png")):
            stamped = dataclasses.replace(READING, digest=digest(before, ()))
            told = lacking(folder(), dataclasses.replace(now, readings={NAME: [stamped]}))
            self.assertEqual(len(told), 1)
            self.assertIn("changed since it was read", told[0])


class NamesTest(unittest.TestCase):
    def test_how_a_text_names_a_folder(self) -> None:
        self.assertEqual(names_in(f"the sheets in `{NAME}/`.", [NAME]), {NAME})
        self.assertEqual(names_in("the entry merry-elk asks for it", ["merry-elk"]), set())
        self.assertEqual(names_in("docs/evidence/merry-elk/", ["merry-elk"]), {"merry-elk"})
        self.assertEqual(names_in("docs/evidence/quiet-crab-*", [NAME, "quiet-crow-2026-10-01"]), {NAME})

    def test_what_a_file_that_names_a_folder_means_for_it(self) -> None:
        for path, means in (
            ("docs/TODO.md", "holds"),
            ("docs/review/a.md", "holds"),
            ("tests/test_a.gd", "holds"),
            (PREFIX + "README.md", "holds"),
            (PREFIX + "other-2026-10-01/compose.py", "holds"),
            (PREFIX + "other-2026-10-01/README.md", "about"),
            ("docs/decisions/a.md", "about"),
            ("docs/playtests/PLAYTEST-1.md", "asked"),
            ("tools/evidence-deletion-read.tsv", "nothing"),
            (PREFIX + "brisk-gecko-what-goes-2026-12-25/table.md", "nothing"),
        ):
            self.assertEqual(role(path), means, path)


class ReadingsTest(unittest.TestCase):
    def test_the_file_of_what_was_read_is_whole(self) -> None:
        self.assertTrue(read_readings())
        with tempfile.TemporaryDirectory() as scratch:
            path = Path(scratch) / "read.tsv"
            for line in ("a\tb\tc\t867d2c4a\te\tf\n", f"a\tb\tc\t{COMMIT}\te\n", f"a\tb\t\t{COMMIT}\te\tf\n"):
                path.write_text(line)
                with self.assertRaises(ValueError):
                    read_readings(path)


if __name__ == "__main__":
    unittest.main()
