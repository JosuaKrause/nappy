priority: next
after: 2026-12-19-curly-marmot
after: 2026-12-14-golden-pelican

# feathery-walrus — The shadow sheet is one eight-bit channel, on disk and in memory · filed 2026-12-20

**The player's words** (the playtest file is `docs/playtests/2026-12-20-teal-ferret.md`, inbox #2485 in teal-ferret). Direct quotes, in the order they were said: "I think one lesson to learn is maybe creating a separate atlas for shadows and storing it as a 1bit texture?"; "2.3MB is not nothing. and shadows are only going to get worse as more entities are converted. single channel is a compromise but 1-bit would really be enough -- is that not supported?"; "what about on-disk storage?"; and, last, after the assistant measured that about 29 percent of the shadow sheet's non-empty pixels are partly transparent and that one bit makes each fully shadow or empty with hard, stepped edges once scaled up: "since you need partial transparency let's do one channel for both GPU and storage?".

**Read as** (the assistant's reading, not the player's words):
- **Settled, replacing the one-bit plan:** the shadow sheet is one eight-bit channel (its alpha) both on disk and in memory, keeping today's soft edges. The player's last word on it is "one channel for both GPU and storage"; one bit, which the player said "would really be enough", was considered and dropped on the measurement the player then answered.
- What is built (read in the repository): the shadows already have a sheet of their own (`assets/atlases/baked/shadows.png`, 722 by 841 px, 2.3 MB in memory as RGBA), holding the one disc every level oval shadow is drawn from (`GroundShape.shadow_oval_image()`) and the long shadows rendered from the models (`art/illustrated/long-shadows/`). Every pixel is one colour, white, tinted when drawn, and its alpha uses all 256 levels. Of its 142,469 pixels that are not empty, 94,442 are fully dark and about 29 percent are partly transparent (more than 20 levels from full). The sheet as one channel holds this exactly, in a quarter of the memory, about 0.6 MB; on disk alpha only is 79 KB as a PNG (92 KB imported today), and the source pictures under `art/` never ship (`art/.gdignore`).
- The shadow's drawing reads that one channel as its alpha, with no packing. The assistant's account of the GPU side: Godot loads an image of one channel as a texture and the shadow's drawing reads that channel, a shader change; no card format holds one bit a pixel (WebGL 2 and OpenGL ES 3 have nothing smaller than one eight-bit channel).
- The saving matters for the sheet as it grows (the player's "shadows are only going to get worse as more entities are converted").

**Open for the builder to measure, not asked of the player:** a shadow drawn by a shader reads its alpha from the channel, and Godot batches items that share a material, so the builder checks that the shadows' draws still batch (a draw per shadow with its own material would cost what the memory saved; the Factorio write-up, Friday Facts #264, says their earlier per-sprite scheme lost batching for this reason). If the one shared material per layer holds, the saving is free; if it does not, the builder reports the cost beside the saving and the fork goes to the player: the channel with its cost, or the sheet as it is. `--polygon-shadows` (the flag that fills shadows as polygons) and the shadows' tint, set per draw, are what the shader must keep answering.

**What this overturns, if anything:** the record plaid-chipmunk (`tools/decisions.sh plaid-chipmunk`), shadows drawn from one baked disc on their own atlas page and layer, and gray-badger, the remaining shadows drawn from the shadow page; the sheet and its page stay, the sheet's pixel format changes. No record says an RGBA shadow sheet was chosen over one channel.

**Waits:** the `after:` lines name curly-marmot, whose steps come before the new streets, and golden-pelican, whose step G switches them on. This is the orchestrator's reading of "most important for now is getting the rectangular tiles and the new street / sidewalk design we agreed upon" (inbox #2475 in lilac-hedgehog), that nothing else is built until they are on; golden-pelican's entry holds more than G, so the line holds the queue's print longer than the wait. If the player wants it started now, the lines go.

**The band `next`** is the filer's proposal, since the player named none and the note is not from playing.

**Items.**
1. [the-shadow-sheet-is-one-channel.md](the-shadow-sheet-is-one-channel.md)
