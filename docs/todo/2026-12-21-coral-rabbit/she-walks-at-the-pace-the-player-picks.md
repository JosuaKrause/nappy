# She walks at the pace the player picks

**What the player gets:** the mother crosses the bigger city at the pace they chose by playing, and everything that was timed to her walk still plays fair.

**The player's words it rests on:** "the movement speed can be faster since everything is bigger now" (inbox #2531 in dappled-heron).

**It waits for the pace**, the player's word after playing the trial branch `trial-sizes-and-speed`, where `tools/run.sh --her-speed <factor>` tries one. The starting point offered there is 1.35, the assistant's pick.

**What it takes.** The trial's flag moves her alone: the car's horn, the warnings, the chases and the day's clock stay as they are under it. The build moves each of them with her, or says which stay and why:

- **The horn**, which gives a time to get off the road worked from the road's width and her walking speed (`Tuning.required_horn_time()`).
- **The warnings** before something arrives, and the reaches and places worked out from how fast she closes on a thing.
- **The chases**, where walking must lose and running must win by a margin of 20 px a second on each side.
- **The day's clock**, and a whole walk out and home.
- **Her step rate**, which follows her speed so that the standing foot stays put (leafy-stork, the walk in 32 pictures).
- **Her run**, which the trial's flag multiplies with her walk; whether it does in the game is stated.

**What is judged:** by the player, in the game: whether the pace suits the bigger city, and whether a warning or a chase has become too tight or too loose.
