# curly-walrus — The burst water main is drawn from its model, and its water moves · 2026-12-24

A part of step 4 of the entry's order, what shuts a whole street. The player: "for the water main don't use the previous graphic as reference. start
from scratch" (inbox #2763 in spry-hedgehog); of the two made from scratch, "but I'm leaning more towards B"; and of B moving, "it is better than what is
currently in the game. we will have to revisit it later. maybe I'll get some reference footage" · "it can go in for now" (the same note). The models
came from a pull request of pictures alone, #2770, which this one carries and closes. The second pass is the entry freckled-otter. The pictures are in
[the evidence folder](../evidence/curly-walrus-the-burst-water-main-in-the-game-2026-12-24/).

**What is built.**

- **One table of what shuts a street and never stands still**, `StreetLoop`: how long its ground is along its street, and for each of the four kinds of
  street, across the screen and up it, with a road and paved, a loop of 24 pictures of 50 ms and one long shadow. `StreetLoopLook` draws it. No code
  asks for the water main by its row.
- **The clock is the event's own**, begun at an offset of its own: two in view are not in step, a paused game holds them still, and one out of view turns no
  picture.
- **The body is a rectangle from house to house**, 154 px along a street running across and 132 along one running up: the torn road and the water one
  cannot see through, as #2770 proposed. The cones and the thin water are past it. Its place is the middle of that ground and not of the break, so no body
  that stands off its own middle was needed.
- **What stands and what lies flat are sorted apart.** The picture over the ground it shuts is sorted where the thing ends down the screen; the water on either
  side of that ground is sorted from the picture's top, so she and a signal's pole that stand in it are drawn over it. As one picture it covered the head of a
  signal at the crossing. The cones stand in the flat part, so the water's cones never cover her.
- **The old drawings are out**, in the archive of rejected graphics (`burst-water-main-2026-12-24`), with their code.

**How 96 pictures of a whole street stay small.** All four loops are needed on one day, and in full colors they take 23.3 MB on the graphics card. The ways
weighed:

| Way | Memory | Taken |
|---|---|---|
| Full colors | 23.3 MB | no |
| Only the 8 px cells that move, over a still picture | about 17 MB, not built | no |
| Still water on pedestrian streets | about 13.3 MB, not built | no |
| 12 pictures of 100 ms | 11.7 MB | the way back, had the next one failed on the Web or to the eye |
| **Numbers in place of colors, 255 colors a loop** | **6.2 MB, and 1.0 MB for the four shadows** | yes |

By number beside full colors, the same picture in the same place of the running game: by day the pixels that differ do so by 2.6 of 255 in the middle, 99 of
100 by no more than 9, the worst by 24; at dusk by 1.8, 6 and 18. No banding, and dusk's tint and the lamps' light lie over it alike. It draws right in a Web export
in a browser too (WebGL 2, drawn by the processor); a phone was not tried. `docs/VISUALS.md`, "Colors by number", says how it works.

**The whole picture turns, and not only what moves in it.** The player's word on the old one, "separate the animated parts out and only animate the small
bits not the entire texture" (sunny-lynx), was said of a stutter and of a fountain a few px wide in a still scene. Here 81 to 87 of 100 pixels change over a round,
in 98 of 100 of the squares of 8 px. The alternative is a still picture of the rest beside the moving ones; it would be one more picture for each street
and spare a fifth of the pixels. What the word was for holds: the ground is not drawn again, and the water is on nodes of its own that alone are drawn again, 20 times a second.

**What is shown small is a picture of its own.** A thought bubble and a badge lay a picture as it is on its page, and filter it, so a page of numbers showed as black and white noise in
the cloud of a press against a main. The middle of the break is cut out of the loop's first picture, 150 by 92 px, in its colors on the events' page
(`StreetLoop.icon()`, the evidence's `icon.py`). A cloud that wears the shader was weighed and is out: the cloud draws all its layers on one canvas item and
filters them. `AtlasLibrary.region()` refuses a picture held by number, so nothing can lay one without its colors.

**The shader is drawn once behind the boot** with the game's others, and `tests/test_camera_start.gd` reads the folder of shaders, so that none can be left out.

**What two in view cost**, in microseconds, the middle of four runs a side and in brackets the lowest and the highest, run in turn with main on a busy machine
(`tests/probes/curly_walrus_two_burst_mains_cost.gd`):

| | Main | Here |
|---|---|---|
| A tick of both | 45 (40 to 52) | 37 (35 to 46) |
| What both ask of a frame | 164 (151 to 185) | 137 (131 to 155) |
| Drawing them, on the processor | 329 (311 to 353) | 339 (140 to 365) |

So it costs a frame no more than the old one did, within what one run differs from the next. The card's own time could not be read on this machine. At dawn, asking where each may stand adds about 0.15 s to the planning of the seals, which takes 0.4 s on main.

**Where it stands.** At 154 px it is three times as long as the band it had, so it covers more of what opens onto its street. It takes the place nearest the
street's middle with room for all of its ground, both crossing sidewalks free, before no house's door and across no alley's mouth. A street with no such place
takes another of the day's hard pictures that leaves them open: a quiet one first (burnt-out cars from the day they may stand, a fallen tree where one
fits, a works fence on a pedestrian street), then the one the day would draw next, read off a copy of its chance so that no other street changes. Where
that is none that fits, the main stands at the place with room nearest the middle (`SealPlanner._leaves_the_ways_in_open()`, `_quiet_ones()`,
`_what_the_next_number_draws()`). Ten cities on days 1, 3, 5, 9 and 13, beside main 5adba71637ac78fd5af885550c14fff47ad2493e
(`tests/probes/curly_walrus_ways_in_by_the_burst_main.gd`):

| | Main | Here |
|---|---|---|
| Burst water mains | 817 | 786 |
| Standing before a house's door | 98 | 125 |
| Across the mouth of an alley | 39 | 30 |
| On a tree's pit | 8 | 0 |

| Kind of picture, in ten cities on five days | Main | Here |
|---|---|---|
| Burst water main | 817 | 786 |
| Car crash | 471 | 477 |
| Works fence | 59 | 62 |
| Fallen tree | 37 | 47 |
| Bodies of burnt-out cars, four or six to a street | 1574 | 1638 |

- **As many streets are shut**: on 48 of the 50 days the same number, on the other two one more.
- **33 streets have a main before a door and have none so on main**, 19 of them on day 1, about two a city, and 10 on day 3. Those streets have no 174 px between
  two doors, and the day offers them nothing quiet that shuts a street: on days 1 to 3 there is only the fallen tree, which needs a tree. The street stays shut.
- **A crash in the main's place was tried and is out.** With the narrowest picture first, 99 mains gave way and 74 of them to a crash, the one loud thing that shuts a
  street: 60 stood before a door and 13 across an alley in place of 125 and 30, for a sixth more crashes (471 to 545), which is a change of the day's balance nobody asked for.
- **The power station's door is never behind one.**

**With the garbage (#2772)**: a sack or a heap keeps clear of a main's ground as of every plan of the day (`TakenGround`), and of its cones on the sidewalks: 24 px past
that ground (`StreetLoop.reaches_past()`, `BodyStance.ground_it_is_seen_on()`), which is how far the farthest of their feet reaches on a street running up, against 13 on one
running across. The cone in the middle of the street stands farther out, 21 to 28 px and 31 to 40, where no sack comes, since each leans on a wall. Its ground alone would have let a sack stand in a cone. Over five cities on days 7, 9, 13 and
14, 198 mains, none stands in a main or its cones, and heaps stand beside them. Litter lies on the ground under the water and the slabs, and is covered by them.

**The last way out of day 12's park keeps clear of the whole circle round a body.** The police tape the park of the swing down to one gap, which stands clear of every body and
field. For a body solid on a rectangle the cordon had asked for her reach from the rectangle alone, where `tests/park_cordon_sweep.gd` measures the circle
round it. On seed 10 a main, now such a rectangle, let the gap in one stretch nearer: 169 px from the main's middle, in its circle of 180, 49 px from the water she
cannot walk through; with main's circle of 166 the gap was 192 px off. Her pace (#2615) has no part in it: the gap was the same before it. Over 121 cities
(`tests/probes/curly_walrus_last_gaps.gd`) main itself had two gaps in the circle of a restaurant's tables, 91 px of 109 on seeds 63 and 102. The cordon now asks the
circle of every body (`EventPlan.clearance()`): none of the 121 gaps has a body or a field in reach, and every park still has such a gap. In 12 of them the gap is another than on
main, ten of those one stretch on, two at 73 and 93 px. Weighed and not built: moving the main along its street, which mends one row, and the check measured from the rectangle, which is a weaker promise.

**Choices the words left open, each open to the player's overturn.**

- **A door behind the water** where the street has no other place and the day no other quiet picture, as above, and an alley's mouth in 30 cases. The alternatives are a
  crash there, 74 more in ten cities on five days, or a pair of delivery vans, which leaves the road open.
- **31 of 817 mains gave way to another picture**: burnt-out cars from day 4 on, fallen trees and works fences before, and 6 crashes the day drew.
- **The water one cannot see through is solid**; the alternative, the torn road alone (114 and 89 px), lets her walk into the brown water as far as the slabs.

## What the player asked of it

- "don't draw a shadow for water main breaks." (PLAYTEST-66), and without one it "Sits fine on the road" (PLAYTEST-68). **Met**: no patch of shade goes under it, held by `tests/test_event_views.gd`. What stands up out of the ground, the heaved slabs, the jets and the cones, has the long shadow of its model, which was in the clip they answered with "it can go in for now".
- "can you have an opus agent redraw the water main break image?" and "new water main looks good" (PLAYTEST-123). Said of the drawing that "start from scratch" replaced. **The drawing is out of the game.**
- "splashing water (from the main break) or puffs of smoke (from the car crash) or steam (from the escape) should have (at least) a two frame animation to convey what they are better" (PLAYTEST-128). **Met**: 24 pictures, 20 a second.
- "the same for things like the water fountain in the broken pipe texture or the smoke cloud from the car accident. separate the animated parts out and only animate the small bits not the entire texture", and "if only a part of a sprite is animated we stencil it out and have the animation in a separate sprite" (sunny-lynx). **Met to the eye, not to the letter.** The broken road and the cones stand still and only the water moves, and the ground under it is not drawn again. But the water main's picture is turned as one: the water and its drops pass over more than four of five of its pixels in a round, so there is no small bit to part from a still rest.
- "the water main break and fallen tree look worse than the SVG version and basically don't add anything over those versions" (bouncy-squirrel). Said of a painted version that is gone. **Answered by** "it is better than what is currently in the game", below.
- "convert the roof "furniture", broken water main, and fallen tree to pngs" (tawny-yak). **Met**: rendered pictures, no drawing.
- "for the water main don't use the previous graphic as reference. start from scratch" (inbox #2763 in spry-hedgehog). **Met** by the model of #2770, made from photographs of real breaks.
- "need to see those as animation" and "but I'm leaning more towards B" (inbox #2763 in spry-hedgehog). **Met**: B, moving.
- "it is better than what is currently in the game. we will have to revisit it later. maybe I'll get some reference footage" and "it can go in for now" (inbox #2763 in spry-hedgehog). **It is in**, by the pictures of that clip. The second pass is **open**: the entry freckled-otter, which waits for the footage.
- "should still be possible to avoid them but it should be clear that that road cannot be taken" (PLAYTEST-01), of what shuts a street. **Met**: the road is torn open from house to house, with no gap to walk through.
- "vertical barriers look wrong (just sideways textures stacked on top of each other)" (PLAYTEST-64). **Met**: a street running up has pictures of its own, rendered from that side.
- "only things like a fallen tree (which blocks the whole street) should prevent cars from entering" (PLAYTEST-78), and "inside fully blocked streets (eg tree) restaurants etc can still spawn which is silly" (PLAYTEST-49). **Met as before**: it shuts the whole street, and neither rule was changed.
- "the graphics don't look like the in-game counterparts so that's very confusing" (inbox #1811 in speckled-elk), of the pictures in the thought bubble. **Met**: pressed against a water main, she thinks of the middle of the break itself, cut out of its own picture in its own colors; the picture of the clouds above, and `tests/test_atlas_events.gd`.
- "at the same time a courtyard can be completely sealed off by a barrier because it blocks the entrance alley" and "the same applies to alleys" (PLAYTEST-20 1). **Met in part, better than on main**: 30 mains leave no way into an alley's mouth from their street, 39 on main, because their street has no other place for them. That a day stays winnable was not changed: the ways to the calm places are worked out with these streets shut. It stands under the choices.
- "roofs also should be drawn over objects" and "the barrier looks on top of the roof in those pictures" (PLAYTEST-57). **Met**: the last 16 px lie under the roof of the lower house, in the clip of the lower sidewalk.
- "also there shouldn't be any barricades on the main road ever." (inbox #1186 in gentle-owl). **Met as before**: where a street may be shut was not changed.
- "static blockages in general shouldn't increase excitement" (PLAYTEST-25). **Met**: it is as silent as before.

Their words for every model of its kind:

- "this is a general rule. use the full sidewalk and include the part under the roof in the measurement" (inbox #2752 in calm-gecko). **Met**: from house to house on every street, the last 16 px under the roof below; the clip "Street across, lower sidewalk" and `tests/test_seals.gd`.
- "why is it the small cars?" and "why do you keep adding small things?" (inbox #2752 in calm-gecko), and "move what we have already in the game so we don't constantly get old versions of things in mockups" (inbox #2706 in spry-marten). **Met**: the clips are the running game, with the trees that are still drawn the old way, the cars and the other events taken off the street.
- "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten) and "but yeah don't skimp on models" (inbox #2277 in sandy-heron). **Met**: a Blender model.
- "the high resolution graphics don't fit the low resolution screen and it just looks noisy" (PLAYTEST-42). **Met**: rendered at 25 px to a metre, the size she is drawn at.
- "for most objects the oval spans the entire visual bounding box. this does not read as shadow." (inbox #423 in minty-hedgehog). **Met**: no oval, the long shadow of its own shape.
- "So for now put everything in without waiting for my feedback but keep adding everything to the review PR, too" (inbox #2785 in velvet-sparrow). **In**; the page is the orchestrating session's to add to.
