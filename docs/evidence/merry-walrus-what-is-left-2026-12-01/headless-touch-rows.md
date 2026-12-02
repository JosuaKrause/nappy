# Headless records at the mark's touch ticks

Source: the frame records of the first lap run (`headless-laps-1`, headless, instrumented checkout; the records themselves are not kept). A touch is the tick of a `res.complete_the_contact` lap (record tick = lap tick - 10); the row is the frame at that tick or the next. `physics_tail` is the largest in the run elsewhere, outside the touch ticks.

| day | seed | step | touch tick | physics_tail at it ms | resistance ms | frame ms | largest physics_tail of the run elsewhere ms |
|---|---:|---:|---:|---:|---:|---:|---:|
| 8 | 4242 | 5 | 158 | 1.6 | 2.8 | 12.9 | 0.8 |
| 8 | 4242 | 6 | 381 | 0.3 | 1.1 | 9.1 | 0.8 |
| 10 | 4242 | 9 | 80 | 1.1 | 33.2 | 40.0 | 17.6 |
| 11 | 4242 | 11 | 80 | 0.9 | 6.3 | 13.8 | 1.9 |
| 12 | 4242 | 14 | 614 | 0.3 | 12.4 | 41.8 | 6.7 |
| 8 | 67 | 5 | 363 | 2.0 | 3.6 | 11.3 | 1.2 |
| 8 | 67 | 6 | 572 | 0.4 | 0.0 | 8.2 | 1.2 |
| 10 | 67 | 9 | 397 | 1.3 | 23.1 | 31.1 | 1.8 |
| 11 | 67 | 11 | 394 | 1.1 | 9.4 | 17.5 | 2.7 |
| 12 | 67 | 13 | 999 | 1.2 | 4.4 | 14.2 | 1.3 |
| 12 | 67 | 14 | 2411 | 0.5 | 9.8 | 43.8 | 1.3 |
| 8 | 1234 | 5 | 185 | 1.6 | 3.2 | 12.6 | 7.4 |
| 8 | 1234 | 6 | 407 | 0.2 | 1.6 | 8.9 | 7.4 |
| 10 | 1234 | 9 | 186 | 1.1 | 37.0 | 44.3 | 7.7 |
| 11 | 1234 | 11 | 187 | 1.1 | 8.4 | 16.7 | 6.7 |
| 12 | 1234 | 13 | 163 | 1.0 | 2.0 | 11.2 | 2.7 |

The windowed records have 6.9 to 10.4 ms of `physics_tail` at every mark's touch (`analysis-windowed.md` and `rank-windowed.md`); here it is 0.2 to 2.0 ms at every touch tick.
