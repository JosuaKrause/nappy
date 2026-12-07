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

`tests/probes/curly_puffin_sight.gd` with a temporary edit, day 1, bare, seeds 4400, 5152, 71717, 4431, 5165 and 71808; before at `00932f24b`. The output is in `docs/evidence/bouncy-walrus-halo-rim-2026-12-07/`.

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

**The caret beside the halo:** the caret's top projected net is identical before and after on every walk (7.6 at the dog walker on 5152, 13.4 at the leaf blower on 71717, 12.4 at the man shouting on 4431) and never reached the amber threshold. At the dog walker the halo's net is 17.4 while the caret's projection is 0.0 on five seeds and 7.6 on one: they agree in sign and neither reads high against the other. No caret that reads high against a halo that reads right was found.

## What was not done

- **No stills.** A real-game still of the scene (`--player-view`, `--force dog_walker`, `--spawn arterial`, `--walk south`) looks the same before and after: the probe's walk (the tutorial walk rig) cannot be reproduced with `--walk`, and the forced scene's bar is already above 40 from other sources, so the rim is strong in both builds. Whether the dog walker's glow lights up as the bar climbs is a by-eye check, a bullet of the review item `docs/review/2026-12-06-sunny-tapir.md`.
- **Leaving the accounting as it was** (the plainer alternative the entry named, and the reason the nominal rate was kept: the clamp is an edge of the bar, not a fact about what walking gave back) was not taken, because the halo's own doc says the nets sum to the bar's rise, which that choice made false from a calm bar.
- Day 2 and the crowd modes of the probe were not kept as evidence.
