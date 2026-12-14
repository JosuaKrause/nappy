# plaid-puffin — The height rule drawn three ways on one street, and what each costs · 2026-12-14

A trial outside the game, of the entry "What is in front is decided by height, pixel by pixel". Nothing in the game is changed and nothing is decided: the rule is the player's proposal (inbox #2254 in freckled-pelican), and which way, if any, is theirs to say. The pictures, the count, the numbers and the commands are in `docs/evidence/plaid-puffin-height-trial-2026-12-14/`.

**What the player said of the ways** (inbox #2257 in fluffy-finch), direct quote: "if we split every layer out as own graphic it will be even more expensive. browser should have shaders available, no? or we could render the 2d sprites in a 3d env and use positioning and depth values to do the draw order. if none of this works we could split into layers *only* if it causes visual problems otherwise and then group together height values that would behave mostly the same" Read as: a shader or 3D, neither ranked; layers last, only if neither works.

**Where height and feet differ.** In 46.6 minutes of scripted play over 40 city-days, five kinds:
- A person behind a car stands on its hood or roof today, since the car is sorted at its middle: 3.6 meetings a minute.
- The stroller, which is drawn with her and sorted at her feet while it stands up to 24 pixels from them: 1.9 a minute with people, trees, sacks, signals and cars, and 3.4 with whoever chases or robs her. The second figure is too high for real play, since the runs went on after she was caught.
- A flock of pigeons is sorted as one thing, so a bird behind a person, a wall or a car is drawn over it: 1.1 a minute.
- A guard posted at a roadblock is sorted at the middle of the barrier, up to 46 pixels from his feet, so a person behind him is drawn over him: 0.9 a minute.
- A barrier that runs up the street draws its end post over its last trestle; seen in the pictures and not counted.

People beside people and beside what stands on the roofs come out the same either way, and people beside buildings too, but for one look of 8 pixels. **One thing at a building does change**, seen once and worth the player's eye: she stands a few pixels in front of a building's corner and the stroller, pushed along it, a few pixels behind that line. Today both are in front of the wall; by height, and as soon as the stroller has its own feet, she is in front and the corner cuts the stroller (`pictures/buildings.png`). The review item fluffy-elk tells the player that south of the corner "she and the stroller are in front of the wall", which is today's order.

Guessed: the heights of vans, barriers, the statue and the fountain, since only the crowd's car has a model to read them from. A statue, a fountain, the quay's rail and lanterns and a closed street are read by the count, and no walk came to one. A fountain's round base is as deep as a car and sorted at its middle, so it is expected to differ: who stands beside its far half has their feet behind the rim by height. Not read: her home's door and the city's edge (the bridge and the tunnel's mouth). The small arrows are not in the count.

**Birds and the small arrow at a building: it depends on the roof**, which is as high as the wall, 32 pixels for each row. Whatever is higher above the ground than the roof it is drawn across is in front of it.
- A pigeon circles at 20 to 54 pixels, and one that leaves climbs without an end. At a building of one row most birds are in front, at two rows or more they pass behind until they have climbed past it. In the count, birds across one-row buildings were in front by height at 7406 of 9210 pixels, where today the whole flock was in front; the rest of those birds were low and behind.
- The arrow over an event stands 40 to 66 pixels up and one over a car or a walker 26 to 52 (reasoned from the sizes in the code, not counted). At one row an event's arrow is in front of the roof and most of a car's is, and so is the top of a figure's own head, which is 42 high; at two rows only the tip of the tallest arrow is.
- One-row buildings are where the review item fluffy-elk sends the player to look: both sides of the notch in front of her home are one row high (three seeds looked at). So for both of its questions, the arrow and the birds, the rule gives the other answer there, and today's answer at higher buildings.
- Only the shader and the 3D scene give this. Sorting each bird at its own feet puts it behind the whole building whatever the roof's height.

**What each costs**, the middle of all frames and the range over the walk, on a crowded avenue (80 people, 9 cars) without and with a flock of pigeons over it. Step 1 is what every way needs first: the stroller, each bird, a posted guard and a barrier's post sorted at their own feet, the car left whole. No guarded roadblock stands in the street that was measured.

| | looks | draws | draws with the flock | CPU on the desktop with the flock, ms: script + drawing | textures, MB |
|---|---|---|---|---|---|
| today | as it does | 21 (21 to 22) | 23 (21 to 24) | 0.25 + 1.20 | 16.0 |
| **step 1 alone: own feet, car whole** | right but at cars and, for birds, at low roofs | 24 (22 to 27) | 34 (29 to 41) | 0.27 + 1.29 | 16.0 |
| **step 1, the birds, her and the stroller on the crowd's atlas page** | the same, pixel for pixel | 21 (20 to 23) | 21 (20 to 23) | 0.27 + 1.21 | 18.6 |
| step 1, the car in two halves | right but for a car, which is cut at one line, so somebody close to its middle is covered a little too much or too little | 24 (22 to 27) | 35 (27 to 42) | 0.29 + 1.28 | 16.0 |
| step 1, a shader with a picture of heights | right at the places the count found, but for what stands inside the car's own ground; sharp, the same pixels elsewhere | 31 (29 to 34) | 41 (34 to 48), on the crowd's page 28 (26 to 30) | 0.42 + 2.29 | 23.1 |
| 3D, soft edges | the same as the shader, soft edges a shade off | 16 | 18 | 1.47 + 1.33 | 16.0 |

A frame's time on the desktop shows no difference between them that is larger than its spread. In a browser that draws in software, the nearest here to a weak card, today's frame with the flock takes 76 ms (68 to 78), step 1's 76 (74 to 78), the shader's 85 (78 to 88) and 3D's 126 (124 to 130): 3D is clearly longer, the shader perhaps. 3D needs the web engine with 3D, at most 2.9 MB more to download (the record breezy-tapir); the others need no download.

What stands inside the car's own ground has no right order, and leaves scraps: the small dark bar on the hood in `pictures/birds-barrier-guard.png`, second row, is the top row of such a pigeon.

**Most of what differs needs none of the three.** The stroller, each pigeon, a posted guard and a barrier's post are pictures of their own already, and each stands on one line of the ground; they are wrong only because they are sorted with the thing they are drawn with. What is left for a shader, 3D or layers is what is deep: the car, and later the modelled vans.

**But step 1 is not free.** With a flock in view it takes about half as many draws again as today (`numbers/` has every round). What breaks the batches is the atlas page: a draw ends where two neighbors in the order come from different pages, and the birds are on the events' page among people who are on the crowd's. How the birds are split matters little: birds within the same 12 rows kept in one item take 30 draws where one item a bird takes 34. **With the birds, her and the stroller on the crowd's page step 1 takes no more draws than today.** Draws are what the web build pays most for on a phone (the record M124, the phone half), and no phone was measured, for step 1 as little as for the shader.

In 3D with hard edges the picture changes: a third of a walker's filled pixels and half of hers are see-through, and the outlines turn dark and ragged. It saves 7 more draws. Not recommended.

**Recommendation, in two steps, each measured on a phone before it is kept:**
1. The stroller, each bird, the posted guard and the barrier's post sorted at their own feet, with the birds, her and the stroller moved to the crowd's atlas page. No picture is cut for it, so it is not the splitting the player turned down. The phone has to be asked here too: on the rig the draws are today's with the pages moved and half as many again without, and the rig is not the game.
2. Then the car by the shader. It works, it is exact for a car of any shape, and it needs no download, where 3D costs more script time, more pixels to fill and the larger engine, and saves few draws on the rig. It is also what puts a high bird or an arrow over a low roof.

**Second choice: the car in two halves in place of the shader.** The player put layers last as the dearest, and for one kind of thing that did not turn out so: both halves come from the car's own picture and the renderer draws them together, so on the rig they add one draw at most to step 1. But their condition, that nothing else works, is not met, so it is theirs to say and not taken here.

**What would change this:**
- A phone on which step 1's frame is longer than today's with the pages moved: then the stroller, the guard and the post without the birds, which are most of its draws.
- A phone on which the shader's frame is longer than step 1's: then the two halves. A desktop card hides the difference.
- A count in the game, not on the rig, showing that 3D's grouping by atlas page takes a large part off its draws, which are over 300 on such a street: then 3D.
- The player not minding the car after step 1: then nothing more. People are on its hood for a moment as it passes, and some of them stand inside the car's own ground, which no order can make right (`pictures/cars.png`, third row).

**What a real change touches.**
- *Step 1, and the halves:* `Stroller` (her and the stroller) draws the stroller as a node of its own at its own feet; `FlockLook` (the pigeons) draws each bird as a node that is moved to the bird's spot every frame, which is more than `DrawLayer.add_slices()` gives, since that sets a slice's feet once; `SpreadLook` (the barriers) sorts the post by its feet and `RoadblockLook` (a guarded roadblock) each posted guard by his; `assets/atlases/membership.json` (which picture is on which page) moves the birds, her and the stroller to the crowd's page, if they fit. For the halves `CrowdAgent` (a walker or a car) draws a car as two nodes, and the glow round a car that is charging the meter, which is drawn behind the car's own node, has to stay behind both. The collision bodies, the meters, the warnings over her, the HUD, the debug boxes and the screenshot tools stay as they are. The escape building has no stroller, birds or cars.
- *The shader:* step 1, and a second drawing of everything deep (`Building`, `CrowdAgent`, the vans and roadblocks of `EventInstance`) into a picture of heights of the screen's size, made anew when the window or the zoom changes; the entities split into a deep and an upright layer in `DrawLayer`; a height picture for each deep picture in the atlas bake. The upright layer's shader replaces the material of everything in it. Two deep things are still sorted by feet. Escape building: its walls are under everything, so it needs none of it.
- *3D:* every class that draws a standing thing hands cards to one drawer per atlas page in place of drawing itself, about 25 classes, and what is drawn without a picture (lines, circles) needs one. The ground, the shadows and the glow stay 2D behind it. The warnings over her, what hangs overhead and the debug boxes sort by `z_index` with the ground today, and the grey of a lost day lies at the world's own canvas level; all of them move to a canvas layer in front of the 3D view. The HUD is on such a layer already. The escape building needs the same or keeps the 2D way, which is two ways to maintain. The web engine is built again with 3D, and the suites that record what is drawn follow the new drawer. Screenshots read the same window.

**Not settled here, and only the player can:** whether hiding a chaser behind the stroller's hood, or the stroller behind a tree or a building's corner, is wanted. It is what height says, and it takes something out of sight that today's order shows.
