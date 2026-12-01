# misty-raven — The halo and the edge do less for what cannot matter · 2026-11-30

[tiny-lark](../playtests/2026-11-01-tiny-lark.md), #931, split from M159: "the frame record is enough.
file each of the remaining items, though". The deliverable is the one [PLAYTEST-86](../playtests/PLAYTEST-86.md)
sets: faster, with the measurement kept and nothing drawn or decided changed. Three candidates, each
rebuilt and remeasured on a desktop; **two are built and one is dropped on its own measurement.**

**Built: the halo skips a body whose projection is zero at every sample.**
`ExcitementSource.expected_gross_at()` asked first whether the pair could close inside the horizon
(the reach, `closing speed * horizon + the field's reach`), which says how far they *could* close, not
whether they do. A walker she is walking away from, or passing wide of, is inside that reach and ran
all twenty samples, each answering zero. A source may now state the squared distance its projected
field is exactly zero past (`_projection_silent_squared()`; the crowd body's is the one its own
`_projected_field()` already returns on, the running jolt's while it reaches further than the body's
own field), and is skipped when the closest approach of the pair over the horizon, worked out on the
continuous course, stays beyond it. The continuous course, run to the last sample's time (the sampler's own
step count, which rounds a horizon that is not a whole number of steps), holds every sample the
projection takes, and a hundredth of the squared distance plus one square pixel is left for the
rounding between the two ways of working out one position, so no skipped sample could have been above zero, and the answer, floored at
zero, is the one the sampling gave. **Events state none**: `EventDef.field_reach()`, which their
reach uses, is the planners' extent and not a bound ("Not `field_reach()`", `EventDef.silent_beyond()`),
and a flock's birds are not centred on the node, so an event projects whenever its reach allows, as it did.

**Built: the edge measures only what can carry a badge.** `DangerEdge._measure()` built a
`BadgeModel.Subject` for every live instance every frame, which asks its row for four facts and asks
the view what she can see. `BadgeModel.step()` reads a live subject only when it was created under a
warning and is not gone (`EventInstance.was_warned_of()`), and a warning with nothing in the world
yet comes from the manager's own list, so nothing else is measured.

**Dropped: `CrowdSources.sources_at()`'s pair arrays.** A pair is built only for a positive
contribution, and on the probe's twelve walks at most three are positive on any tick. Building the
arrays a call holds costs 0.06 to 0.3 µs of a call of 6 to 50 µs, so a pooled pair would save a
measurement's resolution, and would hand every caller (the baby, the run log's observer, a test) an
array another call changes under it. Not built; `sources_at()` is as it was.

**Verified identical.** `tests/probes/misty_raven_cues_cost.gd` walks a real city on seeds
478156010 and 4242, days 1, 9 and 14, a walk along the street and a walk from event to event, with a
real baby, `ExcitementHalo` and `DangerEdge`, and sends four warned rows (a fire truck, two cyclists,
a convoy) at her at fixed ticks, since no day's own plan warns of one in the seconds a window runs.
After every tick it chains a SHA-256 over every source's contribution, gross and net projection,
lethal, caret and rim, every pair `sources_at()` answers, the badges up (name, distance, approach)
and the baby's meters. **The chain is the same before and after on all twelve workloads in all six
runs**, with up to three badges up and up to three positive contributions on a tick. In the suites:
`test_prediction_reuse.gd` compares the crowd body's gross to the frozen reference to the bit at 384
positions on rings about walkers and cars at four courses of hers (and fails if the closest-approach skip is
removed: no position is then skipped without a sampling run), and `test_danger_edge.gd` fails if the
edge asks a never-warned live thing for its row (the unchanged edge asks three times in three frames).

**Measured** (an Apple M2, Godot 4.7.2, [evidence](../evidence/misty-raven-cues-step-less-2026-11-30/README.md);
the machine was busy through every run, 0.39 to 0.85 load per core against the 0.25 the machine-quiet
reading calls quiet, and each run's reading is kept beside it). Probe, three rounds each revision in
rotating order, 600 timed ticks a workload; the ratio is changed over base from the two runs of one
round:
- **the edge's measuring, per frame:** median of the p50 ratios 0.125 (quartiles 0.110 to 0.147, below
  one in 36 of 36 pairs), p95 0.155. About 265 µs a frame becomes about 45 µs.
- **the halo's frame:** p50 ratio 0.88 (quartiles 0.74 to 1.00, below one in 28 of 36), p95 0.91 (23 of 36).
  Samplings run per tick, counted in a separate run with the counter patched in: 17 to 86 become 1 to
  21, a fifth as many. The loop over every candidate, the pick of rims and the rest of the halo's
  frame do not move, so the frame falls by about a tenth where the samplings fall by four fifths.
- **the control**, `CrowdSources.sources_at()`, which nothing here changes: p50 ratio 1.00 (0.96 to 1.17).

The whole game, headless, seeds 67 and 4242, days 1, 9 and 14, the seed-67 walk of the frame record's
own measurement for 40 s (the first 8 s left out), two rounds, `--frame-record`: the **cues bucket's mean
per frame 1239 to 811 µs** (paired ratio 0.64, quartiles 0.61 to 0.75, below one in 12 of 12), p50
940 to 588, p95 1647 to 952, p99 2370 to 1586. The frame's mean is 6983 to 6926 µs (ratio 0.999) and the
influence, events and crowd buckets are within the run-to-run noise (ratios 0.99 to 1.01): the cues are
a fifth of a headless frame and the change does not reach the rest. **One windowed pair** (seed 67, day 1,
no window raised, no other windowed engine running; the machine at 0.85 load per core with another
engine at 99%): cues 2711 to 2334 µs a frame, frame 12.5 to 11.7 ms. One pair is a hint, not a
distribution. The phone ran the cues' systems about twice as slowly as the desktop in the earlier
records, so the ratios carry over only roughly.

*Open to overturn, chosen by the implementer:* that events state no silent distance and so keep their
sampling (a bound for them is a second reading of `EventDef.silent_beyond()` with its flock and
leaving exceptions); the margin on the skip (a hundredth of the squared distance and one square pixel); that a warned row the
edge does not announce is still measured (a few a day); that the probe sends its four warned rows at
ticks 120, 300, 420 and 560, off her by 650 px in four directions, and walks the two seeds and three days
the earlier probes did; one windowed pair rather than several.
