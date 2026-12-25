# What shuts a whole street

**Step 4 of the order**, what is being built of it now.

**What the player gets:** the closed road (the barrier and the sign with the roadworks behind them), the burst water main and the crashed cars are each rendered from a model. The other things that shut a street have an item each: [the-fallen-house-front-and-wall.md](the-fallen-house-front-and-wall.md), [the-big-old-tree-that-falls.md](the-big-old-tree-that-falls.md), [the-works-fence.md](the-works-fence.md) and [the-crane.md](the-crane.md).

**Modelled, and putting them into the game is what is left:** the barrier and sign of a shut street with the roadworks behind them (pull request #2762); the crash with its people (pull request #2765); the burst water main (pull request #2770).

**Planned in another entry:** the crash goes into the game by the entry sunny-trout and step K of the entry golden-pelican, and is built there.

**What the player said of them,** direct quotes from `docs/playtests/2026-12-24-spry-hedgehog.md`, in the order said:
- Of the barricades of a shut street in a zigzag: "why the zig zag?" (inbox #2763 in spry-hedgehog), and of three rows: "A, straight but put the sign behind the barrier. sign angle is okay" (inbox #2763 in spry-hedgehog).
- Of the dark heap behind them: "also what is the black pile of rubble?" (inbox #2763 in spry-hedgehog).
- Of the first burst water main: "for the water main don't use the previous graphic as reference. start from scratch" (inbox #2763 in spry-hedgehog).
- Of the two made from scratch: "but I'm leaning more towards B", and of B moving: "it is better than what is currently in the game. we will have to revisit it later. maybe I'll get some reference footage" · "it can go in for now" (inbox #2763 in spry-hedgehog).
- Of the closed road with the barricades and sign changed: "this can go in but look at the references on how things look like when you dig up the road a little bit" (inbox #2763 in spry-hedgehog).

**Read as** (the assistant's reading, not the player's words):
- The barricades stand in one straight row, the sign behind it at the angle shown.
- The closed road goes in with its barricades and sign. Its trench follows the photos of dug-up streets (`docs/reference/street-dig-pipes-and-cables-01.jpg`, `street-dig-fenced-01.jpg`): the cut edge of the road, several pipes, cables, timber, sand and gravel. A small pass, not a new design.
- The black heap did not read; the road taken out of the trench lies there in a few large flat pieces with their yellow line (the orchestrating session's pick; it is in the picture they answered with "this can go in").
- Water main B, still bursting, goes into the game; A is dropped. Its second pass is the entry freckled-otter.

**Of the crash of pull request #2765 they said that their earlier words had not been carried out**: "I already gave feedback to the car crash before" · "No my earlier feedback was that the arms were too thin." (inbox #2788 in olive-lemur). Those words, and the one other that is open, are "the arms of the other guys from the crash on the sidewalk (guy taking photos and the other one) have weirdly thin arms" and "the steam coming out of the car wrecks can be a bit faster" (inbox #2350 in woolly-elk). **Open, and being built**: both go in with the crash (the entry sunny-trout, branch `feature-sunny-trout-the-crash-in-the-game`). The crash does not wait for a yes (inbox #2785 in velvet-sparrow), and what is not answered stays a question on the page (#2231).

**For putting them into the game**, read off the pictures, in pixels along the street; a body across the street is 48 today. The README of each evidence folder has the rest.
- **Barrier:** the row is 11 on a street running up and 17 on one running across, with the sign 24 and 43, the sign on the shut side on both.
- **Trench:** between the barriers, no body of its own. On a street running up it lies nearer the barrier than mid-street, or it is out of view; on one running across it keeps clear of a door.
- **Burst main:** the water reaches from house wall to house wall, 240 on a street running across (the last 16 under the roof) and 288 on one running up. The broken ground is -58 to 56 along a street running across and -43 to 46 along one running up, from the middle of the street. The body with the water one cannot see through is a proposal of pull request #2770, -58 to 95 and -85 to 46, the cones past it.
- **Crash:** the cars' ground is 46 up and 71 across; both sidewalks stay open.
