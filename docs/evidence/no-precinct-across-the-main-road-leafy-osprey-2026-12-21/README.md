# No precinct lies across the main road: seed 4244 before and after

**The claim:** on seed 4244 a precinct (a street paved for people only) lay across the main road at
two junctions, the southern shore's and an inland one, and the main road was a dead end for cars
there; with the rule neither does, and the shore's precinct ends at the main road, which runs on.

**Limits:** one seed, one day, one moment. The street pictures show the ground, not a pile of cars:
what the cars do is measured by `tests/probes/leafy_osprey_precinct_across.gd` and reported in the
pull request. The overview draws its readout over part of the map.

**Source revisions:** the `before` pictures are of
`6acfac11855a8e3f56bb848ccb3d7715eb3bfa9c` (`refs/pull/2511/head`), the `after` pictures of
`fb2fb7cf6fbc98a65485100171f49812f784eeb8` on this pull request's branch.

**How:**

```sh
tools/shot.sh map.png 3 --seed 4244 --overview
tools/shot.sh street.png 30 --seed 4244 --spawn precinct --zoom 0.8 --invincible
```

For the street pictures only, `--spawn precinct` was edited in both checkouts, uncommitted, to stand
her on the sidewalk north-west of the main road's southern junction:
`map.lattice().box_rect(Vector2i(6, 11)).position + Vector2i(-1, -3)`.

Footprint: 5 files (4 pictures and this README).
