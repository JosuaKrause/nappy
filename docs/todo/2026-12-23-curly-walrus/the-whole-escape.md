# The whole escape

**Step 11 of the order, a step of its own at the player's word**: "I think you forgot the whole escape in your list of things to model" (inbox #2736 in amber-marten).

**What the player gets:** everything the escape shows is modelled.

- **The parent carrying the baby**, mother and father, from the front, the back, the side and both diagonals.
- **Hallways and lobby:** walls, the windows and their flash, floor, wall lamps, chandelier, dead elevator, apartment doors and doorways, the entrance door with its barricade, the fallen ceiling.
- **Stairwell:** stairs, landings, doors, the shaft's wall, and the fire.
- **Basement:** brick walls, floor, debris, puddles, the rat, the grate and its steam, the mouse, the emergency exit.
- **Outside:** the craters, the barricades, the collapsed houses, the tunnel and the bridge, with the gunmen of day 13.

**Their words on the rooms**, direct quote: "the hallway, stairs, lobby, and basement use models", and asked what that meant, "no, I'm saying you should model them properly instead of relying on the pixel level instructions I gave before" (inbox #2736 in amber-marten). **Read as** (the assistant's reading): they are modelled as real rooms and stairs. The earlier instructions on single pixels of the drawings, the stairs' above all, no longer bind how they look. What the rooms do in play (where the doors, stairs, windows and lamps are, the ways through, the two hallways of the entry azure-bison) is not touched by these words and stays.

**Planned in part:** the parent carrying the baby is the entry golden-magpie's, and its sixteen ways of turning the entry bouncy-lark's; both are built there. The fallen house front comes with step 4.

**The lobby's model exists**: `lobby.py` in `docs/evidence/her-lobby-behind-the-door-2026-12-23/`, the whole room with this item's layout, true to her size, seen today through her street door alone (the record `docs/decisions/2026-12-23-curly-walrus.md`). `room.py` beside it renders it as the escape looks into it. **Its floor is not the one the escape draws today**: square tiles of gray stone with a dark green runner, where `art/interior/hallway_floor.svg` is bare stone in staggered courses with no runner. That is the assistant's pick, open to the player's overturn: the escape takes the model's floor over with this step, so that the lobby behind her door and the lobby she flees through are one room. This step takes the model over and adds the night, the barricade, the flash in the windows and the notice on the dead elevator.

**The hallways' and the stairwell's model exists**, shown and not installed: `inside.py`, `hallway.py`, `stairwell.py` and `render.py` in `docs/evidence/curly-walrus-escape-hallways-and-stairwell-2026-12-24/`, on the lobby's walls, stone floor, runner, lamps and light, with the plan of the entry azure-bison. The pictures as the game would hold them are in its folder `held`, and its README has the table of sizes and offsets. **What the install takes:**
- **Whole rooms, no tiles.** One picture for the lower hallway and one for hers with the ceiling down, each once dark and once in the window flash; one for the stairwell, the same for both, in the red light. They take the place of the ground tiles, the walls, the windows, the lamps, the elevator, the thresholds, the rubble, the stairs, the stairwells' doors and the shaft's backdrop in those parts. The lobby and the basement keep theirs until they are modelled.
- **What is drawn over her** is a picture of its own on the canvas of its room: the chandelier, and the stairwell's rails toward the eye. Everything else is under her.
- **The light.** The building's color stays laid over everything (`InteriorScene._lighting_at()`); a flash changes the room's picture and that color together. The hallways' color `Palette.ESCAPE_GLOOM` becomes lighter, from (0.46, 0.48, 0.62) to (0.70, 0.72, 0.86), or she is hard to see on a phone: a proposal, open to the player's overturn.
- **What does not move:** the doors, the flights, the landings, the windows', the lamps' and the elevator's columns, where she can walk. The walls are higher than today's, since a door is as high as the street doors beside her, and the pictures reach further up over ground nobody walks.
- **The lobby** takes the same height of doors, windows and wall when it is taken over, or its elevator is smaller than the one upstairs.
- **She** carries the baby here. The figure in the pictures is a stand-in on her own model (`carrying.py`); how she carries is the entry golden-magpie's.

**In no other entry:** everything else above. It needs one kit for the house from inside and one for outside, and the parent on the modelled parents' bodies, so it is three pull requests or more.

**Not decided:** an explosion has no picture in the street, only in its badge at the edge of the screen. Whether it gets one to see is a new thing, which the player's words do not ask for.

**Their words on the lobby as seen through her street door** (`docs/playtests/2026-12-24-spry-hedgehog.md`), direct quotes, of the clips of her coming out and then of the first pictures of the lobby there:
- "so the entrance the player is walking out of doesn't make sense. what model is used for the lobby? (we could actually just use the real escape lobby)." (inbox #2763 in spry-hedgehog).
- "the perspective doesn't match at all. she is walking on the background wall" (inbox #2763 in spry-hedgehog).

**Read as** (the assistant's reading): one sees her building's lobby through the door, the one the escape has, in a perspective in which she stands on its floor. One model of the lobby serves the door and this step. The door shows it, by the game's own camera, so she walks out on its floor.
