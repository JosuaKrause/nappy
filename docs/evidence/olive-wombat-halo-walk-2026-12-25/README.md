# The walk the halo's cost was measured over

**Why it is here:** the record `docs/decisions/2026-12-24-olive-wombat-crisp-hare.md` (the halo leaves out
who cannot reach her) holds figures from a replay of one walk. These files let the replay be made again.

**The claim and its limits:** with the walk carried out headless on a desktop, the branch draws the same
rims and carets as `main` on every frame of days 1 and 9 and takes less time for the halo. Nothing here
was run on a phone. She is set down at the walk's positions whatever stands there, and on day 1 the day is
lost at tick 814 of 2100: the frames from there on are a stopped world with her still carried along, and
the record's figures are of the frames before it. Day 9 is played to tick 2100.

## Files

- `way.json`: `[tick, x, y]`, where she is at each tick. Made from the player's phone frame record of day 1
  (build `v0.29.3-664-gfd21758`, seed 1362152294), which is
  `docs/evidence/sunny-ibis-phone-time-2026-12-25/nappy-frames-seed1362152294-2026-12-24T23-14-25.json.gz`: one entry for each
  recorded frame, `tick` the running sum of the record's `physics_steps`, `x` and `y` its `player_x` and
  `player_y`.
- `compare.py`: reads the runs' files, says whether what was drawn is alike and prints the played frames
  and medians.

## Commits

- Before: `main` at `5b795743faaa663541e41acb036bd103641d611c`.
- After: `dc4693ed3bb35d135da28f26117dbd71e5979aaa` (`refs/pull/2837/head`; fetch that ref first).

`main` at that commit has no probe: copy `tests/probes/halo_replay.gd` and `.tscn` from the other checkout.

## To run it again

In each checkout, after `./tools/check.sh`, for days 1 and 9, the two builds in turns, three times:

```sh
HALO_SEED=1362152294 HALO_DAY=1 HALO_WAY=<this folder>/way.json HALO_OUT=<out>/main-d1-r1 \
  godot --headless --fixed-fps 60 --path . res://tests/probes/halo_replay.tscn -- --no-save
python3 <this folder>/compare.py <out>
```

`HALO_OUT` starts with `main-` for the build before and `br-` for the build after. The recorded runs were
made one at a time on a desktop at a 1-minute load of 4 to 6.
