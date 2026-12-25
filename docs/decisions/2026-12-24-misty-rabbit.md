# misty-rabbit — A leaving dog finds its way off a wall · 2026-12-25

A departure walking straight on (`EventDeparture.leave()`) looked for a way out only where no step was left to it. At a
wall met nearly square-on a step is left: the slide along the wall, a sliver of it. So the dog, and everything else that
leaves this way, slid along the wall until the 6 s limit ended it. The assistant found it reviewing another change; it
is not a note of the player's.

**Built.** `Navigator` holds the measure the chase already had, and the chase, the departure, the siting's walk of a
chase (`Navigator.reaches()`) and the charging dog's drawing all ask it: making ground is at least a quarter of the step
(`MAKES_GROUND`, `makes_ground()`), and `LOOKS_ROUND_AFTER` (half a second) is how long something makes none before it
looks for another way. A departure takes a way out at once where no step is left, as before, and after half a second
where it only slides without making ground. The half second is saved with the departure.

**Measured** with `tests/probes/misty_rabbit_leaving_at_walls.gd`, two cities (seeds 4242 and 1) on day 5 with every
body of the day standing:

- The seven places where a dog stayed stuck: before, each holds one for 5.8 to 6 s (two of them with her where the
  finding said, the rest from some of 360 places round the dog; one of the two no longer holds it from there, only from
  others). After, none stands longer than 0.5 s.
- 4,400 departures, every row that leaves, 100 seeded starts in each city (the probe prints 200 lines more, of the fire
  engine, which never starts to leave there; they are not counted): before, 653 stand over 1 s, 210 over 5 s;
  after, 20 and 5. The 3,701 that never stand or stand under 0.5 s walk the same way as before, point for point. 46 stand
  0.5 to 1 s and get free by themselves today; 43 of those now take the way out at 0.5 s.
- The 20 still standing: 16 stand where the search for a way out finds none, and most of those end at the 6 s limit. The
  other 4 are vans held 35 to 41 px from her until she moves, since a car will not drive into her and its departure is not
  ended while she could be watching. **Two of the four are there by this change**: before, they crept away from her along the
  wall; now they turn round after half a second and drive up to her. Something that leaves cannot strike her, and the cars
  sent ahead of her leave another way, so it should be very rare in play.
- The finding's own count, over 1,560 chases, is not repeated: this probe's chases got no dog to leave, so departures are
  counted in place of them.

**Rejected.** A sliver counting as no step at once, as the item proposed: it changes the way of every departure that so
much as grazes a corner, the 82 that stand under a second and get free among them. Waiting the second a chase takes
before it gives up (`EventPursuit.LETS_GO_AFTER`) would leave more of them alone and hold the dog twice as long at every
wall.

**No review item**: it is a rare sight that a player cannot go and find, now half a second long.
