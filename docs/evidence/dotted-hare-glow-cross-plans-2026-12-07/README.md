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
- `stills/cross-text-after-plain-seed-4400-wait-7.4.png`: the cross text standing in the real game.
- `stills/failed-trial-crossing-walk-1266-replay-diverges-wait-10.2.png`: a trial that did not show the claim, kept so the
  limit below is on record.

## The still

**Command** (day 1, `--player-view`, the route's line replayed from the probe's `WALKSCRIPT` for game seed 4400, bearings
rounded to whole degrees, which is the walk that says the plain text at 2.5 s and the cross text at 6.3 s):

```sh
tools/shot.sh stills/cross-text-after-plain-seed-4400-wait-7.4.png 7.4 --seed 4400 --day 1 --player-view --no-save --no-telemetry --walk <script>
```

`<script>` is `1.75@95@0.70@90@0.70@90@0.70@90@0.70@90@0.70@90@0.70@90@0.70@90@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@90@0.70@90@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@270@0.70@270@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.70@0@0.55@251@`.

It shows the dog walker beside her with his rim drawn, the cloud still up above her, and the two sentences on two lines where
her words were. On this seed the plain text had been said at 2.5 s (a man shouting beside the market stall), so the cross
text is the one a run lost before the build.

## Limits

- **The brief asked for the crossing walk and the still is of the route's line.** The crossing walk is the probe's own
  reroute (she crosses by the crosswalk when the dog walker's thought goes up); a replay of its positions as a `--walk`
  script does not reproduce it in the game: on game seed 1266 the replay reached the dog walker with his thought sorted as
  keep-away ("That's loud. Let's keep our distance."), not cross, so no cross moment came at the second the probe says
  (the failed-trial still, 10.2 s). The crossing walk's lines are the probe's, in `probe-after-build/`.
- **The wait of `tools/shot.sh` is wall time**, the run's frame timing is not reproducible, and the still is the frame
  taken at the wait named; the series was 7.4 s and 8.0 s, and the second showed no line.
- **A still proves the line is drawn, not that it reads.** Whether two lines of text over the street, covering the rim's
  feet, read well is for the player, by eye.
- **The probe's seeds are game seeds** (`RunCity.started_run` and the day's own streams), unlike the earlier probes' worlds,
  and its walks are a sample of two ways to walk day 1, not of players.
- Footprint: 20 files, about 1.7 MB.
