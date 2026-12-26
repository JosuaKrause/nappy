"""Cases for `tools/evidence_deletion.py`: what names a folder, and what keeps a file."""

from __future__ import annotations

import datetime
import tempfile
import unittest
from collections.abc import Mapping
from pathlib import Path

import evidence_deletion
from evidence_deletion import (
    PREFIX,
    RECIPE,
    Change,
    File,
    Known,
    beside_changed,
    holding_commit,
    is_keeper,
    is_scene,
    judge,
    linked_files,
    name_unit,
    names_in,
    played,
    player_root,
    runs_one,
    table_row,
    tells_how,
    young_units,
)
from lib_evidence_reading import Settled, called_theirs, digest, passages, read_settled

FOLDER = "quiet-crab-roofs-2026-12-01"
CAPTURE = "archive/session-captures/2026-09-12/rig-145442-seed4242-v0.8.2"
LARGE = 64 * 1024 + 1


def kind(path: str, size: int = LARGE, known: Known | None = None) -> str:
    return judge(path, size, known or Known(recipes={FOLDER})).kind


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

    def test_what_keeps_what_it_names(self) -> None:
        for path in ("docs/TODO.md", "docs/review/a.md", "docs/playtests/PLAYTEST-1.md", PREFIX + "README.md"):
            self.assertTrue(is_keeper(path), path)
        for path in ("docs/decisions/a.md", f"{PREFIX}{FOLDER}/README.md", "tools/evidence-deletion-read.tsv"):
            self.assertFalse(is_keeper(path), path)

    def test_a_link_is_read_from_where_its_paper_lies(self) -> None:
        text = "![a](shots/a.png) [b](../other-2026-01-01/b.png) [c](https://example.org/c.png)"
        found = {f"{FOLDER}/shots/a.png", "other-2026-01-01/b.png"}
        self.assertEqual(linked_files(f"{FOLDER}/README.md", text), found)


class JudgeTest(unittest.TestCase):
    def test_what_came_from_the_player_stays_even_where_it_could_go(self) -> None:
        log = f"{FOLDER}/run-170256-seed4216201080-v0.28.0/run.log"
        self.assertEqual(kind(log), "player")
        self.assertEqual(kind(f"{FOLDER}/nappy-frames-seed67-2026-10-11.json"), "player")
        self.assertEqual(player_root(log), f"{FOLDER}/run-170256-seed4216201080-v0.28.0/", "the whole run")

    def test_every_pattern_of_the_players_keeps_its_files(self) -> None:
        for path in (
            "playtest-144-phone-2026-09-26/one.png",
            "freckled-goose-zzz-south-2026-10-04/one.png",
            "gentle-sparrow-four-screenshots-2026-12-25/one.png",
            "reference-street.jpeg",
            "comic-props-2026-09-12/source-references/graphics-reference-cardinal.jpeg",
            "stair-layout-reference-2026-09-10/one.png",
            "m158-stair-tile-prototype-2026-09-19/reference-sideview.png",
            "m158-stair-tile-prototype-2026-09-19/stair-annotation.jpeg",
            f"{FOLDER}/carrying-corrections-annotated.jpg",
            "male-player-2026-09-19/reference-male-scene.jpeg",
            f"{FOLDER}/IMG_2041.jpg",
            f"{FOLDER}/Screenshot 2026-12-01 at 10.00.png",
        ):
            self.assertEqual(kind(path, known=Known(recipes={name_unit(path)})), "player", path)

    def test_a_file_a_paper_calls_the_players_is_kept_as_theirs(self) -> None:
        path = f"{FOLDER}/way.json"
        self.assertEqual(kind(path, known=Known(recipes={FOLDER}, theirs={path: "theirs"})), "player")

    def test_a_numbered_run_of_a_measurement_is_no_play(self) -> None:
        self.assertEqual(kind(f"{FOLDER}/run-2.txt"), "goes")

    def test_the_archive_of_rejected_artwork_stays(self) -> None:
        unit = "archive/rejected-graphics"
        self.assertEqual(kind(f"{unit}/a-2026-09-12/a.png", known=Known(recipes={unit})), "rejected")

    def test_a_named_folder_stays_whole(self) -> None:
        known = Known(recipes={FOLDER}, named={FOLDER: ["docs/TODO.md"]})
        self.assertEqual(kind(f"{FOLDER}/a.png", known=known), "named")

    def test_a_young_folder_stays(self) -> None:
        known = Known(recipes={FOLDER}, young={FOLDER: "2026-12-20"})
        self.assertEqual(kind(f"{FOLDER}/a.png", known=known), "young")

    def test_what_a_kept_paper_needs_to_be_followed_stays(self) -> None:
        for name in ("sheet.py", "walk.gd.txt"):
            self.assertEqual(kind(f"{FOLDER}/{name}"), "source", name)
        for name in ("day7-route-van.json", "RERUN.txt", "mutations.json", "results.csv", "run.log"):
            self.assertEqual(kind(f"{FOLDER}/{name}", size=LARGE - 1), "small", name)
            self.assertEqual(kind(f"{FOLDER}/{name}", size=LARGE), "goes", name)
        scene = f"{FOLDER}/scene.json"
        self.assertEqual(kind(scene, known=Known(recipes={FOLDER}, scenes={scene})), "source")
        self.assertEqual(kind(f"{FOLDER}/frozen-inputs/a.png"), "input")
        known = Known(recipes={FOLDER}, script_names={FOLDER: {"parts.json"}})
        self.assertEqual(kind(f"{FOLDER}/parts.json", known=known), "input")

    def test_a_small_picture_is_no_small_file(self) -> None:
        self.assertEqual(kind(f"{FOLDER}/a.png", size=10), "goes")

    def test_a_folder_that_says_how_it_was_made_gives_up_its_pictures(self) -> None:
        self.assertEqual(kind(f"{FOLDER}/a.png"), "goes")
        self.assertEqual(kind(f"{FOLDER}/a.png", known=Known(recipes={"another"})), "doubt")

    def test_a_capture_of_a_changed_checkout_is_a_doubt(self) -> None:
        self.assertEqual(kind(f"{FOLDER}/rig-1-seed2-v0.8.2-3-gabc-dirty/a.png"), "doubt")

    def test_a_log_that_names_a_changed_checkout_puts_what_lies_beside_it_in_doubt(self) -> None:
        paths = [f"{FOLDER}/after/a.png", f"{FOLDER}/after/asked/b.png", f"{FOLDER}/before/a.png"]
        dirty = {f"{FOLDER}/after/run.log": "nappy rig log\nversion v0.16.0-1-g867d2c4a-dirty\n"}
        clean = {f"{FOLDER}/after/run.log": "version v0.16.0-1-g867d2c4a\nnothing here is -dirty\n"}
        changed = beside_changed(dirty, paths)
        self.assertEqual(set(changed), set(paths[:2]))
        self.assertEqual(beside_changed(clean, paths), {})
        known = Known(recipes={FOLDER}, changed=changed)
        self.assertEqual([kind(path, known=known) for path in paths], ["doubt", "doubt", "goes"])
        at_the_top = {f"{FOLDER}/run-log-excerpt.txt": "version a9b5a1e9e-dirty"}
        self.assertEqual(set(beside_changed(at_the_top, paths)), set(paths))
        loose = "archive/session-captures/2026-09-08"
        self.assertEqual(beside_changed({f"{loose}/a.log": "v0.7.0-5-gabcdef1-dirty"}, [f"{loose}/b.png"]), {})

    def test_an_image_models_folder_and_a_frame_record_are_doubts(self) -> None:
        folder = "comic-dogs-2026-09-27"
        self.assertEqual(kind(f"{folder}/a.png", known=Known(recipes={folder})), "doubt")
        self.assertEqual(kind(f"{FOLDER}/1.record.json.gz"), "doubt")

    def test_a_folder_whose_words_are_not_read_stays_until_they_are(self) -> None:
        held = passages("README.md", "The script that drove it is not committed.")

        def read(settled: Mapping[str, Settled]) -> str:
            known = Known(recipes={FOLDER}, passages={FOLDER: held}, settled=settled)
            return kind(f"{FOLDER}/a.png", known=known)

        self.assertEqual(read({}), "doubt")
        self.assertEqual(read({FOLDER: Settled(digest(held), True, (), "fine")}), "goes")
        self.assertEqual(read({FOLDER: Settled(digest(held), False, (), "not made again")}), "doubt")
        self.assertEqual(read({FOLDER: Settled("000000000000", True, (), "read before it changed")}), "doubt")
        self.assertEqual(read({FOLDER: Settled(digest(held), True, ("a.*",), "a is theirs")}), "doubt")


class WordsTest(unittest.TestCase):
    def test_the_words_that_put_a_folder_in_doubt(self) -> None:
        for text, about in (
            ("It was saved by a capture-only patch, not committed.", "made again"),
            ("The stills were rendered from a throwaway scene.", "made again"),
            ("The folder records no claim, limits, source revision, command or settings.", "made again"),
            ("The command alone cannot reproduce the printout.", "made again"),
            ("Taken on the player's phone.", "the player's"),
            ("Two photos sent by the player.", "the player's"),
            ("The candidates, the ones turned down among them.", "a candidate"),
            ("The four stills are for the player.", "a candidate"),
            ("Review stills, made before any code.", "a candidate"),
            ("These bursts are what she judges it by.", "a candidate"),
            ("That is what he judges the board's fork on.", "a candidate"),
            ("Every GIF here is a delivered file.", "a candidate"),
            ("These are drafts, not assets.", "a candidate"),
            ("The first review sheet.", "a candidate"),
            ("Made with an image model.", "an image model's"),
        ):
            self.assertEqual([p.about for p in passages("README.md", text)], [about], text)
        self.assertEqual(passages("README.md", "`tools/shot.sh a.png 4 --seed 4242` at that commit."), [])

    def test_a_file_named_beside_something_of_the_players_is_theirs(self) -> None:
        text = (
            "- `way.json`: where she is at each\n  tick. Made from the player's phone frame\n  record.\n"
            "- `compare.py`: reads it."
        )
        self.assertEqual(called_theirs(text, ["way.json", "compare.py"]), {"way.json"})

    def test_a_log_of_a_play_makes_what_lies_beside_it_the_players(self) -> None:
        folders, loose = played({f"{FOLDER}/a/run.log": "nappy run log\n", f"{FOLDER}/b/run.log": "nappy rig log\n"})
        self.assertEqual((list(folders), loose), ([f"{FOLDER}/a/"], {}))
        self.assertEqual(played({f"{FOLDER}/x.log": "nappy run log"}), ({}, {f"{FOLDER}/x.log": FOLDER}))

    def test_the_file_of_what_was_read_is_whole(self) -> None:
        self.assertTrue(read_settled())
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "read.tsv"
            path.write_text("a-folder\t0123\tperhaps\t-\twords\n")
            with self.assertRaises(ValueError):
                read_settled(path)


class RecipeTest(unittest.TestCase):
    def test_what_counts_as_a_command_that_draws(self) -> None:
        for text in ("`tools/shot.sh a.png 4`", "tests/probes/a_map.gd", "`tools/test.sh probes/a_map.gd`", "--seed 4"):
            self.assertTrue(RECIPE.search(text), text)
        for text in ("`tools/test.sh events` passed", "Four stills of the street at noon.", "tools/check.sh"):
            self.assertFalse(RECIPE.search(text), text)

    def test_a_record_tells_how_only_in_the_paragraph_that_names_the_folder(self) -> None:
        stills = f"The stills are in `docs/evidence/{FOLDER}/`"
        self.assertEqual(tells_how(f"{stills}.\n\nRun `tools/shot.sh a.png 4`.", [FOLDER]), {})
        self.assertEqual(list(tells_how(f"{stills}, from `tools/shot.sh a.png 4`.", [FOLDER])), [FOLDER])

    def test_a_paper_that_runs_a_script_of_the_folder(self) -> None:
        self.assertTrue(runs_one("blender --background \\\n  --python $HERE/father.py -- --out x", ["father.py"]))
        self.assertFalse(runs_one("`father.py` draws him.", ["father.py"]))

    def test_a_scene_is_told_by_what_it_holds(self) -> None:
        self.assertTrue(is_scene('{"playback": {}}') and is_scene('{"setup": {}}'))
        self.assertFalse(is_scene('{"results": []}') or is_scene("[1]") or is_scene("not json"))


class AgeTest(unittest.TestCase):
    def test_a_folder_goes_only_once_its_newest_file_is_older_than_the_bound(self) -> None:
        newest = {f"{FOLDER}/a.png": Change("a", "2026-12-01", 2), f"{FOLDER}/b.png": Change("b", "2026-12-10", 1)}
        self.assertEqual(young_units(newest, [FOLDER], datetime.date(2026, 12, 17), 7), {FOLDER: "2026-12-10"})
        self.assertEqual(young_units(newest, [FOLDER], datetime.date(2026, 12, 18), 7), {})

    def test_the_day_in_the_name_counts_and_a_folder_with_no_day_is_young(self) -> None:
        newest = {f"{FOLDER}/a.png": Change("a", "2026-11-01", 1)}
        young = young_units(newest, [FOLDER, "merry-elk"], datetime.date(2026, 12, 5), 7)
        self.assertEqual(young, {FOLDER: "2026-12-01", "merry-elk": "no known day"})


class CommitTest(unittest.TestCase):
    def setUp(self) -> None:
        self.held: dict[str, set[str]] = {"last": {"a", "b"}, "ref": {"a", "b"}}
        self.real = evidence_deletion.missing_at
        evidence_deletion.missing_at = lambda commit, files: [f.path for f in files if f.path not in self.held[commit]]
        self.files = [File("a", 1, "x"), File("b", 1, "y")]
        self.newest = {"a": Change("older", "2026-12-01", 5), "b": Change("last", "2026-12-01", 4)}

    def tearDown(self) -> None:
        evidence_deletion.missing_at = self.real

    def test_the_commit_written_holds_every_file(self) -> None:
        self.assertEqual(holding_commit("ref", self.files, self.newest), "last")
        self.held["last"] = {"b"}
        self.assertEqual(holding_commit("ref", self.files, self.newest), "ref")
        self.held["ref"] = {"b"}
        with self.assertRaises(SystemExit):
            holding_commit("ref", self.files, self.newest)

    def test_a_file_is_missing_where_it_is_not_there_or_is_another(self) -> None:
        blob = evidence_deletion.git("rev-parse", f"HEAD:{PREFIX}README.md").decode().strip()
        asked = [File("README.md", 1, blob), File("README.md", 1, "0" * 40), File("no such file.png", 1, blob)]
        self.assertEqual(self.real("HEAD", asked), ["README.md", "no such file.png"])


if __name__ == "__main__":
    unittest.main()
