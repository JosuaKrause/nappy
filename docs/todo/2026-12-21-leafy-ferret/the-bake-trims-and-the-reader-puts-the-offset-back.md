# The bake trims, and the reader puts the offset back

**What the player gets:** nothing to see. The same pictures take less memory, most of all on a phone, so more walks can have 32 of them.

**What it is:** `tools/bake_atlases.gd` lays only the part of a picture that is not empty on its sheet and writes down where that part lies on the picture's canvas and how large the canvas is. `src/visuals/atlas_library.gd` hands the picture out so that its size, its anchor, its mirroring and its place in the draw order are those of the whole canvas, and no caller knows of the cut. For every sheet, the shadows' among them.

**To look at first:** the engine's `AtlasTexture` has a margin for this; whether every way the game draws a region honors it (a rectangle drawn straight from the sheet, a mirrored one, a shader that reads the region) decides how the offset is handed out. A picture that is tiled or repeats must not be cut.

**The check:** every picture read back through the library equals its source pixel for pixel; captures of a street, a chase and the escape are the same before and after; the memory and the download of each sheet before and after stand in the pull request.
