priority: next

# rosy-dolphin — A trial of graphics modelled in Blender and rendered to the game's raster art · filed 2026-12-13

**The player's words** (inbox #2176 in bouncy-trout; the playtest file is `docs/playtests/2026-12-13-bouncy-trout.md`), direct quote: "Does blender work in Windows? I have an idea to improve graphics by using blender mcp to model everything and then rasterize from there". Asked whether a trial (one thing modelled, rendered and compared beside today's art) should wait until after the move to Windows, direct quote: "We can wait until after the move".

**Read as:** the player wants to see whether models built in Blender, driven by the assistant through a Blender MCP server (a bridge that lets an assistant build and render scenes in a running Blender), give better pictures than the ones drawn today. Their idea is to "model everything"; the trial of one thing first was the assistant's suggestion, which they answered only on when. The filer takes the move as done, since the work now runs on Windows through WSL, and so files the trial as ready to start.

**They offered it once before** (PLAYTEST-30, "Rendering pipeline and implementation"), direct quote: "maybe experiment with 3d models and an orthogonal projection? I leave that judgement to you. if you need extra tools, like blender. let me know". The graphics redesign of 2026-09-05 tried native 3D instead, since Blender was not on the machine then, and kept pictures rendered from models as the fallback worth measuring (`tools/decisions.sh graphics-redesign`).

**What it touches, if the trial is liked.** Pictures are drawn SVG-first today and a registered PNG can take an SVG's place in the bake (`docs/GRAPHICS.md`, **illustrated-png**). Two standing rules of the player's bear on a wider use and neither is changed by this entry: the pelican cyclist is never converted to a PNG (minty-hedgehog #437), and an SVG is converted only once the player finds a use for a PNG. The words behind the second, of 2026-11-01, direct quote: "we're not converting anything to png for now -- we can close this until I find a use case for conversion. but for now the graphics are good enough" (inbox #927 in tiny-lark). **Read as:** the Blender idea, which is later, may be such a use case; whether it is, is the player's to say once they have seen the trial. A trial converts nothing: its pictures are shown beside today's and none is installed in the game.

**Items.** [one-thing-modelled-and-rendered.md](one-thing-modelled-and-rendered.md).

**Proposed, not asked for:** the band `next`; that the trial is one thing; which thing it is (in the item); and that the entry holds the trial only, so what comes after it is filed from what the player says about the pictures.
