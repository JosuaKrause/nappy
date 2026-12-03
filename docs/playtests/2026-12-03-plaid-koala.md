# Playtest plaid-koala — Day 1 traffic starts at the next street over

2026-12-03.

## #1948

1. **The note.**

   > what triggers the day one traffic? I noticed if I don't follow the route it never starts

2. **The player's words.**

   > what is "one street length"? shouldn't that trigger cars if I go to the next street over?

3. **Context** (the assistant's):

   Said in the chat on 2026-12-03. Day 1's car-free start (CarFreeStart, src/crowd/car_free_start.gd; docs/MECHANICS.md, "The car-free start") holds new cars from the start of play until she is past the no-cars lesson's zebra or is CityMap.period() tiles (BLOCK_SIZE 8 + STREET_WIDTH 6 = 14 tiles, 448 px) in a straight line from the nearest rectangle of the route (the doorstep street and every lesson street, each its full corridor). The next parallel street over lies 256 to 448 px from a route street's corridor, so standing anywhere on it never lets the cars in; she has to be past it, about two streets over.

4. **Read as:** (the assistant's interpretation, not the player's words)

   Leaving the route for the next street over should let the cars in: the release distance is meant as "a block from the route", and it is a block plus a street measured from the route street's far edge, so in practice it never fires near home.

5. **The player's words.**

   > whether she can now let the cars in while she's still being taught a no-cars lesson. -- if the player chooses to ignore the tutorial, they're on their own

6. **Context** (the assistant's):

   Said in the chat on 2026-12-03, answering the point the review of the day-1 traffic fix (#1956) was asked to weigh: whether leaving the route can now let the cars in while a no-cars lesson is still ahead.
