# Playtest speckled-marmot — Prop people with some motion, and a parked van that fills its sidewalk

2026-12-19, the afternoon. Two notes the player said in the chat while looking at the page of pictures #2231 (pull request): captured as inbox #2418 and #2419. The quote blocks are the player's words; everything else is the assistant's.

## #2418

1. **Context** (the assistant's):

   Said in the chat on 2026-12-19, on its own. On the page #2231 at that time: the modelled benches beside a park path with people sitting on them (#2407), and the modelled streets of #2399 and #2408.

2. **The note.**

   > a note on prop NPCs (eg kids in the park, guy sitting on a bench, etc.) all of them should have some motion or animation. even if it's just a blink or something. it looks weird if there is no motion at all

3. **Read as:** (the assistant's interpretation, not the player's words)

   Every person (and animal) in the game who stands, sits or plays in one place as part of the scenery has at least a small motion of their own, today's and the ones being modelled: a blink, a breath, a turn of the head, a shifted leg. Those who share a picture do not move in step.

## #2419

1. **Context** (the assistant's):

   Said in the chat on 2026-12-19, of the delivery van driving on the road in the street pictures at the top of the page #2231 (`street.png` and `street-later.png` of #2399), right after it was explained that the rows of houses there do not show the agreed layout, that the van is driving and not parked, and that parked vans stand in the middle of the sidewalk.

2. **The note.**

   > the van on the road wouldn't fill the sidewalk if it was parking

3. **Read as:** (the assistant's interpretation, not the player's words)

   The van looks too narrow for a sidewalk of two tiles. By the plan its footprint is 32 of the 64 px of a sidewalk on a street running across, with 16 left on each side, and she needs 28 to pass: it blocks without filling. Whether that has to look fuller is open; it is judged in the picture of the four blocks made again with the new parts.

4. **Context** (the assistant's):

   Said in the chat on 2026-12-19 right after, completing the sentence.

5. **The player's words.**

   > in those pictures

6. **Context** (the assistant's):

   Said in the chat on 2026-12-19 right after, of the van and the sidewalk in those pictures.

7. **The player's words.**

   > that's fine as long as that's not what is actually being built

8. **Read as:** (the assistant's interpretation, not the player's words)

   The sizes in those pictures are the ones planned: the same van and the same sidewalk as in the four blocks (`8-four-blocks.png`), compared pixel by pixel. Only the rows of houses are not what is built. The player is told so and asked whether the van parked in the four blocks fills its sidewalk enough; until they answer, the open point stays open and no size is built on it (step I, the vehicles at real size, has not begun).

9. **Context** (the assistant's):

   Said in the chat on 2026-12-19. Answers "Does that van fill the sidewalk enough for you? If not, something could stand beside a parked van, like boxes or cones, so the strip is visibly taken. I'd try that before making the van bigger or the sidewalk narrower, because you've already picked those sizes.", with a link to `8-four-blocks.png`.

10. **The player's words.**

    > the same problem exists in the four square image. the horizontal van doesn't fill the sidewalk completely

11. **Read as:** (the assistant's interpretation, not the player's words)

    On a street running across, a parked van has to fill its sidewalk visibly, as it does on a street running up. How is open: it is shown to the player as pictures before step G of golden-pelican fixes the streets' sizes. Why it looks so: the picture shows ground running up the screen at 0.643 of its length, the van's 50 px of width as 32, while a sidewalk is 64 px on both kinds of street; so the sidewalk of a street running across is, in the world, half as wide again as that of a street running up.

12. **Context** (the assistant's):

    Said in the chat on 2026-12-19 right after "the horizontal van doesn't fill the sidewalk completely", of the same pictures. The models are seen by a camera with no vanishing point (orthographic), 40 degrees down: a height shows at 0.766 of its length and ground running up the screen at 0.643. The road of a street running across is planned two tiles wide (64 px) and that of a street running up three (96 px).

13. **The player's words.**

    > and horizontal streets are too narrow -- are you using an ortho transformation or do you do a perspective transformation?

14. **Read as:** (the assistant's interpretation, not the player's words)

    The road of a street running across looks too narrow: it gets wider on the screen, shown in the same sheet of pictures as the parked van. One way keeps the whole street at today's 192 px: a road of three tiles between two sidewalks of a tile and a half.

15. **Context** (the assistant's):

    Said in the chat on 2026-12-19 right after asking whether the transformation is orthographic or perspective, before that was answered.

16. **The player's words.**

    > with orthographic projection I think the horizontal / vertical divergence wouldn't happen anymore

17. **Read as:** (the assistant's interpretation, not the player's words)

    The player wants a vehicle to take the same room on a street running across as on one running up. The models are already seen without a vanishing point; the divergence comes from the camera's tilt, which shortens the ground running up the screen to 0.643, while the streets' tiles are drawn as if seen from straight above. It goes away when the vehicles' ground is drawn unshortened too (their depth 1 / 0.643, about 1.56 times as now), as the tiles are. That is a way of its own in the sheet of pictures.

18. **Context** (the assistant's):

    Said in the chat on 2026-12-19, answering the fix that was proposed: the ground of the vehicles drawn at the same scale as the tiles in both directions, and both roads 96 px wide, shown beside what is planned and two cheaper ways.

19. **The player's words.**

    > let's see how it looks
