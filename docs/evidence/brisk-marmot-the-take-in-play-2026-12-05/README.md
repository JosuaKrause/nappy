# The take, in play and against the design's bar (brisk-marmot, the crowd's half and the take)

**Claim.** In a real run the unmarked van stops beside a walker, its man (a policeman) runs at that walker, grips them and
walks them to the van's door, and the walker never jumps, doubles or pops in: the held passer-by is drawn where the walker
stood, in the walker's coat. **Limits.** One seed, one burst, one take, the camera parked on the man (`--follow`); a frame
shows that nothing jumped in that take, not that none ever does. The combined suite `tests/test_van_takes_a_passer_by.gd`
holds the frame-by-frame guarantee (the walker leaves the crowd on the frame the held passer-by first appears at the walker's
own spot, in its coat, and the crowd's count is the day's). The run is under `--invincible`, so the clock reads 3:00 in
the run log and the HUD throughout.

**Source.** The branch `fix-brisk-marmot-the-take` on `main` at `cb9f6f509` with this pull request's changes (the capture
was taken from the tree that is its first commit).

**Capture command** (a burst of the first take after second 9, 30 frames, from the `burst.json` beside it):

    RESOLUTION=1280x720 tools/shot.sh /tmp/take5.png 40 --seed 4242 --day 8 --force abduction 3 --invincible \
        --spawn arterial --walk north --follow policeman_giving_chase --press snapshot_burst 9

**What is retained.** `burst-frames-1-9.png` and `burst-frames-10-18.png` are the burst's frames 1 to 18, each cropped to
240 by 200 px round the man (the camera is on him) and enlarged three times, nearest neighbour, numbered in yellow. Frames
1 to 3: the man runs at a brown-coat walker, who walks on. Frame 4: the man grips them (the held pictures: the walker's arm
up, the man's hand on them) in the spot and the coat the walker had a frame before. Frames 4 to 12: the two walk together
to the van's door, and in frame 13 both are in. `run-log-excerpt.txt` is the run log's `stops at` and `taken` lines, whose
first take (88 px from her) is this one; the later lines show a van stopping and a take, and one man who takes nobody
(`no passer-by in reach`). `burst.json` holds the frame times. The 30 frames themselves and the rest of the run log are not kept.

**Judged for a jump.** Between frames 3 and 4 the brown-coat walker's feet and coat are in the same place, the walking
pose becomes the held pose, and there is no second walker in that spot; frames 4 to 12 move by a steady stride per frame.
I found none.

## The probe

`probe-passers-by-before.txt` is `tools/test.sh probes/brisk_marmot_passers_by.gd`'s output on the pull request's first
commit; `probe-passers-by-after.txt` is the same probe, days and seeds on the commit that makes the quarry he runs at stay
his, in her view or out of it and whoever stands nearer him, with the stop's conditions counted (the
`PASSERS_BY_CONDITIONS` lines, read before the van's step on each tick; "somebody in reach" is read as nobody on the
ticks before the manager has handed the van its man, since a van not yet handed one answers true). Three cities (seeds 4242, 1 and 77), days 8, 10, 12 and
14, fourteen sidewalk places a city, her walking toward the real van, the crowd warm: per day, the van that takes a
passer-by and the van that comes for her (the rung's copy at progress 4, whose man comes for her, so its "nobody" is not a
failed take). Figures against the design's bar are in the pull request.
## The probe against the stop-share design (section 7's bars)

`probe-passers-by-stop-share-before.txt` and `probe-passers-by-stop-share-after.txt` are the `PASSERS_BY`, `FIGURE` and `BAR` lines of
`tools/test.sh probes/brisk_marmot_passers_by.gd` (the probe as checked in on this pull request, which prints section 9's figures
for both kinds on the same passes and her standing still from the stop), run on the approved head `34ff3383d` (before) and on the
head that builds the stop-share amendment (after). Same cities (seeds 4242, 1 and 77), days 8, 10, 12 and 14, fourteen sidewalk
places a city, 41 vans a day. A line shows the figure, the bar and whether it is met; a bar missed is reported and nothing is
tuned. `PROBE_ONLY=<seed>/<day>/<place>,...` runs only those passes. One probe run is 17 minutes on the author's machine; the
crowd is seeded, so a rerun on the same build prints the same lines.
