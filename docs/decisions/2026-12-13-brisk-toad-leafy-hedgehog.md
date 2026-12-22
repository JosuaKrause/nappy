# brisk-toad — The doors of the vehicles open for whoever gets out in view · 2026-12-22

The vehicles of the item `the-vehicles-of-the-events.md` that let somebody out: the fire truck, the police car, the riot van and the unmarked van. The doors themselves were filed as the entry pebbly-egret, whose item keeps what is left: nothing is in the game until each vehicle's install.

**The player's words**, direct quotes.
- "In general when people exit from the cats do we open the doors or no? I remember we did that for the unmarked van but we don't do it for the fire truck. We should be consistent there"; of the firefighters' first clip, "It was different because all of them were exciting at the back but now one is exciting in the front", corrected by them to "*car *exiting"; and, told the rule below, "Yeah the person can simply appear (no growing or fading) if the door is open" (inbox #2614 in merry-alpaca).
- Of doors that went through five pictures in 0.6 seconds, "Doors don't need as many animation frames or they can be much faster"; then "Let's try binary and with a single intermediate frame"; of the vans, "That doesn't apply to sliding doors" and "They need to be faster too though"; of the two ways, "Police door a looks better" (inbox #2623 in merry-alpaca).
- "In both fire truck clips the driver disappears (from the seat) with a gap before they reappear standing" (inbox #2623 in merry-alpaca).
- Told that she could walk closer while a door opens, so that the vehicles have to stop with that in mind: "Vehicles with doors that open wouldn't stop for her" and "Stop close to get doesn't mean stop _for_ her" (inbox #2623 in merry-alpaca).
- Before that: "it works for the fire fighters because they are hidden by the car. for in front of the car let's try popping them in and out" and "in that case we need a good strategy for getting in and out of vehicles" (inbox #2329 in pebbly-otter).

**The rule**, one for all; the player said yes to it as it was told to them. Where the side they get out on is in view, the door opens first, the person is there in full size from one picture to the next, and the door shuts behind them; back in the same way. Where the vehicle hides that side, they come out from behind it and no door is seen. Nobody grows, shrinks or fades. Whoever is seen in a vehicle sits there behind the open door too, and the seat is empty in the same picture in which they stand outside; back in the other way round.

**Built.**
- `VehicleDoor` (`src/events/data/vehicle_door.gd`): which doors a vehicle has, which picture shows, when whoever goes through is outside, where they stand, and whether a side is in view. A door on hinges is shut or open. A sliding one takes 0.3 seconds in five pictures. `tests/test_vehicle_door.gd` holds the rule, each door to the length and width of its vehicle, and that every row that lets men out has a door, the escape's van among them. The game reads none of it until a vehicle is installed.
- The fire truck's two doors a side and the police car's front doors, which were painted on, are cut out of the finished models and turn on their front edges to 70 degrees, with the inside behind them; the two vans' side doors slide as their models have them, on both sides and a part of their way. A door is a patch laid over the shut vehicle and not the whole vehicle again. Evidence, pictures and what they cost: `docs/evidence/brisk-toad-the-doors-open-2026-12-22/`.
- The two men in front of the fire truck wear the helmet and the coat of those who stand outside. The truck's approved pictures have them in red caps and brown coats, which read as other people; what differs is only what one sees through the glass and the open door, as one patch a heading over the empty truck.

**Who lets somebody out**, read off the catalogue: `police_patrol` one man, `abduction` (the unmarked van) and the escape's own copy of it (`EventCatalogue.escape_van()`) one, `night_raid` (the riot van) two; and the fire truck its firefighters, once they are in the game. No other vehicle does: the army trucks drive by, and the workers of the repair van stand at their work from the start. One sees who sits in it only in the fire truck.

**When a vehicle stops does not change** (the assistant's reading of the player's words on stopping, open to their overturn). So she never gets less notice than today in time, and gets more: he is there 0.2 seconds after a door on hinges begins to open and 0.3 after a sliding one, and his own notice, the raised hand, starts only then. **In distance it can be less**: walking toward the door she is up to 18 px nearer by then, or 28 px at a sliding door, and running 34 or 50. Each install checks the fairness contract of the man who gets out (his least distance as he appears, what she can still do) with those pixels in it. If a case breaks it, it goes back to the player as a question, and the stop is not changed for it.

**Picks, open to the player's overturn.**
- The fire truck's doors are shut or open like the police car's, which is the one the player judged, since they asked for one rule.
- 0.2 seconds until somebody is out of a door on hinges, 0.3 for a sliding one, and 0.4 from their going until it shuts.
- An open leaf is a drawing and nothing solid: she, a walker or a car passes where it stands, about 17 px out from the fire truck and 13 from the police car.
- The riot van's two men come out one after the other, each in the middle of the opening, the second once the first has gone clear of it. Today both are there at once, 28 px apart, which at the open door would put each half beside it.
- Only the four headings along a street have doors. A vehicle that lets somebody out stands along its street; the diagonals are turns.
- On the far side of a vehicle he is out as long after as on the side in view, so the side makes no difference to her.
- He stands behind the leaf of a door on hinges, toward the rear, clear of it.
- In the firefighters' arrival only the driver's door opens. The man beside him gets out behind the truck in the same moment.

**Rejected.** Five pictures in 0.6 seconds for every door; a half open picture in between for those on hinges; the seat empty from the moment the door opens. The door on the far side drawn open: its leaf stood over the roof. Whole pictures of the vehicle for every step of a door, in place of patches.

**Not tried.** The game; a door's own share of the long shadow, which stays the shut vehicle's; a man bent in the doorway of the unmarked van, which the item names.
