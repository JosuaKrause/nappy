# olive-yak pictures: the schoolchildren, the cafe tables and the hut thought · 2026-12-11

Evidence for the entry olive-yak's item "Pictures and words" (pictures only), the record olive-yak-brisk-bison and the review item olive-yak-spotted-beaver.

**Claim.** The schoolchildren's thought cloud holds three children side by side, the cafe tables' a table with its sitter, and the hut thought shows the checkpoint hut where the door has one; every other cloud is as it was, and its words are unchanged.

**Limits.** Each still is one moment of one seed; three are taken with scene recipes that place the thing on her sidewalk, and the hut beside its alley posts in a played day zoomed out to 0.6, so that both fit in her view (`VisibleView`, what `EventManager.doors_in_sight()` asks, is the camera's view at that zoom). They show what the cloud draws, not how often it is raised. That a post held back while a hut was in sight asks nothing once the hut has gone, and that a door that has held her asks nothing, are held by the suite (`tests/test_hint_watchers.gd`), not by a still. The pictures are quantized to 256 colours for size; the sheet's text is unaffected.

**Revision.** The commit that adds this folder (branch `game-olive-yak-pictures`, on `main` at 96b9b6f7a), Godot 4.7.2.

## Files

- `sheet.png`, `sheet.txt`: every thought cloud the game can raise at play size, with its picture's regions, its sign, her words and its lesson, then every row that declares none and why, then the altered pictures beside their alternatives (the pick marked PICK). Written by `./tools/test.sh probes/olive_yak_thought_sheet.gd`, which writes `build/olive-yak-thought-sheet/`; copied here.
- `options-schoolchildren-and-cafe.png`: the last section of `sheet.png` cut out (y 3430 to 3856), the alternatives lettered A to E.
- `in-game-schoolchildren-day3-seed11.png`: day 3, the director's own schoolchildren (a route bag marble), 3.0 s into the walk: "Those kids are shouting. I'd better keep away." with three children in the cloud.
- `in-game-cafe-day3-seed11.png`: day 3, cafe tables placed on her sidewalk 240 px ahead through the production siting checks, 1.2 s in: "Those diners are chattering. I'll cross the street." with the table and its sitter.
- `in-game-hut-day13-seed11.png`: day 13 at a district door's checkpoint, 1.2 s in: "I can walk through the guard hut." with the hut.
- `in-game-hut-and-posts-day11-seed5165.png`: day 11, seed 5165, the game's own day (no recipe), stood at the district door `--spawn door:22` names and zoomed out to 0.6, 1.4 s in, standing still: the checkpoint hut and, beside it, both mouths of an alley door with a guard at each (its two posts) are in her view; the cloud holds the hut and the HUD reads "I can walk through the guard hut." The same start run for 9 s logs the walk-through-hut thought once (`thought bubble: walk_through_hut (show 1)`) and no second show, so no thought about the posts follows it. The debug readout on the right is the `--spawn` run's own.
- `recipes/`: the three scene recipes.

## Rerun

```sh
./tools/test.sh probes/olive_yak_thought_sheet.gd
out=$(mktemp -d)
./tools/scene-recipes.sh --recipe docs/evidence/olive-yak-pictures-2026-12-11/recipes/schoolchildren.json \
  --recipe docs/evidence/olive-yak-pictures-2026-12-11/recipes/cafe.json \
  --recipe docs/evidence/olive-yak-pictures-2026-12-11/recipes/hut.json --output "$out" --screenshots
tools/shot.sh "$out/hut-and-posts.png" 1.4 --seed 5165 --day 11 --spawn door:22 --zoom 0.6 --invincible
tools/shot.sh "$out/hut-and-posts-9s.png" 9 --seed 5165 --day 11 --spawn door:22 --zoom 0.6 --invincible
tools/telemetry.sh | grep "thought bubble"
```
