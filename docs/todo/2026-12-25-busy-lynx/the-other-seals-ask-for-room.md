# The other seals ask for room

**A finding of the assistant's**, open to the player's overturn.

**What the player gets:** a burnt-out car or a barricade that shuts a street stands clear of the trees' pits and of the region's wall.

**What happens:** a seal that shuts a whole street can lie over a tree's pit or share ground with a body of the region's wall, since only its middle's line of tiles is asked about trees (`SealPlanner._stands_in_something()` asks no hard seal's bodies for room, except on the power station's door street). Counted over 98 days, of 23198 seal bodies: burnt-out cars 22 over a pit and 3 in the wall, barricades 4 and 1. A fallen house front asks for all of it already (`SealPlanner._a_fall_on()`).

**What it is:** the check pull request #2840 makes for the water main, that a picture's place has to have room for it, else the street takes another picture of the day and none where none has a place, is given to these two rows. A place is checked before it is accepted, never moved afterwards. The question asked of a body is `SealPlanner._has_no_room_for()`: a street tree or its pit, a fixture's foot, a body that already stands there such as the region wall's, or a house to lean on that is missing.

**Checks:** over the same days, no seal body of these rows lies over a pit or in the wall, or it is said which are left and why; as many streets are shut as before; the recorded day of `test_observers`, with every difference explained. **city** and **events** govern the files.
