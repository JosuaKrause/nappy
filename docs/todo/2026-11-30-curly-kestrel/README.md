priority: later

# curly-kestrel — Stale doc comments and two missing final newlines in the tests · filed 2026-11-30

**Small, none changes behavior.**

- `tests/crowd_rig.gd`: the wall case's doc says a half-wall box "read 1.6 times"; the measure now reads 1.72 to 2.04 (review of pull request 1853).
- `tests/probes/golden_sparrow_streets_point.gd`: the header keeps a half-sentence from the old 8-tile definition, and a label says "from the far sidewalk" where the camera is one tile behind the box centre (review of pull request 1855).
- `tests/fixtures/observed_run_log.txt` and `docs/evidence/golden-sparrow-the-bend-2026-11-29/README.md` lack a final newline (review of pull request 1855).

**Proposed, not asked for:** the band `later`, the filer's. A doc comment and a newline are the whole change; it goes with the next pull request that touches those files if none comes sooner.
