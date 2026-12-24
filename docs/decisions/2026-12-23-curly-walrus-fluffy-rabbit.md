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
