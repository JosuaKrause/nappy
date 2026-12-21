# Playtest plush-beaver — A parked van must read as fully blocked, a ramp on the steps to her door, no sliding feet

2026-12-21. Three notes captured into the inbox by the orchestrating session, as inbox #2497, #2498 and #2499. The first words of #2497 answer a question on the Review tab of the Nappy board; the player wrote them to another Claude Code session by mistake, and that session relayed them word for word to the orchestrating session; the question is quoted in its context block before the answer, and the further word on #2497 answers the assistant's summary, quoted in its context. #2498 and #2499 were said in the session chat, unprompted, and #2498 has a further word said after the assistant's reading. The quote blocks are the player's words; everything else is the assistant's, marked as such.

## #2497

1. **Context** (the assistant's):

   The player sent these words to another Claude Code session by mistake; that session relayed them verbatim to the orchestrating session. They answer the Review-tab question about pull request #2477 (merged: a parked van or skip stands in the middle of the sidewalk on a street running up, and off the road on one running across), which read:

   - Question: on a street running across, does the strip of sidewalk below a parked van's tires look like a way past, so much that it can't wait for the vans at their real size? (built on my pick)
   - Context: parked vans and skips stand in the middle of the sidewalk on a street running up, with the same small gap on both sides. On a street running across they no longer reach over the road, and she can't get past on either side. But today's van is drawn smaller than the ground it takes, so a strip below its tires looks empty and isn't. You asked that nothing should give the impression you could squeeze by (inbox #2428 in bouncy-llama).
     - My pick: it waits for the vans at real size, which come after the new streets and fill that strip.

2. **The note.**

   > https://github.com/JosuaKrause/nappy/pull/2477 your question about the position -- center, but with the updated sizes they will always be fully blocking the sidewalk -- important to note is that it needs to read as fully blocked. right now with the small graphics it doesn't read as fully blocked which is a cause for the confusion of people trying to find a park

3. **Read as:** (the assistant's interpretation, not the player's words)

   - The position stays: a parked van or skip stands in the middle of its sidewalk.
   - At the real sizes (golden-pelican's steps H to K, after the switch to the new streets) a parked vehicle always blocks its whole sidewalk, and its picture has to read as fully blocked: no strip of ground beside or below it that looks like a way past. That is a check on the vehicles' real-size step, judged on the drawing, not only on the footprint.
   - Today's small pictures do not read as fully blocked, and the player names that as a cause of players' confusion while looking for a park. The fix is the real-size vehicles; nothing is built for it before them (the pick), since they come next in the queue.

4. **Context** (the assistant's):

   Said in the session chat right after my summary of the words above, which said the vans' real-size step will check that the picture reads as fully blocked, not only the ground the van takes. The pictures of the new layout with a real-size van are pull request #2422's j-wider-van.png and long-van.png (its right half), shown on the page #2231. In them the van stands in the middle of the sidewalk on a street running up, 12 px free on each side, and nearer the curb on one running across, 10 px in front of it and 27 behind it.

5. **The player's words.**

   > yes, the mock up graphics we produced for the trucks on the sidewalk for the new city layout *read* as fully blocked

6. **Read as:** (the assistant's interpretation, not the player's words)

   The mock-ups of trucks and vans parked on the sidewalk in the new layout are the standard for "reads as fully blocked": the real-size vehicles in the game are judged against them, and match them. Which mock-ups are meant (my reading, since the words name no file): the real-size van pictures of pull request #2422 (j-wider-van.png, long-van.png) and the street pictures of the page #2231 that followed. On a street running across they show how blocked a parked van has to read, not where it stands: there it stands nearer the curb in them.

## #2498

1. **Context** (the assistant's):

   Said in the session chat, unprompted, after looking at the page of pictures #2231. Her home's front there has steps leading up to the front door. The home's front is being redrawn under the queued entry curly-marten (item 3: "the two front yards read as pieces put together; they are modelled again as one small front garden that makes sense, and the steps to the door are better made"), band now, after sandy-penguin (the city at people's scale).

2. **The note.**

   > so one thing I just noticed. we have stairs now in front of the home. the new design in 2231 looks great. the only thing is that we are pushing a stroller and stairs won't work. but I like the way it looks now. maybe we could add a ramp in the center of the stairs? not sure whether that would look good, though

3. **Read as:** (the assistant's interpretation, not the player's words)

   - The home's front keeps the look of the new design on #2231, steps included.
   - Since she pushes a stroller, the way to the door has a ramp she could push it up. The player's idea is a ramp in the middle of the steps; whether that looks good is open, so it is modelled and shown as a picture before it goes into the game, beside one alternative (a ramp along one side of the steps), and the player picks.
   - It belongs with curly-marten's item 3 (the home's front modelled again), so it is built with that work, band now, after sandy-penguin.

4. **The player's words.**

   > so the current released game also has the steps. I think it is generally fine but let's have a look at how a ramp would look like. if it doesn't look good we can just keep the steps.

5. **Read as:** (the assistant's interpretation, not the player's words)

   The ramp is a look to try, not a fix that must land: the steps are fine as they are (the released game has them too). A picture of the steps with a ramp is made; if the player finds it does not look good, the steps stay as they are and nothing changes in the game. The two pictures (a ramp in the middle, one along a side) stand as my pick for what to show.

## #2499

1. **Context** (the assistant's):

   Said in the session chat, unprompted. The modelled mother walks at 1.7 cycles a second in every direction, the rate B the player picked on pull request #2208 ("1.7 (b) looks good", inbox #2214 in woolly-lemur), and her standing foot slides 3.5 px a step going east or west, 12 on the diagonals and 17 north and south. The modelled pedestrians follow the same 54 px of ground a cycle, their standing foot sliding 10 px a step sideways and 16 up or down the screen (review items teal-osprey and quiet-puffin ask whether that bothers the player). Of the three rates shown on #2208, C (1.8 cycles a second going east, 2.9 going north) was the one where a standing foot stays where it was put down; a foot that stays put takes one and a half times as many steps sideways and two and a half times as many up and down, which the agent called hurried. The clip of the three rates was steps-a-second.gif on #2208, at that pull request's commit 096f5c739, later replaced in it.

2. **The note.**

   > so with the speed of people walking and the player walking I don't think we need to have any sliding at all. can you show the non-sliding animation again?

3. **Read as:** (the assistant's interpretation, not the player's words)

   - The player leans toward no sliding at all, for her and for the people walking: at the speeds they walk, the faster steps a planted foot needs are fine.
   - First they want to see the clip again where the foot does not slide (rate C on #2208); the clip is shown on the page of pictures #2231. The decision follows their look at it; until then nothing changes.
   - If it is a yes, the step rate follows the ground in each direction so a standing foot stays put, for the mother (and the father) with the stroller and for the modelled pedestrians, and the review items teal-osprey and quiet-puffin's foot question are answered by it.
