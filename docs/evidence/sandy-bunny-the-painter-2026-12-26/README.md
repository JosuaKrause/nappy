# The painter's pictures beside the old game's

**What it shows:** the new game's painter (`game/crates/painter`) draws ten fixed lists as the old game does. `pairs.webp`
has a row for each: the old game's picture, the painter's, and what differs, eight times as strong.

**How it was made:** `game/recordings/painter/compare.sh` at commit 7595f17dc04edee3b1c2a254daa542c43fa0f910, on 2026-12-26: Godot 4.7.2 on
Mesa's software renderer, and Chrome on its own software renderer, both at 1280 by 720 px. The lists are
`game/recordings/painter/scenes.json`; they are put together by hand from the game's pictures and are no places of a city.

| List | px more than 2 of 255 off | most |
|---|---|---|
| a street with houses and shadows | 0.005 % | 18 |
| a lamp at dusk | none | 1 |
| a tree before and behind her | none | 1 |
| out of a door | none | 1 |
| two halos and carets | 0.002 % | 208 |
| the harbor at the wall | 5.370 % | 164 |
| a coat of numbers | none | 1 |
| tape on a slant, turned, mirrored | 0.005 % | 137 |
| a lost day | 0.005 % | 17 |
| smoke, the screen, between two px | 0.012 % | 208 |

**What differs:** single px where the middle of a px of the canvas lies on the line between two of a sheet, or on the edge of
a caret, and each renderer takes the one or the other. In the harbor the rims of the waves and of the foam, whose sharpness
comes from how two px beside each other differ; with the old game drawn by a graphics card, and the painter by software as before, it is
0.662 % and 48 at most.

**What it does not show:** a phone, a graphics card under the painter, letters (there is no sheet of them yet), a phone held
upright, a real street with everything on it.

2 files.
