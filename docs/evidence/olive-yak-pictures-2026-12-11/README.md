# olive-yak pictures: the schoolchildren, the cafe tables and the hut thought · 2026-12-11

Evidence for the entry olive-yak's item "Pictures and words" (pictures only), the record olive-yak-brisk-bison and the review item olive-yak-spotted-beaver.

**Claim.** The schoolchildren's thought cloud holds three children side by side, the cafe tables' a table with its sitter, and the hut thought shows the checkpoint hut where the door has one; every other cloud is as it was, and its words are unchanged.

**Limits.** The stills are three moments of one seed each, taken with scene recipes that place the thing on her sidewalk; they show what the cloud draws, not how often it is raised. That the hut is shown, and no post, while a hut and an alley's post are both in sight is held by the suite (`tests/test_hint_watchers.gd`), not by a still: no still has both in sight. The pictures are quantized to 256 colours for size; the sheet's text is unaffected.

**Revision.** The commit that adds this folder (branch `game-olive-yak-pictures`, on `main` at 96b9b6f7a), Godot 4.7.2.

## Files

- `sheet.png`, `sheet.txt`: every thought cloud the game can raise at play size, with its picture's regions, its sign, her words and its lesson, then every row that declares none and why, then the altered pictures beside their alternatives (the pick marked PICK). Written by `./tools/test.sh probes/olive_yak_thought_sheet.gd`, which writes `build/olive-yak-thought-sheet/`; copied here.
- `options-schoolchildren-and-cafe.png`: the last section of `sheet.png` cut out (y 3430 to 3856), the alternatives lettered A to E.
- `in-game-schoolchildren-day3-seed11.png`: day 3, the director's own schoolchildren (a route bag marble), 3.0 s into the walk: "Those kids are shouting. I'd better keep away." with three children in the cloud.
- `in-game-cafe-day3-seed11.png`: day 3, cafe tables placed on her sidewalk 240 px ahead through the production siting checks, 1.2 s in: "Those diners are chattering. I'll cross the street." with the table and its sitter.
- `in-game-hut-day13-seed11.png`: day 13 at a district door's checkpoint, 1.2 s in: "I can walk through the guard hut." with the hut.
- `recipes/`: the three scene recipes.

## Rerun

```sh
./tools/test.sh probes/olive_yak_thought_sheet.gd
out=$(mktemp -d)
./tools/scene-recipes.sh --recipe docs/evidence/olive-yak-pictures-2026-12-11/recipes/schoolchildren.json \
  --recipe docs/evidence/olive-yak-pictures-2026-12-11/recipes/cafe.json \
  --recipe docs/evidence/olive-yak-pictures-2026-12-11/recipes/hut.json --output "$out" --screenshots
```
