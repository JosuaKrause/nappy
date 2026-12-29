# leafy-quail — The rules for working here speak of the new game alone · 2026-12-29

**The player's words:** "also let's start removing the old version. we have proven that both are equivalent. everything else is now just regular bug reports / tasks to do" (inbox #3109 in breezy-llama).

`CLAUDE.md` and every skill with its references name the files, the commands and the crates of the game in Rust (#3074; the skills about the game itself by #3073, in the rollup #3100). The skill **godot** is gone. `tools/check_doc_paths.py` reads all of
them again: its list `WAITING`, which left them out while they named what is gone, is out. The table in `docs/ARCHITECTURE.md` names the last commit of `main` with both games and the one that took the old code away.

**A rule written on the old code that holds for the new keeps its citation** and names its new place: comments in the present tense (woolly-finch 34) stand in `CLAUDE.md`, no warning left standing (woolly-finch 19) in **verify**, a feature tied to a flag and
never to the environment (PLAYTEST-25 1) in **cli-tools**.

## Rules of the player's that have lost their object

| Rule | Why it has none |
|---|---|
| An override carries its `## Overrides` line (inbox #1154 in gray-dolphin) | Rust has no overriding; `impl Trait for` says it |
| A read of another class's field that only moved passes the check of such reads (inbox #1350 in grassy-trout) | the check and its list are gone; the compiler and review hold "Fields are not API" |
| No agent opens the Godot editor (inbox #1203 and inbox #1242 in gentle-owl) | there is no editor |
| The one-line typed header of a suite (inbox #1282 in grassy-trout) | the runner is Cargo's |
| Nothing new comes into how the old game plays while the new one is written (inbox #2897 in calm-ibis) | its code is gone; that it gets nothing new stays in `CLAUDE.md` |

**A pull request of documents alone skips every test of the game** (bouncy-heron 20), and CI does so: the job `rust` is skipped there beside the page, and `test` takes that skip on such a pull request and nowhere else. Every check of the repository's consistency
runs. Two tests of the crate `runner-and-comparer` read a document, `game/recordings/steps/README.md`, and are the script `tools/ci_steps_readme.py` in the job `gates`; no other step of `rust` reads one.
**Rejected:** changing the rule's words to what CI did, and calling that README no document, which would run the whole check of the game for a word in it.

**One waits for its test**: the recorded walk that stays until a test notices when events stand elsewhere (inbox #2491 in mossy-lark), which is an item of this entry.

## Rules that were no words of the player's and go

- The engine's traps, which were the rest of the skill **godot**.
- The suites' own duties: the shared state left as it was, no leak at exit, no test that quits the tree, the shuffled shards and their replay, a suite's real frames, the probes' folder.
- The hand run of the staged scenes (tall-chipmunk): the tests of the crate `scene-recipes` play each to its end in `tools/game.sh check`.
- The whole local run where every suite loads what changed (snowy-elk): `tools/game.sh check` is one command for all of it.
- An agent's own user folder and the traps of the editor around it.

**Rejected:** keeping the skill **godot** for whoever reads the old code at its tag, since the tag `last-godot` holds the skill too; and keeping this branch's own words on the move and on the page where `main` had newer ones.
