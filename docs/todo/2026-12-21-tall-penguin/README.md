priority: now
after: 2026-12-14-sandy-penguin
after: 2026-12-14-pebbly-newt

# tall-penguin — The intro's camera travels back at a fixed speed · filed 2026-12-21

**The player's words** (the playtest file is `docs/playtests/2026-12-21-mossy-lark.md`, inbox #2493 in mossy-lark), said in the session chat, unprompted. Direct quote: "the intro sequence timing is still off. is that work item queued? (rest longer on the park, move the camera more slowly)". Then, after the assistant's answer about the queued entry pebbly-newt, which read "today the camera rests on the park for 1 second and takes 5 seconds to travel back to her. The pick is a 2-second rest after the fade-in ends, then a 7-second travel.", direct quote: "the travel time shouldn't be fixed -- the speed should be".

**Asked for again after playing day 1 on `main`**, where this is not built (the playtest file is `docs/playtests/2026-12-22-plush-magpie.md`), direct quote: "the camera walk back is still too fast" (inbox #2579 in plush-magpie). The way it takes on her home's block, from the same note, is the entry dotted-koala.

**The speed is chosen**, after clips of the shot (the playtest file is `docs/playtests/2026-12-22-tiny-pelican.md`, inbox #2588 in tiny-pelican), direct quotes: "the speed should be constant and the total time should depend on the route" and, of the clip at 300 px a second, "yeah the slower one works".

**Read as** (the orchestrator's reading, not the player's words):
- The intro is day 1's opening shot (`OpeningShot`, `src/day/opening_shot.gd`): after the fade-in the camera rests on the tutorial park, then follows the tutorial route back at a steady pace to her door. Today the travel always takes `TRAVEL_SECONDS` (5.0), whatever the route's length, so a long route is crossed fast and a short one slowly.
- The travel moves at a fixed speed (pixels per second along the route), so a park further away takes longer and a near one less. The speed is 300 px a second in every city, slower than today's on day 1's typical route, as the player's earlier "move the camera a little bit slower" asks (inbox #2355 in woolly-elk). Today every travel takes 5 s whatever the route's length, so today's pace differs on every route; the reference is the typical route's, so a short route may end up a little quicker than today and a long one slower.
- The rest after the fade-in stays a time; it is pebbly-newt's.
- The first quote repeats pebbly-newt's request, which is queued and not yet built; the second is what is new.

**What it changes.** pebbly-newt ("the intro rests, then moves the camera slower") proposed a travel of 7 seconds, the orchestrator's pick; the player's "the travel time shouldn't be fixed -- the speed should be" replaces that proposal, and pebbly-newt keeps the rest after the fade-in. Everything that counts the shot's length from the two constants (the day's clock, the car patch kept clear of cars as the hand-over nears, the door's opening, `OpeningShot`'s time left) follows the travel's time for the day's route.

**Waits:** after sandy-penguin (the city at people's scale), since that change of scale changes every route's length in pixels and so how long the way home takes at the chosen speed; and after pebbly-newt, which changes the same shot's rest and is built first so the two do not edit one file at once. A builder may build both in one pull request.

**Beside it** stands the entry round-llama (people on the streets all the way of the opening shot), which the player found missing "during the camera move" (inbox #2566 in fluffy-koala). How fast the camera travels decides how long the crowd has to keep up with it, so whoever builds the second of the two looks at both again.

**The band `now`**: a note from playing, and the player named no band (olive-koala 11). Its place follows its waits, behind sandy-penguin and pebbly-newt.

**Items.**
1. [the-travel-at-a-fixed-speed.md](the-travel-at-a-fixed-speed.md)
