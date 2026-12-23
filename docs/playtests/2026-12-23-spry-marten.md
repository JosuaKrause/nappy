# Playtest spry-marten — What is done goes into the game first; the water, the police lights, alley walls, the cages, the blackout and a dog behind a barrier

2026-12-23.

Seven notes from the session chat, filed from the inbox: the south water's slide (#2696), the police car's lights (#2698, which also answers on the parks and on the fire truck), doors and windows on an alley (#2699), the cages, the tutorial's turn and the yellow (#2702), the lights in the blackout (#2703), the order of the work (#2706) and the dog behind a barrier (#2709), with the words appended to them. All that is quoted from the player is each note's `>` lines; the rest is the assistant's. "#2231" is the pull request page on which the player is shown the new pictures and clips. A pull request or a branch named as building something was open when this was filed.

**Which readings fell.** The words of each note stand in the order they were said:

- #2698: the one run of fading lamps in the first reading is followed by two runs at once, which they lean to.
- #2702: "the cages stay gray" holds for the box and the bellied cage. The mesh is black, by the words appended to the note.

**What they become:**

- #2696 files no entry. The slide that follows a sine is built in pull request #2708, in the form that stops between two pushes; one that draws back a little is in its clip only, and their pick between the two is open in that pull request's review item.
- #2698 is taken into lilac-lemur's entry (the siren lights). The police car's two runs at once, at 0.1 s a turn, are in pull request #2678, with a clip that runs evenly; their last word on it is open. The fire truck's lights go on the large modelled truck, on the branch `art-the-larger-trucks-lamps`. "parks look good" is of the parks laid out from their paths, pull request #2705 (the entry minty-ibis), and files nothing.
- #2699 is taken into sandy-penguin's entry (the city at people's scale). The walls on an alley are in pull request #2638. Whether the windows above the ground floor stay on such a wall is open. The boards over a boarded window's bars have their yes.
- #2702 files one entry, quiet-koala (the bars of a ground floor are flat, their shadow straight), for the shadow of a regular window's bars, built on the branch `art-the-bars-of-a-ground-floor-are-flat`. The rest of it files none. The cages (box and bellied gray, mesh black) are pull request #2675, which closes bouncy-rabbit's entry; the word on their color is written into that entry until it closes. The yes to the tutorial's turn is of pull request #2701 (the entry sandy-quail). The yellow is judged in the game, pull request #2700 (the entry breezy-dolphin).
- #2703 files no entry. Pull request #2692 (step 6 of the entry spotted-moose) leaves no red and no green on an unlit glass, of the lights for people on foot and of the traffic lights; the street lamps are dark in the blackout already.
- #2706 sets the order of the work and is taken into golden-pelican's entry (vehicles at real size), which goes up next and before the car rule (both the assistant's picks), with a paragraph each in speckled-wombat's (the car rule) and sandy-penguin's.
- #2709 is a re-report of misty-koala (everything placed ahead of her is placed where its way to her is open; inbox #2481 in cozy-puffin) and of golden-bunny (a chase never stands stuck behind a barrier; inbox #2666 in fluffy-panda), and files no entry. It is taken into misty-koala's entry, which starts now.

## #2696

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, unprompted, of the south water. The assistant answered that each cell's weight already follows a sine of its own (3 to 7 seconds a swing) and so does the swell at the sea wall, that only the slide of the whole pattern toward the wall is even (5 pixels a second), and asked whether to try that slide following a sine too, so that the water pushes in and eases off, with a clip beside today's; its pick is yes. Not answered yet.

2. **The note.**

   > is the voronoi weighting interpolated linearly? can we do sinusoidal?

3. **Context** (the assistant's):

   Said in the session chat on 2026-12-22 in answer to "Should I try that and show you a clip next to today's water?": that the slide of the south water's pattern toward the sea wall, even today at 5 pixels a second, follows a sine too, so that the water pushes in and then eases off and the splashes at the wall come in surges.

4. **The player's words.**

   > yes on the water

5. **Read as:** (the assistant's interpretation, not the player's words)

   Build it and show a clip beside today's water; whether it stays is judged on the clip.

## #2698

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-22 of the clips "Police lights, real speed" and "Police lights, slowed down" on the page #2231 (pull request #2678 at 2c2415e48), asked "do they look right, like in the footage, especially the speed? My pick: keep it at a tenth of a second per light." Five lamps in an arrow come on one after another, 3, 2, 4, 1, 5, each for 0.1 s with a short afterglow, so a lamp comes on again after 0.5 s.

2. **The note.**

   > re police car let the lights fade out so slow that they just turn off completely before they get activated again

3. **Read as:** (the assistant's interpretation, not the player's words)

   The afterglow of each lamp on the police car's roof is longer: from the moment it goes off it fades all the way until just before its next turn, and is dark then. At a tenth of a second a lamp that is a fade of about 0.4 s. The speed was not objected to and stays. The fire truck is not spoken of.

4. **Context** (the assistant's):

   Said in the same message, of the clips "Police lights, slow fade" on #2231 (pull request #2678 at 0d2fbd831): five lamps on the roof come on one after another, 3, 2, 4, 1, 5, 0.1 s each, each fading until just before its next turn 0.5 s later.

5. **The player's words.**

   > police -- can we try one more thing? have two runs run in parallel (shifted by a half run) and adjust the fadeout accordingly (so it just turns off before the next one starts)

6. **Read as:** (the assistant's interpretation, not the player's words)

   A trial: a second run of the same order goes at the same time, half a round behind the first, so that each lamp comes on twice in a round and two lamps are lit at once; each fades in the shorter time to its next lighting and is dark just before it.

7. **Context** (the assistant's):

   Said in the session chat on 2026-12-23 of the page #2231. Parks: "New: parks with their paths first" (#2705 at 4697bcbc8, small and large, before and now). Police: the clip "Police lights, one run or two" (#2678 at e6b3b938a): A one run, B two runs at once at 0.1 s a turn, C two runs at 0.14 s; the clip's frames were of uneven length (50, 20 and 30 ms), since all three ran in it. Fire truck: the clip "Fire truck lights" shows the small drawn truck that is in the game today, not the large modelled one that is to replace it.

8. **The player's words.**

   > parks look good. police Im towards B but the video is stuttering. why is the fire truck modeled on the old model?

9. **Read as:** (the assistant's interpretation, not the player's words)

   - The parks with their paths first are right, small and large.
   - Police: B is built and shown again in a clip that runs evenly, for the last word.
   - The lights belong on the new, large fire truck; the old one is on its way out, and no more work goes into its lights.

## #2699

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-22 of the picture "New streets, day 2" on the page #2231 (pull request #2638 at 718c73810, seed 4242): in the upper block in the middle an alley runs in from the west between two houses, and the wall north of it, which faces the alley, has a front door with a stone surround and a barred window like a street front.

2. **The note.**

   > New streets, day 2
   >
   > -- alleyways wouldn't have doors... or windows?

3. **Context** (the assistant's):

   Said in the session chat on 2026-12-22 in answer to "boarded-up windows on the ground floor have the boards nailed over the bars, so the poster hangs on wood and not on bare bars. Is that okay? My pick: yes." The words before "--" are the assistant's question, quoted by the player; their own is "yes". The picture is "Boarded window, before and now" on the page #2231 (pull request #2638).

4. **The player's words.**

   > poster hangs on wood and not on bare bars. Is that okay? My pick: yes. -- yes

## #2702

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-23 of three things at the top of the page #2231, each named by its heading or picture there. "AC cages, in the game" is the picture of the three cages with gray bars as they come from the models (#2675 at f9d12f80d), which had been asked "good like this, or black iron as on your photos, so that the bars stand out from the AC?"; it had just been replaced by a sheet of four colors (A gray as it is, B a darker machine, C black cages, D black bars everywhere; the assistant's pick D). "The tutorial, I'll turn here" is the clip of #2701, asked "right place, right moment? And the two vans below her on the side street: leave them?" "The yellow stops at the archway" is #2700, a trial.

2. **The note.**

   > AC cages, in the game
   >
   > -- looks good
   >
   > New: the tutorial, "I'll turn here"
   >  -- lgtm
   >
   > New: the yellow stops at the archway
   > -- let's see it in game

3. **Read as:** (the assistant's interpretation, not the player's words)

   - The cages stay gray as they are in that picture (A). Told to the player as this reading, with D open to them.
   - The turn and its thought are right, the two vans stay.
   - The yellow's trial goes into the game and is judged there.

4. **Context** (the assistant's):

   Said in the session chat on 2026-12-23 of the sheets "AC cages, four colors on a house" and "AC cages, four colors large" on the page #2231 (pull request #2675 at f03bb2af7): A gray bars and frames, B the same with a darker machine, C black cages with the other bars gray, D black bars everywhere. In C and D the mesh cage has a black frame. The regular bars are those of the ground floor's windows without a machine; their shadow at the left bends away from the window in its lower half, since they are modelled with a foot that bellies out, which cannot be seen from straight in front.

5. **The player's words.**

   > the ac bars. I like the darker mesh. hmm, the shadow on the regular non-ac bars buldge out?

6. **Read as:** (the assistant's interpretation, not the player's words)

   - The mesh cage is the dark one, with a black frame, as in C and D; the box and the bulging cage stay gray (A, "looks good").
   - The shadow of a regular window's bars is wrong to the eye: straight bars throw a straight shadow. The bars are modelled flat.

## #2703

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-23, most likely of the picture "Walk lights, day, dusk and blackout" on the page #2231 (pull request #2692 at 06e4e8ae1). The third part shows the blackout: no lamp is lit there, but the glass of an unlit lamp is dark red and dark green, which at the game's size reads as lit.

2. **The note.**

   > during blackout all streetlights should be off -- no red lights no green lights

3. **Read as:** (the assistant's interpretation, not the player's words)

   In the blackout every light of the street is off and looks off: traffic lights, lights for people on foot, street lamps. The glass of a lamp without power shows neither red nor green.

## #2706

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-23, right after the player had asked why the clip of the fire truck's lights shows the old, small drawn truck and not the new, large modelled one.

2. **The note.**

   > move what we have already in the game so we don't constantly get old versions of things in mockups

3. **Read as:** (the assistant's interpretation, not the player's words)

   What is modelled and accepted goes into the game next, ahead of making more new things, so that every picture, clip and mock-up shows the new versions.

## #2709

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-23 of the page #2231, "New: the dog behind a barrier" (#2684 at a36b1cbed). The question answered: "The dog behind the barrier, at the top of #2231: without a short way around, it stops, stares, and leaves. With a short way that you can see, it takes it. Is that fair? My pick: yes, because it no longer gets stuck and never shows up out of nowhere." The clip "Dog, the short way round" shows a dog that starts on the far side of a barrier and runs round its end to her.

2. **The note.**

   > Dog, the short way round -- fair enough for this case but this is a spawning issue not a dog pathing issue

3. **Read as:** (the assistant's interpretation, not the player's words)

   - The short way round is fair where it happens.
   - The fault to mend is where the dog starts: it is not to start where something shut stands between it and her, so that it has no need of a way round.

4. **Context** (the assistant's):

   Said right after "Dog, the short way round -- fair enough for this case but this is a spawning issue not a dog pathing issue" had been saved as this note. The earlier reports are inbox #2481 in cozy-puffin (the entry misty-koala: "the biker shouldn't get placed that way to begin with. when placing something ahead of the player it should take possible paths into account") and inbox #2666 in fluffy-panda (the entry golden-bunny).

5. **The player's words.**

   > you saved that bug report before

6. **Note** (the assistant's):

   A repeat of what is filed already: it files no entry of its own. It is recorded in a playtest file as a re-report of misty-koala, whose rest is being built now.
