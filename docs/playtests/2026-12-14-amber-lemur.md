# Playtest amber-lemur — Vehicles at real size on footprint streets, a smart camera, and clips on the pull request

2026-12-14.

## #2336

1. **Context** (the assistant's):

   Said in the chat on 2026-12-14 of the sections "The riot van", "The army truck" and "The moving vans" on the page #2231 (pull requests #2325, #2326, #2327), and of the size of vehicles beside people (inbox #2331, #2335). The assistant had just said that pictures of the same street with the vehicles at today's size, 15% bigger, 25% bigger and true size, and with parked trucks taking the whole or half the sidewalk, were being made.

   The first words of the note, "the riot van and army truck look good", answer the review items `2026-12-13-brisk-toad-azure-newt` (the riot van) and `2026-12-13-brisk-toad-gentle-pelican` (the army truck).

2. **The note.**

   > the riot van and army truck look good. moving truck I will need another look later once we settle the size. let's focus on the size first. take a few example placements and try out different sizes with people comparisons. maybe also try different sidewalk and road sizes. then put them up for comparison

3. **Read as:** (the assistant's interpretation, not the player's words)

   - The riot van and the army truck are a yes as shown. The moving vans wait until the size is settled.
   - The size comes before the other vehicle work: several example places in the game, each at several sizes of the vehicles with people beside them, some also with wider sidewalks and roads, put side by side for the player to compare.

4. **Context** (the assistant's):

   Said in the chat on 2026-12-14 in answer to the assistant's "One thing to keep in mind: bigger vehicles alone are a fairly contained change. Wider streets affect the whole city: the size of the map, how long it takes to cross, and how much you see on the screen. I'll list what each width would mean next to the pictures."

5. **The player's words.**

   > changing the sidewalk and road sizes _is_ a possibility. the overall placement logic will still stay the same and blocked paths will still be blocked the same way. only thing will be the noise impact but we can figure that out once we decide on the right sizes

6. **Read as:** (the assistant's interpretation, not the player's words)

   - Wider sidewalks and roads are open as a choice; the sizes are picked by how they look first.
   - Whatever sizes are picked, where things are placed and which paths they block stay as they are: what shuts a sidewalk or a street today shuts it afterwards too.
   - How far noise reaches, against wider streets, is settled after the sizes.

7. **Context** (the assistant's):

   Two messages in a row in the chat on 2026-12-14, on the size sheets of pull request #2338 (commit 0c8f711b0) on the page #2231: five places at A (vehicles and street as today), B (vehicles 25% larger, street as today), J (vehicles one and a half times as large, road one and a half times as wide, sidewalk as today) and F (real size beside people, 1.9 times today, road twice as wide, sidewalk as today). The assistant had asked which letter looks right, its pick being J.

8. **The player's words.**

   > we can do true sized cars. right now the top half of the car is still fully on the road. this is not necessary. only the footprint of the car counts. but I would suggest increasing the sidewalk side a bit
   >
   > and I guess the road needs to be a bit bigger, too

9. **Read as:** (the assistant's interpretation, not the player's words)

   - The vehicles take their real size beside people, F's and not J's.
   - On the road only the ground a vehicle stands on has to fit its lane; its roof may be drawn over what lies behind it (the curb, the sidewalk, the other lane), so the road need not be twice as wide.
   - The sidewalk gets somewhat wider than today, and the road somewhat wider than today. How much is not said: shown at two or three widths to choose from.

10. **Context** (the assistant's):

    Said in the chat on 2026-12-15 right after choosing true-size vehicles placed by their footprint, with a somewhat wider sidewalk and road (the comment before this one).

11. **The player's words.**

    > main test I guess is walking horizontally can we still see both street sides in full? vertical will always work because there is more room

12. **Read as:** (the assistant's interpretation, not the player's words)

    - A width of the street passes when, as she walks along a street that runs across the screen, both sidewalks are seen whole.
    - Worked out from the code: the screen shows 640 by 360 of the game's pixels with her in the middle (zoom 2), so 180 above and below her. Today's street is 192 from house to house and just passes from the house wall (178). With sidewalks of 80 and lanes of 48 the street is 256, which fits the screen's 360, but not around her: from the middle of her sidewalk 36 of the far sidewalk's 80 are cut, at the house wall 62. A camera that moves toward the middle of the street while she walks along it would show all of it without making anything smaller; zooming out to 1.5 would too, and makes everything a quarter smaller. Neither is decided.

13. **Context** (the assistant's):

    Said in the chat on 2026-12-15 in answer to the assistant's plan of three street widths with real-size cars (roads one and a half and one and three quarter times today's) and to its numbers on what the screen shows of a wider street.

14. **The player's words.**

    > the road needs only be so large to fit the footprint of the cars next to each other + plus the yellow line. no margin over that needed, really

15. **Read as:** (the assistant's interpretation, not the player's words)

    - The road's width is two cars' footprints side by side and the yellow line between them, with no room beyond that.
    - "The cars" are the crowd's cars; the wider fire truck may reach over the line or the curb a little. (The assistant's reading.)

16. **Context** (the assistant's):

    Said in the chat on 2026-12-15 in answer to the assistant's two ways to keep both sidewalks of a wider street in view while she walks along it: the camera moves toward the middle of the street (the assistant's pick), or the view is zoomed out and everything gets about 25% smaller.

17. **The player's words.**

    > we can move the camera smartly and keep things in view that matter

18. **Read as:** (the assistant's interpretation, not the player's words)

    - The view is not zoomed out; the camera moves, and more than toward the street's middle alone: it keeps in view what matters at the moment.
    - What matters is not listed by the player. Proposed by the assistant: both sidewalks of the street she walks along; the far side and the cars that come when she is about to cross; what is after her or warns her; the red arrow's goal when it is near. Moves are slow and even, so that the picture never swims.

19. **Context** (the assistant's):

    Said right after "we can move the camera smartly and keep things in view that matter" (the comment before this one), as an example of it.

20. **The player's words.**

    > like moving it towards the middle etc

21. **Context** (the assistant's):

    Said in the chat on 2026-12-15, on the camera that moves and keeps in view what matters (the comments before this one). The assistant had listed what it would keep in view: both sidewalks in full while she walks along a street, by moving toward the street's middle; the other side and the cars coming when she is about to cross; the danger and the way out when something is after her; the place the red arrow points to once it is close; slow and smooth, danger first.

22. **The player's words.**

    > when the player steers towards an alley it can move up and won't have to show the other side of the street anymore

23. **Read as:** (the assistant's interpretation, not the player's words)

    - Where she steers decides what is shown: steering toward an alley, the camera leaves the street's middle and moves up (the way she goes) to show the alley, and the far side of the street may go out of view.

24. **Context** (the assistant's):

    Said right after "when the player steers towards an alley it can move up and won't have to show the other side of the street anymore" (the comment before this one).

25. **The player's words.**

    > (assuming the alley goes up in this example)

26. **Context** (the assistant's):

    Said in the chat on 2026-12-15 while the sheets of the sidewalk's width (N as today, K 25% wider, L one and a half times as wide; real-size vehicles on a road for two cars and the yellow line) were being put on the page #2231.

27. **The player's words.**

    > so for a van to block the sidewalk it will need to block the whole sidewalk. plus a tiny margin that is not enough to walk past? that's kind of the size of sidewalk we need to aim for. again only consider bounding boxes / foot prints

28. **Read as:** (the assistant's interpretation, not the player's words)

    - The sidewalk's width follows from the van: the ground a real-size van stands on, plus a margin too small for her to walk past. Roofs do not count, for the sidewalk as for the road.
    - In numbers (the assistant's): the delivery truck stands on 50 pixels across a sidewalk on a street running up the picture, and she needs 28, so a sidewalk of 64, today's, leaves 14 and is shut. On a street running across it stands on about 32 of the sidewalk's depth, since the picture shortens it; today's 64 leaves 32 there when the truck stands right at the curb, which is just enough for her, and is shut when it stands 8 pixels in from the curb. By the same footprints two cars and the line need 96 on a street running up and 64, today's road, on a street running across.

29. **Context** (the assistant's):

    Said in the chat on 2026-12-15 in answer to the assistant's plan, counting footprints only: sidewalks stay as wide as today (64) everywhere; a street going sideways keeps today's road (64), so it stays exactly as big as today, and the vans on it stand a few pixels in from the curb so that she cannot pass; a street going up the screen gets a road one and a half times as wide (96); real-size vehicles; the repair van's manhole goes behind the van on streets going up; the camera is still made smart, for alleys and danger. The assistant had said that it is being drawn with the footprints marked on the ground.

30. **The player's words.**

    > I like the plan. let's see it

31. **Context** (the assistant's):

    Said in the chat on 2026-12-15 after the assistant listed two open points on the page #2231: the street plan Q (real-size vehicles, today's sidewalk, a wider road only on streets running up the screen) and the men getting in and out of vehicles (#2341, which includes the abduction of a passer-by); the player had just said yes to the crash drivers' arguing animation (#2342).

32. **The player's words.**

    > judging the abduction or full argument (not only the animations) or anything right now needs the sizes to be fixed / correct

33. **Read as:** (the assistant's interpretation, not the player's words)

    - Nothing involving vehicles is judged before the sizes are right in the game: the abduction scene, the crash as a whole, and the rest wait for the vehicles at real size on the planned streets. The yes to the arguing is to its animation only.
    - So the sizes come first: plan Q ("I like the plan. let's see it") is designed and built into the game next; #2341 and #2342 do not merge on a look until they can be seen at the right sizes.

34. **Context** (the assistant's):

    Said in the chat on 2026-12-15 after the assistant said that the plan Q (real-size vehicles, today's sidewalk, a wider road only on streets running up the screen) is being designed for the game by two planners, and that blocking stays exactly as today.

35. **The player's words.**

    > one thing is if it's blocking it should actually block. place the objects on the sidewalk in a way that the player can't pass

36. **Read as:** (the assistant's interpretation, not the player's words)

    - A thing that blocks the sidewalk in the rules is placed so that, by its footprint on the ground, she cannot pass it in the picture either: no gap beside it, toward the curb or the house, wide enough for her (28). The plan's 8 px from the curb on a street running across is one case; the rule holds for every blocking object, vehicles and others.

37. **Context** (the assistant's):

    Said in the chat on 2026-12-15 right after "one thing is if it's blocking it should actually block. place the objects on the sidewalk in a way that the player can't pass", and the assistant's answer that the plan Q stands a van at the curb 8 px in from the curb on a street running across so that it leaves 24 of the 28 she needs.

38. **The player's words.**

    > the car crash single pedestrian lane on each side is fine. but for example the van should be placed in the middle

39. **Read as:** (the assistant's interpretation, not the player's words)

    - The crash, which shuts the road, may keep one lane a person wide on each side for walkers, as it does.
    - A van that blocks the sidewalk stands in the middle of the sidewalk (its footprint centered between curb and house), not 8 px in from the curb: on a street running across it stands on about 32 of 64 and leaves about 16 on each side, on a street running up 50 of 64 and about 7 on each side, so no side is passable. Its roof may reach over the curb or the road as before.

40. **Context** (the assistant's):

    Said in the chat on 2026-12-15 right after "the car crash single pedestrian lane on each side is fine. but for example the van should be placed in the middle", and the assistant's answer that a van blocking the sidewalk stands in the middle of it, leaving about 16 on each side across and about 7 up.

41. **The player's words.**

    > unless curbside van is large enough to block the full sidewalk

42. **Read as:** (the assistant's interpretation, not the player's words)

    - A van stands at the curb where its footprint there already leaves no passable gap toward the house (less than her 28); it is centered on the sidewalk only where at the curb it would leave a gap she could pass. On a street running up the delivery truck at the curb leaves 14 and stays at the curb; on a street running across it would leave 32 and is centered.

43. **Context** (the assistant's):

    Said in the chat on 2026-12-15 after the player's rules for blocking (a blocking object leaves no passable gap; a van centered on the sidewalk unless at the curb it already blocks the whole sidewalk), while the design for real-size vehicles on the planned streets (plan Q) was being drawn up by two planners.

44. **The player's words.**

    > show all objects we did so far in their new size with animation

## #2340

1. **Context** (the assistant's):

   Said in the chat on 2026-12-14 of the picture "Both parents, before and new, from the side and walking toward us" on the page #2231 (pull request #2311, `wheels-and-bar.png`, commit d5581e2b4): both modelled parents with the modelled stroller, which is 7% smaller so that its wheels and the shoes are level, and has no black bar over the hood when they walk toward the viewer.

2. **The note.**

   > the new parents look good

## #2343

1. **Context** (the assistant's):

   Said in the chat on 2026-12-15 after the assistant put the videos of two pieces of work into the Dropbox folder nappy-photos as MP4s: men getting in and out of vehicles at full size (#2341) and the car crash whose two drivers argue (#2342, cars still at today's size). The plan for real-size vehicles on the streets (sidewalk as today, road as today on a street running across, one and a half times as wide on a street running up) was on the page #2231 with "Does Q look right?" asked.

2. **The note.**

   > why did you place them in the dropbox folder? let's use the PR? I think we need to see this with the new sizes.

3. **Read as:** (the assistant's interpretation, not the player's words)

   - Clips for the player go on the pull request (embedded there, and on the page #2231), not into the Dropbox.
   - The crash is shown again with the vehicles at real size on the planned streets before it is judged.

4. **Context** (the assistant's):

   Said in the chat on 2026-12-15 right after the previous words, about the car crash's two drivers arguing on the road (#2342, seen at today's size): one points while the other throws his arms up, taking turns; two onlookers, one filming with a phone, one with a hand to the mouth; steam from the red car's hood.

5. **The player's words.**

   > oh, I like the arguing

6. **Context** (the assistant's):

   Said in the chat on 2026-12-15 right after "oh, I like the arguing", while the page #2231 had just been given the clips of men getting in and out of vehicles (#2341) beside the plan Q for real-size vehicles on the streets (#2338). Which of the two it answers was not yet certain when captured.

7. **The player's words.**

   > looks good

8. **Context** (the assistant's):

   Said in the chat on 2026-12-15 in answer to the assistant's question: "When you said 'looks good', did you mean the street plan (real-size vehicles, today's sidewalk, wider road only on streets going up the screen), or the men getting in and out of vehicles?"

9. **The player's words.**

   > looks good refers to the car crash arguing

10. **Read as:** (the assistant's interpretation, not the player's words)

    - The car crash with its two drivers arguing (#2342) has the player's yes; it is re-rendered at real size before it merges. The street plan Q and the men getting in and out of vehicles (#2341) are still open.
