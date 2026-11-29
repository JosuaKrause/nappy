# The thought bubbles' arrows: turn back and back to the route (speckled-egret, pull request B)

## The arrow signs as files

`probe/arrow-signs.png` is the two arrows of `art/ui/` rendered by Godot's own SVG parser at 8 times their size
(`Image.load_svg_from_string`), the straight arrow in its four turns on the first row (right, down, left, up: the
clockwise quarter turns the bubble lays it in) and the hooked one on the second (head left at rest, then turned the
same way), each row ending with the picture at its own 14x14 size. **It is a render of the files rotated with
`Image.rotate_90`, not a capture of the game**: it is for judging the drawings as files.

## The bubbles in play

**Claim.** The turn-back bubble carries the hooked blue arrow pointing away from the barrier along the street it shuts,
only when she walks into the barrier along that street (head-on), and the back-to-the-route bubble the straight blue
arrow pointing along the straight walk back to the route; both arrows are read from the street, not from the way she faces.

**Limits.** These are a rig's walks under `--invincible`: the run log's clock reads 0.0 and timing is read from each
`burst.json`. The pictures are one run's: seed 4242's day-1 streets and the crowd and events it placed. Each walk was
first run headless (`--frame-record`, which a headless run needs to keep walking; `--no-focus-pause`) and its run log read
for the `cue` lines and for `blocked` lines (none); windowed runs one at a time after a check that no other windowed
Godot was running, no window raised, each ended by `--quit-when-still 2`. The windowed run is not the headless run:
the crowd and the timing differ, so each walk's cue lines are the windowed run's own (`run-log-excerpt.txt`). The kept
frames are cropped to 800x520 around her and re-saved as 256-colour PNGs (`PIL` fast octree, no dither), which is
not the game's output; the debug readout at the right edge is the rig's.
**What these do not show:** a press from the side, or the graze of a long body's end (no bubble goes up in either),
and the arrow from a box that was entered by a cross arm, are held by the suites (`tests/test_hint_watchers.gd`) and the probe, not captured;
the horizontal frame is a press from the south sidewalk into scaffolding on a street running across the screen, and
the walk's last step (back west) did not come inside that burst, so the arrow after a turn is shown on the vertical
street only. A skim of the same seal on the vertical street's sidewalk shows no bubble (that walk's cue lines hold no `turn_back`).

**Source.** Branch `feature-speckled-egret-arrows`. The first three folders were captured on the code of 5292b474d
(the working tree whose content that commit holds, version string `g8a6556061-dirty`); `turn_back_closure/` on the working tree whose
content cd5025db3 holds (version string `g80c1b2ff3-dirty`). Windowed, seed 4242, `--invincible`, 1280x720.

**Folders.** Each holds the frames named, its `burst.json` (the whole burst's frame times) and `run-log-excerpt.txt`:
the `start`, `cue`, `path`, `cross`, `closure` and `still` lines of the run log, whose first line is the run's version line.

- `turn_back/`: day 1, east along the south sidewalk of the doorstep street into the scaffolding that seals it, a street running across the screen: the hooked arrow points left, back the way she came, her pressed against the scaffolding (frame 16). `tools/shot.sh out.png 20 --seed 4242 --invincible --walk 1.8@160@10@90@1.5@270@ --press snapshot_burst 9.0 --quit-when-still 2`.
- `turn_back_closure/`: day 1, east along the doorstep street to the roadworks on h(8,6), whose barrier panels and closed sign are the bubble's picture: she presses it from the junction box she came into from the west, and the hooked arrow points left, back along the arm she came by (frame 4); she turns and walks back west and the arrow is unchanged (frame 19). A road closure's barriers stand against the junction box, so every closure is pressed this way. `tools/shot.sh out.png 22 --seed 4242 --invincible --walk 1.2@160@14@90@5@270@ --press snapshot_burst 14.4 --quit-when-still 2`.
- `turn_back_vertical/`: day 1, east to the sidewalk of the first side street north of the route and north up it, head-on into the skip that seals it, a street running up the screen: the hooked arrow points down, away from the skip, back the way she came (frame 10); she turns round and walks south and the arrow is unchanged (frame 19); a moment later she is in the junction box and the bubble is gone (frame 22). `tools/shot.sh out.png 16 --seed 4242 --invincible --walk 1.5@160@6.3@90@3@0@1.5@180@ --press snapshot_burst 9.5 --quit-when-still 2`.
- `back_to_route/`: day 1, she walks up the side street's sidewalk, off the route, beside the skip, and the park tree and the straight blue arrow pointing down, back along the straight walk to the route (frames 10 and 25). No turn-back bubble goes up on this walk. `tools/shot.sh out.png 14 --seed 4242 --invincible --walk 1.5@160@6.15@90@4@0@ --press snapshot_burst 9.2 --quit-when-still 2`.

**Kept**, and why: the frames that have the bubble up (the claim) and the one where it has come down, each `burst.json` and excerpt
(provenance and timing), the rendered signs (how they look as files). The rest of each burst and each run's boot output stay in scratch space.
