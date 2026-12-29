#!/usr/bin/env python3
"""The two-path test the cli-tools skill asks for, for every tools/*.py entry point.

--help must print usage and exit 0 without doing any work; an unknown flag must be rejected --
usage-shaped output, a non-zero exit -- before any work happens either. Exercised through the
real subprocess, which is the boundary a caller actually sees, and it is also what lets this
cover `reference.py` and `remove-checkerboard.py`, whose real work needs positional arguments
neither of these two invocations ever supplies.

`clip.py` and `codex-hooks.py` are exercised the same way for the same reason, even though they
already have their own focused suites (`test_clip.py`, `test_codex_hooks.py`): this file is the
one place the cli-tools contract itself is checked, so a future entry point is added to
`ENTRY_POINTS` once rather than given a bespoke pair of cases wherever it happens to live.
"""

from __future__ import annotations

import hashlib
import json
import math
import os
import struct
import subprocess
import sys
import tempfile
import unittest
import wave
from pathlib import Path
from typing import Any

import lib_platform

TOOLS = Path(__file__).resolve().parent
PROJECT_ROOT = TOOLS.parent

# Every tools/*.py a person or a script runs directly. Not the test_*.py files themselves --
# unittest.main() already gives every one of them -h and rejects an unknown flag, which is the
# standard library's job rather than this repository's.
ENTRY_POINTS = (
    "agent-identity.py",
    "art-defect-check.py",
    "art-rulers.py",
    "clip.py",
    "evidence_picture.py",
    "glance_sheet.py",
    "page-branch.py",
    "reference.py",
    "remove-checkerboard.py",
    "codex-hooks.py",
    "goatcounter.py",
    "synthesize-sfx.py",
    "guess-the-sound.py",
    "trailer/synthesize_score.py",
    "split-scenes.py",
    "migrate-queue.py",
    "convert-queue-edits.py",
    "release-notes.py",
    "release-tags.py",
    "rollup.py",
    "assemble-site.py",
    "inbox.py",
    "agent-stats.py",
    "usage-report.py",
    "agents-to-reassess.py",
    "test-churn.py",
    "mutation-run.py",
    "swap-street-picks.py",
    "sweep-agent-leftovers.py",
    "game_run.py",
    "reddit.py",
    "check_citations.py",
    "ci_classify.py",
    "ci_telemetry_kinds.py",
    "ci_no_handoff.py",
    "ci_queue_update.py",
    "ci_transcription.py",
    "ci_code_pr_queue.py",
    "ci_model_items.py",
    "ci_pr_questions.py",
    "check_layers.py",
    "check_overrides.py",
    "check_closure_writers.py",
    "check_lattice_readers.py",
    "check_tile_arithmetic.py",
    "check_ground_lengths.py",
    "check_test_paths.py",
    "check_doc_paths.py",
    "check_queue_layout.py",
    "check_evidence_folders.py",
    "check_local_paths.py",
    "check_test_only_members.py",
    "merge-test-only-members.py",
    "check_field_reads.py",
    "field_answers.py",
    "field_to_method.py",
    "game_contracts.py",
    "lib_game_members.py",
    "compare-placement-rows.py",
    "compare-bakes.py",
    "page-files.py",
    "dead_code.py",
    "machine-quiet.py",
    "lib_machine_setup.py",
    "music_theory.py",
    "suites_table.py",
)

SOUND_FILES = (
    "footsteps-pass-3-grounded.wav",
    "footsteps-subtle-grounded.wav",
    "stroller-wheels-pass-3-grounded.wav",
    "stroller-wheels-quieter-grounded.wav",
    "comparison.wav",
)


class CliHelpTests(unittest.TestCase):
    def recipe_trailer_fixture(self, root: Path) -> tuple[Path, dict[str, str]]:
        """A stub engine exercises preflight orchestration without opening a game window."""
        import shutil

        (root / "tools" / "trailer").mkdir(parents=True)
        (root / "src" / "dev").mkdir(parents=True)
        (root / "src" / "autoload").mkdir(parents=True)
        (root / "scene-recipes").mkdir()
        for name in (
            "trailer.sh",
            "record.sh",
            "lib_dev_flags.sh",
            "lib_movie_evidence.sh",
            "lib_disk_headroom.sh",
            "lib_quiet_machine.sh",
            "lib_platform.sh",
        ):
            shutil.copy2(TOOLS / name, root / "tools" / name)
        shutil.copy2(TOOLS / "trailer" / "shots.json", root / "tools" / "trailer" / "shots.json")
        shutil.copy2(TOOLS / "trailer" / "scores.json", root / "tools" / "trailer" / "scores.json")
        shutil.copy2(TOOLS / "trailer" / "final-score.json", root / "tools" / "trailer" / "final-score.json")
        shutil.copy2(PROJECT_ROOT / "project.godot", root / "project.godot")
        shutil.copy2(PROJECT_ROOT / "src" / "autoload" / "tuning.gd", root / "src" / "autoload" / "tuning.gd")
        flag_source = (PROJECT_ROOT / "src" / "dev" / "dev_flags.gd").read_text()
        marker = "## END_DEV_FLAG_TABLE"
        self.assertIn(marker, flag_source)
        # Read existing declarations first so these tests also run after the real flags land.
        additions = "".join(
            f"## {flag} {arity}\n"
            for flag, arity in (
                ("--recipe", 1),
                ("--recipe-mode", 1),
                ("--recipe-manifest", 1),
                ("--recipe-validate", 0),
            )
            if f"## {flag} " not in flag_source
        )
        (root / "src" / "dev" / "dev_flags.gd").write_text(flag_source.replace(marker, additions + marker))
        shots = json.loads((root / "tools" / "trailer" / "shots.json").read_text())
        for shot in shots["shots"]:
            if "recipe" in shot:
                (root / shot["recipe"]).write_text('{"playback":{"duration":10}}\n')
            else:
                assets = [
                    shot["card"].get("asset"),
                    shot["card"].get("illustration"),
                    shot["card"].get("frame"),
                    *shot["card"].get("animation", []),
                ]
                for asset in assets:
                    if not asset:
                        continue
                    destination = root / asset
                    destination.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copy2(PROJECT_ROOT / asset, destination)
        bake = root / "tools" / "bake-atlases.sh"
        bake.write_text("#!/bin/sh\nexit 0\n")
        bake.chmod(0o755)
        stub = root / "godot-stub"
        stub.write_text(
            "#!/bin/bash\n"
            'printf "%s\\n" "$*" >> "$RECIPE_CALLS"\n'
            '[[ " $* " == *" --headless "* ]] || exit 19\n'
            '[[ "${RECIPE_STUB_FAIL:-}" != 1 ]] || exit 7\n'
            "while [[ $# -gt 0 ]]; do\n"
            '  if [[ "$1" == --recipe-manifest ]]; then printf "%s\\n" "$RECIPE_RESULT" > "$2"; break; fi\n'
            "  shift\n"
            "done\n"
        )
        stub.chmod(0o755)
        font_bin = root / "font-bin"
        font_bin.mkdir()
        font = root / "fixture-font.ttf"
        font.write_bytes(b"font placeholder: the engine stub rejects rendering")
        font_match = font_bin / "fc-match"
        font_match.write_text(
            "#!/bin/sh\n"
            'case "$2" in\n'
            '  *family*) printf "%s\\n" "${RECIPE_FONT_FAMILY:-$3}" ;;\n'
            f'  *) printf "%s\\n" "{font}" ;;\n'
            "esac\n"
        )
        font_match.chmod(0o755)
        subprocess.run(["git", "init", "-q", str(root)], check=True, capture_output=True)
        subprocess.run(
            ["git", "-C", str(root), "add", "scene-recipes", "art", "tools/trailer/window"],
            check=True,
            capture_output=True,
        )
        env = dict(os.environ, GODOT=str(stub), RECIPE_CALLS=str(root / "calls"))
        env["PATH"] = str(font_bin) + os.pathsep + env["PATH"]
        env["RECIPE_RESULT"] = json.dumps({"classification": "normal", "scope": "bounded", "bounds": [0, 0, 12, 12]})
        return root / "tools" / "trailer.sh", env

    def test_trailer_validates_normal_bounded_recipes_headlessly(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            script, env = self.recipe_trailer_fixture(root)
            result = subprocess.run([str(script), "--validate"], env=env, text=True, capture_output=True, timeout=20)
            self.assertEqual(result.returncode, 0, result.stderr)
            calls = (root / "calls").read_text().splitlines()
            shots = json.loads((root / "tools" / "trailer" / "shots.json").read_text())["shots"]
            self.assertEqual(len(calls), sum("recipe" in shot for shot in shots))
            self.assertTrue(all("--headless" in call and "--write-movie" not in call for call in calls))
            manifest = json.loads((root / "build" / "trailer" / "validation" / "choice.json").read_text())
            self.assertEqual(manifest["scope"], "bounded")
            self.assertEqual(manifest["bounds"], [0, 0, 12, 12])

    def test_trailer_playback_reaches_recipe_end_before_cutting(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            script, env = self.recipe_trailer_fixture(root)
            # The stub refuses the windowed call; its argv still proves the requested deadline.
            result = subprocess.run([str(script), "--shot", "choice"], env=env, capture_output=True, timeout=20)
            self.assertNotEqual(result.returncode, 0)
            calls = (root / "calls").read_text().splitlines()
            self.assertTrue(any("--write-movie" in call and "--after 10.000" in call for call in calls))

    def test_trailer_reuse_mode_never_records_without_a_compatible_base(self) -> None:
        for mode in ("--auditions-reuse", "--selected-reuse", "--selected-remix"):
            with self.subTest(mode=mode), tempfile.TemporaryDirectory() as temporary:
                root = Path(temporary)
                script, env = self.recipe_trailer_fixture(root)
                result = subprocess.run(
                    [str(script), mode],
                    env=env,
                    text=True,
                    capture_output=True,
                    timeout=20,
                )
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("refusing to recapture", result.stderr)
                calls_path = root / "calls"
                calls = calls_path.read_text().splitlines() if calls_path.exists() else []
                if mode != "--selected-remix":
                    self.assertTrue(calls)
                self.assertTrue(all("--write-movie" not in call for call in calls))

    def test_trailer_zero_fades_keep_title_visible_from_first_to_last_frame(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            script, env = self.recipe_trailer_fixture(root)
            (root / ".gitignore").write_text("build/\n")
            result = subprocess.run([str(script), "--shot", "title"], env=env, capture_output=True, timeout=60)
            self.assertEqual(result.returncode, 0, result.stderr)
            decoded = subprocess.run(
                [
                    "ffmpeg",
                    "-v",
                    "error",
                    "-i",
                    str(root / "build/trailer/shot-title.mp4"),
                    "-vf",
                    "scale=1:1,format=gray",
                    "-f",
                    "rawvideo",
                    "-",
                ],
                check=True,
                capture_output=True,
                timeout=20,
            ).stdout
            shots = json.loads((root / "tools/trailer/shots.json").read_text())
            title = next(shot for shot in shots["shots"] if shot["name"] == "title")
            gap_frames = round(title["gap"] * shots["fps"])
            self.assertLess(max(decoded[:gap_frames]), 2)
            visible = decoded[gap_frames:]
            self.assertGreater(min(visible), 10)
            self.assertLessEqual(max(visible) - min(visible), 2, "title still has a fade")
            self.assertFalse((root / "calls").exists(), "editorial render launched the engine")

    def test_trailer_selected_delivery_is_never_overwritten(self) -> None:
        for mode in ("--selected", "--selected-reuse", "--selected-remix"):
            with self.subTest(mode=mode), tempfile.TemporaryDirectory() as temporary:
                root = Path(temporary)
                script, env = self.recipe_trailer_fixture(root)
                final = json.loads((root / "tools/trailer/final-score.json").read_text())
                delivered = root / "build/trailer" / final["output"]
                delivered.parent.mkdir(parents=True)
                delivered.write_bytes(b"the movie the player is reviewing")
                result = subprocess.run([str(script), mode], env=env, capture_output=True, timeout=20)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(b"selected delivery already exists", result.stderr)
                self.assertEqual(delivered.read_bytes(), b"the movie the player is reviewing")
                self.assertFalse((root / "calls").exists())

    def test_trailer_selected_from_empty_output_builds_actual_selected_mix(self) -> None:
        self.check_trailer_selected_mix(with_ending=False)

    def test_trailer_selected_with_optional_ending_has_consistent_provenance_and_mix(self) -> None:
        self.check_trailer_selected_mix(with_ending=True)

    def check_trailer_selected_mix(self, *, with_ending: bool) -> None:
        """Stub the engine boundary only; run real frames, score synthesis, mixing and AAC."""
        import array
        import re
        import shutil

        def ffmpeg(*args: str) -> bytes:
            return subprocess.run(
                ["ffmpeg", "-nostdin", "-hide_banner", *args],
                check=True,
                capture_output=True,
                timeout=30,
            ).stdout

        def pcm(path: Path) -> array.array[int]:
            samples = array.array("h")
            samples.frombytes(
                ffmpeg("-v", "error", "-i", str(path), "-vn", "-ac", "2", "-ar", "48000", "-f", "s16le", "-")
            )
            return samples

        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            script, env = self.recipe_trailer_fixture(root)
            (root / ".gitignore").write_text("build/\ncalls\n")
            shutil.copy2(TOOLS / "trailer/synthesize_score.py", root / "tools/trailer/synthesize_score.py")
            # Keep every shot name and timing so the real selected music/cues resolve unchanged.
            # One synthetic moving scene proves the capture route; cheap cards stand in for the
            # other pictures, whose composition this routing regression does not judge.
            shots_file = root / "tools/trailer/shots.json"
            shots = json.loads(shots_file.read_text())
            shots["fps"] = 20
            starts: dict[str, float] = {}
            elapsed = 0.0
            for shot in shots["shots"]:
                starts[shot["name"]] = elapsed + shot.get("gap", 0)
                elapsed = starts[shot["name"]] + shot["length"]
                if shot["name"] != "dog":
                    for key in ("recipe", "motion", "captions", "ending", "in"):
                        shot.pop(key, None)
                    shot.update(kind="card", card={"asset": "art/logo.png"})
            shots_file.write_text(json.dumps(shots))
            project = root / "project.godot"
            project.write_text(re.sub(r"(window/size/viewport_(?:width|height)=)\d+", r"\g<1>64", project.read_text()))
            stub = root / "godot-stub"
            stub.write_text(
                f"#!{sys.executable}\n"
                "import json, os, subprocess, sys\nfrom pathlib import Path\n"
                "args=sys.argv[1:]\n"
                "if '--version' in args: print('synthetic movie fixture'); sys.exit(0)\n"
                "with open(os.environ['RECIPE_CALLS'],'a') as f: f.write(' '.join(args)+'\\n')\n"
                "manifest=json.loads(os.environ['RECIPE_RESULT'])\n"
                "manifest.update(playback_complete=True,observations=[{'passed':True}])\n"
                "Path(args[args.index('--recipe-manifest')+1]).write_text(json.dumps(manifest))\n"
                "if '--headless' in args: sys.exit(0)\n"
                "folder=Path(args[args.index('--write-movie')+1]).parent\n"
                "subprocess.run(['ffmpeg','-v','error','-f','lavfi','-i',"
                "'testsrc2=size=64x64:rate=20:duration=10','-start_number','0',str(folder/'frame%08d.png')],check=True)\n"
                "subprocess.run(['ffmpeg','-v','error','-f','lavfi','-i',"
                "'sine=frequency=997:sample_rate=48000:duration=10','-af','volume=0.08',"
                "'-ac','2','-c:a','pcm_s16le',str(folder/'frame.wav')],check=True)\n"
            )
            stub.chmod(0o755)
            subprocess.run(
                [
                    "git",
                    "-C",
                    str(root),
                    "-c",
                    "user.name=Fixture",
                    "-c",
                    "user.email=fixture@example.test",
                    "commit",
                    "-qm",
                    "fixture",
                ],
                check=True,
                capture_output=True,
            )
            # Compute the expected selected score from the actual recipe. WAV container encoder
            # tags vary between host ffmpeg releases, so do not pin this fixture to a host's tag.
            scores = json.loads((root / "tools/trailer/scores.json").read_text())
            option = next(option for option in scores["options"] if option["id"] == "glass-alarm")
            resolved = {
                "total_seconds": elapsed,
                "options": [
                    {
                        "id": "glass-alarm",
                        "events": [
                            event | {"at": starts[event["shot"]] + event["offset"]} for event in option["events"]
                        ],
                    }
                ],
            }
            reference = root / "reference.json"
            reference.write_text(json.dumps(resolved))
            raw, expected_score = root / "raw.wav", root / "expected.wav"
            subprocess.run(
                [
                    sys.executable,
                    str(TOOLS / "trailer/synthesize_score.py"),
                    "--resolved",
                    str(reference),
                    "--option",
                    "glass-alarm",
                    "--output",
                    str(raw),
                ],
                check=True,
                capture_output=True,
            )
            levels = subprocess.run(
                ["ffmpeg", "-hide_banner", "-i", str(raw), "-af", "volumedetect", "-f", "null", "-"],
                check=True,
                capture_output=True,
                text=True,
            ).stderr
            mean = re.search(r"mean_volume: (-?[\d.]+)", levels)
            peak = re.search(r"max_volume: (-?[\d.]+)", levels)
            assert mean and peak
            gain = min(scores["target_mean_db"] - float(mean[1]), scores["peak_ceiling_db"] - float(peak[1]))
            ffmpeg(
                "-v", "error", "-i", str(raw), "-af", f"volume={gain:.4f}dB", "-c:a", "pcm_s16le", str(expected_score)
            )
            final_file = root / "tools/trailer/final-score.json"
            final = json.loads(final_file.read_text())
            final.update(output="selected-fixture.mp4")
            final["ending_events"] = []
            if with_ending:
                final.update(ending_target_mean_db=-35.0, ending_peak_ceiling_db=-15.0)
                final["ending_events"] = [
                    {
                        "label": "fixture closing dyad",
                        "shot": "city",
                        "offset": 6.9,
                        "duration": 1.8,
                        "frequency": frequency,
                        "gain": gain,
                        "texture": "glass-tail",
                    }
                    for frequency, gain in ((493.88, 0.34), (523.25, 0.30))
                ]
            final_file.write_text(json.dumps(final))
            output = root / "build/trailer"
            self.assertFalse(output.exists())
            result = subprocess.run([str(script), "--selected"], env=env, capture_output=True, timeout=120)
            self.assertEqual(result.returncode, 0, result.stderr.decode())
            self.assertNotIn(b"No such file or directory", result.stderr)
            manifest = json.loads((output / "selected-fixture.json").read_text())
            self.assertNotIn("retained_base", manifest)
            self.assertNotIn("remix_source", manifest)
            self.assertEqual([scene["shot"] for scene in manifest["fresh_capture"]["scenes"]], ["dog"])
            self.assertFalse((output / final["source_base"]).exists())
            self.assertFalse((output / final["remix_base"]).exists())
            self.assertEqual((root / "calls").read_text().count("--write-movie"), 1)
            source = output / "experiments/selected-fixture/source"
            if with_ending:
                self.assertIsNone(manifest["natural_ending"])
                ending = manifest["additive_ending"]
                self.assertIsInstance(ending, dict)
                self.assertEqual(len(ending["cues"]), len(final["ending_events"]))
                self.assertEqual(
                    ending["sha256"], hashlib.sha256((source / "score-ending.wav").read_bytes()).hexdigest()
                )
                for cue, event in zip(ending["cues"], final["ending_events"], strict=True):
                    self.assertEqual(cue["at"], starts[event["shot"]] + event["offset"])
            else:
                self.assertIsNone(manifest["additive_ending"])
                self.assertIn("without an additive closing layer", manifest["natural_ending"])
                self.assertFalse((source / "score-ending.wav").exists())
            self.assertEqual((source / "glass-alarm-score.wav").read_bytes(), expected_score.read_bytes())
            stem_names = ["selected-base.mkv", "glass-alarm-score.wav", "event-bass-score.wav"]
            if manifest["additive_ending"] is not None:
                stem_names.append("score-ending.wav")
            game, glass, bass, *optional, mixed = [pcm(source / name) for name in (*stem_names, "selected-mix.wav")]

            # No sample reaches the limiter ceiling, so independently sum every active stem and
            # its automatic output gain. Fit its short look-ahead once, then check every cue.
            game_gain = float(scores["game_gain"])

            def expected(index: int) -> float:
                return (game[index] * game_gain + glass[index] + bass[index] + sum(x[index] for x in optional)) / 0.92

            at = round(38.1 * 48000) * 2
            delay = min(
                range(480), key=lambda lag: sum(abs(mixed[at + i + lag * 2] - expected(at + i)) for i in range(400))
            )
            for at_seconds in (8.4, 15.7, 27.2, 35.7, 37.0, 38.2, 47.5):
                at = round(at_seconds * 48000) * 2
                error = max(abs(mixed[at + i + delay * 2] - expected(at + i)) for i in range(400))
                self.assertLess(error, 3, (at_seconds, error))
            decoded = pcm(output / "selected-fixture.mp4")
            tail_times = (47.5, 47.8) if manifest["additive_ending"] is not None else (46.0, 46.6)
            for at_seconds in (8.4, 15.7, 27.2, 35.7, 37.0, 38.2, *tail_times):
                at, count = round(at_seconds * 48000) * 2, 4800
                pcm_rms = math.sqrt(sum(x * x for x in mixed[at : at + count]) / count)
                aac_rms = math.sqrt(sum(x * x for x in decoded[at : at + count]) / count)
                self.assertGreater(pcm_rms, 10, at_seconds)
                self.assertLess(abs(20 * math.log10(aac_rms / pcm_rms)), 0.5, at_seconds)

    def test_trailer_rejects_font_substitution_before_recording(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            script, env = self.recipe_trailer_fixture(root)
            env["RECIPE_FONT_FAMILY"] = "Wrong Font"
            result = subprocess.run([str(script), "--shot", "choice"], env=env, text=True, capture_output=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("not the family asked for", result.stderr)
            self.assertFalse((root / "calls").exists())

    def test_trailer_rejects_malformed_audition_scores_before_recording(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            script, env = self.recipe_trailer_fixture(root)
            scores = root / "tools" / "trailer" / "scores.json"
            payload = json.loads(scores.read_text())
            payload["options"][0]["events"][0]["texture"] = "sample"
            scores.write_text(json.dumps(payload))
            result = subprocess.run([str(script), "--auditions"], env=env, text=True, capture_output=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("events are malformed", result.stderr)
            self.assertFalse((root / "calls").exists())

    def test_trailer_refuses_fixture_and_preflight_failure_before_recording(self) -> None:
        for failure in ("fixture", "engine", "missing_scope"):
            with self.subTest(failure=failure), tempfile.TemporaryDirectory() as temporary:
                root = Path(temporary)
                script, env = self.recipe_trailer_fixture(root)
                if failure == "engine":
                    env["RECIPE_STUB_FAIL"] = "1"
                elif failure == "fixture":
                    env["RECIPE_RESULT"] = json.dumps(
                        {"classification": "fixture", "scope": "bounded", "bounds": [0, 0, 12, 12]}
                    )
                else:
                    env["RECIPE_RESULT"] = '{"classification":"normal"}'
                result = subprocess.run([str(script), "--shot", "choice"], env=env, capture_output=True, timeout=20)
                self.assertNotEqual(result.returncode, 0)
                self.assertNotIn("--write-movie", (root / "calls").read_text())

    def test_movie_playback_requires_completed_observations(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            manifest = Path(temporary) / "manifest.json"
            for payload, succeeds in (
                ({"playback_complete": True, "observations": [{"passed": True}]}, True),
                ({"playback_complete": False, "observations": [{"passed": True}]}, False),
                ({"playback_complete": True, "observations": [{"passed": False}]}, False),
                ({"playback_complete": True, "observations": []}, False),
            ):
                manifest.write_text(json.dumps(payload))
                result = subprocess.run(
                    [
                        "bash",
                        "-c",
                        'source "$1"; movie_playback_check "$2"',
                        "bash",
                        str(TOOLS / "lib_movie_evidence.sh"),
                        str(manifest),
                    ],
                    capture_output=True,
                )
                self.assertEqual(result.returncode == 0, succeeds)

    def test_record_recipe_preflight_checks_forwarded_flags_before_recording(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            _, env = self.recipe_trailer_fixture(root)
            env["RECIPE_STUB_FAIL"] = "1"
            result = subprocess.run(
                [str(root / "tools" / "record.sh"), "--recipe", "scene-recipes/trailer-choice.json", "--seed", "5"],
                env=env,
                capture_output=True,
                timeout=20,
            )
            self.assertNotEqual(result.returncode, 0)
            calls = (root / "calls").read_text()
            self.assertIn("--recipe-mode scripted", calls)
            self.assertIn("--seed 5", calls)
            self.assertNotIn("--write-movie", calls)

    def run_tool(self, name: str, *args: str, cwd: Path | None = None) -> subprocess.CompletedProcess[str]:
        # codex-hooks.py is the one entry point Codex runs with the bare host python3 rather than
        # through uv (see the python-tooling skill); sys.executable is close enough for this
        # check, which is about argv handling rather than about the interpreter version. stdin is
        # closed rather than left attached to the test runner's own, so a bug that reintroduces a
        # blocking stdin read on the --help/bad-flag path fails fast instead of hanging the suite.
        return subprocess.run(
            [sys.executable, str(TOOLS / name), *args],
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=15,
            cwd=cwd,
        )

    def test_help_exits_zero_and_prints_usage(self) -> None:
        for name in ENTRY_POINTS:
            with self.subTest(tool=name):
                for flag in ("--help", "-h"):
                    result = self.run_tool(name, flag)
                    self.assertEqual(result.returncode, 0, f"{name} {flag}: {result.stderr}")
                    self.assertIn("usage", (result.stdout + result.stderr).lower(), f"{name} {flag}")

    def test_unknown_flag_is_rejected(self) -> None:
        for name in ENTRY_POINTS:
            with self.subTest(tool=name):
                result = self.run_tool(name, "--this-flag-does-not-exist")
                self.assertNotEqual(result.returncode, 0, f"{name} accepted an unknown flag")

    def test_dead_code_rejects_an_abbreviated_flag(self) -> None:
        result = self.run_tool("dead_code.py", "--sec", "enums")
        self.assertNotEqual(result.returncode, 0, "dead_code.py accepted an abbreviated flag")
        self.assertNotIn("==", result.stdout)

    def test_agent_identity_help_and_unknown_flag_do_no_work(self) -> None:
        # run's own "role -- command" without the "--" is rejected the same way as an unknown
        # flag: usage on stderr, before config_root() or the origin remote is ever touched.
        with tempfile.TemporaryDirectory() as temporary:
            agents_dir = Path(temporary) / "nappy-agents"
            env = {**os.environ, "NAPPY_AGENTS_DIR": str(agents_dir)}
            cases: tuple[tuple[bool, tuple[str, ...]], ...] = (
                (True, ("--help",)),
                (True, ("-h",)),
                (False, ("--this-flag-does-not-exist",)),
                (True, ("run", "--help")),
                (False, ("run", "claude-coder")),
            )
            for expect_zero, args in cases:
                with self.subTest(args=args):
                    result = subprocess.run(
                        [sys.executable, str(TOOLS / "agent-identity.py"), *args],
                        stdin=subprocess.DEVNULL,
                        capture_output=True,
                        text=True,
                        timeout=15,
                        env=env,
                    )
                    self.assertEqual(result.returncode == 0, expect_zero, args)
                    self.assertFalse(agents_dir.exists(), f"{args} touched the agent config directory")

    def test_split_scenes_help_and_unknown_flag_do_not_launch_godot(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            marker = root / "godot-was-launched"
            fake_godot = root / "fake-godot"
            fake_godot.write_text(f"#!/bin/sh\ntouch '{marker}'\nexit 91\n")
            fake_godot.chmod(0o755)
            for flag in ("--help", "-h", "--this-flag-does-not-exist"):
                with self.subTest(flag=flag):
                    result = self.run_tool("split-scenes.py", "--godot", str(fake_godot), flag, cwd=root)
                    self.assertEqual(result.returncode == 0, flag in ("--help", "-h"), result.stderr)
                    self.assertFalse(marker.exists(), f"split-scenes.py {flag} launched Godot")

    def test_split_scenes_crop_helper_help_and_unknown_flag_do_no_work(self) -> None:
        godot = Path(lib_platform.godot_binary())
        if not godot.is_file():
            self.skipTest("Godot is unavailable for the direct helper CLI boundary")
        helper = TOOLS / "split-scenes-crop.gd"
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            for flag in ("--help", "-h", "--this-flag-does-not-exist"):
                with self.subTest(flag=flag):
                    result = subprocess.run(
                        [str(godot), "--headless", "--script", str(helper), "--", flag],
                        stdin=subprocess.DEVNULL,
                        capture_output=True,
                        text=True,
                        timeout=15,
                        cwd=root,
                    )
                    self.assertEqual(result.returncode == 0, flag in ("--help", "-h"), result.stderr)
                    self.assertIn("usage", (result.stdout + result.stderr).lower())
                    self.assertEqual(list(root.iterdir()), [], f"crop helper {flag} wrote output")

    def test_synth_help_and_unknown_flag_do_no_work(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            for flag in ("--help", "--this-flag-does-not-exist"):
                with self.subTest(flag=flag):
                    output = root / flag.removeprefix("--")
                    result = self.run_tool("synthesize-sfx.py", "--output", str(output), flag, cwd=root)
                    self.assertEqual(result.returncode == 0, flag == "--help", result.stderr)
                    self.assertFalse(output.exists(), f"synthesize-sfx.py {flag} created output")

    def test_synth_output_is_valid_deterministic_and_portable(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            first = root / "first"
            second = root / "second"
            # Both builds run the one tracked generator (no frozen per-pass copy is written any
            # more): this checks the generator's own determinism and portability, not a copy's.
            result = self.run_tool("synthesize-sfx.py", "--output", str(first), "--seed", "260926", cwd=root)
            self.assertEqual(result.returncode, 0, result.stderr)
            result = self.run_tool("synthesize-sfx.py", "--output", str(second), "--seed", "260926", cwd=root)
            self.assertEqual(result.returncode, 0, result.stderr)

            first_files = {
                path.relative_to(first).as_posix(): path.read_bytes() for path in first.rglob("*") if path.is_file()
            }
            second_files = {
                path.relative_to(second).as_posix(): path.read_bytes() for path in second.rglob("*") if path.is_file()
            }
            self.assertEqual(first_files, second_files, "same seed produced different output bytes")
            self.assertNotIn(
                "recipe/synthesize-sfx.py", first_files, "the generator no longer writes a frozen copy of itself"
            )

            manifest: dict[str, Any] = json.loads(first_files["manifest.json"])
            self.assertEqual(set(manifest["files"]), set(SOUND_FILES))
            self.assertEqual(manifest["selection"], "subtle-revision")
            self.assertEqual(manifest["generator"], "tools/synthesize-sfx.py")
            self.assertEqual(
                manifest["generator_sha256"], hashlib.sha256((TOOLS / "synthesize-sfx.py").read_bytes()).hexdigest()
            )
            audition_rms_db: dict[str, float] = {}
            for filename in SOUND_FILES:
                with self.subTest(wav=filename):
                    path = first / filename
                    with wave.open(str(path), "rb") as wav_file:
                        self.assertEqual(wav_file.getnchannels(), 1)
                        self.assertEqual(wav_file.getsampwidth(), 2)
                        self.assertEqual(wav_file.getframerate(), 48_000)
                        self.assertGreater(wav_file.getnframes(), 1_000)
                        raw = wav_file.readframes(wav_file.getnframes())
                    samples = [value[0] for value in struct.iter_unpack("<h", raw)]
                    peak = max(abs(value) for value in samples)
                    rms = math.sqrt(sum(value * value for value in samples) / len(samples))
                    self.assertGreater(peak, 2_000, "audio is effectively silent")
                    self.assertLess(peak, 0.75 * 32_767, "audio lacks the documented headroom")
                    self.assertEqual(samples[0], 0)
                    self.assertEqual(samples[-1], 0)
                    self.assertLess(max(abs(value) for value in samples[:16]), 700)
                    self.assertLess(max(abs(value) for value in samples[-16:]), 700)
                    if filename != "comparison.wav":
                        audition_rms_db[filename] = 20.0 * math.log10(rms / 32_767)
                    self.assertEqual(
                        manifest["files"][filename]["sha256"], hashlib.sha256(path.read_bytes()).hexdigest()
                    )
            self.assertLess(
                audition_rms_db["footsteps-subtle-grounded.wav"],
                audition_rms_db["footsteps-pass-3-grounded.wav"] - 6.0,
                "new footsteps are not substantially quieter than pass 3",
            )
            self.assertLess(
                audition_rms_db["stroller-wheels-quieter-grounded.wav"],
                audition_rms_db["footsteps-subtle-grounded.wav"] - 4.0,
                "new wheels do not sit clearly below the new footsteps",
            )

            page = first_files["index.html"].decode()
            readme = first_files["README.md"].decode()
            for filename in SOUND_FILES:
                self.assertIn(filename, page if filename == "comparison.wav" else page + readme)
            self.assertNotIn(".zip", page, "the listening page no longer offers a zip to download")
            self.assertFalse(list(first.glob("*.zip")), "the generator no longer writes a zip alongside the WAVs")
            self.assertIn("other.pause()", page)
            self.assertIn("other.currentTime = 0", page)

    def test_sound_lab_no_serve_matches_recipe_hashes(self) -> None:
        """The generator's own reproducibility is `test_synth_output_is_valid_deterministic_and_portable`
        above; this is tools/sound-lab.sh's own contract -- that its --no-serve build of the one
        current pass tools/sound-lab/passes.json records (built from the tracked
        tools/synthesize-sfx.py directly, with no pinned commit) matches every hash the recipe
        records for it. No archived evidence is read here: the recipe carries its own expected
        hashes, which is the point of replacing a committed listening kit with a reproducible
        command.

        Builds into a scratch SOUND_LAB_BUILD_ROOT rather than the real build/sound-lab/: the real
        one may be what a running `tools/sound-lab.sh` is serving to a listener, and this test's
        own `rm -rf` (inside the script) must not delete it out from under them."""
        recipe = json.loads((TOOLS / "sound-lab" / "passes.json").read_text())
        pass_name = recipe["pass"]
        recorded_hashes: dict[str, str] = recipe["hashes"]

        with tempfile.TemporaryDirectory() as temporary:
            build_root = Path(temporary) / "sound-lab"
            result = subprocess.run(
                [str(TOOLS / "sound-lab.sh"), "--no-serve"],
                stdin=subprocess.DEVNULL,
                capture_output=True,
                text=True,
                timeout=60,
                cwd=PROJECT_ROOT,
                env={**os.environ, "SOUND_LAB_BUILD_ROOT": str(build_root)},
            )
            self.assertEqual(result.returncode, 0, result.stderr)

            output_dir = build_root / pass_name
            for filename, expected_sha256 in recorded_hashes.items():
                with self.subTest(wav=filename):
                    actual_sha256 = hashlib.sha256((output_dir / filename).read_bytes()).hexdigest()
                    self.assertEqual(actual_sha256, expected_sha256, f"{filename} did not rebuild byte-for-byte")

    def test_sound_lab_rejects_an_unsafe_pass_name_before_deleting_anything(self) -> None:
        """tools/sound-lab.sh derives the directory it `rm -rf`s from passes.json's `pass` field,
        which is committed and hand-edited -- the skill tells whoever freezes a new pass to
        overwrite it. A value that is not a plain name (empty, a dot-led name, or one carrying a
        path separator) must be rejected by the schema check before that `rm -rf` ever runs.
        SOUND_LAB_RECIPE_FILE and SOUND_LAB_BUILD_ROOT point the script at scratch copies, and a
        sentinel directory next to (not inside) the scratch build root stands in for whatever a
        path-traversing pass name would actually delete; it must survive every case."""
        unsafe_names = ("", ".", "..", ".hidden", "../sentinel", "a/b", "/tmp/whatever")
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            recipe_file = root / "passes.json"
            build_root = root / "build" / "sound-lab"
            build_root.mkdir(parents=True)
            sentinel = root / "sentinel"
            sentinel.mkdir()
            (sentinel / "marker").write_text("do not delete")

            for unsafe_name in unsafe_names:
                with self.subTest(pass_name=unsafe_name):
                    recipe_file.write_text(
                        json.dumps(
                            {
                                "pass": unsafe_name,
                                "label": "unsafe name probe",
                                "seed": 1,
                                "args": [],
                                "hashes": {"comparison.wav": "0" * 64},
                            }
                        )
                    )
                    result = subprocess.run(
                        [str(TOOLS / "sound-lab.sh"), "--no-serve"],
                        stdin=subprocess.DEVNULL,
                        capture_output=True,
                        text=True,
                        timeout=30,
                        cwd=PROJECT_ROOT,
                        env={
                            **os.environ,
                            "SOUND_LAB_RECIPE_FILE": str(recipe_file),
                            "SOUND_LAB_BUILD_ROOT": str(build_root),
                        },
                    )
                    self.assertNotEqual(result.returncode, 0, f"pass={unsafe_name!r} was accepted: {result.stdout}")
                    self.assertTrue(
                        sentinel.is_dir() and (sentinel / "marker").is_file(),
                        f"pass={unsafe_name!r} deleted something outside the scratch build root",
                    )

    def test_sound_lab_rejects_a_wav_the_recipe_does_not_record(self) -> None:
        """The hash loop only checks the files passes.json names; a WAV the generator writes
        without a matching entry (for example a new clip added to a recipe set without updating
        the recipe) must still fail the build rather than being served unverified. Points the
        script at a scratch recipe missing one of the real generator's five subtle-revision WAVs
        from its `hashes`, so that WAV is on disk but unrecorded."""
        real_recipe = json.loads((TOOLS / "sound-lab" / "passes.json").read_text())
        incomplete_hashes = dict(real_recipe["hashes"])
        del incomplete_hashes["comparison.wav"]
        self.assertTrue(incomplete_hashes, "the real recipe must still have other hashes to check")

        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            recipe_file = root / "passes.json"
            recipe_file.write_text(
                json.dumps(
                    {
                        "pass": real_recipe["pass"],
                        "label": real_recipe["label"],
                        "seed": real_recipe["seed"],
                        "args": real_recipe["args"],
                        "hashes": incomplete_hashes,
                    }
                )
            )
            build_root = root / "build"
            result = subprocess.run(
                [str(TOOLS / "sound-lab.sh"), "--no-serve"],
                stdin=subprocess.DEVNULL,
                capture_output=True,
                text=True,
                timeout=60,
                cwd=PROJECT_ROOT,
                env={
                    **os.environ,
                    "SOUND_LAB_RECIPE_FILE": str(recipe_file),
                    "SOUND_LAB_BUILD_ROOT": str(build_root),
                },
            )
            self.assertNotEqual(result.returncode, 0, "an unrecorded comparison.wav was accepted")
            self.assertIn("comparison.wav", result.stderr)


if __name__ == "__main__":
    unittest.main()
