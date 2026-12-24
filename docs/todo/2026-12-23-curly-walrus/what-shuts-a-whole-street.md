# What shuts a whole street

**Step 4 of the order.**

**What the player gets:** the fallen tree, the crashed cars, the burst water main, the fence round works, the fallen house front, and what lies behind the barriers of a street closed by a fallen wall or a crane are each rendered from a model. The barriers with their sign and the road dug up are in the game, and by a wider reading of the player's word a crew works at some of the roads dug up (below).

**Modelled, and putting them into the game is what is left:** the fallen tree, the fallen house front and the fallen wall behind the barriers of a shut street (pull request #2762); the crash with its people, the fence round works and the crane (pull request #2765); the burst water main (pull request #2770).

**The crew at a closed road.** The player: "road construction can be randomly with and without crew" (inbox #2736 in amber-marten). They said it of the dug-up sidewalk, which has one at half of its sites. **Read as** (the orchestrating session's wider reading, not the player's word): the road dug up from wall to wall has a crew at some sites too. It has none today. The two workers of the dug-up sidewalk (`SiteCrew`), one who digs and one who looks on, stand at some of the closed roads and not at others, by chance.

**Planned in other entries:** the crash goes into the game by the entry sunny-trout and step K of the entry golden-pelican, which hold the burnt-out cars too. The works fence is in the plan of the entry sandy-penguin (section 3.8), and the crane in its kit. Those are built there. The barricade of the last days is listed with the escape, which shows it too.

**What the player said of them,** direct quotes from `docs/playtests/2026-12-24-spry-hedgehog.md`, in the order said:
- Of the first burst water main: "for the water main don't use the previous graphic as reference. start from scratch" (inbox #2763 in spry-hedgehog).
- Of the two made from scratch: "but I'm leaning more towards B", and of B moving: "it is better than what is currently in the game. we will have to revisit it later. maybe I'll get some reference footage" · "it can go in for now" (inbox #2763 in spry-hedgehog).
- Of the fallen house front and its house: "why would there be bricks on the roof?" (inbox #2763 in spry-hedgehog).

**Read as** (the assistant's reading, not the player's words):
- Water main B, still bursting, goes into the game; A is dropped. Its second pass is the entry freckled-otter.
- A wall that fell outward leaves no brick on the roof of its house.

**They have said nothing yet** of the fallen front and wall with no brick on their broken roofs, or of what pull request #2765 shows: the crash at real size on the wide streets, the fence and the crane. None of this waits for them (inbox #2785 in velvet-sparrow): it goes into the game as built, on the pick, and what is not answered stays a question on the page (#2231).

**For putting them into the game**, read off the pictures, in pixels along the street; a body across the street is 48 today. The README of each evidence folder has the rest.
- **What lies behind barriers** is a row of `StreetFilling`, the table of what fills a whole street, and is drawn by `StreetFillingSprite`, as the barriers and the road dug up are. The row of barriers is 11 on a street running up and 17 on one running across, with the sign on the shut side 24 and 43. On a street running up, what lies between them lies nearer the barrier than mid-street, or it is out of view.
- **Fallen front and wall:** the heap, without its loose bricks, is 41 to 82 up and 64 to 128 across. The broken roof is a picture of its own, a child of the building drawn before its roof units, at most 46 deep. A house can carry it that is no power station and no front yard, has roof 74 to either side of the fall's middle (on a street running up beside the roof and not the front), no roof unit in or right before the break, and on a street running across no door of the house opposite within 60. It is asked before the fall is placed.
- **The bricks** are red, so on a street running up, where the broken house's front is seen, the heap takes the color of its house, one render per brick color; until then only a red house carries it (the orchestrating session's pick).
- **Burst main:** the water reaches from house wall to house wall, 240 on a street running across (the last 16 under the roof) and 288 on one running up. The broken ground is -58 to 56 along a street running across and -43 to 46 along one running up, from the middle of the street. The body with the water one cannot see through is a proposal of pull request #2770, -58 to 95 and -85 to 46, the cones past it.
- **Tree:** its body follows the roots, the trunk and the crown, 244 at a slant. The standing one needs a pit of 42 by 36 and room for a crown 118 wide away from a door.
- **Crash:** the cars' ground is 46 up and 71 across; both sidewalks stay open.
- **Works fence:** 93 up and 144 across.
- **Crane:** 241 along the street, wall to wall, between the barriers.

**The modelled crane replaces a pick.** The crane in the game is tall enough to show from the next street north (the record `docs/decisions/2026-10-03-cozy-raven-tawny-chipmunk.md`, proposed and not asked for), and the review item `docs/review/2026-10-03-cozy-raven-curly-osprey.md` asks the player whether that tower tells them from there that the street beyond is shut. The modelled one is lower and is not seen from there (the builder's pick, open to the player's overturn; they have not answered the question about it). The pull request that puts it in takes that question out of the review item, whose other questions stay, and its record names the pick it replaces.

**Picks open to the player's overturn:** the front and the wall fall off the house below on a street running across and off the right one on a street running up.

**The tree that falls is a big old tree one has seen standing.** The player's words, direct quotes from `docs/playtests/2026-12-23-calm-gecko.md`: of the first pictures, "so the tree across the street is not any tree that could show up anywhere in the game right now. how can it be explained?"; offered three ways to explain it, "we can put occasional big trees on upper sidewalks. let's see how that looks like. the two trees falling I'm not sure if that would be enough anyway"; and of the big old tree standing and fallen, "good now" (inbox #2752 in calm-gecko).

**Read as** (the assistant's reading, not the player's words):
- Now and then a big old tree stands among the small ones on the upper sidewalk of a street running across. The one that falls and shuts the street is one of these: on other days it is seen standing, and on that day its spot is empty.
- Two ordinary trees falling, one from each side, is out.
- A street running up has no upper sidewalk, so it is shut by something else.

**What it narrows:** their earlier rule, direct quote: "fallen trees should only be possible on streets with trees and one spot should be empty (the fallen tree's spot)" (PLAYTEST-57). Both halves stay; the streets the fallen tree can shut become those with a big old tree, where today any street with trees, running up or across, will do (`ClosurePlanner`, which names a shut street's kind, and the seals' fallen tree with it).

**The orchestrating session's picks**, open to the player's overturn: about one in every five to six blocks has one (asked with the pictures, which they answered "good now"), and it stands clear of a house's door.
