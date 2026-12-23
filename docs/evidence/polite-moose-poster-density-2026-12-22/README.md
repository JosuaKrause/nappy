# How many sheets she passes in the new fronts (polite-moose, 2026-12-22)

**Claim.** With every window of a ground floor kept and the sheets in the gaps, as the player chose, she passes more sheets
in a minute of walking than on `main` before the new fronts on days 4 to 7, and 4% to 24% fewer from day 8 on, over ten
generated cities. Sheets on the boarded doors of houses add 0.1 a minute at most, since few blocks are boarded up. With every other window given up to a wall (`as-built.txt`), which they turned down, it was more on
every day.

| sheets a minute | day 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `main` (`main.txt`) | 10.7 | 15.5 | 19.9 | 24.0 | 33.1 | 36.3 | 40.6 | 42.2 | 42.7 | 44.2 | 42.5 |
| the new fronts, one sheet high (`one-sheet-high.txt`) | 13.6 | 20.6 | 23.0 | 26.5 | 36.4 | 37.4 | 39.1 | 40.7 | 41.5 | 39.7 | 41.0 |
| every other window given up, two high from day 10 on (`as-built.txt`) | 13.6 | 20.6 | 23.0 | 26.5 | 36.4 | 37.4 | 51.8 | 66.3 | 81.7 | 78.1 | 80.4 |
| every window kept, two high from day 4 to 7 on, boarded windows pasted (`windows-stay.txt`) | 12.0 | 18.7 | 22.8 | 28.1 | 31.9 | 31.0 | 32.3 | 34.9 | 35.4 | 33.4 | 34.0 |
| **the same with sheets on boarded house doors** (`boarded-doors.txt`) | 12.0 | 18.7 | 22.8 | 28.1 | 31.9 | 31.0 | 32.4 | 35.0 | 35.5 | 33.5 | 34.0 |

**Limits.** A place two sheets high counts as two sheets seen, though both show the same notice. Some route of some city
passes no sheet at all on most days, on `main` as here (`worst`). The figures go stale by what the probe's header lists.

**Where.** `main` is a0788508e47d16c76ad50b15f5f367eaf5721527; one sheet high is 9de944920074c149ddff6bc74798fa67a71f6f63;
every other window given up is a3b28142112785c1663e99dc3e2fd85ffff24dd2;
every window kept is the commit that adds its file, on top of 46c91f797586b1fbc7f4ef3b8320f8a82b1126b4;
the boarded doors are the commit that adds theirs, on top of 38200f017d4395522ca57eeac4e28e90953d0900.

**How.** `tools/test.sh probes/merry_elk_poster_density.gd`, headless, on the cities of the probe's `SEEDS`; the files
are its `MERRY_ELK` lines. On `main` the probe had the column `minute` added to it.
