# golden-pelican — The fire truck at its real size, and the crowd makes way for it · 2026-12-24

Step J of golden-pelican's plan, its second part, after the police car (golden-pelican-teal-alpaca). The unmarked van and the army truck are the next part; the firefighters who get out and the hose are the entry crisp-toad, so nobody gets out yet, as before. The player: "the cars are all small. big fire truck and animation is not in yet" (inbox #2666 in fluffy-panda), "why do you keep adding small things?" (inbox #2752 in calm-gecko), "why is the fire truck modeled on the old model?" (inbox #2698 in spry-marten). Of its lamps, one run in their order with four on each side: "A" (inbox #2752 in calm-gecko).

**Built.**
- **The truck is 185 by 56 px on the ground** (`VehicleFootprint`), 58 by 26 before, and everything asks that by the way it heads. The plan had 111 by 53; the larger model is the one the player accepted.
- **It turns as a truck of that length does** (`LongTurn`, chosen by the length alone): on over the junction, out over the far lane, round with its back inside its front, no part of it over a sidewalk. The circles were searched for by `long_turns.py` in the evidence folder; `tests/test_long_turn.gd` holds them. The police car and the crowd's cars turn as they did.
- **It stops before the middle of what one sees burning**, in the lane it comes down, moved along only as far as keeps all of it off the crossings. In 40 cities 3,284 of 4,407 houses have it exactly before the middle, 1,123 beside it, nine in ten of those within 37 px. No house is without a stop. Before, 22,840 of 37,932 places a fire can stand had it over a crosswalk.
- **Its lamps go as the player chose**: eight on the roof in one run, a tenth of a second each, with a long fade; the pairs in the middle of the roof, over the headlights and at the back by turns, 0.3 s each.
- **It drives through no car, and the crowd makes way for it** (`RoadShare`). At the junctions it comes to, the other arms wait while the cars before it in its lane go first; no car is set down or turned into the road before it, and nobody on foot sets out over that road. A red light, she, and whoever is already on the road stand above that, and the lights keep their times, because her crossing rests on them.
- **While she stands it still, it claims no junction** (`EventCarDriving._asks_for_room()`): it takes none, clears none and nobody on foot waits for it, so the crossing streets drive on however long she is in its lane. `tests/test_long_car_in_traffic.gd` holds it, with her before the junction and past it.
- **A car that has stopped for her strikes nobody until it drives again** (`EventCarDriving.check()`). At a pace of nothing it proposed no step that could be refused, which the check read as driving: the truck had stood 17 px short of her for a third of a second and struck her as she ran out of its way. The patrol car runs the same code but shows no such strike: none in 1,560 tries on main, where she crossed before its nose or walked up to it and out. At 74 px/s its strike reaches 7 px ahead of the touch, the truck's 19. Nor does one set off while she is within twice its strike straight ahead: one that is over the middle for her at the curb steers back as it goes, so its way may leave her clear where its nose still points at her, and it struck her twice in 640 so. `tests/test_event_car_step_out.gd` holds it for both.
- **It goes past her at the curb's very edge** (`LaneBerth.beside()`), at a crawl. It is wider than a car and nearly fills its lane, which left it 3 px to keep over in up the screen and 5 across, so it stood for good for somebody within 8 px of the curb. It goes over the middle by what a car in the other lane leaves: 12 and 14 px. 2 px are then between them where she stands at the very edge of a street running up, and 6 on one running across. With her stroller out over the road it waits, as the police car does.

**Beside main**, where the truck is the small one.
- **Way through a junction amid the crowd** (108 ways, three cities): through a car of the crowd in none, on main in 66; the middle one takes 7.3 s, on main 4.3. The longest it stands not at a red light is 10.7 s. Three are not through in 30 s; each stood 18 to 23 s of them at a red light.
- **She in its lane before a junction for a minute** (12 tries, three junctions, all four ways): 11 cars of the crossing street stand over 40 s, in 2 of the tries, the same as with no truck there at all: a car of the other lane gives way to her with its tail in the junction. A truck that claimed the junction while it stood for her held 39 there, in 9 tries.
- **She steps off before it on the straight street** (640 times, walking and running, from both curbs and from the road): it struck her 94 times, on main 123. Each time she had stepped into the way of a truck that was driving, and the mark came on the tick she was in its way. Where she stands in its way the mark is a whole horn before the strike.
- **She at the corner of its turns** (2,784 passes): it never touches or strikes her in a turn, and never strikes anybody who stands.
- **It arrives**: of 378 walks in 40 cities 278 see the fire, and 278 trucks come, on both. In 49 it had not parked after a minute, on main in as many. Looked at one by one, in all 49 she stood on the road in its way for that whole minute, which the measurement makes her do, and it does not pull away into her (**events**). Once she is on a sidewalk each of the 49 parks within 4.3 s.
- **She on a sidewalk as it comes** (some 80 arrivals in 16 cities on each): every one comes and parks. The badge is up 1.03 s before it is made, on both. From its first sight to level with her it takes 1.67 s, on main 1.70. It parks after 3.1 s in the middle, on main after 0.9, since it is made further off, behind its own length, and stops before the fire. So more of its noise lands on her until it parks, 52 on average against 42; a second of it is no louder.
- **The road a front needs** grows with the truck's length, 1313 px against 1157 (`RoadsToAFront`).

**The orchestrator's reading, open to the player's overturn.**
- **It waits behind a car stuck before it.** The player's rule is that the crowd yields and events keep their course (inbox #884 in plaid-raven). A car ahead of it in its lane has nowhere to go, so it waits for that one, and everybody else makes way. Open beside it, in the entry coral-hare: "faster cars should either slow down or when the opposite lane is clear overtake the slower car" (PLAYTEST-02 4), put off with the player's yes.
- **There is no mark for its turn.** The mark says that a strike comes. A truck that turns stands for her on the street it turns into, so a mark there would promise a strike that never comes.
- **7.3 s for a junction stands**: main's 4.3 s were driven through cars.
- **It stops in the lane it comes down**, on whichever side of the road that is, and not at the curb across from the fire.

**Rejected.** A turn on the police car's circle: the truck's back goes over the corner of the sidewalk by up to its own width. Longer greens for it: her crossing rests on the lights. The mark along its turn, as above.

## What the player asked of it

**Open, with the men, the entry crisp-toad, the next pull request on this truck.** Nobody gets out yet, as on main:

- "big fire truck and animation is not in yet" (inbox #2666 in fluffy-panda): the truck is in, the animation of the men is not.
- "I like the firefighters. how does the transition look like when the fire truck just arrives? is there one? do we avoid it by doing things off screen?" (inbox #2287 in teal-magpie), answered by a clip: "All yes, I might add some comments later but they can go in as is for now" (inbox #2608 in dappled-stork).
- "the hose kind of magically appears. have one firefighter spawn in front of the car and move the path of the hose and then go behind the first one and only stepping back the first one has the hose end" (inbox #2299 in jolly-newt), "I like the firefighter animation!" and "handing over the hose head looks good to me" (inbox #2306 in round-penguin), "can you create a version of the firefighters approaching the house with the new fire truck?" (inbox #2602 in misty-hare): shown as clips and approved, not in the game.
- "In general when people exit from the cats do we open the doors or no? I remember we did that for the unmarked van but we don't do it for the fire truck. We should be consistent there" (inbox #2614 in merry-alpaca), "In both fire truck clips the driver disappears (from the seat) with a gap before they reappear standing" (inbox #2623 in merry-alpaca) and "Yeah the person can simply appear (no growing or fading) if the door is open" (inbox #2614 in merry-alpaca). The pictures for it are in: the truck with empty seats, the men as a patch over them, the doors open.

**Open, in the entry speckled-wombat, which comes after golden-pelican:** "new car rule should apply generally. the side is okay came from the smaller draw size earlier -- now this problem doesn't exist anymore" (inbox #2583 in plush-magpie). The truck's side still only stops her.

**Open, the entry coral-hare:** "faster cars should either slow down or when the opposite lane is clear overtake the slower car" (PLAYTEST-02 4), put off with their yes. The truck slows down and waits behind a car that is stuck; it does not overtake.

**Met: the body and the ladder.** The picture of the model shows each.

- "contains some taxi, police, firetruck photos from toys. the colors are a bit washed out. use those as guidance not as blueprint." (inbox #2242 in dappled-kestrel) and "use the real firetrucks to improve the model if you find something that is missing or different than how you modeled it" (inbox #2266 in sandy-heron): modelled after real ones (the records teal-yak and brisk-toad-freckled-hare).
- "if you draw the spokes they need to be turning. also make them a bit muted so they don't pop out as much" and "the new wheels look good" (inbox #2264 in sandy-heron): muted spokes in three steps as it rolls, in the clips and in `tests/test_event_vehicle_wheels.gd`.
- "the firetruck ladder has no railings. otherwise lgtm", "I'm torn between the A and C ladder. D ladder looks bad" and "those are nested ladders btw you can extend them multiple times. there are up to three ladders with railings that slide inside each other" (inbox #2266 in sandy-heron), "firetruck A looks less noisy" (inbox #2285 in teal-magpie): nested sections with railings.
- "maybe a cage at the end of the ladder?" (inbox #2285 in teal-magpie), replaced by "fire truck if you want to add the basket the truck needs to be longer. otherwise let's not add that. we are also not using the ladder right now anyway" (inbox #2294 in teal-magpie), "the improved one is good except for the basket. let's just use the previous ladder but keep the other updates" and "just the end should be diagonal and there shouldn't be a basket" (inbox #2303 in jolly-newt): a diagonal end, no basket.
- "the previous ladder. the new ladder is backwards", "just add the sliding ones to the old one", "take the new ladder flip it around remove the supports from the truck and but it back on the box", "can you make the ladder go all the way behind the lights? what is blocking it?" and "firetruck middle is best" (inbox #2312 in bouncy-beaver): it lies on the gray box at the tail, with no supports, and ends right behind the lamps.

**Met: the size.**

- "the mail truck looks correct -- the firetruck is smaller than the mail truck" and "a lot of the other ones look too small" (inbox #2512 in olive-hawk), "firetruck looks good" of the larger one (inbox #2525 in golden-lemur): the larger one is in, 185 by 56 px on the ground.
- "why is the fire truck modeled on the old model?" (inbox #2698 in spry-marten), "why do you keep adding small things?" (inbox #2752 in calm-gecko), "move what we have already in the game so we don't constantly get old versions of things in mockups" (inbox #2706 in spry-marten): the small one is gone from the game, and every clip shows the large one among cars at real size.

**Met: the lamps.** Their places and colors are in the picture of the model, how they go in the two close clips and `tests/test_vehicle_lamps.gd`.

- "btw what happened to the firetruck and policecar siren lights? they now look very simple and not great. I remember them looking better? if not, have a look at the references" (inbox #2661 in silky-bison): the truck has the real one's lamps again, the close clips show them.
- "the real fire truck has angled red lights that flash alternating (the animation is too smooth -- since this is not a real flash we can do two frames and alternate between them)" (inbox #2681 in fluffy-chipmunk): the lamps are angled; the hard flash is replaced by the long fade below.
- "so firetruck has also two alternating red lights above the regular forward facing lights. on the top there are four lights on each side diagonally and two in the middle (we can simplify this, too). the four ones on the side are red white red white with white in the innermost. the two in the middle are red. the middle ones just alternate while the outer 8 (1 2 3 4 m m 5 6 7 8) follow 5>7>4>2>6>8>3>1>5" (inbox #2681 in fluffy-chipmunk): nothing simplified, all ten and that order.
- "at the back of a fire truck there are rear light pairs on each side with red (outer) blue (inner) just alternating on both sides" (inbox #2681 in fluffy-chipmunk): both pairs are there and go by turns, the picture of the model from behind.
- "last question was to double it up and have a long fade. we should do the same with the fire truck lights", and then "Fire truck's lights (clip, twice as large). Compare -- A" (inbox #2752 in calm-gecko): the long fade, and one run in place of the doubling.

**Met: at the fire.**

- "the player should encounter the burning building before the fire truck. basically the fire truck should spawn when the player sees the burning building not the other way around" (PLAYTEST-49 6), "I have never seen a fire truck" and "then the fire truck should come and player better get away from the fire." (PLAYTEST-117 1): kept, and 278 of 278 fires she saw got their truck.
- "the firetruck needs to stay on the road traveling to the fire." (PLAYTEST-145 5): in its turns too, `tests/test_long_turn.gd`.
- "the fire engine did not stop at the fire." (PLAYTEST-119 21): it stops before what burns, `tests/test_roads_to_a_front.gd`.
- "option A -- a fire engine has a high cost" (PLAYTEST-119 24) and "fire truck has heavy penalty" (inbox #598 in olive-hedgehog): it stands there for the rest of the day, as loud as before.
- "the fire truck has no collision at all -- I can walk through it without it being lethal" and "Lethal driving, solid parked (Recommended)" (inbox #558 in calm-kestrel): kept, on its real ground, `tests/test_fire_truck_body.gd`.
- "the crowd yields. a charging dog doesn't care but a pedestrian doesn't want to get overrun. same applies to other events." (inbox #884 in plaid-raven): the crowd makes way. That it waits for a car stuck ahead of it is the orchestrator's reading.
- "The firetruck mock up used the old facade. The burning windows need to be redone as well" (inbox #2610 in quiet-quail): the clips show the new fronts and the new fire.

**Met: what they ask of every model.**

- "let's focus on the size first. take a few example placements and try out different sizes with people comparisons" (inbox #2336 in amber-lemur): the truck was sized beside her and the mail truck before it went in.
- "why is it the small cars?" (inbox #2752 in calm-gecko): the cars in the clips have their real size.
- "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten) and "but yeah don't skimp on models we don't need to worry about complexity of the model since it's rendered anyway" (inbox #2277 in sandy-heron): all eight ways, its wheels, lamps and long shadow are rendered from the one model.
- "So for now put everything in without waiting for my feedback but keep adding everything to the review PR, too" (inbox #2785 in velvet-sparrow): it goes in now, and its clips belong on the page #2231 too.

**Met: older words, of the fire truck and of every vehicle.**

- "same with the fire truck" (PLAYTEST-17 5), said of things of which only the mark at the edge of the screen is ever seen: it drives to the fire she has seen.
- "you're not supposed to go past it" and "when you see the fire the reaction should be to take a different route" (PLAYTEST-119 25), "The challenge is the fire truck not the fire." (PLAYTEST-144 12): its noise is as it was, and it stays.
- "also create a scene to test the fire truck event" (inbox #498 in gray-egret): `scene-recipes/fire-truck.json` stands as before.
- "it should have a diagonal graphic and transition between each direction" (PLAYTEST-07 6), "when a car turns or turns around it should make a proper turn (using also diagonal sprites)" (PLAYTEST-53), "I like the overcommit" (PLAYTEST-54), "when they turn in the final stretch the teleport a car length somewhere else." (PLAYTEST-76): it drives its whole turn, out over the far lane, in its diagonal pictures.
- "cars should only be lethal in front of them while they're driving." and "if they're standing still they are good." (inbox #433 in minty-hedgehog): kept, and the strike by a truck that had stopped for her is mended.
- "at the very least if something has a caret it needs a halo as well." (PLAYTEST-36 1), "so a turning car will have the original halo while turning" (PLAYTEST-66): its rim follows the picture of each way, as the clip of the turn shows.
- "cars could bop up and down while the wheels stay in the same place" (PLAYTEST-56), "Bob looks good" (PLAYTEST-128 7): its body rides on its wheels.
- "it should only be where the wheels would reasonably be." (inbox #423 in minty-hedgehog), "police car's shadow makes it look floating" (inbox #601 in azure-koala), "The ellipse ones don't work well." (inbox #700 in velvet-marten): the long shadow of its own model, from the ground it stands on.
- "the scaling down becomes pixelated." (PLAYTEST-42): it is drawn at the size it is shown.
- "cars should initiate a turn around if they stand behind a figure that won't move" (inbox #909 in freckled-moose): cars behind the parked truck still do.
- "1s warning should be enough -- there is enough screen space to cross" (inbox #569 in busy-quail), "I don't want any pop in" (inbox #598 in olive-hedgehog): the badge stands for 1.03 s, and the truck is made further off by its own length, out of sight.
- "the highlight on the loss screen should be a halo, not a color circle." (inbox #1947 in cozy-otter): kept.
