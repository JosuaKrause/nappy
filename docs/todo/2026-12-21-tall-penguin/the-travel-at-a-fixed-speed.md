# The travel at a fixed speed

**What the player gets:** the opening shot's camera follows the route back from the park to her door at one pace, slower than today's on day 1's typical route (today every travel takes 5 s whatever the route's length), so the walk back takes as long as the route is long.

**It covers:** the travel's speed in place of `TRAVEL_SECONDS` in `src/day/opening_shot.gd`, with the travel's time worked out once from the day's route length; the speed, 300 px a second in every city, with the shortest, the typical and the longest travel it gives over day 1's routes reported; everything that reads the shot's length (`OpeningShot`'s time left, the car patch, the door, the morning's fade clock in `src/day/morning_fade_clock.gd`) staying true at every route length; `tests/test_opening_shot.gd`, which times its checks from the two constants, reading the travel's time instead.

**Proposed, not asked for:** the builder reporting the longest travel it gives, so that the player can say whether a very long route needs a cap; the player asked for no cap and none is built.

**The player's words it rests on:** "the travel time shouldn't be fixed -- the speed should be" (inbox #2493 in mossy-lark), "the speed should be constant and the total time should depend on the route" and "yeah the slower one works" (inbox #2588 in tiny-pelican), and "move the camera a little bit slower so the player has the chance to absorb what they're seeing" (inbox #2355 in woolly-elk).

**What is judged:** the pace, by the player in the game.
