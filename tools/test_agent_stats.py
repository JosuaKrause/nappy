"""tools/agent-stats.py and .claude/hooks/agent-stats.py against a scratch HOME, never the real data."""

import json
import os
import subprocess
import sys
import tempfile
import unittest
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TOOL = ROOT / "tools/agent-stats.py"
HOOK = ROOT / ".claude/hooks/agent-stats.py"


def turn(tokens: int, tool_uses: int, model: str = "m-1") -> str:
    content = [{"type": "tool_use", "id": str(i)} for i in range(tool_uses)]
    usage = {"input_tokens": tokens - 10, "cache_read_input_tokens": 5, "output_tokens": 5}
    return json.dumps({"type": "assistant", "message": {"model": model, "usage": usage, "content": content}})


class AgentStatsTests(unittest.TestCase):
    def setUp(self) -> None:
        scratch = tempfile.TemporaryDirectory(prefix="agent-stats-test-")
        self.addCleanup(scratch.cleanup)
        self.home = Path(scratch.name).resolve()
        self.data = self.home / ".claude" / "nappy-agent-stats"

    def run_script(self, script: Path, *args: str, stdin: str = "") -> subprocess.CompletedProcess[str]:
        env = dict(os.environ, HOME=str(self.home))
        return subprocess.run(
            [sys.executable, str(script), *args], input=stdin, text=True, capture_output=True, env=env, check=False
        )

    def make_transcript(self) -> Path:
        session = self.home / "proj" / "sess.jsonl"
        agents = session.with_suffix("") / "subagents"
        agents.mkdir(parents=True)
        (agents / "agent-abc123def.jsonl").write_text(
            "\n".join([turn(1000, 2), "not json", turn(5000, 1), turn(3000, 0)]) + "\n"
        )
        (agents / "agent-abc123def.meta.json").write_text(
            json.dumps({"description": "Do a thing", "model": "sonnet", "agentType": "general-purpose"})
        )
        return session

    def test_hook_records_the_largest_turn_and_the_tool_calls(self) -> None:
        session = self.make_transcript()
        payload = json.dumps({"agent_id": "abc123def", "transcript_path": str(session), "extra": 1})
        result = self.run_script(HOOK, stdin=payload)
        self.assertEqual(result.returncode, 0)
        row = json.loads((self.data / "runs.jsonl").read_text())
        self.assertEqual((row["tokens"], row["tools"]), (5000, 3))
        self.assertEqual(row["description"], "Do a thing")
        self.assertEqual(row["model_id"], "m-1")
        self.assertEqual(row["payload_keys"], ["agent_id", "extra", "transcript_path"])

    def test_hook_exits_zero_and_logs_an_error_on_garbage(self) -> None:
        result = self.run_script(HOOK, stdin="{not json")
        self.assertEqual(result.returncode, 0)
        self.assertIn("JSONDecodeError", (self.data / "errors.log").read_text())

    def test_add_takes_tokens_and_tools_from_the_hook_by_shortened_id(self) -> None:
        payload = json.dumps({"agent_id": "abc123def", "transcript_path": str(self.make_transcript())})
        self.run_script(HOOK, stdin=payload)
        added = self.run_script(
            TOOL,
            "add",
            "--kind",
            "review",
            "--model",
            "sonnet",
            "--rounds",
            "0",
            "--grade",
            "good",
            "--agent",
            "abc123",
        )
        self.assertEqual(added.returncode, 0, added.stderr)
        row = json.loads((self.data / "log.jsonl").read_text())
        self.assertEqual((row["tokens"], row["tools"], row["model_id"]), (5000, 3, "m-1"))

    def test_add_refuses_a_prefix_two_runs_share_and_a_short_one(self) -> None:
        self.data.mkdir(parents=True)
        runs = [{"agent": "abcdef111", "tokens": 1, "tools": 1}, {"agent": "abcdef222", "tokens": 2, "tools": 2}]
        (self.data / "runs.jsonl").write_text("".join(json.dumps(r) + "\n" for r in runs))
        base = ("add", "--kind", "review", "--model", "sonnet", "--rounds", "0", "--grade", "ok")
        shared = self.run_script(TOOL, *base, "--agent", "abcdef")
        self.assertEqual(shared.returncode, 2)
        self.assertIn("abcdef111", shared.stderr)
        short = self.run_script(TOOL, *base, "--agent", "abc")
        self.assertEqual(short.returncode, 2)
        self.assertFalse((self.data / "log.jsonl").exists())
        self.assertEqual(self.run_script(TOOL, *base, "--agent", "abcdef2").returncode, 0)
        self.assertEqual(json.loads((self.data / "log.jsonl").read_text())["tokens"], 2)

    def test_hook_keeps_the_row_when_meta_is_unreadable(self) -> None:
        session = self.make_transcript()
        (session.with_suffix("") / "subagents" / "agent-abc123def.meta.json").write_text("{broken")
        payload = json.dumps({"agent_id": "abc123def", "transcript_path": str(session)})
        self.run_script(HOOK, stdin=payload)
        row = json.loads((self.data / "runs.jsonl").read_text())
        self.assertEqual((row["tokens"], row["tools"]), (5000, 3))

    def test_add_without_tokens_or_a_run_is_refused(self) -> None:
        result = self.run_script(TOOL, "add", "--kind", "review", "--model", "sonnet", "--rounds", "0", "--grade", "ok")
        self.assertEqual(result.returncode, 2)
        self.assertFalse((self.data / "log.jsonl").exists())

    def test_summary_reads_the_old_format_and_groups(self) -> None:
        self.data.mkdir(parents=True)
        old = {"kind": "review", "model": "sonnet", "pr": 1, "tokens": 100, "tools": None, "rounds": 0, "grade": "good"}
        new = dict(old, tokens=300, rounds=2, grade="bad", redone=True)
        (self.data / "log.jsonl").write_text(json.dumps(old) + "\n" + json.dumps(new) + "\n")
        result = self.run_script(TOOL, "summary")
        self.assertEqual(result.returncode, 0, result.stderr)
        line = next(x for x in result.stdout.splitlines() if x.startswith("review"))
        self.assertEqual(line.split(), ["review", "sonnet", "unknown", "2", "200", "1.0", "1", "1/0/1"])
        self.assertEqual(len(self.run_script(TOOL, "list", "--last", "1").stdout.splitlines()), 1)

    def write_data(self, runs: list[dict[str, object]], grades: list[dict[str, object]]) -> None:
        self.data.mkdir(parents=True)
        (self.data / "runs.jsonl").write_text("".join(json.dumps(r) + "\n" for r in runs))
        (self.data / "log.jsonl").write_text("".join(json.dumps(g) + "\n" for g in grades))

    def ungraded(self, *args: str) -> list[str]:
        result = self.run_script(TOOL, "ungraded", "--all", *args)
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout.splitlines()

    @staticmethod
    def stop(agent: str, ts: str, tokens: int = 10, session: str = "s1") -> dict[str, object]:
        return {
            "ts": ts,
            "agent": agent,
            "session_id": session,
            "tokens": tokens,
            "model": "sonnet",
            "description": "d " + agent,
        }

    @staticmethod
    def grade(agent: str, day: str) -> dict[str, object]:
        return {"kind": "fix", "model": "sonnet", "tokens": 1, "rounds": 0, "grade": "ok", "agent": agent, "date": day}

    def test_ungraded_lists_never_graded_and_stops_after_the_last_grade(self) -> None:
        runs = [
            self.stop("aaaaaa111", "2026-11-01T10:00:00", 50),
            self.stop("aaaaaa111", "2026-11-02T10:00:00", 90),
            self.stop("bbbbbb222", "2026-11-01T10:00:00"),
            self.stop("bbbbbb222", "2026-11-03T10:00:00", 70),
            self.stop("bbbbbb222", "2026-11-04T10:00:00", 20),
            self.stop("cccccc333", "2026-11-01T10:00:00"),
        ]
        self.write_data(runs, [self.grade("bbbbbb222", "2026-11-02"), self.grade("cccccc333", "2026-11-01")])
        lines = self.ungraded()
        self.assertEqual(len(lines), 2)
        a = next(x for x in lines if x.startswith("aaaaaa111"))
        self.assertIn("2 stops", a)
        self.assertIn("90 tokens", a)
        self.assertIn("graded never", a)
        self.assertIn("d aaaaaa111", a)
        b = next(x for x in lines if x.startswith("bbbbbb222"))
        self.assertIn("2 stops", b)
        self.assertIn("2026-11-03T10:00:00 .. 2026-11-04T10:00:00", b)
        self.assertIn("graded 2026-11-02", b)

    def test_ungraded_joins_a_short_grade_and_skips_an_ambiguous_one(self) -> None:
        runs = [
            self.stop("abcdef111", "2026-11-01T10:00:00"),
            self.stop("abcxyz111", "2026-11-01T10:00:00"),
            self.stop("abcxyz222", "2026-11-01T10:00:00"),
        ]
        self.write_data(runs, [self.grade("abcdef1", "2026-11-01"), self.grade("abc", "2026-11-01")])
        self.assertEqual({x.split()[0] for x in self.ungraded()}, {"abcxyz111", "abcxyz222"})
        self.data.joinpath("log.jsonl").write_text(json.dumps(self.grade("abcxyz", "2026-11-01")) + "\n")
        result = self.run_script(TOOL, "ungraded", "--all")
        self.assertIn("abcxyz111, abcxyz222", result.stderr)
        self.assertEqual(len(result.stdout.splitlines()), 3)

    def test_ungraded_since_session_and_the_default_window(self) -> None:
        old = self.stop("oldold111", "2020-01-01T10:00:00")
        new = self.stop("newnew111", date.today().isoformat() + "T10:00:00", session="s2")
        self.write_data([old, new], [])
        self.assertEqual(len(self.ungraded()), 2)
        self.assertEqual([x.split()[0] for x in self.ungraded("--session", "s2")], ["newnew111"])
        default = self.run_script(TOOL, "ungraded").stdout.splitlines()
        self.assertEqual([x.split()[0] for x in default], ["newnew111"])
        since = self.run_script(TOOL, "ungraded", "--since", "2019-12-31").stdout.splitlines()
        self.assertEqual(len(since), 2)
        self.assertEqual(self.run_script(TOOL, "ungraded", "--since", "2020-01-02", "--all").returncode, 2)

    def test_ungraded_uses_the_later_of_two_grades_and_counts_the_grade_day_as_graded(self) -> None:
        runs = [
            self.stop("aaaaaa111", "2026-11-02T10:00:00"),
            self.stop("aaaaaa111", "2026-11-04T23:00:00"),
            self.stop("aaaaaa111", "2026-11-05T10:00:00", 30),
            self.stop("bbbbbb222", "2026-11-04T23:00:00"),
        ]
        later_first = [
            self.grade("aaaaaa111", "2026-11-04"),
            self.grade("aaaaaa1", "2026-11-01"),
            self.grade("bbbbbb222", "2026-11-01"),
            self.grade("bbbbbb222", "2026-11-04"),
        ]
        self.write_data(runs, later_first)
        lines = self.ungraded()
        self.assertEqual([x.split()[0] for x in lines], ["aaaaaa111"])
        self.assertIn("  1 stops", lines[0])
        self.assertIn("2026-11-05T10:00:00 .. 2026-11-05T10:00:00", lines[0])
        self.assertIn("graded 2026-11-04", lines[0])

    def test_ungraded_lists_a_run_row_that_carries_only_agent_id(self) -> None:
        self.write_data([{"ts": "2026-11-01T10:00:00", "agent_id": "onlyid111"}], [])
        lines = self.ungraded()
        self.assertEqual(len(lines), 1)
        self.assertEqual(lines[0].split()[:4], ["onlyid111", "-", "1", "stops"])
        self.assertTrue(lines[0].endswith("0 tokens  graded never  -"), lines[0])
        self.data.joinpath("log.jsonl").write_text(json.dumps(self.grade("onlyid", "2026-11-01")) + "\n")
        self.assertEqual(self.ungraded(), [])

    def test_a_malformed_line_is_skipped_with_a_note_on_stderr(self) -> None:
        self.data.mkdir(parents=True)
        good = json.dumps(self.stop("aaaaaa111", "2026-11-01T10:00:00"))
        torn = '{"ts": "2026-11-02T10:00:00", "agent": "bbbb'
        (self.data / "runs.jsonl").write_text("\n".join([good, torn, "[1, 2]", good]) + "\n")
        (self.data / "log.jsonl").write_text(
            '{"kind": "fix", "mod\n' + json.dumps(self.grade("zzzzzz999", "2026-11-01")) + "\n"
        )
        result = self.run_script(TOOL, "ungraded", "--all")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn("Traceback", result.stderr)
        self.assertIn("runs.jsonl line 2", result.stderr)
        self.assertIn("runs.jsonl line 3", result.stderr)
        self.assertIn("log.jsonl line 1", result.stderr)
        lines = result.stdout.splitlines()
        self.assertEqual(len(lines), 1)
        self.assertIn("aaaaaa111", lines[0])
        self.assertIn("2 stops", lines[0])
        summary = self.run_script(TOOL, "summary")
        self.assertEqual(summary.returncode, 0, summary.stderr)
        self.assertIn("log.jsonl line 1", summary.stderr)

    POINTS_OF_ONE = (
        "--raised",
        "1",
        "--taken",
        "1",
        "--in-part",
        "0",
        "--held",
        "0",
        "--a-raised",
        "0",
        "--a-taken",
        "0",
    )

    def side(self, plan: str, model: str, *args: str) -> subprocess.CompletedProcess[str]:
        return self.run_script(TOOL, "debate", "--plan", plan, "--model", model, *args)

    def debates(self, *args: str) -> list[list[str]]:
        result = self.run_script(TOOL, "summary", *args)
        self.assertEqual(result.returncode, 0, result.stderr)
        lines = result.stdout.splitlines()
        return [line.split() for line in lines[lines.index("debates by pairing of models") + 1 :]]

    @staticmethod
    def run_row(agent: str, model_id: str, tokens: int = 10) -> dict[str, object]:
        return {"agent": agent, "model_id": model_id, "tokens": tokens, "tools": 1}

    def test_debate_sums_each_side_by_pairing_of_versions_and_adds_the_faults_found_later(self) -> None:
        runs = [
            self.run_row("sonnet111", "claude-sonnet-5-5", 5000),
            self.run_row("opus55111", "claude-opus-5-5", 7000),
            self.run_row("opus56111", "claude-opus-5-6", 9000),
        ]
        self.write_data(runs, [])
        counts = ("--raised", "9", "--taken", "5", "--in-part", "1", "--held", "3", "--a-raised", "2", "--a-taken", "1")
        for plan, opus, rounds in (("calm-fox", "opus55", "2"), ("sad-hen", "opus55", "3"), ("shy-cat", "opus56", "1")):
            for model, agent, drafted in (("sonnet", "sonnet111", []), ("opus", opus, ["--drafted"])):
                done = self.side(plan, model, *counts, "--rounds", rounds, "--agent", agent, *drafted)
                self.assertEqual(done.returncode, 0, done.stderr)
        for found, heavy in (("1", "0"), ("2", "1")):
            flags = ("--plan", "calm-fox", "--faults", found, "--a-faults", heavy)
            self.assertEqual(self.run_script(TOOL, "debate", *flags).returncode, 0)
        rows = self.debates()
        first = "claude-opus-5-5+claude-sonnet-5-5: 2 plans, 0 counted afterwards, "
        first += "faults 3 (1 of weight A) in 1 built, 3.0 a plan"
        self.assertEqual(rows[0], first.split())
        self.assertEqual(rows[2], ["claude-opus-5-5", "18", "10", "2", "6", "4", "2", "2", "2.5", "7000"])
        self.assertEqual(rows[3], ["claude-sonnet-5-5", "18", "10", "2", "6", "4", "2", "0", "2.5", "5000"])
        second = "claude-opus-5-6+claude-sonnet-5-5: 1 plans, 0 counted afterwards, faults -"
        self.assertEqual(rows[4], second.split())
        family = self.debates("--by-family")
        third = "opus+sonnet: 3 plans, 0 counted afterwards, faults 3 (1 of weight A) in 1 built, 3.0 a plan"
        self.assertEqual(family[0], third.split())
        self.assertEqual(family[2][:2], ["opus", "27"])

    def test_debate_takes_a_side_once(self) -> None:
        self.write_data([], [])
        counts = (*self.POINTS_OF_ONE, "--rounds", "1", "--tokens", "1")
        self.assertEqual(self.side("calm-fox", "sonnet", *counts, "--agent", "aaaaaa111").returncode, 0)
        for agent in (("--agent", "aaaaaa"), ()):
            again = self.side("calm-fox", "sonnet", *counts, *agent)
            self.assertEqual(again.returncode, 2)
            self.assertIn("already has this side", again.stderr)
        self.assertEqual(self.side("calm-fox", "opus", *counts, "--agent", "bbbbbb222").returncode, 0)
        self.assertEqual(self.side("calm-fox", "opus", *counts, "--agent", "cccccc333").returncode, 2)
        # Two planners of one model are two sides.
        for planner in ("dddddd444", "eeeeee555"):
            done = self.side("sad-hen", "opus", *counts, "--agent", planner)
            self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(len((self.data / "log.jsonl").read_text().splitlines()), 4)

    def draw(self, case: str, options: str = "opus,sonnet", choice: str = "drafter") -> str:
        done = self.run_script(TOOL, "draw", "--choice", choice, "--options", options, "--for", case)
        self.assertEqual(done.returncode, 0, done.stderr)
        return done.stdout.strip().rsplit(" ", 1)[1]

    def test_a_lot_is_drawn_once_for_a_case_and_names_the_drafter(self) -> None:
        self.write_data([], [])
        first = self.draw("calm-fox")
        self.assertIn(first, ("opus", "sonnet"))
        self.assertEqual({self.draw("calm-fox") for _ in range(4)} | {self.draw("calm-fox", "sonnet,opus")}, {first})
        lines = (self.data / "log.jsonl").read_text().splitlines()
        self.assertEqual(len(lines), 1)
        lot = json.loads(lines[0])
        self.assertEqual((lot["draw"], lot["for"], lot["drawn"]), ("drafter", "calm-fox", first))
        self.assertEqual(lot["options"], ["opus", "sonnet"])
        self.assertTrue(lot["ts"])
        missing = self.draw("sad-hen", "wait,two-of-one", "planner-missing")
        printed = self.run_script(TOOL, "draws").stdout.splitlines()
        self.assertEqual(printed[0], "drafter")
        self.assertIn(f"  {first:20}   1  calm-fox", printed)
        self.assertIn(f"  {missing:20}   1  sad-hen", printed)
        other = "opus" if first == "sonnet" else "sonnet"
        self.assertIn(f"  {other:20}   0", printed)

        counts = (*self.POINTS_OF_ONE, "--rounds", "1", "--tokens", "1")
        refused = self.side("calm-fox", other, *counts, "--drafted")
        self.assertEqual(refused.returncode, 2)
        self.assertIn(f"the lot drew {first}", refused.stderr)
        for model in ("opus", "sonnet"):
            self.assertEqual(self.side("calm-fox", model, *counts).returncode, 0)
        rows = [json.loads(x) for x in (self.data / "log.jsonl").read_text().splitlines()]
        self.assertEqual({r["model"]: r["drafted"] for r in rows if "debate" in r}, {first: True, other: False})
        # A lot is no grade and no line that lacks a version.
        summary = self.run_script(TOOL, "summary")
        self.assertEqual(summary.returncode, 0, summary.stderr)
        self.assertEqual(self.run_script(TOOL, "versions", str(self.home)).returncode, 0)
        kept = [json.loads(x) for x in (self.data / "log.jsonl").read_text().splitlines()]
        self.assertFalse([r for r in kept if "draw" in r and "model_id" in r])

    def test_draw_refuses_one_way_and_other_ways_than_were_drawn_between(self) -> None:
        for options in ("opus", "opus,opus", "opus,"):
            done = self.run_script(TOOL, "draw", "--choice", "x", "--options", options, "--for", "y")
            self.assertEqual(done.returncode, 2, options)
        self.assertFalse((self.data / "log.jsonl").exists())
        self.draw("calm-fox")
        done = self.run_script(TOOL, "draw", "--choice", "drafter", "--options", "opus,haiku", "--for", "calm-fox")
        self.assertEqual(done.returncode, 2)
        self.assertIn("was drawn between opus,sonnet", done.stderr)
        self.assertEqual(self.run_script(TOOL, "draw", "--choice", "x", "--options", "a,b").returncode, 2)
        self.assertEqual(self.run_script(TOOL, "draws", "--bogus").returncode, 2)

    def test_two_draws_at_the_same_moment_give_one_answer(self) -> None:
        self.write_data([], [])
        # A long log makes the read before the write slow enough for the other draw to fall into it.
        filler = json.dumps({"draw": "filler", "for": "x", "options": ["a", "b"], "drawn": "a"}) + "\n"
        (self.data / "log.jsonl").write_text(filler * 5000)
        env = dict(os.environ, HOME=str(self.home))
        flags = ("draw", "--choice", "drafter", "--options", "opus,sonnet", "--for")
        cases = [f"case-{number}" for number in range(20)]
        for case in cases:
            command = [sys.executable, str(TOOL), *flags, case]
            both = [
                subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, env=env)
                for _ in range(2)
            ]
            answers = [process.communicate() for process in both]
            self.assertEqual([process.returncode for process in both], [0, 0], answers)
            self.assertEqual(answers[0][0], answers[1][0])
        rows = [json.loads(x) for x in (self.data / "log.jsonl").read_text().splitlines()]
        self.assertEqual([r["for"] for r in rows if r["draw"] == "drafter"], cases)

    def test_a_line_added_after_a_torn_one_stands_on_its_own(self) -> None:
        self.write_data([], [])
        log = self.data / "log.jsonl"
        points = self.home / "rows.tsv"
        points.write_text("debate\tdate\tmodel\tfate\tweight\nshy-cat\t2026-12-07\tclaude-opus-5-6\tin\tA\n")
        grade = ("add", "--kind", "review", "--model", "opus", "--rounds", "0", "--grade", "ok", "--tokens", "1")
        side = ("debate", "--plan", "calm-fox", "--model", "opus", *self.POINTS_OF_ONE, "--rounds", "1")
        lot = ("draw", "--choice", "drafter", "--options", "opus,sonnet", "--for", "calm-fox")
        faults = ("debate", "--plan", "calm-fox", "--faults", "1", "--a-faults", "0")
        torn = '{"kind": "fix", "mod'
        for write in (grade, (*side, "--tokens", "1"), faults, ("debate", "--rows", str(points)), lot):
            log.write_text(torn)
            done = self.run_script(TOOL, *write)
            self.assertEqual(done.returncode, 0, done.stderr)
            lines = log.read_text().split("\n")
            self.assertEqual((lines[0], len(lines), lines[-1]), (torn, 3, ""), write)
            json.loads(lines[1])
        # The lot written after the torn line is read back, not drawn again.
        self.assertEqual(self.run_script(TOOL, *lot).stdout, done.stdout)
        self.assertEqual(len(log.read_text().splitlines()), 2)

    def test_two_planners_of_one_model_are_a_case_of_their_own(self) -> None:
        self.write_data([], [])
        first = self.draw("calm-fox")
        case = "calm-fox-two-of-opus"
        self.assertIn(self.draw(case, "opus-1,opus-2"), ("opus-1", "opus-2"))
        counts = (*self.POINTS_OF_ONE, "--rounds", "1", "--tokens", "1")
        for agent, drafted in (("aaaaaa111", ["--drafted"]), ("bbbbbb222", [])):
            done = self.side(case, "opus", *counts, "--agent", agent, *drafted)
            self.assertEqual(done.returncode, 0, done.stderr)
        rows = [json.loads(x) for x in (self.data / "log.jsonl").read_text().splitlines()]
        self.assertEqual([r["drafted"] for r in rows if "debate" in r], [True, False])
        self.assertEqual(self.draw("calm-fox"), first)

    def test_debate_rows_makes_the_lines_of_debates_from_their_points_once(self) -> None:
        header = "debate\tdate\traised_by\tmodel\tpoint\tfate\tweight\tnote\n"
        points = [
            ("calm-fox", "claude-haiku-5-5", "in"),
            ("calm-fox", "claude-haiku-5-5", "in part"),
            ("calm-fox", "claude-haiku-5-5", "held against"),
            ("calm-fox", "claude-haiku-5-5", "cannot be told"),
            ("calm-fox", "claude-opus-5-6", "in"),
            ("calm-fox", "claude-haiku-5-5 vs claude-opus-5-6", "base or whole rule"),
        ]
        rows = self.home / "rows.tsv"
        self.home.mkdir(exist_ok=True)
        rows.write_text(
            header
            + "".join(f'{plan}\t2026-12-07\tSide\t{model}\ta "point\t{fate}\tA\t\n' for plan, model, fate in points)
        )
        points_only = self.run_script(TOOL, "debate", "--rows", str(rows))
        self.assertEqual(points_only.returncode, 0, points_only.stderr)
        self.assertIn("recorded 2 sides of 1 debates; 0 debates were there", points_only.stdout)
        faults = self.home / "faults.tsv"
        faults.write_text("debate\tfault\tgrade\ncalm-fox\ta gate failed\tA\ncalm-fox\ta count was off\tC\n")
        both = ("debate", "--rows", str(rows), "--fault-rows", str(faults))
        first = self.run_script(TOOL, *both)
        self.assertIn("recorded 0 sides of 0 debates and the faults of 1; 1 debates were there", first.stdout)
        self.assertIn("the faults of 0;", self.run_script(TOOL, *both).stdout)
        faults.write_text("debate\tfault\tgrade\nsad-hen\tanother's\tA\n")
        self.assertEqual(self.run_script(TOOL, *both).returncode, 2)
        self.assertEqual(self.run_script(TOOL, "debate", "--plan", "x", "--fault-rows", str(faults)).returncode, 2)
        summary = self.debates()
        pair = "claude-haiku-5-5+claude-opus-5-6: 1 plans, 1 counted afterwards, "
        pair += "faults 2 (1 of weight A) in 1 built, 2.0 a plan"
        self.assertEqual(summary[0], pair.split())
        self.assertEqual(summary[2], ["claude-haiku-5-5", "4", "1", "1", "1", "4", "1", "-", "-", "-"])
        self.assertEqual(summary[3], ["claude-opus-5-6", "1", "1", "0", "0", "1", "1", "-", "-", "-"])
        rows.write_text(header + "calm-fox\t2026-12-07\tSide\tclaude-opus-5-6\tx\tmaybe\tA\t\n")
        self.assertEqual(self.run_script(TOOL, "debate", "--rows", str(rows)).returncode, 2)
        self.assertEqual(self.run_script(TOOL, "debate", "--rows", str(rows), "--plan", "x").returncode, 2)

    def test_summary_splits_a_family_by_version_and_sums_it_only_when_asked(self) -> None:
        old = dict(self.grade("oldold111", "2026-11-01"), model="opus")
        new = dict(self.grade("newnew111", "2026-11-01"), model="opus", model_id="claude-opus-5-6")
        self.write_data([self.run_row("oldold111", "claude-opus-5-5")], [old, new])
        split = [x.split()[2:4] for x in self.run_script(TOOL, "summary").stdout.splitlines()[1:]]
        self.assertEqual(split, [["claude-opus-5-5", "1"], ["claude-opus-5-6", "1"]])
        family = [x.split()[2:4] for x in self.run_script(TOOL, "summary", "--by-family").stdout.splitlines()[1:]]
        self.assertEqual(family, [["all", "2"]])

    def test_a_synthetic_turn_names_no_model_and_a_line_without_a_run_says_unknown(self) -> None:
        session = self.make_transcript()
        transcript = session.with_suffix("") / "subagents" / "agent-abc123def.jsonl"
        transcript.write_text(turn(100, 0, "claude-opus-5-6") + "\n" + turn(10, 0, "<synthetic>") + "\n")
        self.run_script(HOOK, stdin=json.dumps({"agent_id": "abc123def", "transcript_path": str(session)}))
        self.assertEqual(json.loads((self.data / "runs.jsonl").read_text())["model_id"], "claude-opus-5-6")
        base = ("add", "--kind", "review", "--model", "opus", "--rounds", "0", "--grade", "ok", "--tokens", "1")
        self.assertEqual(self.run_script(TOOL, *base).returncode, 0)
        self.assertEqual(json.loads((self.data / "log.jsonl").read_text())["model_id"], "unknown")

    def test_versions_fills_the_lines_from_the_runs_and_the_transcripts(self) -> None:
        torn = '{"kind": "fix", "mod'
        lines = [
            self.grade("fromrun11", "2026-11-01"),
            self.grade("abc123", "2026-11-01"),
            self.grade("nowhere11", "2026-11-01"),
            dict(self.grade("kept11111", "2026-11-01"), model_id="claude-sonnet-5-5"),
        ]
        self.write_data([self.run_row("fromrun11", "claude-sonnet-5-6"), self.run_row("abc123def", "<synthetic>")], [])
        self.data.joinpath("log.jsonl").write_text("".join(json.dumps(x) + "\n" for x in lines) + torn + "\n")
        session = self.make_transcript()
        before = (self.data / "log.jsonl").read_text()
        result = self.run_script(TOOL, "versions", str(session.parent))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("filled 2 lines, 1 stay unknown", result.stdout)
        after = (self.data / "log.jsonl").read_text().splitlines()
        self.assertEqual(
            [json.loads(x)["model_id"] for x in after[:4]],
            ["claude-sonnet-5-6", "m-1", "unknown", "claude-sonnet-5-5"],
        )
        self.assertEqual(after[4], torn)
        self.assertEqual((self.data / "log.jsonl.bak").read_text(), before)
        self.assertEqual(self.run_script(TOOL, "versions", str(self.home / "none")).returncode, 2)
        self.assertEqual(self.run_script(TOOL, "versions").returncode, 2)

    def test_a_debate_line_is_no_grade(self) -> None:
        self.write_data([self.stop("aaaaaa111", "2026-11-01T10:00:00")], [])
        counts = (*self.POINTS_OF_ONE, "--rounds", "1")
        done = self.side("calm-fox", "opus", *counts, "--agent", "aaaaaa111")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(len(self.ungraded()), 1)
        summary = self.run_script(TOOL, "summary")
        self.assertEqual(summary.returncode, 0, summary.stderr)
        self.assertNotIn("Traceback", summary.stderr)

    def test_debate_refuses_a_side_with_a_count_missing_and_faults_mixed_with_a_side(self) -> None:
        missing = self.side("calm-fox", "opus", "--taken", "1")
        self.assertEqual(missing.returncode, 2)
        self.assertIn("--raised", missing.stderr)
        over = (*self.POINTS_OF_ONE[:4], "--in-part", "1", *self.POINTS_OF_ONE[6:], "--rounds", "1", "--tokens", "1")
        self.assertIn("more than --raised", self.side("calm-fox", "opus", *over).stderr)
        heavy = (*self.POINTS_OF_ONE[:8], "--a-raised", "0", "--a-taken", "1", "--rounds", "1", "--tokens", "1")
        self.assertIn("weight A", self.side("calm-fox", "opus", *heavy).stderr)
        self.assertEqual(self.side("calm-fox", "opus", "--faults", "1", "--a-faults", "0").returncode, 2)
        self.assertEqual(self.run_script(TOOL, "debate", "--plan", "calm-fox", "--faults", "1").returncode, 2)
        self.assertEqual(self.run_script(TOOL, "debate", "--model", "opus", "--taken", "1").returncode, 2)
        self.assertEqual(self.run_script(TOOL, "debate", "--plan", "calm-fox", "--bogus").returncode, 2)
        self.assertEqual(self.run_script(TOOL, "debate", "--help").returncode, 0)
        self.assertFalse((self.data / "log.jsonl").exists())

    def test_unknown_argument_is_rejected(self) -> None:
        self.assertEqual(self.run_script(TOOL, "summary", "--bogus").returncode, 2)
        self.assertEqual(self.run_script(TOOL, "--help").returncode, 0)


if __name__ == "__main__":
    unittest.main()
