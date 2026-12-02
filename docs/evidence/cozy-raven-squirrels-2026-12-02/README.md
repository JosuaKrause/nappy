# cozy-raven squirrels · 2026-12-02

Evidence for the pull request that builds cozy-raven's squirrels in the park (the record cozy-raven).

- **`squirrels-sheet.png`**: the fifteen pictures under `art/events/squirrel_*.svg`, rendered at
  4x by Godot's own SVG parser (`tools/svg-preview.sh --scale 4`) and laid on the park's grass
  (`Palette.GRASS`) on a ground line, bottom-centre anchored as the game stands them: the five
  sitting views, the five running views in their stretched frame and in their gathered `_b` frame,
  and a row at one scale beside the alley mouse, a pigeon and the crouched cat. The three west-facing
  views are these mirrored in the game and are not drawn here.
- **`burst-sheet.png`, `burst.json`**: six frames of one burst (frames 1, 6, 9, 10, 11 and 12 of
  25, cropped to the 560 by 270 px round the group at full size), and the burst's own timing
  record. Taken with `tools/shot.sh out.png 6 --seed 4242 --day 1 --invincible --spawn
  event:squirrels --walk 4w --press snapshot_burst 0.1` at the branch's commit `10abd2673`: she
  stands 152px east of the group in the park west of her door and walks west at her walk. Frames 1
  to 9 (0.09s to about 1.1s) show the group sitting (the alert holds the same sitting picture),
  frame 10 one bounding off, 11 all three running north over the playground's sand, 12 the last
  leaving view. One run, one seed, one route; it shows what the pictures look like in play and that
  the group leaves as she comes, nothing about other parks or days.
- **`fingerprints.txt`**: the nine fingerprint probes run on the base (`a8600956a`) and on the
  branch, what was compared and what each showed, and the groups-a-day probe's counts. The probe logs
  themselves stay in scratch space (tens of thousands of lines each); the commands in it rerun them.
- **`machine-base.json`, `machine-branch.json`, `machine-branch-after.json`**:
  `tools/machine-quiet.py --record` taken before the base probes, before the branch probes and after
  them. The machine was busy every time (load 0.66 to 1.02 per core, other agents' engines running);
  no comparison above is of a time, so no reading depends on it.
