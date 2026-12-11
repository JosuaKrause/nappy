# golden-owl — Backticked paths in the governed docs name something that exists · 2026-12-10

Entry: "One mechanism per pull request, the debate for structural designs only, and lint for the paperwork findings", item "Lint: a path or file named in backticks in a committed doc exists at the head". The player's words: inbox #2106 in azure-stork ("do all four"); the check is the first in the classification's list of five, which the player did not name (the entry's "Proposed, not asked for").

## What is built

`tools/check_doc_paths.py`, a sibling of `tools/check_test_paths.py` that imports its scope (`scope()`, `in_scope()`, the `lint-allow` marker) rather than copying it, so the two read the same docs: `AGENTS.md`, `CLAUDE.md`, `README.md`, every Markdown file under `.claude/skills/`, every top-level `docs/*.md` but `docs/DECISIONS.md`. It fails a backticked token that is shaped like a path of the repository and names no file or folder:

- a first segment that is one of the top-level folders (`src`, `tests`, `tools`, `docs`, `art`, `assets`, `scenes`, `scene-recipes`, `.claude`, `.github`), with `res://`, a `:line` or `:line-line` suffix and a trailing slash read off;
- a bare file name with a repository extension (`.gd .md .py .sh .tscn .json .svg`), which is a file of that name at any depth.

Let through: a token with a placeholder or wildcard (`<>*{}$`, whitespace, `...`), a fenced block, a line with `lint-allow` in an HTML comment, a token right after "new", "to be written", "not yet written" or "no", a bare name starting with `_` (`_b.gd`, the tail of `test_full_run_a.gd, _b.gd`), and **a path git ignores**. A file counts as existing when it is on disk, tracked, or untracked and not ignored, so a sparse checkout reads like a full one.
`tools/lint.sh` runs it on a full lint and on the named governed docs, so the post-edit hook and CI's `gates` job run it. `tools/test_check_doc_paths.py` holds its cases and is listed in `tools/pycheck.sh`; it stays 3.9-compatible like the four other checks the host's `python3` runs (`pyproject.toml`, the python-tooling skill).

## What was measured, and what was chosen

Run bare over the current docs the check first flagged 44 tokens. Read one by one:

- 22 were git-ignored or generated things a doc rightly names (`.claude/briefs/`, `.claude/worktrees/`, `.claude/restart-prompt.md`, `assets/atlases/baked/` and its `regions.json`): the check asks `git check-ignore` before it fails a path, instead of an allow list of names.
- 13 were the tails of name families (`_b.gd`, `_c.gd`, `_wheels.svg`): not read.
- 1 was "No `hal.gd`" in `CLAUDE.md`, a name the sentence says does not exist: a token right after "no" is not read.
- 8 were real or deliberate and are below.

**Fixed, the path alone**: `docs/VISUALS.md` named the bake's `regions.json` and `bake_manifest.json` bare, in four places, which is no file at any depth (the pages and both files are generated, under `assets/atlases/baked/`); each now carries its path.

**Deliberate, marked `lint-allow` on their own lines** (each names a file the sentence means not to exist, or an invented example): `docs/GRAPHICS.md` says the old `delivery_van_end.svg` was never authored; `docs/REVIEW.md` shows the old naming of a review item by an example name of a file long closed; `.claude/skills/playtest-feedback/SKILL.md` shows `stack-in-front.md` as the form of a short descriptive name.

**Fixed once the other pull requests merged**: `docs/EVENTS.md` pointed at a review item closed as superseded (`docs/review/2026-09-25-hand-a-note-to-the-man.md`), and now names the record `docs/decisions/2026-09-13-M137.md`, which holds the question; `.claude/skills/orchestrating/references/worktrees-and-disk.md` named `save.json` bare and now names `user://save.json`.

**No rule covers the three deliberate examples**: one follows "old" (a file said never to have been authored), one stands in parentheses after the form of a review item's name, one in parentheses after "a short descriptive name". A rule wide enough for all three (a name in parentheses, a name after "old") would let through a real stale path in the same position, so each keeps its `lint-allow`.

## Rejected

- **Extending `check_test_paths.py`**: it reads `.gd` comments too and fails with a `tests/` message; a second reading of the docs inside it would have mixed two checks' scopes. The sibling shares the scope helpers instead.
- **An identifier form** (`Class.method`, `func()`, `CONSTANT`): not built, as the item's pick says, and not measured here; the docs hold hundreds of game terms in that shape and a clean rule needs the class list of `src/`, which is a separate item.
- **An allow list of generated names** (`regions.json`, `save.json`): a second list to keep in step with `.gitignore`; asking git is the one place it already lives. A bare name of a generated file has no path for git to ask about, so the doc names its path.
