# Lint: the queue's layout

**Asked** (inbox #2106 in azure-stork): "do all four", of which the third is lint for the paperwork findings. **Read as** (the capturing agent's classification, agreed): the second check in its list, "queue layout: an entry README lists only item files that exist, and every item file is listed; an entry with no item files left is deleted; no 'built', 'done' or 'merged' narration under docs/todo", covering 14 of 573 findings (2 fully, 12 partly). Sonnet builds and Sonnet reviews (tooling), under **python-tooling** and **cli-tools**. It follows the item before it in the README's order, since both edit `tools/lint.sh`.

**Search first, and say what exists:** `tools/lint.sh` already checks a checkbox under `docs/todo/`, a name used for two things, a link in `docs/TODO.md` to a missing entry and every band line (`tools/queue.sh --check`), and scans `docs/todo/` for the volatile-fact shapes (a status marker, a ticked box). What it does not check is the three sentences below. The builder reads the lint's own patterns for status words first and adds only the gap.

**What it flags**, the filer's proposal:
1. **A README that names an item file that does not exist.** An item file is a `.md` in the entry's folder beside `README.md`; the README names it in backticks.
2. **An item file the README does not name, in an entry whose README names item files at all.** An entry whose README names none (a single-item entry, a prose entry) passes this half: the builder first measures how many entries under `docs/todo/` list their items, and if the listing is the exception rather than the rule, the half is dropped and the report says so.
3. **A narration of work done** in an entry file: a line opening with a status word (`Built:`, `Done:`, `Merged`), or a sentence that says the work was merged or built in a pull request, a branch name or a PR number. The queue holds open work only (`CLAUDE.md`, "No quest logs outside the decision records").
The classification's "an entry with no item files left is deleted" is not made a check: an entry may be filed with a README and no item files, and an emptied entry cannot be told from one that never had any. The report says so.

**What it lets through:** the words in a future or conditional sense ("to be built", "once it is built", "the audit is built by the item below"), a PR number in a sentence about the player's words, and a past tense inside a quoted player's word (a quote block or a sentence with a citation).

**How a false positive is avoided:** by flagging a status word only in the shapes above (a leading marker, or a "merged/built in #N" or "in PR #N"), never a bare "built" or "done", and by running the check over every entry under `docs/todo/` before turning it on and reporting each hit as real or false.

**Existing violations** are fixed in the same pull request, or listed in the report with the reason each cannot be. Per **orchestrating**, the queue is the orchestrator's: where an entry file needs editing, the builder lists the sentence and its replacement in the report and does not edit it. **It runs from `tools/lint.sh`.**
