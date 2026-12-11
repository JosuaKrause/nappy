# curly-llama: a thought where the noise reaches the corner she turns at, the design and its measurements, 2026-12-11

**Claim.** For the cafe tables and the market stall, no thought at the corner where the tutorial's route turns off a junction box teaches one true lesson, so none is added; the leaf blower beside the first junction is the open part and is filed as its own entry (gentle-badger). The record is `tools/decisions.sh curly-llama`. `design.md` is the design after its one revision, `critique.md` the Opus critique it answers.

**Limits.** The probe's three walkers (line, crossing, his-side), the instant reader, the middle of her sidewalk on 450 seeds a day (1 to 150 and 1000 to 1299), days 1 and 2, the crowd off. The wall and curb places and the variants (`keep`, `keepown`, `keepway`, `name`) were run only on the flagged seeds. The game's own far-lane reading at the corner was never printed. The moved-way rows are the probe's reading of a path, not walks.

**Source revision.** Every run is of 648fb22c4 with `probes/experiments-curly-llama.patch` applied (`git apply`). The patch is scratch, kept here only so the runs can be made again; it was never applied to `src/` or `tests/` on any branch.

**Commands.** `probes/RERUN.txt` is the whole recipe: the patch, the variants, each kept run and every counting command. One run from scratch: apply the patch to 648fb22c4, then `probes/chain.sh <worktree> diag 1 LINE check "" "" 148,1001,1163`. The counting scripts (`corner-count.js`, `corner-shape.js`, `gate-compare.js`, `silent-grazes.js`) read the `.txt` or `.txt.gz` runs under `probes/runs/` with node. The runs are 34 gzipped files, about 580 KB together, small enough to keep; each is named by day, place, reader, walkers, variant and seeds as `RERUN.txt` says.

**What is retained, and why.** `design.md` and `critique.md` (the claim and its challenge, every number in the record is in them); the patch and scripts (to rerun); every run the design's counts come from, including the control runs of main with the patch reversed (`control-main-d1`, `control-main-d2`). Left out: `chain.log` (the driver's timing log, no count in it) and the two smoke runs (`d1-smoke-keepway-2_148`, `d2-smoke-diag-26_42`, checks that the rig worked, whose walks the full runs repeat).

**Not comparable with olive-yak's gate runs.** `docs/evidence/olive-yak-not-that-way-open-2026-12-09/` holds runs of 62897a18c; against main today 419 of its 450 day-1 line walks say other thoughts, so every candidate here is compared with the `diag` runs of this folder instead.

**Footprint.** 44 files.
