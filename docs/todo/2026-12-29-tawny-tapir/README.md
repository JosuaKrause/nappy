priority: bug
after: 2026-12-25-sandy-bunny

# tawny-tapir — Something appears or goes before her eyes · filed 2026-12-29

**What a player would see:** a car that was not there stands in the picture; a dog she has shaken off is gone while she looks at it.

**Found by the assistant, not asked for by the player:** by the test of pull request #3075, which walks and runs her about real days and asks at every step whether anything came or went inside the picture. The first two are in both games, shown by a run of each on the same keys. The third is a list of moments nobody has looked into.

**The player's words it goes against**, direct quotes: "I don't want any pop in" · "just to be clear objects don't spawn "at the edge of the screen" they spawn *offscreen*" (olive-hedgehog #598). **Read as** (the assistant's reading): nothing goes in her sight either. `docs/EVENTS.md`, "Going away", has it as a rule: "Nothing vanishes while you are looking at it."

**The band `bug`** is the rule for a fault a refactor finds in code it carries over (inbox #1519 in breezy-magpie), not a word of the player's on this one. **It waits for the move to Rust** (sandy-bunny), since both games do it and are compared as they are: "Keep everything the same for the rewrite which makes it verifiable. After we switched over completely we can resume features etc" (amber-kestrel, "Keep everything the same").

**Beside it:** misty-gecko (a truck of day 13's column turns on the spot and vanishes in sight) breaks the same rule. The truck is taken away by the same six-second end as the dog of item 2, so whoever mends that end looks at both; that the truck turns and leaves the road has a cause of its own.

**Items.**
1. [a-queued-car-is-not-pushed-back-into-the-picture.md](a-queued-car-is-not-pushed-back-into-the-picture.md)
2. [a-dog-that-gave-up-leaves-her-sight-first.md](a-dog-that-gave-up-leaves-her-sight-first.md)
3. [what-comes-and-goes-in-other-cities.md](what-comes-and-goes-in-other-cities.md)
