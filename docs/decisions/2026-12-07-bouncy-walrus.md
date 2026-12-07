# bouncy-walrus — A rim shows the noise that landed · 2026-12-07

## The player's words

- A deep red halo means the bar is rising (PLAYTEST-112 2): a rim reads red only while the bar climbs because of the thing.
- What a rim shows is the amount actually received over the window, not distance (PLAYTEST-38 3).
- The caret and the halo are meant to agree roughly (PLAYTEST-115 7).

## The defect and its measurement

`Baby._record_decay()` recorded walking's nominal decay (6 a second) every frame, an empty bar included. `ExcitementSource.net_landed()` subtracts a source's share of that window from what it landed, so from a calm bar the window held about 30 points of decay the bar never gave back. A source read a net of zero until it had landed more than about 30 points in five seconds: the dog walker on day 1's route line lifted the bar 17.4 points and his rim stayed at its floor (0.20 of full) the whole time, against the halo's own doc, which says the nets sum to the bar's rise. The two planners who amended sunny-tapir's glow line found it (the record `2026-12-06-sunny-tapir-feathery-panda`).

## The fix

The window records the decay the bar took: `min(decay * delta, bar + incoming * delta)`, the nominal rate less what the clamp at the floor refuses. An empty bar gives back only what has just arrived; the ceiling takes nothing from the decay. The debug overlay's `last_frame_decay()` still reports the nominal rate. Files: `src/player/baby.gd` (`_record_decay()`, its call and its doc), two cases in `tests/test_meters.gd` (from a calm bar the window holds what landed less the bar's rise and the lone source's net is the bar's rise; a quiet pass keeps an empty bar, a window equal to what arrived and a net of zero), and one sentence in the cues skill's `references/halo-and-projection.md`.

**The M174 arithmetic is kept** (`2026-09-20-M174-the-rows-are-corrected-for-the-decay-and-the-halo-and-the-caret-say-what-the-bar-does` and `2026-09-23-M174-the-caret-follows-a-pulse-across-its-horizon-and-shares-the-decay`): the shares, the floor at zero and the horizon are untouched, and only what the window records changed. Whether a rim is drawn (the rate at her above `ExcitementHalo.CONTRIBUTION_FLOOR`) and the caret's projection are untouched. `excitement_halo.gd`, `excitement_source.gd`, `test_halo.gd` and its rig are unchanged: their docs already said "the decay the bar took".

## Before and after

`tests/probes/curly_puffin_sight.gd` with a temporary edit, day 1, bare, seeds 4400, 5152, 71717, 4431, 5165 and 71808; before at `00932f24b`. The output is in `docs/evidence/bouncy-walrus-halo-rim-2026-12-07/`. The test of the fix (`tests/test_meters.gd`) walks on an empty bar and then meets noise, so the window covers time the bar sat empty; with the old line put back three of its checks fail (the window reads 30.0 where 12.0 is taken, the net 0.0 where the bar rose 12.0).

| Thing | Before | After |
|---|---|---|
| Dog walker, six seeds | never half strength, top 0.20 | half at 7.1 s (4400, 4431, 71808) or 7.7 s (5152, 71717, 5165), top 1.0, top net 17.4 = the bar's rise |
| Man shouting 4400, 71717, 5165, 71808 | never, 19.8 s, 19.7 s, never | 18.3, 18.6, 18.5, 18.4 s; top 0.92, 1.0, 1.0, 0.55 |
| Man shouting 4431 | 21.1 s | 20.3 s, top 1.0 |
| Man shouting 5152 (meets him at the trough) | never, 0.20 | never, 0.37 (net 2.1, bar rise 2.2) |
| Leaf blower 5152, 71717 (bar rise 0.0): a pass that costs nothing | 0.20 | 0.20, net 0.0 |
| Leaf blower 71808 (bar rise 4.7) | 0.20 | top 0.22, net 0.7 |
| Leaf blower 4431 (bar rise 6.5), 5165 | at most 0.47 | half at 19.6 s (top 0.55) and 20.8 s (top 0.53) |

**The leaf blower on 4431 and 5165 is beyond the entry's table**: it now reaches half strength, which the entry did not predict. It is the same effect, since a net is a share of the bar's rise. Where several sources are live a net can sit below the bar's rise (5165's leaf blower, 4.2 against a rise of 28.9 the shouting man mostly caused).

**The caret beside the halo: they do not agree from a calm bar, with or without this fix, and the fix widens one gap.** The caret's projection (`ExcitementSource.expected_impact_at()`) nets the whole walking decay over the five-second horizon (30 points) from what it projects, whatever the bar holds, so from a calm bar it still keeps the accounting the halo no longer has. Measured with the probe (`dog-walker-caret-projection-day1.txt`): on every seed the dog walker's projected gross is 29.1, his top projected net 0.0 (4400, 4431), 1.0 to 1.8 (71717, 5165, 71808) and 15.4 (5152), against 17.4 landed on the bar and in his rim after the fix. Before the fix the halo said about 0 too, so the two agreed; now the halo says 17.4 and the caret nearly nothing. No amber caret shows the difference on day 1, since amber needs 40 projected (`Tuning.EXPECTED_IMPACT_POINTS`).

**A calm-bar pass that lands 40 to 70 points** (`calm-bar-passes-40-to-70-caret-and-halo.txt`, day 8 with the crowd, seeds 5152, 71717 and 4431: the pigeon flock, the police patrol, the charging dog, the leaf blower): the halo is at half strength or more on every tick of them, before the fix as well as after (the flock's top net 49.0 before and 57.3 after on 5152; 25.9 and 42.2 on 4431), because what lands there exceeds the whole decay window either way. The caret projects nothing on those ticks (a flock, a patrol or a dog already on her adds no gain beyond its present rate, which the projection subtracts), so a full red rim stands with no amber caret in both builds. **That gap is not made by the floor**: the projection's gross is zero there, and a decay limited to what the bar holds would not change it. At the dog walker the projection stays lower than the halo and the fix does not change that: from a calm bar the caret's projection reads 0.0 to 1.8 on five seeds and 15.4 on one against 17.4 landed, with no visible effect on day 1 since amber needs 40. **A floor on the projection does nothing:** `expected_impact_at()` nets `max(0, gross − decay × gross / total)`, and capping the decay at what the bar holds plus what arrives leaves it unchanged (if the decay is within the cap it is the same number; if it exceeds the cap it exceeds the total too, and the net was already zero), as the probe's capped net, equal to the as-built net on every tick, showed. What the halo has and the projection lacks is the decay wasted while the bar is empty at the start of the horizon, which is a property of the path through the horizon and not of its total, and the projection does not step the bar through it. Stepping it changes what the caret's net means (it needs the whole rate at each step, not the gain above the present rate), so it is a design of its own, filed as the entry lilac-hare, and the caret stays as it is in this build.

## The crowd walks and a busy later day

`curly_puffin_sight.gd` with the same edit, days 1 and 2 bare and with the crowd, and day 8 with the crowd on the six seeds, before and after (`summary-before.txt`, `summary-after.txt`, `crowd-rims-before.txt`, `crowd-rims-after.txt`; the bare and crowd walks of day 1 and 2 agree on every figure kept). Across the 93 pairs of a walk and a thing that wore a rim, 21 reached half strength before the fix and 46 after. On day 8 the dog walker (50.9 s on 4400, 50.6 s on 4431), the ice cream van (33.3 s on 4400), the poster crew (97.7 s on 5152) and the man shouting on 71717 (3.9 s, was never) now reach half strength; the rows that already did (the pigeon flock, the leaf blower, the loose dog, the police patrol, the charging dog) reach it up to 36 s earlier (the loose dog on 71717: 108.1 s before, 72.5 s after) and the others by about a second. Most rims at half strength or more at once: 0 to 2 before, 1 to 2 after on day 8, and 1 on day 1 after (0 or 1 before). **No crowd body wore a rim in any walk, before or after** (0.0 s on every walk): the crowd rims the entry asked about are not met in these walks, so how many bodies a busy street would light is not measured here.

## What was not done

- **No stills.** A still of the dog walker's rim while the bar climbs was tried three ways and cannot be had. `--walk` with `--force dog_walker` shows the same strong rim in both builds, because the forced scene's bar is already above 40 from other sources. `--route calm` on day 1 (the real game, the director running), recorded with `tools/record.sh` and read frame by frame on seeds 4400, 5152 and 71717, walks her to the nearest calm ground, which on all three is away from the tutorial's route: the thought "Wrong way. The way to the park is ..." goes up and she never meets the dog walker. The probe's walk, the tutorial rig's route, is not reproducible with a dev flag. The by-eye check is a bullet of the review item `docs/review/2026-12-06-sunny-tapir.md`.
- **Leaving the accounting as it was** (the plainer alternative the entry named, and the reason the nominal rate was kept: the clamp is an edge of the bar, not a fact about what walking gave back) was not taken, because the halo's own doc says the nets sum to the bar's rise, which that choice made false from a calm bar.
