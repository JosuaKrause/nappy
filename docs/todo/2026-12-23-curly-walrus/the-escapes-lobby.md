# The escape's lobby

**Part of step 11 of the order, the whole escape** ([the-whole-escape.md](the-whole-escape.md) has what all its parts share).

**What the player gets:** the lobby she flees through is a real room, the one one sees through her street door: walls, the windows and their flash, floor, wall lamps, chandelier, dead elevator, the entrance door with its barricade. What the room does in play (where the doors, stairs, windows and lamps are, the ways through) stays.

**The lobby's model exists**: `lobby.py` in `docs/evidence/her-lobby-behind-the-door-2026-12-23/`, the whole room with this item's layout, true to her size, seen today through her street door alone (the record `docs/decisions/2026-12-23-curly-walrus.md`). `room.py` beside it renders it as the escape looks into it. **Its floor is not the one the escape draws today**: square tiles of gray stone with a dark green runner, where `art/interior/hallway_floor.svg` is bare stone in staggered courses with no runner. That is the assistant's pick and goes the other way round than the player's own proposal ("we could actually just use the real escape lobby", below), open to their overturn: the escape takes the model's floor over with this step, so that the lobby behind her door and the lobby she flees through are one room. This step takes the model over and adds the night, the barricade, the flash in the windows and the notice on the dead elevator.

**It goes into the game after** the two hallways of the entry azure-bison (pull request #2586), which wait for the pace she walks at (pull request #2615, the entry coral-rabbit).

**Read as** (the assistant's reading): one sees her building's lobby through the door, the one the escape has, in a perspective in which she stands on its floor. One model of the lobby serves the door and this step. The door shows it, by the game's own camera, so she walks out on its floor.

## What the player said of it

The doors are always under her, and all lights are out: [the-whole-escape.md](the-whole-escape.md) has both of their sentences, and they hold for this room.

- 2026-09-10: "left and right notches at the bottom are the doors to the stairway notch in the middle leads to basement." · "the lobby would need to be as wide as the hallway" (PLAYTEST-55). Met on main, and stays: where the doors are and how wide the room is are play.
- 2026-09-09 and 10: "the main entrance of the building is barricaded" (the record M102, the finale's brief), "we need a main entrance door and thrown together furniture that blocks it." · "maybe chandeliers for lightning inside the building." (the record svg-completion-and-selective-rejection-retention). Met on main; **open in the model**, whose barricade this step adds: it is furniture, thrown together and not built, with the door to be seen behind it.
- 2026-12-03: "the lamp in escape is only in front of her if she's at the top of the room" · "should always be on top of her" (inbox #1970 in woolly-gecko), narrowed by "the hanging chandelier should always be in front of her since it is hanging from the ceiling. obviously that doesn't apply to the wall lamps" (inbox #1980 in woolly-gecko). Met on main; the model's chandelier is drawn over her wherever she stands, the wall lamps are not.
- 2026-12-23: "the hallway, stairs, lobby, and basement use models" · "no, I'm saying you should model them properly instead of relying on the pixel level instructions I gave before" (inbox #2736 in amber-marten). Met in the model, open in the escape: a real room, and the earlier words on single pixels no longer bind how it looks.
- 2026-12-24: "so the entrance the player is walking out of doesn't make sense. what model is used for the lobby? (we could actually just use the real escape lobby)." (inbox #2763 in spry-hedgehog). **Open until both are one room.** Her street door shows a lobby of its own, whose floor is not the one the escape draws. They said to take the escape's lobby for the door; **the pick departs from their sentence**, open to their overturn: the escape takes the door's modelled room over, floor and all, since that room is the modelled one.
- 2026-12-24: "New: the lobby of your building, behind your door -- the perspective doesn't match at all. she is walking on the background wall" (inbox #2763 in spry-hedgehog). Met at her street door; in the escape she stands on its floor too.
- 2026-12-24, of the way out through the lobby behind her street door, on its floor: "rug looks good" (inbox #2800 in brisk-alpaca). The rug is approved; nothing is said against the rest.

**Rules of theirs that hold for it**, in the README of the entry [curly-walrus](README.md): every model.
