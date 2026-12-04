# The remembered park is spoiled in sight of day 2's line (merry-lark, part 3): captures

**Claim.** On day 2, after she settled in the first park on day 1, a spoiler of that park stands where
the park's lot meets the junction the day's route turns in, so it is in the picture as she walks up
to that junction.

**Limits.** Dated runtime captures of one build, not approved references.
- Two seeds, one still each (the developer readout is on). Seed 4400: she stands on the leg's
  crosswalk at the box's edge (tile 103, 45), the musician and pigeons at the park's corner top left.
  Seed 5165: she stands about two tiles before the box (tile 103, 127), and the musician and the
  leaf blower at the park's corner bottom left are partly under the sleepiness and excitement
  meters at that step, so the picture understates what is in view a step on.
- No dev flag starts day 2 with the first park settled, so the captures ran with a throwaway patch (not
  committed) that wrote day 1's park into the run's settled record before the city was built, and a
  throwaway `--spawn tile:x,y`. How far ahead a spoiler is wholly in view, and the points netted on
  the line, are measured by `tests/probes/merry_lark_park_junction_sight.gd`, not by these stills.
- Seed 4400: a street musician stands in the park's corner beside a flock of pigeons. Seed 5165: the
  street musician and the leaf blower stand at the park's corner, bottom left.

**Files.** `seed-4400-park-junction.png`, `seed-5165-park-junction.png`.

**Source revision.** Base 2175c980c plus the working tree of this branch's commit that adds these files.

**Commands** (with the throwaway patch applied).
- `NAPPY_THROWAWAY_SETTLE=1 tools/shot.sh seed-4400-park-junction.png 10 --seed 4400 --day 2 --no-title --no-save --no-telemetry --invincible --spawn tile:103,50 --walk 1.9@0@`
- `NAPPY_THROWAWAY_SETTLE=1 tools/shot.sh seed-5165-park-junction.png 10 --seed 5165 --day 2 --no-title --no-save --no-telemetry --invincible --spawn tile:103,122 --walk 1.9@180@`
