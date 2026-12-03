# teal-otter — The car-free start lets the cars in a block from the route, the next street over · 2026-12-02 · not from an entry

The player, in the chat on 2026-12-03 (inbox #1948): if the route is not followed on day 1 the
traffic never starts, and "shouldn't that trigger cars if I go to the next street over?"

**What it was.** `CarFreeStart` let the cars in when she stood past the no-cars lesson's zebra or was
`CityMap.period()` tiles (448 px, a block and its road) in a straight line from the nearest route
street's corridor. The next parallel street lies 256 to 448 px from a route street's corridor, so
standing on it never released the cars, and since the lesson streets spread round the home she is
near one of them almost everywhere she wanders. The earlier record (grassy-beaver, woolly-goose) read
the player's "one full block away" (gentle-owl #1253) as a street's length; nothing says why 448 over
256 beyond that reading, and no record or playtest collides with the change.

**What it is now.** The distance is one block (`Tuning.BLOCK_SIZE` tiles, 256 px) from the corridors
of the doorstep street and the lesson streets (each its full `run_rect`, junction boxes at both ends
included). The near sidewalk of the next parallel street over is 256 px or more from the route's
corridor, so reaching it lets the cars in, and so does walking a block down a side street. The zebra
release and "once, for good" are unchanged.

**Checked.** Nothing else reads the distance (`for_route()` is its one source); on generated tutorial
routes of six seeds no tile of the doorstep street, the lesson streets, the line she walks or its
junction boxes short of the zebra is a block from the route, since the corridors cover them (checked once over generated routes of six seeds; the suite holds the hand-laid cases).
`tests/test_car_free_start.gd` fails under two mutations: the distance restored to
`CityMap.period()` fails the next-street and side-street cases, and the distance release removed fails
those and the two boundary cases.

**The player's answer** (appended to inbox #1948, the chat of 2026-12-03): if the player chooses to ignore the tutorial, they are on their own, so cars arriving while a no-cars lesson is still ahead, because she left the route, is accepted.

**Her turning around** (gentle-owl #1253, "so she can turn around") is kept: the back-to-the-route bubble speaks after 0.6 s off the route, and a block is about 2.8 s of her walking, so she is told to turn back well before the cars come in.

**Open to the player's overturn:** reading "the next street over" as the near sidewalk of the next
parallel street and not its far side or its centre, and one block as the same distance whichever way
she left.
