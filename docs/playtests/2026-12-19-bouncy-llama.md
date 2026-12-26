# Playtest bouncy-llama — The van of real size, a mail truck, and the answers on the page of pictures

2026-12-19. Notes written by the player in the chat on 2026-12-19 and captured as inbox #2428 and #2430, with the comments the player and the assistant added to #2428, and then #2434, #2435, #2436, #2437 and #2439, the player's answers on the pictures of the page #2231. The quote blocks are the player's words; everything else is the assistant's.

## #2428

1. **Context** (the assistant's):

   Said in the chat on 2026-12-19 of `deeper-walks.png` of pull request #2422 (G: the sidewalk of a street running across 72 px deep, H: 80), asked "G or H?". It follows inbox #2427 in speckled-marmot, filed and closed. The delivery van in it is 87 px long, 50 wide and drawn about 62 high, beside people drawn 34 high.

2. **The note.**

   > is that van human sized? I don't see a door and it looks like a person standing would be too small. I think the van is just too small horizontally. also, it should be placed further south to not give the impression you could squeeze by

3. **Read as:** (the assistant's interpretation, not the player's words)

   Measured: people and houses are 25 px a metre; the planned van is 3.4 m long, 1.8 m high. A van of 5.6 by 2.5 m (140 px long, as wide as before) was modelled and shown on #2231 from #2422 (`i-long-van.png`), standing on a street across 27 px from the houses and 13 from the curb, so that she passes on neither side. The cars are 3.5 m long where a real one is 4.5: asked whether they grow too. If yes, the footprints of every vehicle in golden-pelican's plan (4.1) change in length; the widths stay. My reading: the other vans and trucks (repair, unmarked, ice cream, fire, army) are measured the same way.

4. **Context** (the assistant's):

   Said in the chat on 2026-12-19 of the van of real size (`i-long-van.png` of pull request #2422: 5.6 m long, 2.5 m high, 50 px wide over its tires), asked "Is the van right now, in its size and its place?" and "Should the cars grow too?".

5. **The player's words.**

   > now that the truck is longer anyway can we make it a tad wider? is it still road width sized? we don't want to go wider than the road

6. **Context** (the assistant's, from the orchestrating session's later state of the model):

   The van of this note was then modelled at 5.6 m long, 2.5 m high and 2.2 m wide over its tires and shown on pull request #2422 as `j-wider-van.png`. Parked on a street running up the screen it stands in the middle of its sidewalk, 12 px free on each side; on a street running across it stands nearer the curb, 10 px in front of it and 27 behind it, where it hides them. Driving, it stays inside its half of the road with its mirrors, 4 px free on each side going up or down and 6 going across. The first two figures are the note's reading above; the width and the places are what the later model has, and none of them is the player's.

7. **Read as:** (the assistant's interpretation, not the player's words)

   - "Is that van human sized" and "the van is just too small horizontally": the vans and trucks are measured against a person, and this one is too short. Every van and truck is measured against a person the same way, not this van alone. That is the filer's reading, and the player did not say it.
   - "Placed further south to not give the impression you could squeeze by": a parked van stands where it shuts the sidewalk to her, with no gap that looks passable beside it; on a street running across, further south is nearer the curb, which is where the later model puts it. That is the filer's reading of "further south".
   - "A tad wider" and "we don't want to go wider than the road": the van is wider than before, and not wider than the road. Whether that is the van's half of the road with its mirrors, and the 2.2 m, are the later model's, proposed and not the player's.
   - Open with the player: whether the cars grow from 3.5 m to 4.5 m, as the van grew. It was asked and not answered. What the lengths and widths of the table in 4.1 of the plan of golden-pelican become is filed as an entry of its own, since a note's work is never added to an existing entry, and the entry curly-marmot, whose two planners are at work on the streets, is left alone.


## #2430

1. **Context** (the assistant's):

   Said in the chat on 2026-12-19 while the delivery van of real size was being widened on the page #2231 (inbox #2428). The repository holds two photographs of a mail truck (`docs/reference/mail-truck-back-01.jpg`, `mail-truck-side-back-01.jpg`).

2. **The note.**

   > can you create a usps-like truck, too?

3. **Read as:** (the assistant's interpretation, not the player's words)

   A modelled mail truck of real size, like the postal service's but with no real logo or lettering, shown on the page first; where it stands in the game (one more look of the parked delivery van, or a row of its own) is decided after the player has seen it.

4. **Read as:** (the assistant's interpretation, not the player's words)

   - The model of the mail truck is made now; the repository holds two photographs of a mail truck. Where it stands in the game is open, and is not decided by these words.


## #2434

1. **Context** (the assistant's):

   Said in the chat on 2026-12-19 of `j-wider-van.png` at the top of the page #2231, the delivery van of real size (pull request #2422, note #2428).

2. **The note.**

   > the front of the van looks odd

3. **Context** (the assistant's):

   Said right after "the front of the van looks odd", of the same picture (`j-wider-van.png`, the crossing of the bigger city): two messages, one a line. The sizes of the streets, the van's size and its place in that picture are what "that" leaves standing.

4. **The player's words.**

   > other than that the cross looks good now
   > one note -- maybe since it's not an in engine render but the shadows incorrectly go on top of the house wall from the vertical street

5. **Read as:** (the assistant's interpretation, not the player's words)

   The streets, the size and the place of the van are settled by it: sidewalks 80 and roads 128 on a street running up, 72 and 96 on one running across, the van 5.6 by 2.2 m, nearer the curb on a street running across.

6. **Note** (the assistant's, a check of the claim about shadows):

   In the game the walls of a house are drawn over the shadows, as the player says: shadows lie on the ground layer (`DrawLayer`: "A shadow lies flat on the ground, so it is under every standing thing and every city building, its own and its neighbours' alike"), and a city building is drawn among the standing things, over it. So in the game no shadow falls on top of a house's wall; the picture, which is not an engine render, drew some there. The odd front of the van was changed in the picture on pull request #2422.


## #2435

1. **Context** (the assistant's):

   Said in the chat on 2026-12-19 of the section "The people in the parks move a little" on the page #2231 (pull request #2432: four grown-ups and two children modelled, each breathing, blinking and looking around), which asks "May they go into the game like this? Is the motion too much, too little or about right?"

2. **The note.**

   > love the new person concepts

3. **Read as:** (the assistant's interpretation, not the player's words)

   A yes to the people as they are; nothing was said against the motions, so they go in as shown.

4. **Context** (the assistant's):

   Then, of the many pictures such a person needs (about 500 parts), two messages, one a line:

5. **The player's words.**

   > with dynamic loading the images won't waste resources, right?
   > when are the images loaded for each?

6. **Note** (the assistant's, the answer given in the chat to the last two lines):

   Measured: the pictures of the six people come to about 0.6 MB of memory, beside the 14 MB held today for the people of the game, so whether their pictures' memory is a worry is answered with no. It is told here as a measurement and is no work.


## #2436

1. **Context** (the assistant's):

   Said in the chat on 2026-12-19 of the section "Posters, graffiti and bars on the new walls" on the page #2231 (pull request #2424, merged).

2. **The note.**

   > graffiti and posters look good. graffiti behind poster looks a bit odd but it makes sense and could happen so I think it's fine?

3. **Read as:** (the assistant's interpretation, not the player's words)

   A yes to the posters and the graffiti on the new walls, a poster over graffiti included.


## #2437

1. **Context** (the assistant's):

   Said in the chat on 2026-12-19 of the window unit air conditioner in a barred ground floor window, on the page #2231 (pull request #2424, merged): the bars bow out round it as a cage.

2. **The note.**

   > the ac cage itself looks good but it doesn't properly connect to the rest of the bars. maybe add a horizontal segment at the seam?


## #2439

1. **Context** (the assistant's):

   Said in the chat on 2026-12-19 of the section "The roofs and the water tower" on the page #2231 (pull request #2408, merged), which asked whether the low roofs should stay bare.

2. **The note.**

   > the small one floor example is okay bare. otherwise it would look crowded / noisy. rest of the roofs look good so far, too. the entrance from the roof has a shadow that makes it deeper than its roof. is the back slanted?

3. **Context** (the assistant's):

   Then, of the whole page #2231:

4. **The player's words.**

   > let's ship everything from that page for now -- are there unanswered questions from you regarding 2231?

5. **Read as:** (the assistant's interpretation, not the player's words)

   The roofs are a yes and low roofs stay bare. Everything shown on the page is a yes to go into the game as the plans build it; it is not read as a go-ahead for a release.

6. **Note** (the assistant's, the answer given in the chat to "is the back slanted?"):

   Yes: the house over the stairs slants to the back, as modelled (38 px high behind where its front has 57), and it is
   also why its shadow looks deeper than its roof: a roof that falls away from the eye shows less of its depth, while
   the shadow on the flat roof shows all of it. The player was told so in the chat and nothing is changed for it.
