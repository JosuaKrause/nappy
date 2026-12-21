#!/usr/bin/env python3
"""`tools/check_citations.py` on a fixture tree, and `tools/lint.sh` running it.

The fixture has a playtest of `## #N` notes, one of numbered findings, one of numbered statements,
one with a single statement, a name two files share, and a record.
"""

from __future__ import annotations

import io
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path
from typing import ClassVar

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))

import check_citations  # noqa: E402


class CheckCitationsTests(unittest.TestCase):
    FILES: ClassVar[dict[str, str]] = {
        "docs/playtests/2026-10-17-woolly-penguin.md": "# Woolly penguin\n\n## #758\n\n> a\n\n## #759\n\n> b\n",
        "docs/playtests/PLAYTEST-16.md": "# Playtest 16\n\n## 1. Cars\n\n## 7. The resistance\n",
        "docs/playtests/2026-09-26-brisk-heron.md": (
            "# Brisk heron\n\n> a\n\n1. **One.**\n2. **Two.**\n\n> b\n\n13. **X.**\n"
        ),
        "docs/playtests/PLAYTEST-63.md": "# Playtest 63\n\n## A car crash\n",
        "docs/playtests/2026-10-03-twin-name.md": "# One\n",
        "docs/decisions/2026-10-04-twin-name.md": "# Two\n",
        "docs/decisions/2026-09-26-polite-marten.md": "# Polite marten\n",
        "docs/decisions/2026-09-26-polite-marten-brisk-heron.md": "# Polite marten, further\n",
        "README.md": "Not governed (no-such-name).\n",
    }

    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        for name, text in self.FILES.items():
            self.write(name, text)

    def write(self, name: str, text: str) -> None:
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def run_check(self, *files: str) -> tuple[int, str, str]:
        out, err = io.StringIO(), io.StringIO()
        with redirect_stdout(out), redirect_stderr(err):
            code = check_citations.main(["--root", str(self.root), *files])
        return code, out.getvalue(), err.getvalue()

    def skill(self, text: str) -> None:
        self.write(".claude/skills/demo/SKILL.md", text)

    def flagged(self, text: str, label: str) -> None:
        self.skill(text)
        code, out, _ = self.run_check()
        self.assertEqual(code, 1, out)
        self.assertIn(label, out)

    def test_citations_in_every_form_that_resolve_pass(self) -> None:
        self.write("CLAUDE.md", "A rule (woolly-penguin #759). Another (PLAYTEST-16 7; polite-marten).\n")
        self.skill(
            "Three\ntimes (woolly-penguin\n#759), split over lines. Two (woolly-penguin #758, #759).\n"
            "A range (brisk-heron 1-2), a list (brisk-heron 1, 13), one statement (PLAYTEST-63).\n"
            "Filed: inbox #759 in woolly-penguin, and inbox #758 and #759 in woolly-penguin.\n"
        )
        code, out, _ = self.run_check()
        self.assertEqual((code, out), (0, ""))

    def test_a_link_into_the_playtests_is_flagged_once(self) -> None:
        self.skill("Line one.\nSee [three times](../../../docs/playtests/2026-10-17-woolly-penguin.md#759).\n")
        code, out, _ = self.run_check()
        self.assertEqual(code, 1)
        self.assertEqual(out.count("\n"), 1)
        self.assertIn(".claude/skills/demo/SKILL.md:2: a link into docs/playtests/", out)

    def test_a_path_citation_is_flagged_inside_a_code_span_too(self) -> None:
        self.flagged("Asked for it (docs/decisions/2026-09-26-polite-marten.md, the handoff).\n", "a path citation")
        self.flagged("See `docs/playtests/PLAYTEST-63.md`.\n", "a path citation")

    def test_a_placeholder_or_glob_path_is_not_a_citation(self) -> None:
        self.skill("A playtest is docs/playtests/<date>-<name>.md; lint skips docs/playtests/*.md.\n")
        self.assertEqual(self.run_check()[0], 0)

    def test_a_name_that_is_no_file_is_flagged(self) -> None:
        self.flagged("A rule (woolly-pengiun #759).\n", "(woolly-pengiun) names no file")

    def test_a_named_further_record_of_an_entry_is_cited_by_its_full_name(self) -> None:
        self.skill("A rule (polite-marten-brisk-heron).\n")
        self.assertEqual(self.run_check()[0], 0)

    def test_a_name_that_is_two_files_is_flagged(self) -> None:
        self.flagged("A rule (twin-name).\n", "(twin-name) names more than one file")

    def test_a_note_with_no_heading_is_flagged(self) -> None:
        self.flagged("A rule (woolly-penguin #760).\n", "has no `## #760` heading")

    def test_a_bare_name_for_a_file_of_several_statements_is_flagged(self) -> None:
        self.flagged("A rule (woolly-penguin).\n", "cite one with #N")
        self.flagged("A rule (PLAYTEST-16).\n", "cite one with the statement's number")
        self.flagged("A rule (brisk-heron).\n", "cite one with the statement's number")

    def test_a_number_the_file_does_not_have_is_flagged(self) -> None:
        self.flagged("A rule (PLAYTEST-16 8).\n", "has no statement 8")
        self.flagged("A rule (brisk-heron 2-5).\n", "has no statement 5")

    def test_a_plain_number_for_a_file_of_notes_is_flagged(self) -> None:
        self.flagged("A rule (woolly-penguin 759).\n", "cite the note as #N")

    def test_text_after_a_comma_does_not_hide_the_citation(self) -> None:
        self.flagged("A rule (woolly-penguin #999, the rule).\n", "has no `## #999` heading")
        self.flagged("A rule (PLAYTEST-16, finding 7).\n", "cite one with the statement's number")

    def test_a_wrong_second_citation_is_flagged_after_each_separator(self) -> None:
        # Numbered names are held by `NUMBERED`; the bare-name separators have their own test below.
        self.flagged("A rule (woolly-penguin #759, woolly-penguin #999).\n", "(woolly-penguin #999)")
        self.flagged("A rule (PLAYTEST-16 7, PLAYTEST-16 8).\n", "has no statement 8")
        self.flagged("A rule (PLAYTEST-16 7, and brisk-heron 5).\n", "(brisk-heron 5)")
        self.flagged("A rule (PLAYTEST-16 7 and woolly-pengiun #759).\n", "(woolly-pengiun) names no file")
        self.flagged("A rule (PLAYTEST-16 7; woolly-penguin #759, woolly-penguin #999).\n", "(woolly-penguin #999)")
        self.flagged("A rule (PLAYTEST-16 7, see woolly-penguin #999).\n", "(woolly-penguin #999)")
        self.flagged("A rule (PLAYTEST-16 7; and woolly-penguin #999).\n", "(woolly-penguin #999)")

    def test_a_citation_after_words_is_read(self) -> None:
        # Numbered names after words, held by `NUMBERED`.
        self.flagged("A rule (the filer's proposal, woolly-penguin #999).\n", "(woolly-penguin #999)")
        self.flagged("A rule (**playtest-feedback**, woolly-penguin #999).\n", "(woolly-penguin #999)")
        self.flagged("A rule (dependency injection, woolly-penguin #999; the rest).\n", "(woolly-penguin #999)")
        self.flagged("A rule (a thing, also woolly-penguin #999).\n", "(woolly-penguin #999)")

    def test_a_numbered_name_is_read_wherever_it_stands(self) -> None:
        # Mutation: `NUMBERED` reading only names that are pieces skips these.
        self.flagged("A rule (the rule is woolly-penguin #999).\n", "(woolly-penguin #999)")
        self.flagged("A rule (woolly-penguin #759, PLAYTEST-16 8 too).\n", "has no statement 8")
        self.flagged("A rule (as PLAYTEST-16 8 says; or not).\n", "has no statement 8")

    def test_what_an_and_joins_decides_a_bare_name(self) -> None:
        # Mutations: a bare name beside any "and" skipped; `all` turned into `any`; the neighbour taken from
        # the list rather than from what the "and" joins; the lookahead's inner tail dropped or lacking " and ".
        self.flagged("A rule (PLAYTEST-16 7 and woolly-pengiun).\n", "(woolly-pengiun) names no file")
        self.flagged("A rule (PLAYTEST-16 7 and woolly-pengiun and polite-marten).\n", "(woolly-pengiun)")
        self.flagged("A rule (polite-marten, the rule and woolly-pengiun).\n", "(woolly-pengiun)")
        self.flagged("A rule (PLAYTEST-16 8 and PLAYTEST-16 7 and brisk-heron 1).\n", "has no statement 8")

    def test_a_bare_name_is_read_after_each_separator(self) -> None:
        # Mutations: `PIECE` without `, `, `, see `, `, also `, or the leading `and ` after a `;`; only the first
        # two pieces of a part read; pieces read only in a part that opens with one; no split at `;`.
        for text in (
            "(PLAYTEST-16 7, woolly-pengiun)",
            "(PLAYTEST-16 7, see woolly-pengiun)",
            "(a thing, also woolly-pengiun)",
            "(PLAYTEST-16 7; and woolly-pengiun)",
            "(PLAYTEST-16 7, brisk-heron 1, woolly-pengiun)",
            "(the filer's proposal, woolly-pengiun)",
            "(the filer's proposal; woolly-pengiun)",
            "(polite-marten, long-standing)",
        ):
            with self.subTest(text):
                self.flagged(f"A rule {text}.\n", "names no file")

    def test_a_numbered_name_at_a_piece_start_is_cited_once(self) -> None:
        # Mutation: `NUMBERED` also citing a name that is a piece prints the hit twice.
        self.skill("A rule (PLAYTEST-16 8).\n")
        self.assertEqual(self.run_check()[1].count("\n"), 1)

    def test_a_date_a_decimal_or_a_trailing_count_is_no_statement_number(self) -> None:
        # Mutation: the tail of `NUMBERED` refusing only a word character or `#`.
        self.skill(
            "(polite-marten 2026-09-26) (CC BY-NC-ND 4.0) (main-and-state 3/4) (see PLAYTEST-16 7, 3 times).\n"
            "(as PLAYTEST-16 1-7 says).\n"
        )
        self.assertEqual(self.run_check(), (0, "", ""))
        self.flagged("(see PLAYTEST-16 7, 3 times) (as PLAYTEST-16 1-8 says)\n", "has no statement 8")

    def test_a_third_citation_is_read(self) -> None:
        # Numbered names in a part; the bare third piece is held by the bare-name test.
        self.flagged("A rule (PLAYTEST-16 7, brisk-heron 1, PLAYTEST-16 8).\n", "has no statement 8")
        self.flagged("A rule (PLAYTEST-16 7, brisk-heron 1 and woolly-penguin #999).\n", "(woolly-penguin #999)")

    def test_second_citations_that_resolve_pass(self) -> None:
        self.skill(
            "A rule (woolly-penguin #759, woolly-penguin #758; PLAYTEST-16 7, and brisk-heron 1, 13).\n"
            "Also (the filer's proposal, woolly-penguin #759) and (PLAYTEST-16 7, see brisk-heron 1).\n"
        )
        self.assertEqual(self.run_check()[0], 0)

    def test_prose_with_hyphenated_words_is_not_a_citation(self) -> None:
        # Mutations: a piece read with no trailing separator; any word read, not only a hyphenated one; "and"
        # joining two bare names, or a bare name and anything, read as a citation.
        self.skill(
            "Free text (polite-marten, a well-known rule and a long-standing one).\n"
            "(polite-marten, well-known rules apply) (polite-marten, proposal) (well-known and good).\n"
            "(well-known and long-standing) (polite-marten, short-lived and never pushed).\n"
            "(well-known and long-standing and good) (polite-marten, well-known and long-standing rules).\n"
            "(a rule, short-lived and woolly-penguin #759 too).\n"
            "(the rows, 3-5) (lines 3-5, 7-9) (woolly-penguin #759, 2026-09-26).\n"
        )
        self.assertEqual(self.run_check(), (0, "", ""))

    def test_an_inbox_citation_names_a_playtest_holding_the_note(self) -> None:
        self.flagged("Filed as inbox #760 in woolly-penguin.\n", "(inbox #760 in woolly-penguin)")
        self.flagged("Filed as inbox #759 in woolly-pengiun.\n", "(woolly-pengiun) names no file")

    def test_an_unhyphenated_word_after_inbox_n_in_is_prose(self) -> None:
        self.skill("Filed as inbox #12 in March, and inbox #5 in PR #700.\n")
        self.assertEqual(self.run_check(), (0, "", ""))

    def test_a_number_both_a_heading_and_a_statement_is_accepted(self) -> None:
        self.write("docs/playtests/PLAYTEST-05.md", "# Playtest 5\n\n## Finding 3\n\n1. a\n2. b\n3. c\n")
        self.skill("A rule (PLAYTEST-05 3).\n")
        self.assertEqual(self.run_check()[0], 0)

    def test_a_number_in_a_findings_table_is_a_statement(self) -> None:
        table = (
            '# P\n\n| # | What the player said | Kind |\n|---|---|---|\n| 1 | "a" | x |\n'
            '| n/a | "c" | z |\n| **8** | "b" | y |\n| 10 | "d" | y |\n'
        )
        self.write("docs/playtests/PLAYTEST-07.md", table)
        self.skill("A rule (PLAYTEST-07 8). Both (PLAYTEST-07 1, 8). After a row without a number (PLAYTEST-07 10).\n")
        self.assertEqual(self.run_check()[0], 0)
        self.skill("A rule (PLAYTEST-07 9). A bare one (PLAYTEST-07).\n")
        code, out, _ = self.run_check()
        self.assertEqual(code, 1, out)
        self.assertIn("has no statement 9", out)
        self.assertIn("has several statements", out)

    def test_a_table_under_another_header_or_in_a_fence_holds_no_statements(self) -> None:
        self.write(
            "docs/playtests/PLAYTEST-07.md",
            "# P\n\n| # | Said |\n|---|---|\n| 1 | a |\n\n| day | cost |\n|---|---|\n| 5 | 3 |\n\n"
            "| | before | after |\n|---|---|---|\n| 6 | 1 | 2 |\n\n"
            "```\n| # | Said |\n|---|---|\n| 7 | a |\n```\n",
        )
        self.skill("(PLAYTEST-07 5)\n(PLAYTEST-07 6)\n(PLAYTEST-07 7)\n(PLAYTEST-07 1)\n")
        code, out, _ = self.run_check()
        self.assertEqual(code, 1, out)
        self.assertEqual([n for n in "567" if f"no statement {n}" in out], ["5", "6", "7"])
        self.assertNotIn("no statement 1", out)

    def test_code_spans_fences_and_lint_allow_are_not_read_for_citations(self) -> None:
        self.skill(
            "Run `tools/x.sh (not-a-name)` here.\n```\n(also-not-a-name)\n```\n"
            "A ready (non-draft) PR. <!-- lint-allow -->\n"
        )
        self.assertEqual(self.run_check()[0], 0)

    def test_given_files_only_claude_md_and_skills_are_checked(self) -> None:
        self.skill("A rule (no-such-name).\n")
        code, out, _ = self.run_check("README.md")
        self.assertEqual((code, out), (0, ""))
        code, _, _ = self.run_check(".claude/skills/demo/SKILL.md")
        self.assertEqual(code, 1)

    def resolve_only(self, text: str) -> list[tuple[int, str, str]]:
        """The check's result for the same text in a record, a queue entry and a review item."""
        results = []
        for name in ("docs/decisions/2026-12-01-demo.md", "docs/todo/2026-12-01-demo/README.md", "docs/review/demo.md"):
            self.write(name, text)
            results.append(self.run_check(name))
        return results

    def test_a_record_a_queue_file_and_a_review_item_are_read_for_resolution(self) -> None:
        # Mutations: the folders left out of the scope; a name or a number accepted without looking it up.
        for code, out, _ in self.resolve_only(
            "Words (woolly-penguin #760), (woolly-pengiun 3), inbox #760 in woolly-penguin.\n"
        ):
            self.assertEqual(code, 1)
            self.assertIn("has no `## #760` heading", out)
            self.assertIn("(woolly-pengiun) names no file", out)

    def test_a_citation_that_resolves_passes_in_a_record_a_queue_file_and_a_review_item(self) -> None:
        for result in self.resolve_only("Words (woolly-penguin #759; PLAYTEST-16 7), inbox #758 in woolly-penguin.\n"):
            self.assertEqual(result, (0, "", ""))

    def test_a_link_or_a_path_is_no_hit_in_those_folders_but_is_one_in_a_skill(self) -> None:
        text = "See [it](../playtests/2026-10-17-woolly-penguin.md) and docs/playtests/2026-10-17-woolly-penguin.md.\n"
        for result in self.resolve_only(text):
            self.assertEqual(result, (0, "", ""))
        self.skill(text)
        self.assertEqual(self.run_check(".claude/skills/demo/SKILL.md")[0], 1)

    def test_a_bare_name_or_a_hyphenated_word_is_prose_there(self) -> None:
        # A record is free prose: `(mid-map)` and a queue entry's name are no citation, and a bare name for a
        # file of several statements is no resolution failure.
        for result in self.resolve_only(
            "Prose (mid-map), (woolly-penguin), (PLAYTEST-16), (a-queue-entry, task-06).\n"
        ):
            self.assertEqual(result, (0, "", ""))

    def test_a_name_that_shortens_a_record_name_is_flagged_there(self) -> None:
        for code, out, _ in self.resolve_only("The record (polite-marten-brisk) is meant, as is (polite).\n"):
            self.assertEqual(code, 1)
            self.assertNotIn("(polite)", out)
        self.write("docs/decisions/2026-12-02-polite-marten-quiet-owl.md", "# Quiet owl\n")
        for code, out, _ in self.resolve_only("The record (polite-marten) and (polite-marten-quiet).\n"):
            self.assertEqual(code, 1)
            self.assertIn("(polite-marten-quiet) names no file", out)

    def test_a_plain_number_for_a_file_of_notes_is_flagged_there(self) -> None:
        for code, out, _ in self.resolve_only("Words (woolly-penguin 759).\n"):
            self.assertEqual(code, 1)
            self.assertIn("cite the note as #N", out)

    def test_a_date_in_an_inbox_citation_is_flagged_there(self) -> None:
        for code, out, _ in self.resolve_only("Words (inbox #758 in 2017-10-17-woolly-penguin).\n"):
            self.assertEqual(code, 1)
            self.assertIn("names no file", out)

    def test_a_playtest_is_not_read(self) -> None:
        self.write("docs/playtests/2026-12-03-demo.md", "# Demo\n\nWords (no-such-name 3).\n")
        self.assertEqual(self.run_check("docs/playtests/2026-12-03-demo.md"), (0, "", ""))
        self.assertEqual(self.run_check()[0], 0)

    def test_a_missing_file_or_one_outside_the_repository_is_a_clean_error(self) -> None:
        code, _, err = self.run_check("CLAUDE.md")
        self.assertEqual(code, 2)
        self.assertIn("no such file: CLAUDE.md", err)
        with tempfile.NamedTemporaryFile(suffix=".md") as outside:
            code, _, err = self.run_check(outside.name)
        self.assertEqual(code, 2)
        self.assertIn("not in the repository", err)
        self.assertNotIn("Traceback", err)


class LintRunsTheCheckTests(unittest.TestCase):
    """`tools/lint.sh` runs the check: on a skill it is given, on every skill when given a playtest."""

    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        (self.root / "tools").mkdir()
        for name in (
            "lint.sh",
            "check_citations.py",
            "check_test_paths.py",
            "check_doc_paths.py",
            "check_queue_layout.py",
            "queue.sh",
        ):
            shutil.copy2(TOOLS / name, self.root / "tools" / name)
        shutil.copytree(TOOLS / "names", self.root / "tools/names")
        for name, text in {
            "docs/playtests/2026-10-17-woolly-penguin.md": "# Woolly penguin\n\n## #759\n\n## #760\n",
            ".claude/skills/good/SKILL.md": "A rule (woolly-penguin #759).\n",
            ".claude/skills/bad/SKILL.md": "A rule (woolly-penguin #999).\n",
        }.items():
            path = self.root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")

    def lint(self, *args: str, env: dict[str, str] | None = None) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            ["bash", str(self.root / "tools/lint.sh"), *args],
            cwd=self.root,
            env=env,
            capture_output=True,
            text=True,
            check=False,
        )

    def test_a_skill_it_is_given_is_checked(self) -> None:
        self.assertEqual(self.lint(".claude/skills/good/SKILL.md").returncode, 0)
        result = self.lint(".claude/skills/bad/SKILL.md")
        self.assertEqual(result.returncode, 1)
        self.assertIn(".claude/skills/bad/SKILL.md:1: (woolly-penguin #999)", result.stdout)

    def test_a_playtest_it_is_given_checks_every_skill(self) -> None:
        result = self.lint("docs/playtests/2026-10-17-woolly-penguin.md")
        self.assertEqual(result.returncode, 1)
        self.assertIn(".claude/skills/bad/SKILL.md:1:", result.stdout)

    def test_a_queue_file_and_a_review_item_it_is_given_are_checked(self) -> None:
        for name in ("docs/todo/2026-12-01-demo/README.md", "docs/review/demo.md"):
            path = self.root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("A cite (woolly-penguin #999).\n", encoding="utf-8")
            result = self.lint(name)
            self.assertEqual(result.returncode, 1)
            self.assertIn(f"{name}:1: (woolly-penguin #999)", result.stdout)

    def test_a_missing_python3_is_a_hit_not_a_skip(self) -> None:
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        for directory in os.environ.get("PATH", "").split(os.pathsep):
            if not directory or not Path(directory).is_dir():
                continue
            for tool in Path(directory).iterdir():
                if tool.name.startswith("python") or os.path.lexists(bin_dir / tool.name):
                    continue
                (bin_dir / tool.name).symlink_to(tool)
        result = self.lint(".claude/skills/good/SKILL.md", env={"PATH": str(bin_dir)})
        self.assertEqual(result.returncode, 1)
        self.assertIn("python3 is needed to check the citations", result.stderr)


if __name__ == "__main__":
    unittest.main()
