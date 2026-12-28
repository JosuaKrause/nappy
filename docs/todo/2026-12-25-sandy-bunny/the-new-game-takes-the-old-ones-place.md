# The new game takes the old one's place

**Step 6 of the plan** ([plan.md](plan.md), sections 8, 11, 12 and 14).

**What the player gets:** the normal address shows the new game, and their run in progress is carried over, if that works (step 4 tries it). The old game stays at `/old/` until they let it go.

**What it is:** `/rc/` becomes the new game, then `/` with a release. The old save is read once. The documents land that no longer name the old game's files. Then `src/`, `tests/`, `scenes/` and the tools that need Godot are deleted in one pull request, and each recording leaves the tests once the rule it stood in for has a test of its own.

**What has to be there before Godot leaves:** the bake of the drawn pictures without it, each sheet laid beside Godot's last; the tools; the documents.

**Right after it, the pull requests that waited** ("need to update the PRs later for after the migration", inbox #2897 in calm-ibis), each brought up to date for the new game:
- #2640, touching any moving car ends the day, but at its back (speckled-wombat);
- #2781, the escape's street with its craters, barricade and collapsed house (curly-walrus);
- #2762, what shuts a whole street, as models: the fallen tree and what is left of it (curly-walrus);
- #2748, lit windows shine at dusk (round-walrus), once the player has said whether they should.

Then the entries that wait with the line `after: 2026-12-25-sandy-bunny`, by their bands, among them the faults of the old game that the new one carries over on purpose ([2026-12-28-lilac-osprey](../2026-12-28-lilac-osprey/README.md)).

**Done when** the player has said that the new game takes the place, both addresses show it, and nothing in the repository starts Godot.
