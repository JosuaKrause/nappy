# brisk-finch — her building looks like a house, windows all the way across; the escape has windows along its wall · 2026-12-03 · not from an entry

(inbox #1971 in merry-swan, the player's chat of 2026-12-04, with its appended words. It refines
[breezy-gecko-curly-ibis](2026-11-01-breezy-gecko-curly-ibis.md), which answered inbox #1955 in merry-raven
with "the outside shows the escape's floors and window counts and nothing else".)

**What the player said.** Her building "doesn't make sense: why are there only four windows?", it "should
just look like a normal house with windows all the way". A screenshot of her front with eight windows across
on four floors, her door in the middle of the bottom row with three windows each side, was "the correct
layout". Then: the inside can differ slightly for artistic reasons (the neighbor's boarded window shows
outside and could not show in the escape); "the number of floors must be correct", windows are "a bit more
relaxed" since it needs to look right both inside and outside; and "there are too few windows in the escape".

**What is built.**

- **The front** has a window in every column of every floor, the ground floor included, except the columns
  her street door stands in front of (the door, 26px, straddles two of the lot's eight columns). Before this
  it drew four windows a floor and none on the ground floor. `City` hands the building the door's span
  (`Building.mark_as_her_building()`); `Building._column_under_door()` blanks the two columns, as it did
  before breezy-gecko-curly-ibis deleted it.
- **The escape's hallways** follow the player's own pattern for the north wall (inbox #1971 in merry-swan: window and wall
  lamp three times, a window, the lift, a window, wall lamp and window three times): `W L W L W L W E W L W L W L W`,
  fifteen tiles, eight windows (the front's eight), six lamps, the lift in the middle. The hallway grows
  from fourteen tiles to fifteen so the pattern fits exactly: `HALLWAY_LENGTH` 15, the lift at column 7,
  windows at the even columns, lamps at 1, 3, 5, 9, 11 and 13, the stair doors at columns 0 and 14 of the
  south row (under a window each). Her own door (`HALLWAY_START_COLUMN`) is column 7, opposite the lift;
  `TOP_FLOOR_RUBBLE` keeps columns 8 and 9 (between her door and the right stair door), column 8 being
  a window; the apartment recesses stay at 2, 5, 7 and 10. The lobby, the hallway's width, has a window in each
  of the eleven columns its entrance door, lift and lamps leave free (`LOBBY_WINDOW_COLUMNS`), where it had none.
  A blast lifts the lobby's light with its windows, as a hallway's (`InteriorScene._lighting_at()`), now that the
  lobby has windows to flash.
- **The chandelier** (`InteriorScene._add_chandeliers()`) hung one row up from each hallway's waypoint, which is
  column 7, where the lift now stands, so it would have hidden the lift door. It hangs over the window beside
  the lift, one column west (`CHANDELIER_OFFSET`). Hanging it lower, over the corridor floor, put the bulbs on
  her head and was rejected; dropping it was not tried, the six lamps notwithstanding.
- **Windows are not matched count for count.** The floors are (four from the street up, tested in
  `tests/test_home_block.gd` against the escape's own plan), and `tests/test_home_block.gd` holds the
  hallways' exact wall pattern and that the front has a window in every column but the door's. The
  lobby's eleven windows and the front's six beside the door are not tied.

**The builder's choices, open to the player's overturn** (none of the player's words place them; the
screenshot, with three windows each side of her door, is the player's own "correct layout" and not one of
them):

- **The lobby's eleven windows**, one in every column its entrance, lift and lamps leave free. Read for it:
  "there are too few windows in the escape" and the player's wall pattern for the hallways, which names no
  lobby.
- **The stair doors under the end windows**, columns 0 and 14 of the south row, inside the fifteen-tile run.
  The reading filed with the player's words (merry-swan #1971) puts them outside the run, which a seventeen-tile
  hallway with doors at columns 0 and 16 would do; the doors stand in the south row and never break the north
  wall, so the pattern reads the same either way, and the hallway stays fifteen tiles.
- **The chandelier's new place**, over the window west of the lift (above).

**Evidence.** `docs/evidence/home-windows-all-the-way-2026-12-04/` (its README names each picture): her front
on seed 4242 on day 1 before and after, her whole front with its top floor and cornice, day 11's boarded
neighbor window, and an escape hallway after.
