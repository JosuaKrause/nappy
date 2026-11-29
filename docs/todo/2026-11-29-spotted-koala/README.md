priority: bug

# spotted-koala — The park cordon's busker walks out into her and stands for good · filed 2026-11-29

Found by CI, not reported by the player: on PR #1842 (crisp-beaver, the works fence), a first build
that offered the fence on every street failed `tests/test_park_cordon.gd`'s
`_test_a_person_walked_out_never_ends_in_her_view` on seed 4242's day 12, twice (setting off 4s and
8s after the busker is sent off): the busker walked out ahead of her was never gone, and stood in her
view 5.9s and 9.9s. The suite passes on `main` and on that PR as merged; the defect is latent, and
any change to the day's seal draw can expose it.

**Proposed, not asked for:** what was seen, and what to fix. The day-12 park cordon (`ParkCordon`,
`src/resistance/park_cordon.gd`) lays the way out (`_way_out_through_the_gap()`, `_route_away()`) by a
breadth-first search clear of the day's obstruction but not of where she stands. With the fence's
seals in the draw the way out ran west along y 4368 through x 636 and 624 and then north to
(624, 3952), through the tiles where she stood at the swing; the busker walked 27px of it, met her
about 2.5s after he was sent off, his way was dropped (`EventInstance.way_left()` fell from 3 points
to 0) and he stood at (649, 4368) for the rest of the run, with no event within 300px of him. A
second, untested reading from another agent: when `_route_away()`'s two searches over ground an
officer may stand on both find nothing, it falls back to one point beside the gap, which can be in
her view. The fix belongs in the cordon's way out (keep it off her, or re-lay it when it is blocked
rather than dropping it), checked by that suite with the fence offered on every street as the
reproducing case (`SealPlanner`'s `works_fence_seal` without `pedestrian_streets_only`).
