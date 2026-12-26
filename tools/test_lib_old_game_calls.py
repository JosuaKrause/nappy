#!/usr/bin/env python3
"""Tests for tools/lib_old_game_calls.py and the reader under it, tools/lib_gdscript.py: a few scripts at a time.

Run directly, or through `tools/pycheck.sh`:

    uv run python tools/test_lib_old_game_calls.py
"""

from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import lib_gdscript as gd
import lib_old_game_calls as tool

CAR = """\
class_name Car
extends Body
signal stopped(where: Vector2)
enum Kind {VAN, BUS = 4}
const LONG := 3.0
var pace := 1.0
var driver: Driver
var _rows: Array[Driver] = []
class Wheel extends RefCounted:
\tvar turns := 0
static func made() -> Car:
\treturn Car.new()
func driver_of(_seat: int) -> Driver:
\treturn driver
func riders() -> Array[Driver]:
\treturn _rows
func wheel() -> Wheel:
\treturn Wheel.new()
func by_name() -> Dictionary[String, Driver]:
\treturn {}
func loose() -> Dictionary:
\treturn {}
"""
OTHERS = {
    "body.gd": "class_name Body\nextends Node2D\nfunc mass() -> float:\n\treturn _own_mass()\n"
    "func _own_mass() -> float:\n\treturn 1.0\n",
    "driver.gd": 'class_name Driver\nvar name_of := ""\nfunc wave() -> void:\n\tpass\n',
    "car.gd": CAR,
}


class AskedTest(unittest.TestCase):
    def asked(self, body: str, head: str = "", **others: str) -> tuple[list[tuple[str, str, str]], list[str]]:
        """What a function `step(car: Car)` with this body asks, and what of it cannot be told."""
        lines = "\n".join(f"\t{line}" for line in body.splitlines())
        text = f"class_name Walker\n{head}\nfunc step(car: Car) -> void:\n{lines}\n"
        with tempfile.TemporaryDirectory() as folder:
            named = {f"{name}.gd": other for name, other in others.items()}
            for name, script in {**OTHERS, "walker.gd": text, **named}.items():
                (Path(folder) / name).write_text(script, encoding="utf-8")
            uses, doubts = tool.OldGame(Path(folder)).asked()
        found = [(use.owner, use.member, use.how) for use in uses if use.script == "Walker"]
        return found, [doubt.member for doubt in doubts if doubt.script == "Walker"]

    def assert_asks(self, body: str, *expected: tuple[str, str, str], head: str = "", **others: str) -> None:
        self.assertEqual(self.asked(body, head, **others), (list(expected), []), body)

    def test_what_is_asked_of_a_parameter(self) -> None:
        self.assert_asks("car.driver_of(1)", ("Car", "driver_of", "calls"))
        self.assert_asks("print(car.pace)", ("Car", "pace", "reads"))
        self.assert_asks("car.pace = 2.0", ("Car", "pace", "writes"))
        self.assert_asks("car.pace += 2.0", ("Car", "pace", "writes"), ("Car", "pace", "reads"))
        self.assert_asks("print(Car.LONG)", ("Car", "LONG", "reads"))

    def test_a_signal_is_listened_to_and_told(self) -> None:
        self.assert_asks("car.stopped.connect(step)", ("Car", "stopped", "listens"))
        self.assert_asks("await car.stopped", ("Car", "stopped", "listens"))
        self.assert_asks("car.stopped.emit(Vector2.ZERO)", ("Car", "stopped", "tells"))

    def test_what_is_made_and_what_is_asked_whether_it_is_one(self) -> None:
        self.assert_asks(
            "var made := Driver.new()\nmade.wave()", ("Driver", "new", "makes"), ("Driver", "wave", "calls")
        )
        self.assert_asks("if car is Car:\n\tpass", ("Car", "is", "asks"))
        self.assert_asks('(get_node("x") as Driver).wave()', ("Driver", "is", "asks"), ("Driver", "wave", "calls"))

    def test_an_enum_is_asked_for_its_value(self) -> None:
        self.assert_asks("print(Car.Kind.VAN)", ("Car", "Kind.VAN", "reads"))
        self.assert_asks("print(Car.Kind.keys())", ("Car", "Kind", "reads"))

    def test_a_chain_is_followed(self) -> None:
        for chain, first in (
            ("car.driver_of(1).wave()", ("Car", "driver_of", "calls")),
            ("car.driver.wave()", ("Car", "driver", "reads")),
            ("car.riders()[0].wave()", ("Car", "riders", "calls")),
            ("car.riders().back().wave()", ("Car", "riders", "calls")),
            ("for one in car.riders():\n\tone.wave()", ("Car", "riders", "calls")),
            ("var one := car.driver if car else null\none.wave()", ("Car", "driver", "reads")),
            ('car.by_name()["a"].wave()', ("Car", "by_name", "calls")),
            ("var told := func(one: Driver) -> void:\n\tone.wave()\nprint(car.driver)", ("Driver", "wave", "calls")),
        ):
            uses, doubts = self.asked(chain)
            self.assertIn(first, uses, chain)
            self.assertIn(("Driver", "wave", "calls"), uses, chain)
            self.assertEqual((len(uses), doubts), (2, []), chain)
        self.assert_asks("car.wheel().turns = 1", ("Car", "wheel", "calls"), ("Car.Wheel", "turns", "writes"))

    def test_a_field_with_no_written_type_has_that_of_its_value(self) -> None:
        self.assert_asks(
            "_made.wave()",
            ("Car", "made", "calls"),
            ("Car", "driver", "reads"),
            ("Driver", "wave", "calls"),
            head="var _made := Car.made().driver",
        )

    def test_a_member_stands_under_the_class_that_declares_it(self) -> None:
        """What only the engine declares stands under the class it was asked of."""
        self.assert_asks("car.mass()", ("Body", "mass", "calls"))
        self.assert_asks("car.global_position.x = 1.0", ("Car", "global_position", "writes"))

    def test_a_script_asks_what_it_extends(self) -> None:
        self.assert_asks("mass()\nsuper.mass()\nself.mass()", *[("Body", "mass", "calls")] * 3, head="extends Body")

    def test_a_function_another_class_overrides_is_answered_there(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            cart = "class_name Cart\nextends Body\nfunc _own_mass() -> float:\n\treturn super._own_mass()\n"
            for name, script in {**OTHERS, "cart.gd": cart}.items():
                (Path(folder) / name).write_text(script, encoding="utf-8")
            uses, _ = tool.OldGame(Path(folder)).asked()
        answered = [(use.script, use.owner, use.member, use.answered_by) for use in uses if use.answered_by]
        self.assertEqual(answered, [("Body", "Body", "_own_mass", "Cart")])

    def test_what_cannot_be_told_is_a_doubt(self) -> None:
        self.assertEqual(self.asked("car.loose()[1].wave()"), ([("Car", "loose", "calls")], ["wave"]))
        self.assertEqual(self.asked("car.no_such_thing()"), ([("Car", "no_such_thing", "calls")], ["no_such_thing"]))

    def test_a_name_of_its_own_hides_a_class_and_a_comment_or_a_text_asks_nothing(self) -> None:
        self.assert_asks('var Driver := 1\nprint(Driver)\n# car.pace\nprint("car.pace")')

    def test_a_script_is_reached_by_its_path(self) -> None:
        found, doubts = self.asked("BY_PATH.made()", 'const BY_PATH := preload("res://src/car.gd")')
        self.assertEqual((found, doubts), ([("Car", "made", "calls")], []))


class ReaderTest(unittest.TestCase):
    def test_a_line_it_does_not_know_stops_it_with_its_number(self) -> None:
        for text, line in (
            ("var a = 1\nwhat is this\n", 2),
            ("func f() -> void:\n\tvar a = )\n", 2),
            ("var a = `\n", 1),
        ):
            with self.assertRaisesRegex(gd.Fault, f"line {line}:"):
                gd.read(text)

    def test_what_stands_after_a_block_is_read_too(self) -> None:
        tree = gd.read(
            "var a := 1:\n\tset(value):\n\t\ta = value\nfunc f() -> int:\n\tmatch a:\n\t\t1, 2:\n\t\t\tpass\n"
            "\t\tvar other when other > 2: pass\n\tg(func() -> void:\n\t\tpass\n\t\tpass, 2)\n"
            "\treturn 1 if a else \\\n\t\t2\nfunc g(_a: Callable, _b: int) -> void: pass\n"
        )
        self.assertEqual(list(tree.functions), ["f", "g"])
        self.assertEqual([statement.kind for statement in tree.functions["f"].body], ["match", "does", "return"])
        self.assertEqual(len(tree.functions["f"].body[0].body), 2)


if __name__ == "__main__":
    unittest.main()
