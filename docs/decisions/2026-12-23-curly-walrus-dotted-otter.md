# curly-walrus — The roadblocks, and the checkpoint's booths and boom, are drawn from their models · 2026-12-24

**What was built.** One kit of what the police and the army put across a street (`BarrierKit`), rendered from models at 25 px to a
metre: the pieces of a roadblock (`RoadblockPieces` lays them over the ground its body closes), a checkpoint's booth on each of the
four sidewalks with its door shut and open, and the boom in six pictures. Every body, warning, noise and place stays what it was.
The drawings they replace are in `docs/evidence/archive/rejected-graphics/the-roadblocks-and-the-checkpoint-2026-12-24/`.

**Of the player's words, what decided the look** (direct quotes):

- "there are two kinds of roadblocks. one that is open and one that is closing the street" (inbox #1491 in silky-lemur). The sign
  stands on the closing kind alone. Rejected: one road piece for both, which had the open one say ROAD CLOSED beside a sidewalk she is
  meant to take.
- "A, straight but put the sign behind the barrier. sign angle is okay" (inbox #2763 in spry-hedgehog), said of a closed street's
  barricades. That it holds for a roadblock is a reading. On a street running across people come from both sides, so there is a sign
  on either side, each turned to whoever comes from beyond the row. Rejected: each sign turned to the one who meets it first, which
  is the sign before the barrier.
- "policemen get switched to guardman on day 9." (inbox #591 in olive-hedgehog), said of the pursuer on foot. The man at a
  roadblock is read from the same rule (`EventSurroundings.guards_walk_the_city()`).
- "We should us "gatehouse" instead of "hut"." (inbox #436 in minty-hedgehog). Her thought now says "I can walk through the
  gatehouse."; the names in the code stay.
- "also the guards are on top of the barrier?" (PLAYTEST-135). On a street running across the men stand 46 px from the row's middle,
  where they stood 23, which is inside the army's wire. Behind the closing one on a street running up he stands 30 px to the side,
  where the sign would hide him.

**What moving the men changes, measured beside main**: how far off he sees her and how long he warns are the same to the pixel and
the hundredth of a second, since both are read from the row's middle: 224 px and 1.78 s, straight at him. Who turns away within the
warning gets away as before. Only who walks on through the whole warning meets him nearer: he sets off 13 px from her where it was
36, on a street running across, which is what it always was on one running up.

**The checkpoint's guard stands on the boards laid for him**, on the other side of the booth's front than before, since the boom's
cabinet covers the old place. Which guard raises his hand is chosen by whose raised hand she sees whole; walking straight
across under the boom she sees the far one's on both kinds of street, as before.

**Found and corrected on the way:**

- A higher booth counted as met from farther off, since the box that says so was read from the picture. The three have sizes of
  their own for it (`EventPictures.BARRIER_STANDS_AS`, `BOOTH_STANDS_AS`, `BOOM_STANDS_AS`), the old drawings'.
- The lamps of the booth and the boom were painted lit and shone in the blackout. Each has a picture with its lamps out, switched with
  the street lamps (`EventManager.switch_power()`).

**Picks of the builder and the orchestrating session, open to overturn:** the day the barriers change hands (13); the boom's hinge on
the upper curb of a street running across, since an arm raised at the lower one lies over the road it has opened; the booth's height;
no sign at all on the open roadblock; no steps of a roadblock being set up, since none is set up in her view; the policeman's jog of
8 pictures, as many as the guard's.

**What is not done:** the small motion of the men at their posts (jolly-penguin).
