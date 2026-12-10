# cozy-toad, the park's people: the figures

Evidence for the queue entry cozy-toad's last item, the park has people from the opening shot on
(the record `docs/decisions/2026-12-09-cozy-toad-busy-elk.md`).

## The first attempt (`figures-first-attempt@2x.png`, `@4x.png`)

**Claim.** The three still figures drawn for a park's people, each as the game draws it (the
near-white coat layer multiplied by one of the crowd's coat colours, `Palette.COATS`, the outline
included, with the untinted trim layer above it), beside the crowd's own walker in its front view, on
the park's grass at their own sizes: a standing person holding a paper cup (twice, once mirrored),
an elder seated on a bench (twice), and three children with their arms up beside the playground's
swing frame on its sand, and a park tree. `@2x` is the game's own zoom; `@4x` is for reading the
joins.

**Limits.** A source preview, not a capture of the game: no shadow (the game casts one under each
figure from the shadow page), no light level, no camera. The coats were picked by hand from the
palette, where the game rolls one from the city's seed. It says nothing about where the figures stand
in a park.

**Source.** `art/props/park_{sitter,stander,child}_{body,trim}.svg` at the commit that adds this
folder (`c4cc7ff69`); the pictures stand under `art/crowd/` now, on the crowd's atlas page, and the
seated person's bench is a picture of its own (`art/crowd/park_bench.svg`) drawn under the coat, so
`compose_sheet.py` composes them from there; the crowd walker `art/crowd/walker_front_{body,trim}.svg`, `art/props/swing_frame.svg` and
`art/props/tree_a.svg` from the same commit.

**Command**, from the repository root, into a fresh scratch directory:

```sh
python3 docs/evidence/cozy-toad-park-people-2026-12-10/compose_sheet.py "$SCRATCH/sheet.svg"
tools/svg-preview.sh --out "$SCRATCH/out" --scale 2 --scale 4 "$SCRATCH/sheet.svg"
```

`compose_sheet.py` says how each layer is tinted and placed. `tools/art-defect-check.py` on each
file's own raw render (`--scale 2`) reports the head touching the canvas top and the feet its bottom,
as the crowd walker's own pictures do (the feet anchor is the canvas's bottom row), a sleeve touching
the standing person's canvas side, as the walker's hands do, and three flat colours from outside the
crowd's and the swing frame's pictures: the bench's wood (the café table's `#9c8a72` family), the
child's hair (the park tree's trunk, `#5b4433`) and the standing person's trousers (the café table's
`#5c5248`).

## The bursts in play (`opening-shot-*`, `day-2-park-*`)

**Claim.** The park's people are drawn from the opening shot's first frame, the same people stand
through its rest on the park and the start of its travel back, and on day 2 a park holds its people
while she walks past it, nothing added or removed between frames. `opening-shot-burst-frame-1.png`
is the burst's first frame at full size (the first drawn frame of the shot, on the tutorial park:
two people standing with a cup, an elder on a bench and two children on the playground's sand by
the swing frame); `opening-shot-burst-frames-1-19.png` is every second frame of the three seconds
from it, the second on the park and the travel setting off. `day-2-park-burst-frame-1.png` and
`day-2-park-burst-frames-1-11.png` are the same for day 2, every frame, her walking east along the
park's north side until the bollards hold her.

**Limits.** A burst aims at twelve frames a second, so it shows that nothing changes between its
frames, not a single drawn frame. The machine was loaded by a test run, so these bursts hold 20 and
11 frames over their three seconds rather than 36. The opening shot's window was covered, so its
frames were drawn on demand (`DrawnFrame.wait()`), which draws the same moment an uncovered window
would. The sheets are scaled to 0.3 and reduced to 256 colours to keep the folder small; the two
single frames are full size, reduced to 256 colours. One seed (4242).

**Source.** Game code at `5b3c85319` with a clean tree; the run folders
`rig-030437-seed4242-v0.30.0-rc.11-233-g5b3c85319` (the opening shot) and
`rig-030456-seed4242-v0.30.0-rc.11-233-g5b3c85319` (day 2), each under `asked/burst-*`; only the
frames the sheets show are kept.

**Commands**, from the repository root, `--player-view` for the player's own window:

```sh
tools/shot.sh "$SCRATCH/open.png" 5 --seed 4242 --title --press ui_accept 1 \
    --press snapshot_burst 1.05 --player-view
tools/shot.sh "$SCRATCH/day2.png" 5.5 --seed 4242 --day 2 --spawn zone:0 --walk east \
    --invincible --press snapshot_burst 1 --player-view
python3 -I docs/evidence/cozy-toad-park-people-2026-12-10/make_burst_sheets.py <burst dir> <first> <last> <step> <out.png>
```

The title is held up and started by the accept action at 1 s, so the shot plays and the burst
starts on its first frame; `--spawn zone:0` stands her two tiles off the first multi-block calm
zone's north-west corner, which on this seed is a park. `make_burst_sheets.py` needs Pillow, which
the project's environment does not carry (run here with a local Python holding it).

## Day 12's walk-out (`day-12-walk-out-*`)

**Claim.** When she reaches the swing on day 12, the park's people she can see get up one by one and
walk out as walkers in their own coats, each stood where they were in the same tick, so no frame shows
one of them missing. `day-12-walk-out-get-up-frames-5-13.png` is the person standing with a cup east
of the playground: a still figure up to frame 8, a walker in the same coat on the same spot in frame 9
(the cup goes, since the crowd's walker picture has none), walking south toward the last gap from
frame 10. `day-12-walk-out-east-frames-1-12.png` is the park's east side and its street in consecutive
frames; `day-12-walk-out-park-frames-1-12.png` the park's west side, where the
seated people further from the gap wait their turn on their benches. The benches that come into view
empty at the top edge as the camera follows her north belonged to people out of her sight, who are
gone at once (`ParkCordon`), before she can see them.

**Limits.** One burst of twelve frames a second, so a frame shows that nothing is missing between
frames, not a single drawn frame. She walks north from the swing with a robber after her (the day's
task hand-off), so the camera moves; the park is seed 4242's four-block zone. The run log says 13 of
the park's people got up and 13 out of her sight were gone, and the close came 17.3 s after the swing.
The crops are scaled (0.35 to 0.9) and reduced to 256 colours.

**Source.** Game code at `33b43d547` with a clean tree; the run folder
`rig-035459-seed4242-v0.30.0-rc.11-235-g33b43d547`, `asked/burst-25140638-001` (the second burst,
`burst-28243223-002`, is her walk home past the park and is not kept).

**Command**, from the repository root:

```sh
tools/run.sh --seed 4242 --day 12 --invincible --no-focus-pause --route mark,task,home \
    --player-view --frame-record --after 28 --press ui_accept 1 \
    --press snapshot_burst 19.6 --press snapshot_burst 22.7
python3 -I docs/evidence/cozy-toad-park-people-2026-12-10/make_crop_sheets.py <burst dir> 5 13 <out.png> 560,160,900,520 0.9
```

`--route` walks her to the chalk mark and then the swing; a screenshot cannot carry the presses with a
route (the route rig quits on arrival), so `--frame-record` with `--after` carries them, and
`--no-focus-pause` keeps the run from pausing when its window loses focus. The accept press at 1 s
dismisses the day's brief. The east sheet used the box `560,60,1280,560` at 0.4 and the park sheet
`0,0,840,720` at 0.35.
