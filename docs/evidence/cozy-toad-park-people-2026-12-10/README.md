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
three seated elders on their benches and two children on the playground's sand by the swing frame);
`opening-shot-burst-frames-1-33.png` is every fourth frame of the three seconds from it, the second
on the park and the travel setting off. `day-2-park-burst-frame-1.png` and
`day-2-park-burst-frames-1-33.png` are the same for day 2, her walking east along the park's north
side (a person standing with a cup, elders on benches, a child) until the bollards hold her.

**Limits.** A burst is twelve frames a second, so it shows that nothing changes between its frames,
not a single drawn frame. The windows were covered, so every frame was drawn on demand
(`DrawnFrame.wait()`), which draws the same moment an uncovered window would. The sheets are scaled
to 0.3 and reduced to 256 colours to keep the folder small; the two single frames are full size,
reduced to 256 colours. One seed (4242). On this seed the tutorial park's three grown-ups all rolled
seated, which the placement allows (`ParkPeople.SITTING_SHARE`, a half, rolled per person).

**Source.** Game code at `cdfaf89ac`, this pull request's second commit, with a clean tree; the run
folders `rig-024437-seed4242-v0.30.0-rc.11-231-gcdfaf89ac` (the opening shot) and
`rig-024449-seed4242-v0.30.0-rc.11-231-gcdfaf89ac` (day 2), each under `asked/burst-*`; only the
frames the sheets show are kept.

**Commands**, from the repository root, `--player-view` for the player's own window:

```sh
tools/shot.sh "$SCRATCH/open.png" 5 --seed 4242 --title --press ui_accept 1 \
    --press snapshot_burst 1.05 --player-view
tools/shot.sh "$SCRATCH/day2.png" 5.5 --seed 4242 --day 2 --spawn zone:0 --walk east \
    --invincible --press snapshot_burst 1 --player-view
python3 -I docs/evidence/cozy-toad-park-people-2026-12-10/make_burst_sheets.py <burst dir> 1 36 4 <out.png>
```

The title is held up and started by the accept action at 1 s, so the shot plays and the burst
starts on its first frame; `--spawn zone:0` stands her two tiles off the first multi-block calm
zone's north-west corner, which on this seed is a park. `make_burst_sheets.py` needs Pillow, which
the project's environment does not carry (run here with a local Python holding it).
