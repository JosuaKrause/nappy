# pebbly-ferret — Nobody walks into her while she still stands at her door · 2026-12-24

The check `_check_the_game_walks_her_down_and_turns_her` in `tests/test_main.gd` went red twice in CI (runs
51643748067 and 51670557013), both times with her at y 3760.167 for a doorstep at 3762. **It was right: the game had
somebody walk into her about half a second after her walk became the player's.** No words of the player's stand
behind this entry or this change.

**The cause.** While she comes out of her door the crowd goes round the sidewalk below it
(`CityMap.doorstep_tiles()`), one lane further down. That ground was given back on the tick play began. The people
going round then stepped back into their own lane at once, 3 px a tick, and on days 1 and 2 that lane is the one she
stands in. Traced tick by tick on seed 4242: a walker 44 px below her as play began, 11 px below her on the 13th tick,
in contact on the 14th. A bump starts at 55 px a second, and somebody who walks along the street pushes her straight
up or down, never sideways. Its first tick, a thirtieth of a second, is 1.833 px, which is the number in both logs.

So it was neither the walk out of the door, which ended on the spot each time, nor a slow machine. Which people pass
her door depends on how many ticks the title stood, and that alone is chance: the old check read the 15th tick, and was
red after 2 of 8 title waits.

**Built:** `DoorstepHold` (`src/day/doorstep_hold.gd`) keeps that ground until she has walked off it. While she stands
there people go on round her; as she walks off they make way as for anybody who walks. On a day that starts her in the
notch above the sidewalk (every day but the first two) she never stands on it, and it is given back as play begins,
as before.

**This replaces a recorded pick.** The record pebbly-marmot (her door shuts as soon as she is out, 2026-12-22) lists
among the picks open to the player's overturn that the doorstep's walkers are let back as she is out. That was the
assistant's pick, not the player's word. On the days that start her on the sidewalk they are now let back once she has
left her doorstep; on the others it holds as recorded.

**Nobody stands frozen beside her** (found in the review of #2799). A walker looks for the way
round a body once a tile. One who already stood in the tile beside her doorstep and walked toward it as the opening
shot put the ground down had looked before it was there, was held at its edge, came to no other tile and never looked
again. With no time limit he stood 33 px from her for as long as she stood there: seed 7, 40 ticks of title. **Whoever
a body holds now looks again if a body has been put down or taken away since he looked** (`LaneMover._look_ahead()`,
`WorldMap.obstruction_version()`), cars and walkers alike.

What that changes elsewhere: only for somebody held at the edge of a body that was put down while he was in the tile
beside it. Bodies change on few ticks of a day: a row with a body placed or moved after dawn (a
crew's cones among them), one that ends, day 12's tape, what stands for the opening shot. Not a sack or litter, which are never recorded as bodies, nor a seal or a door, which are other
records and stand from dawn on.

**The check** reads every tick of the second after the walk is hers and asks that nothing moves her in it, and that the
crowd still goes round the ground she stands on. The second question does not depend on who walks by: with the ground
given back as play begins, the check is red on every run (3 of 3).

**Measured:** 20 runs in a row green, ten title waits from 0 to 520 ticks, each once at the machine's pace and once
with every drawn frame held for 45 ms, longer than a tick, so that some frames run two.

*Beside main* (fd2175873, `tests/probes/pebbly_ferret_bodies_change.gd`):

- 32 title waits (seeds 1, 7, 99 and 4242, 0 to 300 ticks), she standing at her door for 30 seconds: she is moved in
  none and nobody freezes within 200 px of her; on main she is pushed in all 32, by 6.5 to 8 px.
- Twelve booted days (seeds 7, 4242, 99 and 24757; days 2, 3, 8, 10, 12, 13), she led to the farthest calm ground and
  back: a body changes on 3 to 21 ticks of 72 to 84 seconds, and the crowd keeps its count on every tick, on both.
- A tick on which a body changes costs about 7 in 100 more than another, on both.

**Left as it is, and not from this change:** on both trees a few people stand before a body for 3 to 12 seconds, three
on main and four here. Two spots were looked into, and in both he had looked with the body in place. One (seed 7, day 2,
both trees) is caught between bodies that shut each lane at another row. The other (seed 24757, day 3) has crossed a
street toward a corner where a café stands: while he crosses he keeps his line (`WaitAtTheCurb.keeps_his_line()`),
which skips the look for a way round, and held at the café he does not look again.

*The assistant's picks, open to the player's overturn:*

- **It lasts for as long as she stands there**, with no time limit. A limit would only move the bump to its end.
- **It ends for good once she is off it.** Coming back to her door, she meets the crowd as anywhere.

**Rejected:**

- *Nobody of the crowd in the check, or the place read on the tick the walk ends.* Either makes the check green and
  leaves the bump in the game.
- *A wider bound.* The bump has no bound the check could name.
- *Everybody looking again on the tick a body changes*, the review's proposal. It frees the frozen walker too, and all
  234 people and cars of day 1 looking on one tick takes it from about 11 ms to 30, a hitch.
- *The ground kept until she has taken a step, on every day.* From the third day on she stands above it, and it is the
  only way to her home. Kept one tick into day 13, it had `tests/test_park_return.gd` find the park cut off from her
  home. On days 1 and 2 nothing looks for a way home round what stands in the street.
