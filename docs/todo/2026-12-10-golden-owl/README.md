priority: now
upnext: true

# golden-owl — One mechanism per pull request, the debate for structural designs only, and lint for the paperwork findings · filed 2026-12-10

**The player's words** (inbox #2106 in azure-stork; the playtest file is `docs/playtests/2026-12-10-azure-stork.md`), direct quote: "do all four". They answer the four suggestions that closed a usage analysis of the agents' work from Nov 26 to Dec 11; the playtest file holds the four as shown and the figures behind them.

**Read as** (the capturing agent's reading, kept as it marked it, and the filer's agreement with it): all four are wanted, each as work on how the project is worked on (**orchestrating**, "Work on how the project is worked on goes first"), which is why the entry carries `upnext: true` (inbox #1305 in grassy-trout).
1. One mechanism per pull request and one fresh builder per pull request: a plan with several steps is split into one brief per step before any builder is spawned. Item `one-mechanism-per-pull-request.md`.
2. The two-planner debate (inbox #2051 in curly-lynx) narrowed to structural designs (geometry, placement, contracts); a design of wording, feel or a cue gets one Fable design and one Opus critique, no discussion rounds, then the build. Item `debate-for-structural-designs-only.md`.
3. Lint checks for the paperwork findings a script can catch, from the classification of the Dec 4-10 changes-requested reviews appended to the note (573 findings among 1,390 bullets; a script catches 35 and flags candidates for 51 more). The player did not name the checks; the five below are the classification's list, in its order, one item each (the filer's reading that "lint the paperwork findings" is that list).
4. No change: the harness's 400k autocompact for sub-agents stays, and the context numbers (250k, the size a task is scoped to; 300k, where a resume is refused; 350k, where an agent is reassessed) stay as they are. **Nothing is built for it, and it needs no item file; this sentence is its record, so nobody files it again.**

**What exists today** (searched: `tools/decisions.sh --in all` for `lint`, `one mechanism`, `debate`, the orchestrating skill and its references, `tools/lint.sh`, `tools/check_citations.py`, `tools/queue.sh`).
- **The debate rule** is inbox #2051 in curly-lynx, in **orchestrating**: the rule list's bullet, the model table's first row, its row "A design: always detailed ..." and its `fable-only` row, **pr-review**'s mention of two planners for a rethink that is a design, "A design is made by two planners" (steps 1 to 4, where the files go), and "Proposed, not asked for" ("How the two-planner debate is run"). The records misty-dolphin (the rule) and curly-puffin (the first run) hold its reasons.
- **Sizing** is in `references/writing-a-brief.md`, "Sizing the task": "One mechanism per build: a change that reaches several mechanisms ... is split into pull requests, or into agents on one pull request", and "A plan split across several pull requests is built by a fresh agent per pull request ... not by the agent that wrote the plan". The "or into agents on one pull request" is the gap the first item closes. `.claude/hooks/resume-guard.py` reads the 300k number out of one sentence of that section, and `tools/test_resume_guard.py` fails when the sentence's form changes.
- **`tools/lint.sh`** checks the volatile-fact shapes in the governed docs (AGENTS.md, CLAUDE.md, README.md, every skill file, `docs/*.md`, `docs/todo/`, `docs/review/`); the queue's layout (a name used for two things, a checkbox under `docs/todo/`, a link in `docs/TODO.md` to an entry that is gone, every band line through `tools/queue.sh --check`); the citations of the player's words in `CLAUDE.md` and the skills only (`tools/check_citations.py`); and that no doc or `.gd` comment names a `tests/` file that does not exist (`tools/check_test_paths.py`). CI's `gates` job runs it (`.github/workflows/ci.yml`).
- **No queue entry** is about lint or task size, and no record weighed the five checks (searched above).

**Order.** The two rule items go first, since work on how the project is worked on goes first, and each lint check follows in the classification's order. The lint items are sequential because each edits `tools/lint.sh` and most edit `tools/check_*.py` or add one beside them (**orchestrating**: a shared file is a sequence).
1. `one-mechanism-per-pull-request.md`
2. `debate-for-structural-designs-only.md`
3. `lint-backticked-paths-exist.md`
4. `lint-queue-layout.md`
5. `lint-evidence-folders.md`
6. `lint-citations-in-records-and-queue.md`
7. `lint-no-local-path-in-docs.md`

**Models**, the filer's proposal from the orchestrating table: the two rule items are Sonnet builds with an Opus review, since each is a change to what a rule says; the five lint items are Sonnet builds with a Sonnet review, since they are tooling, under **python-tooling** and **cli-tools**.

**Proposed, not asked for** (the filer's, open to the player's overturn), each with the plainer alternative:
- **Which checks.** The player said "do all four"; the five checks are the classification's proposal, and the player named none of them. The plainer alternative is a single check, the backticked-path one, which covers the most findings (26).
- **Each check is its own item and its own pull request**, which is what the first item asks of every plan, applied to this one. The plainer alternative is one item for all five.
- **What a "mechanism" is** (`one-mechanism-per-pull-request.md`): one thing a change does that the next change could be built or reverted without, named in the brief's first line. The plainer alternative is no definition, with the rule leaving it to the orchestrator's judgement.
- **The light debate path** (`debate-for-structural-designs-only.md`): which design takes it (the orchestrator decides by subject, a design with both a structural and a feel part is structural, in doubt it is structural), what becomes of the Opus critique (the orchestrator writes into the brief which of its points the build adopts and which it sets aside; the plainer alternative is that the Fable designer revises once from the critique, which adds the round the note asks to avoid), where the working lives, and the forks going to the board.
- **The treatment of existing hits**: each lint item's pull request fixes every existing hit or lists it with the reason it cannot be fixed there, and never hides one behind `lint-allow` (the agent contract: "a hit is fixed, never allowed away"). The plainer alternative is a check that runs only on the files a pull request changes, leaving old hits.
- **The evidence check's size cap is a fork** (`lint-evidence-folders.md`): no written rule gives a size (the "1 MB cap" in the classification was one brief's for one folder), so the item builds the README and count checks and sends the size back to the player as a question. The plainer alternative is to pick a number.
- **The dropped check**: the classification lists "an entry with no item files left is deleted", and no item builds it, since an emptied entry cannot be told from an entry filed with no item files (`lint-queue-layout.md`).
- **The lint items' evidence**: the classification's data is committed as `docs/evidence/golden-owl-review-findings-2026-12-10/`, so a builder in a fresh worktree reads it.
- **The five checks catch a small part of the review rounds.** The classification says "most of the paperwork findings are prose that is false against the code, which no script reads" (487 of 573 need judgement), so the filer expects the checks to remove a few findings, not the paperwork round.
