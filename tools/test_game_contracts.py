#!/usr/bin/env python3
"""Tests for tools/game_contracts.py: an old game of a few scripts and its contracts, and one break at a time.

Run directly, or through `tools/pycheck.sh`:

    uv run python tools/test_game_contracts.py
"""

from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import game_contracts as tool
import lib_old_game_calls as old_game

FILES = {
    "src/walker.gd": 'class_name Walker\n# Lamp is only talked of here\nvar _car: Car\nvar _text := "Lamp"\n',
    "src/car.gd": "class_name Car\nfunc _init(at: Place) -> void:\n\tpass\n",
    "src/place.gd": "class_name Place\n",
    "src/lamp.gd": 'extends Node\nconst CAR := preload("res://src/car.gd")\n',
    "game/parts-of-the-old-game.tsv": "# script, part\nWalker\twalkers\nCar\tcars\nPlace\tbase\nlamp\tthe-game\n",
    "game/contracts.tsv": "## ports\nwalkers\tWalker\tCar\ttrait\tports::Traffic::room_ahead\t\n",
    "game/crates/ports/src/lib.rs": "mod road;\npub use road::*;\n",
    "game/crates/ports/src/road.rs": "pub trait Traffic {\n    fn room_ahead(&self) -> f64;\n}\n// fn has_a_gap()\n",
    "game/crates/walkers/src/lib.rs": "",
    "game/crates/cars/src/lib.rs": "",
    "game/crates/base/src/lib.rs": "",
    "game/crates/the-game/src/lib.rs": "",
}


class ContractsTest(unittest.TestCase):
    def failures(self, **changed: str) -> list[str]:
        """What is said of the small game with these files' texts replaced, each by the name of its file."""
        with tempfile.TemporaryDirectory() as folder:
            for path, text in FILES.items():
                file = Path(folder) / path
                file.parent.mkdir(parents=True, exist_ok=True)
                name = file.name if file.name != "lib.rs" else path
                file.write_text(changed.get(name.split(".")[0].replace("-", "_"), text), encoding="utf-8")
            return tool.check(Path(folder))

    def test_a_game_whose_one_name_is_met_passes(self) -> None:
        """The comment, the text, the contract's name and the root's are none a part waits for."""
        self.assertEqual(self.failures(), [])

    def test_a_name_with_no_line_is_said(self) -> None:
        self.assertEqual(self.failures(contracts=""), ["contracts.tsv: no line for walkers's Walker, which takes Car"])

    def test_a_name_no_crate_has_is_said_and_a_comment_does_not_give_it(self) -> None:
        said = self.failures(contracts=FILES["game/contracts.tsv"].replace("room_ahead", "has_a_gap"))
        self.assertEqual(len(said), 1)
        self.assertIn("Traffic has no has_a_gap", said[0])

    def test_a_member_is_looked_up_in_its_own_type(self) -> None:
        """Another type's member, an argument and a method taken for a module's own function do not meet a name."""
        road = (
            "pub trait Traffic {\n    fn room_ahead(\n        &self,\n        lane: u32,\n    ) -> f64;\n}\n"
            "pub struct Lane {\n    pub width: f64,\n    pub ends: Vec<(u32, u32)>,\n}\n"
            "pub enum Side {\n    Left,\n    Right { by: f64 },\n}\n"
            "pub struct Holder<T>(T);\n"
            "impl<T: Fn() -> u32> Traffic for Holder<T> {\n    fn length(&self) -> f64 { 0.0 }\n}\n"
        )
        line = "walkers\tWalker\tCar\ttrait\tports::{}\t\n"
        for meets in ("Traffic::room_ahead", "Lane::ends", "Side::Right", "Holder::length", "road::Lane"):
            self.assertEqual(self.failures(road=road, contracts=line.format(meets)), [], meets)
        for fails in ("Traffic::lane", "Traffic::width", "Lane::length", "Side::by", "road::room_ahead"):
            self.assertEqual(len(self.failures(road=road, contracts=line.format(fails))), 1, fails)

    def test_what_is_still_to_be_met_fails(self) -> None:
        said = self.failures(contracts=FILES["game/contracts.tsv"].rstrip("\n") + "stand_in_line\n")
        self.assertEqual(len(said), 1)
        self.assertIn("still to be met: stand_in_line", said[0])

    def test_a_line_for_a_name_nobody_takes_fails(self) -> None:
        extra = "cars\tCar\tWalker\ttrait\tports::Traffic\t\n"
        said = self.failures(contracts=FILES["game/contracts.tsv"] + extra)
        self.assertEqual(len(said), 1)
        self.assertIn("Car takes Walker: the old game does not", said[0])

    def test_what_the_root_makes_has_to_be_a_class_of_the_old_game(self) -> None:
        made = "walkers\tWalker\tCar\tmade\tthe-game::{}\t\n"
        self.assertEqual(self.failures(contracts=made.format("Car")), [])
        self.assertEqual(len(self.failures(contracts=made.format("Boat"))), 1)

    def test_a_script_in_no_part_fails(self) -> None:
        table = FILES["game/parts-of-the-old-game.tsv"].replace("Place\tbase\n", "")
        self.assertIn("parts-of-the-old-game.tsv: Place is in no part", self.failures(parts_of_the_old_game=table))


CALLS = {
    **FILES,
    "src/walker.gd": (
        "class_name Walker\nvar _car: Car\n\nfunc step() -> void:\n\tif _car.room_ahead(1) > Place.WIDE:\n"
        "\t\t_car.room_ahead(2)\n\t_car.slow_down()\n"
    ),
    "src/car.gd": (
        "class_name Car\nfunc room_ahead(_lane: int) -> float:\n\treturn 0.0\nfunc slow_down() -> void:\n\tpass\n"
    ),
    "src/place.gd": "class_name Place\nconst WIDE := 3.0\n",
    "game/crates/base/src/lib.rs": "pub mod place;\n",
    "game/crates/base/src/place.rs": "pub const WIDE: f64 = 3.0;\n",
}
ROOM = "walkers\tCar\troom_ahead\tcalls\t2\tsrc/walker.gd:5\tports::Traffic::room_ahead\n"
SLOW = "walkers\tCar\tslow_down\tcalls\t1\tsrc/walker.gd:7\taway: a car slows down by itself\n"
WIDE = "walkers\tPlace\tWIDE\treads\t1\tsrc/walker.gd:5\tbase::place::WIDE\n"


class CallsTest(unittest.TestCase):
    """What one part asks of another by call, and each way its list can be wrong."""

    def setUp(self) -> None:
        self.root = Path(self.enterContext(tempfile.TemporaryDirectory()))
        for path, text in CALLS.items():
            self.put(path, text)

    def put(self, path: str, text: str) -> None:
        file = self.root / path
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(text, encoding="utf-8")

    def failures(self, seen: str, tables: str = WIDE) -> list[str]:
        self.put("game/calls/her-crowd-and-seen.tsv", seen)
        self.put("game/calls/tables.tsv", tables)
        return tool.check_calls(self.root)

    def test_a_list_with_an_answer_for_every_call_passes(self) -> None:
        self.assertEqual(self.failures(ROOM + SLOW), [])

    def test_a_call_with_no_line_fails(self) -> None:
        said = self.failures(ROOM)
        self.assertEqual(said, ["calls: no line for walkers, which asks Car for slow_down at src/walker.gd:7"])

    def test_an_open_line_names_its_part_and_fails_once_the_part_has_a_body(self) -> None:
        head = "pub fn stride(at: f64) -> f64 {\n    let _ = at;\n    todo!()\n}\n"
        for answer in ("", "maybe: ports::Traffic::room_ahead"):
            line = SLOW.replace("away: a car slows down by itself", answer)
            self.put("game/crates/walkers/src/lib.rs", head)
            self.put("game/crates/walkers/src/stride/tests.rs", "fn holds() {\n    assert!(true);\n}\n")
            self.assertEqual(self.failures(ROOM + line), [], answer)
            self.assertEqual(tool.waiting(self.root), [("walkers", 1)], answer)
            # Another part's body is no matter of this one's lines.
            self.put("game/crates/cars/src/lib.rs", "pub fn nose() -> f64 {\n    2.0\n}\n")
            self.assertEqual(self.failures(ROOM + line), [], answer)
            self.put("game/crates/walkers/src/lib.rs", head + "fn legs() -> u32 {\n    2\n}\n")
            self.assertEqual(len(self.failures(ROOM + line)), 1, answer)

    def test_a_head_no_other_crate_can_name_fails(self) -> None:
        self.put(
            "game/crates/ports/src/road.rs",
            "pub struct Traffic {\n    room: f64,\n    pub lanes: u32,\n}\n"
            "impl Traffic {\n    fn closed(&self) {}\n    pub(crate) fn within(&self) {}\n"
            "    pub fn open(&self) {}\n}\n",
        )
        for name, fails in (("room", 1), ("closed", 1), ("within", 1), ("gone", 1), ("lanes", 0), ("open", 0)):
            line = ROOM.replace("::room_ahead", f"::{name}")
            self.assertEqual(len(self.failures(line + SLOW)), fails, name)

    def test_a_head_that_one_part_alone_is_lent_answers_no_other_and_is_filled_in_for_none(self) -> None:
        self.put(
            "game/crates/ports/src/road.rs",
            "pub trait EventState {\n    fn room_ahead(&self);\n}\npub trait EventIs {\n    fn room_ahead(&self);\n}\n",
        )
        inner = ROOM.replace("ports::Traffic", "ports::EventState")
        said = self.failures(inner + SLOW)
        self.assertEqual(len(said), 1)
        self.assertIn("ports::EventState::room_ahead is lent to an-event alone", said[0])
        self.assertEqual(self.failures(ROOM.replace("ports::Traffic", "ports::EventIs") + SLOW), [])
        self.put("game/contracts.tsv", "walkers\tWalker\tCar\ttrait\tports::EventState::room_ahead\t\n")
        self.failures(SLOW)
        tool.write_calls(self.root)
        self.assertNotIn("EventState", self.read("her-crowd-and-seen"))
        self.put("game/parts-of-the-old-game.tsv", "Walker\tan-event\nCar\tcars\nlamp\tthe-game\nPlace\tbase\n")
        its_own = [line.replace("walkers", "an-event") for line in (inner, SLOW, WIDE)]
        self.assertEqual(self.failures(its_own[0] + its_own[1], its_own[2]), [])

    def test_a_line_for_no_call_a_second_line_and_a_bare_away_fail(self) -> None:
        extra = ROOM.replace("room_ahead", "length", 1)
        for lines, says in (
            (ROOM + SLOW + extra, "the old game does not"),
            (ROOM + SLOW + SLOW, "a second line"),
            (ROOM + SLOW.replace(" a car slows down by itself", ""), "no reason"),
        ):
            said = self.failures(lines)
            self.assertEqual(len(said), 1, says)
            self.assertIn(says, said[0])

    def test_the_lists_are_written_with_what_has_the_same_name_and_keep_an_answer(self) -> None:
        """`slow_down` has no head of its name, so it is open until somebody answers it."""
        tool.write_calls(self.root)
        self.assertIn(ROOM, self.read("her-crowd-and-seen"))
        self.assertIn("slow_down\tcalls\t1\tsrc/walker.gd:7\n", self.read("her-crowd-and-seen"))
        self.assertIn(WIDE, self.read("tables"))
        self.failures(ROOM.replace("ports::Traffic::room_ahead", "ports::Traffic") + SLOW)
        tool.write_calls(self.root)
        self.assertIn(ROOM.replace("ports::Traffic::room_ahead", "ports::Traffic"), self.read("her-crowd-and-seen"))
        self.assertIn(SLOW, self.read("her-crowd-and-seen"))

    def test_what_a_class_of_a_rig_overrides_is_no_call(self) -> None:
        """A walker asks itself for its pace: a part's class with its own is asked across a border, a rig's is not."""
        self.put("src/walker.gd", "class_name Walker\nfunc pace() -> void:\n\tpass\nfunc step() -> void:\n\tpace()\n")
        self.put("src/slow.gd", "class_name Slow\nextends Walker\nfunc pace() -> void:\n\tpass\n")
        for part, asked in (("cars", ["pace"]), ("rigs", [])):
            self.put("game/parts-of-the-old-game.tsv", f"Walker\twalkers\nSlow\t{part}\nCar\tcars\nPlace\tbase\n")
            found = tool.calls(old_game.OldGame(self.root / "src"), tool.parts(self.root))
            self.assertEqual([call.member for call in found if call.part == "walkers"], asked, part)

    def test_a_class_within_another_and_a_trait_built_on_another_are_answered_for(self) -> None:
        """`Car.Door` has what answers for `Car`, and `Traffic` what `Room` holds."""
        self.put("src/car.gd", "class_name Car\nclass Door:\n\tfunc room_ahead(_lane: int) -> float:\n\t\treturn 0.0\n")
        self.put("src/walker.gd", "class_name Walker\nfunc step(door: Car.Door) -> void:\n\tdoor.room_ahead(1)\n")
        self.put(
            "game/crates/ports/src/road.rs",
            "pub trait Room {\n    fn room_ahead(&self);\n}\npub trait Traffic: Room {\n    fn stops(&self);\n}\n",
        )
        self.put("game/contracts.tsv", "walkers\tWalker\tCar\ttrait\tports::Traffic::stops\t\n")
        tool.write_calls(self.root)
        self.assertIn(
            "Car.Door\troom_ahead\tcalls\t1\tsrc/walker.gd:3\tports::Room::room_ahead\n",
            self.read("her-crowd-and-seen"),
        )

    def test_a_head_that_went_elsewhere_is_found_again_and_a_lost_one_opens_its_line(self) -> None:
        self.failures(ROOM.replace("Traffic::room_ahead", "Lost::room_ahead") + SLOW.replace("away: a", "ports::Lost"))
        tool.write_calls(self.root)
        self.assertIn(ROOM, self.read("her-crowd-and-seen"))
        self.assertNotIn("ports::Lost", self.read("her-crowd-and-seen"))

    def test_a_head_is_a_hint_for_the_other_parts_line_and_a_reason_is_none(self) -> None:
        self.put("src/place.gd", CALLS["src/walker.gd"].replace("Walker", "Bus").replace("Place.WIDE", "1.0"))
        self.put("game/parts-of-the-old-game.tsv", "Walker\twalkers\nCar\tcars\nBus\tbuses\nlamp\tthe-game\n")
        self.failures(ROOM.replace("ports::Traffic::room_ahead", "ports::Traffic") + SLOW, "")
        tool.write_calls(self.root)
        written = self.read("her-crowd-and-seen")
        self.assertIn("buses\tCar\troom_ahead\tcalls\t2\tsrc/place.gd:5\tmaybe: ports::Traffic\n", written)
        self.assertIn("buses\tCar\tslow_down\tcalls\t1\tsrc/place.gd:7\n", written)

    def read(self, name: str) -> str:
        return (self.root / "game" / "calls" / f"{name}.tsv").read_text(encoding="utf-8")


if __name__ == "__main__":
    unittest.main()
