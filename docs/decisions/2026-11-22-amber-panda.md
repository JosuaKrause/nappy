# amber-panda — Retire tools/inbox.py ask · 2026-12-02

**What it was.** `tools/inbox.py ask` posted a question as a comment on a note's issue (dotted-quail 1). The
board-first rule (polite-otter, inbox #1639 in gentle-penguin) sent every question about a note to the
board and left the subcommand in place, unused, with its tests, as a change to the tool was code and
outside that change.

**What changed.** The subcommand is gone: `cmd_ask`, its parser entry and help, its dispatch, the
docstring's usage line and the epilog example. `capture`, `append` and `correct` still refuse text
holding a mark line. The write guard's comment and denial message list the tool's remaining writes
(`capture`, `append`, `correct`, `close --pr`, `reopen --pr`). Its `ask` cases in `tools/test_inbox.py`
are removed (the role-refusal cases run through `capture`, whose wrapper and role tests already
cover the posting), as is the guard's "tools/inbox.py ask -> allow" case in `tools/test_rules_hooks.sh`.
The inbox skill no longer tells an append's marker from "a question asked with `ask`" (it says the
agent's other comments on the issue) and loses the sentence that no rule asks through `ask`; the using-tools row
loses its `ask` item.

**What was not taken.** Keeping `ask` for a question on an issue the player opened was not done: the
player's words send that follow-up to the board too (inbox #1639 in gentle-penguin).

**What stays.** The Codex adapter and its asides are frozen (`CLAUDE.md`, "Codex integration is
frozen"); `tools/codex-hooks.py` and `.agents/` are untouched.
