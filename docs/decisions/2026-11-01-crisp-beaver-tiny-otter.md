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
- **`works_fence_seal`**, a hard candidate in `SealPlanner._build_candidates()`, the one line the
  player's rule for seal pictures asks a new picture to cost (2026-09-03, the M64 record).
- `docs/EVENTS.md` (the seal pictures' table and the spreads' list), `docs/CITY.md` ("Sealing the
  tree": what a precinct is offered) and `docs/COSTS.md` (the new row's line) say so.

## Measured

`tests/probes/works_fence_seal_pictures.gd` (new, parked) on this branch and on `main`, over the
23 seeds of `tests/probes/crisp_beaver_precinct_seals.gd`, days 1 to 14, a seal counted once per
street and picture:

| | `main` | branch |
|---|---|---|
| precincts, days 1 to 3 | 280 burst mains | 146 burst mains, 134 works fences |
| precincts, days 4 to 14 | burst main 229, burnt-out car 251, collapsed frontage 248, barricade 52 | burst main 175, burnt-out car 192, collapsed frontage 212, barricade 33, works fence 168 |
| other streets, days 1 to 3, hard of all sealed | 2426 of 10854 (22.4%) | 3338 of 10854 (30.8%) |

`tests/probes/crisp_beaver_precinct_seals.gd` on the branch: 1060 seals on precincts, 0 soft, 0
leaving a walker lane or a band for her open; the 302 works fences among them included. The outputs
are in `docs/evidence/crisp-beaver-works-fence-2026-11-29/`, with the source renders and two stills
on seed 67's day 1, the fence and the burst main across the same row of streets.

## Tests

`tests/test_seals.gd` gains `_test_a_pedestrian_street_has_more_than_one_picture_on_every_day`:
on every day, with trees and without, `SealPlanner.offers()` offers a precinct more than one
picture. It fails on `main` for days 1 to 3, where the burst main is the only one. The fence joins
the whole-scene single-body check there, the spread-look lists of `tests/test_events_catalogue.gd`
and `tests/test_shapes.gd`, the one-asset-per-axis check and the slice-drawing check of
`tests/test_draw_layers.gd`.

**The run log baseline moved** (`tests/fixtures/observed_run_log.txt`, seed 4242): only the plan
lines' counts, day 1 gaining `works_fence x21` and a fallen tree and losing soft pairs, day 2
gaining `works_fence x19`, an ice-cream van and a leaf blower fewer, since a hard seal holds its
street from the catalogue's draw. No lesson row of day 1's tutorial was lost and no other line
moved. Re-recorded from this branch.

## Choices left open to the player's overturn

- **The fence is offered on every street, as the burst main is, not only on precincts.** A picture
  added to the candidate list is the whole change the player's rule asks (2026-09-03, the M64
  record), and a works fence is a closed street with a municipal reason on any street. The cost is
  measured above: on days 1 to 3 the share of streets off the path sealed hard rises from 22.4% to
  30.8%, so a few more of them leave no carriageway to cross along. **The plainer alternative**: a
  candidate setting that offers the picture only on a pedestrian street, which leaves every other
  street's draw as it was, at the cost of a placement rule beside the candidate list.
- **The art itself**: a mesh-panel works fence with repaving behind it, the brief's example, drawn
  in the burst main's palette and outline; the round no-entry sign is text-free.
