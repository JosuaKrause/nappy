# The lamps of the larger fire truck

The player, of a clip with the lamps on the small drawn truck: "why is the fire truck modeled on the old model?" (inbox #2698 in spry-marten). This is the
truck that is to take its place (`../brisk-toad-a-larger-fire-truck-2026-12-21/`), with the lamps they described from footage: "firetruck has also
two alternating red lights above the regular forward facing lights. on the top there are four lights on each side diagonally and two in
the middle (we can simplify this, too). the four ones on the side are red white red white with white in the innermost. the two in the
middle are red. the middle ones just alternate while the outer 8 (1 2 3 4 m m 5 6 7 8) follow 5>7>4>2>6>8>3>1>5", and "at the back of a fire
truck there are rear light pairs on each side with red (outer) blue (inner) just alternating on both sides" (inbox #2681 in fluffy-chipmunk).

**What is built, and what is open.** The truck's own pictures and those of its shining lamps have four lamps on each side. The player's pick between
four and two is open (the review item lilac-lemur-speckled-lark).

**Claim.** The clips show both beside each other, flashing in the order the player gave, for judging whether the lamp that is on can be told from its
neighbors at the size in the game. **Limits.** They are put together from the rendered pictures and not captured from a run: the truck is in no
day of the game yet. They show three of its eight ways.

| File | What it shows |
|---|---|
| `larger-truck-whole-true-speed.webp`, `larger-truck-whole-quarter-speed.webp` | A, four lamps on each side, over B, two, beside her, as large as on the screen (two pixels for one of the game) |
| `larger-truck-close-true-speed.webp`, `larger-truck-close-quarter-speed.webp` | The same lamps twice as large |
| `models/1.00/fire_truck/` | Every shining lamp of the truck with four on each side, in each of the eight ways it shows in: `fire_truck_<way>_<lamp>.png`, laid over the pictures of `../brisk-toad-a-larger-fire-truck-2026-12-21/models/`, 4 pixels wider on either side and higher, with the same middle and bottom row |
| `render.sh`, `clips.py` | What makes them |

Footprint: 113 files.

## How they flash

- **The row on the roof**, numbered from left to right as one looks at the truck's front, one lamp after the other, a tenth of a second each.
  Four on each side: 5, 7, 4, 2, 6, 8, 3, 1, so each comes on 1.25 times a second. Two on each side: 3, 2, 4, 1, the same rule (the white ones from the
  inside outward, then the red ones), so each comes on 2.5 times a second.
- **A lamp glows after its turn** at 40 in 100 for one turn and at 15 for another.
- **By turns, 0.3 seconds each**: the two in the middle, the two over the headlights, and at the back both red ones, then both blue ones.
- **As pictures** the lamps are 106, 71.6 KiB on a page of the game. The two pairs at the back take the most, since both sides are in one picture: a
  picture for each side would be smaller.
- Everything changes on a whole tenth of a second, so every picture of a clip lasts equally long, 0.1 seconds, or 0.4 at a quarter of the speed.

## Make it again

Source revision: the pictures and the clips were made with the scripts and the truck as they are at 14ad47f30925dfb5af863735bd60dd93a4061ac2, reachable through
`refs/pull/2710/head`. Blender 5.2.5 LTS, with no window. The recipe checks that commit out whole, `DIR` a folder outside the repository, and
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
