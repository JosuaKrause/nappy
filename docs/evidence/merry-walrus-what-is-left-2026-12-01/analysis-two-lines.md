# The crowd's cut against two lines

Frames left out as the rig's, and each day's first second, are not counted (as in analyze.py's rankings).

## Line: 25 ms (the record's line)

| load per core | days | frames | over the line | % | crowd -5% removes | -10% | -20% | median overshoot of the frames -20% removes (ms) | frames over 33.3 ms | of them -20% removes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| under 0.65 | days 1 and 3 (234 agents) | 67398 | 437 | 0.6 | 0% | 0% | 1% | 0.69 | 0 | 0 |
| under 0.65 | days 8, 12 and 14 | 116020 | 52 | 0.0 | 6% | 6% | 13% | 0.25 | 0 | 0 |
| under 0.65 | every day | 183418 | 489 | 0.3 | 1% | 1% | 2% | 0.34 | 0 | 0 |
| 0.65 to 1.5 | days 8, 12 and 14 | 29399 | 384 | 1.3 | 0% | 0% | 1% | 0.41 | 0 | 0 |
| 0.65 to 1.5 | every day | 29399 | 384 | 1.3 | 0% | 0% | 1% | 0.41 | 0 | 0 |
| all | days 1 and 3 (234 agents) | 67398 | 437 | 0.6 | 0% | 0% | 1% | 0.69 | 0 | 0 |
| all | days 8, 12 and 14 | 145419 | 436 | 0.3 | 1% | 1% | 3% | 0.26 | 0 | 0 |
| all | every day | 212817 | 873 | 0.4 | 0% | 0% | 2% | 0.40 | 0 | 0 |

## Line: 16.7 ms (one refresh at 60 Hz)

| load per core | days | frames | over the line | % | crowd -5% removes | -10% | -20% | median overshoot of the frames -20% removes (ms) | frames over 33.3 ms | of them -20% removes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| under 0.65 | days 1 and 3 (234 agents) | 67398 | 950 | 1.4 | 11% | 17% | 21% | 0.24 | 0 | 0 |
| under 0.65 | days 8, 12 and 14 | 116020 | 160 | 0.1 | 4% | 6% | 8% | 0.07 | 0 | 0 |
| under 0.65 | every day | 183418 | 1110 | 0.6 | 10% | 16% | 19% | 0.22 | 0 | 0 |
| 0.65 to 1.5 | days 8, 12 and 14 | 29399 | 646 | 2.2 | 6% | 9% | 11% | 0.13 | 0 | 0 |
| 0.65 to 1.5 | every day | 29399 | 646 | 2.2 | 6% | 9% | 11% | 0.13 | 0 | 0 |
| all | days 1 and 3 (234 agents) | 67398 | 950 | 1.4 | 11% | 17% | 21% | 0.24 | 0 | 0 |
| all | days 8, 12 and 14 | 145419 | 806 | 0.6 | 6% | 9% | 11% | 0.12 | 0 | 0 |
| all | every day | 212817 | 1756 | 0.8 | 8% | 13% | 16% | 0.20 | 0 | 0 |

## The rig's exclusion, by group (every load)

| group | frames | over 25 ms |
|---|---:|---:|
| the rig's own frames (rig 30 ms or more) | 13 | 2 |
| the next three, two or more physics steps (catch-up) | 4 | 2 |
| the next three, one step or none | 35 | 2 |
| all | 52 | 6 |
