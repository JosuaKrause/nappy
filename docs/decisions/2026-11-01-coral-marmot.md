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
walking up a street each way it runs into a real door's lowered boom at lane offsets of -30 to 30 px with the slide, she
does not get past, rests inside the boom's reach of the street's middle, stops the same distance from the arm
where its side is flat under her (within a pixel), and with the arm raised she walks on past it. With
the disc the offsets of 16 px stop her 2.9 px nearer than at the middle and, slid out to ±30 px, she rests at
exactly 32 px, so the check fails.
`docs/evidence/coral-marmot-boom-arm-2026-12-01/`: the same walk, 14 px off the middle, before (she slides
into the south gatehouse and is taken in) and after (stopped flat against the arm).

**The shadow, and the ground the rigs stand it on.** The shadow is derived from the body, so the capsule casts a band along the arm (across the carriageway) instead of the disc's oval, and it did so raised too: a band across an empty road under the upright pole. The raised arm now casts the 32 px oval as before (`CheckpointLook` overrides `shadow_outlines()`, `shadow_ovals()` and `shadow_polygons()` while `is_raised()`, so the debug shadow layer agrees); the other option, a band along the raised pole, was not taken. `raised-arm.png` in the evidence folder shows it. And `across_its_street()` lays the spine across the street only on a street: on open ground with no street (`WorldMap.open_ground()`, a junction tile) `BodyStance._stands_side_on()` falls back to the body's facing, which for a boom is the street's along-axis, so the arm lay along the road. The suite's door rig and five other gate cases stood the door on open ground (where under the disc orientation did not matter), so they now stand it on hand-drawn ground with a street (`tests/east_west_street.gd`, new `tests/north_south_street.gd`) and the door rig checks the arm lies across it. `body_spec.gd`'s `Lie.ACROSS` and `body_stance.gd`'s `_stands_side_on()` say the lay is the boom's too and a street's only.

The new test walks with the slide the game applies (`move_and_collide()`, then the remainder slid along the normal) at offsets out to ±30 px, since the slide is the defect: on the disc every off-centre walk rested at exactly 32 px off the middle, the edge of where a gatehouse's hold starts; on the arm she rests at about 26 px, inside it, and never gets past.

**Open to overturn.** The body's thickness (24 px) and that its ends meet the gatehouses' bodies rather than
the drawn posts: the player's words ask for a body shaped to the arm and name neither.
