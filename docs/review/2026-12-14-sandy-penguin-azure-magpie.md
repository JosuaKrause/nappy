# sandy-penguin — Do the houses look right, and is the ground floor right with its posters? · 2026-12-22

Every house, shop and public building wears the new fronts: doors she fits through, shops with a door and a window, one to three floors, bars before the windows down on the street. The house that burns on day 3 burns out of these windows.

Each run below starts her at the thing it is about. One word about one thing is enough.

**Are the walls at alleys right, bare bricks down on the ground, and windows over it?** You said that alleyways would not have doors or windows. So a wall that faces an alley or the passage into a courtyard has neither on its ground floor. Two things are my picks: a higher house keeps plain windows and fire escapes over the alley, and the walls inside a courtyard keep their doors and windows.

- `tools/run.sh --seed 1 --day 2 --spawn alley --no-save`: the wall right behind her.
- `tools/run.sh --seed 4242 --day 2 --spawn landmark --no-save`: a house with windows over an alley, in the second block straight up from her, reached by the street on her right.

![A wall at an alley, before and now, enlarged](../evidence/sandy-penguin-the-houses-in-the-game-2026-12-22/wall-at-an-alley-before-and-now.png)

![Windows and a fire escape over an alley](../evidence/sandy-penguin-the-houses-in-the-game-2026-12-22/windows-over-an-alley.png)

**Do the rooms behind the windows and the cages sit right?** Kitchens stand mostly over kitchens and bathrooms over bathrooms, bedrooms and living rooms more loosely, and a room keeps its window when its light goes. A cooling machine down on the street is behind a box of bars, a black mesh or bulging bars, one kind to a house. Two things are my picks: tall windows with balconies stand two by two now, for one room, and a house of four windows or more has two homes on a floor, one the other way round.

- `tools/run.sh --seed 4242 --day 2 --no-save`: any street she walks.

![One house, its rooms by day and at dusk](../evidence/sandy-penguin-the-houses-in-the-game-2026-12-22/one-house-and-its-rooms-by-day-and-at-dusk.png)

![The three cages](../evidence/sandy-penguin-the-houses-in-the-game-2026-12-22/three-cages.png)

**Do the posters sit right?** Every window on a street stays and they hang in one row, one to a gap, between the windows, on shops, and on boarded windows and doors.

- `tools/run.sh --seed 555 --day 13 --spawn signal --no-save`: two boarded shops and a boarded house door with their posters, right behind her.
- `tools/run.sh --seed 4 --day 14 --spawn arterial --no-save`: a boarded window with its poster beside a window with bars, down on the street to the lower left of her.

The same streets early and late in the story:

![Two streets on day 2](../evidence/sandy-penguin-the-houses-in-the-game-2026-12-22/street-of-seed-4242-on-day-2-with-rooms.png)

![The same streets on day 13](../evidence/sandy-penguin-the-houses-in-the-game-2026-12-22/street-of-seed-4242-on-day-13-with-rooms.png)

**Is the carved piece over the entrance of a public building right?** It stands on the first floor, over the entrance's gable, one of three kinds.

- `tools/run.sh --seed 4 --day 2 --spawn arterial --no-save`: an eagle, on the house to the lower left of her.

![A street with a public building](../evidence/sandy-penguin-the-houses-in-the-game-2026-12-22/street-with-a-public-building.png)

**Does the smoke come out of the windows now?** On the left as it was, on the right as it is, on a house of one floor, one with fire escapes and a public building.

- `tools/run.sh --seed 4242 --day 3 --no-save`: walk on from her door; the fire breaks out on the way she takes, so no start can stand her before it.

![Day 3's fire, the smoke before and now](../evidence/sandy-penguin-the-houses-in-the-game-2026-12-22/smoke-from-the-windows-before-and-now.png)

**Does anything on the houses look wrong at dusk or with the power out?**

- `tools/run.sh --seed 4 --day 2 --spawn arterial --day-length 12 --no-save`: take a step, and dusk comes within twelve seconds.
- `tools/run.sh --seed 4 --day 14 --spawn arterial --blackout --no-save`: the last night with every light out.

![Dusk and the blackout](../evidence/sandy-penguin-the-houses-in-the-game-2026-12-22/dusk-and-blackout.png)

Still to come on these fronts: what moves in the rooms, machines that go through the wall, heads and eagles at the top of the public buildings and stone below with brick above. The escape on the last night still has the hallways of a taller building.
