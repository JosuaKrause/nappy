# The mark's touch finds its words' glyphs cached: the HUD draws both lines once at the dawn

Evidence for the queue entry merry-walrus (the lag, speckled-elk #1811; inbox #1869 in misty-chipmunk), item `place-the-task-in-pieces.md`, its first bullet. The cause is in
`../merry-walrus-touch-tail-2026-12-01/`: a mark's touch is followed by 6.9 to 10.4 ms of `physics_tail` in a window because the touch's two new lines of text are the first
draw of their glyphs. This folder measures the cut that bullet names, built.

**What was built.** When the HUD hears that a mark with words is on offer (`Hud._on_contact_available()`, at the dawn), it draws the mark's message once with the Teach label's
font, size 38, outline 12, and the line the touch will put in the resistance label ("out there: ..." for the perform step the mark unlocks) once with that label's font, size 12,
outline 5, through `GlyphWarmUp` into a `ScratchCanvas` item freed at once (`src/ui/glyph_warm_up.gd`, `src/ui/scratch_canvas.gd`). Both draw at the HUD's viewport's
oversampling (`Viewport.get_oversampling()`).

**Claim.** In windowed `--route` walks of days 8, 10 and 11 on seeds 4242 and 67 at 1280x720, the `physics_tail` of the mark's touch fell from 7.2 to 7.8 ms to 0.4 to 0.7 ms (the first build, which drew at oversampling 1.0, read 0.3 to 0.7 at 1280x720), and
the touch's frame by 5.7 to 9.2 ms (`touch-frames.md`: the frame falls by less than the tail only where the walk differs between runs). The warm-up costs 6.6 to 7.8 ms once when the mark is offered,
in `start_day()` before the clock runs (the `[WARMUP]` lines: the day's mark is offered at the dawn); the perform step's offer after the touch draws nothing (0.00 ms). The largest
`physics_tail` elsewhere in a run is 0.8 to 1.6 ms on main and 0.8 to 1.6 ms on the change; it moved by 0.2 ms in two walks (8 / 67: 0.8 to 1.0, 11 / 67: 1.4 to 1.6), which is run-to-run noise at this load. Nothing placed changed: `tests/probes/director_placement_fingerprint.gd` prints the same 2359 `DP` lines on main and
on the change (`diff` finds none).

**The other window size, lapped once** (the brief's question): at **1920x1080** (the project stretches its canvas, so the content scale is 1.5) **a draw at the default oversampling
misses**: the first build, which drew with `Font.draw_string()`'s default, left the touch's tail at 10.3 and 12.0 ms against main's 10.8 and 11.0 (the tail is 10 to 12 ms there
rather than 7 to 8, since the glyphs are 1.5 times as large). A throwaway canvas item belongs to no viewport, so it rasterizes at oversampling 1.0, and the labels ask for 1.5. The
built cut passes `Viewport.get_oversampling()` as the draws' `oversampling` parameter, and the touch's tail there is 0.7 and 0.6 ms (a second pair of 1920x1080 runs of the same
build, taken before the `[WARMUP]` print was added, gave 0.7 and 0.5). Full screen on a hiDPI display, and any content scale or window size other than 1280x720 and 1920x1080, were not run; the factor is
read at the offer, so a window resized after the dawn warms the glyphs at the size it had then.

**Limits.**
- One machine, the fanless MacBook Air (`Mac14,2`, Apple M2, 8 cores), Godot 4.7.2-stable, OpenGL compatibility over Metal, 60 Hz display, the project's VSync setting. One run of each walk and
  build: a tail of 7 to 8 ms against 0.4 to 0.7 is not a difference a load of 0.24 to 0.53 per core moves, and a frame time of the touch (`touch-frames.md`'s `frame ms`) is read as noise of a few ms.
- **The walks boot at the day**, so the font cache holds none of the day's glyphs before the dawn. A player who reaches day 8 through the earlier days has some of them cached (day 1's lessons at the
  Teach label's size, the earlier marks' words), so a touch there costs less than the walk's by a share not measured, and the warm-up's draw costs less than 6.6 to 7.8 ms by the same share.
- The release HUD (`--player-view`) draws the task as "out there: ..." only. A debug build's line is "resistance ***..   out there: ...", whose extra glyphs (the dots and the stars) are not drawn
  ahead, and they are a few glyphs the earlier lines of the day have already put on screen.
- Days 6, 7, 9, 12 and 13 were not walked. They go through the same two calls (every mark with a `brief`).
- The `[WARMUP]` times come from a throwaway print around the call (never committed) in the built cut's six 1280x720 runs and its first pair at 1920x1080; the two 1920x1080 runs without
  the print are the second pair above.
- The walk is the dev route rig's, not a person's play, and a day's clock stands still in it.
- The touch frame's `resistance` bucket (2 to 33 ms by day) is unchanged by the cut; it is why day 10's frame is 41 ms with a tail of 0.6.

**Source revision.** Baseline: `origin/main` 6768609f0f6defa2dea789538d42a59e33cd24cb, a detached scratch checkout. The change: this branch's head, with tracked changes none except the throwaway
`[WARMUP]` print in the runs that carry it. `tools/check.sh` was run in each checkout to bake the atlases and import before any run.

## What was run

```sh
python3 ../merry-walrus-what-is-left-2026-12-01/measure.py --root CHECKOUT --output NEW_DIR --mode windowed --plan 8:4242 --repeats 1 --godot /Applications/Godot.app/Contents/MacOS/Godot
# the same, one scenario at a time, for 10:4242 11:4242 8:67 10:67 11:67; main and the change alternated
# 1920x1080: the same with measure.py's "1280x720" replaced by "1920x1080", plan 8:4242 10:67
python3 analyze.py SCRATCH > the tables
./tools/test.sh probes/director_placement_fingerprint.gd | rg '^DP ' > main.dp   # and the same in the change; diff
```

`measure.py` runs `--seed S --day D --route mark,task,calm,home --invincible --no-title --no-focus-pause --no-save --frame-record --player-view --after 300`.

## What is kept

| file | what it holds |
|---|---|
| `touch-frames.md` | the touch frame of each walk, main, the first build and the built cut; the dawn's warm-up times; the 1920x1080 pair |
| `runs.md` | the machine's load before each run and the engines beside it |
| `analyze.py` | the script that reads the run folders and prints both tables |

The frame records (200 to 430 KB each) and logs are not kept: the tables hold the rows the claim reads. Nothing was discarded: the 24 runs of the tables, the pair at 1920x1080 named above, and six 1280x720 runs of the first build with the `[WARMUP]` print (they gave the dawn's 6.6 to 7.6 ms before the oversampling was added, which the built cut's own runs repeat) were all made and read.
