# azure-bison — The escape has two hallways above the lobby · 2026-12-22

The player, seeing the city at people's scale, where a floor is twice as high: "I noticed home doesn't have the right
amount of floors anymore -- maybe we need to change escape?" and "I think one to three floors are okay. four might be too
much"; and, offered three ways, one of their own: "two hallways forced left side first which has a fire. second you enter
in the middle and the man chases from the top floor" (inbox #2568 in frosty-elk). Of the clip of it: "Escape with two
hallways -- looks fine" (inbox #2580 in plush-magpie).

**Built.** One hallway goes. Her floor is the top one, its right side shut by the rubble, so she takes the left stairs.
The fire stands below the next floor, so she crosses that hallway and comes out in the middle of the right stairs. Her
step onto the hallway's door sends the masked man down them from the top floor; she runs to the lobby's door. The front of
her home has three floors, the neighbor's boarded window on the top one.

**It takes the place of these words of the player's:**

- "okay let's keep the number of floors", "also on the outside" and "so we keep the three floors above the ground floor"
  (PLAYTEST-136), said when a floor was half as high and since "the pursuer won't work" on two.
- "then the pursuing guy should respawn forcing to switch the side again" (PLAYTEST-94): there is no second change of side.
  He comes again only when she goes back and takes the door again.
- "don't place him higher up" (inbox #764 in minty-lemur), said of a man who ran up the stairs at her.

"player should have to run to the door" (the same note) stands.

**How long she may stand before she runs**, in seconds from the moment the door's picture is fully there, tried in
steps of 0.1 with her real body, the real doors and their fades. In the fade of the lobby's door he comes to 36.7 px of her
at best on a slow line, his line ending at the foot of that landing, so the 15 px to spare that were asked for cannot be
told there from a clean escape, and the table takes 10 px over his catch of 23.5. The clip the player saw had him at
148 px/s; he runs at 140 now, along the inner side of the landing, which is shorter. A walker is caught on every line.

| Her line onto the flight | 10 px to spare | through at all |
|---|---|---|
| down-left from row 8, once past the doorway | 0.8 | 0.9 |
| down-left from row 9, the quickest | 0.8 | 0.9 |
| steered down the shortest way | 0.7 | 0.8 |
| down-left from row 10 | 0.6 | 0.8 |
| plain left from row 10 | 0.6 | 0.8 |
| plain left from row 11 | 0.5 | 0.7 |
| up-left from row 11, the slowest | 0.4 | 0.6 |

**What limits it** is her and not him: he has to catch the quickest walker, who is at the foot of the stairs 4.1 s after
she is put on them, and a runner needs 2.97 to 3.67 s by line until the lobby's door has carried her off. That difference, less
the 0.35 s of the first door's fade, is all there is, and his start, his speed and the moment he sets off move him inside it and
do not widen it. **The 1.2 s on every line that was asked
for cannot be had with a man who runs at one pace.** Offered and not taken:

- **She cannot walk until a door's picture is fully there**, at every door of the building: 0.72 to 1.18 s by line.
- **He comes down slower while she stands in the doorway and runs once she leaves it**, at 70 px/s: 1.08 to 2.02 s. Against
  the rule that a charger from off screen enters her view already charging.

Walking down for 1.5 s first and then running gets through on every line, 36.7 px from him at the nearest. Half a second
up the wrong flight and then running gets through only if she did not stand first, and not on the slowest line. Standing in
the doorway is caught at 1.6 s.

**What is still lost, and why.** A stick held from the doorway's own row, level to 65 degrees below level, takes her up the
flight he comes down, and she is caught; down and left held together as she comes out is one of these. So does 0 to 30
degrees from the row below, at a walk. That is the player's own rule for a stair, where a press to its side walks it (inbox #783 in
minty-lemur), so it stands: she goes down the landing first. A stick held straight down, or within 5 degrees of it, runs her
into the landing's bottom, where she stands until she turns it.

**Picks of the assistant's, open to the player's overturn:**

- **The landing never holds her still.** The wedge between the two flights came to a point whose faces are square to the
  diagonals, so down-left from the row below the doorway stopped her dead, on `main`'s cells too. Off a stair she goes the way
  she presses (inbox #782 in minty-lemur), so the wall gave and not the press: the point is cut off, past the landing's edge she is
  on the flight down, and in the building a press more than 5 degrees off straight into a wall slides her along it, for the street's 15.
  A leaning face in place of an upright one was tried and still stopped her in places.
- **The door takes her back in at once while he is after her.** Any other door waits until she has been 48 px from it, and she
  was caught at a door that ignored her. Turning round works up to 0.4 s after the picture is there (29.5 px), walking.
- **A fresh man each time she takes that door again.** The first stays on his stairs otherwise, and going back in would be the way
  to be rid of him.
- **No explosion on the right stairs.** The player asked for explosions off screen, loud enough to cause excitement (the record
  M102, the finale's brief), and nothing of where one falls in the building. For somebody who never stops the first came 0.7 s
  after she stepped out in front of him. It comes a second after she has left the stairs, in the lobby; a later one due there is left out.
- **The basement as hard as before**, below.

**The basement is as hard as with three hallways.** Its cost is when she arrives, against three vents with periods of 4,
4.5 and 5.5 s and a bang every 22 s, where the meter does not go down. She reaches it 9.2 s sooner, so the vents and the
bangs run 9.2 s ahead (`BuildingPlan.FINALE_CLOCKS_AHEAD`). The meter at the exit, by how long she stands on the first
hallway she crosses, running only from the masked man:

| stands, s | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 8 | 10 | 12 | 14 | 16 | 18 | 19 | 20 | 22 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| three hallways | 15 | 72 | 45 | 31 | 17 | 32 | 37 | 38 | 49 | 24 | 56 | 27 | 57 | 39 | 24 | 76 |
| two, the clocks as they were | 79 | 47 | 46 | 48 | 24 | 33 | 58 | 25 | 69 | 34 | 28 | 26 | 41 | | 39 | |
| two, as built, no bang on the right stairs | 25 | 72 | 47 | 32 | 16 | 30 | 37 | 38 | 50 | 24 | 57 | 27 | 66 | 50 | 24 | 77 |

Of the 28 waits of 0 to 27 whole seconds, 25 are within 3 points of three hallways; 0, 18 and 19 s are 9 to 11 above,
since a bang comes in the lobby then. **Where the bang waits was measured too.** Every one due on the right stairs waiting put
the meter at 100 for somebody who stands 21.4 s, where three hallways give 83, and 20 above them up to 22.6 s. Every one left out gave 15 at
0 s, and nobody who walks down without stopping would hear an explosion in the building.

Moving the first bang alone, to 14 s, was tried: 70 at 0 and 98 at 10. One who runs all the way cries at the vents or
before them in every one of the three. The two parents walk alike, so one run stands for both. The building takes 24.6 s
in place of 33.8 for one who never stops.

**Left out:** the suite of the badge with the camera interpolated. He is a building's length away while his badge is up and
in her sight as she comes out, so there is no edge of the view for a frame to fall on either side of.

Evidence: `docs/evidence/escape-two-hallways-2026-12-22/`.

