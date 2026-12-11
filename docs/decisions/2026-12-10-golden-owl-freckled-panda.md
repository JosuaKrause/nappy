# golden-owl — Lint: the evidence folders, a README or manifest and a true footprint count · 2026-12-11

Entry: "One mechanism per pull request, the debate for structural designs only, and lint for the paperwork findings", item "Lint: the evidence folders". The player's words: inbox #2106 in azure-stork ("do all four"); the check is the third in the classification's list of five, which the player did not name (the entry's "Proposed, not asked for").

## What is built

`tools/check_evidence_folders.py`, a host-`python3` check (3.9-compatible, pinned in `pyproject.toml`) that `tools/lint.sh` runs on a full lint and on any named file under `docs/evidence/<folder>/`, so the post-edit hook and CI's `gates` job run it. It reads every folder directly under `docs/evidence/` (not `archive/`, not the loose files at the top) and fails:

- **a folder dated on or after 2026-10-03 with no README**: no `README.md`, `GENERATION.md` or `manifest.md|json|txt` at the folder's top. The date is the one in the folder's name, and 2026-10-03 is the day the rule "a new evidence folder carries a README or manifest" landed (`session-captures`, "Where new evidence goes"). A folder with no date in its name cannot be dated and is not judged (four exist);
- **a README footprint line whose file count is wrong**: a line that says "footprint" and then "N files" (a digit or a number word up to twenty) states the folder's count, which is the number of files under the folder or that number less the README ("six files and this README"). A count after "about", "roughly", "around", "nearly", "almost", "some", "over" or "under" is an estimate and is not read, and a count for a part of the folder ("of its 40 files, 12 are kept") is not on a footprint line.

The folders are read from git (the index, plus untracked files git does not ignore), never from the disk alone, since `docs/evidence/` is absent from an agent's sparse worktree and from CI's `gates` job, where a check of the disk passes for want of anything to read. The READMEs a sparse checkout lacks are searched with one `git grep --cached`, so a partial clone fetches their blobs in one batch. `tools/test_check_evidence_folders.py` holds the cases, a sparse checkout among them (a repository whose `docs/evidence/` is left off the disk, still flagged), and is in `tools/pycheck.sh`.

## What was measured, and what was chosen

- **432 folders** stand directly under `docs/evidence/`; 257 are dated on or after the rule's day and 4 carry no date. Of the dated ones, 32 had no README or manifest. **Each of the 32 got a `README.md`** in this pull request: what it says is only what git knows (the pull request that added the folder, its title, the files), and that the folder records no claim, limits, revision, command or settings. A captured file is not touched. The stubs are the item's "fixed when the fix is a README sentence"; the alternative, a cutoff date after the 32 folders, would let through folders the rule covers.
- **Footprint lines**: 10 READMEs state "N files" on a footprint line and all agree with their folder, so the count check found no existing hit. It would have caught the two findings of the classification (PR 2067: 25 files, not 23; PR 2061: 21 files, not 20) in the shape "Footprint: N files".
- **The check lets through** a folder with a GENERATION.md or a manifest instead of a README (the item's "deliberate manifest of another shape"), since the evidence README of the tree names a GENERATION.md as a folder's recipe and session-captures says "README or manifest".

## Open for the player

- **The size cap is not built.** No written rule gives a size: `verify`'s `references/evidence.md`, `session-captures`, `CLAUDE.md`, `.github` and `tools/ci_*.py` name none. The "1 MB cap" in the classification was one brief's for one folder (PR 2063), and PR 2097's "2.7 MB of uncompressed text" and PR 2060's "about 1.9 MB of raw probe output" are reviewers' readings of "compact by default". The question is the number and its form: a cap per file, or on the folder, and whether a `.gz` file counts compressed. The builder picks none. The plainer alternative is a per-file cap at the size of the largest file a README justifies, which needs the player's number.
- **The revision check is not built, because the evidence cannot satisfy any form of it.** The item proposes "names a revision that is no commit reachable from `origin/main` or the pull request's head". Measured over every README: 128 distinct hashes are named after "revision", "commit", "source" or "head" (sha-256 digests left out), in 102 folders; 51 are in no object of a full local clone, 49 more are in it but reachable from no commit of `origin/main` (a branch commit of a squash-merged pull request), and 81 are short. A reachability test is also not the same in a clone that fetched `refs/pull/<n>/head` and one that did not, so it would pass locally and fail in CI or the reverse. The two findings it was meant for (PR 2097, PR 2060) are about a short hash and no durable ref named beside it. What the check could be: a revision is 40 hex digits (a pull request's head is `refs/pull/<n>/head` beside it); judged from a date on, with the folders before it expanded where the object still exists. The forks: which form, and from which day.

## Rejected

- **A baseline list of the 32 folders** the check lets through: a list is the allowance the entry forbids ("never hide one behind `lint-allow`").
- **Reading the disk**: passes vacuously where the folder is absent.
- **`git ls-tree` at HEAD**, the item's proposal: it does not see a folder staged or untracked before its commit, which is when a lint of a new folder runs; the index and the untracked files see both, and in a pull request's checkout the index equals HEAD.
- **Counting a footprint stated by "N PNGs"** and other nouns: one folder says "29 PNGs, 7 recipe files and the patch", a sum the check cannot tell from a part.
