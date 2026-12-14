# rosy-dolphin — One car modelled in Blender and shown beside today's · 2026-12-13

The whole entry "A trial of graphics modelled in Blender and rendered to the game's raster art" (inbox #2176 in bouncy-trout). The player's idea is to "model everything and then rasterize from there"; the entry asked for one thing first, so that they can say whether the look is worth taking further. That question is the review item rosy-dolphin's, and what comes after the trial is filed from their answer.

**Built.** A script models one whole parked car and renders the five views the game draws of a crowd car, through one orthographic camera looking 40 degrees down, with only the car's heading turning; a second script reduces the renders to the game's size and sets them beside today's car in all eight directions, on the same street beside the same neighbors. The scripts, the scene file, the renders at both sizes, the sheet and the settings are in `docs/evidence/rosy-dolphin-blender-car-2026-12-13/`, whose README gives the commands that make the pictures again. Nothing is in the game, under `art/` or on an atlas page.

**What it showed.**
- Today's five drawings are not one car seen from one place: the side is seen from level, the front and back from steeply above, the diagonals from about 30 degrees, and the diagonal car is smaller than the side and front together say it should be. One model cannot match all five, and the trial did not try to.
- Better in the render, in the builder's opinion: the diagonals, which read as one solid car, and the car keeping its size and its parts as it turns. Worse: the side view, where the roof takes the upper half and the doors shrink, and thin details, which fall between pixels where a hand-drawn line sits on them.
- A view renders in under a second, so the cost of a wider use is the modelling and not the rendering.

**The picks, each open to the player's overturn.**
- **Blender driven by a script with no window, and no Blender MCP server.** The player named the server; it is somebody else's code that runs Python inside Blender, and the script gives the same model and the same pictures with nothing to install. Which to use from here on is asked on the board.
- **A parked car**, since its shape is the hardest to keep the same between hand-drawn directions. The plainer alternative was a thing with one picture, a bench or a hydrant, which shows less.
- **One camera for every view.** The plainer alternative is a lower camera for the side view alone, which would bring its doors and windows back while the car's height changed as it turned; the player's words allow models that only look right in the game ("some games use warped/tilted models that look correct only from one single perspective for this purpose", PLAYTEST-30).

**What a wider use would owe.** The body, the trim and the wheels rendered apart, since the game tints the body alone in one of six paints and lifts it and the trim over wheels that stay on the ground. And the player's word on two standing rules the trial left alone: an SVG is converted to a PNG only once they find a use for it (inbox #927 in tiny-lark), and the pelican cyclist never is (minty-hedgehog #437).
