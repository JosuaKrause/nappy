# Day 10's touch on 43 cities (merry-walrus, the lag)

Claim: on 4 of 43 cities the touch of day 10's mark draws units of 8 ms or more along the neighbor's walk, so the start spread over ticks is not built. Limits: one machine (a desktop under WSL, not the laptop of the earlier folders), headless `--route` walks with no render, two runs a city; the second run's whole-touch totals read about 3 ms high, its units' figures do not.

Source revision: main 4b213fa46edcfafe26a3691418b489bbde3b44b6, with `neighbor-seeds-probe.patch` (throwaway timing, never in the tree).

- `count.md`: the measuring agent's report, with the table of every city.
- `findings.md`: the investigation of a spread start, its trial's figures on seeds 4242, 1234 and 67, and what reads the neighbor. Its window in seconds is wrong: the physics runs at 30 ticks a second, so 20 to 22 ticks are about 0.65 s.
- `spread-trial.patch`: that trial, against the same revision.
- `design.md` (Fable) and `plan-opus.md` (Opus): two plans made apart, neither critiqued or built.

Corrections to `count.md`, read off its own table: 30 of the 43 cities draw some unit in the touch and 13 draw none, and those 13 are the ones with a single placement call (its text says 24, 19 and 16). Seed 1234's two runs are 0.4 ms apart, not within 0.3.
