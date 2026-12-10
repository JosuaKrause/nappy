# The sheet of every thought cloud, and the rows that declare none

**Claim.** Every cloud the game can raise is laid below at its real size through the real thought bubble, from art that exists: 70 clouds in three groups, then every row that declares no thought with the reason its catalogue row gives. `sheet.png` is the picture, `sheet.txt` the same list as text (each cloud's atlas regions, its sign, its words and its lesson).

**What it shows.** The picture and sign of each cloud are what `HintPictures` and `HintSigns` give, the words what `HintWords` says today (this item builds no new words: they are leafy-goose's), and the lesson line is the one in `docs/EVENTS.md`, "What each thought teaches". One cloud is laid for each case a row's declaration may raise: a thing to avoid has *keep away* and *not that way*, with *cross*, *between* and *fine, far* where it declares that answer; a harmless row has the one case it declares.

**Proof against pop-in.** The bubble is laid over an `AtlasLibrary` that holds only `ThoughtBubble.GROUPS` (the `crowd` page is no longer among them), and the probe fails if any cloud's picture is on a page the bubble does not hold: 0 problems, every cloud laid.

**Limits.** Composed on the CPU from the real bubble's recorded draw calls and the baked pages' pixels, at the camera's play zoom (2): it shows what is drawn and where, not the cloud's popping animation, the HUD's own font or the scene around it (the words are set in the engine's fallback font). A cloud whose picture needs new art is not on the sheet; none was found, and no art was drawn.

**Source and command.** Branch `game-olive-yak-row-thought`, the commit that adds this folder; one Godot, headless:

    tools/test.sh probes/olive_yak_thought_sheet.gd

Settings: zoom 2, four columns, the baked atlas pages as they stand.
