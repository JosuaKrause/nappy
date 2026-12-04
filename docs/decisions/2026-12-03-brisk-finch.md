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
- **Windows are not matched count for count.** The floors are (four from the street up, tested in
  `tests/test_home_block.gd` against the escape's own plan), and `tests/test_home_block.gd` holds the
  hallways' exact wall pattern and that the front has a window in every column but the door's. The
  lobby's eleven windows and the front's six beside the door are not tied.

**One reading to overturn: the ground floor beside the door has windows**, three each side, as in the
screenshot; the lobby's ten windows are the inside's answer.

**Evidence.** `docs/evidence/home-windows-all-the-way-2026-12-04/`: her front on seed 4242, day 1, before
and after, and an escape hallway after.
