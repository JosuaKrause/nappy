# Playtest teal-ferret — Sixteen ways for her and the stroller, and lighter picture sheets

2026-12-20. Said in the orchestrating session's chat, captured as inbox #2485; the quote blocks are the player's words, in the order they were said. The agent's side of each exchange (the pick, the measurement, the reading of an article) is under each answer in the assistant's own marks. The Factorio posts the player points to (Friday Facts #264, #281, #146 and #194) are context the notes below read for the orchestrator, not the player's words and not something the entries depend on; the pictures and the sheets named are the ones in `docs/GRAPHICS.md` and `assets/atlases/membership.json`.

## #2485

1. **The note.**

   > so, before the new graphics the player+stroller sort of indicated the precise heading. now, it is just one of 8 discrete directions. it kind of makes sense since now the hands actually connect precisely. how can we make it less jumpy, though? should we add more directions for the player only (not everything needs this treatment)?

2. **Read as:** (the assistant's interpretation, not the player's words)

   What is built (read in the code): her facing turns continuously (`Stroller.FACING_TURN_SPEED`, 12 radians a second), and the picture shown is one of eight, chosen by `EightDirection` (45° sectors, a 5° hold at each boundary so float noise cannot flicker it). The parent and the stroller are one picture per way, rendered from their models, so the hands meet the bar exactly in each (`PushingFigure`). The orchestrator's pick, which the player can overrule: sixteen ways for her and the stroller only, rendered from the same models, so a turn of 90° passes through three pictures in place of one and a walk at an angle between two keys picks the nearer of sixteen; the crowd keeps eight. Blending two pictures while she turns is not picked: two pictures of the hands at different places would show doubled.

3. **Context** (the assistant's):

   Said in answer to the assistant's pick, which read: "Sixteen directions for her and the stroller only. They're made from the same models, so the hands still meet the bar in every picture. A 90° turn then steps through three in-between pictures instead of one, and walking at an angle comes within 11° of the true heading instead of 22°. People in the crowd keep eight." and "Rejected: blending two pictures during a turn. Her hands sit in different places in each picture, so you'd see two sets of hands." and "The cost is twice as many pictures of her and the stroller: walking, running and standing, for both the mother and the father."

4. **The player's words.**

   > sgtm

5. **Context** (the assistant's):

   Said after the assistant's line: "The cost is twice as many pictures of her and the stroller: walking, running and standing, for both the mother and the father. Those are a small part of what's held in memory."

6. **The player's words.**

   > well no father picture needs to be held if the mother is playing

7. **Note** (the assistant's):

   Already so in the code: the mother's and the father's pictures are on sheets of their own (the atlas groups `mother` and `father`), and the boot holds only the playing parent's sheet and lets the other go (`main.gd`, `atlas.stop_holding(...)` then `hold_for_the_process(Stroller.parent_atlas(...))`). So sixteen ways doubles only the playing parent's sheet in memory.

8. **Context** (the assistant's):

   Said right after the player's line "well no father picture needs to be held if the mother is playing", about the sixteen ways for her and the stroller. The parent's sheet today holds both the pictures pushing the stroller (`art/illustrated/<parent>/`) and those carrying the baby with no stroller (`art/rig/<parent>_carrying_*`).

9. **The player's words.**

   > and w/o stroller doesn't need to be loaded either if it's a stroller level

10. **Context** (the assistant's):

    Said right after the player's lines "well no father picture needs to be held if the mother is playing" and "and w/o stroller doesn't need to be loaded either if it's a stroller level", about what the game holds in memory once she has sixteen ways.

11. **The player's words.**

    > things like this we should be somewhat clever about

12. **Read as:** (the assistant's interpretation, not the player's words)

    The orchestrator's reading: the game holds only the pictures a day can use. The playing parent only (already so). On a day with the stroller, not the carrying pictures; on a day carrying the baby, not the pushing ones. The rule holds generally, not only for her: a sheet that a day cannot draw from is not held for it. The entry asks the builder to list the sheets held at boot today against what each day can use, and to name every other case like these two.

13. **The player's words.**

    > one thing -- should we store the graphics individually and build the atlases on the fly maybe? with unloading from inside the atlas? how cheap is it to update a loaded texture?

14. **Note** (the assistant's):

    Measured from the repository: twelve baked sheets (`assets/atlases/baked/`), stored without compression, 14.4 MB in memory together. The largest is `events.png` (1357 by 1449 px, 7.5 MB); `mother.png` and `father.png` are 168 by 242 px, about 160 KB each, and `stroller.png` 104 by 66. Sixteen ways for her adds about 160 KB. In Godot 4's Compatibility renderer a loaded texture is replaced whole (`ImageTexture.update()` uploads the full image; no part of a sheet can be uploaded alone), so a sheet is rebuilt and sent at once: between days that is cheap, during a walk it is a hitch. The orchestrator's pick, open to the player: keep the sheets baked ahead, split them by what a day can use (the events sheet by the days its rows appear on, the parent's pushing and carrying pictures apart), and load and let go whole sheets between days; build sheets at run time only if the sheets grow past what that handles.

15. **The player's words.**

    > yeah, also the factorio devs had a writeup a while back how they were doing it: https://www.factorio.com/blog/post/fff-264

16. **Note** (the assistant's):

    What the article (Friday Facts #264, 2018, a design write-up, not a description of what shipped) says, as read for the orchestrator: Factorio's earlier low-memory mode loaded and freed sprites one by one, which broke batching and fragmented video memory; the design that replaced it is one virtual atlas cut into 128 by 128 pages, the pages a frame needs copied each frame into a much smaller physical texture, and a lookup table in the pixel shader mapping one to the other, with smaller copies of each page streamed when zoomed out. The whole virtual atlas stays in main memory. In Godot 4's Compatibility renderer the nearest form is a texture array of page-sized layers, since one layer can be replaced alone (`RenderingServer.texture_2d_update()` takes a layer), plus the lookup in the sprites' shader. At this game's size (14.4 MB of sheets in all) the orchestrator's pick stays the simpler one: sheets baked ahead, split by what a day can use, loaded and let go between days; the paged atlas is the design to reach for if the pictures grow by an order of magnitude.

17. **The player's words.**

    > there was a follow-up https://www.factorio.com/blog/post/fff-281 https://factorio.com/blog/post/fff-146 https://factorio.com/blog/post/fff-194 I also found some that talk about their graphics pipeline which also uses blender maybe you can compare notes -- that said, I agree with you, preparing the atlas at daybreak is enough -- no update during the day

18. **Note** (the assistant's):

    The three posts, as read for the orchestrator. Friday Facts #281 (2019) is about compression, not streaming: individual PNGs compressed when loaded, shadows always BC4, a high-quality YCoCg-DXT mode, about 1 GB of atlases where uncompressed high-res sprites had taken 3.5 GB. #146 (2016) and #194 (2017) are their art pipeline: Blender models split into render layers, masks in Photoshop, batch rendering in After Effects, and a Python script (spritesheeter.py) that writes the sheets, the Lua that places each sprite and GIF previews, run in one click; the combinator alone needed over 111 per-picture offsets, which that script now writes.
    Compared with this game's (docs/GRAPHICS.md): the models are Blender too, one camera 40 degrees down with only the heading turning; a vehicle is rendered in parts (body, trim, wheels) as they use render layers, and shadows are their own family as theirs are; every picture of a family shares one canvas, so no per-picture offset is needed; lines and colours are the drawn street's, and the game tints the body. Sheets are baked ahead from `assets/atlases/membership.json`, uncompressed. The one point to take: each modelled family's render script lives in its own record under `docs/evidence/` rather than in one tool that renders every family again in one run; sixteen ways for her is a re-render, so that entry asks for the parent's render as a tool under `tools/`, run in one command.
    The player agreed (above) that the sheets are prepared at daybreak and not changed during a day.

19. **The player's words.**

    > I think one lesson to learn is maybe creating a separate atlas for shadows and storing it as a 1bit texture? also, I agree about the more principled/standardized use of creation pipelines. would be cool to have a script to recreate one or more or all textures from models

20. **Note** (the assistant's):

    Measured: the shadows already have a sheet of their own (`assets/atlases/baked/shadows.png`, 722 by 841 px, 2.3 MB in memory as RGBA). Every pixel of it is one colour, white, tinted when drawn, and its alpha uses all 256 levels: the edges are soft. A one-bit sheet would make every shadow's edge hard and stepped; a one-channel eight-bit sheet (alpha only) holds it exactly, in a quarter of the memory, about 0.6 MB, and Godot can load an image of one channel as a texture with no shader change beyond reading that channel. The orchestrator's pick: the shadow sheet stored and loaded as one eight-bit channel, not one bit. And a render tool under `tools/` that renders one, several or all modelled families from their models and bakes the sheets, in one command, with the render scripts that now live in each family's record under `docs/evidence/` folded into it.

21. **The player's words.**

    > 2.3MB is not nothing. and shadows are only going to get worse as more entities are converted. single channel is a compromise but 1-bit would really be enough -- is that not supported?

22. **Note** (the assistant's):

    The orchestrator's answer: no graphics card format the game can use holds one bit a pixel (Godot's smallest is one eight-bit channel, and WebGL 2 and OpenGL ES 3 have nothing smaller), but eight pixels can be packed into each byte of a one-channel texture an eighth as wide, and the shadow's shader reads the byte (`texelFetch`) and tests the pixel's bit, which the Compatibility renderer runs. The sheet goes from 2.3 MB to about 75 KB in memory. What it gives up: the soft edge (each pixel is in or out; the shadow's own transparency, set by its tint, stays) and smoothing when a shadow is drawn scaled. The pick, now: one bit packed eight to a byte, as the player says that is enough; the soft edges become hard, shown in a picture before it merges.

23. **Note** (the assistant's):

    Measured on the shadow sheet: of its 142,469 pixels that are not empty, 94,442 are fully dark and about 29% are partly transparent (more than 20 levels from full), so the soft part is not a thin rim: on small shadows the edge is a large share of the shape, and some shadows fade. One bit makes each of those pixels in or out, so the picture before merging shows the shadows of a walker, a car, a tree and a building, today's beside one-bit.

24. **The player's words.**

    > what about on-disk storage?

25. **Note** (the assistant's):

    Measured: the twelve baked sheets are 2.1 MB as PNG; Godot imports them losslessly and the shadow sheet's imported file is 92 KB (the events sheet's 1.3 MB). The source pictures under `art/` (12 MB under `art/illustrated/`) are kept out of the game by `art/.gdignore` and never ship. The shadow sheet saved as alpha only is 79 KB, and as one bit 17 KB. On disk the shadows are already small because PNG compresses the empty and the solid runs; the saving that matters on disk is the events sheet. The one-bit sheet is stored as a PNG of one-bit pixels and packed eight to a byte when the day is prepared.

26. **Context** (the assistant's):

    Said after the assistant's message on disk sizes; before it, the assistant had measured that about 29% of the shadow sheet's non-empty pixels are partly transparent, and that one bit makes each of them fully shadow or empty, with hard, stepped edges once scaled up.

27. **The player's words.**

    > since you need partial transparency let's do one channel for both GPU and storage?

28. **Read as:** (the assistant's interpretation, not the player's words)

    Settled, replacing the one-bit plan above: the shadow sheet is one eight-bit channel (its alpha) both on disk and in memory, keeping today's soft edges. In memory about 0.6 MB instead of 2.3 MB; on disk about 79 KB as a one-channel PNG (92 KB imported today). The shadow's drawing reads that one channel as its alpha; no packing.

29. **Correction** (the orchestrator's, not the player's words): the figures in the notes above (the twelve sheets at 14.4 MB in memory, the events sheet 1357 by 1449 and 7.5 MB, the parents' sheets 168 by 242 and about 160 KB, "sixteen ways for her adds about 160 KB", the shadow sheet 722 by 841 and 2.3 MB, 0.6 MB as one channel, its pixel counts and the 79 KB and 92 KB on disk) were read from a stale local bake dated 14 December, before the modelled parents; `assets/atlases/baked/` is git-ignored, so a figure depends on which checkout baked it. The player answered on those figures; the notes above stay as they were. At main 01e6d124f, from a current bake (`tools/bake-atlases.sh`): the twelve sheets are about 26 MB in memory; the events sheet is 1933 by 1482 (about 11 MB); the mother's sheet is 542 by 418 and the father's 444 by 574 (about 1 MB each), so sixteen ways adds about 1 MB, for the playing parent only; the shadow sheet is 1073 by 1600, about 6.9 MB as RGBA, about 1.7 MB as one channel, and about 423 KB on disk. The direction of every entry stands, and the larger shadow sheet strengthens the choice of one channel.
