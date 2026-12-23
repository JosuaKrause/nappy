# The lamps of the larger fire truck

The player, of a clip with the lamps on the small drawn truck: "why is the fire truck modeled on the old model?" (inbox #2698). This is the
truck that is to take its place (`../brisk-toad-a-larger-fire-truck-2026-12-21/`), with the lamps they described from footage: "firetruck has also
two alternating red lights above the regular forward facing lights. on the top there are four lights on each side diagonally and two in
the middle (we can simplify this, too). the four ones on the side are red white red white with white in the innermost. the two in the
middle are red. the middle ones just alternate while the outer 8 (1 2 3 4 m m 5 6 7 8) follow 5>7>4>2>6>8>3>1>5", and "at the back of a fire
truck there are rear light pairs on each side with red (outer) blue (inner) just alternating on both sides" (inbox #2681 in fluffy-chipmunk).

**Claim.** With four lamps on each side and with two, the lamp that is on can be told from its neighbors at the size in the game. **Limits.** The
clips are put together from the rendered pictures and not captured from a run: the truck is in no day of the game yet. They show three of its eight ways.

| File | What it shows |
|---|---|
| `larger-truck-whole-true-speed.webp`, `larger-truck-whole-quarter-speed.webp` | A, four lamps on each side, over B, two, beside her, as large as on the screen (two pixels for one of the game) |
| `larger-truck-close-true-speed.webp`, `larger-truck-close-quarter-speed.webp` | The same lamps twice as large |
| `render.sh`, `clips.py` | What makes them |

Footprint: 7 files.

## How they flash

- **The row on the roof**, numbered from left to right as one looks at the truck's front, one lamp after the other, a tenth of a second each.
  Four on each side: 5, 7, 4, 2, 6, 8, 3, 1, so each comes on 1.25 times a second. Two on each side: 3, 2, 4, 1, the same rule (the white ones from the
  inside outward, then the red ones), so each comes on 2.5 times a second.
- **A lamp glows after its turn** at 40 in 100 for one turn and at 15 for another.
- **By turns, 0.3 seconds each**: the two in the middle, the two over the headlights, and at the back both red ones, then both blue ones.
- Everything changes on a whole tenth of a second, so every picture of a clip lasts equally long, 0.1 seconds, or 0.4 at a quarter of the speed.

## Make it again

Source revision: the truck's script as it was committed with these clips, on top of 231792b5c848fd2fee64041e8309c601ef65779f. Blender 5.2.5 LTS, with no
window. From the root of the repository with its `docs/evidence` whole, `DIR` a folder outside it:

```sh
here=docs/evidence/lilac-lemur-the-larger-trucks-lamps-2026-12-23
$here/render.sh DIR south-east south north-west
uv run --with numpy --with pillow python $here/clips.py --renders DIR/renders --cuts DIR/cuts
```

`cut_lamps.py` and `compose.py`, which cut the lamps out and lay them over the truck, are those of `../lilac-lemur-flashing-lights-2026-12-22/`.
