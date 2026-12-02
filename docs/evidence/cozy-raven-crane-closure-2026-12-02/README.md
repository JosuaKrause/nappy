# cozy-raven-crane-closure-2026-12-02

Evidence for cozy-raven's red construction crane closing a whole street, built as a seventh kind of
road closure (`RoadClosure.Kind.CRANE`), and for the record of the same name under
`docs/decisions/`.

## Claims

1. **No event placement moves.** Every event fingerprint the design lists prints the same lines on
   main and on the branch over all their seeds and days: `RF`, `LK`, `UF`, `FP`, `DP`, `XF`,
   `placement_rows.gd` and `placement_cells.gd` (`fingerprints.txt`: line counts and a hash of
   the compared lines on each side; a diff of each whole log differs only in timing lines). These
   ran on the first build, whose cranes could take any kind but the fallen tree, so a crane stood
   on twice as many streets as now; no kind reaches an event's placement either way, and `FP` and
   `RF`, rerun once a crane takes only roadworks or an accident, still match main's hashes.
2. **The crane changes only what is said to have closed a street.** The temporary probe
   (`closure_kinds.main.gd`, `closure_kinds.branch.gd`) prints each day's street closures, kind and
   street, for 18 cities and 14 days. Over the 252 days and 468 closed streets the streets are equal
   line for line and in order; 421 keep their kind, and the 47 that change read `crane` on the
   branch, each on an east-west street (`h(...)`). On main those 47 were roadworks 24 and accident
   23: a crane stands only in place of a kind of act I's, never a cordon or a collapse. (The first
   build, without that rule, changed 95, 41 of them cordons and 7 collapses.)
3. **How often.** Cranes a run 2.61; runs with a crane in act I 8 of 18 (44%); closed streets that
   could take a crane 157 of 468 (34%); cranes among the closed streets 47 of 468 (10%)
   (`closure-kinds-branch.txt`, the `CS` lines). By act: 9 of act I's 54 closed streets, 18 of
   act II's 144, 18 of act III's 162, 2 of act IV's 108. The design asks for `CRANE_OFFER` to give about
   half of runs one in act I; 0.6 is kept.
4. **Every day stays winnable.** On all 252 days, home reaches at least two calm areas past every
   closure the day planned (`CW` lines: the fewest any day reaches is 3). It is the invariant the
   closure suite's `case_every_planned_day_keeps_the_invariant` holds over its own twelve cities,
   asked here of the probe's eighteen.
5. **The tower shows from the next street north.** Seed 4242, day 5, closes `accident h(10,5),
   crane h(8,11)` on the branch and `accident h(10,5), roadworks h(8,11)` on main, before and after
   the act I rule (the crane there replaced roadworks).
   `crane-from-the-next-street-north.png` stands her on the near sidewalk of the street north of
   the crane: the jib, hook and the top of the mast show over the roofs of the block between.
   `main-from-the-next-street-north.png` is the same walk on main, where nothing of the roadworks
   shows. `crane-from-its-mouth.png` and `main-from-its-mouth.png` are both at the west mouth's
   barrier, where the turn-back bubble shows the barrier in both. `crane-options.png` puts the four
   side by side, labelled.
6. **The drawing at scale.** `crane-review-sheet.svg` (and its 2x render,
   `crane-review-sheet.png`) stands `art/closures/crane_vertical.svg` (the base) and
   `art/closures/crane_tower.svg` (the tower) where `ClosureMarker` stands them, on a 64px
   carriageway, beside a walker (`art/crowd/walker_front_body.svg`, 38px) and a street tree
   (`art/props/tree_a.svg`, 46px). The art is inlined into the sheet, so it shows the drawings of
   this revision.

## Limits

- Each still is one frame of one build, seed and walk, not a reference for how the crane must look.
  The debug readout is hidden in them (`--press key:4`); the HUD's meters are not.
- The north frame shows one block's depth (256px). A tower behind a deeper zone, or seen from a
  junction box rather than the sidewalk, is not shown.
- The probes' machine was not quiet (`machine-quiet.json`, one record per run, taken just before
  it: a load of 0.39 to 0.74 per core against a quiet ceiling of 0.25). Every claim here is about
  what was printed, never how long it took, so the load changes none of them.
- The tower draws over the closed street's own north sidewalk: in `crane-from-its-mouth.png` two
  seated figures there, inside the barriers, are under it.
- Winnability here is the street-level invariant (calm areas reachable through the open street
  network). The tile-level checks are the closure suite's own (`tests/routes_closures_rig.gd`).

## Source

- Branch: `feature-cozy-raven-crane`, the commit that adds this folder. Main: `b7baed6c1179126caf4d64eff05225b9f4654946`, the branch's
  merge base, checked out detached as a second worktree.
- Probes: `tests/probes/<name>.gd` on each tree, run one at a time by `./tools/test.sh
  probes/<name>.gd`, with `uv run python tools/machine-quiet.py --record <file>` before each run.
  The closure probe is `tests/probes/closure_kinds.gd` on the branch; it is temporary and is kept
  here rather than in `tests/`. Main's copy differs only in what main's code can be asked (no
  `Kind.CRANE`, no `takes_a_crane()`, no `CW` lines); main's `CK` lines are what both print.
- Stills: `tools/shot.sh <png> <seconds> --seed 4242 --day 5 --spawn closure:1 --walk <script>
  --invincible --press key:4 0.5`, with the walk `1p0.8e` after 3s for the mouth and
  `1.5p4.2n2.1e` after 9s for the next street north, on each tree. Godot 4.7.2, 1280x720 window.
- Options picture: `ffmpeg` scaling each still to 640x360, labelling it and stacking the four.

## Rerun

```sh
git worktree add --detach /tmp/crane-main b7baed6c1179126caf4d64eff05225b9f4654946
cp docs/evidence/cozy-raven-crane-closure-2026-12-02/closure_kinds.main.gd /tmp/crane-main/tests/probes/closure_kinds.gd
cp docs/evidence/cozy-raven-crane-closure-2026-12-02/closure_kinds.branch.gd tests/probes/closure_kinds.gd
out=$(mktemp -d)
for p in closure_kinds row_fingerprint look_fingerprint unit_draw_fingerprint placement_fingerprint \
         director_placement_fingerprint excitement_fingerprint placement_rows placement_cells; do
  (cd /tmp/crane-main && ./tools/test.sh probes/$p.gd > "$out/$p.main.log" 2>&1)
  ./tools/test.sh probes/$p.gd > "$out/$p.branch.log" 2>&1
done
diff <(grep '^CK' "$out/closure_kinds.main.log") <(grep '^CK' "$out/closure_kinds.branch.log")
```

`GODOT=/path/to/Godot` points `tools/test.sh` at another engine.
