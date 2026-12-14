# Playtest bouncy-hedgehog — Both walks stay, today's art style on better models, and the player and the stroller are redone

2026-12-13. Said in the orchestrating session while a pedestrian was being modelled in Blender, after the words of lilac-ibis and sandy-yak. The notes are the player's (captured as inbox #2197, #2201 and #2204); the quote blocks are their words, in the order they were said.

## #2197

1. **Context** (the assistant's):

   Said in the orchestrating session's chat on 2026-12-14 (UTC), while the walking pedestrian of speckled-magpie (inbox #2193) was being built with a walk posed by script. Two of the repository's reference videos show people walking from above, docs/reference/street-corner-from-above-01.mp4 and stroller-pushed-from-above-02.mp4.

2. **The note.**

   > How could I get some good human walk? Is there something we could use? Can you create one from scratch? You could also use the reference videos and use open pose or something to get the bone movements

3. **The player's words.**

   > Cuda is installed

4. **Read as:** (the assistant's interpretation, not the player's words)

   Try the pose tool on the reference videos, on this machine's graphics card, and use what it measures for the pedestrian's walk; look at free recorded walks too; and keep a walk made from scratch as the one that is always possible. OpenPose itself is licensed for non-commercial use only, so a tool with an open license takes its place.

5. **Context** (the assistant's):

   Said in answer to the session's three options for a human walk: "1. From scratch", "2. A free ready-made walk: the best find is Quaternius's Universal Animation Library", "3. Your reference videos with a pose tool".

6. **The player's words.**

   > qual seems to be the best bet but your draft also looks good. Can put a video in chat or in the pr?

7. **Read as:** (the assistant's interpretation, not the player's words)

   "qual" is the free library of the second option, Quaternius's Universal Animation Library: its walk is the first choice, and the walk posed from scratch is a good one too. Both are shown moving, in the pull request.

8. **Context** (the assistant's):

   Three messages in order. The last was said after a GIF of two walks side by side, the draft's on the modelled pedestrian and the library's on the library's own figure (pull request #2198): the library's bone movement is to be put on the modelled pedestrian.

9. **The player's words.**

   > Okay let's see qual
   >
   > Can you render both side by side
   >
   > Hmm can you take the bones from the animation and apply it to the other model?

10. **Context** (the assistant's):

    Said after seeing both walks on the same modelled pedestrian (the GIF at the top of pull request #2198) and the question "which walk do you want? A third version is still being worked out: Quaternius with the high knee lift and bent arms brought down to normal."

11. **The player's words.**

    > Would it be expensive to keep both and randomly select one when spawning a walker? I agree that the quaternius one looks a bit like a march but I like both

12. **Read as:** (the assistant's interpretation, not the player's words)

    Both walks are kept, the one posed from scratch and the Quaternius one as it is, and each pedestrian is given one of the two at random when it appears and keeps it. The toned-down third version is not needed.

13. **Context** (the assistant's):

    Two messages, said after seeing both walks on the modelled pedestrian in pull request #2198 and after the session's answer that keeping both is cheap.

14. **The player's words.**

    > Is there a running one, too? Actually for the walkers do the random one. For the player use yours (except for running, there use whatever we come up with for running) for soldiers or police use the quaternius one

15. **The player's words.**

    > Hmm the legs clip through the shirt in the quaternius version maybe don't lift the legs as high

16. **Read as:** (the assistant's interpretation, not the player's words)

    Who walks how: the crowd's pedestrians one of the two walks at random; the player, either parent, the walk posed from scratch; soldiers and police the Quaternius walk; and a running cycle of its own for the player when she runs, still to be made. The Quaternius walk lifts its legs less, so that the knee stays under the coat; the rest of it stays.

17. **The assistant's comment:**

    Filed in #2203. From here on the playtest file is the record; a later thought is a new note.

## #2201

1. **Context** (the assistant's):

   Said in the orchestrating session's chat after the player had seen the Blender car (which they called good), the first look at the Blender pedestrian, and the pedestrian's walk beside the library's walk on its gray figure (pull request #2198).

2. **The note.**

   > I want to retain our current general art style but based on better models

3. **Read as:** (the assistant's interpretation, not the player's words)

   A direction for everything modelled in Blender, the car and the pedestrian included: the finished pictures look as the game's do today (the line round the shapes, the flat colors in few steps, the palette, the proportions), and the model under them gives what hand drawing does not, right shapes that stay the same from every side and in motion. Not a change to a rendered or realistic look. It does not say that every picture is to be modelled, nor in which order.

4. **Context** (the assistant's):

   Said in answer to the session's message: "Right now this covers the car and the pedestrian. If both turn out well in the game, I'd suggest the mother with the stroller next, since she's on screen all the time and walks the most. I won't start on her unless you say so." The first sentence is about the library's walk on the modelled pedestrian, not yet shown in pull request #2198.

5. **The player's words.**

   > Yes I still don't see quaternius mapped on to the model. Also agree to redo the player and stroller

6. **Read as:** (the assistant's interpretation, not the player's words)

   The mother pushing the stroller is modelled in Blender and redrawn from the model too, in today's art style and with a proper walk, after the car and the pedestrian.

7. **The assistant's comment:**

   Filed in #2203. From here on the playtest file is the record; a later thought is a new note.

## #2204

1. **Context** (the assistant's):

   The player had asked whether there is "a running one, too", after seeing the free library's walk (Quaternius's Universal Animation Library) on the modelled pedestrian. The library has two runs, a jog and a sprint.

2. **The note.**

   > Use that running for chasing people ( police soldiers thiefes etc) for the player try your own since you also need to keep the hands at the stroller, too

3. **Read as:** (the assistant's interpretation, not the player's words)

   Everyone who chases her on foot runs the library's run while they chase: policemen, soldiers, thieves and any other pursuer who is a person. The player's own run is made from scratch, with both hands on the stroller's handle.
