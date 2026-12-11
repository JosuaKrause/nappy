# Lint: the evidence folders

**Asked** (inbox #2106 in azure-stork): "do all four", of which the third is lint for the paperwork findings. **Read as** (the capturing agent's classification, agreed): the third check in its list, "evidence folder: a README is present, no file is over the 1 MB cap, and the file count and revision the README states match the folder", covering 13 of 573 findings (5 fully, 8 partly). Sonnet builds and Sonnet reviews (tooling), under **python-tooling** and **cli-tools**. It follows the lint-queue-layout item, since both edit `tools/lint.sh`.

**Search first, and say what exists:** `.claude/skills/verify/references/evidence.md` and **session-captures** say what an evidence folder holds (its README or manifest records the context, the time, the seed and the commit, and which files were selected and why; every named revision is fetchable from a fresh clone). **No written size cap was found**: the "1 MB cap" is the reviewers' number in the classification, and a search of the skills, `docs/*.md`, `CLAUDE.md`, `.github` and `tools/ci_*.py` for a megabyte limit finds none. **So the first step is a fork:** the builder reads `evidence.md` and the reviews in `class-*.json` that name the cap, and if no rule states a size, the size check is filed in the report as a fork (the number, where it would be written) and left out of the pull request, while the README and the count checks are built. The filer's pick is to build those two and not invent a limit.

**The sparse checkout matters.** `docs/evidence/` is absent from an agent's sparse worktree (the agent contract) and from CI's `gates` job, which re-includes only the SVGs and two experiment runners (`.github/workflows/ci.yml`). A check that reads the folder from disk would pass vacuously there. It reads the tree from git (`git ls-tree` at HEAD, with sizes through `git cat-file -s`), the way `tools/check_test_paths.py` treats a tracked file as existing, and its test proves it flags in a checkout that lacks the folder.

**What it flags**, the filer's proposal, over each folder directly under `docs/evidence/` (not `docs/evidence/archive/`):
- a folder with no `README.md` or manifest;
- a README that states a number of files ("38 files", "twelve captures") that is not the folder's count, and one that names a revision (a commit hash) that is no commit reachable from `origin/main` or the PR's head (**verify** says a revision must be fetchable);
- (if the fork is settled) a file over the size.

**What it lets through:** a count the README gives for a part of the folder ("of its 40 files, 12 are kept") is not read; a README states what it holds in prose that the check cannot parse is passed; the folders under `archive/` and any folder the builder's measurement shows is a deliberate manifest of another shape, named in the report.

**How a false positive is avoided:** by reading only the sentence shapes above ("N files", "revision <hash>") and measuring all current folders first (about twenty), reporting each hit as real or false before the check is turned on.

**Existing violations** are fixed in the same pull request when the fix is a README sentence, and listed in the report when it would mean changing evidence files (a captured file is never rewritten to satisfy a count). **It runs from `tools/lint.sh`.**
