# The lamps of the larger fire truck

The player, of a clip with the lamps on the small drawn truck: "why is the fire truck modeled on the old model?" (inbox #2698 in spry-marten). This is the
truck that is to take its place (`../brisk-toad-a-larger-fire-truck-2026-12-21/`), with the lamps they described from footage: "firetruck has also
two alternating red lights above the regular forward facing lights. on the top there are four lights on each side diagonally and two in
the middle (we can simplify this, too). the four ones on the side are red white red white with white in the innermost. the two in the
middle are red. the middle ones just alternate while the outer 8 (1 2 3 4 m m 5 6 7 8) follow 5>7>4>2>6>8>3>1>5", and "at the back of a fire
truck there are rear light pairs on each side with red (outer) blue (inner) just alternating on both sides" (inbox #2681 in fluffy-chipmunk).

**The current proposal** is the fade of the police car on this truck: "we should do the same with the fire truck lights", and of the police car's
one run above two, "I like A" (both inbox #2752). The clips show the large truck with one run (A) above two (B); one run is the player's answer:
asked of the clip "Fire truck's lights (clip, twice as large)", they wrote "Fire truck's lights (clip, twice as large). Compare -- A" (inbox #2752).
**What is open** is whether a corner of the cab has four lamps or two (the review item lilac-lemur-speckled-lark). The truck's own pictures and those
of its shining lamps have four.

**Claim.** The clips show the lamps as they are meant to flash, in the player's order, for judging it by eye at the size in the game. **Limits.** They
are put together from the rendered pictures and not captured from a run: the truck is in no day of the game yet, its wheels do not turn and it casts
no shadow. They show three of its eight ways. Dusk is the day's light put over the road, the truck and her by the script, with 0.12 of the day left in
the first act, the shining lamps left as they are, as the game draws them.

| File | What it shows |
|---|---|
| `larger-truck-one-and-two-runs-true-speed.webp` | A, one run, above B, two runs half a round apart, beside her, as large as on the screen (two pixels for one of the game) |
| `larger-truck-one-and-two-runs-close-true-speed.webp`, `larger-truck-one-and-two-runs-close-quarter-speed.webp` | The same lamps twice as large, at the true speed and at a quarter of it |
| `larger-truck-one-and-two-runs-dusk.webp` | The first at dusk |
| `larger-truck-whole-true-speed.webp`, `larger-truck-whole-quarter-speed.webp` | Earlier: four lamps on each side (top) and two (bottom), one run with a short glow, as large as on the screen |
| `larger-truck-close-true-speed.webp`, `larger-truck-close-quarter-speed.webp` | Earlier: the same twice as large |
| `models/1.00/fire_truck/` | Every shining lamp of the truck with four on each side, in each of the eight ways it shows in: `fire_truck_<way>_<lamp>.png`, laid over the pictures of `../brisk-toad-a-larger-fire-truck-2026-12-21/models/`, 4 pixels wider on either side and higher, with the same middle and bottom row |
| `runs.py` | Makes and measures the clips of one and two runs |
| `render.sh`, `clips.py` | Make the lamps' pictures and the earlier clips |

Footprint: 118 files.

## How they flash

- **The row on the roof**, numbered from left to right as one looks at the truck's front: 5, 7, 4, 2, 6, 8, 3, 1, a tenth of a second each. A lamp
  is at full on its turn and then fades evenly, in steps of 0.05 seconds, the last step dark, until it comes on again.
- **A, one run:** each lamp fades over 0.7 seconds and comes on 1.25 times a second.
- **B, two runs half a round apart:** each lamp fades over 0.3 seconds and comes on 2.5 times a second. Half a round of eight lamps is four whole
  turns, so two neighbors are always on together: 5 and 6, then 7 and 8, then 3 and 4, then 1 and 2.
- **By turns, 0.3 seconds each, fading over the other's turn**: the two in the middle, the two over the headlights, and at the back both red ones,
  then both blue ones. Each comes on 1.67 times a second.
- **The earlier clips** have one run, a glow after a lamp's turn at 40 in 100 for one turn and at 15 for another, and no fade on the pairs. With two
  lamps on a side their order is 3, 2, 4, 1.
- **As pictures** the lamps are 106, 71.6 KiB on a page of the game. The two pairs at the back take the most, since both sides are in one picture.
- **Read back from the files** by `runs.py`: each clip of one and two runs is 48 pictures that all last 0.05 seconds (0.2 at a quarter of the
  speed), plays for ever, comes round after 2.4 seconds, and has no picture twice in a row, the last and the first included. All the lamps together
  cover at most 745 pixels of the game, 0.32% of the screen at the play zoom.

## Make it again

The clips of one and two runs need no render: the script, the truck's pictures and the lamps' are those of the commit
267f9fa64b8b6a60a738e2b67b3f67178a859803, reachable through `refs/pull/2754/head`. From the root of the repository, its `docs/evidence` whole:

```sh
uv run --with pillow python docs/evidence/lilac-lemur-the-larger-trucks-lamps-2026-12-23/runs.py
```

The lamps' pictures and the earlier clips were made with the scripts and the truck as they are at 14ad47f30925dfb5af863735bd60dd93a4061ac2,
reachable through `refs/pull/2710/head`. Blender 5.2.5 LTS, with no window. The recipe checks that commit out whole, `DIR` a folder outside the repository, and
writes there:

```sh
git fetch origin refs/pull/2710/head
git worktree add --detach DIR/all 14ad47f30925dfb5af863735bd60dd93a4061ac2 && cd DIR/all
here=docs/evidence/lilac-lemur-the-larger-trucks-lamps-2026-12-23
$here/render.sh DIR            # an hour and a half; the clips need south-east, south and north-west alone
uv run --with numpy --with pillow python $here/clips.py --renders DIR/renders --cuts DIR/cuts
mkdir -p $here/models/1.00/fire_truck && cp DIR/cuts/4/fire_truck_*.png $here/models/1.00/fire_truck/
```

`cut_lamps.py` and `compose.py`, which cut the lamps out and lay them over the truck, are those of `../lilac-lemur-flashing-lights-2026-12-22/`.
