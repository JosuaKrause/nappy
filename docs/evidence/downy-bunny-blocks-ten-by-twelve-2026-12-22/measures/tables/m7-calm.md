### the calm: one walk across a park, and the time she stays in one

One walk across a park of several blocks, by her own body with nothing else about
(`tests/probes/downy_bunny_one_walk_across.gd`), points of the 100 of the sleep meter it fills:

| park, blocks | way, main / branch | seconds | filled, main / branch |
|---|---|---|---|
| 2 by 2, corner to corner | 1279 / 1370 px | 13.9 / 14.9 | 99.4 / 93.7 |
| 2 by 1, end to end | 928 / 928 px | 10.1 / 10.1 | 95.7 / 89.7 |
| 1 by 2, end to end | not walked / 1008 px | - / 11.0 | - / 97.4 |

The meter stops at 100, so 99.4 is a full one but for what she brought to the first tile. On main the outer tiles of
a park filled twice as fast as its middle.

Whole days walked by the route rig, invincible, main (a743ff6cf) / the branch (rate 15, a park one park to its rim).
A city of the same seed is not the same city, so a row compares the stay, not the way there:

| day | seed | calm reached, s | stay until asleep, s | home, s | lot she settled in |
|---|---|---|---|---|---|
| 3 | 4242 | 28.2 / 28.8 | 14.5 / 15.5 | 68.9 / 73.9 | (4,8) / (4,8) |
| 3 | 90210 | 28.3 / 30.4 | 7.1 / 7.6 | 60.3 / 65.8 | (6,2) / (6,2) |
| 3 | 1234567 | 29.4 / 32.8 | 7.1 / 15.1 | 62.5 / 77.4 | (2,5) / (1,6) |
| 3 | 77 | 33.0 / 35.1 | 6.5 / 6.9 | 67.9 / 72.8 | (8,6) / (8,6) |
| 3 | 1301 | 29.4 / 30.0 | 7.1 / 7.6 | 66.4 / 67.8 | (8,4) / (8,4) |
| 5 | 4242 | 28.4 / 23.3 | 7.1 / 15.7 | 59.5 / 57.4 | (6,2) / (4,8) |
| 5 | 90210 | 30.5 / 32.1 | 7.1 / 15.2 | 63.7 / 75.2 | (6,9) / (8,7) |
| 5 | 1234567 | 25.9 / 29.1 | 7.2 / 15.4 | 54.0 / 74.2 | (2,5) / (1,6) |
| 5 | 77 | 28.7 / 29.2 | 6.7 / 7.1 | 59.5 / 60.8 | (8,6) / (8,6) |
| 5 | 1301 | 29.2 / 30.1 | 7.1 / 7.5 | 61.2 / 63.2 | (8,4) / (8,4) |
| 9 | 4242 | - / 68.4 | - / 14.4 | - / 104.5 | - / (4,8) |
| 9 | 90210 | 44.0 / 103.7 | 7.2 / 5.6 | 89.5 / 137.8 | (6,9) / (6,9) |
| 9 | 1234567 | 52.0 / 48.6 | 6.6 / 15.6 | 99.2 / 95.5 | (8,4) / (1,6) |
| 9 | 77 | 60.3 / 53.1 | 6.6 / 4.4 | 98.6 / 95.5 | (8,6) / (4,2) |
| 9 | 1301 | - / - | - / - | - / - | - / - |
