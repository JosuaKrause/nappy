# The crane that shuts a street

**Part of step 4 of the order, what shuts a whole street.**

**What the player gets:** the crane that shuts a street, between its barriers, is rendered from a model.

**Modelled and approved** (pull request #2765 at commit 995912eb8), the swing they asked for included; **left is putting it into the game.** It does not wait for the player's yes (inbox #2785 in velvet-sparrow): it goes in as built, on the pick, and what is not answered stays a question on the page (#2231).

**Planned in** the kit of the entry sandy-penguin, and built there.

**For putting it into the game.** Read off the pictures, in pixels along the street, where a body across the street is 48 today; the README of the evidence folder has the rest.
- **Crane:** 241 along the street, wall to wall, between the barriers. It is a row of `StreetFilling`, the table of what fills a whole street, drawn by `StreetFillingSprite` as the barriers are.

**The modelled crane replaces a pick.** The crane in the game is tall enough to show from the next street north (the record `docs/decisions/2026-10-03-cozy-raven-tawny-chipmunk.md`, proposed and not asked for), and the review item `docs/review/2026-10-03-cozy-raven-curly-osprey.md` asks the player whether that tower tells them from there that the street beyond is shut. The modelled one is lower and is not seen from there (the builder's pick, open to the player's overturn; they have not answered the question about it). The pull request that puts it in takes that question out of the review item, whose other questions stay, and its record names the pick it replaces.

## What the player said of it

- 2026-10-03: "red construction crane blocking the whole street" (inbox #450 in minty-hedgehog). Met with the old drawing: red, and it shuts the whole street. The model keeps both.
- 2026-09-23, of the poles of the street's barriers: "the top construction pole is drawn above the barried when it should be behind" (PLAYTEST-124 21). It holds for the crane between its barriers.
- 2026-10-05: "also static things like trees and main water breaks will count as seen but never influenced?" (inbox #577 in feathery-lynx), of the counter of what a player meets. Met on main: a thing that shuts a street makes no noise.
- 2026-12-24, of the model: "looks good" (inbox #2800 in brisk-alpaca). The model is approved.
- 2026-12-24: "Have the water tower swing a bit or something like that" (inbox #2800 in brisk-alpaca). Built and approved in the model (below); **open** until it is in the game. Read as (the assistant's reading): the water tank on the crane's hook swings.
- 2026-12-25, of the clip of the swinging tank (commit 8dfd4f608, pull request #2765): "this can go in." (inbox #2824 in bouncy-bunny). An approval of the model as it swings there; open until it is in the game.
- 2026-12-25, of the same clip: "but we could also make the movement even more subtle and remove the rope to the ground." · "rope actually makes logical sense but here it is a bit of a distraction and has a bend in the middle." · "the movement feels like strong wind right now." · "but both points are not a high priority" · "only do them if it's quick to do" (inbox #2824 in bouncy-bunny). Both are built (commit 995912eb8, pull request #2765): the tank swings half as far and the line to the sidewalk is gone. **Open** until it is in the game.
- 2026-12-25, of the new clip with half the swing and no line (commit 995912eb8, pull request #2765): "New: the crane swings its water tank -- looks good" (inbox #2824 in bouncy-bunny). An approval of the swing as it is now; **open** until it is in the game.

**Rules of theirs that hold for it**, in the README of the entry [curly-walrus](README.md): every model, whatever stands on a sidewalk, what shuts a whole street.
