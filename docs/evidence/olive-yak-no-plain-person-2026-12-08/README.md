# olive-yak, step 1: no plain person in a cloud (2026-12-08)

**Claim.** The dog walker's thought bubble holds his dog, and the neighbor raises no thought. **Limits.** One seed and one walk each; the picture is a still of a burst frame; the numbers are the probe's, which has no physics and no crowd, and the game's own run of twelve walks.

- Source revision: this branch after merging main at 4c673357c; the "before" at a9b5a1e9e (the audit's own stills, `docs/evidence/olive-yak-thought-bubble-audit-2026-12-08/`).
- `dog-walker-day1-seed4400-after.png`: `tools/shot.sh out.png 8 --seed 4400 --day 1 --walk 1.7e0.2s4.9e1.3n --player-view --press snapshot_burst 3.6`, windowed, frame 14 of the burst (game clock 3:25, as the before still).
- `neighbor-day2-seed4431-after.png`: `tools/shot.sh out.png 1.2 --seed 4431 --day 2 --walk 1.7e0.2s4.9e4.9n1.4e9.8n5.6e0.5n0.2e --player-view`, windowed.
- Reproducing the probe counts: `GLOW_DAY=1 GLOW_SEEDS=1:150 tools/test.sh probes/dotted_hare_glow_cross.gd > out.txt`, then again with `GLOW_SEEDS=1000:1299`, and with `GLOW_DAY=2`. The probe's `PICTURES` line per walk names each bubble's hint, case, row and the atlas names the cloud draws. On this head, day 1 seeds 1:150 give 300 `PICTURES` lines (both walks of 150 seeds): `grep "^PICTURES" out.txt | grep -c events/person` is 0 and `grep -c events/dog` is 300, every dog walker's cloud holding the dog. The 900 walks of `probe-numbers.txt` are this run and the 1000:1299 run, which was counted with the same line.
- `game-run-thought-lines-after.txt` and `probe-numbers.txt`: the thought lines and the probe counts the decision record quotes.
