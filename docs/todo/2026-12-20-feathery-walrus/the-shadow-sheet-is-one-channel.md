# The shadow sheet is one channel

**What it is:** the baked shadow sheet is written as an image of one eight-bit channel (its alpha), loaded as a texture of one channel, and drawn so that the channel is the shadow's alpha under its tint. At main 01e6d124f that is about 1.7 MB in memory in place of about 6.9 MB, and about 423 KB on disk today as the RGBA sheet (the one-channel file is measured by the builder); `tools/bake-atlases.sh` makes the sheet to measure.

**Where:**
- `tools/bake_atlases.gd` and `tools/bake-atlases.sh` (the bake writes a page from a group's members; the `shadows` group in `assets/atlases/membership.json` is the one whose pixels are all white), and `assets/atlases/baked/shadows.png.import` (the import settings: a one-channel image needs its compression and format set, and the import file is a build output).
- `src/visuals/atlas_library.gd` (loads a page and makes its regions) and its readers of the shadow page: `src/world/ground_shadow.gd` (`GroundShadow`, the shadow's own node), `src/ground_shape.gd` (`shadow_oval_image()`, the one disc), `src/city/shadow_drawer.gd`, `src/city/building_shadows.gd`, `src/city/roof_shadows.gd`, the crowd's shadows (`src/crowd/agent_look.gd`, `car_look.gd`, `walker_figure.gd`) and the parents' and the stroller's. The builder finds every draw of a shadow-page region.
- A shader (a `.gdshader`, **godot**) that takes a one-channel texture's red as the alpha and the tint as the colour, one material shared per layer so the draws still batch.

**The check:** the sheet read back has the same alpha at every pixel as today's (a test of the page's pixels against the RGBA bake, exact); a picture of a walker's, a car's, a tree's and a building's shadow before and after is identical to the eye (a difference image of the pull request's captures); the run's memory for the page is measured before and after, and the shadows' draws are counted before and after to show they still batch. **verify** and **writing-tests** say how.

**What may not change:** the soft edges (the player's last word is one channel, to keep them), the shadows' tints and transparency, and the long shadows' pictures.

**Proposed, not asked for:** none beyond the above; the shader, the import settings and the one-material-per-layer arrangement are the builder's, and the one-bit plan the player considered stays dropped.

**What is judged:** by the player, that the shadows look as they did.
