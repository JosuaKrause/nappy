priority: bug
after: 2026-12-25-sandy-bunny

# tawny-tapir — Something appears or goes before her eyes · filed 2026-12-29

**What a player would see:** a car that was not there stands in the picture; a dog she has shaken off, or the guard who ran after her, is gone while she looks at him; a mouse jumps back to the wall before it runs.

**Found by the assistant, not asked for by the player:** by the test of pull request #3075, which walks and runs her about real days and asks at every step whether anything came or went inside the picture. **Both games do all of it.** On 2026-12-29 the same walk was asked of 50 cities, all 14 days of each, 100 s a day: 241 moments. Of 101 of them the old game was run on the same keys, and in 100 it does the same in the same step at the same place. The one left is a push in a queue of cars, which both games do elsewhere.

**The player's words it goes against**, direct quotes: "I don't want any pop in" · "just to be clear objects don't spawn "at the edge of the screen" they spawn *offscreen*" (olive-hedgehog #598). **Read as** (the assistant's reading): nothing goes in her sight either. `docs/EVENTS.md`, "Going away", has it as a rule: "Nothing vanishes while you are looking at it."

**The band `bug`** is the rule for a fault a refactor finds in code it carries over (inbox #1519 in breezy-magpie), not a word of the player's on this one. **It waits for the move to Rust** (sandy-bunny), since both games do it and are compared as they are: "Keep everything the same for the rewrite which makes it verifiable. After we switched over completely we can resume features etc" (amber-kestrel, "Keep everything the same").

**Looked into, and right as they are:** the checkpoint's guard who stands at his hut once she has gone under the boom ("Or guards that pursue her should spawn at the huts", 2026-09-24, in `docs/EVENTS.md`); the man who gets out of a van or a patrol car and back in, until its door opens (pebbly-egret); the neighbor who goes in at a door or a hut; and a walker who makes room at once for a cyclist or a charging dog ("a charging dog doesn't care but a pedestrian doesn't want to get overrun", #884 in plaid-raven). A cat came in 1 px inside the picture's edge once, which nobody sees.

**Beside it:** misty-gecko (a truck of day 13's column turns on the spot and vanishes in sight) breaks the same rule. The truck is taken away by the same six-second end as the dog of item 2, so whoever mends that end looks at both; that the truck turns and leaves the road has a cause of its own.

**Items.**
1. [a-queued-car-is-not-pushed-back-into-the-picture.md](a-queued-car-is-not-pushed-back-into-the-picture.md)
2. [a-dog-that-gave-up-leaves-her-sight-first.md](a-dog-that-gave-up-leaves-her-sight-first.md)
3. [the-guard-of-a-checkpoint-leaves-her-sight-first.md](the-guard-of-a-checkpoint-leaves-her-sight-first.md)
4. [a-mouse-runs-from-where-it-waits.md](a-mouse-runs-from-where-it-waits.md)
5. [the-garbage-does-not-change-in-sight.md](the-garbage-does-not-change-in-sight.md)
6. [the-test-walks-more-cities.md](the-test-walks-more-cities.md)
