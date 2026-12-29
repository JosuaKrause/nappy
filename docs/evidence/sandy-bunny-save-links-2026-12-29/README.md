# Where the links that save the figures and the log lie

**Claim:** the two links "Save the figures" and "Save the log" cover no button and no line of text of the
title or of the pause, on a phone held upright and on its side, on a tablet both ways and on a desktop,
and are gone while she walks.

**Limits:** a headless Chrome sized as each screen, drawn by the processor. No phone or tablet was held: a
phone's safe areas, its browser's bars and its own fonts are not in these pictures, and a window much
smaller than the phone's was not tried.

**Source:** commit `d835e18bf6f82f09b7cc75c0c0b8d09009714084` (`refs/pull/3097/head`), the page built as the
release candidate, the city of seed 4242, day 1.

**How:**

```sh
NAPPY_CHANNEL=rc tools/game.sh page
node game/crates/the-game/page/look.mjs --browser <chrome> --size <WIDTHxHEIGHT> --ratio <n> [--touch] \
  --first title.png --walk Space:4000,Space:6000,ArrowRight+ArrowDown:1500,Escape:2500 --game-time --each shot
```

Each sheet holds the title, the pause (`shot-04`) and her walk (`shot-03`), in that order, left to right or
top to bottom, at the window's size or a smaller one, with a magenta gap between.

| Sheet | Window | Pixels a point | Touch |
|---|---|---|---|
| `phone-upright.webp` | 390x844 | 2 | yes |
| `phone-side.webp` | 844x390 | 2 | yes |
| `tablet-side.webp` | 1024x768 | 1 | yes |
| `tablet-upright.webp` | 768x1024 | 1 | yes |
| `desktop.webp` | 1280x720 | 1 | no |

"unknown" in a corner of the title is the version of a page built with none handed in.
