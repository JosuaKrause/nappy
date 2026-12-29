# What comes and goes in other cities

**Seen** by the same walk in other cities, as throwaway runs of the game in Rust for pull request #3075. None is looked into and none was run in the old game, so it is not known which are faults, nor whether one is the new game's own. The everyday test walks two days, day 3 of city 4242 and day 11 of city 1. Every new run draws a city of its own, so players meet the others.

The city is also the run's seed; the time is from the day's first step.

| City | Day | After | What |
|---|---|---|---|
| 2 | 9 | 34.5 s | a guardsman who gives chase appears |
| 3 | 3 | 34.9 s | a street chaser is taken away |
| 3 | 12 | 15.4 s | a chatting mother is taken away |
| 3 | 12 | 69.7 s, 74.1 s | a checkpoint hut's guard appears, then goes |
| 7 | 6 | 53.1 s | a loose dog is taken away |
| 7 | 9 | 22.0 s, 27.4 s | a hut's guard appears, then goes |
| 7 | 11 | 83.4 s | a mouse in an alley jumps |
| 8 | 11 | 22.6 s | a hut's guard is taken away |
| 16 | 3 | 31.8 s | the lesson's dog is taken away |

**What is known:** the loose dog, the street chaser and the chatting mother are taken away more than six seconds after they began to leave, as the dog of the item beside this one is. **A guess, not traced:** the guards step out of their hut and back in, which may be right.

**Done when** each line is explained and either mended or named in the test as right, and the test's large set (`OLD_SWEEPS=all`) walks more cities than the two.
