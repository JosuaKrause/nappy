# The painter's pictures beside the old game's

**What it shows:** the new game's painter (`game/crates/painter`) draws ten fixed lists as the old game does, both drawn by
software (`pairs.webp`) and both by a graphics card (`pairs-card.webp`). Each sheet has a row for each list: the old game's
picture, the painter's, and what differs, eight times as strong. `harbor.webp` is one corner of the harbor, twice as large,
drawn all four ways.

**How it was made:** `game/recordings/painter/compare.sh FOLDER` and `compare.sh --card FOLDER` at commit
786f6a9ea90927c741f5413a5a563ed8714ddd26 (`refs/pull/2956/head`), on 2026-12-26, at 1280 by 720 px. The old game is Godot 4.7.2 under WSL, by
Mesa's software renderer (llvmpipe) and by an NVIDIA RTX 3080 Ti through Mesa's Direct3D 12; the painter is in a headless
Chrome under Windows, by SwiftShader and by ANGLE over Direct3D 11 on the same card. The lists are
`game/recordings/painter/scenes.json`; they are put together by hand from the game's pictures and are no places of a city.

| List | software: px more than 2 of 255 off | most | card: px more than 2 of 255 off | most |
|---|---|---|---|---|
| a street with houses and shadows | 0.005 % | 18 | 0.025 % | 31 |
| a lamp at dusk | none | 1 | none | 2 |
| a tree before and behind her | none | 1 | none | 1 |
| out of a door | none | 1 | none | 1 |
| two halos and carets | 0.002 % | 208 | 0.001 % | 3 |
| the harbor at the wall | 5.370 % | 164 | 0.061 % | 48 |
| a coat of numbers | none | 1 | none | 1 |
| tape on a slant, turned, mirrored | 0.005 % | 137 | 0.023 % | 153 |
| a lost day | 0.005 % | 17 | 0.024 % | 29 |
| smoke, the screen, between two px | 0.012 % | 208 | none | 2 |

**What differs:** single px where the middle of a px of the canvas lies on the line between two of a sheet, or on an edge of
a shape, and each renderer takes the one or the other.

**The harbor's 5.4 % by software are not the painter's.** The harbor alone, px off by more than 2 and by more than 8 of 255:

| The two pictures | more than 2 | more than 8 |
|---|---|---|
| the old game by software and by the card | 5.7 % | 0.69 % |
| the painter by software and by the card | 0.60 % | 0.04 % |
| the old game and the painter, both by the card | 0.06 % | 0.02 % |

The old game drawn by llvmpipe differs from itself on a card as much as from the painter, so those px are llvmpipe's. They
lie on the rims of the waves' colors and of the foam, a px wide, nearly nine in ten of them 3 to 8 of 255 off, and the mean
color of the two pictures differs by less than 0.02 of 255; `harbor.webp` shows no difference to an eye.

**What it does not show:** a phone or its graphics card, a Mac, letters (there is no sheet of them yet), a phone held upright,
a real street with everything on it.

4 files.
