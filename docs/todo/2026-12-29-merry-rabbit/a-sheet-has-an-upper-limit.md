# A sheet has an upper limit

**What the player gets:** a start that does not wait for one large sheet after all the others are there.

**The words it rests on:** "let's do an upper limit per atlas so the file sizes stay roughly the same maybe?" · "yeah keep like things together" (both inbox #3107 in breezy-llama).

**What there is:** `tools/bake-without-godot/` lays the pictures on the sheets, and cuts some by what a day can show (`src/page_cuts.rs` there). No sheet has a limit for its file.

**To be known when it is built:** a limit alone makes the files even and downloads no less, so the start gets shorter only by as much as an even set arrives sooner. That is measured first.

**Proposed, not asked for** (open to the player's overturn):

- What the limit is: the one that brings the house fronts down to about the size of the next largest sheets.
- With the fronts on several sheets, those that the title does not show come right after it. This is what makes the start shorter. The sheets are asked for before the city is made (`FIRST_SHEETS`,
  `game/crates/the-game/src/page.rs`), and which fronts are in view is known only then, so part of the fetch begins later than today; whether the title is there sooner all the same is measured.

**What may not change:** a house or a person stays together on one sheet; nothing of a day she walks is seen without its picture ("load everything that can show up at that day", inbox #3062 in amber-hedgehog), and no picture changes a pixel.

**What is judged:** the largest file, and the seconds until the title and until she can walk, before and new, at 10 Mbit/s; on the phone by the player.
