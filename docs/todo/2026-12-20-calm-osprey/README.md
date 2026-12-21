priority: now
after: 2026-12-19-curly-marmot
after: 2026-12-14-golden-pelican

# calm-osprey — The water at the bulkhead rises against the wall as a whole · filed 2026-12-20

**The player's words** (the playtest file is `docs/playtests/2026-12-20-tall-goose.md`, inbox #2484 in tall-goose). Direct quote: "also also the water at the bulkhead doesn't read as splashing against it -- only the white part actually goes up instead of the entirety".

**Read as** (the assistant's reading, not the player's words):
- At the wall, the whole wave rises against it, the blue body of the water with its white lines, not only the white crest. Today only the lines' white goes up the wall's face, in a strip of an eighth of a ground cell.
- The orchestrator's reading: the player's present words say the blue left off the wall is what makes it not read as splashing. The height of the whole wave and how the blue meets the wall's stone are the builder's pick, measured and shown to the player as a picture early (`.claude/skills/orchestrating/references/visual-attempts.md`), open to the player's overturn; the wall's stone is not changed.
- It starts once the new streets are on (golden-pelican's step G), as inbox #2475 in lilac-hedgehog read by the orchestrator, the same as mossy-yak.

**What it replaces.** snowy-quail (2026-12-04) built the splash from jolly-bison's words ("white should be allowed at the highest point (eg 1/8 of a tile up) and then smaller numbers go less high up. that way we could emulate waves splashing against the walls"): "the splash is the outline white alone ... the blue base left off the wall". The strip's height is `whiteness * reach` in `assets/shaders/sea_wall_splash.gdshader`, and the blue has whiteness 0, so it has no height: for the whole wave to rise, that mapping changes or gets a floor. This narrows jolly-bison's "smaller numbers go less high up" as snowy-quail built it, and overturns the blue left off. The new mapping is the builder's pick, open to the player's overturn; the one-eighth-of-a-tile top and the flicker stay unless the picture shows otherwise.

**Governing skills:** the files are under `src/city/` and a shader, so **city**, **godot** and **designing-classes** apply; **cues** (the danger vocabulary, `src/ui/`) and **svg-art** (no SVG changes; `art/tiles/bulkhead.svg` stays) do not.

**Items.**
1. [the-blue-rises-with-the-white.md](the-blue-rises-with-the-white.md)

**The band `now`** is the filer's proposal; the player named none. There is no `upnext:`.
