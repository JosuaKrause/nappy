### Frames over a line, by day: how many, renderer-held or script work, and the largest-excess bucket

**Over 16.7 ms**

| day | frames | over | % | renderer-held | script work | largest excess (count) |
|---|---:|---:|---:|---:|---:|---|
| 1 | 27346 | 7039 | 25.74 | 3240 | 3799 | crowd 4226, render 1229, events 602, scenery 348 |
| 3 | 30625 | 6360 | 20.77 | 2814 | 3546 | crowd 4703, render 1080, events 237, cues 145 |
| 8 | 41586 | 1995 | 4.80 | 1904 | 91 | render 842, events 634, scenery 267, crowd 80 |
| 12 | 70626 | 7559 | 10.70 | 5892 | 1667 | crowd 2795, scenery 2116, render 1788, events 665 |
| 14 | 34719 | 3281 | 9.45 | 2516 | 765 | render 953, crowd 827, scenery 715, events 381 |
| all | 204902 | 26234 | 12.80 | 16366 | 9868 | crowd 12631, render 5892, scenery 3569, events 2519, cues 897 |

**Over 25 ms**

| day | frames | over | % | renderer-held | script work | largest excess (count) |
|---|---:|---:|---:|---:|---:|---|
| 1 | 27346 | 627 | 2.29 | 137 | 490 | crowd 450, render 147, unit_draw 18, cues 5 |
| 3 | 30625 | 915 | 2.99 | 136 | 779 | crowd 754, render 143, physics_tail 5, unit_draw 4 |
| 8 | 41586 | 83 | 0.20 | 61 | 22 | render 62, events 9, resistance 7, unit_draw 5 |
| 12 | 70626 | 276 | 0.39 | 128 | 148 | render 162, crowd 55, events 17, scenery 15 |
| 14 | 34719 | 339 | 0.98 | 205 | 134 | render 207, scenery 50, events 28, draw 23 |
| all | 204902 | 2240 | 1.09 | 667 | 1573 | crowd 1278, render 721, scenery 72, events 61, unit_draw 53 |

### Frames over 16.7 ms with 4 ms or more of script excess in one bucket, and whether the other run of the day and seed has one at the same tick (within 1)
