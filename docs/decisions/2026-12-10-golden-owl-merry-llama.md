# golden-owl — Lint: no local or git-ignored path in a committed doc · 2026-12-11

Entry: "One mechanism per pull request, the debate for structural designs only, and lint for the paperwork findings", item "Lint: no local or git-ignored path in a committed doc", the last of the entry. The player's words: inbox #2106 in azure-stork ("do all four"); the check is the fifth in the classification's list of five, which the player did not name. This record also carries what the entry's README held that no other record does, since the entry's folder goes with this item.

## What is built

`tools/check_local_paths.py`, run by `tools/lint.sh` on a full lint and on a named file it reads (so CI's `gates` job and the post-edit hook run it), under the host's `python3` (3.9-compatible). It fails, in `README.md`, the top-level `docs/*.md` but `docs/DECISIONS.md`, `docs/decisions/` and `docs/review/`, the places a reader opens a source:

- an absolute path on a machine: one under `/Users/<name>`, or under the system's temporary folders (`tmp`, `private/tmp`, `private/var` and `var/folders`, each at the root of the disk);
- the environment variable that names a job's scratch folder (`CLAUDE_JOB_DIR`, with its dollar sign);
- a file or folder inside the git-ignored briefs folder of `.claude` (its `designs` subfolder holds the orchestrator's designs), also when the line wraps at the slash. The folder's own name written as the convention, with nothing after it, is not a pointer and is not read.

`CLAUDE.md`, the skills and their references (they teach these conventions), `docs/playtests/` (primary sources), `docs/todo/` and every `~/` are not read; a line carrying `lint-allow` in an HTML comment is let through, as everywhere in `tools/lint.sh`. `tools/test_check_local_paths.py` holds the cases, and the using-tools, python-tooling and lint.sh texts name the check.

## What was measured, and what was fixed

Counted on the tree before this change, over the scope above: the prefix list found **41 places in 38 records** (`docs/decisions/`; none in `docs/review/`, `README.md` or `docs/*.md`): 32 point at a file inside `.claude/briefs/` (a design of the orchestrator's, "local to the orchestrator's checkout, not tracked" in most) and 9 at a scratch path (3 under the system's `tmp`, 4 under `private/tmp`, 2 under `private/var/folders`). **Every one is reworded in this pull request**, as an edit to a record (history), with no `lint-allow`:

- a pointer to a design in the briefs folder becomes the design's name and that it is not committed (`the design \`placement-step4-rigged-marbles-design\`, in the orchestrator's checkout, not tracked`); the file was never openable, and the design's name still tells which one a record means;
- a scratch path of a command or a log (a screenshot's output file, a test run's log, a shipping body, a trailer experiment's folder) becomes the file's bare name or "a scratch log on the author's disk", with "not committed" where the sentence said the evidence is local;
- the two rows of a disk-usage table and its drilldown sentence that sized macOS's per-user temporary folder name it as `var/folders`, since the subject is the folder and not a pointer to read; a path used only as a fixture in a test of a hook (an `src/events/x.gd` under `tmp/elsewhere`) reads as a file in a folder outside the repository.

No evidence was copied into `docs/evidence/`: none of the 41 sentences names a file whose content a claim rests on and that still exists to copy (the designs and scratch logs were never committed).

## Choices the item left to the builder, open to overturn

- **`~/` is not read.** The item proposed it. Counted on the tree before: 16 lines in 8 files of the scope hold a `~/`, and every one names where the game, a tool or the player's settings keep their own files on a user's machine (the run logs under `~/Library/Application Support/`, `~/.claude/settings.json`, `~/.config/nappy-agents/`, a disk survey), the subject of the sentence and no pointer to a file a reader is sent to. The plainer alternative is to read it and reword those 16 lines.
- **The bare `.claude/briefs/` is let through; a path inside it is not.** Several records and queue sentences name the folder as the convention; the item's own words, "used as where something can be read", are met by the path.
- **The `git check-ignore` half is not built.** The item built it only if it found a hit the prefix list misses. Measured: of the 2,285 distinct backticked tokens in the scope that hold a slash and no placeholder character, git ignored two, `.godot/` (a convention) and one `.claude/briefs/` path the prefix list already reads.
- **The queue is not read.** The item asked the builder to measure it. Counted on the tree before: 5 lines in 5 files of `docs/todo/` (the entry being closed here excluded) hold a path inside `.claude/briefs/`: three entries' "Found by" lines cite a design as their source and are real, one entry names where a future audit's report will be written and one where a table goes, which are not pointers. A check that cannot tell those apart by shape reads none. **Left open: the three "Found by" sentences** (entries 2026-11-23-mossy-moose, 2026-11-23-tawny-marmot and 2026-11-23-tawny-elk), which a person may reword.

## What the entry's README held

- **The four suggestions and the first**: the player's "do all four" (inbox #2106 in azure-stork) answers four suggestions that closed a usage analysis of the agents' work; the first is the record golden-owl and the rest are the lint checks built under this entry.
- **The second suggestion changes nothing**: the harness's 400k autocompact for sub-agents stays, and the context numbers (250k, the size a task is scoped to; 300k, where a resume is refused; 350k, where an agent is reassessed) stay as they are. Nothing was built for it, so nobody files it again.
- **Lint checks for the paperwork findings** came from the classification of the Dec 4-10 changes-requested reviews appended to the note: 573 findings among 1,390 bullets, of which a script catches 35 and flags candidates for 51 more; 487 need judgement, so the checks are expected to remove a few findings and not the paperwork round. The classification's data is committed under `docs/evidence/golden-owl-review-findings-2026-12-10/`.
- **Proposed, not asked for** (the filer's, open to the player's overturn): the five checks are the classification's list and the player named none (the plainer alternative is the backticked-path check alone, which covers the most findings); each check is its own item and pull request (one mechanism per pull request); every lint pull request fixes each existing hit or lists it with its reason and never hides one behind `lint-allow` (the plainer alternative is a check that reads only the files a pull request changes, rejected in the record golden-owl-plaid-hedgehog because CI lints with no arguments); the evidence check's size cap and revision check are open for the player (golden-owl-freckled-panda); the classification's "an entry with no item files left is deleted" is not built (golden-owl-silver-heron).
- **Models**: the lint items were Sonnet builds with a Sonnet review, being tooling under python-tooling and cli-tools.
