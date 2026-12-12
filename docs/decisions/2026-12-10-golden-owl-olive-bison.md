# golden-owl — Lint: no new evidence file over 1 MB as stored · 2026-12-12

Entry: "One mechanism per pull request, the debate for structural designs only, and lint for the paperwork findings", item "Lint: the evidence folders". The size cap is the one the record freckled-panda left unbuilt for want of a number.

## What the player said and what the orchestrating session chose

The player said (inbox #2137 in azure-kestrel): keep only the evidence that is relevant to the item, keep it small, a `.gz` is an option; and, about the files already in the repository, to leave them as they are, since they are already in the repository and even zipping them would only use up more space. **Everything else here is the orchestrating session's choice, open to the player's overturn**: the number (1,000,000 bytes), that the cap is per file with no cap on a folder, that no list exempts a file, and how "added from today on" is told.

## What is built

`tools/check_evidence_folders.py` fails a file over 1,000,000 bytes as stored (a `.gz` counts at its compressed size) in two places:

- **A folder directly under `docs/evidence/` dated 2026-12-12 or later** (`SIZE_RULE_DATE`, the day the cap landed). This is the sweep of `main`: the folder's name carries its date, so the rule needs no commit hash, no list and no state beyond one constant. Evidence from before that day, `archive/` and the loose files at the top are not swept.
- **A file a pull request adds or changes** (`--base origin/$GITHUB_BASE_REF`, the files since the branch left `main`, retyped files included), wherever it is, **when its blob is new**: a rewritten old file is a new blob beside the old one in history, so it is held to the cap like a new file (the player's rule is that nobody rewrites them), while a move, a copy or a mode-only change of an old file writes no blob and passes (the blob is looked up in `base`'s tree, which a blobless clone holds).

CI's `gates` job is a blobless sparse clone that must not download the evidence (M201: 1.5 GB over about 12,000 files), so it reads the sizes two ways, and neither is skipped quietly:

- **A pull request** passes `--base`: the changed files' blobs are fetched and sized. A base that does not resolve is a failure (`tools/lint.sh` has no guard; `tools/test_prune_merged.py` drops the CI variables for its throwaway repositories, with a case for each loud failure).
- **A push to `main`** passes `--github OWNER/NAME@COMMIT`: the swept files are sized from GitHub's tree of the pushed commit (`git/trees/<sha>?recursive=1` lists each blob's size), which downloads no blob. A truncated tree, a file it does not list and a failing `gh` are failures. A pull request that went green before the cap landed, and merges after it, is caught by the first push to `main` only for a file in a swept folder (dated 2026-12-12 or later); an oversized file it puts in an undated or older-dated folder, `archive/` or the loose files is not swept on `main`, and only a pull request's own run (`--base`) would have caught it.

`tools/test_check_evidence_folders.py` holds the cases: the cap's edge, a `.gz` at its compressed size, no cap on a folder, folders dated on and after the rule date swept and older evidence, `archive/` and loose files not, a file the checkout lacks, the named folders only, a real blobless clone (nothing fetched without `--base`; with it, a new file and a changed old file, not an untouched old one), a move and a mode-only change of an old file that pass, a copy of a blob the base holds that passes and a rewrite that does not and the GitHub sweep against a stub `gh`. `session-captures`, `verify` (and its `references/evidence.md`) and `using-tools` state the rule and cite the player only for what the player said.

## What was measured, and what was left

- **182 files were over the cap** when it was built: 339 MB, in 44 evidence folders, 23 files in `archive/`, 2 loose at the top. They stay exactly as they are, and no existing evidence file differs from `main` in the pull request.
- **A first version rewrote them**: it shrank pictures to a palette, gzipped logs and dropped duplicates and profiler streams, and re-recorded the digests that manifests held. Review of it found the rare saturated colors gone from pictures whose subject they were (a route picture's orange second-park box among them), a rebuild recipe that no longer reproduced its bytes, an archive record that no longer matched the file beside it and a script that could not read a gzipped log. The player's answer made all of it moot: history keeps the old blob, so a rewrite adds space.
- **1 MB is a million bytes**, not 1,048,576: the smaller reading, since a file at 1.04 MB reads as "about 1 MB" to a person and as over to the check.

## Rejected

- **An exemption list, or a baseline of the files left**: the entry forbids hiding one behind an allowance, and the player's note names none. The date of a folder is the plainer line.
- **Sweeping `main` for files added after the merge commit**: it needs the merge commit's hash kept somewhere and a history walk in a blobless clone; the folder date is read from a path.
- **A cap on a folder**: the note asks for small files, and a folder of forty small stills is the evidence the rules want.
- **A cap of 2 MB**, the board question's first pick: the note says small, and 1 MB is what the earlier brief for PR 2063 used.
- **`git ls-tree -r -l` for the sizes**: it fetches every blob of a blobless clone, which M201 forbids.
- **Shrinking, gzipping or dropping the old files**: it adds blobs and changes what pictures show; the player said not to.
- **Skipping the size rule when a pull request's base ref is absent**: a guard in `tools/lint.sh` hid a missing base in CI; the check fails loudly instead.
