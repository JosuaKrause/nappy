# breezy-hawk — the morning neighbor steps into the station's doorway

**Claim.** On day 5, seed 4242, the neighbor walks up to the power station's front door along the
pavement, steps into the doorway (the second row, middle frame, is his back in the doorway) and is
gone from the next frame: a step into the door, not a blink on the pavement. Twelve frames of one
burst, one in three, a quarter of a second apart, read left to right and top to bottom. The people
in coats are the crowd; the figure in steel-blue coveralls is him.

**Limits.** One seed and one day, one burst. The frame times are the burst's own (`burst.json`
measured about 12 fps); the machine was busy (load about 0.3 per core, `tools/machine-quiet.py`), so
the pace of the step is not a measurement. The picture is a crop of the burst, 480x170 round the
door. She stood about three tiles east of the door with the debug readout toggled off (`key:4`), out
of the crop's view; what her own view shows of the doorway is the crop's frame. The checkpoint
queue and the walk's route are held by `tests/test_resistance_neighbor_walks.gd`, not by this picture.

**Source.** Branch feature-breezy-hawk-neighbor-work with its working tree; `tools/shot.sh
/private/tmp/nw-end4.png 70 --seed 4242 --day 5 --spawn power_station --walk 1e --no-save --invincible
--press key:4 1.0 --press snapshot_burst 63.3 --press snapshot_burst 66.4`, a window on the
player's screen with no focus taken and no other windowed engine running. `--invincible` holds the
clock, so run-log lines read 0.0. Kept: `going-in-at-the-door.png`, the first burst's frames 1, 4, 7
and on. The burst folders and the run log stay in scratch space.
