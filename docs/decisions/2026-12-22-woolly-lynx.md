# woolly-lynx — The opening shot shows every obstacle on the way, for show alone · 2026-12-22

## The player's words

- "not only that it should also show all the correct obstacles on the way" (inbox #2573 in frosty-elk).
- "if there's a dog walker the dog walker can just spawn new at the original position when the player comes by" (inbox #2573 in frosty-elk, added after).
- On the first clip: "Intro with obstacles, after -- the only obstacle I see is the food stand nothing else" (inbox #2581 in plush-magpie).
- Shown the whole intro from the running game, these obstacles, the longer rest and the people on the way together: "intro looks fine for now", then of its length "I think 10.6 seconds would be better?", at one constant speed (inbox #2588 in tiny-pelican). The speed is the entry tall-penguin's (the camera travels at a fixed speed), and nothing here rests on it.

## Why they were missing

A planned event is in the world only within `EventStreaming.stream_radius()` (900 px) of her, and she is at her door. Of the 512 planned events whose place comes into the picture over 20 cities (seeds 1 to 20), 105 stood there, the ones round her door, and the park's squirrels, which had a pin of their own. The lesson's dog walker is in no plan at all: the director sends him as she walks.

## What was built

- **`ShotEvents`** (simulation), asked through `EventManager.show_along()` and `show_no_more()`: a figure of each plan that comes into the picture, made of the plan's row, place, way and heading, in no list of the day's events and set up in surroundings that report, note and notice nothing (`EventSurroundings.for_show()`).
- **A front 1.5 s before the camera** on the same way decides when a figure is stood: when its place first comes within sight of the front. So it is out of sight of everywhere the camera has been and will be in that time, and nothing comes into view. The first picture is stood whole before its first frame, one figure a tick after.
- **Units of the day that have not drawn** are worked out and never recorded (`EventsAhead.work_out()`, `UnitDraw.rows_worked_out()`), the way working ahead of her walk does it.
- **The dog walker** is asked of the director, `what_the_route_will_send()`, which draws and spends nothing. He comes from the far end of his street.
- **The squirrels' pin is gone** (`keep_live_within()`, `let_go_of_within()`): they are shown like the rest. The pin aged the day's own group for the length of the shot.

## What was measured

`docs/evidence/woolly-lynx-obstacles-on-the-way-2026-12-22/`, 20 cities.

- 512 of 512 stand in the picture; none appears or goes in view, the hand-over to her own camera and a skip's counted too: the nearest figure is then 430 px or more outside her picture.
- **On her way itself** stand the four lessons, in every city: the food stand, the dog walker, the delivery van that shuts one sidewalk and the man who shouts. The day keeps the rest of the route empty on purpose (gentle-owl #1253). Beside it are 19 to 28 more. At five seconds for the whole travel a lesson is in the picture for 0.7 s, the stand for 1.2 s.
- The day after the shot, after one showing nothing and after one skipped: the same rows, places, ways and undrawn units. The events round her door differ in age by the ticks the city ran: they live behind the title and the shot as the street there does, as before.
- A tick costs about 0.9 ms at the median and 3 to 6 ms at the worst.

## What was rejected

- **Streaming the day's own events round the shot's camera**, as the crowd's patch follows it: it ages them, records a scar, spends a one-shot and puts them on the counter, and each would have to be undone on every way out of the shot.
- **Drawing the way's units for good as the shot begins**: a beat her walk lays takes a location of a unit that has not drawn, so drawing early would move it.
- **Standing everything on the way as the shot begins**: a walker would be at the end of his way before the camera came.
- **Counting what comes into the picture as the answer**: 512 of 512 was true and the player still saw one obstacle, since most stand on the crossing streets at the picture's edge. What counts is what stands on her way, and for how long.

## Not in the shot, since only her walk decides it

- How far down his street the dog walker is when she meets him.
- What her bag hands out off the route and on her walk home: cats, loose dogs, the second dog walker.
- A row whose unit draws anew because a beat of her walk was laid in it or beside it: she then meets another row than the shot showed. No day-1 row is laid so today.

## Picks open to the player's overturn

- A figure is shown past its warning, as she finds a thing she walks up to.
- The dog walker does not stop to look at the pram in the shot: she is not there.
