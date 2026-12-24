priority: now

# crisp-sparrow — The camera shows more ahead of her, in every direction · filed 2026-12-23

**The player's words** (the playtest file is `docs/playtests/2026-12-23-silver-bunny.md`), said of the trial of a further reach when she walks up the screen. Direct quote: "I like it -- in general we can let the camera smoothly move so she can see more ahead of her" (inbox #2728 in silver-bunny).

**Read as** (the assistant's reading, not the player's words):
- "in general": not only going up. Whichever way she walks, more of what lies ahead of her is in the picture.
- "smoothly move": the camera moves, and it gets there without a jump. Nothing is drawn smaller.

**Their word on how far** (the playtest file is `docs/playtests/2026-12-23-amber-marten.md`), of three clips of one walk, without the growing reach and with it at "40 px" and "80 px" (the labels in the clips; in the clip labelled 80 px the picture moves 80 px across, 45 px down and 33 px up), direct quotes: "I would scale it differently on each axis 80px looks good vertically. can be proportionally more horizontally", and then "let's get it in the game" (inbox #2741 in amber-marten).

**Read as** (the assistant's reading, not the player's words):
- The growing reach goes into the game.
- Down and up as in the clip labelled 80 px (45 and 33 px), further than 80 px to the sides; how much further is judged by playing.
- How fast it moves is not said.

**It builds on the further reach up the screen** (the record sandy-quail), which the "I like it" is of: the picture reaches further ahead when she walks up the screen.

**What it starts from.** The camera already leads her a little the way she faces (`Tuning.CAMERA_LOOK_AHEAD`, 46 px, squashed up and down the screen as the ground is) and 42 px more straight up (`CAMERA_LOOK_AHEAD_UP`), eases toward a new facing, the further reach up more slowly than the rest, in and out alike, and keeps that lead while she stands. `Tuning.OUT_OF_SIGHT` is derived from the view's size, the leads and the shake, so a longer lead moves it, and with it what is taken away by distance.

**What it has to hold to** (the assistant's, from what the game already promises):
- **Nobody appears in view, and nothing vanishes in it**, however far the camera leads. What is created is placed outside the whole view with the lead in it (`docs/EVENTS.md`, "Everything arrives from off screen"; `tests/test_no_pop_in.gd`), and what is removed or streamed by distance from her (`Tuning.OUT_OF_SIGHT`, past which a thing may be taken away, among them) is kept past the furthest the view reaches, for the people, the cars and the city's pictures as for the events.
- **The warnings and the screen-edge badges.** A badge is up for a thing until she can see it, so a longer lead takes it down sooner for what is ahead and keeps it up longer for what is behind. Every warning keeps its notice, and whatever asks where her view can be while a badge is up asks with the longest lead. Behind her the picture holds less, so what comes from behind her is seen later.
- **No jerk at a turn.** The view does not jump, and does not start or stop sharply, when she turns or turns about, however far the lead has grown.
- **Her pace of 1.35 times** (pull request #2615, the speed the player picked, inbox #2566 in fluffy-koala): how far and how fast are judged at that pace.
- **The day starts with the view still and centred on her**, as it does today (the record busy-owl).
- **The touch controls.** A lead up the screen puts her lower in the picture, toward the two rings her thumbs are on; the entry quiet-beaver (her sidewalk never lies under the thumbs) holds here.

**Where it meets another entry.** leafy-moose (the camera moves smartly and keeps in view what matters) has the camera move for alleys, danger and the middle of the street. This entry is about what lies ahead of her as she walks, and replaces nothing of it; the two move one camera, so whichever is built second is built on the first.

**Items.**
1. [more-of-what-lies-ahead-of-her-is-in-the-picture.md](more-of-what-lies-ahead-of-her-is-in-the-picture.md).

**Proposed, not asked for:**
- **How it grows:** the lead grows the longer she keeps going one way. When she stands, only the added part goes away, softly; today's lead stays as it is, kept while she stands (the orchestrator's pick, open to the player's overturn).

The plainer alternative is one fixed, longer lead in every direction, the same distance however long she has walked, with nothing that grows.
