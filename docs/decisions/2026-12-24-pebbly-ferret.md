# pebbly-ferret — Nobody walks into her while she still stands at her door · 2026-12-24

The check `_check_the_game_walks_her_down_and_turns_her` in `tests/test_main.gd` went red twice in CI (runs
51643748067 and 51670557013), both times with her at y 3760.167 for a doorstep at 3762. **It was right: the game had
somebody walk into her a quarter of a second after her walk became the player's.** No words of the player's stand
behind this entry or this change.

**The cause.** While she comes out of her door the crowd goes round the sidewalk below it
(`CityMap.doorstep_tiles()`), one lane further down. That ground was given back on the tick play began. The people
going round then stepped back into their own lane at once, 3 px a tick, and on days 1 and 2 that lane is the one she
stands in. Traced tick by tick on seed 4242: a walker 44 px below her as play began, 11 px below her on the 13th tick,
in contact on the 14th. A bump starts at 55 px a second, and somebody who walks along the street pushes her straight
up or down, never sideways. Two ticks of it are 1.833 px, which is the number in both logs.

So it was neither the walk out of the door, which ended on the spot each time, nor a slow machine. Which people pass
her door depends on how many ticks the title stood, and that alone is chance: the old check read the 15th tick, and was
red after 2 of 8 title waits.

**Built:** `DoorstepHold` (`src/day/doorstep_hold.gd`) keeps that ground until she has walked off it. While she stands
there people go on round her; as she walks off they make way as for anybody who walks. On a day that starts her in the
notch above the sidewalk (every day but the first two) she never stands on it, and it is given back as play begins,
as before.

**The check** reads every tick of the second after the walk is hers and asks that nothing moves her in it, and that the
crowd still goes round the ground she stands on. The second question does not depend on who walks by: with the ground
given back as play begins, the check is red on every run (3 of 3).

**Measured:** 20 runs in a row green, ten title waits from 0 to 520 ticks, each once at the machine's pace and once
with every drawn frame held for 45 ms, so that several ticks run in one frame.

*The assistant's picks, open to the player's overturn:*

- **It lasts for as long as she stands there**, with no time limit. A limit would only move the bump to its end.
- **It ends for good once she is off it.** Coming back to her door, she meets the crowd as anywhere.

**Rejected:**

- *Nobody of the crowd in the check, or the place read on the tick the walk ends.* Either makes the check green and
  leaves the bump in the game.
- *A wider bound.* The bump has no bound the check could name.
- *The ground kept until she has taken a step, on every day.* From the third day on she stands above it, and it is the
  only way to her home. Kept one tick into day 13, it had `tests/test_park_return.gd` find the park cut off from her
  home. On days 1 and 2 nothing looks for a way home round what stands in the street.
