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

**How long she may stand before she runs**, in seconds from the moment the door's picture is there, tried in steps of 0.1
with her real body, the real doors and their fades. In the fade of the lobby's door he comes to 36.7 px of her at best on a
slow line, his line ending at the foot of that landing, so the 15 px to spare that were asked for cannot be told there from
a clean escape, and the table takes 10 px over his catch of 23.5.

| | 10 px to spare | through at all |
|---|---|---|
| each of the seven lines down, the quickest and the slowest alike | 0.6 | 0.7 |
| the same with a pace of his own, 195 px/s, and no wait for the picture | 0.2 to 0.5 | 0.3 to 0.6 |

- **A walker is caught on every line**, on the three quickest ones 3.1 s after the picture, a step from the lobby's door.
- **What limits it is him passing the doorway**, 1.1 s after the picture: whoever still stands there is caught.
- Walking down for 1.5 s first and then running gets through on every line, 36.7 px from him at the nearest; 2 s is caught on the slowest.
- A fifth of a second up the wrong flight and then running gets through on every line after up to 0.3 s of standing, a third of a second
  after up to 0.2 s, half a second never.
- Turning back to the door works up to 0.3 s after the picture (34 px), walking.

**Tried and not taken:** a pace of his own (190, 192, 193, 195 and 200 px/s), which catches walkers who use the dark and leaves a
runner less time; and, at her earlier pace, a man who comes down slower while she stands in the doorway, against the rule that a
charger from off screen enters her view already charging. The 1.2 s on every line that was asked for first cannot be had
with a man who runs at one pace.

**What is still lost, and why.** A stick held from the doorway's own row, level to 60 degrees below level at a run and to 70 at a walk, takes her
up the flight he comes down, and she is caught; down and left held together as she comes out is one of these. So does 0 to 30
degrees from the row below, at a walk. That is the player's own rule for a stair, where a press to its side walks it (inbox #783 in
minty-lemur), so it stands: she goes down the landing first. A stick held straight down, or within 5 degrees of it, runs her
into the landing's bottom, where she stands until she turns it.

**Picks of the assistant's, open to the player's overturn:**

- **She waits at every door until its picture is there** (above), a third of a second at each of the building's five.
- **His badge is up 0.22 s before he sets off**, inside the black. The player chose "No delay, as on main" (inbox #788 in
  minty-lemur) when a second of warning let a walker through. Here no walker gets through, and without it his warning would be
  0.84 s, less than the second every danger owes. He has to be on his stairs before she is put down on them, or she would see him appear.
- **The landing never holds her still.** The wedge between the two flights came to a point whose faces are square to the
  diagonals, so down-left from the row below the doorway stopped her dead, on `main`'s cells too. Off a stair she goes the way
  she presses (inbox #782 in minty-lemur), so the wall gave and not the press: the point is cut off, past the landing's edge she is
  on the flight down, and in the building a press more than 5 degrees off straight into a wall slides her along it, for the street's 15.
  A leaning face in place of an upright one was tried and still stopped her in places.
- **The door takes her back in at once while he is after her**, when she presses into its opening or steps back onto its tile toward
  it. Any other door waits until she has been 48 px from it, and she was caught at a door that ignored her. Crossing its tile
  on the way down, off the wrong flight, is no turning back; it was at first, and put her back in the hallway.
- **A fresh man each time she takes that door again.** The first stays on his stairs otherwise, and going back in would be the way
  to be rid of him.
- **No explosion on the right stairs.** The player asked for explosions off screen, loud enough to cause excitement (the record
  M102, the finale's brief), and nothing of where one falls in the building. For somebody who never stops the first came 0.7 s
  after she stepped out in front of him. It comes a second after she has left the stairs, in the lobby; a later one due there is left out.
- **The lobby gives back 3.8 times what other ground does, and the vents and the bangs run 5.4 s ahead**, for the basement below.

**The basement is as hard as with three hallways.** The meter does not go down there, so its cost is what she brings in and
when she arrives, against three vents with periods of 4, 4.5 and 5.5 s and a bang every 22 s. The shorter way left
somebody who hesitated on the masked man's stairs with 18 to 43 points at its door, and the baby cried in 16 of 30 such walks.

- **What she brings in:** two hallways and a stair that gave it back are gone, so the lobby gives it back
  (`InteriorScene.EXCITEMENT_DECAY_LOBBY_MULTIPLIER`): from his stairs to the basement it was 9.5 s of walking and is 2.5 s. She is
  at 0 at the basement's door in every walk measured that ran only from him.
- **When:** she is there 15.6 s in and walks on 0.35 s later, for 21.3 s (`BuildingPlan.FINALE_CLOCKS_AHEAD`).

The meter at the exit, by how long she stands on the first hallway she crosses, running only from the masked man, at her pace of today:

| stands, s | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 | 21 | 22 | 23 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| three hallways | 46 | 23 | 16 | 13 | 49 | 25 | 12 | 7 | 69 | 47 | 35 | 20 | 23 | 27 | 14 | 12 | 42 | 41 | 29 | 17 | 31 | 55 | 42 | 13 |
| two | 43 | 34 | 5 | 10 | 46 | 22 | 9 | 4 | 64 | 45 | 32 | 17 | 20 | 24 | 11 | 9 | 39 | 39 | 26 | 14 | 28 | 52 | 39 | 24 |

And by how long she stands on his stairs once she sees them, with 0 to 8 s in the hallway before: after 0.2 s 41 to 3
in place of 42 to 12, after 0.4 s 51 to 3 in place of 50 to 10, after 0.6 s, the longest that gets her down, 38 to 6
in place of 24 to 13 (0 to 4 s before). The most any of them is above three hallways is 16 (40 for 24, no wait and 0.4
s). Nobody cried. The mother and the father give the same numbers. Somebody who runs all the way cries on every one of
three walks with three hallways, and on one of three with two. The building takes 21.3 s in place of 26.7 for one who
never stops.

**Tried:** without the lobby's share, 93 at the exit after 8 s and a stand of 0.4 s. Before her pace changed: no clocks ahead, 79 for no wait where three
hallways gave 15; the first bang alone moved to 14 s, 98 after 10 s; every bang due on his stairs waiting, 100 after 21.4 s for
83; every one left out, and nobody who walks down without stopping hears an explosion in the building.

**Left out:** the suite of the badge with the camera interpolated. He is a building's length away while his badge is up and
in her sight as she comes out, so there is no edge of the view for a frame to fall on either side of.

Evidence: `docs/evidence/escape-two-hallways-2026-12-22/`.

