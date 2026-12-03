# No building is one tile high: before and after (2026-12-03)

**Claim.** The generator stood 666 building pieces one row deep over 300 seeds (254 of the 300
cities had at least one), every one of them beside a court (a courtyard block's or an apartment
complex's). After the change it stands none. The two frames show the same city (seed 1000) and the
same courtyard block, the one at the top centre, from the sidewalk south of it.

- `before-seed-1000-courtyard.png`: the court's north band is one row deep, a single strip of wall
  with its windows and no roof above the court's own roof, and the archway on the court's west side
  cuts a one-by-one piece off below it (not distinguishable at this zoom).
- `after-seed-1000-courtyard.png`: the same block with the court moved one row south: two rows of
  building north of it, one row of wall and one of roof.

**Limits.** One block of one seed, a still. The two frames are two runs of the game, so the crowd
and the day's events differ; only the building is the evidence. Which pieces were one row deep over
the 300 seeds, and the fingerprints that tell a moved tile from a recut piece, are the probe's
(`tests/probes/no_one_tile_buildings.gd`), kept here as `probe-before.txt` and `probe-after.txt`
(the `NOT_DEEP` summary lines only). The probe's `NOT_DEEP_FP` fingerprints were compared per seed:
216 of the 300 cities moved at least one tile (a court rolled one row from its lot's north edge, and its
archway with it), 254 changed at least one lot, and 38 changed lots only (a piece beside an archway
joined to its neighbor, the tiles untouched).

**Source revision.** Based on `3845bbb04` (main), the change uncommitted at capture time.
**Command.** `NAPPY_TMP_SPAWN_TILE=108,43 tools/shot.sh out.png 3 --seed 1000 --spawn x --zoom 0.5
--invincible --no-save`, where `NAPPY_TMP_SPAWN_TILE` is a throwaway local edit of `DevRig`'s spawn
(a tile to stand her on) that is not part of the change; the before frame ran the same tree with the
generator file as `main` has it.
## The archway case: `before-seed-1000-archway.png` and `after-seed-1000-archway.png`

**Claim.** The larger share of the 666 (353) is the strip an archway cuts off a side band, not the court's
north band. In seed 1000's courtyard block the strip (the small framed window left of the court) lies north of
the archway on the court's west side in both frames. Before, it is a bare wall with a window and no roof row
of its own beside the roof around it. After, it is part of a taller piece: a roof row above the wall row with
its window. **The court and its archway sit one row further south after**: this court's north band was one
row deep too, so the court clamp acted as well as the join pass, and the whole court moved down a row (the
frames are not a pure recut of one strip).

**Limits.** One strip of one seed, a still; two runs of the game, so the crowd and the day's events differ
(a market stall stands at the bottom right of the second frame). The before frame ran the tree with
`CityGenerator`'s court clamp, its join pass and the one-row check of `validation_problems()` switched off
(a throwaway local edit, not part of the change), the after frame the change itself.

**Command.** `NAPPY_TMP_SPAWN_TILE=103,39 tools/shot.sh out.png 3 --seed 1000 --spawn x --zoom 1.0
--invincible --no-save`, with `NAPPY_TMP_SPAWN_TILE` the same throwaway spawn edit as above.
