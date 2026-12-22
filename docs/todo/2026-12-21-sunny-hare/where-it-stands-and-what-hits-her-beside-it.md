# Where a parked vehicle stands, and what hits her beside it

**What the player gets:** a parked vehicle that looks as shut as it is, and no way to slip past it unhurt: pressed against its street side she gets hit by a car that comes.

**The player's words it rests on** are in [README.md](README.md), all from inbox #2554 in fluffy-koala.

**Where it stands**, on the new streets, with the moving van (54.4 px wide, 35 px deep as seen on a street running across) as the example. The px are the assistant's, worked out from the code of pull request #2511 and not played:

| | Its place | Free toward the street | Free toward the wall |
|---|---|---|---|
| A street running across (sidewalk 72 px), upper sidewalk | C, 12 px lower than the middle, and 2 px more | 4.5 | 32.5, hidden behind it |
| The same, lower sidewalk | B, 6 px lower than the middle, its wheels just above the edge of the roof below | 24.5, hidden behind it | 12.5 |
| A street running up (sidewalk 80 px) | B, 9 px closer to the street | 3.8 | 21.8 |

For a vehicle of another size the reading is that the free strip in front of it is kept and not the number of px it is moved by: the same strip to the curb on the upper sidewalk and on a street running up, the same place above the roof's edge on the lower one.

**What shuts the rest.** She needs 28 px. **The two strips hidden behind the vehicle on a street running across are shut by its body**: on the upper sidewalk up to the wall, on the lower one up to the curb. Pressed against that body on the lower sidewalk her middle is 14 px past the curb.

**What hits her.** Her middle stays 14 px (her radius) from a body. **A car strikes as wide as it is drawn**, where it strikes 14 px each side of its line today: 15 px each side on a street running across, so she is hit from 9 px past the curb. By the same sum a car 46.6 px wide on a street running up, its line 32 px from the curb, hits her from 8.7 (the filer's arithmetic). At the places above her middle is 9.5 px past the curb on the upper sidewalk, 14 on the lower one and 10.2 on a street running up, so a car hits her in all three; on the upper sidewalk and on a street running up the margin is 0.5 and 1.5 px, so both are measured again on what is built.

**The check.** On load (`EventDef.validate()`, `SidewalkStance`), for every vehicle that parks, on both kinds of street and both sidewalks: no way of 28 px on the wall side, and pressed against its street side her middle is where a car in the near lane strikes. The truck that backs into a yard, whose nose is at the curb, is held by it too. A row that fails is refused.

**What it changes elsewhere:** the stance in golden-pelican's, curly-marmot's (section 5) and sandy-penguin's (3.4) plans; `tests/test_sidewalk_is_shut.gd`; and every crossing, since a wider strike reaches her on every road and not only beside a vehicle. What that does to a crossing's fairness, the horn's lead included, is measured before it is kept (**crowd-traffic**, **balance**).

**Proposed, not asked for** (the assistant's, open to the player's overturn): the 2 px more on the upper sidewalk; that cars strike as wide as they are drawn; the bodies that reach past the picture's own footprint; the check on load. The plainer alternative to the wider strike is ground shut past the curb beside each vehicle, which stops her at nothing she can see. And if golden-pelican's step that draws the parked vehicles at real size has not been built when this is picked up, it can take these places at once in place of the middle.

**What is judged:** by the player, in the game: a pair of vans on each kind of street, whether they look shut, and what happens to her when she tries the street side.
