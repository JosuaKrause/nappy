# Where a parked vehicle stands, and what hits her beside it

**What the player gets:** a parked vehicle that looks as shut as it is, and no way to slip past it unhurt: pressed against its street side she gets hit by a car that comes.

**The player's words it rests on** are in [README.md](README.md), from inbox #2554 in fluffy-koala, inbox #2572 in frosty-elk and inbox #2575 in frosty-elk.

**Where it stands**, on the new streets, with the moving van (54.4 px wide, 35 px deep as seen on a street running across) as the example. The px are the assistant's, worked out from the code of pull request #2511 and not played:

| | Its place | Free toward the street | Free toward the wall |
|---|---|---|---|
| A street running across (sidewalk 72 px), upper sidewalk | C, 12 px lower than the middle | 6.5 | 30.5, hidden behind it |
| The same, lower sidewalk | B, 6 px lower than the middle, its wheels just above the edge of the roof below | 24.5, hidden behind it | 12.5 |
| A street running up (sidewalk 80 px) | the middle | 12.8 | 12.8 |

For a vehicle of another size on a street running across the reading is that the free strip in front of it is kept and not the number of px it is moved by: the same strip to the curb on the upper sidewalk, the same place above the roof's edge on the lower one.

**The places, the strips hidden behind a vehicle and the repair van's cones are in the game** (`tools/decisions.sh golden-pelican-curly-tapir`); what is left is what hits her beside it, and the check of that on load.

**What shuts the rest.** She needs 28 px. **The two strips hidden behind the vehicle on a street running across are shut by its body**: on the upper sidewalk up to the wall, on the lower one up to the curb.

**What hits her** is the entry speckled-wombat's: a moving car that touches her with its front or its side. Her middle stays 14 px (her radius) from a body, so pressed against the van's street side it is 7.5 px past the curb on the upper sidewalk, 14 on the lower one and 1.2 on a street running up. A car's side passes about 9 px from the curb, 8.6 on a street running up, and she reaches 14 px to each side, so it touches her in all three. If speckled-wombat has the cars drive some 5 px further from the curb, the touch on a street running up is by about 1 px, so that place is measured again on what is built.

**The repair van's cones.** A row of them on the road beside the curb, along the van's street side, one tipped over. Their footprint is in her way as the van's is, so whoever goes round them does it on the road, where a car hits her. No other parked vehicle has them. The van and its worker are in the game (the records golden-pelican-curly-tapir and silver-alpaca); the cones' place and footprint in the game are this item's.

The row is made (`docs/evidence/silver-alpaca-the-worker-goes-up-and-down-2026-12-21/`, the record silver-alpaca): one picture with its shadow for each direction, laid on the edge of the road beside the middle of van and site. `cones.json` there has what each cone covers. Which one lies tipped over, and which way, differs between the views, so the footprint does too. What to look at:

- **On a street running up the cones reach 7.8 px from the curb.** A car of the crowd on its line passes them by 0.8, so one that is off its line brushes them. Whatever is wider than 48.4 and drives in the middle of its lane goes over them: the army truck and the unmarked van (49.4), the fire truck (53.2) and the mail truck (54.4). None of it may show. If speckled-wombat has the cars drive further from the curb, both are measured again.
- **On the lower sidewalk of a street running across** the van hides most of its cones from the viewer.

**The check.** On load (`EventDef.validate()`, `SidewalkStance`), for every vehicle that parks, on both kinds of street and both sidewalks: no way of 28 px on the wall side, and pressed against its street side, or against its cones, she is where a car in the near lane touches her. The truck that backs into a yard, whose nose is at the curb, is held by it too. A row that fails is refused.

**What it changes elsewhere:** the stance in golden-pelican's, curly-marmot's (section 5) and sandy-penguin's (3.4) plans; `tests/test_sidewalk_is_shut.gd`.

**Proposed, not asked for** (the assistant's, open to the player's overturn): the bodies that reach past the picture's own footprint; the check on load. The plainer alternative to the bodies is the vehicle's footprint alone, which leaves 30.5 px behind the van on the upper sidewalk, enough for her.

**What is judged:** by the player, in the game: a pair of vans on each kind of street, whether they look shut, and what happens to her when she tries the street side; and the repair van with its cones.
