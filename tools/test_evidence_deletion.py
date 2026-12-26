"""Cases for `tools/evidence_deletion.py`: what names a folder, and what keeps a file."""

from __future__ import annotations

import unittest

from evidence_deletion import Verdict, judge, name_unit, names_in, player_root, table_row

FOLDER = "quiet-crab-roofs-2026-12-01"
CAPTURE = "archive/session-captures/2026-09-12/rig-145442-seed4242-v0.8.2"


def kind(
    path: str,
    size: int = 100,
    named: dict[str, list[str]] | None = None,
    scripts: dict[str, set[str]] | None = None,
    recipes: set[str] | None = None,
) -> str:
    verdict: Verdict = judge(path, size, named or {}, scripts or {}, recipes or {FOLDER})
    return verdict.kind


class NamesTest(unittest.TestCase):
    def test_a_dated_folder_is_named_by_its_name_alone(self) -> None:
        self.assertEqual(names_in(f"the sheets in `{FOLDER}/`.", [FOLDER]), {FOLDER})

    def test_an_undated_folder_is_named_only_as_evidence(self) -> None:
        self.assertEqual(names_in("the entry merry-elk asks for it", ["merry-elk"]), set())
        self.assertEqual(names_in("docs/evidence/merry-elk/", ["merry-elk"]), {"merry-elk"})

    def test_a_name_with_a_star_names_every_folder_that_starts_so(self) -> None:
        text = "the runs under docs/evidence/quiet-crab-*"
        self.assertEqual(names_in(text, [FOLDER, "quiet-crow-2026-12-01"]), {FOLDER})

    def test_a_capture_of_the_archive_is_a_unit_of_its_own(self) -> None:
        path = f"{CAPTURE}/asked/001.png"
        self.assertEqual(name_unit(path), CAPTURE)
        self.assertEqual(table_row(path), "archive/session-captures/2026-09-12")
        self.assertEqual(names_in(f"see {CAPTURE}/run.log", [CAPTURE]), {CAPTURE})


class JudgeTest(unittest.TestCase):
    def test_what_came_from_the_player_stays_even_where_it_could_go(self) -> None:
        log = f"{FOLDER}/run-170256-seed4216201080-v0.28.0/run.log"
        self.assertEqual(kind(log), "player")
        self.assertEqual(kind(f"{FOLDER}/nappy-frames-seed67-2026-10-11.json"), "player")
        self.assertEqual(player_root(log), f"{FOLDER}/run-170256-seed4216201080-v0.28.0/", "the whole run")

    def test_a_numbered_run_of_a_measurement_is_no_play(self) -> None:
        self.assertEqual(kind(f"{FOLDER}/run-2.txt"), "goes")

    def test_a_named_folder_stays_whole(self) -> None:
        self.assertEqual(kind(f"{FOLDER}/a.png", named={FOLDER: ["docs/TODO.md"]}), "named")

    def test_scripts_stored_commands_and_named_data_stay(self) -> None:
        self.assertEqual(kind(f"{FOLDER}/sheet.py"), "source")
        self.assertEqual(kind(f"{FOLDER}/walk.gd.txt"), "source")
        self.assertEqual(kind(f"{FOLDER}/bursts/command.txt"), "source")
        self.assertEqual(kind(f"{FOLDER}/frozen-inputs/a.png"), "input")
        self.assertEqual(kind(f"{FOLDER}/parts.json", scripts={FOLDER: {"parts.json"}}), "input")

    def test_a_folder_that_says_how_it_was_made_gives_up_its_pictures(self) -> None:
        self.assertEqual(kind(f"{FOLDER}/a.png"), "goes")
        self.assertEqual(kind(f"{FOLDER}/a.png", recipes={"another"}), "doubt")

    def test_an_image_models_folder_and_a_frame_record_are_doubts(self) -> None:
        folder = "comic-dogs-2026-09-27"
        self.assertEqual(kind(f"{folder}/a.png", recipes={folder}), "doubt")
        self.assertEqual(kind(f"{FOLDER}/1.record.json.gz"), "doubt")


if __name__ == "__main__":
    unittest.main()
