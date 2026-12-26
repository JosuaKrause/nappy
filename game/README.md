# The new game in Rust

The game written again without Godot, beside the one that ships. Nothing here is on the page players open.

- **The contracts** are five crates, each naming only those before it: `base`, `rows`, `facts`, `ports`, `paint`
  (`paint` does not name `ports`).
- **Every other crate is a part.** It names contracts and no other part, in its code and in its tests, so that it is
  written and tested alone. `the-game` puts the parts together.
- What each crate holds is the first line of its `src/lib.rs`.
- **What meets each name** one part of the old game takes from another is a line of `contracts.tsv`, and which part
  answers for which old script a line of `parts-of-the-old-game.tsv`. `tools/game_contracts.py` holds both to the old
  scripts and to the contracts' source.
- **The order of a step** is one list, `ports::CITY_STEP`, and what of a step is compared with the old game another,
  `ports::fingerprint`.
