# busy-koala — Taxis among the traffic's cars · 2026-12-14


The item "A yellow taxi, modelled as one of the crowd's cars, is shown for a yes or no" of the entry busy-koala, finished: the taxi is in the game. The other item, the muted wheels on the police car, stays open.

**The player's words**, direct quote, of the taxi shown on the page of the new models (pull request #2323): "yes, also let's add the taxes and have them randomly spawn in from the car spawner" (the inbox note, GitHub issue #2334, not yet filed into a playtest). "Taxes" is read as "taxis", the yellow taxi as shown is a yes, and a taxi comes in at random wherever a car does. How many and whether the sign dims at dusk are not answered, so the picks stand: one car in ten, and a sign that dims with the city.

**Built.**
- Ten pictures, the taxi's white body and its trim in the five views, `art/illustrated/crowd-taxi/`: the files the model's script renders with its plain kind (`docs/evidence/busy-koala-blender-taxi-2026-12-14/taxi.py`), copied by `docs/evidence/taxis-in-the-traffic-2026-12-14/install.py`. A direct PNG family on the crowd's atlas page, since the crowd car's SVGs have no sign to be a canvas for it. Its wheels and its long shadows are the crowd car's own, as that evidence found they could be: nothing else is drawn for it.
- `CarLook.dress()` reads the state of the agent's random numbers once the paint is rolled, which `CrowdAgent._dress()` hands every look, and one state in `CarLook.TAXI_ONE_IN` (10) is a taxi. It never draws from the generator, and the paint is rolled all the same, so every other car of a seed keeps its place, speed and paint: 600 placements before and after differ in the paint of the 64 taxis and in nothing else. `AgentLook.paint()` hands the yellow (`Palette.TAXI_PAINT`, `e3a21c`) over the rolled paint, and the body is tinted with it as the six are.
- The pictures are the crowd car's table's twin (`TAXI_BODY_BY_VIEW`, `TAXI_TRIM_BY_VIEW`) and `draw_body()` chooses between them by what the car was dressed as.
- Tests in `tests/test_car_views.gd`: the share is the constant's within four standard deviations of 400 placements and every other car wears one of the six paints; a taxi draws only the taxi's pictures, through the diagonals of a turn, on the crowd car's wheels, and a car that is not draws only the crowd car's; and a taxi and a car that is not are what they were after the traffic recycles them. The probe `tests/probes/taxis_same_crowd.gd` prints the placements the two runs compare.
- The crowd's page goes from 508 by 534 to 430 by 689 pixels (198 to 208 members), 97 KiB more in memory.

**Choices where the words were silent.**
- *A recycled car keeps what it wears*: the traffic brings a car back in at the field's edge without dressing it, as a car keeps its paint, so the street's taxis are the day's (a car is a taxi for the day, and a day has about one in ten). Dressing again on recycle would move the paint of cars, which the brief ruled out for a seed.
- *The constant is in `CarLook`*, since only that file reads it (`balance`, where a number lives); a taxi moves nothing of how a street is driven, so `docs/COSTS.md` is unchanged.
- *The state's high bits are mixed (`hash(state >> 16)`) before they are counted in tens*, because the low bits of a congruential generator repeat in a short period.

**Where else a crowd car is drawn.** Only the live crowd draws its cars: the streets of a day, the pan under the title and the opening shot, a car that has been struck and stands, and a scene recipe's cars. A taxi can show in each and looks as the pictures do. The hints and thoughts draw glyphs, the finale has no crowd, the crash closure's two cars are SVG cars that no taxi is among, and the run log names a car by its kind. Nothing is kept out.

**Not measured.** How often a walk meets a taxi, and whether one in ten is too many or too few; the taxi in the blackout and at dusk in acts II and III. The review item busy-koala holds the two judgments in play: the number and the dimmed sign at dusk.
