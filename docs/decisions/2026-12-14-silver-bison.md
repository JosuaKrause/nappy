# silver-bison — The unmarked van's body is 46 by 26, as drawn · 2026-12-14 · not from an entry


No queue item: a repair of one call, found while the blocking shapes were taken from the models (the entry velvet-magpie).

**What was wrong.** `_abduction()` built the unmarked van's body with `GroundShape.segment(VAN_BODY_RADIUS, VAN_BODY_HALF_LENGTH)`, but the factory takes the half length first, so the capsule had a spine of 11 and a rounding of 14: 50 long and 28 across, where its comment said 50 by 22. Every other call of `GroundShape.segment()` under `src/`, `GroundShape.band()`'s own included, has its arguments in order.

**What it is now.** The rule `docs/EVENTS.md` states for a car that drives is that the body is its drawn ground contact, measured as the fire engine's and the patrol car's are: the side picture's body from bumper to bumper (`unmarked_van.svg`, x 2 to 48, 46px; 50 is the file's canvas) and the front and back pictures' body from flank to flank (`unmarked_van_front.svg`, x 4 to 30, 26px; the tyres are pictures of their own and the canvas is 34). So the body is 46 by 26: a 13px capsule round a 20px spine, `VAN_BODY_RADIUS` 13 and `VAN_BODY_HALF_LENGTH` 10. Swapping the arguments alone would have given 50 by 22, narrower than the picture in its front and back views. One capsule serves every heading, though a capsule has no corners: laid at 45 degrees it is 40px across the screen, where the diagonal views' picture is about 48px, so the picture overhangs it by about 4px a side. That is the widest overhang of the three vehicles (the patrol car's capsule is about 2px a side under its body, the fire engine's none), and small enough that one size serves.

**How it squares with the entry velvet-magpie.** That entry says no shape in the game changes before its comparison of the shapes taken from the new models is shown, and that each is a change of its own after the player's yes. This one is measured from the picture as it is drawn today, under a rule the docs already state, and repairs a call; it takes nothing from a model. That line of the entry is the filer's proposal. The arguments were not only put in order: both numbers were chosen anew, from the pictures (46 by 26, not the comment's 50 by 22). Open to the player's overturn.

**What follows from the body, and nothing else moves.** Each is 1 or 2px and none shortens her warning.
- The picture stands higher: its bottom is `spine * |heading.y| + rounding` below the van's centre (`EventLook.body_anchor()`), so it moves up 1px going east or west (14 to 13), 1.7px on a diagonal (21.8 to 20.1) and 2px going north or south (25 to 23).
- The van's nose is 23px ahead of its centre, was 25: where it stops for her, for a red light and for a zebra.
- The strip in front that strikes her is 1px narrower on each side; the horn's and the strike's lead are measured from the touch, so the warning lasts as long as before.
- The shadow ovals follow the body.
- Its man gets out 23px from the van's middle line, was 24, and his least gap to her is measured from her, so it is unchanged.
- It obstructs nothing (a car that drives has `obstructs_within()` zero) and 26px stays inside its 32px lane, so placement and the route checks count it as before.
- `docs/COSTS.md` is unchanged (`tools/cost-table.sh --check`): the van's field is priced from its centre.

**Held by** `_test_the_unmarked_vans_body_is_as_long_and_wide_as_its_picture` in `tests/test_event_views.gd`, which compares the capsule of the raid's van and the escape's van with the ink of the van's pictures on the baked events page, within a pixel once the outline's pixel on each side is taken off. It fails on the original code (50 by 28) and on the swapped call (46 by 20; a wrong order leaves the length and makes the width wrong), and on the comment's 50 by 22. `docs/evidence/silver-bison-van-2026-12-14/` has the van with its shadow going east, south-east and south, before above and after below, large and at the size on screen (made by `tests/probes/silver_bison_van_sheet.gd`).

**The factory's two sizes in a row.** `segment(half_length_in, radius_in)` names its parameters and both are floats, so nothing refuses the wrong order; a check that the half length is not below the radius would refuse the patrol car, whose spine (9) is shorter than its rounding (12) and which is right. Nothing was added.

**Open to the player's overturn:** that the picture's drawn body (46 by 26) and not the comment's 50 by 22 is the van's size.
