# fluffy-marten — One command renders the modelled families again and bakes their sheets · 2026-12-21

fluffy-marten's one item, pull request #2541.

**The player's words**, direct quotes: "also, I agree about the more principled/standardized use of creation pipelines. would be cool to have a script to recreate one or more or all textures from models" (inbox #2485 in teal-ferret).

**Built.** `tools/render-models.sh` with the names of one or several modelled families, or `--all`, renders them again from their Blender models, installs what differs into `art/illustrated/`, the long shadows with them, and bakes the sheets. With no name it lists the families. `--check` renders beside the repository and says whether the result is what is installed; `--no-bake` leaves the sheets. A picture whose pixels are the installed one's is not written again, and nothing is deleted.

**Measured with `--check`** (Blender 5.2.5): the mother, the father, the stroller, the policeman, the guard, the robber, the people in the parks, the burning building and the street fixtures come out byte for byte as installed. Four do not: the crowd's walkers (45 of 306 pictures; the same 45 of the 1,170 there are since leafy-stork's walk of 32, which this command renders), the crowd's car (14 of 29), the taxi (8 of 10) and the police car (9 of 36), by a few pixels each, 27 at most, up to 62 of 255 in a pixel. They come out the same from one run to the next, so it is no noise; why the committed ones differ is not known. Rendering one of these without `--check` changes its pictures by those pixels.

**Rejected.** One shared camera, canvas and ground point for all scripts, the entry's proposal: the scripts stay in their records and are run as they are, since a record's script is not rewritten and none takes these from outside. The table in `tools/render_models.py` holds each family's script and command line.

**Picks, open to the player's overturn.** The plainer build above. The street fixtures are rendered on the graphics card, as their pictures were made; `--no-card` uses the processor, where 50 of the 102 differ.

**Known.** All families take tens of minutes, the mother, the father and the stroller together about 27: their walk of 32 pictures is rendered after their other pictures and put over the walk of 8 which the older script makes. The vans and trucks and the crashed cars, among others, have models and no picture in the game yet, so they are no family until each is installed; whoever installs one adds its row. A family that fails or comes out in part is not installed, and nothing is baked in that call.
