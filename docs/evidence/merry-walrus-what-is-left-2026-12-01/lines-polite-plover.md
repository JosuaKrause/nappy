# The crowd's cut against two lines

Frames left out as the rig's, and each day's first second, are not counted (as in analyze.py's rankings).

## Line: 25 ms (the record's line)

| load per core | days | frames | over the line | % | crowd -5% removes | -10% | -20% | median overshoot of the frames -20% removes (ms) | frames over 33.3 ms | of them -20% removes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| under 0.65 | days 1 and 3 (234 agents) | 25383 | 215 | 0.8 | 0% | 0% | 0% | 0.53 | 2 | 0 |
| under 0.65 | days 8, 12 and 14 | 27186 | 23 | 0.1 | 9% | 9% | 13% | 0.04 | 4 | 0 |
| under 0.65 | every day | 52569 | 238 | 0.5 | 1% | 1% | 2% | 0.15 | 6 | 0 |
| 0.65 to 1.5 | days 1 and 3 (234 agents) | 29732 | 997 | 3.4 | 24% | 45% | 74% | 0.91 | 6 | 0 |
| 0.65 to 1.5 | days 8, 12 and 14 | 109004 | 422 | 0.4 | 1% | 3% | 5% | 0.36 | 48 | 0 |
| 0.65 to 1.5 | every day | 138736 | 1419 | 1.0 | 17% | 32% | 53% | 0.88 | 54 | 0 |
| over 1.5 | days 1 and 3 (234 agents) | 2856 | 330 | 11.6 | 28% | 51% | 82% | 0.86 | 2 | 0 |
| over 1.5 | days 8, 12 and 14 | 10741 | 253 | 2.4 | 13% | 23% | 40% | 0.55 | 18 | 0 |
| over 1.5 | every day | 13597 | 583 | 4.3 | 21% | 39% | 64% | 0.75 | 20 | 0 |
| all | days 1 and 3 (234 agents) | 57971 | 1542 | 2.7 | 21% | 40% | 66% | 0.89 | 10 | 0 |
| all | days 8, 12 and 14 | 146931 | 698 | 0.5 | 6% | 10% | 18% | 0.50 | 70 | 0 |
| all | every day | 204902 | 2240 | 1.1 | 17% | 31% | 51% | 0.83 | 80 | 0 |

## Line: 16.7 ms (one refresh at 60 Hz)

| load per core | days | frames | over the line | % | crowd -5% removes | -10% | -20% | median overshoot of the frames -20% removes (ms) | frames over 33.3 ms | of them -20% removes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| under 0.65 | days 1 and 3 (234 agents) | 25383 | 1269 | 5.0 | 26% | 40% | 50% | 0.31 | 2 | 0 |
| under 0.65 | days 8, 12 and 14 | 27186 | 109 | 0.4 | 1% | 2% | 3% | 0.14 | 4 | 0 |
| under 0.65 | every day | 52569 | 1378 | 2.6 | 24% | 37% | 46% | 0.31 | 6 | 0 |
| 0.65 to 1.5 | days 1 and 3 (234 agents) | 29732 | 10742 | 36.1 | 6% | 14% | 26% | 0.75 | 6 | 0 |
| 0.65 to 1.5 | days 8, 12 and 14 | 109004 | 10404 | 9.5 | 7% | 12% | 24% | 0.42 | 48 | 0 |
| 0.65 to 1.5 | every day | 138736 | 21146 | 15.2 | 7% | 13% | 25% | 0.56 | 54 | 0 |
| over 1.5 | days 1 and 3 (234 agents) | 2856 | 1584 | 55.5 | 0% | 0% | 1% | 1.13 | 2 | 0 |
| over 1.5 | days 8, 12 and 14 | 10741 | 2605 | 24.3 | 1% | 2% | 5% | 0.68 | 18 | 0 |
| over 1.5 | every day | 13597 | 4189 | 30.8 | 1% | 1% | 4% | 0.70 | 20 | 0 |
| all | days 1 and 3 (234 agents) | 57971 | 13595 | 23.5 | 8% | 14% | 26% | 0.65 | 10 | 0 |
| all | days 8, 12 and 14 | 146931 | 13118 | 8.9 | 6% | 10% | 20% | 0.43 | 70 | 0 |
| all | every day | 204902 | 26713 | 13.0 | 7% | 12% | 23% | 0.53 | 80 | 0 |

## The rig's exclusion, by group (every load)

| group | frames | over 25 ms |
|---|---:|---:|
| the rig's own frames (rig 30 ms or more) | 387 | 33 |
| the next three, two or more physics steps (catch-up) | 360 | 230 |
| the next three, one step or none | 801 | 60 |
| all | 1548 | 323 |
