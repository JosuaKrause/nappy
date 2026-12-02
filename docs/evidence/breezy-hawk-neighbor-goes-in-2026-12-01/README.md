# breezy-hawk — the morning neighbor arrives at the power station's door

**Claim.** On day 5, seed 4242, the neighbor who leaves her building walks the way to the power
station's front door (92 tiles of walk, the run log's own line) and is at the door's pavement at
about 64 s; the second burst, taken as he arrives, no longer shows him among the live events nearest
her (the readout's `nearest` line names a construction event, not the neighbor).

**Limits.** Two sheets of stills from two bursts, a frame in six, one seed and one day. A frame does
not show the moment he is gone: that he goes in only at the door, is never gone on the way, is
walked round a body and leaves where no way reaches is held by
`tests/test_resistance_neighbor_walks.gd`. The glow round a figure is the debug readout's highlight
of the nearest event. The player stood at the station's door (`--spawn power_station`), so the walk
was in her view only at its end.

**Source.** Branch feature-breezy-hawk-neighbor-work on 0643b9d16 plus the working tree of its pull
request; `tools/shot.sh /private/tmp/nw-end.png 72 --seed 4242 --day 5 --spawn power_station
--no-save --invincible --press snapshot_burst 61.5 --press snapshot_burst 64.6`, a window on the
player's screen with no focus taken; machine busy (load about 0.4 per core, `tools/machine-quiet.py`),
which a timing would care about and these stills do not. Run log lines kept: `the neighbor leaves for
work, 92 tiles of walk to the station door`; `neighbor at (27,84), 44px` and `23px` (the clock is
held by `--invincible`, so every line reads 0.0).

**Kept.** `burst-1-the-neighbor-arrives.png` (frames 1, 7, 13, 19, 25, 31 of the first burst) and
`burst-2-the-door-after.png` (the same frames of the second). The burst folders themselves and the
run log stay in scratch space.
