# A lost day's beat shows its reason where the day-over screen puts it (inbox #1974)

Claim: the loss's own sentence (the day-over screen's title) stands from the end of the flash to the
end of the hold in the place, size, colour and line breaks the day-over screen gives it, so the words
do not move when the screen comes up; and for a loss no one thing caused, her thought bubble stands
below the sentence rather than under it. Two bursts, each starting just after the loss and so inside
the beat (a burst cannot span the loss), end on the day-over screen: `car/` (a car strike, a cause in
view) and `crowd/` (a crying day lost to the crowd, which zooms in on her). `sheet.png` is six
frames, three rows of two read left to right: the first, a frame in the ease, a frame in the hold,
the last beat frame and the first summary frame (the two that bracket the hand-off) and the last;
`burst.json` gives each frame's time.

**What these bursts do not show**: that nothing skips the beat. They carry no input at all, so they
cannot. That is held by `tests/test_loss_hold.gd` (every kind of press, a key held across the loss
and its release) and `tests/test_main.gd` (taps, a key and Esc through the booted game, for a hard
fail, a crying day and a timeout). The thought bubble's clearance is held by the same two suites;
here it is seen once, in `crowd/`.

**The hand-off measured, the sentence's own pixels only** (cream pixels in rows 90 to 260, which the
paper-white thought bubble is not): in `car/`, the last beat frame (24) and the first summary frame
(25) span rows 114 to 201 and 113 to 200, columns 330 to 946 and 330 to 946; in `crowd/`, frames 30 and
31 span rows 114 to 211 and 113 to 210, columns 267 to 1009 and 267 to 1009. The columns are the same
and the rows differ by 1 px, the screen's own text having no outline where the beat's has. `test_main.gd`
asserts the two labels' rectangles agree within 1.5 px for a hard fail, a crying day and a timeout,
and is the stronger proof. `crowd/` shows the per-group sentence ("Too many people crowded around
her.") on the title's two lines, the beat and the screen alike, with her thought bubble just under
the second line in the beat frames.

Limits: a 12 fps burst, not the beat at full speed; one seed, one route, day 1; a screen presented
rotated and the web build's renderer not run (`tests/test_orientation.gd` holds the portrait
placement through the booted game). The first frames still show the walking hint ("Tap to walk,
double tap to run", low on the screen), which fades under the grey.

Source: this branch's commit `41e5fecd3bdb8a44ce1698c7c65405a7eac30289`, a clean checkout (the
evidence files are added by the commit after it); macOS, Godot 4.7.2, a 1280x720 window, seed 4242,
day 1, the developer readout on.

| Folder | Command | Loss |
|---|---|---|
| `car/` | `tools/shot.sh /tmp/x.png 10 --seed 4242 --spawn arterial --walk 0.8e14p --press snapshot_burst 6.4` | a car strike |
| `crowd/` | `tools/shot.sh /tmp/x.png 9 --seed 4242 --spawn arterial --meters 0 95 --press snapshot_burst 4.18` | crying at about 4.2 s |

The press time that starts a burst inside the beat varies with the machine's load. Kept: the sheet
and the frame times of each burst; the frames stay in scratch.
