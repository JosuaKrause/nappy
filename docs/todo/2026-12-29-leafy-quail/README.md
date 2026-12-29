priority: now

# leafy-quail — The old game's code goes · filed 2026-12-29

**What the player gets:** one game to work on.

**The player's words** (the playtest file is `docs/playtests/2026-12-29-breezy-llama.md`), direct quote: "also let's start removing the old version. we have proven that both are equivalent. everything else is now just regular
bug reports / tasks to do" (inbox #3109 in breezy-llama).

And from before: "I thought you had merged all open PRs? if not, that's fine as well. need to update the PRs later for after the migration" (inbox #2897 in calm-ibis).

**Read as** (the filer's reading, not the player's words, open to their correction):

- `src/`, `scenes/`, `tests/` and the tools that need Godot go now. It waits for nothing: no release, and no further comparison with the old game.
- `/old/` and the front address go on as they are, each built from a tag of its own, until the player lets them go.

**It is what sandy-bunny left** (the whole game moves from Godot to Rust), which is closed; its plan is [plan.md](plan.md), of which this is the end of step 6 (sections 8, 11, 12 and 14).
**The band `now`** is the filer's proposal. The code is being taken out, on the branch `tooling-the-old-game-goes`.

**Entries that wait for this one** are about the old game's own suites, probes, tools or engine, so nobody can start them beside it. Each says so in a line: it closes when that code goes, unless what it names
is found in the new game too.

**Items,** none waiting for another.
1. [the-old-code-and-its-tools-go.md](the-old-code-and-its-tools-go.md)
2. [the-pull-requests-that-waited.md](the-pull-requests-that-waited.md)
3. [a-test-notices-when-events-stand-elsewhere.md](a-test-notices-when-events-stand-elsewhere.md)
