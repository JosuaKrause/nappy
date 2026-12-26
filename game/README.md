# The new game in Rust

The game written again without Godot, beside the one that ships. Nothing here is on the page players open.

- **The contracts** are five crates, each naming only those before it: `base`, `rows`, `facts`, `ports`, `paint`
  (`paint` does not name `ports`).
- **Every other crate is a part.** It names contracts and no other part, in its code and in its tests, so that it is
  written and tested alone. `the-game` puts the parts together.
- What each crate holds is the first line of its `src/lib.rs`.
