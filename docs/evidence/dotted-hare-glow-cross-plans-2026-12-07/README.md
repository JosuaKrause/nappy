# The glow line's cross half is kept: the plans, the probes and the stills (dotted-hare, 2026-12-07)

**Claim.** On day 1 of a game seed, the glow line's cross text ("A glow means its noise is reaching her. That's why we
cross.") has its own once-a-run count, so a run whose plain text came first still hears it at its first cross moment
where it is unsaid; the plan, its two designs and critiques, the probes that measured the gap, and the probe's run after
the build are here. The decision record is `docs/decisions/2026-12-07-dotted-hare.md`.

**Source revision.** The plan and probes in `plan-final.md`, `design-fable.md`, `plan-opus.md`, `critique-*`,
`discussion/`, `probe/` and `probe-fable/` are the two planners' work on `ba1516cd0` (main), copied unchanged from the
orchestrator's brief folder. `probe-after-build/` and `stills/` are of the build on branch `game-dotted-hare-glow-cross`,
commit `28f1801172700cba989145d0c74f8e7276548929` (the game code of the pull request; nothing under `src/` changed after).

## What is kept and why

- `plan-final.md`: the signed joint plan the build follows; `design-fable.md`, `plan-opus.md`,
  `critique-of-fable-by-opus.md`, `critique-of-opus-by-fable.md` and `discussion/`: how it was reached, with the one
  point the critiques crossed on (one id or two) and its settling.
- `probe/zz_glow_cross_game.gd.txt` and `probe-fable/dotted_hare_glow_first.gd.txt`: the two scratch probes
  (`.gd.txt`, so the engine does not load them) the plan's measurement was made with, kept so the numbers can be traced to
  code; `probe-fable/dotted_hare_glow_first_reconcile.gd.txt` is the one that hands the doorstep as the focus and
  reconciles the two. The parked probe that replaces them is `tests/probes/dotted_hare_glow_cross.gd`.
- `probe/sweep-1x150-bare.txt` (run seeds 1 to 150), `probe/sweep-1000x300-bare.txt` (1000 to 1299),
  `probe-fable/sweep-1-150-bare.txt` and `probe-fable/reconcile-focus-both.txt`: the compact outputs the plan's 450-seed
  table is read from; they are the seed lists the new entry fluffy-wombat (no moment on a crossing walk) names. The
  `.full.txt` dumps (each over 1 MB) are not kept.
- `probe-fable/sweep-1-40-crowd.txt`: the same walks with the crowd stepped, which is why the plan says stepping the crowd
  changes nothing.
- `probe-fable/seed-4400-verbose.txt`: the per-tick lines of game seed 4400, the shape the entry was filed from.
- `probe-after-build/default-seeds-bare.txt`: the `SAID`, `TEXT`, `HELD` and `HELDNONE` lines of
  `tools/test.sh probes/dotted_hare_glow_cross.gd` on its default 161 seeds, bare (322 walks), the measurement the record
  reports. The `RIM` and `SHOWS` lines stay in scratch space.
- `stills/seed-4400-burst-1-sheet.png`, `-burst-2-sheet.png` and their `.json`: the plain text and then the cross text in one run of the real game.
- `stills/failed-trial-crossing-walk-1266-replay-diverges-wait-10.2.png`: a trial that did not show the claim, kept so the
  limit below is on record.

## The bursts

**Two three-second bursts of one run** of game seed 4400, day 1, the route's line replayed from the probe's `WALKSCRIPT` (bearings rounded to whole degrees), windowed at 1280x720 with `--player-view`, each as a contact sheet of every sixth frame (three by two, left to right and top to bottom) and its `burst.json`:

- `stills/seed-4400-burst-1-sheet.png` (from about 1.8 s of wall time): her words "That's loud. Let's keep our distance." about the man shouting, then the plain text "A glow means its noise is reaching her." with his rim drawn and the cloud fading.
- `stills/seed-4400-burst-2-sheet.png` (from about 5.8 s): her words "That's loud. Let's cross at the crosswalk." about the dog walker, then the cross text on two lines ("A glow means its noise is reaching her. That's why we cross.") with his rim drawn, in the same run that said the plain text. Before this change nothing is said here: the run's one line was spent.

**Command:** `tools/shot.sh /tmp/s.png 11 --seed 4400 --day 1 --player-view --no-save --invincible --walk <script> --press snapshot_burst 1.8 --press snapshot_burst 5.8`, with `<script>` `1.75@95@0.70@90@0.70@90@0.70@90@0.70@90@0.70@90@0.70@90@0.70@90@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@90@0.70@90@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@270@0.70@270@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.55@251@`. Source revision: the game code of `cf5cb486ff42e949061a1e3576410e860dd871e5` (the working tree then differed from it in text only).

## Limits

- **The brief asked for the crossing walk and the bursts are of the route's line.** The crossing walk is the probe's own
  reroute (she crosses by the crosswalk when the dog walker's thought goes up); a replay of its positions as a `--walk`
  script does not reproduce it in the game: on game seed 1266 the replay reached the dog walker with his thought sorted as
  keep-away ("That's loud. Let's keep our distance."), not cross, so no cross moment came at the second the probe says
  (the failed-trial still, 10.2 s). The cause is that the probe moves her with physics off, through no body and, bare, no crowd, in fixed 0.1 s steps, and its `WALKSCRIPT` prints the path before the crossing reroute replaces it, so a crossing walk has only `WALKTRAIL`'s half-second samples to replay; in the window she sighted him from another place and the thought was sorted keep-away. The crossing walk's lines are the probe's, in `probe-after-build/`.
- **The wait of `tools/shot.sh` is wall time**, the run's frame timing is not reproducible; a burst's frames carry their measured times in `burst.json`, and where the lines come in a burst is read off the frames.
- **A frame proves the line is drawn, not that it reads.** Whether two lines of text over the street, covering the rim's
  feet, read well is for the player, by eye.
- **The probe's seeds are game seeds** (`RunCity.started_run` and the day's own streams), unlike the earlier probes' worlds,
  and its walks are a sample of two ways to walk day 1, not of players.
- Footprint: 24 files, about 3.4 MB (the two bursts' contact sheets and their two timing files and the plan, probes and outputs above, none over 1 MB).

**Limit, found by the record tall-otter:** the probe kept finished things in the world where the game's tick retires them. The probe's output is the same with the finished retired, checked 2026-12-07.
