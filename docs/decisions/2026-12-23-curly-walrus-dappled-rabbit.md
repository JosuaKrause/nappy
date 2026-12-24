# curly-walrus-dappled-rabbit — The dogs and the man who walks one are drawn from their models · 2026-12-24

The rest of the entry's step 7. The shouting man and the man with the leaf blower are the record curly-walrus-pebbly-marten.

**The player's words**, direct quotes: "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten). Of a walk with fewer pictures: "it doesn't work without 32. with 8 it just doesn't look good" (inbox #2552 in fluffy-koala). Of the man with the dog, asked whether he should walk on: "yes, he keeps walking" (inbox #2697 in azure-sparrow). Of new models altogether: "So for now put everything in without waiting for my feedback but keep adding everything to the review PR, too" (inbox #2785 in velvet-sparrow). Of these they have said nothing yet: how the dogs and the man look is the orchestrating session's pick, open to the player's overturn, and stands on the page of pictures (#2231) too.

**Built.**
- **One dog model, three breeds**: the walked one tan with a red collar, the loose one white and brown with its leash dragged behind, the one that comes at her larger, black, with ears that stand and no collar. The man is on the body and the 32-picture walk of the city's people. 1176 pictures and 584 shadows; the 46 old drawings, their comic transfers and tables are gone. Pictures, sizes and how to make them again: `docs/evidence/curly-walrus-the-dogs-and-the-dog-walker-2026-12-24/README.md`.
- **A look for each** (`DogWalkerLook`, `LooseDogLook`, `ChargingDogLook`) over the shared `ModelledFigure`, which got three settings of a gait: a cycle that covers less of the map up and down the screen, as the camera shows it (`Gait.as_the_camera_sees_it()`), so that no paw slides whichever way they go; what is done on the spot, whose pictures follow the clock (`Gait.in_place()`); and what a picture fills of its canvas (`filled()`).
- **The leash** is a line in code from his hand to the collar (`Leash`), at the places the render writes; a dragged one lies along the ground the dog ran.
- **The charging dog's stance says what comes**: it sits, stands up and comes round to her, warns with its head low and its teeth bared, runs, and trots off once it lets go. Coming down the screen its head is up and its forelegs are apart, because a low head seen from the front hid the legs and left a dark oval.
- **What play reads of their size are constants**, the sizes the old drawings had, so that no canvas changes when she is noticed or how far a bite reaches.
- **The dogs' own atlas page**, `dogs`, held on every day, since the dog walker is out on every day.
- **An atlas page is packed tallest first** and no longer largest area first.
- **A badge and thought picture of each dog** cut to what is drawn, the black one's with a pale line round it.

**Measured beside main.**
- Day 3's dog, both ways it can come and all four answers: put down, seen, set off and at her in the same tick. From the start of its run to her: 0.35 s walking into it, 0.60 s standing, 2.05 s walking away with it coming from below; from the side, walking away, 3.95 s. The rows' numbers (body, noise, reach, telegraph) are untouched.
- The day-1 lesson's dog walker: created, first seen, thought about, barking and paid for the same, line for line, on 24 city seeds and on 60 walks over 20 seeds.
- Any other dog walker is put down 25 to 33 px further off going across or coming down the screen (379 and 372 px for 346, 224 for 196), nowhere nearer, and the same coming up: his dog goes ahead of him now, and on main it stood in her view in the frame it was made. At a walk toward each other that is a quarter of a second later. The loose dog coming down starts 17 px further off, for its long shadow.
- A frame with three dogs in view, each beside the same street without them, medians on a loaded machine: 2.1 ms more for 1.6 on main without drawing to a screen, 4.8 for 3.9 with it; 82 draw calls for 66.
- All atlas pages together, beside main with what fills a sidewalk (#2776) in both: 84.3 MB in memory for 83.2, 14.5 MB as files for 13.4.

**Why the packer changed.** The men's page stood at its limit of height, and it and the shadows' were 88.6 and 88.8 in a hundred full, under the floor of 90. The dogs' alone, packed largest area first, came to 84.5, and no width between brought the shadows' over the floor. Tallest first, still into every free rest, they are 97 to 99 full, all pages together lose some 5 MB, and the packing takes a third of the time. Three small pages (the buildings, the inside of her building, the decoration) are 0.6 to 3 in a hundred less full. It is not the rows sorted by height the player refused (PLAYTEST-109): what is left beside a tall picture is still filled with smaller ones.

**Tried and left.**
- **Him standing and holding against the pull, the dogs standing, looking round and sniffing, and the turns on the spot**, 388 pictures: rendered and left out, since neither he nor the loose dog ever stands. They come when he is given stops (the entry jolly-penguin).
- **The charging dog put down by all it draws**: its long shadow reaches 13 px further than the old drawing, which made 3.95 s into 4.30. It is put down where it was, drawn 3 px behind its place with its shadow drawn in, and both are gone over its first 24 px.
- **The badge as the plain picture**: the empty part of the canvas made the dog a third smaller, and black on the badge's dark ground it was hardly seen.

**Proposed, not asked for:** the breeds, the man's clothes and beard, the collars' colors; that the dog goes ahead of him and a little to his right, where it stood 26 px to one side; that it opens its mouth when its noise is loudest; the pale line round the black dog on its badge.
