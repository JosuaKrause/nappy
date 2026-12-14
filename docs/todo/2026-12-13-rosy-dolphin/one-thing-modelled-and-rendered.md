# One thing modelled in Blender, rendered, and shown beside today's art

**What the player gets:** one review sheet with today's picture and the rendered one side by side, at the size the game draws them and enlarged, on the same ground and beside the same neighbors, with every direction the thing has in the game. They answer one question from it: is this a look worth taking further?

**First, the tools, and the player's word on the install.** Blender runs on Windows and the session in WSL, so a bridge between the two over the machine's own loopback address is checked before anything is modelled. The Blender MCP server is somebody else's code that runs Python inside Blender: its source is read, and its release pinned, before it is installed, and it accepts connections from this machine only. Blender also renders from a script with no window (`blender --background --python <script>`), which needs no server and no open window; the trial uses whichever the player prefers, and that install question goes to them with both options and what each costs.

**Then the model.** *Proposed, not asked for:* the thing is a parked car, which the game draws in several directions and whose shape is the hardest to keep the same between hand-drawn directions, so it shows what a model is good for. The plainer alternative is a thing with one picture, a bench or a hydrant, which is quicker and shows less. A car's body, trim and wheels are separate pictures (`art/crowd/car_*`), so that the game can paint the body in several colors; the trial renders one whole car in one color, and the sheet says that a wider use would have to render the parts apart.

**What the render has to match:** the projection of today's pictures (the ground seen from straight above, figures and vehicles drawn standing on it, `docs/VISUALS.md`), the picture's canvas size and ground contact point, the light's direction, the outline and the palette, and a transparent background with no shadow of its own, since the game draws the shadow (`GroundShape`, `docs/GRAPHICS.md`, "Shared drawing contract").

**What is kept:** the model file, the script that renders it and the camera and light settings, so that the same picture can be made again, and the sheet, under `docs/evidence/`. Nothing goes into `art/` or an atlas.

Drawing is Opus's (**orchestrating**, the model table), and the first attempt is shown early, before polish.
