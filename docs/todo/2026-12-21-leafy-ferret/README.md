priority: next

# leafy-ferret — The bake cuts every picture to its outline and keeps its offset · filed 2026-12-21

**Nobody asked for this in so many words.** It comes from the player's question about the walk in 32 pictures, direct quote: "if for all moving entities that are humans we do this what are the estimated costs?" (inbox #2552 in fluffy-koala; the playtest file is `docs/playtests/2026-12-21-fluffy-koala.md`), and from what the assistant then measured.

**What was measured** (on pull request #2548 at 471926a37): much of each picture on the sheets is empty canvas. The walks of the policeman, the guard and the robber add 11.2 MB in memory as they are and 5.2 MB cut to their outlines. The sheets of events, men and shadows are 31.3 MB with them and 20.4 without.

**Items.**
1. [the-bake-trims-and-the-reader-puts-the-offset-back.md](the-bake-trims-and-the-reader-puts-the-offset-back.md)

**Beside feathery-walrus** (the shadow sheet is one eight-bit channel): both save memory on the sheets and both change the bake, neither needs the other, and whichever lands second merges the first.

**Proposed, not asked for:** the entry, and the band `next`.
