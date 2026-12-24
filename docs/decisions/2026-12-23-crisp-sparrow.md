# crisp-sparrow — The picture moves further ahead the longer she walks one way · 2026-12-23

The player: "in general we can let the camera smoothly move so she can see more ahead of her" (inbox #2728 in silver-bunny). Shown three clips of one walk, without it, at 40 and at 80 px: "I would scale it differently on each axis 80px looks good vertically. can be proportionally more horizontally", then "let's get it in the game" (inbox #2741 in amber-marten). Read as, and told to the player: down 45 and up 33 px as in the clip labelled 80, more than 80 across, and how much more is judged by playing.

**Built.** `LeadGrowth`: 110 px across (`Tuning.CAMERA_LEAD_GROWS_ACROSS`), 45 down and 33 up, on top of the lead she has from her first steps. Nothing in the first half second of walking one way, the whole after three seconds. A turn, a stop or a step round somebody changes nothing for 0.4 s; then the added part drains from the old way in 1.5 s while it builds on the new. It goes by the way she gets on, so pressing against a wall adds nothing, nor does a walk the game leads her on, as out of her door. The day starts still and centred. `--lead-grows ACROSS [DOWN]` plays another reach, up to 125 across; past that it is refused before the game starts. 110 is the orchestrating session's pick, and that a stop takes only the added part away too.

**Why 125 is the most.** At a turn after a walk across, what is drawn of her comes nearest the corners the thumbs' controls cover: 118 px off without it, 19 at 110 (turning about), 12 at 125 (turning up at a slant) and none at 140. At 1.35 times her pace, 125 leaves 11. The nearest edge of the picture is 57 px off at any of them.

**Measured** with `tests/probes/crisp_sparrow_lead_grows.gd`, at 92 px a second. In the picture ahead of her and behind her, in px, and for how many seconds a policeman on foot who chases her is in it before he reaches her:

| | without | 80 | 110 | 125 |
|---|---|---|---|---|
| walking across: ahead / behind | 359 / 281 | 439 / 201 | 469 / 171 | 484 / 156 |
| he comes from behind | 7.1 s | 5.0 s | 4.2 s | 3.8 s |
| walking up: ahead / behind | 247 / 113 | 280 / 80 | 280 / 80 | 280 / 80 |
| he comes from below | 3.4 s | 2.5 s | 2.5 s | 2.5 s |
| walking down: ahead / behind | 205 / 155 | 250 / 110 | 250 / 110 | 250 / 110 |
| he comes from above | 3.3 s | 2.2 s | 2.2 s | 2.2 s |

At 1.35 times her pace his grows alike and each figure is divided by 1.35: the shortest is 1.6 s. His badge stands until she can see him, so it stands that much longer, and the time from the badge to him is what it was.

**No turn is sharper.** The view sweeps at most 156 px a second at an about-turn, 111 from across to up and 126 from up to down, with it and without. Only a stop moves the view more: 109 px a second in place of 49 after a walk across, starting as softly.

**Nothing appears or goes in view.** `Tuning.OUT_OF_SIGHT` is derived with the longest reach the flag allows, 553 px in place of 442, and the rest that asks where her view can come to asks `Stroller.longest_lead_for()`: where an event is laid as she walks, how far on a thing coming down her line may be created, how far out on the bridge a car is put. So the day's rules ask with the same reach at whichever it is played. While a badge is up alone, the grown part is asked along the thing's own line only, since what lies across it moves nothing.

**Every fixed distance that stood for "she cannot see it" was looked through** after the review found two that did not hold. Five are mended. (1) The escape's explosions were set off at 890 px, where her view, led and running, can come 887 to 890 while the badge is up, so on a street across the screen none ever went off ahead of her; `SetOffWatch` works the distance out, `OUT_OF_SIGHT` and how far the view can come in the badge and the crater, 984 px and never less than the 890. (2) An unnoticed chalk mark followed her once she was 400 px from it, and at 476 px ahead that was in the picture (6 of 147 walks); it goes only with none of its picture in her view. The 400 stays as how far she gets before it follows. (3) Day 10's neighbor started 400 px or more from her; besides that, now, with nothing drawn in her view. (4) The ring a roadblock's guard may stand on when his band is in her view ended at 448 px, short of the picture's edge along a street; it ends at `OUT_OF_SIGHT`. (5) The road a fire's front needs for its engine (spry-sparrow, merged while this was open) was 1024 px, worked from how far the view came before; it is 1157 (`RoadsToAFront.ROOM`), so a few more fronts beside a pedestrian street are the fire's second choice. What holds as it stands, and why, is in the pull request (#2758); among it the land framed round the map, 384 px deep where her view now reaches 491 past the map, since it is painted for whatever view asks.

**What that costs.** The main road's sidewalk walked for eight whole days: 7 cyclists came, 6 before, no badge taken back. The same eight cities' days walked turning corners, by a walker who never answers a chase: all 7 chases caught her, all 6 before, the one more being a dog that found a place. Whoever does not answer is caught with either picture; what the reach takes is the time to see him.

**Her thought's words** stood 85 to 103 px above the bottom of the picture, where she stands to her knees once the lead up has grown. They stand under her now, 61 px and less above the bottom, where she and the pram never come (69 px). The lessons' line (how to walk, pause and run) is wider than the room between the meters there and stays where it was.

**Rejected.** 140 px across, for the thumbs. Down and up as a share of the reach across, as the trial had it: at 110 they would move with it, and the player judged them as they are. The grown part swept as ground she could be on in every direction while a badge is up: it asks places no thing would be created from. The distances worked from the reach a run is played at, not the longest: two reaches would then not be the same day, and could not be compared.
