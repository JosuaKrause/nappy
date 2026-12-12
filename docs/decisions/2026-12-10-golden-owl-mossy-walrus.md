# golden-owl — Lint: an evidence README names its commit in full · 2026-12-12

Entry: "One mechanism per pull request, the debate for structural designs only, and lint for the paperwork findings", item "Lint: the evidence folders". It follows the record olive-bison (the size cap) and reuses its date rule.

## What the player said and what the orchestrating session chose

The board question golden-owl-evidence-revision asked whether a README should name, in full, the commit its pictures and numbers came from. The player's answer (inbox #2138 in amber-lynx) is that a README is not a copy of a README but an explanation of where, why and how some evidence came to be. The reading filed with the note is that "where" includes the full commit hash, required for folders dated 2026-12-12 on. The player also said the evidence already in the repository is left as it is (inbox #2137 in azure-kestrel), so the rule holds from the same day the size cap does.

**Everything else here is the orchestrating session's choice, open to the player's overturn**: that the lint checks the commit only, and that `refs/pull/N/head` is stated in the skills and not checked.

## What is built

`tools/check_evidence_folders.py` fails, in a folder directly under `docs/evidence/` dated 2026-12-12 or later (`COMMIT_RULE_DATE`, read from the folder's name like the size cap's `SIZE_RULE_DATE`):

- **a README, GENERATION.md or manifest that names no commit in full**: no run of 40 hex digits (either case) standing alone in any of the folder's accepted top-level files. A folder with none of those files is already a failure of the older rule and is not reported twice. Any 40-hex run counts, so a SHA-1 file digest in a manifest satisfies the rule while the README names no commit; that follows from not resolving the commit.

It reads the files the way the footprint check does: from the disk, else from the index with one `git grep --cached` for all of them, so a sparse checkout and CI's blobless clone read the same as a full one.

`tools/test_check_evidence_folders.py` holds the cases (`CommitTests`): a full commit with and without `refs/pull/N/head`, none, a short hash that neither fails beside a full commit nor counts as one, a forty-one digit run, an uppercase commit, hex text that is not a commit (Godot's build hash, a cache key, a truncated digest, a colour code, `1e10000`), a folder dated the day before, a folder with no README (one failure), GENERATION.md and the manifests, a commit in a file that is not the README or below the top, the index of a sparse checkout and the named folders only. The size cap's tests patch the commit rule off, since a README with a commit is over their ten-byte cap. Both evidence folders dated 2026-12-12 already on `main` name their commits in full and pass without an edit. `session-captures`, `verify` (`references/evidence.md`) and `using-tools` state the rule.

## What is not checked, and why

- **Why and how.** READMEs here have no fixed headings (a bold Claim and Source in one, a Files section in another), so a required heading would force a template nobody asked for, and a check on a word would pass an empty section. The skills say what a README explains and a review reads it.
- **That the commit is reachable.** A squash-merged pull request's head is not on `main`, and whether it is fetchable depends on the clone that asks; the check must pass the same locally and in CI. This is why `refs/pull/N/head` is asked for beside the commit.
- **That a pull request's head is named with its ref.** The lint cannot tell whether a commit is a pull request's head.
- **A folder added today under an earlier date** (`x-2026-12-11`) is not read for its commit; the size cap catches such a folder through `--base`, this rule has none. The date in a folder's name is the day the evidence is made (polite-sparrow).

## Rejected

- **Failing a short hash** (the first version, dropped in review). A short hash fails the README's own rule only where it stands for a commit of this repository, and the pattern cannot tell that from the other hex text the 371 existing READMEs, GENERATION.md files and manifests hold: truncated SHA-256 digests, Godot's engine build hash (`ed1daf0bf`), a cache key, an RGBA colour (`#ff00aa80`) and a number such as `1e10000`. Each would have failed with "name the commit in full", advice that is wrong for a digest or another project's hash. Narrowing the pattern did not help, since a truncated commit (`ferret-2026-10-10/README.md`) looks like a truncated digest. The check only requires one full 40-hex commit.
- **Requiring the headings Claim, Where, Why and How**: see above.
- **Resolving the commit with `git cat-file`**: a blobless sparse clone does not hold it, and fetching it breaks the rule that the check reads nothing from the network.
- **Reading a commit out of a URL**: a full hash in a URL counts as named like any other 40-hex run; nothing more is read from it.
