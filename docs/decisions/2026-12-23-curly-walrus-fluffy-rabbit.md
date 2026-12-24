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
takes another of the day's hard pictures that leaves them open; where there is none, the main stands where it did
(`SealPlanner._leaves_the_ways_in_open()`). Ten cities on days 1, 3, 5, 9 and 13, beside main 5adba71637ac78fd5af885550c14fff47ad2493e
(`tests/probes/curly_walrus_ways_in_by_the_burst_main.gd`):

| | Main | Here |
|---|---|---|
| Burst water mains | 817 | 718 |
| Standing before a house's door | 98 | 60 |
| Across the mouth of an alley | 38 | 13 |
| On a tree's pit | 8 | 0 |

- **As many streets are shut**: on 48 of the 50 days the same number, on the other two one more.
- **19 of the 60 stand before a door that is open on main**, all of them on day 1, about two a city. Those streets have no 174 px between two doors,
  asked in steps of 2 px too, and day 1 offers an ordinary street no other hard picture but the fallen tree, which needs a tree. The choice was between that
  door and leaving the street open; the street stays shut.
- **The power station's door is never behind one.**

**Choices the words left open, each open to the player's overturn.**

- **A door behind the water on day 1** where the street has no other place, as above. The alternative is a pair of delivery vans, which leaves the road open.
- **99 of 817 mains gave way to another picture**, most of them to burnt-out cars from day 4 on. The alternative is that they stay before the doors.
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
- "also there shouldn't be any barricades on the main road ever." (inbox #1186 in gentle-owl). **Met as before**: where a street may be shut was not changed.
- "static blockages in general shouldn't increase excitement" (PLAYTEST-25). **Met**: it is as silent as before.

Their words for every model of its kind:

- "this is a general rule. use the full sidewalk and include the part under the roof in the measurement" (inbox #2752 in calm-gecko). **Met**: from house to house on every street, the last 16 px under the roof below; the clip "Street across, lower sidewalk" and `tests/test_street_loop.gd`.
- "why is it the small cars?" and "why do you keep adding small things?" (inbox #2752 in calm-gecko), and "move what we have already in the game so we don't constantly get old versions of things in mockups" (inbox #2706 in spry-marten). **Met**: the clips are the running game, with the trees that are still drawn the old way, the cars and the other events taken off the street.
- "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten) and "but yeah don't skimp on models" (inbox #2277 in sandy-heron). **Met**: a Blender model.
- "the high resolution graphics don't fit the low resolution screen and it just looks noisy" (PLAYTEST-42). **Met**: rendered at 25 px to a metre, the size she is drawn at.
- "for most objects the oval spans the entire visual bounding box. this does not read as shadow." (inbox #423 in minty-hedgehog). **Met**: no oval, the long shadow of its own shape.
- "So for now put everything in without waiting for my feedback but keep adding everything to the review PR, too" (inbox #2785 in velvet-sparrow). **In**; the page is the orchestrating session's to add to.
