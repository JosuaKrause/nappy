priority: bug
after: 2026-12-25-sandy-bunny

# calm-hedgehog — A patrol car that creeps up to her at the curb ends the day · filed 2026-12-29

**What a player would see:** she waits at the curb with the stroller out over the road. A police patrol car comes, slows down for her, creeps on toward her at under a pixel a second and ends the day without having touched her.

**Found by the assistant, not asked for by the player:** by the tests of the streets in pull request #3036. It is so in the old game and in the game in Rust, at the same places and moments.

**The player's words it goes against**, direct quote: "the only time it is okay for her to touch a car is 1) the car is not moving 2) she touches the back. everything else should be lethal immediately" (inbox #2575 in frosty-elk). **Read as** (the assistant's reading): it is a touch that ends the day, and this car does not touch her. Right after it they said "a car also shouldn't start moving if she would touch it" (inbox #2575 in frosty-elk), of a car that stands; that it holds for one that creeps is the assistant's reading too.

**The band `bug`** is the rule for a fault a refactor finds in code it carries over (inbox #1519 in breezy-magpie), not a word of the player's on this one. **It waits for the move to Rust** (sandy-bunny), since both games do it and are compared as they are: "Keep everything the same for the rewrite which makes it verifiable. After we switched over completely we can resume features etc" (amber-kestrel, "Keep everything the same").

**Beside it:** speckled-wombat (no car ever overlaps her, and touching a moving one is lethal but at its back) puts the touch in the place of the strike ahead of a car's nose, which is what ends the day here. So it may close this entry: whichever is built second is looked at with the first; neither waits for the other.

**Items.**
1. [a-car-that-waits-for-her-does-not-strike-her.md](a-car-that-waits-for-her-does-not-strike-her.md)
