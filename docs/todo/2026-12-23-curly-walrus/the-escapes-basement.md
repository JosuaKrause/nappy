# The escape's basement, with its steam and its animals

**Part of step 11 of the order, the whole escape** ([the-whole-escape.md](the-whole-escape.md) has what all its parts share).

**What the player gets:** the basement is a real one: brick walls, floor, debris, puddles, the rat, the grate and its steam, the mouse, the emergency exit. What the room does in play (where the doors, stairs, windows and lamps are, the ways through) stays.

**Modelled** (pull request #2780). In it a rat crosses before her where the game has the mouse, since a mouse is five pixels long at its true size: the builder's pick, open to the player's overturn. **It goes into the game after** the two hallways of the entry azure-bison (pull request #2586), which wait for the pace she walks at (pull request #2615, the entry coral-rabbit).

## What the player said of it

- 2026-09-10: "[the basement] basement starts at the bottom (horizontal lines indicate a small stair leading down) top is the exit door" (PLAYTEST-55). Met on main, and stays.
- 2026-09-19: "the basement stairs are bad." (PLAYTEST-84 2), "basement stairs are just not stairs. at the very least use the one tile upward facing stairs we had earlier." (PLAYTEST-85), "can we just replace it with a full gray texture with dark gray lines every x pixels" (PLAYTEST-106 1). Replaced as to the look by "model them properly" (below); the modelled stair has to read as a stair at once.
- 2026-09-19: "how would steam move? it doesn't make sense. have multiple fixed locations with steam that fully block the path and have them turn off an on in different intervals so it becomes a timing puzzle." (PLAYTEST-85), "there are only two steams and they are not blocking in any way they should go in the narrow hallways" (PLAYTEST-94 8). Met on main; the modelled steam stays in its place and shuts the passage while it blows.
- 2026-09-24: "splashing water (from the main break) or puffs of smoke (from the car crash) or steam (from the escape) should have (at least) a two frame animation to convey what they are better" (PLAYTEST-128 12). Met on main and in the model (48 pictures).
- 2026-10-17: "The steam should have a stronger impact." (inbox #741 in fluffy-kestrel). Met on main in its numbers: "Also accept it how steam is I will mention it again if I notice anything" (inbox #765 in minty-lemur).
- 2026-09-20: "it can be gloomy in the hallways and basement" (PLAYTEST-119 17). Met on main and in the model.
- 2026-12-23: "the hallway, stairs, lobby, and basement use models" · "no, I'm saying you should model them properly instead of relying on the pixel level instructions I gave before" (inbox #2736 in amber-marten). Met in the model (pull request #2780), open in the escape: a real room, and the earlier words on single pixels below no longer bind how it looks.

**Rules of theirs that hold for it:**

- Of whoever stands or sits, a small motion: "all of them should have some motion or animation. even if it's just a blink or something. it looks weird if there is no motion at all" (inbox #2418 in speckled-marmot).
- Of every model: "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten); "but yeah don't skimp on models we don't need to worry about complexity of the model since it's rendered anyway" (inbox #2277 in sandy-heron). It goes in once it is built, reviewed and green, with no yes waited for (inbox #2785 in velvet-sparrow), and is shown beside new models alone: "why do you keep adding small things?" (inbox #2752 in calm-gecko).
