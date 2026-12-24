# Every thought about a thing has that thing's picture

**Claim.** The sheet of every thought bubble (`tests/probes/olive_yak_thought_sheet.gd`) showed no
picture for the ice cream truck and for the night raid's van. The running game shows both. The fault
was the sheet's: it held only the pages the bubble takes a count on, and the pictures of the vehicles
are on pages the game holds itself.

## Where the pictures come from

- `sheet-before-and-after.png`: three clouds cut out of the sheet. **BEFORE** is the sheet at
  `bcdb7b3cfe57bc5629e60d49c5ffb8fb555ddd50`, **AFTER** at
  `72e44e115acdcab6d0ebfdc20a2d236447a523f4`. Made headless with
  `tools/test.sh probes/olive_yak_thought_sheet.gd`; the sheet lays its clouds with the real
  `ThoughtBubble`, twice the world's size.
- `bubble-in-the-game.png`: the running game at `bcdb7b3cfe57bc5629e60d49c5ffb8fb555ddd50`, seed 4242,
  in a 1280x720 window. From the left: the ice cream truck on day 2 at dawn and near dusk
  (`--daylight 0.05`), the raid's van on day 10 at dawn and near dusk. The real `main` was booted
  with `--spawn arterial --invincible`, the thing was put 250 px up the sidewalk from her
  (`EventManager.spawn_extra()`), and she walked at it; the game's own watchers raised the thought.
  The script that drove it was a scratch one and is not kept.

## Limits

- Desktop only. The web page boots the same `main`, which holds the same pages; it was not opened in a
  browser.
- The things were put where she would see them. No day was played until one turned up.
- That each picture's page is held on each day its row can come was read from the game's lists for
  every row of the catalogue, not played on every day.
