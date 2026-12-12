# golden-owl — Lint: an evidence README names its commit in full · 2026-12-12

Entry: "One mechanism per pull request, the debate for structural designs only, and lint for the paperwork findings", item "Lint: the evidence folders". It follows the record olive-bison (the size cap) and reuses its date rule.

## What the player said and what the orchestrating session chose

The board question golden-owl-evidence-revision asked whether a README should name, in full, the commit its pictures and numbers came from. The player's answer (inbox #2138 in amber-lynx) is that a README is not a copy of a README but an explanation of where, why and how some evidence came to be. The reading filed with the note is that "where" includes the full commit hash, required for folders dated 2026-12-12 on. The player also said the evidence already in the repository is left as it is (inbox #2137 in azure-kestrel), so the rule holds from the same day the size cap does.

**Everything else here is the orchestrating session's choice, open to the player's overturn**: that the lint checks the commit only, that a short hash fails, that `refs/pull/N/head` is stated in the skills and not checked, and what counts as a short hash.

## What is built

`tools/check_evidence_folders.py` fails, in a folder directly under `docs/evidence/` dated 2026-12-12 or later (`COMMIT_RULE_DATE`, read from the folder's name like the size cap's `SIZE_RULE_DATE`):

- **a README, GENERATION.md or manifest that names no commit in full**: no run of 40 hex digits standing alone in any of the folder's accepted top-level files. A folder with none of those files is already a failure of the older rule and is not reported twice.
- **a short hash** in any of those files: a run of 7 to 39 hex digits with a digit and a letter a to f in it, not part of a path, a file name, a longer word or a number. It fails even when a full commit is also named, since a short hash can stop being unique and cannot be fetched as a ref. A 64-digit digest, a date, a seed and an ordinary word (`deadbeef`, which has no digit) are not read as one.

It reads the files the way the footprint check does: from the disk, else from the index with one `git grep --cached` for all of them, so a sparse checkout and CI's blobless clone read the same as a full one.

`tools/test_check_evidence_folders.py` holds the cases (`CommitTests`): a full commit with and without `refs/pull/N/head`, none, a short hash beside a full one, a forty-one digit run, what only looks like a short hash, a folder dated the day before, a folder with no README (one failure), GENERATION.md and the manifests, a commit in a file that is not the README or below the top, the index of a sparse checkout and the named folders only. The size cap's tests patch the commit rule off, since a README with a commit is over their ten-byte cap. Both evidence folders dated 2026-12-12 already on `main` name their commits in full and pass without an edit. `session-captures`, `verify` (`references/evidence.md`) and `using-tools` state the rule.

## What is not checked, and why

- **Why and how.** READMEs here have no fixed headings (a bold Claim and Source in one, a Files section in another), so a required heading would force a template nobody asked for, and a check on a word would pass an empty section. The skills say what a README explains and a review reads it.
- **That the commit is reachable.** A squash-merged pull request's head is not on `main`, and whether it is fetchable depends on the clone that asks; the check must pass the same locally and in CI. This is why `refs/pull/N/head` is asked for beside the commit.
- **That a pull request's head is named with its ref.** The lint cannot tell whether a commit is a pull request's head.

## Rejected

- **Requiring the headings Claim, Where, Why and How**: see above.
- **Failing a short hash only when no full one is named**: a README that names both leaves a reader to guess which one the pictures came from.
- **Resolving the commit with `git cat-file`**: a blobless sparse clone does not hold it, and fetching it breaks the rule that the check reads nothing from the network.
- **Reading a commit out of a URL**: `/commit/<short>` is not matched (a hash after a slash is a path), and a full hash in a URL counts as named.
