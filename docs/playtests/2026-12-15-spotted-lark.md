# Playtest spotted-lark — The sidewalk, the block, the van in its middle, the thumbs, the tower and the shop fronts

2026-12-15. Said in the orchestrating session's chat while the player looked at the first pictures of the bigger city on the page #2231. The notes are the player's (captured as inbox #2367, #2368, #2369 and #2370); the quote blocks are their words, in the order they were said within each note.

## #2367

1. **Context** (the assistant's):

   Said after the session's message about the pictures of the bigger city (the page #2231), which asked:

   "How wide should the sidewalk be, two tiles or three? I'd still pick two, but only because you asked for a parked van to block its sidewalk, and three gives that up on streets running across. The step that changes the streets waits for this answer."

   and said of three tiles: "I said that with three tiles almost a third of the other sidewalk is off the screen. That's only true with today's camera. The camera you already agreed to, which moves toward the middle of the street, can bring it back. So three tiles need that camera and two don't."

   "Still" points back to inbox #2349 in woolly-elk: "the controls of the game with the camera change now are on top of the other sidewalk which is probably fine but how would it work when the player walks on the lower sidewalk?"

2. **The note.**

   > my question is still what happens if the player is on the lower sidewalk. their thumbs are surely gonna block most of the important screen

3. **Read as:** (the assistant's interpretation, not the player's words)

   A requirement on the camera, and a worry that bears on the sidewalk's width: on the lower sidewalk of a street running across, her own sidewalk and what comes at her along it must not lie under the two rings or the thumbs on them. "The important screen" is her sidewalk ahead of her and behind her, the road and the far sidewalk.

4. **Note** (the assistant's):

   What the code's numbers give, in world px from the screen's middle (the view is 640 by 360; the rings' centers stand 60 below the middle and 200 to each side, radius 24, so their top is 36 below; she walks in the middle of the lower sidewalk):

   - Two tiles, the camera on her as today: the street reaches from 160 above to 32 below. Both sidewalks are in view and above the rings; the thumbs lie on the roofs of the block below.
   - Two tiles, the camera on the street's middle: her sidewalk lies 32 to 96 below, the rings 36 to 84: her own sidewalk, 200 px ahead of her and behind her, is under the thumbs. So "toward the middle" must not hold on the lower sidewalk.
   - Three tiles, the camera on her: the street reaches from 208 above to 48 below: 28 px of the far sidewalk are off the screen and 12 px of hers reach under the rings' tops.
   - Three tiles fit above the rings only with the rings 100 below the middle (80 px of the 720 lower than today) and the camera held there: 180 and 76 make 256, the street's exact width.

   Conclusion, the session's: the camera never brings her sidewalk under the rings; on a street running across it keeps the street's lower edge above them. This goes into the entry leafy-moose, the camera that keeps in view what matters, and the lower rings into bouncy-penguin. A picture with the thumbs drawn in is ordered on #2366.

## #2368

1. **Context** (the assistant's):

   Said while looking at the pictures of one corner of the bigger city (the page #2231; the pull request #2366), where the water tower stands 128 px tall on the shops' roof, about half its real size, its wooden tank banded by hoops. Follows inbox #2360 in sunny-dolphin ("scale water towers down a bit"), which the entry quiet-gecko holds.

2. **The note.**

   > take one segment out of the water tower

3. **Read as:** (the assistant's interpretation, not the player's words)

   The tank is one of the sections between two hoops shorter; its width, its legs and its roof stay, so the whole tower comes down by that section's height.

## #2369

1. **Context** (the assistant's):

   The answer to the board's question sidewalk-two-or-three-tiles ("does the sidewalk stay two tiles wide, the width a real-size van shuts, or become three as in your sketch?"), said while looking at the pictures of one corner of the bigger city on the page #2231: the second has sidewalks of two tiles, the third of three, with a delivery van in the middle of the sidewalk of the street running across and her walking past it.

   The message before it had told the player: "with three tiles she can pass a van only on streets running across the screen. On streets running up, the van still blocks, because it leaves 23 px on each side and she needs 28." And: "I'd still pick two, but only because you asked for a parked van to block its sidewalk, and three gives that up on streets running across."

2. **The note.**

   > three tile sidewalk with the van parked in the middle looks better

3. **Read as:** (the assistant's interpretation, not the player's words)

   The player chooses three tiles (96 px), with a parked vehicle in the middle of the sidewalk. On a street running across she walks past it there, so it no longer shuts that sidewalk; this takes the place of "for a van to block the sidewalk it will need to block the whole sidewalk" (inbox #2336 in amber-lemur) for those streets. "Looks better" is read as the choice and not only as a remark on the picture, open to the player's correction.

4. **Context** (the assistant's):

   Two messages, one after the other, about the pictures of the bigger city on the page #2231. They answer "Which block length looks right: 10, 12 or 16 tiles? I'd pick 12; today's blocks are 8." The picture they speak of shows three whole game screens with blocks of 10, 12 and 16 tiles, all with sidewalks two tiles wide. Between the words above in this note and these, the player asked "what does horizontal look like with three? I only see two tiles. and there is no horizontal van", was shown the street running across with two and with three tiles and a van on the far sidewalk, and was asked: "Now that you've seen the street running across, do you still want three-tile sidewalks?" That question is not answered by these words.

5. **The player's words.**

   > with the two tile wide sidewalk I like the 10 tile blocks
   >
   > not sure how it'll be with 3 tiles wide

6. **Read as:** (the assistant's interpretation, not the player's words)

   With sidewalks of two tiles the block is 10 tiles and not the plan's 12. With three tiles the block's length is undecided until they have seen it, and so is the sidewalk's width.

7. **Context** (the assistant's):

   The decision on the sidewalk's width and the block's length, after the pictures on the page #2231 and after being asked: "Do you want sidewalks of two or three tiles, now that you've seen the street running across?" and "Which block length goes with it?" It takes the place of "three tile sidewalk with the van parked in the middle looks better", the first words of this note. In the picture with two-tile sidewalks the van on the street running across stood in the middle and the one on the street running up stood at the curb.

8. **The player's words.**

   > okay, let's do 2 tiles both directions, 10 tiles long. make sure the van is in the _middle_ of the sidewalk otherwise it looks odd

9. **Read as:** (the assistant's interpretation, not the player's words)

   Sidewalks of two tiles on both kinds of street, blocks of 10 tiles, and every parked vehicle in the middle of its sidewalk, on both kinds of street. The plan's rule that stands a vehicle at the curb where that leaves 20 px or less goes, and so does the exception read from inbox #2336 ("unless curbside van is large enough to block the full sidewalk").

10. **The player's words.**

    > middle based on the bounding box / footprint, not overall sprite

11. **Read as:** (the assistant's interpretation, not the player's words)

    The middle of a parked vehicle's footprint, the ground its wheels stand on, lies on the middle of the sidewalk. The roof, the shadow and the mirrors do not count.

12. **The player's words.**

    > middle of the sidewalk as in middle of two tiles, not the center of 10 tiles in the block. just to clarify
    >
    > can you show me four adjacent (in a square) blocks with various things notably vans parking horizontal and vertical

13. **Read as:** (the assistant's interpretation, not the player's words)

    The middle across the sidewalk's width; where along the block a vehicle stands is free. The picture of four blocks is ordered on #2366.

## #2370

1. **Context** (the assistant's):

   Said while looking at the rough pictures of the bigger city on the page #2231 (#2366). What is in their model: the wood of the front, the awning, the posts and the goods in the window are solid pieces; the shop window is a box 14 px deep. Laid on as thin flat layers: both doors, with nothing behind their glass; every window over the shops, a flat color for the glass and for the light in it; the shine on the glass, painted as stripes; the sign, a plain board. The brief had asked for rough parts. The player's standing rule is in sandy-heron: "don't skimp on models we don't need to worry about complexity of the model since it's rendered anyway" and "not cheaping out beforehand".

2. **The note.**

   > did you model the shop fronts properly or did you do the cheapout again, like with the delivery van back then?

3. **Read as:** (the assistant's interpretation, not the player's words)

   The fronts are modelled in full before they are shown for a yes: shops with a room behind the glass and the door, goods and fittings in it, doors and windows with real frames, panes and depth, and light that comes from inside.

## Where the notes were filed

(The assistant's, not the player's words.)

- #2367: the entry quiet-beaver, "Her sidewalk never lies under the thumbs".
- #2368: no entry of its own. It is one more word on the towers' size, which the entry quiet-gecko, "Water towers smaller than true scale", holds; the shorter tower is drawn first on the pictures of #2366.
- #2369: no entry of its own. It answers the question `sidewalk-two-or-three-tiles` of the entry sandy-penguin, "The city drawn and modelled at people's scale", whose README carries the decision; the plan's numbers for a block of 12 and its rule for a vehicle at the curb are worked out again for it. The picture of four blocks is drawn on #2366.
- #2370: the entry azure-lynx, "The shop fronts and house fronts modelled in full".
