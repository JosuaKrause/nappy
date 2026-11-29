# The thought bubbles' arrows: turn back and back to the route (speckled-egret, pull request B)

## The arrow signs as files

`probe/arrow-signs.png` is the two arrows of `art/ui/` rendered by Godot's own SVG parser at 8 times their size
(`Image.load_svg_from_string`), the straight arrow in its four turns on the first row (right, down, left, up: the
clockwise quarter turns the bubble lays it in) and the hooked one on the second (head left at rest, then turned the
same way), each row ending with the picture at its own 14x14 size. **It is a render of the files rotated with
`Image.rotate_90`, not a capture of the game**: it is for judging the drawings as files.

## The bubbles in play

**Claim.** The turn-back bubble carries the hooked blue arrow pointing away from the barrier along the street it shuts,
and the back-to-the-route bubble the straight blue arrow pointing along the straight walk back to the route; both
arrows are read from the street, not from the way she faces.

**Limits.** These are a rig's walks under `--invincible`: the run log's clock reads 0.0 and timing is read from each
`burst.json`. The pictures are one run's: seed 4242's day-1 streets and the crowd and events it placed. Each walk was first
run headless and its run log read for the `cue` line and for `blocked` lines (none); windowed runs one at a time, no
window raised, each ended by `--quit-when-still 2`. The kept frames are cropped to 800x520 around her and re-saved
as 256-colour PNGs (`PIL` fast octree, no dither), which is not the game's output.
**What these do not show:** the arrow in a junction box, and the bubble coming down as she turns back into one, are held
by the suites (`tests/test_hint_watchers.gd`) and not captured; **the vertical street is shown against a soft seal she
skims past on the sidewalk, not a head-on press**: the skip (a soft seal's body) stands on the west sidewalk of a street running
up the screen, she walks north along that sidewalk past it, the bubble goes up with the arrow down and is gone a few frames
later (the watcher ends it when she is level with, or past, the barrier; the suites hold both), so the frame is a flash. A head-on press against a vertical-street seal did not come up in any walk tried on this seed; the
generated-city probe covers the vertical mouths (the record).

**Source.** Branch `feature-speckled-egret-arrows`, revision a102f51fe (the code of this pull request; the runs were made
on the working tree of that commit, whose version string reads `ga926cda42-dirty`, and only tests and docs changed after
them), windowed, seed 4242, `--invincible`, 1280x720.

**Folders.** Each holds the frames named, its `burst.json` (the whole burst's frame times) and `run-log-excerpt.txt`:
the `start`, `cue`, `path`, `cross`, `closure` and `still` lines of the run log, whose first line is the run's version line.

- `turn_back/`: day 1, east along the street to the roadworks on h(8,6), whose barrier panels and closed sign are the bubble's picture: the hooked arrow points left, back the way she came along a street running across the screen (frame 3 at 0.2 s, pressed against the barrier), and is unchanged in frame 15 at 1.2 s after she has turned to walk back west. `tools/shot.sh out.png 20 --seed 4242 --invincible --walk 1.5@160@14@90@5@270@ --press snapshot_burst 14.6 --quit-when-still 2`.
- `turn_back_vertical/`: day 1, east to the sidewalk of the first side street north of the route and north up it: the skip that seals it and the hooked arrow pointing down, away from the skip (frame 5; see the limit above). `tools/shot.sh out.png 14 --seed 4242 --invincible --walk 1.5@160@6.15@90@4@0@ --press snapshot_burst 9.2 --quit-when-still 2`.
- `back_to_route/`: the same run a few frames on, after she has stepped off the route onto the side street's sidewalk: the park tree and the straight blue arrow pointing down, back along the straight walk to the route (frames 12 at 1.0 s and 20 at 1.8 s).

**Kept**, and why: the frames that have the bubble up (the claim), each `burst.json` and excerpt (provenance and
timing), the rendered signs (how they look as files). The rest of each burst and each run's boot output stay in scratch space.
