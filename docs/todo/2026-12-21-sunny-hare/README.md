priority: now
after: 2026-12-14-golden-pelican
after: 2026-12-21-fluffy-otter
after: 2026-12-22-speckled-wombat
after: 2026-12-25-sandy-bunny

# sunny-hare — She cannot sneak past a parked vehicle unhurt, and where one stands on its sidewalk · filed 2026-12-21

**The player's words** (the playtest file is `docs/playtests/2026-12-21-fluffy-koala.md`). Of a picture of moving vans parked in pairs, one on the upper and one on the lower sidewalk of a street running across the screen, direct quote: "Moving vans in the streets -- the horizontal sidewalk position is too high up on both sides" (inbox #2554 in fluffy-koala). Then, direct quote: "the position makes it look like one could sneak past with the stroller -- we don't want to give that impression. we can move closer to the street nobody would try to go behind because it doesn't look like it would fit in the first place. both sides shouldn't fit anyway" (inbox #2554 in fluffy-koala). Of the ice cream truck: "position on horizontal sidewalk has the same issue" (inbox #2557 in fluffy-koala).

**Where, on a street running across.** Shown the van in the middle of its sidewalk (A) and 6 (B), 12 (C) and 18 px (D) lower, direct quote: "C. D is on the curbstones which doesn't look right the others are too high -- there is not enough room to go above, right?" and, of the lower sidewalk, "I agree with B on the lower one" (inbox #2554 in fluffy-koala).

**The rule**, direct quotes, in the order said: "just confirming not enough room on the wall sides in both cases"; "one test is can the player sneak past it on the street side while being impossible to hit by cars?"; "since there is no physical barrier preventing it we need to make sure that the player would get hit by the car if they go along the trucks side"; "pressed against the truck" (inbox #2554 in fluffy-koala).

**Where, on a street running up the screen: the middle.** 9 px closer to the street, of which the player had said "the vertical fix, if necessary, works well" (inbox #2554 in fluffy-koala), is out. Of the vans standing there, and 2 px lower than C on the upper sidewalk of a street running across, direct quotes: "hmm, this leaves a gap on the other side vertically and horizontally it is parked on the curbstone. is there another way to pass the sneak test?"; "or actually can we move it back but just extend the car hitbox to the side a bit? getting clipped by a car is not great" (inbox #2572 in frosty-elk, `docs/playtests/2026-12-22-frosty-elk.md`); and "move it back -- means move the vans to the position we initially agreed upon" (inbox #2575 in frosty-elk).

**The repair van and its cones** (inbox #2572 in frosty-elk). Of the van 12 px lower on a street running across and in the middle on one running up: "correct position -- assuming it passes the sneak test (you get hit by a car if you try to sneak past) otherwise looks good". Shown a row of cones along its street side, on the sidewalk or on the road: "Cones on the road it is. draw one of them tipped over and it's perfect". Asked whether the other parked vans get cones too: "I remember they didn't have the gap problem. but let's look again. cones make sense for the sewer van". Of the tipped one on a street running up, which lay along the row: "vertical the cone should fall towards the curb", "otherwise it just looks like an upside down floating cone" and "you can just use the horizontal tipped cone, no?" (inbox #2582).

**Read as** (the assistant's reading, not the player's words):
- Whoever walks along the street side of a parked vehicle, pressed against it, is where a passing car hits her. She has no way past on the wall side either, and no strip beside the vehicle looks like a way. A strip of 22 px at the wall does not: "it clearly doesn't allow for squeezing through" (inbox #2572 in frosty-elk).
- A street running across: C on the upper sidewalk and B on the lower one, for every vehicle parked there and not the moving van alone.
- A street running up: the middle of the sidewalk.
- What makes sneaking past deadly is what a car does when it touches her, and not a place closer to the street: the entry speckled-wombat (no car ever overlaps her, and touching a moving one is lethal but at its back).
- The repair van alone has cones. They stand on the road beside the curb along its street side, one of them lying on its side, and they are in her way like the van. The tipped one lies with its tip toward the curb on a street running up: "vertical the cone should fall towards the curb" (inbox #2582 in plush-magpie).

**What it replaces**, with the player's agreement in the words above: "make sure the van is in the _middle_ of the sidewalk otherwise it looks odd" (inbox #2369 in spotted-lark) and "center" (inbox #2497 in plush-beaver), on a street running across. On a street running up both hold. What the second goes on to ask, that a parked vehicle "needs to read as fully blocked", holds and is the reason for this one. The rule that a vehicle's place is measured by its footprint and not by its picture holds too.

**Items.**
1. [where-it-stands-and-what-hits-her-beside-it.md](where-it-stands-and-what-hits-her-beside-it.md)

**The order.** It comes after golden-pelican (vehicles and streets at real size), since the gaps beside a vehicle are measured on real sizes, after fluffy-otter (a roof reaches 16 px over the sidewalk), since B on the lower sidewalk is set by that roof's edge, and after speckled-wombat, without which she gets past unhurt.

**Proposed, not asked for:** the band `now` and the order, the assistant's; and the mechanisms the item marks.
