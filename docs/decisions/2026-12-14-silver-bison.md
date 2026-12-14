# silver-bison — The unmarked van's body is 46 by 26, as drawn · 2026-12-14 · not from an entry


No queue item: a one-line slip found while the blocking shapes were taken from the models (the entry velvet-magpie).

**What was wrong.** `_abduction()` built the unmarked van's body with `GroundShape.segment(VAN_BODY_RADIUS, VAN_BODY_HALF_LENGTH)`, but the factory takes the half length first, so the capsule had a spine of 11 and a rounding of 14: 50 long and 28 across, where its comment said 50 by 22. Every other call of `GroundShape.segment()` under `src/` (the fire engine, the patrol car, the checkpoint boom, the bench, the swing frame, the closure marker, the cars' shadow) has its arguments in order; the van's was the only one swapped.

**What it is now.** The comment's own rule is that the body is the drawn ground contact, measured as the fire engine's and the patrol car's are: the side picture's body from bumper to bumper (`unmarked_van.svg`, x 2 to 48, 46px; the file's 50px is its canvas) and the front picture's body from flank to flank (`unmarked_van_front.svg`, x 4 to 30, 26px; its tyres reach 2 to 32 and the front and back views are 34px canvases). So the body is 46 by 26: a 13px capsule round a 20px spine, `VAN_BODY_RADIUS` 13 and `VAN_BODY_HALF_LENGTH` 10. Swapping the arguments alone would have given 50 by 22, narrower than the picture in its front and back views. One number serves every heading; the diagonal views' ground contact (about 48px across the screen) fits the same capsule.

**What follows without another number moving.** The strip in front of the van that strikes her, the van's shadow ovals and the height its side picture stands at going east or west all derive from the body, so they follow it. `docs/COSTS.md` is unchanged (`tools/cost-table.sh --check`): the van's field is priced from its centre.

**Held by** `_test_the_unmarked_vans_body_is_as_long_and_wide_as_its_picture` in `tests/test_events_catalogue.gd`: the raid's van and the escape's van measure 46 along and 26 across, read as the capsule's extents, so any order of spine and rounding that swaps them fails.

**Open to the player's overturn:** that the picture's drawn body (46 by 26) and not the comment's 50 by 22 is the van's size.
