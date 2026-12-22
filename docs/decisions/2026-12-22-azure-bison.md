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

**How long she may stand before she runs**, in seconds from the moment the door's picture is fully there, with 15 px to
spare over his catch of 23.5 px, on her real body stepped at the game's 30 Hz. The clip the player saw had him at 148 px/s;
he runs at 140 now, along the inner side of the landing, which is shorter. A walker is caught on every line in both.

| Her line onto the flight | the clip, 148 px/s | now, 140 px/s | through at all, now | the limit, by her own times |
|---|---|---|---|---|
| down-left from row 9, the quickest | 0.72 | 0.82 | 0.95 | 1.12 |
| down-left from the doorway's own row, once past it | 0.72 | 0.68 | 0.82 | 1.12 |
| steered down the shortest way | 0.65 | 0.65 | 0.85 | 0.85 |
| down-left from row 10 | 0.65 | 0.65 | 0.85 | 0.82 |
| plain left from row 10 | 0.62 | 0.62 | 0.82 | 0.79 |
| plain left from row 11 | 0.45 | 0.45 | 0.65 | 0.62 |
| up-left from row 11, the slowest | 0.32 | 0.32 | 0.48 | 0.49 |

**What was gained** is a slower man for the same time, and a tenth of a second on the quickest line. **What limits it** is
her and not him: the quickest walker is on the lobby's door 4.27 s after she is put on the stairs, a runner needs 2.8 to
3.43 s by line, and the difference less the 0.35 s of the door's fade is all there is (the last column, with nothing to
spare; the third column passes it by a few hundredths where he is not yet at the door as she slips in). His start, his
speed and the moment he sets off move him inside that limit and not the limit. **The 1.2 s on every line that was asked
for cannot be had with a man who runs at one pace.** Offered and not taken:

- **She cannot walk until a door's picture is fully there**, at every door of the building: 0.72 to 1.18 s by line.
- **He comes down slower while she stands in the doorway and runs once she leaves it**, at 70 px/s: 1.08 to 2.02 s. Against
  the rule that a charger from off screen enters her view already charging.

Walking down for 1.5 s first and then running clears him by 43 px or more on every line. Half a second up the wrong flight
as the picture comes clears him on all but the slowest line, by half a pixel on plain left from row 11. Standing in the doorway is caught at 1.6 s. Going back into
the hallway works when she turns back within 0.7 s. In the fade of the lobby's door he passes her at 33 px or more
wherever she had the 15 px to spare, on the three lines asked.

**The basement is as hard as with three hallways.** Its cost is when she arrives, against three vents with periods of 4,
4.5 and 5.5 s and a bang every 22 s, where the meter does not go down. She reaches it 9.2 s sooner, so the vents and the
bangs run 9.2 s ahead (`BuildingPlan.FINALE_CLOCKS_AHEAD`). The meter at the exit, by how long she stands on the first
hallway she crosses, running only from the masked man:

| stands, s | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 8 | 10 | 12 | 14 | 16 | 18 | 20 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| three hallways | 15 | 72 | 45 | 31 | 17 | 32 | 37 | 38 | 49 | 24 | 56 | 27 | 57 | 24 |
| two, the clocks as they were | 79 | 47 | 46 | 48 | 24 | 33 | 58 | 25 | 69 | 34 | 28 | 26 | 41 | 39 |
| two, the clocks 9.2 s ahead | 25 | 72 | 47 | 31 | 16 | 32 | 36 | 38 | 49 | 24 | 56 | 27 | 66 | 26 |

Moving the first bang alone, to 14 s, was tried: 70 at 0 and 98 at 10. One who runs all the way cries at the vents or
before them in every one of the three. The two parents walk alike, so one run stands for both. The building takes 24.6 s
in place of 33.8 for one who never stops.

**Left out:** the suite of the badge with the camera interpolated. He is a building's length away while his badge is up and
in her sight as she comes out, so there is no edge of the view for a frame to fall on either side of.

Evidence: `docs/evidence/escape-two-hallways-2026-12-22/`.

