# plaid-puffin — The height rule drawn three ways on one street, and what each costs · 2026-12-14

A trial outside the game, of the entry "What is in front is decided by height, pixel by pixel". Nothing in the game is changed and nothing is decided: the rule is the player's proposal (inbox #2254 in freckled-pelican), and which way, if any, is theirs to say. The pictures, the count, the numbers and the commands are in `docs/evidence/plaid-puffin-height-trial-2026-12-14/`.

**What the player said of the ways** (inbox #2257 in fluffy-finch), direct quote: "if we split every layer out as own graphic it will be even more expensive. browser should have shaders available, no? or we could render the 2d sprites in a 3d env and use positioning and depth values to do the draw order. if none of this works we could split into layers *only* if it causes visual problems otherwise and then group together height values that would behave mostly the same" Read as: a shader or 3D, neither ranked; layers last, only if neither works.

**Where height and feet differ.** In 46.6 minutes of scripted play over 40 city-days, four kinds:
- A person behind a car stands on its hood or roof today, since the car is sorted at its middle: 3.6 meetings a minute.
- The stroller, which is drawn with her and sorted at her feet while it stands up to 24 pixels from them: 1.9 a minute with people, trees, sacks, signals and cars, and 3.4 with whoever chases or robs her. The second figure is too high for real play, since the runs went on after she was caught.
- A flock of pigeons is sorted as one thing, so a bird behind a person, a wall or a car is drawn over it: 1.1 a minute.
- A barrier that runs up the street draws its end post over its last trestle; seen in the pictures and not counted.

People beside people, people beside buildings and what stands on the roofs come out the same either way. Two guesses are in this: the heights of vans and barriers are assumed, since only the crowd's car has a model to read them from.

**Birds over the roofs is not what the rule gives.** A bird beside a building is lower than the roof it is drawn across unless it flies higher than that roof, so it still passes behind the building. The small arrow over a figure comes out as today too, behind the corner with its figure. Both are questions of the review item fluffy-elk, and the rule answers neither the other way.

**The three ways, on a crowded avenue of 80 people and 8 cars:**

| | looks | cost on the rig |
|---|---|---|
| A shader in 2D: what is deep writes its height into a picture, and everybody else leaves out the pixels where it is higher | right everywhere the count found, and otherwise the same picture pixel for pixel | 9 more draws (31 against 22), 0.7 ms more CPU on the desktop, 7 MB more textures at 1280 by 720; a frame drawn in software a tenth longer |
| 3D with real depth | right everywhere the count found; nearly solid edge pixels become solid, which does not show at the game's size | 6 fewer draws, 1.1 ms more script in the browser, a frame drawn in software six tenths longer, and up to 2.9 MB more download |
| Layers: a car in two halves | right but for a car, which is cut at one line, so somebody close to its middle is covered a little too much or too little | none that shows: 1 more draw |

**Most of what differs needs none of the three.** The stroller, each pigeon and a barrier's post are pictures of their own already, and each stands on one line of the ground; they are wrong only because they are sorted with the thing they are drawn with. Every way above puts each at its own feet first, and that alone costs nothing that shows. What is left for a shader, 3D or layers is what is deep: the car, and later the modelled vans.

In 3D with hard edges the picture changes: a third of a walker's filled pixels and half of hers are see-through, and the outlines turn dark and ragged. It saves 7 more draws. Not recommended.

**Recommendation, in two steps:**
1. The stroller, each bird and the barrier's post sorted at their own feet. No picture is cut for it, so it is not the splitting the player turned down.
2. Then the car by the shader, after its frame is measured on a phone. It works, it is exact for a car of any shape, and it needs no download, where 3D costs more script time, more pixels to fill and the larger engine, and saves few draws on the rig.

**Second choice: the car in two halves in place of the shader.** The player put layers last as the dearest, and for one kind of thing that did not turn out so: both halves come from the car's own picture and the renderer draws them together. But their condition, that nothing else works, is not met, so it is theirs to say and not taken here.

**What would change this:**
- A phone on which the shader's frame is longer than today's: then the two halves. No phone was measured, and a desktop card hides the difference.
- A count in the game, not on the rig, showing that 3D's grouping by atlas page takes a large part off its draws, which are over 300 on such a street: then 3D.
- The player not minding the car after step 1: then nothing more. People are on its hood for a moment as it passes, and some of them stand inside the car's own ground, which no order can make right (`pictures/cars.png`, third row).

**What a real change touches.**
- *Step 1, and the halves:* `Stroller` (her and the stroller) draws the stroller as a node of its own at its own feet; `FlockLook` (the pigeons) hands over each bird as a slice, as `DrawLayer.add_slices()` takes them; `SpreadLook` and `RoadblockLook` (the barriers) sort the post by its feet. For the halves `CrowdAgent` (a walker or a car) draws a car as two nodes, and the glow round a car that is charging the meter, which is drawn behind the car's own node, has to stay behind both. The collision bodies, the meters, the warnings over her, the HUD, the debug boxes and the screenshot tools stay as they are. The escape building has no stroller, birds or cars.
- *The shader:* step 1, and a second drawing of everything deep (`Building`, `CrowdAgent`, the vans and roadblocks of `EventInstance`) into a picture of heights of the screen's size, made anew when the window or the zoom changes; the entities split into a deep and an upright layer in `DrawLayer`; a height picture for each deep picture in the atlas bake. The upright layer's shader replaces the material of everything in it. Two deep things are still sorted by feet. Escape building: its walls are under everything, so it needs none of it.
- *3D:* every class that draws a standing thing hands cards to one drawer per atlas page in place of drawing itself, about 25 classes, and what is drawn without a picture (lines, circles) needs one. The ground, the shadows and the glow stay 2D behind it. The warnings over her, what hangs overhead and the debug boxes sort by `z_index` with the ground today, and the grey of a lost day lies at the world's own canvas level; all of them move to a canvas layer in front of the 3D view. The HUD is on such a layer already. The escape building needs the same or keeps the 2D way, which is two ways to maintain. The web engine is built again with 3D, and the suites that record what is drawn follow the new drawer. Screenshots read the same window.

**Not settled here, and only the player can:** whether hiding a chaser behind the stroller's hood, or the stroller behind a tree, is wanted. It is what height says, and it takes something out of sight that today's order shows.
