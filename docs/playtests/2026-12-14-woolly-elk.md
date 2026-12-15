# Playtest woolly-elk — The city at people's scale, the controls, the intro, the tutorial and what talks on screen

2026-12-14.

## #2348

1. **Context** (the assistant's):

   Said in the session after the plan Q pictures (places-at-q.png on the page #2231: the ice cream truck, a police car at a door, the repair van with its hole beside it on a street running across, and on a street running up with its hole behind it). In those pictures the repair van's work site (the open manhole, its cones and barrier) stands partly over the curb and the road, and the cars at real size fill their lanes up to the yellow line. The signed real-size streets plan (entry golden-pelican) makes the road two cars' footprints and the yellow line with no margin: 64 across (2 × 30.1 + 4) and 96 up (2 × 46.7 + 4), in whole tiles of 32 px.

2. **The note.**

   > why is the manhole one partially on the kerb/street? just place it further in. we need to add a tiny margin to the middle of the street if possible. how does the tile system work? are there differently sized tiles now?

3. **Context** (the assistant's):

   Said after the session explained that a few px of margin at the yellow line does not fit in whole 32 px tiles (across 2 × 30.1 + 4 = 64.2 in 64; up 2 × 46.7 + 4 = 97.4 in 96), that the next whole-tile road is one tile wider, and that a few px would need the curb off the tile edge with narrower sidewalks (e.g. road 72, sidewalks 60 across); the planners were asked to cost it.

4. **The player's words.**

   > we don't need to add the margins

5. **The player's words.**

   > although we could change the relative size of tiles. sidewalk and road become three tiles and everything scales so that the relative size stays the same. it would change the appearance of the building and those tiles would need to be adjusted to still make sense and give a proper repeating tiling

6. **The player's words.**

   > right now for example the door is also too small -- so maybe it is worth fixing at that level

7. **Context** (the assistant's):

   Answers the session's question, asked in full: "1. The city is drawn bigger around the people. People and vehicles keep their new real sizes. Everything belonging to the city is redrawn larger so it matches them: doors as tall as a person, windows, paving stones, curbs, road markings, buildings and blocks. [...] 2. Only the grid gets finer. The city stays the size it is. Each tile is cut smaller, three per sidewalk instead of two, so widths can be set in smaller steps. [...] Do you mean the first, the whole city drawn bigger around real-size people and vehicles?"

8. **The player's words.**

   > option 1 -- the shops were also always too small. let's redraw everything there to fit -- and by redraw I mean model in blender. that way we can do the shops properly and get the correct water tower shadows etc etc

## #2349

1. **The note.**

   > is it possible to move the controls down a bit?

2. **The player's words.**

   > the controls of the game with the camera change now are on top of the other sidewalk which is probably fine but how would it work when the player walks on the lower sidewalk?

## #2350

1. **Context** (the assistant's):

   Said after the real-size clips on the page #2231: the crash at real size (#2342: two cars nose to nose, their drivers arguing on the road, bystanders on the sidewalks, one taking photos) and the vehicles that drive (among them the unmarked van whose man gets out, takes a passer-by and gets back in; the men getting in and out of vehicles are #2341, today shown popping in and out).

2. **The note.**

   > the arms of the other guys from the crash on the sidewalk (guy taking photos and the other one) have weirdly thin arms. in general the size makes more sense now. one thing to note can we transition somehow when people come out of or go in to a car? if the car is vertical it's easy the person can just overlap and will disappear behind it the same with coming from the north on a hoizontal one. the only tricky bit is when the person goes in or out that the south facing (visible) side

3. **The player's words.**

   > the steam coming out of the car wrecks can be a bit faster

## #2353

1. **The note.**

   > for the rest of the week until friday midnight let's limit the number of parallel work items / agents since otherwise we will run out of quota. this only applies until friday midnight before the quota reset

## #2355

1. **The note.**

   > one note on the intro. after the fade in take a brief pause before moving the camera. and move the camera a little bit slower so the player has the chance to absorb what they're seeing

## #2356

1. **The note.**

   > the tutorial route currently places things in a way that I rarely have to switch the side. assume the player doesn't switch sides unless prompted to. so if the player switched sides from the dog then the yeller should be on that side later and not on the other side where the player can ignore the yeller

2. **Context** (the assistant's):

   Answers the orchestrator's message on the messages note (#2357): "It goes in the queue behind the street and city-scale work, and starts with a short check of every message the game shows, so the order covers all of them, not just these three. Then the fix, which you judge on /rc/." The player then corrected the hint point, the orchestrator answered (the context block under #2357, after the player's correction), and the player wrote the words below.

3. **The player's words.**

   > yes, tutorial updates come after city scale

## #2357

1. **The note.**

   > in day 2 with the spoiled park a message about "I need to find a different park today" should have priority over the individual messages of the entities in the park. also, there are other messages that are conflicting and should have a proper priority order, like the thought bubble and the controls message (tap to move or similar). once a thought bubble is over the controls pop up again which is confusing. also once a thought ends (because the player does the right thing) it should stay up a little bit longer or there should be a minimum time. either way, currently I don't have enough time to read what the actual message was when I do the right thing

2. **Context** (the assistant's):

   Answers the session's proposal: "The controls hint doesn't come back after a thought has covered it. A hint that has already been shown and then covered stays gone."

3. **The player's words.**

   > The controls hint doesn't come back -- well there should be enough time to read it in the first place. if it doesn't come back then we need to guarantee that it was seen earlier

4. **Context** (the assistant's), the orchestrator's answer to the words above, verbatim:

   "You're right, I'll turn it around. The controls hint is guaranteed to be readable first: It has its own time on screen, long enough to read, before any thought is allowed to cover it. It is gone for good only once you have seen it: after its reading time, or once you have actually moved the way it says. If a thought cuts in before then, the hint comes back once the thought is over, so it is never lost unread. I've added this to the note, and the message-order work will build it that way."

## Where the notes were filed

(The assistant's, not the player's words.)

- #2348: the entry sandy-penguin, "The city drawn and modelled at people's scale", band `now`. Read as: the player chose the first of the two options, the whole city drawn bigger around real-size people and vehicles, and asks for it to be modelled in Blender. The words "we don't need to add the margins" are a statement the entry golden-pelican, "Real-size vehicles on footprint-sized streets", already builds (the road is two footprints and the yellow line, no margin), and so is the manhole placed further in.
- #2349: the entry bouncy-penguin, "The controls lower on the screen", band `next`, after sandy-penguin.
- #2350: no entry of its own. The thin arms of the crash's bystanders and the faster steam are findings on the open pull request #2342 (the crash at real size), and the transition in and out of vehicles instead of the pop is a finding on the open pull request #2341 (the men in and out of vehicles); each is built there. The entry olive-raven, "The man comes out from behind the vehicle on the far side", rests on the pop rule and says what these words change.
- #2353: no entry. A working instruction for the orchestrating session: limit the parallel work items and agents until Friday midnight, 2026-12-18, before the quota reset; it applies only until then.
- #2355: the entry pebbly-newt, "The intro rests, then moves the camera slower", band `next`, after sandy-penguin.
- #2356: the entry silky-plover, "The tutorial route does not rely on switching sides", band `next`, after sandy-penguin, read from the player's "yes, tutorial updates come after city scale", which puts the tutorial's updates after the city's scale.
- #2357: the entry woolly-koala, "One priority order for what talks on screen", band `next`, after sandy-penguin.
