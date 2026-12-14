# Slices cut from the model's heights, or a comparison on the graphics card, chosen by the count

This waits on the count of [where-height-draws-otherwise-than-the-feet.md](where-height-draws-otherwise-than-the-feet.md).

**What the player gets:** only if the count shows the rule is worth it, one of two ways of drawing it, chosen by what the count found:
- **Slices cut from the model's heights when a picture is made.** A modelled picture is cut into slices at heights, each drawn standing at its own feet and sorting on its own, as `DrawLayer.slice_feet()` already draws a thing longer than a tile. It costs little while playing, and gives the rule's answer where a slice is the unit.
- **A comparison on the graphics card, pixel by pixel**, with a depth value in each picture or beside it as metadata, as the player described. The web build's 2D renderer has no depth test for sprites, so this is a pass of its own on the card; its cost is measured on the web build, in frames and draw calls, before it is kept.

The two are shown on the same scenes as the count, and the entry's record keeps the one not taken with why.

**What is judged:** whether the picture is right in the places the count found, and whether the frame cost on the web build is one the game can pay. A second sorting rule beside the first for roofs and walls is not built before the player says so.

**Proposed, not asked for.** That one of the two is chosen by the count, and that the cost is measured on the web build and not only on the desktop one.
