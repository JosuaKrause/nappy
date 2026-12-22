# The firefighters arrive with the larger fire truck

The player (inbox #2602 in misty-hare): "can you create a version of the firefighters approaching the house with the new fire truck?"
The truck is the one they said looks good (inbox #2525 in golden-lemur), 185 by 56 pixels on the ground. Nothing here is in the game.

**Claim.** The arrival at real speed and at the size on screen: the truck drives up and stops, the men get out and go to the house, one
of them lays the hose, and the water reaches a burning window. The street, the house, its fire, the two passers-by and she on the far
sidewalk are pictures the running game drew. **Limits.** The truck, the four men, the hose, the water and their shadows are laid
over those pictures by a script and are not in a run. The game's own fire truck and its screen furniture were switched off, and
nobody of the crowd is on the near sidewalk, where they would walk through the men. Daylight only. The layout is for one case, a truck
heading west across from the seventh tile of a ten-tile front; the game's truck comes from either end by chance, and the fire can be on any
tile.

**The house is the old one.** The player, of this clip (inbox #2610 in quiet-quail), direct quote: "The firetruck mock up used the old facade. The
burning windows need to be redone as well". The clip's house wears the old front and the old fire. Their yes (inbox #2608 in
dappled-stork) stands for the arrival: the truck, the men, the hose and the water. The same arrival before a house with the new front,
with a fire made for its windows, is in `docs/evidence/crisp-toad-the-fire-in-the-new-fronts-2026-12-22/`.

| File | What it shows |
|---|---|
| `arrives-1.webp`, `arrives-2.webp` | The whole arrival, 11.3 seconds in two files, cut where the driver stands at the pump panel |
| `arrives-close.webp` | The men getting out and the hose being laid, three times as large, 6.5 seconds |
| `steps.png` | Twelve moments of it, each with its seconds after the truck has stopped |
| `at-work.png` | Everybody at work, with the whole front |

## What happens

Seconds after the truck stands. It comes at the 190 pixels a second of the game's row and slows down over the last 1.3 seconds.

| | |
|---|---|
| 0.5 to 1.5 | the first man gets out on the curb's side, comes out from behind the nose and goes to his place, his hands empty |
| 0.8 | the driver is there in full size before his door, on the side toward the viewer; the front seats are empty from here on |
| 1.1 to 2.3 | he walks to the pump panel and takes the end of the hose |
| 2.3 to 4.2 | he walks back along the truck, round its nose and up to the first man, and the hose lies where he has walked |
| 4.2 to 5.2 | both have it; he steps back to his place, and the first man has the end |
| 2.4, 3.4 | the third comes out past the tail and looks up at the fire, the fourth with his ax |
| 5.5 to 6.0 | the hose fills from the truck to the men |
| 6.1 to 6.5 | the water climbs to the window |

## What is new since the last clip

`fire-truck-arrives-2.webp` of `art-real-size-moving-vehicles-2026-12-15` had a truck of 111 pixels.

- **The men walk in 32 pictures** to a cycle of two steps where they had 8, and are drawn where on their way the picture that shows
  belongs, as the city's people are. A cycle covers the 38 pixels the model's own legs cover, so a foot going sideways strays about half a
  pixel, by the model's own check (`report.json`, "off its spot"). Up the screen it slides a little. At 80 pixels a second they take 2.1 cycles
  a second.
- **They cast the long shadow** of the crowd's people, where they had an oval.
- **They get out of doors.** The cab is higher than a man, so three of them walk behind it on the sidewalk and are hidden with no trick. The
  driver no longer comes round the nose: he is on the viewer's side and is there in full size from one picture to the next.
- **The hose** leaves the pump panel's intake, lies before the wheels, goes round the nose 10 pixels ahead of it and over the curb. While it
  is laid, its end and the piece in his hand are at most 3.3 pixels apart, for a tenth of a second at the panel, and 2.2 at the corners.
- **The wheels roll**: a picture for every 5.24 pixels, a third of the way from spoke to spoke on a wheel 25 pixels high.
- **The street is the new one.** The truck stands where the game drives and parks it, in the middle of its half of the road, 24 pixels from
  the curb, which leaves 6 between its box and the curb.

## The scene, for the build

- `layout.json` has every place and way in pixels from the truck's middle, for a truck heading west at this place on a front of ten
  tiles. The game's truck comes from either end by chance, and the fire can be on any tile: neither is laid out here. The smaller truck's
  scene proposes answers (`burning-building-firefighters-2026-12-14/README.md`, "Which fronts it fits").
- The truck's own pictures are those of `brisk-toad-a-larger-fire-truck-2026-12-21`: `models-driven/`, with two men in front, until the
  driver is out, and `models/` then.
- The truck's middle is across from the seventh of the front's ten tiles, so all of it stands before the house and clear of both crosswalks.
  The water reaches the first tile's upper window, six tiles from the truck's middle.
- From the first man to the end of the fourth man's walk it is 305 pixels of sidewalk. Between the third man's feet and
  the front are 38, and she needs 28.
- The second man walks and the hose lies up to the line in the middle of the road, 21 to 24 pixels from the truck's middle.
- `men.zip` has the men, the hose and the water as the game would take them, with `report.json` for their canvases and the point each stands
  on; `shadows.zip` their shadows, with `shadows.json`. The walk is `walk_<view>_<0 to 31>.png` from the side, from behind and between
  the two, the walk with the ax `ax_` and the walk with the hose `hauling_`. A western picture is the eastern one mirrored, half a cycle on; its shadow has a picture of its
  own. Nobody walks toward the viewer here; `render.py` makes that walk too.

## Picks, open to the player's overturn

- The driver lays the hose, and the man beside him is the first at the house.
- The third man stands nearer to the house than the curb, since the truck hides whoever stands behind it.
- Two men are seen in the front seats while it drives; the two others come from the seats behind, which show empty through the glass.
- The truck stands in its lane and not closer to the curb.

## What looks weak

- The truck's doors do not open.
- From 0.5 to 0.8 s the first man is out of the truck and still in his front seat: the picture with two men in front stays until the driver
  is out. A build empties his seat when he gets out.
- A man's shadow inside the truck's is darker than either, as two shadows are in the game; the first man's shows for a fifth of a second before
  he does.
- The clips have 112 and 128 colors. The most used ones of the street, the men, the truck, the water and the fire are kept as they are; the
  others move by up to 42 of 255.

## Making it again

The game and its art are at `645ce428f89b71dca3258171f2aad130b3a9a0d6`; the scripts here are at the head of the pull request that adds this folder. Blender
5.2.5, Godot 4.7.2. From the repository root, with `STREET`, `MEN` and `OUT` folders outside the repository:

```bash
here=docs/evidence/crisp-toad-the-larger-truck-arrives-2026-12-22
git apply $here/street.patch     # no fire truck of the game's own, midday, no screen furniture; taken back afterwards
RIG_STREET=1 $GODOT --path . --resolution 1280x720 --disable-vsync --write-movie STREET/f.png --fixed-fps 30 -- \
  --recipe $here/street.json --recipe-mode scripted --player-view --no-focus-pause --no-save --no-telemetry
git apply -R $here/street.patch
blender --background --factory-startup --python-exit-code 1 --python $here/render.py -- --out MEN
uv run python $here/arrival.py --street STREET --men MEN --out OUT
uv run python $here/arrival.py --street STREET --men MEN --out OUT --sheet
```

`render.py` can be skipped: `men.zip` unpacked into MEN and `shadows.zip` into the same folder are what it writes, less the views nothing here
shows. It takes about 15 minutes and can be called for one pose and view at a time, one call after another. A second
render of the walk with the ax gave the same files byte for byte.

Footprint: 13 files, 3.9 MB.
