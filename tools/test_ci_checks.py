#!/usr/bin/env python3
"""Unit tests for CI's pull request checks, `tools/ci_*.py`, and what they share in `tools/lib_ci.py`.

Each check is a pure function from the pull request's changed files, its description and whatever
else it reads to a list of failures, so almost every case here is a fixture and a call. The one
place the shape of real input matters -- `git diff --raw -z` -- is exercised against a throwaway
repository, since a parser tested only against strings written by the same hand proves nothing
about git.
"""

from __future__ import annotations

import contextlib
import io
import json
import subprocess
import sys
import tempfile
import unittest
from datetime import datetime
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))

import ci_classify
import ci_code_pr_queue
import ci_fable_only
import ci_model_items
import ci_no_handoff
import ci_pr_questions
import ci_queue_update
import ci_telemetry_kinds
import ci_transcription
import lib_ci
from lib_ci import Change

ZERO = "0" * 40


def added(path: str, blob: str = "a" * 40) -> Change:
    return Change(status="A", path=path, old_blob=ZERO, new_blob=blob)


def modified(path: str) -> Change:
    return Change(status="M", path=path, old_blob="b" * 40, new_blob="c" * 40)


def deleted(path: str, blob: str = "d" * 40) -> Change:
    return Change(status="D", path=path, old_blob=blob, new_blob=ZERO)


def git(repo: Path, *args: str) -> str:
    return subprocess.run(
        ["git", "-c", "user.name=t", "-c", "user.email=t@example.com", *args],
        cwd=repo,
        capture_output=True,
        text=True,
        check=True,
    ).stdout


class ChangedFilesTests(unittest.TestCase):
    def test_a_real_diff_splits_a_rename_and_runs_from_where_the_branch_started(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            repo = Path(temporary)
            git(repo, "init", "-q", "-b", "main")
            (repo / "keep.md").write_text("keep\n")
            (repo / "old name.md").write_text("moved\n")
            (repo / "gone.md").write_text("gone\n")
            git(repo, "add", ".")
            git(repo, "commit", "-q", "-m", "base")
            git(repo, "checkout", "-q", "-b", "work")
            git(repo, "mv", "old name.md", "new name.md")
            (repo / "gone.md").unlink()
            (repo / "keep.md").write_text("kept, changed\n")
            git(repo, "add", "-A")
            git(repo, "commit", "-q", "-m", "work")
            # main moves on after the branch left it; three dots keep that out of the branch's diff.
            git(repo, "checkout", "-q", "main")
            (repo / "later.md").write_text("on main only\n")
            git(repo, "add", ".")
            git(repo, "commit", "-q", "-m", "later")

            changes = lib_ci.changed_files("main", "work", cwd=repo)
            by_path = {change.path: change for change in changes}
            self.assertEqual(sorted(by_path), ["gone.md", "keep.md", "new name.md", "old name.md"])
            self.assertEqual(by_path["new name.md"].status, "A")
            self.assertEqual(by_path["old name.md"].status, "D")
            self.assertEqual(by_path["keep.md"].status, "M")
            # The blob ids are full and say the moved file is the same content on both sides.
            self.assertEqual(by_path["new name.md"].new_blob, by_path["old name.md"].old_blob)
            self.assertEqual(len(by_path["gone.md"].old_blob), 40)

    def test_an_unexpected_record_is_an_error_rather_than_a_guess(self) -> None:
        with self.assertRaises(lib_ci.CiError):
            lib_ci.parse_raw_diff("not a raw record\0path\0")


class NormalizeTests(unittest.TestCase):
    def test_wrapping_and_quote_markers_are_forgiven(self) -> None:
        note = "currently shadows are oval below objects.\r\nfor most objects the oval spans"
        playtest = '> "currently shadows are oval\n> below objects. for most objects\n>   the oval spans"'
        self.assertIn(lib_ci.normalize(note), lib_ci.normalize(playtest))

    def test_a_changed_word_case_or_mark_is_not(self) -> None:
        note = lib_ci.normalize("the car's roof")
        for playtest in ("the cars roof", "The car's roof", "the car\u2019s roof", "the car's  hood"):
            with self.subTest(playtest=playtest):
                self.assertNotIn(note, lib_ci.normalize(playtest))

    def test_a_nested_quote_in_the_note_matches_the_same_quote_nested_once_more(self) -> None:
        self.assertIn(lib_ci.normalize("> quoted\nmine"), lib_ci.normalize("> > quoted\n> mine"))


class ClassifyTests(unittest.TestCase):
    def flags(self, *paths: str) -> tuple[bool, bool, bool]:
        flags = ci_classify.classify(list(paths))
        return (flags.queue_only, flags.docs_only, flags.touches_code)

    def test_the_queue_folders_alone_are_queue_only_and_docs_only(self) -> None:
        self.assertEqual(
            self.flags("docs/todo/2026-01-01-a-b/x.md", "docs/review/r.md", "docs/playtests/p.md"),
            (True, True, False),
        )

    def test_any_markdown_or_anything_under_docs_is_docs_only(self) -> None:
        self.assertEqual(
            self.flags("CLAUDE.md", ".claude/skills/verify/SKILL.md", "docs/evidence/x/shot.png", "docs/CITY.md"),
            (False, True, False),
        )

    def test_the_files_under_docs_the_game_reads_run_everything(self) -> None:
        # Listed here, not read back from GAME_READS: a loop over the tuple loses its case when the path leaves it.
        paths = ("docs/TELEMETRY.md", "docs/COSTS.md", "docs/.gdignore")
        for path in paths:
            self.assertIn(path, ci_classify.GAME_READS)
        for path in paths:
            with self.subTest(path=path):
                self.assertEqual(self.flags("docs/CITY.md", path), (False, False, False))

    def test_a_gdignore_anywhere_runs_everything(self) -> None:
        for path in ("docs/.gdignore", "docs/evidence/new-shots/.gdignore", ".gdignore"):
            with self.subTest(path=path):
                self.assertEqual(self.flags(path), (False, False, False))
                self.assertEqual(ci_classify.kind(path), "read by the game")

    def test_a_probe_behind_the_gdignore_is_still_docs(self) -> None:
        self.assertEqual(self.flags("docs/evidence/grass-runtime-2026-09-12/runtime_probe.gd"), (False, True, False))

    def test_code_is_never_docs_only_even_as_markdown(self) -> None:
        self.assertEqual(self.flags("docs/CITY.md", "src/notes.md"), (False, False, True))
        self.assertEqual(self.flags("tests/test_x.gd"), (False, False, True))

    def test_anything_else_runs_everything(self) -> None:
        for path in (".github/workflows/ci.yml", "tools/lint.sh", "art/x.svg", "project.godot"):
            with self.subTest(path=path):
                self.assertEqual(self.flags("docs/CITY.md", path), (False, False, False))

    def test_an_empty_diff_runs_everything(self) -> None:
        self.assertEqual(self.flags(), (False, False, False))
        self.assertFalse(ci_classify.classify([]).skips_old_game)

    def test_docs_and_the_new_game_alone_leave_the_old_game_be(self) -> None:
        for paths in (
            ("game/crates/her/src/lib.rs",),
            ("game/Cargo.lock", "tools/game.sh", "tools/lib_game_crates.py", "docs/CITY.md"),
            ("docs/CITY.md",),
        ):
            with self.subTest(paths=paths):
                self.assertTrue(ci_classify.classify(list(paths)).skips_old_game)
        self.assertEqual(self.flags("game/crates/her/src/lib.rs"), (False, False, False))

    def test_anything_the_old_game_may_read_beside_the_new_one_runs_everything(self) -> None:
        for path in ("src/main.gd", "tests/x.md", "tools/test.sh", "game/.gdignore", "docs/COSTS.md", "games/x.rs"):
            with self.subTest(path=path):
                self.assertFalse(ci_classify.classify(["game/Cargo.toml", path]).skips_old_game)

    def test_the_new_games_page_is_tried_where_it_is_built_from_or_tried_by_a_change(self) -> None:
        for path in (
            "game/crates/her/src/lib.rs",
            "game/crates/the-game/page/try.mjs",
            "art/icon_stroller.svg",
            "assets/atlases/membership.json",
            ".github/workflows/ci.yml",
            ".github/actions/new-page/action.yml",
            "tools/game.sh",
            "tools/bake-without-godot/src/pack.rs",
            "tools/page-files.py",
            "tools/ci_classify.py",
            "uv.lock",
        ):
            with self.subTest(path=path):
                self.assertFalse(ci_classify.classify(["docs/CITY.md", path]).skips_new_page)

    def test_documents_and_what_the_page_does_not_read_leave_it_unbuilt(self) -> None:
        for path in (
            "docs/CITY.md",
            "game/README.md",
            "art/illustrated/notes.md",
            "src/main.gd",
            "tests/test_x.gd",
            ".github/workflows/deploy.yml",
            "tools/lint.sh",
            "tools/game.sh.txt",
        ):
            with self.subTest(path=path):
                self.assertTrue(ci_classify.classify([path]).skips_new_page)
        self.assertFalse(ci_classify.classify([]).skips_new_page)

    def test_a_folder_named_like_a_prefix_is_not_inside_it(self) -> None:
        self.assertEqual(self.flags("docs/todo-notes/x.txt"), (False, True, False))
        self.assertEqual(self.flags("srcs/x.gd"), (False, False, False))


TABLE = "\n".join(
    ["| Kind | Written by | Answers |", "| --- | --- | --- |"]
    + [f"| `k{i}` | `x.gd` | a `prose_word` that is not a kind |" for i in "abcdefghijkl"]
)


def written(*extra: str) -> dict[str, str]:
    calls = "\n".join(f'\tTelemetry.note("k{i}", "text")' for i in "abcdefghijkl")
    return {"src/a.gd": calls + "\n" + "\n".join(extra)}


class TelemetryKindsTests(unittest.TestCase):
    def test_equal_sets_pass(self) -> None:
        self.assertEqual(ci_telemetry_kinds.check(written(), TABLE), [])

    def test_a_kind_written_and_undocumented_fails(self) -> None:
        failures = ci_telemetry_kinds.check(written('Telemetry.note("chat", "x")'), TABLE)
        self.assertEqual(len(failures), 1)
        self.assertIn("`chat`", failures[0])

    def test_a_row_nothing_writes_fails(self) -> None:
        failures = ci_telemetry_kinds.check(written(), TABLE + "\n| `stale` | nobody | nothing |")
        self.assertEqual(len(failures), 1)
        self.assertIn("`stale`", failures[0])

    def test_the_shapes_a_call_takes(self) -> None:
        sources = {
            "src/b.gd": "\n".join(
                [
                    'Telemetry.note("calm" if calm else "left", text)',
                    'note("bare", text)',
                    "func note(kind: String, text: String) -> void:",
                    '# Telemetry.note("commented", x)',
                    '_log.note(kind, "not_a_kind")',
                    "Telemetry.note(kind_variable,",
                ]
            )
        }
        self.assertEqual(ci_telemetry_kinds.kinds_written(sources), {"calm", "left", "bare"})

    def test_the_shapes_a_call_on_the_run_trace_takes(self) -> None:
        sources = {
            "src/c.gd": "\n".join(
                [
                    'trace.note("arc", text)',
                    '\t_trace.note("nerve", "spent a nerve")',
                    '_the_trace().note("plan", "finale: %s" % plan)',
                    '_log.note("ending" if over else "nerve", text)',
                    '_note(trace, "roll", "one-shot %s" % id)',
                    '_note("texture", "atlas page loaded")',
                    "static func _note(trace: RunTrace, kind: String, text: String) -> void:",
                    "\t\ttrace.note(kind, text)",
                    "_log.note(_clock, kind, text)",
                    '_add_debug_mode_note("not_a_kind", x)',
                    '# trace.note("commented", x)',
                ]
            )
        }
        self.assertEqual(
            ci_telemetry_kinds.kinds_written(sources), {"arc", "nerve", "plan", "ending", "roll", "texture"}
        )

    def test_a_scan_that_finds_nothing_is_a_failure(self) -> None:
        failures = ci_telemetry_kinds.check({}, "")
        self.assertEqual(len(failures), 2)


class NoHandoffTests(unittest.TestCase):
    def test_an_added_file_named_handoff_fails_in_any_case_and_any_folder(self) -> None:
        for path in ("HANDOFF.md", "docs/handoff-notes.md", "src/city/Handoff_today.txt", "handoffs.md"):
            with self.subTest(path=path):
                failures = ci_no_handoff.check([added(path)])
                self.assertEqual(len(failures), 1)
                self.assertTrue(failures[0].startswith(path))

    def test_a_file_about_handoffs_is_not_a_handoff_file(self) -> None:
        for path in (
            "docs/todo/2026-09-27-leafy-finch/no-handoff-file.md",
            "docs/decisions/2026-10-01-one-handoff-entry-point.md",
            "docs/playtests/2026-10-01-the-handoff-rule.md",
            "tools/ci_no_handoff.py",
            "notes/handoff/today.md",
        ):
            with self.subTest(path=path):
                self.assertEqual(ci_no_handoff.check([added(path)]), [])

    def test_a_rename_to_a_handoff_name_is_an_addition(self) -> None:
        self.assertEqual(len(ci_no_handoff.check([deleted("notes.md"), added("handoff.md")])), 1)

    def test_one_already_on_the_base_is_not_the_pull_requests(self) -> None:
        changes = [modified("docs/decisions/2026-09-09-handoff-rule.md"), deleted("handoff.md")]
        self.assertEqual(ci_no_handoff.check(changes), [])

    def test_other_additions_pass(self) -> None:
        self.assertEqual(ci_no_handoff.check([added("docs/playtests/x.md"), added("hand-off.md")]), [])


ENTRY = "2026-09-27-leafy-finch"
ITEM = f"docs/todo/{ENTRY}/capture.md"
PLAYTESTS = {
    "docs/playtests/2026-09-27-bouncy-heron.md": '> "let\'s drop the capture\n> script, it is not needed"\n',
    "docs/playtests/2026-09-28-snowy-moose.md": "Answering [the review item](../decisions/2026-09-26-M215.md).\n",
}


class QueueUpdateTests(unittest.TestCase):
    def check(self, changes: list[Change], description: str = "", records: tuple[str, ...] = ()) -> list[str]:
        return ci_queue_update.check(changes, set(records), PLAYTESTS, description)

    def test_adding_a_playtest_and_filing_an_entry_passes(self) -> None:
        changes = [added("docs/playtests/2026-09-29-new.md"), added(ITEM), modified(f"docs/todo/{ENTRY}/README.md")]
        self.assertEqual(self.check(changes), [])

    def test_an_existing_playtest_changed_or_deleted_fails(self) -> None:
        for change in (modified("docs/playtests/2026-09-27-bouncy-heron.md"), deleted("docs/playtests/old.md")):
            with self.subTest(status=change.status):
                failures = self.check([change])
                self.assertEqual(len(failures), 1)
                self.assertTrue(failures[0].startswith(change.path))

    def test_a_deleted_item_with_its_entrys_record_on_the_base_passes(self) -> None:
        self.assertEqual(self.check([deleted(ITEM)], records=(f"{ENTRY}.md",)), [])
        self.assertEqual(self.check([deleted(ITEM)], records=(f"{ENTRY}-2.md",)), [])
        self.assertEqual(self.check([deleted(ITEM)], records=(f"{ENTRY}-brisk-heron.md",)), [])

    def test_a_record_of_another_entry_does_not_count(self) -> None:
        self.assertEqual(len(self.check([deleted(ITEM)], records=(f"{ENTRY}-lemur.md", "other.md"))), 1)
        self.assertEqual(len(self.check([deleted(ITEM)], records=(f"{ENTRY}-brisk-heron-x.md",))), 1)

    def test_a_deleted_item_with_nothing_to_account_for_it_fails_naming_it(self) -> None:
        failures = self.check([deleted(ITEM)])
        self.assertEqual(len(failures), 1)
        self.assertTrue(failures[0].startswith(ITEM))
        self.assertIn("Dropped:", failures[0])

    def test_a_drop_quoting_the_player_passes_for_the_file_or_its_folder(self) -> None:
        readme = f"docs/todo/{ENTRY}/README.md"
        for named in (ITEM, f"docs/todo/{ENTRY}/", f"`docs/todo/{ENTRY}`"):
            with self.subTest(named=named):
                description = f'Filing.\n\n- Dropped: {named} — "let\'s drop the capture script, it is not needed"\n'
                changes = [deleted(ITEM)] + ([deleted(readme)] if named != ITEM else [])
                self.assertEqual(self.check(changes, description), [])

    def test_a_drop_whose_words_are_not_in_a_playtest_fails(self) -> None:
        description = f'Dropped: {ITEM} -- "drop the capture tool"'
        failures = self.check([deleted(ITEM)], description)
        self.assertEqual(len(failures), 1)
        self.assertIn("appear in no file", failures[0])

    def test_a_drop_naming_nothing_deleted_or_not_in_the_form_fails(self) -> None:
        self.assertEqual(len(self.check([], f'Dropped: {ITEM} — "it is not needed"')), 1)
        failures = self.check([deleted(ITEM)], f"Dropped: {ITEM} because it is not needed")
        self.assertEqual(len(failures), 2)
        self.assertIn("does not have the form", failures[0])

    def test_an_item_moved_to_another_entry_unchanged_is_not_a_disappearance(self) -> None:
        changes = [deleted(ITEM, blob="e" * 40), added("docs/todo/2026-09-30-other/capture.md", blob="e" * 40)]
        self.assertEqual(self.check(changes), [])

    def test_a_deleted_review_item_needs_a_playtest_naming_it(self) -> None:
        self.assertEqual(self.check([deleted("docs/review/2026-09-26-M215.md")]), [])
        failures = self.check([deleted("docs/review/2026-09-27-leafy-lemur.md")])
        self.assertEqual(len(failures), 1)
        self.assertIn("2026-09-27-leafy-lemur", failures[0])

    def test_the_summary_prints_the_queue_line_of_each_entry_touched(self) -> None:
        changes = [added(ITEM), deleted("docs/todo/2026-09-01-gone/x.md")]
        entries = ci_queue_update.touched_entries(changes)
        self.assertEqual(entries, ["2026-09-01-gone", ENTRY])
        summary = ci_queue_update.queue_summary(entries, [f"now     {ENTRY}  leafy-finch — Issues as the inbox"])
        self.assertIn(f"now     {ENTRY}  leafy-finch", summary)
        self.assertIn("2026-09-01-gone: no longer in the queue", summary)


NOTE_BODY = (
    "currently shadows are oval below objects. for most objects the oval spans the entire visual bounding box.\r\n\r\n"
    "this does not read as shadow."
)
FILED_PLAYTEST = {
    "docs/playtests/2026-09-29-new.md": (
        '## Shadows\n\n> "currently shadows are oval below objects. for most objects the oval spans the\n'
        '> entire visual bounding box.\n>\n> this does not read as shadow."\n\n1. **Shadows.** → x.\n'
    )
}


def note(
    number: int = 423, author: str = "JosuaKrause", labels: tuple[str, ...] = ("inbox",), body: str = NOTE_BODY
) -> ci_transcription.Note:
    return ci_transcription.Note(number=number, author=author, labels=labels, body=body, is_pull_request=False)


class TranscriptionTests(unittest.TestCase):
    def test_the_filed_lines_are_read_once_each_in_order(self) -> None:
        description = (
            "Files two notes.\n\n- Filed from #423\nFiled from #7 (shadows)\nnot Filed from #9\nFiled from #423\n"
        )
        self.assertEqual(ci_transcription.filed_numbers(description), ([423, 7], []))

    def test_a_numbered_list_marker_is_a_list_marker(self) -> None:
        self.assertEqual(ci_transcription.filed_numbers("1. Filed from #12\n2) Filed from #13"), ([12, 13], []))

    def test_a_near_miss_key_fails_loudly_rather_than_filing_nothing(self) -> None:
        for line in (
            "Filed from: #12",
            "filed from #12",
            "Filed from issue #12",
            "- **Filed from** #12",
            "1. Filed from #twelve",
            "> Filed from #12",
        ):
            with self.subTest(line=line):
                numbers, malformed = ci_transcription.filed_numbers(f"Filing.\n\n{line}\n")
                self.assertEqual(numbers, [])
                self.assertEqual(len(malformed), 1)
                self.assertIn("does not have the form Filed from #N", malformed[0])

    def test_prose_that_only_mentions_the_words_is_not_a_near_miss(self) -> None:
        self.assertEqual(ci_transcription.filed_numbers("The notes this filed from the inbox.\n"), ([], []))

    def test_the_players_note_copied_word_for_word_passes(self) -> None:
        self.assertEqual(ci_transcription.check([note()], FILED_PLAYTEST), [])

    def test_a_note_with_a_word_changed_fails_saying_where(self) -> None:
        playtest = {path: text.replace("visual bounding", "visible bounding") for path, text in FILED_PLAYTEST.items()}
        failures = ci_transcription.check([note()], playtest)
        self.assertEqual(len(failures), 1)
        self.assertIn("first 14 of", failures[0])
        self.assertIn("'visual bounding box.", failures[0])

    def test_words_appended_to_a_captured_note_are_checked_like_its_body(self) -> None:
        bot = "nappy-claude-orchestrator[bot]"
        more = "this does not read as shadow. and more"
        marked = f"{ci_transcription.APPEND_MARKER}\n\n{more}"
        comments: list[dict[str, object]] = [
            {"user": {"login": bot}, "body": "Which shadow?"},
            {"user": {"login": bot}, "body": marked},
        ]
        appended = ci_transcription.appended_words(bot, ("inbox", "captured"), comments)
        self.assertEqual(appended, (more,))
        captured = ci_transcription.Note(
            number=423,
            author=bot,
            labels=("inbox", "captured"),
            body=NOTE_BODY,
            is_pull_request=False,
            appended=appended,
        )
        failures = ci_transcription.check([captured], FILED_PLAYTEST)
        self.assertEqual(len(failures), 1)
        self.assertIn("the words appended to it are not in", failures[0])
        playtest = {path: text + "\n> " + more + "\n" for path, text in FILED_PLAYTEST.items()}
        self.assertEqual(ci_transcription.check([captured], playtest), [])

    def test_a_comment_of_the_agents_blocks_alone_adds_no_words_to_check(self) -> None:
        bot = "nappy-claude-orchestrator[bot]"
        agents = f"{ci_transcription.APPEND_MARKER}\n\n### Read as (the agent's interpretation)\n\nread as a bag"
        comments: list[dict[str, object]] = [{"user": {"login": bot}, "body": agents}]
        self.assertEqual(ci_transcription.appended_words(bot, ("inbox", "captured"), comments), ())

    def test_a_marked_comment_counts_only_from_a_capture_identity_on_a_captured_note(self) -> None:
        bot = "nappy-claude-orchestrator[bot]"
        marked = f"{ci_transcription.APPEND_MARKER}\n\nmore words"
        mine: list[dict[str, object]] = [{"user": {"login": bot}, "body": marked}]
        theirs: list[dict[str, object]] = [{"user": {"login": "someone"}, "body": marked}]
        self.assertEqual(ci_transcription.appended_words("JosuaKrause", ("inbox",), mine), ())
        self.assertEqual(ci_transcription.appended_words(bot, ("inbox",), mine), ())
        self.assertEqual(ci_transcription.appended_words(bot, ("inbox", "captured"), theirs), ())

    def test_main_fetches_comments_only_for_captured_notes_and_checks_their_appended_words(self) -> None:
        bot = "nappy-claude-orchestrator[bot]"
        more = "and more words about the bag"
        calls: list[str] = []

        def issue(number: int, author: str, labels: list[str]) -> dict[str, object]:
            return {
                "user": {"login": author},
                "labels": [{"name": name} for name in labels],
                "body": NOTE_BODY,
                "number": number,
            }

        issues = {1: issue(1, bot, ["inbox", "captured"]), 2: issue(2, "JosuaKrause", ["inbox"])}

        def gh_api(endpoint: str) -> dict[str, object]:
            calls.append(endpoint)
            return issues[int(endpoint.rsplit("/", 1)[1])]

        def gh_api_list(endpoint: str) -> list[dict[str, object]]:
            calls.append(endpoint)
            return [{"user": {"login": bot}, "body": f"{ci_transcription.APPEND_MARKER}\n\n{more}"}]

        patches = (
            mock.patch.object(lib_ci, "default_repo", return_value="o/r"),
            mock.patch.object(lib_ci, "pr_description", return_value="Filed from #1\nFiled from #2\n"),
            mock.patch.object(lib_ci, "changed_files", return_value=[]),
            mock.patch.object(lib_ci, "gh_api", side_effect=gh_api),
            mock.patch.object(lib_ci, "gh_api_list", side_effect=gh_api_list),
            mock.patch.object(ci_transcription, "added_playtests", return_value=dict(FILED_PLAYTEST)),
        )
        out, err = io.StringIO(), io.StringIO()
        with contextlib.ExitStack() as stack:
            for patch in patches:
                stack.enter_context(patch)
            stack.enter_context(contextlib.redirect_stdout(out))
            stack.enter_context(contextlib.redirect_stderr(err))
            code = ci_transcription.main(["--pr", "9"])
        self.assertEqual(calls.count("repos/o/r/issues/1/comments"), 1)
        self.assertNotIn("repos/o/r/issues/2/comments", calls)
        self.assertEqual(code, 1)
        text = out.getvalue() + err.getvalue()
        self.assertIn("#1: the words appended to it are not in", text)
        self.assertNotIn("#2:", text)

    def test_a_note_in_no_added_playtest_fails(self) -> None:
        self.assertIn("adds no file", ci_transcription.check([note()], {})[0])

    def test_a_note_anyone_else_opened_fails_whatever_its_labels(self) -> None:
        failures = ci_transcription.check([note(author="someone", labels=("inbox", "captured"))], FILED_PLAYTEST)
        self.assertEqual(len(failures), 1)
        self.assertIn("never filed", failures[0])

    def test_a_captured_note_counts_only_with_the_label(self) -> None:
        for bot in ci_transcription.CAPTURE_BOTS:
            with self.subTest(bot=bot):
                self.assertEqual(
                    ci_transcription.check([note(author=bot, labels=("inbox", "captured"))], FILED_PLAYTEST), []
                )
                failures = ci_transcription.check([note(author=bot)], FILED_PLAYTEST)
                self.assertIn("without the `captured` label", failures[0])

    def test_another_bot_with_the_label_is_not_the_capture_script(self) -> None:
        failures = ci_transcription.check(
            [note(author="nappy-claude-coder[bot]", labels=("captured",))], FILED_PLAYTEST
        )
        self.assertEqual(len(failures), 1)

    def test_a_note_without_the_inbox_label_fails_whoever_opened_it(self) -> None:
        for author, labels in (
            ("JosuaKrause", ()),
            ("JosuaKrause", ("queue_next",)),
            ("nappy-claude-orchestrator[bot]", ("captured",)),
        ):
            with self.subTest(author=author, labels=labels):
                failures = ci_transcription.check([note(author=author, labels=labels)], FILED_PLAYTEST)
                self.assertEqual(len(failures), 1)
                self.assertIn("not labelled `inbox`", failures[0])

    def test_a_pull_request_or_an_empty_note_fails(self) -> None:
        pull = ci_transcription.Note(number=5, author="JosuaKrause", labels=(), body="x", is_pull_request=True)
        self.assertIn("a pull request", ci_transcription.check([pull], FILED_PLAYTEST)[0])
        self.assertIn("no body", ci_transcription.check([note(body=" \r\n")], FILED_PLAYTEST)[0])

    def test_only_a_playtest_file_the_pull_request_adds_is_read_from_the_head_not_the_checkout(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            repo = Path(folder)
            git(repo, "init", "-q", "-b", "main")
            (repo / "docs" / "playtests").mkdir(parents=True)
            (repo / "docs" / "playtests" / "old.md").write_text("an old playtest", encoding="utf-8")
            git(repo, "add", "-A")
            git(repo, "commit", "-q", "-m", "base")
            git(repo, "checkout", "-q", "-b", "branch")
            (repo / "docs" / "playtests" / "old.md").write_text("an old playtest, appended to", encoding="utf-8")
            (repo / "docs" / "playtests" / "new.md").write_text("a new playtest", encoding="utf-8")
            (repo / "docs" / "other.md").write_text("not a playtest", encoding="utf-8")
            git(repo, "add", "-A")
            git(repo, "commit", "-q", "-m", "branch")
            git(repo, "checkout", "-q", "main")  # the checkout is the base: the head's files are not on disk
            changes = lib_ci.changed_files("main", "branch", cwd=repo)
            self.assertEqual(
                ci_transcription.added_playtests(changes, repo), {"docs/playtests/new.md": "a new playtest"}
            )

    def test_the_playtests_are_read_at_the_head_whatever_is_checked_out(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            repo = Path(folder)
            git(repo, "init", "-q", "-b", "main")
            (repo / "docs" / "playtests").mkdir(parents=True)
            (repo / "docs" / "playtests" / "old.md").write_text("an old playtest", encoding="utf-8")
            (repo / "docs" / "playtests" / "notes.txt").write_text("not markdown", encoding="utf-8")
            git(repo, "add", "-A")
            git(repo, "commit", "-q", "-m", "base")
            git(repo, "checkout", "-q", "-b", "branch")
            (repo / "docs" / "playtests" / "new.md").write_text("a new playtest", encoding="utf-8")
            git(repo, "add", "-A")
            git(repo, "commit", "-q", "-m", "branch")
            git(repo, "checkout", "-q", "main")
            self.assertEqual(
                lib_ci.playtest_texts("branch", cwd=repo),
                {"docs/playtests/new.md": "a new playtest", "docs/playtests/old.md": "an old playtest"},
            )
            self.assertEqual(lib_ci.playtest_texts("HEAD", cwd=repo), {"docs/playtests/old.md": "an old playtest"})

    def test_the_api_shape_is_read_whatever_the_state(self) -> None:
        data: dict[str, object] = {
            "user": {"login": "JosuaKrause", "type": "User"},
            "labels": [{"name": "inbox"}, {"name": "queue_next"}],
            "body": None,
            "state": "closed",
        }
        read = ci_transcription.note_from_api(423, data)
        self.assertEqual(
            (read.author, read.labels, read.body, read.is_pull_request),
            ("JosuaKrause", ("inbox", "queue_next"), "", False),
        )


class GhApiListTests(unittest.TestCase):
    """`lib_ci.gh_api_list` reads every page: a short page ends it, a full one is followed by another."""

    def pages(self, sizes: list[int]) -> tuple[list[dict[str, object]], list[str]]:
        urls: list[str] = []

        def fake_run(args: list[str], **_: object) -> subprocess.CompletedProcess[str]:
            urls.append(args[2])
            page = int(args[2].rsplit("page=", 1)[1])
            items = [{"n": page, "i": i} for i in range(sizes[page - 1])]
            return subprocess.CompletedProcess(args, 0, json.dumps(items), "")

        with mock.patch.object(subprocess, "run", side_effect=fake_run):
            return lib_ci.gh_api_list("repos/o/r/issues/1/comments"), urls

    def test_a_short_page_ends_it(self) -> None:
        items, urls = self.pages([100, 3])
        self.assertEqual(len(items), 103)
        self.assertEqual(len(urls), 2)
        self.assertTrue(urls[0].endswith("?per_page=100&page=1"))

    def test_an_exact_page_is_followed_by_an_empty_one(self) -> None:
        items, urls = self.pages([100, 0])
        self.assertEqual((len(items), len(urls)), (100, 2))

    def test_an_error_or_a_non_list_is_a_ci_error(self) -> None:
        failed = subprocess.CompletedProcess([], 1, "", "boom")
        with mock.patch.object(subprocess, "run", return_value=failed), self.assertRaises(lib_ci.CiError):
            lib_ci.gh_api_list("x")
        not_list = subprocess.CompletedProcess([], 0, "{}", "")
        with mock.patch.object(subprocess, "run", return_value=not_list), self.assertRaises(lib_ci.CiError):
            lib_ci.gh_api_list("x")


class CodePrQueueTests(unittest.TestCase):
    CODE = modified("src/city/city.gd")

    def test_a_pr_without_code_passes_with_nothing_to_owe(self) -> None:
        self.assertEqual(ci_code_pr_queue.check([modified("docs/CITY.md"), modified("tools/lint.sh")], "")[0], [])

    def test_code_with_its_item_resolved_and_its_record_filed_passes(self) -> None:
        for todo in (deleted(f"docs/todo/{ENTRY}/capture.md"), modified(f"docs/todo/{ENTRY}/capture.md")):
            for record in (added(f"docs/decisions/{ENTRY}.md"), modified(f"docs/decisions/{ENTRY}.md")):
                with self.subTest(todo=todo.status, record=record.status):
                    self.assertEqual(ci_code_pr_queue.check([self.CODE, todo, record], "")[0], [])

    def test_code_missing_either_half_fails_naming_what_is_missing(self) -> None:
        record = added(f"docs/decisions/{ENTRY}.md")
        item = deleted(f"docs/todo/{ENTRY}/capture.md")
        cases = (
            ([self.CODE], ("deletes or rewrites no file", "adds or changes no file")),
            ([self.CODE, record], ("deletes or rewrites no file",)),
            ([self.CODE, item], ("adds or changes no file",)),
            # Filing a new item, or deleting a record, is not what the rule asks for.
            (
                [modified("tests/test_x.gd"), added(f"docs/todo/{ENTRY}/new.md"), deleted("docs/decisions/x.md")],
                ("deletes or rewrites no file", "adds or changes no file"),
            ),
        )
        for changes, expected in cases:
            with self.subTest(changes=[change.path for change in changes]):
                failures, _ = ci_code_pr_queue.check(changes, "")
                self.assertEqual(len(failures), 1)
                for words in expected:
                    self.assertIn(words, failures[0])

    def test_the_escape_line_passes_and_carries_its_reason(self) -> None:
        failures, passed = ci_code_pr_queue.check([self.CODE], "Fixes CI.\r\n\r\n- No queue item: a CI repair\r\n")
        self.assertEqual(failures, [])
        self.assertIn("a CI repair", passed)

    def test_an_escape_with_no_reason_or_mid_sentence_does_not_count(self) -> None:
        for description in (
            "No queue item:",
            "No queue item:   ",
            "There is No queue item: here",
            "No queue item: <reason>",
            "No queue item: `<why>`",
        ):
            with self.subTest(description=description):
                self.assertEqual(len(ci_code_pr_queue.check([self.CODE], description)[0]), 1)


FENCED = "\n".join(
    [
        "Explaining the lines, not writing them:",
        "",
        "```",
        "No queue item: a reason shown as an example",
        "Filed from #12",
        f'Dropped: {ITEM} — "let\'s drop the capture script, it is not needed"',
        "```",
        "",
        "~~~~markdown",
        "Filed from #13",
        "~~~",
        "Filed from #14 is still inside: a shorter fence does not close a longer one",
        "~~~~",
        "",
    ]
)


class FencedDescriptionTests(unittest.TestCase):
    def test_without_fences_blanks_each_block_and_keeps_the_line_count(self) -> None:
        stripped = lib_ci.without_fences(FENCED)
        self.assertEqual(stripped.count("\n"), FENCED.count("\n"))
        self.assertIn("Explaining the lines", stripped)
        for text in ("No queue item", "Filed from", "Dropped:", "```", "~~~"):
            self.assertNotIn(text, stripped)

    def test_an_unclosed_fence_runs_to_the_end(self) -> None:
        self.assertEqual(lib_ci.without_fences("a\n```\nFiled from #1\n").strip(), "a")

    def test_no_check_matches_a_line_inside_a_fence(self) -> None:
        self.assertEqual(ci_transcription.filed_numbers(FENCED), ([], []))
        self.assertEqual(ci_queue_update.parse_dropped(FENCED), ([], []))
        self.assertIsNone(ci_code_pr_queue.escape_reason(FENCED))
        self.assertEqual(len(ci_code_pr_queue.check([modified("src/x.gd")], FENCED)[0]), 1)

    def test_the_same_line_outside_a_fence_still_counts(self) -> None:
        description = FENCED + "Filed from #15\nNo queue item: a CI repair\n"
        self.assertEqual(ci_transcription.filed_numbers(description), ([15], []))
        self.assertEqual(ci_code_pr_queue.escape_reason(description), "a CI repair")


class PrQuestionsTests(unittest.TestCase):
    ASKED = ci_pr_questions.questions(ci_pr_questions.QUESTIONS_FILE.read_text(encoding="utf-8"))
    CODE = modified("src/city/city.gd")

    def run_check(self, description: str, changes: list[Change] | None = None) -> tuple[list[str], str]:
        pull = ci_pr_questions.PullRequest(description=description, opened=None)
        return ci_pr_questions.check(changes if changes is not None else [self.CODE], pull, self.ASKED, None)

    def numbered(self, form: str = "{n}. the answer to {n}", count: int | None = None) -> str:
        return "\n".join(form.format(n=number) for number in range(1, (count or len(self.ASKED)) + 1))

    def answered(self, heading: str = "## Architecture questions", count: int | None = None) -> str:
        return f"Summary.\n\n{heading}\n\n{self.numbered(count=count)}\n\n## Verification\n\nran it\n"

    def test_the_questions_are_read_from_the_one_file_that_words_them(self) -> None:
        self.assertGreaterEqual(len(self.ASKED), 7)
        self.assertTrue(self.ASKED[0].startswith("Which layer does each new or changed piece belong to"))
        # A question wrapped over two lines in the file is one question.
        self.assertTrue(any(question.endswith("is named and justified.") for question in self.ASKED))

    def test_out_of_order_or_missing_questions_are_an_error(self) -> None:
        with self.assertRaises(lib_ci.CiError):
            ci_pr_questions.questions("## The questions\n\n1. one\n3. three\n")
        with self.assertRaises(lib_ci.CiError):
            ci_pr_questions.questions("## Something else\n\n1. one\n")

    def test_a_pr_outside_the_code_answers_nothing(self) -> None:
        failures, passed = self.run_check("", [modified("docs/CITY.md"), modified(".github/workflows/ci.yml")])
        self.assertEqual(failures, [])
        self.assertIn("nothing under src/, tests/, tools/ or game/", passed)

    def test_tools_tests_and_the_new_game_are_in_scope_as_well_as_src(self) -> None:
        for path in ("tools/lint.sh", "tests/test_x.gd", "src/main.gd", "game/crates/her/src/lib.rs"):
            with self.subTest(path=path):
                self.assertNotEqual(self.run_check("", [modified(path)])[0], [])

    def test_every_question_answered_passes_at_any_heading_level(self) -> None:
        for heading in ("## Architecture questions", "### Architecture questions", "# architecture questions ##"):
            with self.subTest(heading=heading):
                self.assertEqual(self.run_check(self.answered(heading=heading))[0], [])

    def test_the_numbering_forms_an_answer_may_take(self) -> None:
        for form in ("{n}. yes", "{n}) yes", "**{n}.** yes", "- {n}. yes", "Q{n}: yes", "**Q{n}** yes"):
            with self.subTest(form=form):
                self.assertEqual(self.run_check("## Architecture questions\n" + self.numbered(form))[0], [])

    def test_an_indented_numbered_sub_list_is_not_a_set_of_answers(self) -> None:
        nested = "## Architecture questions\n1. a\n2. b\n" + "\n".join(f"    {n}. {n}" for n in range(3, 8)) + "\n"
        failures, _ = self.run_check(nested)
        self.assertEqual(len(failures), 5)
        self.assertIn("question 3 has no answer", failures[0])
        three = "## Architecture questions\n1. a\n2. b\n" + "\n".join(f"   {n}. {n}" for n in range(3, 8)) + "\n"
        self.assertEqual(len(self.run_check(three)[0]), 5)
        # A nested `1.` is part of answer 1, not a second answer 1.
        merged = ci_pr_questions.answers("1. first\n    1. inner\n2. second\n")
        self.assertEqual(merged, {1: " first 1. inner", 2: " second"})

    def test_no_heading_fails_naming_the_heading_and_the_one_line_form(self) -> None:
        failures, _ = self.run_check("1. a\n2. b\n")
        self.assertEqual(len(failures), 1)
        self.assertIn("## Architecture questions", failures[0])
        self.assertIn("No new piece or dependency:", failures[0])
        self.assertIn("src/city/city.gd", failures[0])

    def test_a_missing_answer_fails_naming_its_question(self) -> None:
        failures, _ = self.run_check(self.answered(count=len(self.ASKED) - 1))
        self.assertEqual(len(failures), 1)
        self.assertIn(f"question {len(self.ASKED)} has no answer", failures[0])
        self.assertIn(self.ASKED[-1], failures[0])

    def test_answers_under_a_later_heading_are_not_under_this_one(self) -> None:
        later = "\n".join(f"{number}. ran" for number in range(2, len(self.ASKED) + 1))
        failures, _ = self.run_check(f"## Architecture questions\n\n1. yes\n\n## Verification\n\n{later}\n")
        self.assertEqual(len(failures), len(self.ASKED) - 1)

    def test_a_deeper_heading_stays_inside_the_section(self) -> None:
        body = f"## Architecture questions\n\n### For the new piece\n\n{self.numbered()}\n"
        self.assertEqual(self.run_check(body)[0], [])

    def test_a_question_restated_but_not_answered_fails(self) -> None:
        lines = "\n".join(f"{number}. **{question}**" for number, question in enumerate(self.ASKED, start=1))
        failures, _ = self.run_check("## Architecture questions\n" + lines)
        self.assertEqual(len(failures), len(self.ASKED))
        self.assertIn("restated but not answered", failures[0])

    def test_a_question_restated_then_answered_on_the_next_line_passes(self) -> None:
        lines = "\n".join(f"{number}. *{question}*\n   It is." for number, question in enumerate(self.ASKED, start=1))
        self.assertEqual(self.run_check("## Architecture questions\n" + lines)[0], [])

    def test_a_placeholder_answer_fails(self) -> None:
        failures, _ = self.run_check("## Architecture questions\n" + self.numbered("{n}. <answer>"))
        self.assertEqual(len(failures), len(self.ASKED))

    def test_the_one_line_form_passes_and_carries_its_reason(self) -> None:
        failures, passed = self.run_check(
            "## Architecture questions\n\n- No new piece or dependency: a bound fixed inside CarStrategy\n"
        )
        self.assertEqual(failures, [])
        self.assertIn("a bound fixed inside CarStrategy", passed)

    def test_the_one_line_form_with_a_placeholder_or_outside_the_section_does_not_count(self) -> None:
        for description in (
            "## Architecture questions\n\nNo new piece or dependency: <what the change is>\n",
            "No new piece or dependency: a fix\n\n## Architecture questions\n",
            "## Architecture questions\n\n```\nNo new piece or dependency: a fix\n```\n",
        ):
            with self.subTest(description=description):
                self.assertNotEqual(self.run_check(description)[0], [])

    def test_answers_inside_a_code_fence_do_not_count(self) -> None:
        body = f"## Architecture questions\n\n```\n{self.numbered()}\n```\n"
        self.assertEqual(len(self.run_check(body)[0]), len(self.ASKED))

    def test_a_pull_request_opened_before_the_check_arrived_is_exempt(self) -> None:
        moment = datetime.fromisoformat
        arrived = moment("2026-11-01T12:00:00+00:00")
        before = ci_pr_questions.PullRequest("", moment("2026-10-31T12:00:00Z"))
        after = ci_pr_questions.PullRequest("", moment("2026-11-02T12:00:00Z"))
        failures, passed = ci_pr_questions.check([self.CODE], before, self.ASKED, arrived)
        self.assertEqual(failures, [])
        self.assertIn("opened before", passed)
        self.assertNotEqual(ci_pr_questions.check([self.CODE], after, self.ASKED, arrived)[0], [])
        # Not on the base yet: the pull request that brings the check answers it too.
        self.assertNotEqual(ci_pr_questions.check([self.CODE], before, self.ASKED, None)[0], [])

    def test_arrival_is_the_first_parent_commit_on_the_base_that_added_the_check(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            repo = Path(temporary)
            git(repo, "init", "-q", "-b", "main")
            (repo / "a.md").write_text("a\n")
            git(repo, "add", ".")
            git(repo, "commit", "-q", "-m", "base")
            self.assertIsNone(ci_pr_questions.arrival("main", cwd=repo))
            (repo / "tools").mkdir()
            (repo / ci_pr_questions.SELF).write_text("x\n")
            git(repo, "add", ".")
            git(repo, "commit", "-q", "-m", "the check")
            (repo / ci_pr_questions.SELF).write_text("y\n")
            git(repo, "commit", "-q", "-am", "the check changed")
            added_at = git(repo, "log", "-1", "--format=%cI", "HEAD~1").strip()
            self.assertEqual(ci_pr_questions.arrival("main", cwd=repo), datetime.fromisoformat(added_at))


class FableOnlyTests(unittest.TestCase):
    RECORD = added(f"docs/decisions/{ENTRY}.md")

    def test_the_line_counts_only_in_the_opening_block_and_only_as_true(self) -> None:
        for readme in (
            "priority: now\nfable-only: true\n\n# leafy-finch\n",
            "priority: now\nafter: 2026-09-09-M100\nupnext: true\nfable-only:  true \r\n\r\n# leafy-finch\r\n",
        ):
            with self.subTest(readme=readme):
                self.assertTrue(ci_fable_only.says_fable_only(readme))
        for readme in (
            "",
            "priority: now\n\n# leafy-finch\n",
            "priority: now\nfable-only: yes\n\n# leafy-finch\n",
            "priority: now\n\n# leafy-finch\n\nfable-only: true\n",
            "priority: now\n\nfable-only: true\n",
            "# leafy-finch\nfable-only: true\n",
        ):
            with self.subTest(readme=readme):
                self.assertFalse(ci_fable_only.says_fable_only(readme))

    def test_an_added_record_names_the_entry_it_builds_and_a_changed_one_does_not(self) -> None:
        for name in (f"{ENTRY}.md", f"{ENTRY}-2.md", f"{ENTRY}-brisk-heron.md"):
            with self.subTest(name=name):
                change = added(f"docs/decisions/{name}")
                self.assertEqual(ci_fable_only.built_entries([change]), {ENTRY: change.path})
                self.assertEqual(ci_fable_only.built_entries([modified(f"docs/decisions/{name}")]), {})
        milestone = added("docs/decisions/2026-09-26-M210.md")
        self.assertEqual(ci_fable_only.built_entries([milestone]), {"2026-09-26-M210": milestone.path})

    def test_a_pull_request_closing_an_entry_by_adding_its_record_builds_it_too(self) -> None:
        # The entry's folder goes in the same commit as the record that closes it.
        changes = [deleted(f"docs/todo/{ENTRY}/README.md"), deleted(f"docs/todo/{ENTRY}/last.md"), self.RECORD]
        self.assertEqual(ci_fable_only.built_entries(changes), {ENTRY: self.RECORD.path})

    def test_an_inbox_filing_builds_nothing_whatever_it_changes(self) -> None:
        # The shape of a real filing: the playtest and the entry's new files are added, the entry's
        # existing records have `inbox #N` rewritten to `inbox #N in <playtest>` (tools/inbox.py cite).
        changes = [
            added("docs/playtests/2026-11-09-merry-badger.md"),
            added(f"docs/todo/{ENTRY}/new.md"),
            modified(f"docs/todo/{ENTRY}/README.md"),
            modified(f"docs/decisions/{ENTRY}-brisk-heron.md"),
            modified(f"docs/decisions/{ENTRY}.md"),
        ]
        self.assertEqual(ci_fable_only.built_entries(changes), {})
        failures, _ = ci_fable_only.check(ci_fable_only.built_entries(changes), {ENTRY}, set())
        self.assertEqual(failures, [])

    def test_a_filing_a_deleted_record_and_a_record_of_no_entry_build_nothing(self) -> None:
        changes = [
            # A filing adds, rewords and drops items, and moves the entry's own lines.
            added(f"docs/todo/{ENTRY}/new.md"),
            modified(f"docs/todo/{ENTRY}/capture.md"),
            deleted(f"docs/todo/{ENTRY}/dropped.md"),
            modified(f"docs/todo/{ENTRY}/README.md"),
            deleted(f"docs/decisions/{ENTRY}.md"),
            added("docs/decisions/how-the-spent-park-was-rebuilt.md"),
            added(f"docs/review/{ENTRY}.md"),
            modified("tools/queue.sh"),
        ]
        self.assertEqual(ci_fable_only.built_entries(changes), {})

    def test_a_fable_only_entry_built_without_the_label_fails_naming_the_record_and_the_entry(self) -> None:
        built = ci_fable_only.built_entries([self.RECORD])
        for labels in (set(), {"bug", "fable"}):
            with self.subTest(labels=labels):
                failures, _ = ci_fable_only.check(built, {ENTRY}, labels)
                self.assertEqual(len(failures), 1)
                self.assertIn(self.RECORD.path, failures[0])
                self.assertIn(f"record of {ENTRY}", failures[0])

    def test_the_label_passes_it_and_an_entry_without_the_line_owes_none(self) -> None:
        built = ci_fable_only.built_entries([self.RECORD])
        failures, passed = ci_fable_only.check(built, {ENTRY}, {"bug", "fable-only"})
        self.assertEqual(failures, [])
        self.assertIn(ENTRY, passed)
        self.assertEqual(ci_fable_only.check(built, set(), set())[0], [])
        self.assertEqual(ci_fable_only.check({}, {ENTRY}, set())[0], [])

    def test_file_at_reads_a_commit_and_answers_none_for_a_missing_file_or_a_folder(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            repo = Path(temporary)
            git(repo, "init", "-q", "-b", "main")
            readme = f"docs/todo/{ENTRY}/README.md"
            (repo / readme).parent.mkdir(parents=True)
            (repo / readme).write_text("priority: now\nfable-only: true\n")
            git(repo, "add", ".")
            git(repo, "commit", "-q", "-m", "base")
            git(repo, "rm", "-q", "-r", f"docs/todo/{ENTRY}")
            git(repo, "commit", "-q", "-m", "the last item built")
            self.assertEqual(lib_ci.file_at("HEAD~1", readme, cwd=repo), "priority: now\nfable-only: true\n")
            self.assertIsNone(lib_ci.file_at("HEAD", readme, cwd=repo))
            self.assertIsNone(lib_ci.file_at("HEAD~1", f"docs/todo/{ENTRY}", cwd=repo))

    def test_pr_labels_are_the_names_read_through_the_api(self) -> None:
        pull = {"body": "", "labels": [{"name": "fable-only", "color": "5319e7"}, {"name": "bug"}]}
        with mock.patch.object(lib_ci, "gh_api", return_value=pull) as api:
            self.assertEqual(lib_ci.pr_labels("o/r", 9), {"fable-only", "bug"})
        api.assert_called_once_with("repos/o/r/pulls/9")
        with mock.patch.object(lib_ci, "gh_api", return_value={"body": ""}), self.assertRaises(lib_ci.CiError):
            lib_ci.pr_labels("o/r", 9)

    def run_main(self, readmes: dict[str, str], labels: set[str], argv: list[str]) -> tuple[int, str, mock.Mock]:
        """Runs the check on a pull request filing ENTRY's record; `readmes` is the entry's README.md by ref."""

        def file_at(ref: str, path: str) -> str | None:
            self.assertEqual(path, f"docs/todo/{ENTRY}/README.md")
            return readmes.get(ref)

        out = io.StringIO()
        with (
            mock.patch.object(lib_ci, "changed_files", return_value=[modified("tools/queue.sh"), self.RECORD]),
            mock.patch.object(lib_ci, "file_at", side_effect=file_at),
            mock.patch.object(lib_ci, "default_repo", return_value="o/r"),
            mock.patch.object(lib_ci, "default_pr", return_value=None),
            mock.patch.object(lib_ci, "pr_labels", return_value=labels) as pr_labels,
            contextlib.redirect_stdout(out),
        ):
            code = ci_fable_only.main(argv)
        return code, out.getvalue(), pr_labels

    def test_the_line_on_either_side_holds_the_pull_request_to_the_label(self) -> None:
        marked = "priority: now\nfable-only: true\n"
        plain = "priority: now\n"
        cases = (
            # The last item built: the folder is gone at the head, and the base still says it.
            {"origin/main": marked},
            # The line dropped by the pull request that builds under it.
            {"origin/main": marked, "HEAD": plain},
            # The line added by the pull request itself.
            {"origin/main": plain, "HEAD": marked},
            {"origin/main": marked, "HEAD": marked},
        )
        for readmes in cases:
            with self.subTest(readmes=readmes):
                code, text, _ = self.run_main(readmes, set(), ["--pr", "9"])
                self.assertEqual(code, 1)
                self.assertIn(f"record of {ENTRY}", text)
                code, _, pr_labels = self.run_main(readmes, {"fable-only"}, ["--pr", "9"])
                self.assertEqual(code, 0)
                pr_labels.assert_called_once_with("o/r", 9)

    def test_an_entry_without_the_line_reads_no_label_and_no_pull_request_carries_none(self) -> None:
        for readmes in ({}, {"origin/main": "priority: now\n", "HEAD": "priority: now\n"}):
            with self.subTest(readmes=readmes):
                code, _, pr_labels = self.run_main(readmes, set(), ["--pr", "9"])
                self.assertEqual(code, 0)
                pr_labels.assert_not_called()
        code, text, pr_labels = self.run_main({"HEAD": "priority: now\nfable-only: true\n"}, {"fable-only"}, [])
        self.assertEqual(code, 1)
        self.assertIn("no pull request given", text)
        pr_labels.assert_not_called()


THIN_ARMS = (
    "the arms of the other guys from the crash on the sidewalk (guy taking photos and the other one)"
    " have weirdly thin arms"
)
STEAM = "the steam coming out of the car wrecks can be a bit faster"
MODEL_ITEM = f"""# The crash

What it is, with "words of nobody's" outside the section.

## What the player said of it

**The people:**
- 2026-12-15: "{THIN_ARMS}" (inbox #2350 in woolly-elk). **Open**.
- 2026-12-15: "yes" · "the steam coming out of the car
  wrecks can be a bit faster" (inbox #2351 in woolly-elk), said of the clip.

## What stays

The "other text" (inbox #1 in quiet-crab).
"""
ANSWERED = f'- "{THIN_ARMS}" (inbox #2350 in woolly-elk): as thick as a walker\'s.\n'
ANSWERED_TOO = f'- "yes" · "{STEAM}" (inbox #2351 in woolly-elk): twice as fast.\n'


class ModelItemsTests(unittest.TestCase):
    def check(
        self, record: str, item: str = MODEL_ITEM, queue: tuple[str, ...] = (), dropped: tuple[str, ...] = ()
    ) -> list[str]:
        return ci_model_items.check({ITEM: item}, queue, [record], lambda path: path in dropped)[0]

    def assert_lost(self, failures: list[str], words: str, reason: str) -> None:
        naming = [failure for failure in failures if f'"{words}"' in failure]
        self.assertEqual(len(naming), 1, failures)
        self.assertTrue(naming[0].startswith(ITEM))
        self.assertIn(reason, naming[0])

    def test_every_sentence_with_something_beside_it_passes(self) -> None:
        section = ci_model_items.sections(MODEL_ITEM, ci_model_items.ITEM_SECTION)
        for record in (
            ANSWERED + ANSWERED_TOO,
            # The section taken over whole, a bullet with its answer behind it.
            section.replace("said of the clip.", "said of the clip. Met: twice as fast."),
            f'- "{THIN_ARMS}" (inbox #2350 in woolly-elk)\n\n  Thicker now.\n'
            f'- "yes", "{STEAM}" (inbox #2351 in woolly-elk)\n  - twice as fast\n',
            f'| "{THIN_ARMS}" | inbox #2350 in woolly-elk | thicker |\n'
            f'| "yes" | inbox #2351 in woolly-elk | in |\n| "{STEAM}" | inbox #2351 in woolly-elk | faster |\n',
            # The citation in front, and one quotation that holds two of the item's.
            f'- inbox #2350 in woolly-elk, met: "{THIN_ARMS}"\n- "yes, {STEAM}" (inbox #2351 in woolly-elk): faster\n',
        ):
            with self.subTest(record=record):
                self.assertEqual(self.check(record), [])

    def test_a_sentence_no_record_holds_fails_naming_it_and_the_item(self) -> None:
        for record in ("", ANSWERED + '- "yes" · "the steam can be faster" (inbox #2351 in woolly-elk): faster\n'):
            with self.subTest(record=record):
                self.assert_lost(self.check(record), STEAM, "holds it")

    def test_a_short_sentence_passes_by_no_accident(self) -> None:
        for accident in (
            "- The eyes are larger, yes, and the steam is faster (inbox #2351 in woolly-elk).\n",
            '- "yes" (inbox #2350 in woolly-elk): another yes\n',
            '- "yesterday" (inbox #2351 in woolly-elk): no yes\n',
        ):
            with self.subTest(accident=accident):
                record = ANSWERED + f'- "{STEAM}" (inbox #2351 in woolly-elk): faster\n' + accident
                failures = self.check(record)
                self.assertEqual(len(failures), 1)
                self.assert_lost(failures, "yes", "is lost")

    def test_a_sentence_with_nothing_beside_it_fails(self) -> None:
        for bare in (
            f'- "yes" · "{STEAM}" (inbox #2351 in woolly-elk)\n',
            f'- 2026-12-15: "yes" · "{STEAM}" (inbox #2351 in woolly-elk).\n',
            f'- "yes" · "{STEAM}" (inbox #2351 in woolly-elk).\n\nA paragraph of its own is beside nothing.\n',
            f'- Of the steam: faster.\n  - "yes" · "{STEAM}" (inbox #2351 in woolly-elk)\n',
            f'| "yes" · "{STEAM}" | inbox #2351 in woolly-elk | |\n',
        ):
            with self.subTest(bare=bare):
                failures = self.check(ANSWERED + bare)
                self.assertEqual(len(failures), 2)
                self.assert_lost(failures, STEAM, "nothing beside it")

    def test_running_text_is_no_answer(self) -> None:
        text = f'The player said "yes" and "{STEAM}" (inbox #2351 in woolly-elk), and it is faster.\n'
        self.assert_lost(self.check(ANSWERED + "\n" + text), STEAM, "running text")

    def test_a_split_items_sentences_stand_in_the_new_ones(self) -> None:
        def item(words: str) -> str:
            return f"# A part\n\n## What the player said of it\n\n- {words}\n"

        arms = item(f'"{THIN_ARMS}" (inbox #2350 in woolly-elk)')
        steam = item(f'"yes" · "{STEAM}" (inbox #2351 in woolly-elk)')
        self.assertEqual(self.check("", queue=(arms, steam)), [])
        self.assertEqual(self.check(ANSWERED_TOO, queue=(arms,)), [])
        self.assertEqual(len(self.check("", queue=(arms,))), 2)
        # What an entry's README says once for several models, and a mention outside such a section.
        shared = steam.replace("said of it", "said of all things of a kind")
        self.assertEqual(self.check("", queue=(arms, shared)), [])
        self.assertEqual(len(self.check("", queue=(arms, steam.replace("What the player said of it", "Context")))), 2)

    def test_an_item_without_the_section_or_with_nothing_in_it_owes_nothing(self) -> None:
        for item in (
            '# A tool\n\n"a quote" (inbox #1 in quiet-crab)\n',
            "# A tool\n\n## What the player said of it\n\nNothing yet.\n",
        ):
            with self.subTest(item=item):
                self.assertEqual(self.check("", item=item), [])

    def test_a_dropped_item_is_accounted_for_by_the_description(self) -> None:
        self.assertEqual(self.check("", dropped=(ITEM,)), [])
        description = f'Dropped: {ITEM} — "let\'s drop the crash"'
        with (
            mock.patch.object(lib_ci, "pr_description", return_value=description) as read,
            mock.patch.object(lib_ci, "playtest_texts", return_value={"p": "> let's drop\n> the crash"}),
        ):
            dropped = ci_model_items.drop_reader(7, "owner/name", "HEAD")
            read.assert_not_called()
            self.assertTrue(dropped(ITEM))
            self.assertFalse(dropped("docs/todo/other/item.md"))
            read.assert_called_once()
        with (
            mock.patch.object(lib_ci, "pr_description", return_value=description),
            mock.patch.object(lib_ci, "playtest_texts", return_value={"p": "words of something else"}),
        ):
            self.assertFalse(ci_model_items.drop_reader(7, "owner/name", "HEAD")(ITEM))
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertFalse(ci_model_items.drop_reader(None, None, "HEAD")(ITEM))

    def test_the_forms_of_a_quotation_and_of_a_citation(self) -> None:
        item = (
            "## What the player said of it\n\n- \u201cthicker arms\u201d (PLAYTEST-02 3)\n"
            '- "the \'guy\' is tall" (woolly-elk 2), "a two-frame walk" (inbox #5, #6 in quiet-crab; calm-owl #7)\n'
            '- "good for now" (tawny-yak). "for now": until the next.\n'
            '- "a floor grate" (the record `docs/decisions/2026-09-24-M100-the-vent.md`)\n'
            '- "no source"\n\n> no more small\n> cars\n'
        )
        found = ci_model_items.sentences(ci_model_items.sections(item, ci_model_items.ITEM_SECTION))
        self.assertEqual(
            [(sentence.words, set(sentence.cited)) for sentence in found],
            [
                ("thicker arms", {"PLAYTEST-02"}),
                ("the 'guy' is tall", {"woolly-elk"}),
                ("a two-frame walk", {"#5", "#6", "quiet-crab", "calm-owl", "#7"}),
                ("good for now", {"tawny-yak"}),
                ("a floor grate", {"M100-the-vent"}),
                ("no source", set()),
                ("no more small cars", set()),
            ],
        )

    def test_a_real_branch_is_read_through_git(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            repo = Path(temporary)
            git(repo, "init", "-q", "-b", "main")
            item = repo / ITEM
            item.parent.mkdir(parents=True)
            item.write_text(MODEL_ITEM)
            git(repo, "add", ".")
            git(repo, "commit", "-q", "-m", "base")
            git(repo, "checkout", "-q", "-b", "work")
            item.unlink()
            record = repo / f"docs/decisions/{ENTRY}.md"
            record.parent.mkdir(parents=True)
            record.write_text(ANSWERED)
            git(repo, "add", "-A")
            git(repo, "commit", "-q", "-m", "work")

            changes = lib_ci.changed_files("main", "work", cwd=repo)
            printed = io.StringIO()
            read_blob = lib_ci.read_blob
            with (
                mock.patch.object(lib_ci, "changed_files", return_value=changes),
                mock.patch.object(lib_ci, "read_blob", side_effect=lambda blob: read_blob(blob, repo)),
                mock.patch.object(lib_ci, "default_pr", return_value=None),
                contextlib.redirect_stdout(printed),
            ):
                self.assertEqual(ci_model_items.main([]), 1)
            self.assertIn(STEAM, printed.getvalue())
            self.assertNotIn(THIN_ARMS, printed.getvalue())


if __name__ == "__main__":
    unittest.main()
