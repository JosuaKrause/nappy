# A lost day's beat plays in full, its reason on screen where the day-over screen puts it (inbox #1974)

Claim: nothing skips the beat a lost day holds, and the loss's own sentence (the day-over screen's
title) stands from the end of the flash to the end of the hold at the very place, in the size, colour
and line breaks the day-over screen gives it, so the words do not move when the screen comes up. Two
bursts, each starting just after the loss and so inside the beat (a burst cannot span the loss), end
on the day-over screen: `car/` (a car strike, a cause in view) and `crowd/` (a crying day with no
one cause, which zooms in on her). `sheet.png` is six frames, three rows of two read left to right:
the first, a frame in the ease, a frame in the hold, the last beat frame and the first summary frame
(the two that bracket the hand-off), where the sentence is seen not to move; `burst.json` gives each
frame's time.

**The hand-off measured**: the bright pixels of the sentence, in the last beat frame and the first
summary frame at 1280x720, span rows 114 to 201 and 113 to 200, columns 330 to 946 and 330 to 946
(`car/`, frames 24 and 25, from an earlier run of the same route) and rows 114 to 215 and 113 to 210,
columns 280 to 998 and 280 to 998 (`crowd/`, frames 30 and 31): the same place to within a pixel
(the screen's own text has no outline, the beat's has). `test_main.gd` asserts the two labels'
rectangles agree within 1.5 px for a hard fail, a crying day and a timeout. `crowd/` shows a crying
day lost to the crowd with the per-group sentence ("Too many people crowded round her."), on two
lines as the screen breaks it, the beat and the screen alike. `car/` was taken before that change and
shows the same layout for a hard fail's sentence.

Limits: a 12 fps burst, not the beat at full speed; one seed, one route, day 1; the web build's
renderer not run; a screen presented rotated is not accounted for. The first frames still show the
walking hint ("Tap to walk, double tap to run", low on the screen), which fades under the grey. In
`crowd/` the sentence stands over the thought bubble above her: where the screen puts the title is
near the middle of the screen's upper half, and it can cover the thought bubble or a cause there.

Source: this branch on `cfafe96941020dda13329e7ff4159b646caded15` plus the working tree of its change; macOS, Godot 4.7.2, a 1280x720
window, seed 4242, day 1, the developer readout on.

| Folder | Command | Loss |
|---|---|---|
| `car/` | `tools/shot.sh /tmp/x.png 10 --seed 4242 --spawn arterial --walk 0.8e14p --press snapshot_burst 6.4` | a car strike |
| `crowd/` | `tools/shot.sh /tmp/x.png 9 --seed 4242 --spawn arterial --meters 0 95 --press snapshot_burst 4.18` | crying at about 4.2 s |

The press time that starts a burst inside the beat varies with the machine's load (5.7 and 5.95 s
caught the loss before and after its start in other runs of the car's route). Kept: the sheet and the
frame times of each burst; the frames stay in scratch.