# azure-bison — The escape has two hallways above the lobby · 2026-12-22

The player, seeing the city at people's scale, where a floor is twice as high: "I noticed home doesn't have the right
amount of floors anymore -- maybe we need to change escape?" and "I think one to three floors are okay. four might be too
much"; and, offered three ways, one of their own: "two hallways forced left side first which has a fire. second you enter
in the middle and the man chases from the top floor" (inbox #2568 in frosty-elk). Of the clip of it: "Escape with two
hallways -- looks fine" (inbox #2580 in plush-magpie).

**Built.** One hallway goes. Her floor is the top one, its right side shut by the rubble, so she takes the left stairs.
The fire stands below the next floor, so she crosses that hallway and comes out in the middle of the right stairs. Her
step onto the hallway's door sends the masked man down them from the top floor; she runs to the lobby's door. The front of
her home has three floors (`City.HOME_BUILDING_FLOORS`), the neighbor's boarded window on the top one, and a suite holds the two equal.

**The door to his stairs puts her down on the landing, 50px below the doorway's middle** (`Door.lower_by`,
`InteriorMapPlan.comes_out_at()`), and no other door does. The doorway is beside the foot of the flight he comes down,
and the lobby's door lies 49 degrees below level from there, so from the doorway a stick pointed at that door walked her
up the flight into him, which was the fault of three reviews in a row. From the landing every stick from level down takes
her to the flight down. **He starts 45px down his line** (`BuildingPlan.PURSUER_STARTS_DOWN`), on the first steps of the
top flight: from the top landing somebody who walks was out of the lobby's door before he had them. His speed and his
badge are unchanged, and his warning is 1.02s of the 1.0 every danger owes.

**It takes the place of these words of the player's:**

- "okay let's keep the number of floors", "also on the outside" and "so we keep the three floors above the ground floor"
  (PLAYTEST-136), said when a floor was half as high and since "the pursuer won't work" on two.
- "then the pursuing guy should respawn forcing to switch the side again" (PLAYTEST-94): there is no second change of side.
  He comes again only when she goes back and takes the door again.
- "don't place him higher up" (inbox #782 in minty-lemur), said of a man who ran up the stairs at her.

"player should have to run to the door" (inbox #764 in minty-lemur) stands.

**She sets off from a door once its picture is there**, at every door of the building: what is held since before the
door takes her on from that moment. The black gave a walker a head start of 0.35 s that a player who waited to see the stairs
did not have, and with it nobody could stand for more than 0.2 to 0.5 s, by line, at her pace of 124 and 227 px/s
(coral-rabbit). Without it the masked man needs no pace of his own.

**How long she may stand before she runs**, in seconds from the moment the door's picture is there, measured with her
real body, the real doors and their fades (`tests/probes/escape_stairwell_guard_trigger.gd`), over his catch of 23.5px:

| what she does | through | nearest he comes |
|---|---|---|
| a stick from straight left to 80 degrees below, running, stood 0 to 0.6 | every one | 43px at 0.6, 19 past his catch |
| the same held all but straight down (85, 90 degrees) | none: she runs into the landing's floor | |
| down the landing first and then turning, stood 0.6 | all seven lines | 36px on the slowest, 12.5 past |
| the same, stood 0.7 | six of seven | |
| the same, stood 0.8 or more, 1.2 included | none | |

- **A walker** is caught with the stick straight left or from 45 degrees below it on, and at 5 to 40 degrees gets away by
  0.5 to 2.5 px past his catch, as the door's fade is taking her. By the lines down the landing first, six of seven are
  caught; the one steered the shortest way gets away by about 5 px.
- **Walking for 1.5 s and then running** gets through on every line; after 2 s two of seven are caught.
- **Up the wrong flight**, up and toward him, and then running: 0.2 s is in time after up to 0.3 s of standing, 0.35 s after up
  to 0.1 s, half a second never.
- **Standing where she is put down** is caught 0.9 s after the picture.
- **Turning back to the door** works only at once, walking or running, or about 0.1 s after at the latest.

**The player's sentence on going back is not kept, open to their overturn:** "some masked pursuers that run up the stairs
that can be avoided by going into a corridor and letting them pass." (the record M102, the finale's brief). The door takes
her back only if she turns as the stairs appear, since she is put down below it and he is past that door before she can
walk back, and he never passes, since a new man comes each time she steps out. The way to the lobby's door had to be free,
and he comes past the very door she came through. Keeping the sentence takes two changes: he runs down once and is gone (a
small change to who is sent at the door), and she has time to get back, which means putting her down in the doorway again,
where the stick pointed at the lobby's door walks her into him, or a man who starts later, whom a walker then gets away
from. The review item asks it. So does it ask of "we don't need to place her far away" (PLAYTEST-58), said of where a
checkpoint hut released her and of going back in by accident; here the door puts her down a tile and a half lower, and the
latch still keeps the door from taking her back by accident.

**Tried and not taken:** where the door puts her down, 40 and 44px below the doorway (the sticks nearest level were still caught),
and 48, which lies on the edge between two rows of the landing, where two runs of one probe differed; changing what a
press does on that flight while he is after her, against the player's stair rule in one room; a hint telling her to go
down the landing first, for a trap that need not be there; a man who starts later, which lets walkers get away; his line
carried on to the lobby's door, which catches nobody more, since he is 38 to 81px behind as the door takes them; a start
50px down his line, which leaves 5 ms over the warning owed; a pace of his own (190, 192, 193, 195 and 200 px/s), which
catches walkers who use the dark and leaves a runner less time; and, at her earlier pace, a man who comes down slower
while she stands in the doorway, against the rule that a charger from off screen enters her view already charging. The
1.2 s on every line that was asked for first cannot be had with a man who runs at one pace.

**Picks of the assistant's, open to the player's overturn:**

- **She is put down 50px below the doorway on his stairs** (above).
- **He starts 45px down his line** (above).
- **He may catch a walker on the threshold of the lobby's door**, while its fade begins, as on `main`, where the catch is
  asked every tick, fade or not. No runner is caught there.
- **She waits at every door until its picture is there** (above), a third of a second at each of the building's five.
- **His badge is up 0.22 s before he sets off**, inside the black. The player chose "No delay, as on main" (inbox #788 in
  minty-lemur) when a second of warning let a walker through. Without it his warning would be 0.8 s, less than the second
  every danger owes. He has to be on his stairs before she is put down on them, or she would see him appear.
- **The landing never holds her still.** The wedge between the two flights came to a point whose faces are square to the
  diagonals, so down-left from the row below the doorway stopped her dead, on `main`'s cells too. Off a stair she goes the way
  she presses (inbox #782 in minty-lemur), so the wall gave and not the press: the point is cut off, past the landing's edge she is
  on the flight down, and in the building a press more than 5 degrees off straight into a wall slides her along it, for the street's 15.
  A leaning face in place of an upright one was tried and still stopped her in places.
- **The door takes her back in at once while he is after her**, when she presses into its opening or steps up onto its tile.
  Any other door waits until she has been 48 px from it, and she was caught at a door that ignored her. A door that put
  her down off its tile takes a step up onto the tile as going back whether or not he is after her. Crossing its tile
  on the way down, off the wrong flight, is no turning back; it was at first, and put her back in the hallway.
- **A fresh man each time she takes that door again.** The first stays on his stairs otherwise, and going back in would be the way
  to be rid of him.
- **No explosion on the right stairs.** The player asked for explosions off screen, loud enough to cause excitement (the record
  M102, the finale's brief), and nothing of where one falls in the building. The first is due 16.6 s in: somebody who never
  stops is in the basement by then, as on `main`; it falls due on his stairs for somebody who has lost some 4 to 6 s before
  them, and then comes a second after she has left them, in the lobby. A later one due on his stairs is left out.
- **The lobby gives back 3.8 times what other ground does, and the vents and the bangs run 5.4 s ahead**, for the basement below.

**The basement is as hard as with three hallways.** The meter does not go down there, so its cost is what she brings in and
when she arrives, against three vents with periods of 4, 4.5 and 5.5 s and a bang every 22 s. The shorter way left
somebody who hesitated on the masked man's stairs with 18 to 43 points at its door, and the baby cried in 16 of 30 such walks.

- **What she brings in:** two hallways and a stair that gave it back are gone, so the lobby gives it back
  (`InteriorScene.EXCITEMENT_DECAY_LOBBY_MULTIPLIER`): from his stairs to the basement it was 9.5 s of walking and is about 3 s. She
  is at 0 at the basement's door in every walk measured that ran only from him.
- **When:** somebody who never stops is there 15.3 s in and walks on 0.35 s later, for 21.3 s on three hallways. The vents and
  the bangs run 5.4 s ahead (`BuildingPlan.FINALE_CLOCKS_AHEAD`), 0.25 s less than she now arrives sooner.

The meter at the exit, by how long she stands on the first hallway she crosses, running only from the masked man, both parents
the same (`docs/evidence/escape-two-hallways-2026-12-22/basement.txt`):

| stands, s | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 | 21 | 22 | 23 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| three hallways | 46 | 23 | 16 | 13 | 49 | 25 | 12 | 7 | 69 | 47 | 35 | 20 | 23 | 27 | 14 | 12 | 42 | 41 | 29 | 17 | 31 | 55 | 42 | 13 |
| two | 43 | 37 | 9 | 6 | 45 | 26 | 13 | 2 | 18 | 48 | 35 | 21 | 16 | 28 | 15 | 5 | 38 | 42 | 29 | 15 | 23 | 56 | 43 | 28 |

And by how long she stands on his stairs once she sees them, after 0 to 4 s in the hallway: after 0.2 s 46 to 6 where
three hallways gave 42 to 12, after 0.6 s 40 to 3 where they gave 24 to 13. The most any of them is above three hallways is
18 (39 for 22, 0.6 s in the hallway and 0.2 s on the stairs). After 0.8 s on the stairs he has her. Nobody who ran only from
him cried. Somebody who runs all the way cries on every one of three walks with three hallways, and on one of three with two,
the other two getting out with the meter at 100. The building takes 21.3 s in place of 26.7 for one who never stops.

**Tried:** without the lobby's share, 93 at the exit after 8 s and a stand of 0.4 s. At an earlier pace of hers: no clocks ahead,
79 for no wait where three hallways gave 15; the first bang alone moved to 14 s, 98 after 10 s; every bang due on his stairs
waiting, 100 after 21.4 s for 83; every one left out, and nobody who walks down without stopping hears an explosion in the
building.

**Left out:** the suite of the badge with the camera interpolated. He is a building's length away while his badge is up and
in her sight as she comes out, so there is no edge of the view for a frame to fall on either side of.

Evidence: `docs/evidence/escape-two-hallways-2026-12-22/`.

