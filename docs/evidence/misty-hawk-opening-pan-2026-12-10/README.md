# misty-hawk: cars on the pan, squirrels from the first frame, a morning fade (2026-12-10)

**The claim.** Day 1's opening shot has cars driving on the pan in nearly every sampled frame, with none in the home block's picture from the moment it comes into view, through the hand-over and the first seconds of play (frames 18 to 35 of the end burst show none), and none at her door after a skip; the squirrel group is pinned in the park for the shot; and a warm veil rises over the last 0.8 s, is still present (weaker) on the first play frame and is gone a few frames later, with the door visible throughout. A press in the shot's last seconds lets the veil fall from where it stood.

**Limits.** One seed (4242), one window (1280x720), one desktop run per burst, bursts of 36 frames about 0.08 s apart (so single drawn frames are not shown). The pan sheet shows cars in most sampled frames, but a car is in view for under a second, so the share over the whole pan (a median 0.78 of its ticks over 52 seeds) rests on the headless probe (record misty-hawk), not on these pictures. Squirrels and the park's people are small at the sheets' reduced size. The veil's strength is judged by eye here; the test follows its curve frame by frame.

## Files

- `pan-first-two-bursts-every-third-frame.png`: the pan, bursts 1 and 2 (1.2 s and 4.4 s in), every third frame at a quarter size.
- `end-burst-frames-0-17.png`, `end-burst-frames-18-35.png`: a burst of the shot's end and the first play seconds, every frame. Frames 6 to 12 are the door beat with the veil rising; frame 13 is the first play frame with her and the HUD up and the veil weaker; the veil is gone by about frame 20.
- `skip-burst-frames-0-17.png`: a burst around a skipped shot: frame 5 is the first frame of her view, untinted.
- `make_sheets.py`: the script that made the sheets (needs Pillow).

## Source and commands

Revision `00ede5e48` (src/ identical to this branch's head). `tools/shot.sh <out.png> 12 --seed 4242 --title --press ui_accept 1 --press snapshot_burst 1.2 --press snapshot_burst 4.4 --press snapshot_burst 7.6 --player-view`; the end burst: the same with `11` and `--press snapshot_burst 6.5`; the skipped one: `10 ... --press ui_accept 1 --press key:space 6.2 --press snapshot_burst 5.8 --player-view`. Sheets: `python3 -I make_sheets.py whole <bursts...> <out>` and `python3 -I make_sheets.py end <burst> <first> <last> <out>`.

Left out: the other frames, the run logs, the stills.
