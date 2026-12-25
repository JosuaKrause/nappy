# The escape's basement, with its steam and its animals

**Part of step 11 of the order, the whole escape** ([the-whole-escape.md](the-whole-escape.md) has what all its parts share).

**What the player gets:** the basement is a real one: brick walls, floor, debris, puddles, the rat, the grate and its steam, the mouse, the emergency exit. What the room does in play (where the doors, stairs, windows and lamps are, the ways through) stays.

**Modelled** (pull request #2780). In it a rat crosses before her where the game has the mouse, since a mouse is five pixels long at its true size: the builder's pick, open to the player's overturn. They said "maybe some mice" (the record M102, the finale's brief), so **the pick departs from their sentence**. **It goes into the game after** the two hallways of the entry azure-bison (pull request #2586), which wait for the pace she walks at (pull request #2615, the entry coral-rabbit).

## What the player said of it

The doors are always under her, and all lights are out: [the-whole-escape.md](the-whole-escape.md) has both of their sentences, and they hold for this room.

- 2026-09-09: "the main entrance of the building is barricaded so we need to go to the basement walk through the basement corridors to the service entrance. we can keep the events inside the house relatively minimal. maybe some mice." · "maybe some steam in the basement etc. once back on the street grid (emerging from the service exit on the side of the main building)." (the record M102, the finale's brief). Met on main; the model has the steam, and the mouse only by the pick above.
- 2026-09-10: "a gloomy floor for the basement and raw brick walls. a puddle tile." · "an emergency exit door (the service entrance)." (the record svg-completion-and-selective-rejection-retention). Met on main and in the model.
- 2026-09-10: "basement starts at the bottom (horizontal lines indicate a small stair leading down) top is the exit door" (PLAYTEST-55). Met on main, and stays.
- 2026-09-19: "the basement stairs are bad." (PLAYTEST-84), "basement stairs are just not stairs." (PLAYTEST-85), "can we just replace it with a full gray texture with dark gray lines every x pixels" (PLAYTEST-106). Replaced as to the look by "model them properly" (below); the modelled stair has to read as a stair at once.
- 2026-09-19: "how would steam move? it doesn't make sense. have multiple fixed locations with steam that fully block the path and have them turn off an on in different intervals so it becomes a timing puzzle." (PLAYTEST-85), "there are only two steams and they are not blocking in any way they should go in the narrow hallways" (PLAYTEST-94). Met on main; the modelled steam stays in its place and shuts the passage while it blows.
- 2026-09-20: "it can be gloomy in the hallways and basement" (PLAYTEST-119 17). Met on main and in the model.
- 2026-09-24: "Let's make it a vent" · "Floor grate" (the record `docs/decisions/2026-09-24-M100-the-basement-vent-is-a-floor-grate-there-between-blows.md`), in place of a pipe she would have walked through. Met on main; the modelled grate lies flat, is there between two blows too, and no pipe stands in her way.
- 2026-09-24: "splashing water (from the main break) or puffs of smoke (from the car crash) or steam (from the escape) should have (at least) a two frame animation to convey what they are better" (PLAYTEST-128 12). Met on main and in the model (48 pictures).
- 2026-10-17: "The steam should have a stronger impact." (inbox #741 in fluffy-kestrel), and 2026-10-18 "Well you gotta time the vents that's the whole point. You shouldn't get through without timing it" (inbox #765 in minty-lemur). Met on main in its numbers: "Also accept it how steam is I will mention it again if I notice anything" (inbox #765 in minty-lemur). **One has to see from the model when a grate blows and when it rests.**
- 2026-11-01: "close M100; file the visual defects as individual items." (inbox #931 in tiny-lark), one of which was the stains on the basement's floor drawn over her feet. Met on main (the record golden-dolphin-teal-swan: puddle, debris and rat lie on the floor's own layer). What lies on the modelled floor lies under her.
- 2026-12-23: "the hallway, stairs, lobby, and basement use models" · "no, I'm saying you should model them properly instead of relying on the pixel level instructions I gave before" (inbox #2736 in amber-marten). Met in the model (pull request #2780), open in the escape: a real room, and the earlier words on single pixels no longer bind how it looks.
- 2026-12-24, of the basement as a model: "this looks good" (inbox #2800 in brisk-alpaca). The model is approved.

**Rules of theirs that hold for it**, in the README of the entry [curly-walrus](README.md): every model, whoever stands, sits or works in one place.
