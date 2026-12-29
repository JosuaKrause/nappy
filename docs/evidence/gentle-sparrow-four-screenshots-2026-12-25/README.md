# The player's four screenshots: restaurants at the corner, the playground's children, the works fence

Four screenshots the player took of their own play and sent with inbox #2847, cut to what each is
about. The words are in the playtest `docs/playtests/2026-12-25-gentle-sparrow.md`.

**Where they come from.** A build of `main` at commit 8f0c94dd70165bcdd87dc0868ae626260042cbd4,
seed 1608736915, day 3, invincible, the window 1280 by 720 at twice the game's size. The tile is
the one the debug text showed where she stood.

**How they were made.** Cut out of the player's screenshots with `ffmpeg`'s `crop` filter and saved as
lossless WebP, at the screenshots' own size; the debug text at the right is left out.

| File | Tile she stands on | What it shows |
|---|---|---|
| `restaurant-across.webp` | (73, 109) | a restaurant's tables on a street running across, their end past the house's corner on the sidewalk of the street running up |
| `restaurant-up.webp` | (50, 77) | a restaurant's tables on a street running up, their planter drawn up to the edge of the house's roof, on the sidewalk of the street running across |
| `playground.webp` | (41, 50) | the small playground: two children stand, both swings hang empty |
| `works-fence.webp` | (82, 182) | the works fence across a pedestrian street, in its old drawing |

**Limits.** One moment of one run each: a still says nothing about motion (that the children stand
still is the player's word, and the code's), and nothing about how often either happens.
