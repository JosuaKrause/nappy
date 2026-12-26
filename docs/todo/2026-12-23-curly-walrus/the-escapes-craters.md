# The craters in the streets, and the explosions that make them

**Part of step 11 of the order, the whole escape** ([the-whole-escape.md](the-whole-escape.md) has what all its parts share).

**What the player gets:** the craters in the escape's streets are rendered from a model.

**Modelled** (pull request #2781), and they approve its look (below); **left is putting it into the game.** The craters that shut a street have run into each other, one row in place of four or five separate holes, and none smokes (the builder's picks, open to the player's overturn). That row shuts its street from wall to wall, so it lies only on the streets the escape seals and never on a way out (inbox #747 in woolly-penguin, below).

**Putting it into the game waits for the game in Rust** (sandy-bunny, the whole game moves to Rust): pull request #2781 stays open and is brought up to date after the switch.

## What the player said of it

- 2026-09-09: "also add graphics for impact craters of various sizes 1x1 2x2 and 3x3 tiles" (PLAYTEST-50 5). Met with the old drawings, of which the largest stands nowhere; the models need the three sizes, or say which take their place.
- 2026-10-17: "one sidewalk must be open if they're en-route. the escape's street should not have fully blocking events like in the normal game." (inbox #747 in woolly-penguin). Met on main, and **it says where the row of craters may lie**: only across a street the escape seals. On a street a way out runs along an explosion leaves the one-lane crater, and a sidewalk stays open.
- 2026-10-18: "craters must already be there when the player walks towards them (right now they appear out of nowhere) -- an explosion is accompanied with a bright screen flash (matching the flashes from the apartment escape). don't make them too short to not be dangerous for viewers." (inbox #785 in minty-lemur). Met on main, and stays.
- 2026-10-18: "explosions have to happen off-screen with a warning sign showing the explosion as mushroom or whatever indicates an explosion" (inbox #785 in minty-lemur), and "btw I like the explosion badge design" (inbox #1026 in brisk-ferret). Met. **It answers whether an explosion needs a picture in the street: it does not**, since she never sees one go off.
- 2026-10-18: "also have some random screen flashes as well indicating further away bombs. and for the closeby explosion have the screen shake a little" (inbox #785 in minty-lemur). Met on main, and stays.
- 2026-12-24: "the craters are too deep (or to frame it better the walls of the Crater wouldn't be vertical)" (inbox #2800 in brisk-alpaca). Met in the model, as bowls a quarter as deep as wide (commit 82ffd7de7), which they approve below. **Open** until it is in the game.
- 2026-12-25: "Craters, old and new -- new looks good" (inbox #2813 in spotted-otter), of the bowls beside the craters before them, on the page. An approval; **open** until it is in the game.

**Rules of theirs that hold for it**, in the README of the entry [curly-walrus](README.md): every model.
