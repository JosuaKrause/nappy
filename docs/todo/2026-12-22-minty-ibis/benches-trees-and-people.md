# Benches, trees and people where they belong

**What the player gets:** benches stand on the edge of a path and face it, one of them at the playground, and in a park with something in the middle they face that first. Trees stand in groups or rows and leave the open lawn and the paths clear. People sit on the benches or stand where there is a reason to. Flower beds, bins and park lamps stand by the paths. In a park given one, a fountain, a statue or a round bed stands in the middle.

**What it is:** steps 5 to 8 of the rule in [plan.md](plan.md), section 1, as its P3, with what [plan-2.md](plan-2.md), section 1, adds: the beds, the bins, the lamps and the trees' new sizes. It stands what the park was given in its middle, the fountain, the statue or the round bed, with the first benches round it, facing it (plan-2, section 1, steps 2 and 7): this is where the fountain garden gets its fountain. The squirrels stand on the open lawn, and the day's dangers keep off the benches. The benches and who sits on them are drawn from `ParkKit` (`src/city/park_kit.gd`), whose pictures are in the game's art (the record dappled-gecko; the ground each view covers is in `art/illustrated/park-benches/places.json`), and the 30 px bench seen from the front goes. That is the player's "let’s also get vertical benches for North South paths" (inbox #2388 in jolly-otter). It takes over steps 19b (all but the gateposts), 19c, 19d and 19e of spotted-moose; the bins, the beds, the slide and the seesaw have the bodies those steps give them.

**Waits for:** the item before it. The pictures are in the game's art (`ParkThings`, `src/city/park_things.gd`).

**Constraints.** No day holds more trees than today's number at most, since trees hide events (PLAYTEST-58). No bench, bin or bed stands on a path or narrows one. A park's people keep the rules they have: no field, no noise, no part of the crowd.

**What is judged:** by the player, on sight: that a bench beside a path that runs up the screen reads as a bench facing it.

**Shown to the player:** a park captured from the game, with her in it.
