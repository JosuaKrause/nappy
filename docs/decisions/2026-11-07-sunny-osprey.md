# sunny-osprey — The crowd's lanes stay off the navigator: closed with no change · 2026-12-06

**What was asked.** Whether the crowd's lane movement (how walkers and cars follow their sidewalk and
road lanes step by step) should move onto the map's one navigator, the piece that steers her and the
pursuers. The player asked what it would gain, whether walkers and cars would move better or worse,
and what would be remeasured (inbox #1155 in gray-dolphin). Told the answers below, the player
closed it with no change (inbox #2031).

**What a design found** (the orchestrator's agent; nothing was built):

- **How walkers and cars would move.** On an open street, nothing changes, to the pixel. Only a step
  that meets something solid differs: a walker or car stops its own radius short of the solid (7px
  for a walker, up to 15px for a car), which is neutral; a walker changing lane at the corner of a
  café or another standing body could step into the blocked lane and turn round where today he walks
  past, which is worse; no walker could clip a corner by a pixel, which nobody would see.
- **What would be remeasured.** The crowd tick's cost and the crowd's own numbers (bumps, horns,
  junction collisions, car speed and spacing), and the route costs: a check that nothing moved, not
  a rebalancing, needed because one changed step shifts every later position.
- **What it buys: nothing real.** The crowd already steps on the fixed 30 Hz tick, its longest step
  about 7px against a thinnest solid of 32px, so nothing tunnels through. It already reads the map's
  one blocked record. The lane rules the map does not hold (held streets, the checkpoint door,
  pedestrian streets, cars leaving by the tunnel and the bridge) would keep their own check beside
  the navigator, so one code path for everything that moves cannot be had.
- **What it costs.** An estimated 1 to 2 ms more on a tick frame on days 1 to 3 (the navigator's
  step, about 4 to 6 µs per walker or car per tick), more than the last cut of the crowd's step
  saved, against the player's lag note (speckled-elk #1811). Days 2 and 3 of that estimate were not
  measured.

**What would make it pay, and bring it back.** A crowd step longer than a tile (a slower tick or a
faster walker or car), or a walker or car seen tunnelling through a solid in play.
