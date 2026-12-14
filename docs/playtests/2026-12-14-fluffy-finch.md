# Playtest fluffy-finch — The height rule's way, photos of vans and a delivery truck, and graffiti as a sign of the resistance

2026-12-14.

## #2257

1. **Context** (the assistant's):

   Said in the chat in answer to the part of the message below on their idea that what is in front is decided by height, pixel by pixel (inbox #2254 in freckled-pelican, the entry plaid-puffin).

   The part, as shown:

   > **Your height idea is correct for this game.** Where two things overlap on screen, the point that's higher off its floor always belongs to the thing nearer to you. The water tower, roof and water cases all work out as you describe.
   >
   > For a person or a wall, your rule and today's give the same answer. They only differ for:
   > - **Things that are deep on the ground:** a car, the stroller held out in front, or a crash across the street.
   > - **Things in the air:** for example, a flock of birds beside a building.
   >
   > **The catch is speed.** The web version has no built-in way to compare heights per pixel, so it would need extra drawing work every frame, and lag is already a concern. A cheaper way is to get the heights from the Blender model and use them to cut deep things into slices once, when the picture is made. The game already sorts slices for some long things, like barriers. The result should be close to yours, with little extra work during play.
   >
   > My plan is:
   > 1. Work out the blocking shape for each new model and compare it with today's.
   > 2. Count where your height rule would draw something differently from today, with pictures. If it's only a few deep things, I'd use slices. If it's a lot, I'd test the full version and measure the speed.

2. **The note.**

   > if we split every layer out as own graphic it will be even more expensive. browser should have shaders available, no? or we could render the 2d sprites in a 3d env and use positioning and depth values to do the draw order. if none of this works we could split into layers *only* if it causes visual problems otherwise and then group together height values that would behave mostly the same

3. **Read as:** (the assistant's interpretation, not the player's words)

   An order of preference for how the height rule is made to work: first a shader in the browser; or the 2D pictures placed in a 3D scene, where position and depth values give the draw order; and only if neither works, pictures cut into layers, only for the things that look wrong otherwise, with heights that would behave mostly the same put into one layer. Slices for every thing, or one per height, are not wanted: each is a graphic of its own and costs more.

4. **Note** (the assistant's):

   Read in the repository, not run. The web build has shaders (the water and the halo use them), but a 2D shader in this engine cannot write depth or test against it, so there the heights would be drawn into a picture of their own first and compared against it. In a 3D scene the graphics card compares depth itself, and an upright card has the right depth at every pixel without any depth picture; only a thing deep on the ground needs one. The web release's engine is built without 3D to make the download smaller (the record breezy-tapir: 2.9 MB saved by all the parts left out together, 3D one of them), so 3D would have to be put back. What a frame costs on the phone went with the number of separate draws when it was last measured (the record M124, the phone half), and sorting by depth on the card would let things be drawn grouped by picture and not by position, so a 3D scene could make fewer draws than today. Both are to be measured.

## #2258

1. **Context** (the assistant's):

   Said in the chat of a set of photos of real vehicles the player handed over for the models made in Blender. The sentence began "I saw" and the file's name, left out here.

2. **The note.**

   > outside. please make sure to redact properly also crop a bit to remove the canopy. one picture is a repair van doing something in a manhole. the other is a cable repair van and one delivery truck with open rear.

3. **Read as:** (the assistant's interpretation, not the player's words)

   Three kinds of real vehicle as guidance: a repair van with a crew at a manhole (the game's sewer repair van), a cable repair van, and a delivery truck with its rear open. Faces, plates and anything that names a person or a place are covered, and the canopy over the camera is cropped away.

4. **Context** (the assistant's):

   Said of the same photos, of the delivery truck whose side is sprayed with graffiti.

5. **The player's words.**

   > and grafiti on the side -- we could create a version that is clean and one with grafiti that shows up later

6. **Read as:** (the assistant's interpretation, not the player's words)

   The delivery truck gets two versions, clean on the early days and with graffiti on later ones. From which day is not said. The canopy named above is the awning of a building with its address on it, and not something over the camera as the reading above says.

7. **Context** (the assistant's):

   Said of the photo of the repair van at the manhole, after a first version was cropped so that the person in front of the manhole was left out and the barrier with them.

8. **The player's words.**

   > but the manhole security border stretches to the left of the person. redact the face of the person but don't crop the picture since the area around the manhole shows how it looks like

9. **Read as:** (the assistant's interpretation, not the player's words)

   The work site around the manhole is a reference of its own, for the repair van's site in the game: the barrier of posts and striped bars around it, the cone, the round rail over the open hole and the coil of cable.

## #2259

1. **Context** (the assistant's):

   Said in the chat right after "and grafiti on the side -- we could create a version that is clean and one with grafiti that shows up later", which was about the delivery truck in the photos handed over for the vans (inbox #2258).

2. **The note.**

   > that gives me another idea we could also sparingly put grafiti on buildings and posters later in the game (as another indication of resistance -- maybe only if the player progresses since otherwise the resistance movement is not as strong / organized)

3. **Read as:** (the assistant's interpretation, not the player's words)

   Graffiti on the walls of buildings and on the posters, a little of it, in the later days, as a sign of the resistance. It appears, or grows, with how far the player has come with the resistance's tasks; a player who does none of them sees a city with none or less. "Maybe" is said of that condition. "On buildings and posters" is read as sprayed on both the walls and the posters that hang on them.

## #2268

1. **Context** (the assistant's):

   Said in the chat of graffiti on buildings and posters as a sign of the resistance (inbox #2259). What was suggested, as shown to the player:

   > **Buildings and posters:** I like tying it to the resistance. The city would show how far you've come without a list of tasks anywhere. I'd start with none, then add a few tags for each task you complete, so someone who never helps sees clean walls.

   And later:

   > **Graffiti:** whether it depends on the player's progress stays a "maybe", as you said. My idea of adding a few tags per completed task is marked as only a suggestion.

2. **The note.**

   > graffiti should progress how you suggested

3. **Read as:** (the assistant's interpretation, not the player's words)

   The "maybe" of #2259 is decided: none at the start, a few tags more for each task of the resistance the player completes, none for a player who never helps. Said of the buildings and posters; whether the sprayed delivery truck of #2258 follows the same rule is not said.

4. **Context** (the assistant's):

   The answer to this question in the chat:

   > One thing you haven't said: **should the sprayed delivery truck follow the same rule?** I'd say yes, so clean trucks turn into sprayed ones as the resistance grows, and walls and trucks tell the same story. I'll go with that unless you'd rather have it tied to the day.

5. **The player's words.**

   > yes the truck should follow the same rule
