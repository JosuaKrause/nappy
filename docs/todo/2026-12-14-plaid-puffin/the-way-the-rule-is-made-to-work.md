# The height rule made to work: a shader first, or the pictures in a 3D scene, and layers only where it looks wrong

This waits on the count of [where-height-draws-otherwise-than-the-feet.md](where-height-draws-otherwise-than-the-feet.md).

**The player's words** (the playtest file is `docs/playtests/2026-12-14-fluffy-finch.md`), on cutting the pictures into slices, direct quote: "if we split every layer out as own graphic it will be even more expensive. browser should have shaders available, no? or we could render the 2d sprites in a 3d env and use positioning and depth values to do the draw order. if none of this works we could split into layers *only* if it causes visual problems otherwise and then group together height values that would behave mostly the same" (inbox #2257 in fluffy-finch).

**Read as:** an order of preference. First a shader in the browser, or the 2D pictures placed in a 3D scene where position and depth values give the draw order; only if neither works, pictures cut into layers, and only for the things that look wrong otherwise, with heights that would behave mostly the same put into one layer. A slice for every thing, or one for every height, is not wanted: each is a graphic of its own and costs more. (The assistant's reading, not the player's words.)

**What the player gets:** only if the count shows the rule is worth it, the rule drawn the first of these ways that works on the web build:
- **A shader**, with a depth value in each picture or beside it as metadata, as the player described the rule. A 2D shader in this engine cannot write depth or test against it (read in the repository, not run), so the heights are drawn into a picture of their own first and compared against it, a pass of its own on the graphics card.
- **The 2D pictures in a 3D scene**, the card comparing depth itself; an upright picture has the right depth at every pixel, and only a thing deep on the ground needs a depth picture. The web release's engine is built without 3D to save download size (the record breezy-tapir), so 3D would have to be put back; and sorting by depth lets things be drawn grouped by picture, which may make fewer draws than today (the record M124, the phone half). Both are to be measured.
- **Layers, only if neither works**, and only for what looks wrong, heights that behave alike in one layer, drawn as `DrawLayer.slice_feet()` already draws a thing longer than a tile. This costs little while playing, and gives the rule's answer where a layer is the unit.

The ways are shown on the same scenes as the count, the cost of each is measured on the web build in frames and draw calls before one is kept, and the entry's record keeps the ones not taken with why.

**What is judged:** whether the picture is right in the places the count found, and whether the frame cost on the web build is one the game can pay. A second sorting rule beside the first for roofs and walls is not built before the player says so.

**Proposed, not asked for.** That the first way that works is taken and the rest are tried only when it fails, and that the cost is measured on the web build and not only on the desktop one. The order of preference is the player's; reading it as an order in which each is tried is the filer's.
