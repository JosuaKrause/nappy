# Her thought in words, on the HUD, while the thought bubble stands

**Claim.** While a thought bubble stands over her, one line in her voice stands on the HUD above the teaching line
and says the same thought, and the two go up, change and come down together. Seven of the eight hints are shown in
play, each with its cloud and its line; the wrong way is shown said left, down and up on an upright screen and up on
a turned one (where the world's left arrow points up on the glass); day 1's start is shown in the joystick scheme,
the tap scheme and a turned screen, with the walking lesson and the way-to-the-park thought up together.

**Limits.** These are stills of a rig's invincible walks, one seed, chosen from bursts of 36 frames: they show that a
line is up with its cloud, not how long either stands (the suites hold that). **The walk-wide-of-a-noise hint is not
here**: six attempts (construction, a leaf blower, a yeller and a busker forced on days 2 and 3, walked toward) put no
amber caret ahead of her, so it has no picture; its line is held by the `HintWords` and HUD suites. The walks the
earlier thought-bubble evidence recorded no longer stage the same hint on this seed, so each still is named by what its
frame shows. The turned stills are screenshots of the rotated window, so their text reads top to bottom; whether the
turned arrow and its words agree is read from `05-wrong-way-up-turned.png` (the arrow in its cloud points up on the
glass) and is for a person to confirm on a phone. The lettering is the engine's in a windowed run at 1280x720
(720x1280 turned). Stills 06 to 13 are the middle of the frame (x 240..1040, y 60..620) to keep the folder small; 01 to
05 are whole frames, so the controls' corners show.

**Source.** Branch `feature-thought-in-words` at de162f433 (the work commit) on `origin/main` 853b0c37b; windowed, seed
4242, `--invincible --player-view` (the release HUD), one run at a time. Each still is one frame of the burst
`--press snapshot_burst N` writes, kept with `crop-still.py` (frame number in the table); the bursts themselves stay in
the run's telemetry folder.

| Still | Command (after `tools/shot.sh out.png SECONDS --seed 4242 --invincible --player-view`) | Frame |
| --- | --- | --- |
| 01 the way to the park, joystick scheme | `--touch --controls joystick --walk 4@90@ --press snapshot_burst 1`, 10 s | 4 |
| 02 the wrong way, said left, joystick | the same burst | 20 |
| 03 the way to the park, tap scheme | `--touch --controls tap --walk 4@90@ --press snapshot_burst 1`, 10 s | 4 |
| 04 the way to the park, screen turned | `RESOLUTION=720x1280`, `--touch --controls joystick --walk 4@90@ --press snapshot_burst 1`, 10 s | 4 |
| 05 the wrong way, up from here, turned | the same burst | 28 |
| 06 the wrong way, down from here | `--walk 3@270@8@0@ --press snapshot_burst 4`, 17 s | 4 |
| 07 the wrong way, up from here | `--walk 3@270@8@180@ --press snapshot_burst 4`, 17 s | 19 |
| 08 use the crosswalk | `--walk 1@180@ --press snapshot_burst 1`, 10 s | 12 |
| 09 cross the street | `--day 2 --walk 6@180@6@270@ --press snapshot_burst 8`, 14 s | 8 |
| 10 turn back, with an arrow | `--day 3 --force construction 1 --walk 12@270@ --press snapshot_burst 5`, 16 s | 8 |
| 11 turn back, no arrow (pressed against a van) | `--day 2 --force leaf_blower 1 --walk 12@270@ --press snapshot_burst 5`, 15 s | 8 |
| 12 the chalk mark | `--day 6 --walk 0.4@180@8p --press snapshot_burst 1`, 12 s | 8 |
| 13 the checkpoint hut | `--day 9 --walk 10@90@ --press snapshot_burst 3`, 14 s | 8 |

Retained: these thirteen stills and `crop-still.py`. Left in scratch: the other frames of each burst, the contact
sheets used to choose them and the runs that staged nothing.
