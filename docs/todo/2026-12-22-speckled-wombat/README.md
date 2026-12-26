priority: now
after: 2026-12-14-golden-pelican
after: 2026-12-25-sandy-bunny

# speckled-wombat — No car ever overlaps her, and touching a moving one is lethal but at its back · filed 2026-12-22

**The player's words** (the playtest file is `docs/playtests/2026-12-22-frosty-elk.md`). Of parked vans moved closer to the street so that a car hits whoever sneaks past them, direct quote: "or actually can we move it back but just extend the car hitbox to the side a bit? getting clipped by a car is not great" (inbox #2572 in frosty-elk). Then, answering the assistant's reading, which had kept everybody on the sidewalk safe "even right at the curb", direct quote: "yeah no a car should not be allowed to overlap her at all. the only time it is okay for her to touch a car is 1) the car is not moving 2) she touches the back. everything else should be lethal immediately"; and right after: "a car also shouldn't start moving if she would touch it" (inbox #2575 in frosty-elk).

**The rule as shown has their yes** (the playtest file is `docs/playtests/2026-12-22-merry-alpaca.md`).
Of the clips of it in the game (a car that waits, a car touched from behind, a lethal touch), which
still stood at the top of the page of the new graphics, direct quote: "New: your car rule in the
game - I approved that already, no?" (inbox #2618 in merry-alpaca). **Read as** (the assistant's
reading, not the player's words): the car rule as the three clips show it is approved, likely by
their "Everything else looks good" (inbox #2613 in merry-alpaca), said while the clips stood there.

**Which vehicles it holds for.** Asked whether the fire truck, the police car and the army trucks should be deadly at the front and side too as soon as they move, direct quote: "new car rule should apply generally. the side is okay came from the smaller draw size earlier -- now this problem doesn't exist anymore" (inbox #2583 in plush-magpie, `docs/playtests/2026-12-22-plush-magpie.md`).

**Read as** (the assistant's reading, not the player's words):
- No car ever stands or drives on the ground she stands on. Overlap is of the ground, not of the pictures: she may be hidden behind a car's picture, as behind a house, and that is no touch.
- Touching a car is harmless in two cases: the car does not move, or it is its back she touches. There it stops her as a wall does.
- Touching a moving car anywhere else, its front or its side, ends the day at once, whoever moved into whom, and on the sidewalk's edge as on the road.
- A standing car does not set off while she touches it or stands where it would touch her.
- "A car" is every vehicle that drives: the cars of the traffic, the fire truck, the police car, the army trucks of the convoy, the unmarked van and any other. The cyclist is not one: no word names him, and his own rule stays.

**What it replaces:** the record grassy-alpaca, "A crowd car is lethal only in front of it while it drives", from the player's "cars should only be lethal in front of them while they're driving. if they're standing still they are good. except for noise" (inbox #433 in minty-hedgehog). A moving car's side is lethal now along its whole length. That a standing car and a car driving away from her are harmless stays, and so does the noise.

**What it replaces of the events' vehicles**, by the player's "the side is okay came from the smaller draw size earlier -- now this problem doesn't exist anymore" (inbox #2583 in plush-magpie):
- The police car: the record sunny-finch, "The police car is solid in every state and lethal only in front while it drives", which the player took with "yes to the police car hitbox" (inbox #648 in leafy-puffin). It says that nothing strikes "beside it".
- The fire truck: the record jolly-hare, "The fire truck is lethal in front while it drives and solid parked": "While it drives its route it is lethal only in front of it, after a car's 1.6s warning, and never beside or behind; its flank stops her." It rests on the player's "the fire truck has no collision at all -- I can walk through it without it being lethal" (inbox #558 in calm-kestrel) and their choice of "Lethal driving, solid parked".
- The army trucks, which cost her on a pass and never end a day, and the unmarked van, which strikes in front only: while they move, their front and their sides end the day.

Standing, every one of them is solid and harmless to touch.

**The assistant's care:** what the rule does to day 13 and to the escape, where the convoy drives, is measured before it is kept.

**Items.**
1. [what-touching-a-car-does.md](what-touching-a-car-does.md)

**The order:** after golden-pelican (vehicles and streets at real size), since what touches her is measured on real sizes. sunny-hare (where a parked vehicle stands, and that she cannot sneak past it unhurt) waits on this one.

**All of golden-pelican's steps left, H, I, J and K, come before this rule.** It is the orchestrating session's pick, open to the player's overturn, told to them in the chat, where they did not object. It reads "move what we have already in the game so we don't constantly get old versions of things in mockups" (inbox #2706 in spry-marten, the playtest file `docs/playtests/2026-12-23-spry-marten.md`), which does not name the car rule, as putting the vehicles at real size into the game first, over the reading of their earlier word on the order (inbox #2611 in quiet-quail) that the car rule is built with the switch to the new graphics beside it. The `after:` line says the same. Pull request #2640, which builds this rule, was open when that was filed.

**It waits for the game in Rust** (sandy-bunny, the whole game moves to Rust): pull request #2640 stays open and is brought up to date after the switch.

**Open as well:** whether cars keep further from the curb, in the item.

**The band `now` is the filer's proposal**; the player named no band.
