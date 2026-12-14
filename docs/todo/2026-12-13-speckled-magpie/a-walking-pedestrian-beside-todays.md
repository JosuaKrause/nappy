# One pedestrian modelled in Blender, walking, shown beside today's

**What the player gets:** a moving picture of one pedestrian walking along a sidewalk in each of the eight directions, the one from Blender beside today's, at the size the game draws them and enlarged, at a speed the game's pedestrians walk; and a still sheet of every frame in every view. They answer one question: is this the walk they want?

**What the walk has to do.**
- Both legs take their turn in front, and the near and the far leg can be told apart in every view that shows both.
- Each leg has one knee, which bends the way a knee does; the arms swing opposite to the legs and end where a person's hands do; the legs stay attached at the hips.
- **The foot on the ground does not slide.** The frames are laid over the ground the pedestrian covers, as the game picks a frame by the distance walked and not by time (`WalkerLook.GAIT_RATE`, 0.09 radians of stride a pixel), and the foot that stands stays on its spot until it lifts.
- The figure keeps its size and its place from frame to frame.

**What the render has to match:** today's pedestrian's five views (front, back, side and the two diagonals, the west ones mirrored from the east), the 18x38 canvas and its feet anchor or a stated reason for another, the camera and light of the Blender car so that the two belong to one street, the outline and the palette, and a transparent background. The shadow is a picture of its own, the other item's.

**What the sheet says in words:** how many pictures a wider use would need, since the game paints the coat in one of several colors over a trim drawn as it is, so the two are rendered apart, and every frame is a picture on the crowd's atlas page in each of the five views.

**What is kept:** the model, the scripts, the settings, the frames and the two comparisons, under `docs/evidence/`. Nothing goes into `art/` or an atlas.

*Proposed, not asked for:* eight frames a cycle, the number a walk is commonly drawn in, with a smaller number shown beside it if it reads as well at the game's size; an ordinary walker in a coat as the subject; and posing the walk by script instead of using recorded motion, which would bring a file made by somebody else, with a licence of its own, into a public repository.
