# breezy-gecko — Her home front is exterior again, with the escape's floor and window counts · 2026-12-03

(inbox #1955, the player's chat of 2026-12-03, appended with two corrections the same day;
[PLAYTEST-124](../playtests/PLAYTEST-124.md), statement 6: "a convincing house that also matches with
the interiors of the escape".)

**The misreading.** [breezy-gecko](2026-11-01-breezy-gecko.md) read statement 6 as "the outside wears
the inside's walls" and drew the home block's three buildings with the escape's plaster, brick and
four-pane window. The player's answer: the escape's wall pieces are not relevant to the outside of her
building, it does not look like the inside at all, that is not how buildings work, and matching the
interior means the number of floors and windows is the same and nothing else. The record
breezy-gecko stays as what was built then; this one is what holds now.

**What is built.**

- The eight pictures (`home_wall`, `home_wall_marked`, `home_brick`, `home_plinth`,
  `home_window_{dark,lit}`, `home_window_ground_{dark,lit}`) and their atlas membership are removed, and
  every building on the home block draws the district's own wall, windows and ground floor again,
  tinted as any building's. The drawing code and its tests go back to what they were before the swap.
- **Her own building**, the lot her street door stands in front of (`City._is_door_lot()`, handed to the building as `Building.mark_as_her_building()`, the
  lot whose world span overlaps the door's), has the escape's counts, read off the escape's plan:
  four floors from the street up (the lobby on the ground and three hallways above it; `City.HOME_BUILDING_WALL_ROWS` was
  already four) and, on each floor, the windows that floor has in the escape: none on the ground floor,
  which is the lobby (its wall holds the entrance door, a lift door and two lamps), and on each of the
  three floors above it the four windows of a hallway (`InteriorMap.WINDOW_COLUMNS`), placed along the
  front at the same shares of its width. Which of those windows are lit is the unchanged roll.
- The neighbor's boarded window (day 11 on) takes the third-floor window nearest the door, since the
  front no longer has a window in every column (`Building.has_window_at()`).
- `tests/test_home_block.gd` counts the floors and the windows per floor off `InteriorMap.build()` and
  holds her building's front to them on two seeds, and that no picture of the escape's walls is drawn;
  `tests/test_ground_floor.gd` holds the same on a hand-built front.

**One reading to overturn: the ground floor has no window.** PLAYTEST-123, statement 26, made her
building an exception to "a ground floor is shops or blank wall, never windows" and let it keep its
ground-floor windows; PLAYTEST-124, statement 11, took the window behind her door away. The lobby has
no window in the escape, and the player's rule for the match is that the number of windows is the
same, so her ground floor draws none. Keeping a few ground-floor windows would put the front's count
above the escape's; the earlier words allow windows there and do not ask for them. The column
blanking behind the door (`_column_under_door()`) has nothing left to do on that building and is
deleted with it.

**Not decided here.** The player said the counts hold for her own building and that nothing follows
for any other building, so no rule, test or sentence says what the other two lots of the home block
look like beyond how the code draws them.

**The review item is closed.** `docs/review/2026-11-01-breezy-gecko.md` asked whether draft C, A or B
of the crafted front reads best, and whether the lobby door, a hood and two sconces belong on the
front; with the escape's wall pieces off the outside there is no draft to judge and the question is
void, so the item is deleted. The drafts stay as evidence under
`docs/evidence/breezy-gecko-crafted-house-2026-11-07/`.

**Evidence.** `docs/evidence/merry-raven-home-front-exterior-2026-12-03/`: her front on seed 4242, day 1, before
(the plaster, brick and four-pane swap) and after.

**Review changes.** Which lot is hers is worked out once, by `City`, and handed to the building;
`CityFronts` and the height read that answer (the door's span is no longer handed to buildings). The
"home block keeps its ground-floor windows" term is deleted: it reached no building the game draws,
and the player said nothing follows for other buildings. Nothing drawn changes. Her window columns are
kept apart on any front width.
