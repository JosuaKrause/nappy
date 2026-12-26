# The barricade of the last days and of the escape

**Part of step 11 of the order, the whole escape** ([the-whole-escape.md](the-whole-escape.md) has what all its parts share).

**What the player gets:** the barricade, the pile that shuts a street on the last days and in the escape, is rendered from a model.

**Modelled** (pull request #2781), and they approve its look (below); **left is putting it into the game.** The model is what people carried out of their homes, with no sandbags and no wire, so that it is not taken for the army's or the police's roadblock (the builder's pick, open to the player's overturn).

**Putting it into the game waits for the game in Rust** (sandy-bunny, the whole game moves to Rust): pull request #2781 stays open and is brought up to date after the switch.

## What the player said of it

- 2026-10-17: "roadblocks currently are impossible to get past. one sidewalk must be open if they're en-route. the escape's street should not have fully blocking events like in the normal game." (inbox #747 in woolly-penguin). Met on main (the record grassy-dolphin-2), and **it limits the model**: the pile that shuts a street from wall to wall stands only on a street the escape seals, never on one a way out runs along, and it must not grow past its street into the next.
- 2026-10-18: "also the barrier itself *still* causes excitement." · "No cost at all, ever" (inbox #788 in minty-lemur). Met on main: a barrier costs nothing by itself.
- 2026-11-07, of the barricade day 13's column of trucks left behind: "the column barricade is also non blocking so none of the blocking rules apply anyway." (inbox #1177 in gray-dolphin). Replaced by "if you place it in the middle of the street it is blocking. The gaps are at either end not contiguous so they don't read as opening." (inbox #1182 in gray-dolphin), and that barricade is gone: "I don't think we need the column to add the barricade?" · "yes remove them" (inbox #1183 in gentle-owl). What is said of the gaps holds for the model: two narrow gaps at its ends do not read as a way.
- 2026-11-09: "also there shouldn't be any barricades on the main road ever." (inbox #1186 in gentle-owl), "(this doesn't apply to escape)" (inbox #1186 in gentle-owl) said of the main road's open way. Met on main, and stays.
- 2026-12-24, of the model, which the page calls "Barricade": "The object barrier needs some work." · "It's too sparse and eg the chair is standing upside down without falling over?" (inbox #2800 in brisk-alpaca). Met in the model, as a dense heap that lies as it would (commit 82ffd7de7), which they approve below. **Open** until it is in the game.
- 2026-12-25: "Barricade, old and new -- new looks good" (inbox #2813 in spotted-otter), of the dense heap beside the sparse one before it, on the page. An approval; **open** until it is in the game.

**Rules of theirs that hold for it**, in the README of the entry [curly-walrus](README.md): every model, whatever stands on a sidewalk, what shuts a whole street.
