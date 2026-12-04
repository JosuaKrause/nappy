#!/usr/bin/env python3
"""Regression coverage for the frame-profile launcher and its analyzer.

The launcher's day has to last the whole profile on any placement, and a run whose day ends
anyway has to be rejected with the day's result named, not with the four lines a short walk
leaves behind.
"""

from __future__ import annotations

import importlib.util
import json
import re
import tempfile
import unittest
from pathlib import Path
from types import ModuleType
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
PROBES = ROOT / "tests/probes"
LAUNCHER = PROBES / "entity_frame_profile.gd"
ANALYZER = PROBES / "entity_frame_profile_analyze.py"


def load_analyzer() -> ModuleType:
    spec = importlib.util.spec_from_file_location("entity_frame_profile_analyze", ANALYZER)
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def scene_rows(running_until: int | None) -> list[list[Any]]:
    """Thirteen rows 0.5 s apart from 5 s on, the player walking north 60 px a row.

    Row i reads [frame, physics_frame, drawn_frame, stamp_usec, elapsed_usec, running, paused,
    x, y, counts, moved_cars, observer_usec, north_input]; the day stops running at row
    `running_until`, or never when it is None.
    """
    return [
        [
            i + 1,
            i + 1,
            i + 1,
            i * 1000,
            5_000_000 + i * 500_000,
            running_until is None or i < running_until,
            False,
            0.0,
            -60.0 * i,
            [0] * 6,
            1,
            0,
            True,
        ]
        for i in range(13)
    ]


class FrameProfileTests(unittest.TestCase):
    def analyze(self, running_until: int | None, day_end: str | None) -> dict[str, Any]:
        scene: dict[str, Any] = {
            "display": "headless",
            "count_columns": [
                "walkers",
                "cars",
                "visible_walkers",
                "visible_cars",
                "events",
                "visible_events",
            ],
            "rows": scene_rows(running_until),
        }
        if day_end is not None:
            scene["day_end"] = day_end
        raw = {"timed_out": False, "profiler_enabled": False, "messages": []}
        with tempfile.TemporaryDirectory() as directory:
            prefix = Path(directory) / "run"
            Path(str(prefix) + "-scene.json").write_text(json.dumps(scene))
            Path(str(prefix) + "-profiler.json").write_text(json.dumps(raw))
            summary: dict[str, Any] = load_analyzer().analyze(prefix, profiler_disabled=True)
        return summary

    def test_a_day_that_lasts_the_window_is_accepted(self) -> None:
        summary = self.analyze(None, "")
        self.assertTrue(summary["accepted"], summary["rejections"])

    def test_a_crying_day_is_rejected_by_its_cause_alone(self) -> None:
        summary = self.analyze(3, "lost_crying")
        self.assertFalse(summary["accepted"])
        self.assertEqual(len(summary["rejections"]), 1, summary["rejections"])
        self.assertIn("lost_crying", summary["rejections"][0])

    def test_a_day_ended_without_a_named_cause_keeps_the_generic_line(self) -> None:
        summary = self.analyze(3, None)
        self.assertIn("paused or ended day", summary["rejections"])

    def test_the_launcher_runs_the_day_invincible(self) -> None:
        source = LAUNCHER.read_text()
        flags = re.search(r'"--no-title".*?"--after", "20"\]', source, re.S)
        assert flags is not None, "the launcher's game flags were not found"
        self.assertIn('"--invincible"', flags.group(0))


if __name__ == "__main__":
    unittest.main()
