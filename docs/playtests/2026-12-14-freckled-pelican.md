# Playtest freckled-pelican — Toy vans as guidance, what is in front by height, and what blocks from the model

2026-12-14.

## #2250

1. **Context** (the assistant's):

   Said in the chat of a second set of photos of toys the player handed over for the models made in Blender. The sentence began with the file's name, left out here. The modelled delivery van (pull request #2236) is on the page of every new model (pull request #2231, section 7) and waits on their yes or no.

2. **The note.**

   > has some toy vans. I couldn't find a literal delivery truck so you need to adjust. the vans are suggestions / references but not something we need to take in literally. depends on what we want to show up in the game and how, really

3. **Read as:** (the assistant's interpretation, not the player's words)

   The photos are guidance for the vans of the game (the delivery van, and the unmarked, riot, ice cream and repair vans and the pair of moving vans still to be modelled): what kinds of van there are and what makes one look like itself. None of them is a delivery truck. What a van looks like follows from what it is in the game and how it is shown there, and not from the toy.

## #2254

1. **Context** (the assistant's):

   Said in the chat in answer to the message below, which answered their question "What's the status on the shadows also what was your solution for walls?". By walls they meant people drawn over walls beside them and not over roofs (inbox #2215 in woolly-lemur), and the message answered about shadows on walls. The walls are built since: pull request #2212 (the record fluffy-elk) sorts a building, walls and roof, at the south edge of its lot, and is on main and at /rc/.

   The message, as shown:

   > **Status of the shadows:** done and live on the test version, not on the main site yet.
   >
   > - **People and cars on the street** cast a long shadow of their own shape, falling to the bottom left like the buildings' shadows. A walker's shadow steps along with them.
   > - **Things on roofs**, like water tanks and chimneys, cast shadows on the roof. Whatever falls past the edge drops down by the building's height and continues on the street.
   > - **Everyone else** still has the old ovals until their new model goes in. The policeman and the police car are getting long shadows right now. The mother, the father, the guard and the robber get theirs when they go in.
   >
   > **Walls:** I never bend a shadow up a wall, because it never has to happen. The only walls you can see face the bottom of the screen, and shadows fall down and to the left, so they always point away from those walls. The only walls a shadow can run into are ones you can't see, at the back and on the right side of a building. There the building is drawn on top, so the shadow simply disappears behind it.
   >
   > That also means a person standing right in front of a wall has their shadow on the sidewalk, never on the bricks.
   >
   > **Two things you could check in the test version:**
   > 1. Is the **length** right? It reaches half a person's height to the left and half down.
   > 2. Where two people's shadows overlap, the patch is **darker**. Is that fine? Avoiding it would cost extra drawing on every frame and give the shadows hard edges, so I'd leave it.

2. **The note.**

   > so the wall issue was that people would still draw in front of walls but not in front of roofs which looks bad. I'm thinking we could do a depth value in the graphic (or as metadata) that from the render counts how high (many pixels I guess) something is from the floor. then the floor values itself are computed from their height. so the regular floor is 0 or something and then the value climbs pixel by pixel up the wall until the roof has a new floor with a higher value. drawing now picks the highest depth value, ie, the water tower has some depth values itself + the roof value. if water tower and player overlap the value of water tower depth at that pixel + roof value > player depth at that pixel + floor value which means the water tower gets drawn in front. the water area and the bulk head will have negative values or we just set 0 to the water. shadow drawing happens similarly only that it also snaps down to the next floor. bounding boxes we can also derive from the models by cutting the model just above the players height (to not block on things that would be above her) and then projecting on the floor. this gives a detailed bounding box but we can approximate that through simpler shapes to keep computation efficient

3. **Read as:** (the assistant's interpretation, not the player's words)

   Two separate pieces of work.

   One, what is drawn in front is decided pixel by pixel by height: every picture carries, for each pixel, how many pixels above its own floor it is, every floor has a height (the street 0, a wall climbing pixel by pixel, the roof the building's height, the water at 0 or below), and where two pictures overlap the higher sum is drawn. A shadow works the same way and falls to the floor below it.

   Two, the shape a thing blocks on the ground is taken from its model: the model cut just above her height, what is left projected on the floor, and that outline replaced by a few simple shapes so that it stays cheap.

   The first is a proposal of theirs ("I'm thinking we could"), to be weighed against the sorting by feet that is built, and not an order to replace it.

4. **Note** (the assistant's):

   Checked by reasoning, not by a run: the rule is exact for this game's view. A pixel of height is drawn one pixel up the screen and the ground is not foreshortened, so at one spot of the screen the point with the greater height is the one whose foot is further south, which is the nearer one. Sorting by feet gives the same answer for anything that stands on one line of the ground (a person, a wall); the two differ only for a thing that is deep on the ground (a car, the stroller held out in front, a scene across a street) or off the ground (birds). The engine's 2D renderer, which the web build uses, has no depth test for sprites, so a comparison per pixel would be a pass of its own on the graphics card; the pictures can also be cut into slices by the same heights when they are made, which costs little while playing (`DrawLayer.slice_feet()` draws such slices already).
