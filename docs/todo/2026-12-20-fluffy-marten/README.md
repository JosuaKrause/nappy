priority: now
after: 2026-12-19-curly-marmot
after: 2026-12-14-golden-pelican

# fluffy-marten — One command renders the modelled families again and bakes their sheets · filed 2026-12-20

**The player's words** (the playtest file is `docs/playtests/2026-12-20-teal-ferret.md`, inbox #2485 in teal-ferret). Direct quotes: "also, I agree about the more principled/standardized use of creation pipelines. would be cool to have a script to recreate one or more or all textures from models". It was said after the assistant read the Factorio devs' write-ups of their art pipeline, which the player had pointed to ("I also found some that talk about their graphics pipeline which also uses blender maybe you can compare notes").

**Read as** (the assistant's reading, not the player's words):
- One tool under `tools/` that, in one command, re-renders one, several or all of the modelled families from their Blender models and bakes the sheets the game loads. Each family's render script now lives in its own record under `docs/evidence/` (the mother's and the stroller's `golden-magpie-*`, the walker's `speckled-magpie-*`, the policeman's, the guard's and the robber's `quiet-puffin-*`, the cars' and vans' `tiny-badger-*`, `brisk-toad-*` and `art-real-size-moving-vehicles-*`, the long shadows' `coral-hedgehog-*`, and the street fixtures' `spotted-moose-*`, among others); the tool folds them in, so a family is rendered by naming it and no longer by finding the record that holds its script and its command line.
- The tool exists first because sixteen ways for her (the entry polite-raven, "Her and the stroller are drawn in sixteen ways") is a re-render of the parents and the stroller, and the player asked for the tool in the same note.

**The orchestrator's note on the articles** (the assistant's, not the player's words). The Factorio posts (Friday Facts #146 of 2016 and #194 of 2017) describe Blender models split into render layers, batch renders, and a Python script that writes the sheets, the Lua that places each sprite and the preview GIFs in one click; the combinator alone needed over 111 per-picture offsets, which that script now writes. Compared with this game's (`docs/GRAPHICS.md`): the models are Blender too, with one camera 40 degrees down and only the heading turning; a vehicle is rendered in parts (body, trim, wheels) and shadows are their own family, as theirs are; every picture of a family shares one canvas, so no per-picture offset is needed. The one point to take is the one the player took: the render scripts live one per record and nothing renders every family again in one run. #264 and #281 are about memory and compression and belong to the entries spotted-hare and feathery-walrus.

**Proposed, not asked for:** the shape of the tool is the filer's. The item names it and the plainer alternative it replaces: a table in one script that names each family's script and command line and runs them in order, with the family scripts left where they are.

**Waits:** the `after:` lines name curly-marmot, whose steps come before the new streets, and golden-pelican, whose step G switches them on. This is the orchestrator's reading of "most important for now is getting the rectangular tiles and the new street / sidewalk design we agreed upon" (inbox #2475 in lilac-hedgehog), that nothing else is built until they are on; golden-pelican's entry holds more than G, so the line holds the queue's print longer than the wait. If the player wants it started now, the lines go.

**The band `now`** is the filer's proposal, since the player named none and the note is not from playing; it is `now` because the entry polite-raven, which the player's complaint from playing opened, waits on it.

**Items.**
1. [one-tool-renders-and-bakes-the-families.md](one-tool-renders-and-bakes-the-families.md)
