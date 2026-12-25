# Playtest spotted-otter — The craters and the barricade, the fire's street and the crowd's places

2026-12-25.

Three notes captured into the inbox by the orchestrating session: inbox #2813, the player's answers
on the page of pictures (pull request #2231), on the craters, the barricade, the burst water main,
the market stall's place in the order of the game, the checkpoint's boom and the escape's stairwell
and its fire; #2814, on where the fire truck's burning house is chosen; and #2819, on lag and on
working out places and paths once. The words before "--" in a quote are the name the page gave the
section or the picture they answer, or the line of the assistant's they are said of. The quote
blocks are the player's words; everything else is the assistant's, marked as such.

## #2813

1. **Context** (the assistant's):

   Of the picture "Craters, old and new" on the page #2231 (commit 82ffd7de7), whose question was: "is it still clear that you can't get across?" The new ones are bowls a quarter as deep as wide.

2. **The note.**

   > Craters, old and new -- new looks good

3. **The player's words.**

   > Barricade, old and new -- new looks good

4. **Context** (the assistant's):

   Of the picture "Broken pipe, street up" on the page #2231 (commit 2aafa8178), whose question was: "two rows of barriers, one on each side: good, or is one enough?"

5. **The player's words.**

   > Broken pipe, street up -- this one looks good

6. **Context** (the assistant's):

   Said of the line "First obstacle on day 1: a truck. After that comes the new market stall: half the sidewalk, at the curb or in an alley, with a loud seller or haggling", which meant the order of building and not of the game. Note #2812 holds their words on the stall.

7. **The player's words.**

   > After that comes the new market stall -- does that work pacing wise? we can also put it much later

8. **Context** (the assistant's):

   Said of the boom of the checkpoint, after "the boom looks nothing like its reference" and "also the stop sign shouldn't stick out" (both in note #2806, filed), beside the reference photos boom-gate-*.

9. **The player's words.**

   > the most obvious detail about the boom is the trapezoid narrows to the bottom (since the boom closes off the street almost without gap and it needs to be narrower to not collide with anything). while your version has a gap below the boom that one could almost drive under (with a sports car maybe) and it narrows to the top

10. **Context** (the assistant's):

    Of the section "New: the stairwell with the fire, and its handrails" on the page #2231 (commit c4ae7afc7). "Handrails, old and new" asked: "right like this?" The question on the fire was answered: yes, the same pictures as the burning building's.

11. **The player's words.**

    > Handrails, old and new -- this is good
    >
    > is the fire in the stairwell the same as in the building fire?

12. **The player's words.**

    > there is one flame behind the pole of the upper stairs that looks odd behind it -- maybe let's move that in front of the pole?

13. **The player's words.**

    > Out of the stairwell (clip) -- looks good

## #2814

1. **Context** (the assistant's):

   Said after the answer that the big truck comes round a corner in 19 of 141 arrivals and the small one in 5 of 141, since the fire's own street is often a little too short for the longer truck. Entry tiny-gecko, taken into pull request #2796.

2. **The note.**

   > fire truck: just rig the placement so you choose potential burning house locations first and make sure there are 3 consequtive open street segments. do that before placing the barriers for the day

## #2819

1. **Context** (the assistant's):

   Said after the answer that the title's camera shot lags because the crowd wants two cars in view at all times and tries up to thirty places for a missing one, again on every tick, about ten of the shot's seventeen seconds of computing.

2. **The note.**

   > about hangs? would caching placement results help? why do we need to guess for placement anyway? can't we precompute this?
   >
   > at least partially?

3. **The player's words.**

   > well I was hoping for a more general solution but if it improves the intro that's at least something

4. **The player's words.**

   > most of the time a movement path doesn't change. you can compute it once. you only need to recompute it if something unexpected happens
