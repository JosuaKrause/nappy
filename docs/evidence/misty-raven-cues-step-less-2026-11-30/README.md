# misty-raven: what the halo's projection and the edge's measuring cost, before and after

Evidence for the queue entry misty-raven (the danger cues and the events do less work for what cannot
matter; tiny-lark, #931). The decision record is [../../decisions/2026-11-01-misty-raven.md](../../decisions/2026-11-01-misty-raven.md).

**The claim.** Two changes make the cues cheaper and change nothing drawn or decided: the halo skips a
crowd body's projection when the pair's closest approach over the horizon stays beyond the distance its
field is zero past (`ExcitementSource.expected_gross_at()`), and the screen-edge badges measure only
live things created under a warning (`DangerEdge._measure()`). A third candidate, a pooled pair in
`CrowdSources.sources_at()`, is dropped: it costs 0.06 to 0.3 µs of a 6 to 50 µs call.

**The limits.** One Apple M2 desktop, Godot 4.7.2 (the macOS app's binary), **a machine that was busy
through every run** (1-minute load per core 0.39 to 0.85 where machine-quiet calls 0.25 quiet; each
run's reading is in the results files). Ratios, not absolute times, are the finding: the phone ran
these systems about twice as slowly in earlier records. The windowed part is one pair, with no window
raised, so it is a hint and not a distribution. A headless run draws nothing, so its frame is mostly
the other systems' work.

## Revisions and how it was run

| | revision | tracked runtime files' SHA-256 (`identity.json`) |
|---|---|---|
| base | `a8550281d11bdd09f5d8696bd6371690e084fdfb` (`origin/main` the branch started from) | `845e3a5d…ae42be` |
| changed | `437bbf4b53a68b0dbd7646348886c87706f7dc15` (the branch's code commit) | `631740be…001f7` |

Both were clean detached checkouts (`tools/agent-setup.sh --detach <sha> <name>`, then `tools/check.sh`
to import); the probe file is the changed revision's, copied over the base's, so one instrument reads
both. `measure.py` hashed the runtime files before the first run and before every run.

```sh
# in a checkout of this branch; BASE and AFTER are the two detached checkouts, OUT a new directory
uv run python docs/evidence/misty-raven-cues-step-less-2026-11-30/measure.py --base BASE --after AFTER --output OUT/probe  --part probe  --rounds 3
uv run python docs/evidence/misty-raven-cues-step-less-2026-11-30/measure.py --base BASE --after AFTER --output OUT/frames --part frames --rounds 2
uv run python docs/evidence/misty-raven-cues-step-less-2026-11-30/measure.py --base BASE --after AFTER --output OUT/window --part window --rounds 1
uv run python docs/evidence/misty-raven-cues-step-less-2026-11-30/analyse.py DIR_HOLDING_THE_RESULTS
```

- **probe**: `tools/test.sh probes/misty_raven_cues_cost.gd`, seeds 478156010 and 4242, days 1, 9 and 14, two
  walks (along the street; from event to event from tick 90), 150 warm-up and 600 timed ticks of one
  thirtieth of a second, four warned rows sent at her at ticks 120, 300, 420 and 560. Three rounds, the
  order of the two revisions rotated each round. Ticks on which the baby was crying are left out of the
  timings (the influence sweep returns at once then; two workloads have 434 and 517 of them).
- **frames**: the whole game, headless, `--seed S --day D --no-title --invincible --no-focus-pause --no-save
  --no-telemetry --after 40 --walk 2.6e15.5n1w4n1e11n11s1w4s1e15.5s --frame-record --disable-vsync`
  (the walk the frame record's own measurement used), seeds 67 and 4242, days 1, 9 and 14, two rounds
  rotated; the first 8 s of each record and frames with no crowd are left out.
- **window**: the same flags on a window, seed 67, day 1, no window raised, `ps` showing no other
  windowed engine first.

## What it shows

**The same decisions.** The probe chains a SHA-256 over every source's contribution, gross and net
projection, lethal, caret and rim, every pair the crowd's sweep answers, the badges up and the baby's
meters, after every tick. **One chain per workload across all six runs (three rounds, two revisions),
all twelve workloads**; up to three badges were up on a tick and up to three contributions were
positive on one.

**Probe timings**, changed over base from the two runs of one round (36 pairs: 12 workloads, 3 rounds):

| per-tick column | statistic | median ratio | quartiles | pairs below 1 |
|---|---|---|---|---|
| the edge's measuring | p50 | 0.125 | 0.110 to 0.147 | 36 of 36 |
| the edge's measuring | p95 | 0.155 | 0.139 to 0.237 | 36 of 36 |
| the halo's frame | p50 | 0.881 | 0.741 to 0.996 | 28 of 36 |
| the halo's frame | p95 | 0.907 | 0.758 to 1.123 | 23 of 36 |
| `sources_at()` (the control, unchanged) | p50 | 1.000 | 0.961 to 1.166 | 18 of 36 |

**Samplings the halo runs a tick** (`ExcitementSource._sample_expected_landed()` calls, counted by a
one-line counter patched into both checkouts and removed again, in one separate pass per revision; the
chains of those passes are also equal). Mean over the 600 timed ticks:

| seed | day | walk | crowd | base | changed |
|---|---|---|---|---|---|
| 478156010 | 1 | street | 234 | 86.1 | 5.3 |
| 478156010 | 1 | events | 234 | 77.8 | 21.4 |
| 478156010 | 9 | street | 50 | 21.0 | 4.8 |
| 478156010 | 9 | events | 50 | 27.1 | 10.4 |
| 478156010 | 14 | street | 86 | 30.5 | 2.5 |
| 478156010 | 14 | events | 86 | 35.0 | 8.6 |
| 4242 | 1 | street | 234 | 85.7 | 4.3 |
| 4242 | 1 | events | 234 | 69.9 | 19.5 |
| 4242 | 9 | street | 50 | 16.9 | 1.2 |
| 4242 | 9 | events | 50 | 24.5 | 11.5 |
| 4242 | 14 | street | 86 | 37.9 | 5.0 |
| 4242 | 14 | events | 86 | 45.3 | 15.4 |

**The whole game, headless** (24 runs, `frames-results.json`), mean per frame in µs, base to changed:
cues 1239 to 811 (paired ratio 0.637, quartiles 0.612 to 0.745, below 1 in 12 of 12; p50 940 to 588, p95 1647
to 952, p99 2370 to 1586); the frame 6983 to 6926 (0.999); influence 5.7 to 5.3, events 704 to 671 and crowd
722 to 665 within the noise (paired ratios 0.99, 1.01 and 0.98, each below 1 in about half the pairs).

**One window** (`window-results.json`): cues 2711 to 2334 µs a frame, the frame 12.5 to 11.7 ms; 5,247
frames, none undrawn; the machine was at 0.85 load per core with another engine at 99% of a core.

## Retained, and why

- `measure.py`, `analyse.py`: the runner and the reader above (the probe is `tests/probes/misty_raven_cues_cost.gd`).
- `probe-results.json`, `frames-results.json`, `window-results.json`: every run's distribution (mean, p50,
  p95, p99, max per column), digest chain and machine reading, none left out. The 600-row raw
  per-tick tables of the probe stay in scratch space: the distributions above are what they gave.
- `identity.json`: the two revisions' hashes.
- No run was rejected. A run another windowed engine shared would have been (none did).
