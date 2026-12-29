# Escape cuts the opening shot

**What a player sees:** on day 1 the view goes from the park back to her door. Any key or tap cuts it short but Escape, which does nothing at all: the view goes on, and no pause opens.

**Seen** on 2026-12-29 in Chrome: at `/rc/` Enter during the shot shows her door at once and Escape changes nothing; at `/old/` Escape shows her door as well. And `docs/MECHANICS.md`, "The opening shot", says that the shot takes any key as its skip.

**The cause:** the page asks for the pause at Escape before it asks whether the shot runs, and no pause opens then (the reading of a press in `game/crates/the-game/src/page.rs`).

**Done when** Escape cuts the shot as every other key does, with a test beside those of the page's presses.
