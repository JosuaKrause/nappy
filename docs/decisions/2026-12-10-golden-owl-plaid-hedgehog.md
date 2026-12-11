# golden-owl — Lint: citations in the records, the queue and the review items resolve · 2026-12-11

Entry: "One mechanism per pull request, the debate for structural designs only, and lint for the paperwork findings", item "Lint: citations in the records and the queue". The player's words: inbox #2106 in azure-stork ("do all four"); the check is the fourth in the classification's list of five, which the player did not name (the entry's "Proposed, not asked for").

## What is built

`tools/check_citations.py` reads `docs/decisions/`, `docs/todo/` and `docs/review/` beside `CLAUDE.md` and the skills, and `tools/lint.sh` runs it whenever one of them is linted (a record or a playtest still checks everything, since either can break a citation anywhere). `docs/playtests/` is not read (primary sources), and fenced blocks and code spans are skipped as before. In the three folders only the **resolution** is checked, the item's "only the resolution checks apply there":

- a cited name is exactly one playtest or record; a `#N` is a `## #N` heading of it; `inbox #N in name` names a playtest holding that heading; a plain number is flagged for a file of `## #N` notes ("cite the note as #N") and must exist for a file without them;
- a **link or a path** into `docs/playtests/` or `docs/decisions/` is **not** a hit there. Measured: 62 lines in 41 files of the three folders name a playtest or a record by path, and one links one; they are the practice there, as the item expected;
- a **bare name for a file of several statements** (`(woolly-penguin)`) is not a hit there, since it is a form rule and not a failure to resolve (27 hits, all prose in records written before the form was fixed);
- a **bare, unnumbered name that is no file** is a hit only when it begins a longer record name (`merry-lark` for `merry-lark-mossy-plover`, the classification's PR 1999 shape). A record is prose: 140 of the 195 hits of a first run with the rules of `CLAUDE.md` and the skills were a hyphenated word (`(mid-map)`, `(task-06)`) or the two-word name of a queue entry that is deleted since (`(woolly-lark)`, `(crisp-stork)`), which no list of files can tell from a misspelt record. The rule of the skills, that such a word is reworded or marked, cannot be met across several hundred records, and `lint-allow` is not used.

`tools/test_check_citations.py` holds the cases (the three folders resolving, links and paths allowed there and not in a skill, the bare-name and hyphenated-word cases, a shortened record name, a plain number for notes, a dated inbox name, a playtest left unread, and `tools/lint.sh` given a queue file and a review item). The using-tools row says the wider scope.

## What was measured, and what was fixed

A first run with the unrelaxed rules gave 195 hits in 132 files; after the choices above, 37 remained and **every one is fixed in this pull request**, as an edit to a record (history) kept to the citation's own form, each looked up in the playtest it names:

- **`minty-hedgehog 1, 11, 13, 14, 15`** (21 lines in 13 records and review items) are the Nth note of that playtest, not a statement number; each is rewritten as the note's own heading, `#423`, `#447`, `#450`, `#451`, `#459`, after reading that note's text against the sentence citing it (food cart and squirrels in the park under #450, the waterfront under #451, the hook's comment under #459). Where the record silver-egret gave the note's number beside its inbox number, it now reads `inbox #423 in minty-hedgehog`.
- **`azure-koala 6`, `azure-koala 10`** are the sixth and tenth bullet of note #601; rewritten as `#601`, or `inbox #601 in azure-koala`. **`azure-puffin 4`** is point 4 of note #664, now `#664`. **`merry-swan 18`** is item 18 inside note #1971, now `#1971`; **`tiny-lark 18-19`** are items 18 and 19 inside note #927, now `#927`. The item number inside a note is lost; the note is what a citation names.
- **`inbox #N in 2026-11-29-<name>`** (4 records, 7 places) carried the playtest's date, which the form leaves out; the date is dropped.
- **`(tall-raven #1850 among ...)`** in a record is the pull request number of the record tall-raven (its branch is `feature-tall-raven-convoy-siting`), not a note; it reads `(tall-raven, PR #1850, among ...)`.
- **`PR #1795 (amber-ibis)`** (a record and an entry) read as `PR #1795, of the entry amber-ibis`, since `amber-ibis` is the entry whose record is amber-ibis-quiet-stork and no file by that name; **`look-ahead 0 and 46`** in a record reads `a look-ahead of 0 and of 46`, since `look-ahead` began a record name.

The classification's other examples (PR 2075, PR 2019) are the same shapes: a note cited under another name or number, and a plain number for a file of notes (`gentle-owl 57`).

## Open for the player

- **The relaxed reading in the three folders** (no bare-name-for-several rule, no unnumbered name unless it shortens a record name) is the builder's pick, made because the unrelaxed rules flagged 195 places and almost all were prose. The plainer alternative is the rules of the skills everywhere, with the words reworded across the records: counted on this pull request's tree, the skills' rules would still flag 132 places (94 distinct names that are no file) in 94 files, and 27 bare names for a file of several statements. A misspelt unnumbered name that shortens no record name goes unseen in a record; a numbered one, an `inbox #N in name` and a `#N` are still read.

## Rejected

- **Reading only a file a pull request changes** (the item's fallback for many hits): CI lints the whole tree with no arguments, so a check that reads only changed files is not run there, and the old hits would stay.
- **`lint-allow` on the 37 lines**: the entry forbids it.
