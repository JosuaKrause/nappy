# An obsolete bubble stands a second and fades with her words (striped-llama)

**Claim.** The wrong-way bubble (the park tree with the blue U-turn arrow) goes up when she walks away from the
route; she turns and walks the arrow's way, so the bubble is obsolete. It stands on, with its arrow and her
words ("The way to the park is to the right.") unchanged while she follows the arrow, then the cloud and her
words fade together over about 0.4 s and are gone. Nothing is cut away.

**What the sheet is.** `obsolete-second-burst-sheet.png`: every third frame of one 36-frame burst (frames 1, 4,
7, ... 34, left to right, top to bottom), each cropped to the cloud, her and the words line. The fade begins
at frame 13 and the bubble is gone by frame 19 (`burst.json` has each frame's measured time).

**Limits.** One seed, one route, one hint (the wrong way), a windowed debug run on day 1 with `--invincible`.
It shows the leaving, not the lesson's timing in real play. The second itself (1.0 s) is read from the run log
line `obsolete after 1.17 s` (the seconds the bubble had stood when it became obsolete), not from the frames.

**Source and command.** Commit 95bc9d906a120b62d698aee929c0a86949ca13e0 (the run was made on that tree just before it was committed, on top of b57575b9a):

`RESOLUTION=960x540 tools/shot.sh /private/tmp/nappy-striped-b.png 12 --seed 4400 --day 1 --invincible --no-save --walk 3w9e --press snapshot_burst 3`

Retained: the sheet, `burst.json`, and the run log's thought lines (`run-log-thought-lines.txt`; the
`walk_wide` pair in it is a loud thing replaced at once, its show given back). The other 33 frames stay in
scratch space.
