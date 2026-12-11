# jolly-panda — The waterfront has a proper edge · 2026-12-01

The player found that the waterfront goes straight into a short wall and then water, and asked for
it to be improved, with either a guard rail or ship bollards, and perhaps lanterns (minty-hedgehog
#451). The entry proposed showing the choice between a rail and bollards on a review sheet, and the
fittings drawn outside the map and not solid. Where the player's words leave a choice open, it is
built on a pick and named open to their overturn (inbox #1831 in dotted-raven); the rail is that
pick, and the review sheet shows the bollards beside it.

## What was built

**A guard rail along the bulkhead.** `art/props/quay_rail.svg` is one 32×32 segment registered on
the bulkhead's own cell, transparent but for the rail: posts standing on the coping's seaward edge
19.5px into the bulkhead row and rising to a top rail and a mid rail, in the city's 2.5D projection,
painted iron in the street bollard's metal, with half-posts at both edges so it repeats with no
seam. `QuayRail` (`src/city/quay_rail.gd`, a `ScenerySprite`) lays it end to end in one run each
side of the spine's corridor, where the bridge deck and its parapets stand in the bulkhead row
instead. Each run is one node whose residency bounds are its whole length, as the bridge deck's
are, so it is drawn end to end or not at all. It is drawn under the entities, as the deck is,
because all of it lies south of every pixel anybody can stand on.

**Lanterns in the rail's line.** `art/props/quay_lantern.svg` (18×76, anchor at its bottom centre)
is a lamp post on a plinth with a four-paned lantern under a pointed cap, 74px from the
plinth's foot to the cap, about 1.6 times her height (the mother's sprite is 45px tall, about 1.4 tiles,
the figure `Stroller.FIGURE_HEIGHT` bounds at 46px for both parents). `QuayLantern` stands one opposite the axis of every street and the middle of every block,
half a lattice period apart, in place of a rail post; the spine's axis is the bridge and has none.
It is in the y-sorted entities, anchored on its foot 21.5px into the bulkhead row
(`QuayLantern.ANCHOR_BELOW_EDGE`), so it sorts in front of every walker on the promenade it
overlaps.

**How far it runs.** Past each end of the map by `Tuning.OUT_OF_SIGHT` (420px, the distance at
which nothing can be seen from her), further than her camera looks from the corner of the promenade
and further than the 256px border band `City.camera_bounds()` frames, so the rail and the lanterns
carry on across a southern corner with the rest of the band.

**What it leaves alone.** Both stand in the bulkhead row, outside the map, with no body, and
`CityMap` is untouched: the walkable set and every guarantee over it are the same tile for tile,
and the boundary wall `City._spawn_boundary()` puts at the edge is still what stops her. The bulkhead
tile and its transfer are unchanged. `City._fit_out_the_bulkhead()` stands both from
`_spawn_the_edge_of_the_city()`, so a scene recipe, which paints no border, gets neither.
`docs/CITY.md`'s sentence that the border is "ground rather than objects" now says the rail and the
lanterns are the only objects on it and why they change nothing.

## Tried and set aside

- **The rail drawn into `art/tiles/bulkhead.svg`**, the simplest seamless form: set aside because
  the release bake draws the bulkhead from its transfer PNG (`art/illustrated/svg-transfer/tiles/
  bulkhead.png`), so the edit would have changed only the SVG bake, and dropping the transfer would
  have cost the stone its illustrated look. A PNG of the railed tile needs an image generator.
- **A rail seen from directly above**, as the east and west fence is drawn: mocked into a still at
  play scale, it read as a row of beads along the stone rather than as a rail.
- **Lanterns inside the bulkhead's 32px row**: at most 32px tall, under three quarters of her
  45px figure (about 1.4 tiles), so a lamp post shorter than she is.
- **Lit lanterns**: the city dims toward dusk, and on the last night the blackout puts out every
  light, so a lamp that never went out would argue with it. The glass is drawn unlit, as a street
  lamp is by day.

## What it leaves

- **Picks open to the player's overturn**: the rail rather than mooring bollards (the review item
  asks); the rail's look and height; the lanterns' look, height and unlit glass; one lantern a half
  period apart at street axes and block middles; the reach of `Tuning.OUT_OF_SIGHT` past each end;
  the rail stopping at the spine's corridor, 8px of bare stone short of the bridge's parapet.
- **Lit at dusk and out in the blackout** is not built: it would tie the lanterns to the day's light
  and to `Blackout`, and the player's words say nothing of light.

## How it is held

`tests/test_city_quay.gd` builds the real city on seed 4242: there are lanterns, and each one's foot
is in the bulkhead row outside the map, on a cell the ground paints as the sea wall; every rail run
lies wholly in the bulkhead row, the runs reach past both ends of the map by `Tuning.OUT_OF_SIGHT`
and part only at the bridge, for no more than its corridor; no fitting is a body or has a child; and
the map the city was built on is the generated one tile for tile. The stills on seeds 4242 and 67,
the corner still, the bollards still and the review sheet are under
`docs/evidence/jolly-panda-waterfront-edge-2026-12-01/`.
