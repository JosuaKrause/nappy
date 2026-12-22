# brisk-toad — The doors of the vehicles open for whoever gets out in view · 2026-12-22

The vehicles of the item `the-vehicles-of-the-events.md` that let somebody out: the fire truck, the police car, the riot van and the unmarked van. Nothing is in the game.

**The player's words.** Direct quote: "In general when people exit from the cats do we open the doors or no? I remember we did that for the unmarked van but we don't do it for the fire truck. We should be consistent there" (inbox #2614), and of the first clip of the firefighters' arrival, direct quote: "It was different because all of them were existing at the back but now one is existing in the front" (inbox #2614). Before that: "it works for the fire fighters because they are hidden by the car. for in front of the car let's try popping them in and out" and "in that case we need a good strategy for getting in and out of vehicles" (inbox #2329 in pebbly-otter).

**Read as**, one rule for all (the assistant's reading): where the side they get out on is in view, the door opens first, the person is there in full size from one picture to the next, and the door shuts behind them; back in the same way. Where the vehicle hides that side, they come out from behind it and no door is seen. Nobody grows or shrinks.

**Built.**
- `VehicleDoor` (`src/events/data/vehicle_door.gd`): which doors a vehicle has, 0.6 seconds either way in five pictures, whether a side is in view, and where whoever got out stands. `tests/test_vehicle_door.gd` holds it, and that every row that lets men out has a door. The game reads none of it until a vehicle is installed.
- The fire truck's two doors a side and the police car's front doors, which were painted on, are cut out of the finished models and turn on their front edges to 70 degrees, with the inside behind them; the two vans' side doors slide as their models have them, on both sides and a part of their way. Evidence and pictures: `docs/evidence/brisk-toad-the-doors-open-2026-12-22/`.
- A door is a patch laid over the shut vehicle and not the whole vehicle again: `counted.json` there has the cost.

**Who lets somebody out**, read off the catalogue: `police_patrol` one man, `abduction` (the unmarked van) one, `night_raid` (the riot van) two; and the fire truck its firefighters, once they are in the game. No other vehicle does: the army trucks drive by, and the workers of the repair van stand at their work from the start.

**Picks, open to the player's overturn.**
- Only the four headings along a street have doors. A vehicle that lets somebody out stands along its street; the diagonals are turns.
- He is out 0.6 seconds after the vehicle stands, and his notice, the hand up, starts only then: she has 0.6 seconds more than today with the police car and both vans, and never less.
- On the far side of a vehicle he is out after the same 0.6 seconds, so the side makes no difference to her.
- A door on hinges opens to 70 degrees, and he stands behind its leaf, toward the rear, clear of it.
- In the firefighters' arrival only the driver's door opens. The man beside him gets out behind the truck in the same moment, 0.3 seconds later than before, so that nobody is out and still in his seat.

**Rejected.** The door on the far side drawn open: its leaf stood over the roof. Whole pictures of the vehicle for every step of a door, in place of patches.

**Not tried.** The game; a door's own share of the long shadow, which stays the shut vehicle's; a man bent in the doorway of the unmarked van, which the item names.
