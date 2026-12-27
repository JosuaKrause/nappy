# The first look at the new game beside the old one, 2026-12-26

`old-and-new.webp` shows six places of city 4242 on day 1, each in the old game (left) and on the page of the new game in
Rust (right), at half size: her door, a corner of a park, the main road, a public building, the tunnel at the north edge, and
the bridge with the harbor at the south edge.

**What it shows:** that the streets, the houses with their windows, the roofs with their shade, the park, the traffic lights
and the city's edge lie in the same places and look the same. It was looked at by eye; no px were counted.

**What differs and why:** the old game has its meters, its readout, a thought and a glow round people who are not drawn, none of
which the new one has yet. She looks down in the old game where a flag put her down, and along her lesson's way in the new, so the
cameras stand a few px apart. The harbor's waves and the lights show another moment.

**Its limits:** a street at dusk, a place inside a park and one under a tree have no pair, since the old game did not finish its
start in time on a busy machine. No car stands parked in the new game yet. The stills were drawn on a desktop computer,
the new ones by its processor and not by a graphics card.

**How it was made:** the old ones by `tools/shot.sh --png <file> 2 --seed 4242 --day 1 --no-save --debug --skip events,crowd
--steady-camera --spawn <place>`; the new ones by `game/crates/the-game/page/look.mjs --query tile=<x>,<y>`, with the tile
the old game's log names. The page was that of commit c93d82ba189db840d17143cd7eaae0d60aa06f36, for the main road
of the one after it; the old game's code is the same in all of them.

## The page in windows of other shapes than the game's

`windows.webp` shows the new page in five windows, each with a thin red line round it: a phone held upright, 448 by 811 and
448 by 867 px at 2.25 px of the screen for each, the same phone turned, a square, and a wide window.

**What it shows:** the picture ends at a straight edge, and what lies beside it is black. That was counted as well: over
fifteen stills (three places in each window) no px beside the game's part was other than black, and every px on its four edges
was drawn on. The line of text at the foot is the page's own and lies over the picture.

**Its limits:** drawn by the processor of a desktop computer, in a headless Chrome told of these windows; no phone.

**How it was made:** her door, `?at=700,1000` and `?at=20,1000`, with the page of commit 90875da3414028f59ec8aaeca983df13ef4cc850
(`refs/pull/2959/head`), each window made smaller to stand beside the others.
