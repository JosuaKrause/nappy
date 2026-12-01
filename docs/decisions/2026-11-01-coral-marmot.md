# coral-marmot — Pressing into a lowered boom off its centre line slides her round it to the hut · 2026-12-01

*(tiny-lark #931: close M100 and file the visual defects as individual items; this defect split from it,
the boom's body a disc 32 px across the carriageway.)* One branch, `feature-coral-marmot-boom-arm`.

**What is built.** `checkpoint_gate`'s body is a capsule across the street instead of the disc:
`GroundShape.segment(CHECKPOINT_BOOM_HALF_SPAN, CHECKPOINT_BOOM_RADIUS)` (20 px of spine, 12 px rounding)
with `across_its_street()`, so `BodyStance` lays its spine across the street on either way a street runs.
Nothing else about the gate changed: raised it is still ground she walks under, it inspects nobody, the
main road's booms stay up for cars.

**The numbers, and what was tried.** Her centre stands at most 18 px off the street's middle between the two
huts' bodies (each at 64 px reaching 32, her body 14), so a spine of 20 px is flat over every point she can
press the arm at. **The reach is 32 px, the disc's.** The first version was a 28 px spine rounded by 12 px,
reaching 40 px, the drawn arm from post to post (about 79 px): it broke `test_route_rig`'s "a plan past a
street door's boom goes round it", since the rig's planned crossing lane at the hut stands 48 px from the
gate and the boom's reach plus her body (54 px) then covered it. Every reach read off the row (the
planners' clearances, the rig's ground under the boom, how near she may be for the arm to stay up) stays as
it was, and the two lane tiles the disc covered have their centres on the spine, so the crowd's record of
the tiles is the same. The body is shorter than the drawn arm by its posts at either end, as the disc was.

**Measured.** `tests/test_checkpoints.gd`, "pressing into the boom off its centre line holds her flat":
walking up a street each way it runs into a real door's lowered boom at lane offsets of -16 to 16 px, she
stops the same distance from the arm (within a pixel), and with the arm raised she walks on past it. With
the disc the offsets of 16 px stop her 2.9 px nearer than at the middle and the check fails.
`docs/evidence/coral-marmot-boom-arm-2026-12-01/`: the same walk, 14 px off the middle, before (she slides
into the south gatehouse and is taken in) and after (stopped flat against the arm).

**Open to overturn.** The body's thickness (24 px) and that its ends meet the gatehouses' bodies rather than
the drawn posts: the player's words ask for a body shaped to the arm and name neither.
