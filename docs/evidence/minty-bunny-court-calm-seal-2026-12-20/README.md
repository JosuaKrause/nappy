# A calm courtyard of the escape is not shut by a seal

**Claim.** On the last night a seal no longer stands over the mouth of a courtyard that one of the escape's chains stops in, with one archway as with two. Seed 26 is the one still: before, a line of craters stands across the court's mouth; after, the same craters stand one tile to the east and the mouth is clear. **Limits:** one city, one still each; the camera and the spawn were moved for the capture (below), so the frames say where the seal stands and nothing of how the night plays.

**Source revision.** The base is `97aeb530cad8d1ad15d37bbc140f325851f80f7b` (`main` when the work began), plus this pull request's change for the "after" frame and without it for the "before" frame. The pull request is number 2464, whose head is under `refs/pull/2464/head`.

**The stills** (`seed26-before.png`, `seed26-after.png`): `tools/shot.sh out.png 5 --start-escape city --seed 26 --overview --no-save --invincible`, on the virtual screen, with two local, uncommitted changes that put the run on day 14 (a `--start-escape` run is on day 1, whose ground and random stream the game does not plan the escape on) and the camera and her standing place on the court's archway, 1.3 times the usual zoom. The "finale planned" line of both runs is the same (a chain through one calm place each, 669 placements): only the seal's place differs.

**The figures** (`escape_courts-before.txt.gz`, `escape_courts-after.txt.gz`): the `COURT` lines of `COURT_CALM_SEEDS=140 tools/test.sh probes/escape_courts.gd`, run seeds 1 to 140 on the game's lattice, the plan drawn as day 14 leaves the city, before and after the change. The `COURT_TOTAL` line closes each file; the decision record `tools/decisions.sh golden-marmot` has the table.

Retained: the two frames and the two sweeps. Left in scratch: the other frames of the run and the engine's log.
