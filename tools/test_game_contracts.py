#!/usr/bin/env python3
"""Tests for tools/game_contracts.py: an old game of four scripts and its contracts, and one break at a time.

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


if __name__ == "__main__":
    unittest.main()
