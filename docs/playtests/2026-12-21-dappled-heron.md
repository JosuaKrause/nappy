# Playtest dappled-heron — The water at the sea wall splashes where its lines arrive, and she can walk faster on the bigger city

2026-12-21.

Three notes from the session chat, filed from the inbox. The first two are about the water at the
sea wall, judged on clips; the third is the player's first run of the trial branch
`trial-sizes-and-speed`, a branch that is played and never merged, which tries the bigger blocks and
the lower speed up and down the screen. All that is quoted is a note's `>` lines; the rest is the
assistant's.

## #2522

1. **Context** (the assistant's):

   Said in the session chat about the clips at the top of #2231, after the assistant had explained how each is computed and had started building C: C, the water's own Voronoi cells carried on up the wall; D, as C, with a slow swell that lifts and lowers the edge; E, a swell strikes every three seconds, shoots up in white foam, slides back and leaves the stone wet. The assistant had said that D's swell and E's strike and foam are made by hand and so were out, by the player's earlier "the shapes should come from the voronoi. if it's hand drawn then we might as well scrap the whole approach" (inbox #2517 in olive-hawk).

2. **The note.**

   > wave D is my pick. can we do the E effect but just base it on the position of the peaks?

3. **Read as:** (the assistant's interpretation, not the player's words)

   - D is built: the edge is the water's own Voronoi outline carried up the wall, and a slow swell lifts and lowers it. This replaces the assistant's reading that C is built and D is out.
   - E's effect, the white foam as the water strikes, its sliding back and the wet stone it leaves, comes on top of D, and where and when it shows is taken from the peaks of that edge: a place foams as the water peaks there, and nothing strikes to a beat of its own.

## #2526

1. **Context** (the assistant's):

   Said in the session chat about the clips at the top of #2231, in answer to "Water at the bulkhead: is the foam what you meant?": "Water D with foam" (white foam that grows where the edge peaks while the peak still rises, with wet stone below where the water stood) and "Water D alone" (the same six seconds without foam). The second quote followed the first before the assistant had answered, and goes on with its sentence.

2. **The note.**

   > do Water D alone but at the top at the swell above

3. **The player's words.**

   > when it reaches the peak

4. **Read as:** (the assistant's interpretation, not the player's words)

   - The two lines are one sentence: Water D alone, and at the top the swell is added above it when it reaches the peak ("at the swell" read as "add the swell").
   - D alone stays as it is on the clip, its edge line and its cells untouched. When a stretch of the edge reaches its peak, the white burst comes there, above the edge and not into the water below it, and goes again. While the water is still rising there is none.
   - The wet stone was part of "Water D with foam" and not of "Water D alone", so it goes.

5. **Context** (the assistant's):

   Said in the session chat, right after the assistant had read the words above back as: the water exactly like "Water D alone", a white burst going up from the edge when it reaches its peak, and "No wet stone, because 'Water D alone' doesn't have any."

6. **The player's words.**

   > also wet stone when receeding

7. **Read as:** (the assistant's interpretation, not the player's words)

   - The wet stone stays: as the water sinks back from a peak it leaves the stone it had covered wet for a moment. This replaces the assistant's reading above that it goes.

8. **The player's words.**

   > wet stone is like an afterimage

9. **Read as:** (the assistant's interpretation, not the player's words)

   - The wet stone shows the shape the water had at that place, darker than the dry stone, and fades out as the water has gone back.

10. **Context** (the assistant's):

    Said in the session chat about the clips "Water burst, clear" and "Water burst, small" at the top of #2231, in which a white burst goes up from the edge at each peak, lives under a second and sinks back. It was asked with them: clear or small? That is not answered by these words.

11. **The player's words.**

    > the splash is too fast

12. **Read as:** (the assistant's interpretation, not the player's words)

    - The white burst comes up and sinks back more slowly. How much slower is not said: shown at two slower speeds.
    - The water under it, its swell and its cells, is not meant.

13. **The player's words.**

    > and it isn't at the highest points

14. **Read as:** (the assistant's interpretation, not the player's words)

    - "It" is the splash: it belongs on the highest points of the edge along the wall, its crests, and there at the moment the crest stands highest. In the clips it came wherever a place reached its own high in time, a low place included, and the highest stretch could have none.

15. **Context** (the assistant's):

    Said in the session chat, right after the assistant had said back: "the splash sits on the crests, the highest points of the edge along the wall, and comes when the crest stands highest. The highest crest gets the biggest splash; low ones get a small one or none."

16. **The player's words.**

    > it should go highest at the highest points and then become smaller as the points are lower

17. **Read as:** (the assistant's interpretation, not the player's words)

    - The splash's height follows the height of the edge under it, without a step: highest on the highest point, and smaller the lower the point is. That holds along one crest, whose splash falls off to both sides with the edge, and from one crest to the next.

18. **The player's words.**

    > so for the water what would look good is if the splash happens when a horizontal line would reach the wall (right now they're fading out)

19. **Read as:** (the assistant's interpretation, not the player's words)

    - The lines are the white borders between the cells of the water's pattern. One that lies along the wall and comes toward it now fades out before it arrives. It should arrive, and the splash happens at that moment and at that place: the line reaching the wall is what splashes.
    - The words before it still hold: slower than in the first clips, highest at the highest points and smaller as they are lower, the wet stone as an afterimage.

## #2531

1. **Context** (the assistant's):

   Said in the session chat after playing the trial branch `trial-sizes-and-speed` with `tools/run.sh --day 1 --invincible --block 10x12 --up-the-screen 0.643 1`: blocks 10 tiles wide and 12 deep on the new streets, her speed up and down the screen at 0.643 of today's, with today's house fronts, vehicles and her walk of today.

2. **The note.**

   > on the branch the graphics are still old so judging the size doesn't really work. besides the player animation is sliding and the movement speed can be faster since everything is bigger now. I cannot really judge the city block size in this state

3. **Read as:** (the assistant's interpretation, not the player's words)

   - The size of a block can be judged only with the new graphics on it: the new house fronts and the vehicles of real size, and her walk in 32 pictures, whose feet do not slide going sideways.
   - She may walk faster than today, since the streets and blocks are bigger. How much is not said: a setting to try by playing, like the others. Whether the people and the cars get faster with her is not said either.
