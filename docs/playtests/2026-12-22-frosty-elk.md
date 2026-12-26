# Playtest frosty-elk — Houses of one to three floors, an escape of two hallways, no car ever over her, and the obstacles on the intro's way

2026-12-22.

Six notes from the session chat, filed from the inbox, said while the player went through the page of
new models, pull request #2231, and the questions put beside it. All that is quoted is a note's `>`
lines; the rest is the assistant's.

**Where a later word changes an earlier one, the later one counts:** where the parked vans stand moves
twice in #2572, and its last word is explained in #2575; what a car does to her beside them is #2575's.

**The review item these words answer** is not on `main`: it is quiet-bunny's, on the branch of pull
request #2316 (is this the sewer crew's repair van, and may it take the place of today's?), answered
in #2572 with a yes, and it goes in that pull request.

**#2571 has no entry of its own**: the wet stone is grassy-marten's (wherever water or splash was on the
sea wall the stone is wet), which is being built. The darkest wet stone is 0.35 and it takes about 20 s
to dry, in place of the assistant's picks there of 28 percent and 8 s. The question at its end is
answered by that entry's own rule, a spot covered again later dries later: yes, a new splash on the
same spot starts its time again.

## #2568

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, in answer to: "The house with the large bare roof (picture "Four blocks, 10 by 12"): does it bother you? I would give houses like that another floor." The bare roof is the house at the lower right of that picture (pull request #2231): two floors, a roof about 8 rows deep with a water tower. Her home, at the upper right, has a ground floor and two floors above it there and on the trial branch (`City.HOME_BUILDING_WALL_ROWS` 6 rows, a floor is two rows on the city at people's scale), over a front garden of two rows, with a roof four rows deep: 12 rows, the block's whole depth. The escape has the ground floor and three hallways above it. Earlier words: "okay let's keep the number of floors", "also on the outside", after "two hallways only" and "hmm, but the pursuer won't work" (PLAYTEST-136).

2. **The note.**

   > which one is the one with the bare roof? I noticed home doesn't have the right amount of floors anymore -- maybe we need to change escape?

3. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, in answer to four open questions, among them: "The house with the bare roof (bottom right in "Four blocks, 10 by 12"): does it bother you? I would give houses like that another floor." and "Escape with two hallways instead of three: yes or no? The front of her home only shows three floors with the bigger floors, while the escape has four." Before, the assistant had shown two ways for her home: change the escape, or four floors outside with two rows of roof left.

4. **The player's words.**

   > two floor buildings are okay (the bare roof one). I think one to three floors are okay. four might be too much

5. **Read as:** (the assistant's interpretation, not the player's words)

   - The house with the bare roof stays as it is: no extra floor.
   - Ordinary buildings have one to three floors. Of the kinds of today, only public buildings are rolled with four (`_HEIGHT_TILES`, three or four): they get three at most. The big building of five or six, which is there to be found by, is the assistant's pick to keep, open to the player's overturn, since "might" leaves it open and no word names it.
   - Her home keeps three floors outside, the ground floor and two above. Then the escape follows, as the player had suggested ("maybe we need to change escape?"), and has two hallways above the lobby. It takes the place of "okay let's keep the number of floors" (PLAYTEST-136), said when a floor was half as high. The masked man still works: the rubble shuts the right side of her floor, the fire stands in the last flight of the left stairs, so she crosses the floor below to the right side, where he comes up (the assistant's way, first offered in PLAYTEST-136).

6. **Note** (the assistant's):

   Tried on a prototype (branch feature-the-escape-has-two-hallways, 91f0ab06e, unfinished) with two hallways:
   - A, rubble on the right of her floor and the fire in the last flight of the left stairs (the assistant's first pick): the masked man becomes one she waits out in the doorway, so the run is gone ("player should have to run to the door", inbox #764 in minty-lemur), and so is the second change of side ("then the pursuing guy should respawn forcing to switch the side again", PLAYTEST-94), since the right stairs are the only way down.
   - B, no rubble and the fire in the top flight of the left stairs: she crosses her hallway to the right stairs, runs from him to the door of the floor below and crosses to the left stairs. On the three lines tried every walker is caught and every runner gets through. It gives up "the top floor right side should be completely blocked off with rubble" (PLAYTEST-94), and she can go right without having seen the fire.
   Either way the building takes about 27 to 29 s in place of 34. The choice drops something the player asked for, so it is asked: A, B, or three hallways as now.

7. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, in answer to: "Escape: A, B or C? A: two hallways with the rubble on her floor, but no running from the masked man and no second switch. B: two hallways with the running and the second switch, but no rubble. The fire is at the top of the left stairs instead. C: three hallways like now, one more floor than the front of her home shows."

8. **The player's words.**

   > two hallways forced left side first which has a fire. second you enter in the middle and the man chases from the top floor

9. **Read as:** (the assistant's interpretation, not the player's words)

   A way of the player's own, none of the three. Two hallways above the lobby. On her floor the right side stays shut (the rubble), so she has to take the left stairs first; they have the fire below the next floor, so she leaves them there and crosses that hallway. She enters the right stairs in their middle, and the masked man comes down them from the top floor after her, so she runs down to the lobby's door. So the run stays, the rubble stays, and the second change of side ("forcing to switch the side again", PLAYTEST-94) goes, with the man's coming back for it. "don't place him higher up" (inbox #764 in minty-lemur) was said of a man who ran up at her, and this takes its place.

## #2570

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, about the picture "Four blocks, 10 by 12" (pull request #2231): in the block at the lower left the shop with the green front stands before a higher house. Its flat roof has a light raised edge on its north side too, right in front of the blank brick wall of the house behind it.

2. **The note.**

   > in the bottom left the green store roof should connect to the building behind
   > otherwise it looks like there is an alley between the buildings

3. **Read as:** (the assistant's interpretation, not the player's words)

   Where a low building stands right against a higher one behind it, its roof runs up to that wall and has no raised edge there, so the two read as one house and no way between them. Only an edge with open ground behind it has the raised edge.

4. **Note** (the assistant's):

   The game does more than this already, by an earlier word of the player's (PLAYTEST-138: "it would be easier to just extend the roof from the bottom building above to the roof of the top building"; the record M203, `City.assign_roof_extensions()`): where nobody can stand before the house behind, the front house's roof runs on up to the roof of the house behind, so no wall shows between them. The picture "Four blocks, 10 by 12" was laid by a script that leaves this out. To check with the higher floors: that the roof covers the whole front behind it, and whether the raised edge it still has between two roofs ("that lip is the real, visible step") reads as a gap.

5. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, quoting the assistant's answer on the green shop of the picture "Four blocks, 10 by 12": the shop has one floor, the house behind it two. The answer had said that the game runs the front house's roof up to the roof of the house behind, whatever their heights (`City.assign_roof_extensions()` covers the whole wall behind).

6. **The player's words.**

   > where nobody can stand between two houses, the front house's roof
   >   simply runs on up to the roof of the one behind. -- well that wouldn't be correct here. here it would need one floor to get to the same level as the other roof

7. **Read as:** (the assistant's interpretation, not the player's words)

   A roof runs up the wall behind it only as far as its own house is high, a floor for each floor: before a house of the same height the two roofs meet; before a higher one the roof ends where that house's wall goes on, and its upper floors show with their windows. No raised edge where the roof meets a wall, or the two read as an alley apart. It narrows "extend the roof from the bottom building above to the roof of the top building" (PLAYTEST-138) to houses of one height; before a lower house the roof covers all of it, as today.

## #2571

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, in answer to: "Wet stone: 0.35, 0.28 or 0.2? I would go with 0.28. The picture is at the top of #2231." (the wet stone at the bulkhead, how dark it is at most; the drying had been asked to take longer, and the assistant had picked 8 s). Belongs to the entry grassy-marten.

2. **The note.**

   > we can do 0.35 for wet if the drying takes like 20s or so?

3. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, about the clips "Wet 20 seconds" on pull request #2231 (docs/evidence/calm-osprey-touch-and-wet-2026-12-21 at 534f83af9): the wet stone at 0.35, dry after 20 s.

4. **The player's words.**

   > water looks good -- the timer gets reset when a new splash hits at the same spot, right?

## #2572

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, about the section "New: the sewer worker goes up and down, and the repair van" at the top of pull request #2231 (pull request #2316, and the clips of `art-silver-alpaca-the-worker-goes-up-and-down` at 652b13ea7). In the clip "Sewer worker, game size" the van on the street running across stands 12 px lower than the middle of the upper sidewalk, the one on the street running up in the middle. In the picture "Repair van, close" it stands in the middle of the upper sidewalk. The questions were: "Does he look right? And yes or no to the van with its site?"

2. **The note.**

   > Sewer worker, game size -- correct position -- assuming it passes the sneak test (you get hit by a car if you try to sneak past) otherwise looks good. Repair van, close has the wrong position

3. **Note** (the assistant's):

   The sneak test for this van, 54.4 px wide as the moving van (from #2511's code, a car striking as wide as it is drawn): on the street running across, 12 px lower than the middle, her middle is 7.5 px past the curb, hit from 9 on: not passed, by 1.5 px. At 14 px lower it is 9.5: passed. On the street running up, in the middle, 1.2 px past the curb, hit from 8.6 on: not passed; 9 px closer to the street 10.2: passed. Its site is 59.5 px wide and passes in both places. So the van stands at 14 px lower and 9 px closer, as sunny-hare says for every parked vehicle.

4. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, about the clip "Repair van at the curb, game size" at the top of pull request #2231 (842642875): the van 14 px lower than the middle of the upper sidewalk on the street running across, and 9 px closer to the street than the middle on the street running up. The clip they had called "correct position" before had it 12 px lower and in the middle.

5. **The player's words.**

   > Repair van at the curb, game size
   >
   >  -- hmm, this leaves a gap on the other side vertically and horizontally it is parked on the curbstone. is there another way to pass the sneak test?

6. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, about the pictures "Cones on the sidewalk" and "Cones on the road" at the top of pull request #2231 (docs/evidence/repair-van-with-cones-2026-12-22 at f3f19fc31): the repair van 12 px lower than the middle of the upper sidewalk on the street running across and in the middle on the street running up, with a row of cones along its street side. The assistant had picked the sidewalk, since on the road of the street running up a car brushes the cones. A second question, whether the other parked vehicles (the moving van and the like) stay at C and get cones too in place of the 2 px that put them on the curbstone, was asked beside it and not answered here.

7. **The player's words.**

   > Cones on the road it is. draw one of them tipped over and it's perfect

8. **Read as:** (the assistant's interpretation, not the player's words)

   The repair van goes back to the places called right before, and the cones stand on the road beside the curb along its street side, one of them lying on its side. They are in her way like the van, so she goes round them on the road, where a car hits her.

9. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, in answer to: "Should the other parked vans get cones too?" (in place of standing 2 px lower than C on the upper sidewalk of a street running across, which the assistant had said puts them on the curbstone).

10. **The player's words.**

    > can you show other parked vans on their sneak save position? I remember they didn't have the gap problem. but let's look again. cones make sense for the sewer van

11. **Context** (the assistant's):

    Said in the session chat on 2026-12-22, in answer to: "do the other parked vans look right to you where they are now?", about "Parked vans, both streets" on pull request #2231 (docs/evidence/parked-vans-where-a-car-hits-her-2026-12-22 at e18bb0f44): 14 px lower than the middle of the upper sidewalk, 6 px lower on the lower one, 9 px closer to the street on a street running up, where a strip of about 22 px is left at the wall.

12. **The player's words.**

    > 22pixel gap is okay. it clearly doesn't allow for squeezing through

13. **Context** (the assistant's):

    Said in the session chat on 2026-12-22, right after the parked vans were called settled, 9 px closer to the street on a street running up and 14 px lower than the middle on the upper sidewalk of a street running across.

14. **The player's words.**

    > or actually can we move it back but just extend the car hitbox to the side a bit? getting clipped by a car is not great

15. **Read as:** (the assistant's interpretation, not the player's words)

    The parked vehicles go back: the middle of the sidewalk on a street running up, and C (12 px lower than the middle, without the 2 px more) on the upper sidewalk of a street running across; B on the lower sidewalk stays. In exchange a car hits her as soon as it touches her body. Today it hits only when its box, 14 px either side of its line, covers her middle (`CarStrike.covers()`), so a car can drive through up to 14 px of her and nothing happens.

16. **Note** (the assistant's):

    By the sums of sunny-hare: a car's side passes 8.6 px (up) and 9 px (across) from the curb and she is 14 px to each side of her middle, so it touches her once her middle is past the curb at all. Pressed against a van in the middle of a sidewalk on a street running up her middle is 1.2 px past the curb, at C 7.5 px: hit in both. The assistant's picks, open to overturn: nobody whose middle is still on the sidewalk is hit, so walking along the curb stays safe; the wider strike holds on every road, crossings too, where the horn's lead and the cars' stopping for her are measured again before it is kept. It takes the place of the 2 px, of the 9 px and of "strikes as wide as it is drawn" in sunny-hare.

## #2573

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, quoting the assistant's list of what comes next on pull request #2231 (day 1's opening shot: the camera travels from the tutorial park back to her door). The entry round-llama holds the people on the way.

2. **The note.**

   > The intro with a longer rest and people all the way -- not only that it should also show all the correct obstacles on the way

3. **Read as:** (the assistant's interpretation, not the player's words)

   Everything that stands on the way she will walk that morning is in the picture as the camera passes: the parked vehicles, the works, the closures, the lesson's own obstacles, at the places and in the state she meets them in, and none appears or goes in view.

4. **Context** (the assistant's):

   Said right after, about the obstacles the opening shot is to show on the way.

5. **The player's words.**

   > if there's a dog walker the dog walker can just spawn new at the original position when the player comes by

6. **Read as:** (the assistant's interpretation, not the player's words)

   What moves in the shot is only shown: it goes with the shot, out of view, and she meets it that morning new, from its planned place and beginning, as if there had been no shot.

## #2575

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, in answer to the assistant's reading of "can we move it back but just extend the car hitbox to the side a bit?": the vans back to the middle on a street running up, to C without the 2 px on the upper sidewalk of a street running across, B on the lower one; a car hits her as soon as it touches her; and, as the assistant's own limit, "as long as she's walking on the sidewalk, no car hits her, even right at the curb".

2. **The note.**

   > move it back -- means move the vans to the position we initially agreed upon. yeah no a car should not be allowed to overlap her at all. the only time it is okay for her to touch a car is 1) the car is not moving 2) she touches the back. everything else should be lethal immediately

3. **Context** (the assistant's):

   Said right after, before the assistant had answered.

4. **The player's words.**

   > a car also shouldn't start moving if she would touch it

5. **Read as:** (the assistant's interpretation, not the player's words)

   - The vans: the middle of the sidewalk on a street running up, C on the upper and B on the lower sidewalk of a street running across.
   - No picture of a car ever lies over her. She is stopped by a car as by a wall where touching it is harmless: a car that does not move, and the back of any car. Touching a moving car anywhere else, its front or its side, whoever moved into whom, ends the day at once.
   - A standing car does not set off while she touches it or stands where it would touch her.
   - The assistant's own limit, that nobody on the sidewalk is ever hit, was turned down ("a car should not be allowed to overlap her at all", "everything else should be lethal immediately").

6. **Note** (the assistant's):

   What it meets in the code (#2511's branch): a car kills only from its centre forward, 14 px either side of its line, over 20 px a second, and only by where her middle is (`CarStrike`); a crowd car has no body at all, so she walks through a standing one. It replaces the decision of the record grassy-alpaca (a crowd car is lethal only in front of it while it drives). Open for the builder, to be measured: on the new streets a car's side passes 9 px from the curb and she is 14 px to each side, so somebody walking on the last 5 px of the sidewalk would be touched; the assistant's pick is that cars keep that much further from the curb, so that the sidewalk is safe to its edge without an exception. The warning she gets (the horn), a crossing's fairness, cars that give way to her and cars that queue at her back are measured with it, and the events' vehicles that drive follow the same rule.
