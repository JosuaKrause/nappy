# crisp-beaver — The works fence: act I's second picture solid wall to wall · 2026-11-29

**The question.** After crisp-beaver (a seal on a pedestrian street closes it wall to wall, and no
soft seal stands there), a pedestrian street on days 1 to 3 had one picture, the burst water main,
every time, against the M64 record "Eight seal pictures", which has no single barrier be the city's
signature. Of act I's hard pictures, the fallen tree needs a tree-lined street and the car accident
is solid only at its two cars. The options named in crisp-beaver's record: the car accident back on
precincts, a later act's picture brought into act I, new art for act I, or one picture accepted.

**The pick, open to the player's overturn in play.** New act I art: a municipal works fence closing
the street wall to wall. The pick is the orchestrator's, built under the player's rule that a choice
their words leave open is built and played rather than asked first (inbox #1831 in dotted-raven).
The other three options stay open as above.

## What was built

- **`works_fence`**, a catalogue row like the fallen tree's: `SCRIPTED` on act 1, silent
  (`FieldSpec.of(0.0, 40.0, 120.0)`), one solid band of radius 96 across the 192px street, walked
  round and parked, drawn as a spread. Its look `EventDef.Look.WORKS_FENCE` is a static whole-street
  scene, drawn by `SpreadLook` in slices along its run the way the fallen tree is.
- **Two pictures**, `art/events/works_fence.svg` (200×50, a north-south street) and its pre-rotated
  sibling `works_fence_vertical.svg` (50×200, an east-west street), picked by
  `EventPictures.wide_scene_texture()` and registered in `assets/atlases/membership.json`: five
  temporary steel mesh panels on concrete feet, an orange banner on four, a round no-entry sign (red
  ring on white) on the middle one, and behind the fence the paving lifted to its sand bed, a pallet
  of slabs and a heap of sand. The trench, ladder, spoil and cone of the roadworks closure and the
  striped trestle of the burst main and the construction barrier were kept out, so its silhouette is
  its own. `docs/GRAPHICS.md` binds both.
- **`works_fence_seal`**, a hard candidate in `SealPlanner._build_candidates()` offered on pedestrian
  streets only: a candidate setting, `Candidate.pedestrian_streets_only`, which `SealPlanner.offers()`
  reads, so a street that is not a precinct draws as it did.
- `docs/EVENTS.md` (the seal pictures' table and the spreads' list), `docs/CITY.md` ("Sealing the
  tree": what a precinct is offered) and `docs/COSTS.md` (the new row's line) say so.

## Measured

`tests/probes/works_fence_seal_pictures.gd` (new, parked) on this branch and on `main` (6b41cde56,
the merge base), over the 23 seeds of `tests/probes/crisp_beaver_precinct_seals.gd`, a seal counted
once per street and picture. **The cost of the pedestrian-only build is hard seals per day band
against `main`:**

| hard seals | `main` | branch |
|---|---|---|
| day 1, precincts | 90 burst mains | 38 burst mains, 52 works fences |
| day 1, other streets | 562 (15.5% of 3619 sealed streets) | 572 (15.8%), no fence |
| days 2 and 3, precincts | 190 burst mains | 108 burst mains, 82 works fences |
| days 2 and 3, other streets | 1864 (25.8% of 7235) | 1871 (25.9%), no fence |
| days 4 to 14, precincts | burst main 229, burnt-out car 251, collapsed frontage 248, barricade 52 (780) | burst main 175, burnt-out car 192, collapsed frontage 212, barricade 33, works fence 168 (780) |
| days 4 to 14, other streets | 12468 (41.7% of 29918) | 12468 (41.7%) |

So the count of hard seals does not move on a precinct on any day (a precinct is sealed hard on every
day on both trees, so the fence takes a picture's place and adds no seal), the other streets gain
ten seals on day 1 and seven on days 2 and 3 from the seal stream drawing differently after each
precinct, and days 4 to 14 are identical in count. **Day 1 and "keep day 1 light"**: the player chose
to keep day 1 free of the loud car accident (minty-dolphin #834), an answer about the loud crash's
crying loss; the fence is silent and adds no hard seal on day 1, so the pick is read as inside that
answer, and that is a reading, open to the player's correction, not a breach the words rule out.

`tests/probes/crisp_beaver_precinct_seals.gd` on the branch: 1060 seals on precincts, 0 soft, 0
leaving a walker lane or a band for her open; the 302 works fences among them included. The outputs
are in `docs/evidence/crisp-beaver-works-fence-2026-11-29/`, with the source renders and two stills of the fence
in play on seed 67 (a north-south pedestrian street on day 1, an east-west one on day 3).

## Tests

`tests/test_seals.gd` gains `_test_a_pedestrian_street_has_more_than_one_picture_on_every_day`:
on every day, `SealPlanner.offers()` offers a precinct (a street with no trees, since the game plants
trees on ordinary streets only) more than one picture, and offers the street-made fence to no other. It fails on `main` for days 1 to 3, where the burst main is the only one. The fence joins
the whole-scene single-body check there, the spread-look lists of `tests/test_events_catalogue.gd`
and `tests/test_shapes.gd`, the one-asset-per-axis check and the slice-drawing check of
`tests/test_draw_layers.gd`.

**The run log baseline moved** (`tests/fixtures/observed_run_log.txt`, seed 4242): only the plan
lines' counts, since a precinct's draw now takes a picture from the day's seal stream and every street
drawn after it draws differently; the day gains one works fence. No lesson row of day 1's tutorial was
lost and no other line moved. Re-recorded from this branch.

**Offered on every street first, and why that was dropped.** The first build offered the fence on
any street, as the burst main is: on days 1 to 3 the streets off the path sealed hard rose from
22.4% to 30.8%, and on days 4 to 14 from 41.7% to 46.8% (12468 to 14005 of 29918), the fence taking
its share from the soft pairs; on day 1 seed 4242's plan went from 23 burst mains to 22 burst mains,
21 works fences and a fallen tree, a hard seal on nearly every street, beside "keep day 1 light"
(minty-dolphin #834). It also set off a latent defect in
the day-12 park cordon on seed 4242 (`tests/test_park_cordon.gd`): the busker's way out ran through
the tiles where she stands at the swing, he walked into her, his way was dropped and he stood in her
view for good, with nothing of the fence within 300px of him. Offered on pedestrian streets only, as
the brief's question asks, every other street draws as it did and the suite passes; the cordon's
routing is filed as a queue entry of its own.

## Choices left open to the player's overturn

- **The fence stands on pedestrian streets only**, the orchestrator's pick (inbox #1831 in
  dotted-raven). The alternative, offering it on every street as a municipal closure, is measured
  above.
- **The art**: a mesh works fence with repaving behind it, the brief's example, drawn in the burst
  main's palette and outline; the round no-entry sign is text-free.
