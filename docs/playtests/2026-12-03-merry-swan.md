# Playtest merry-swan — Her building looks like a normal house, with windows all the way across

2026-12-03.

## #1971

1. **The note.**

   > so the architecture of the home doesn't make sense. why are there only four windows?

2. **The player's words.**

   > it should just look like a normal house with windows all the way

3. **Context** (the assistant's):

   Said in the chat on 2026-12-04, two messages in a row. Her building's front (#1960, inbox #1955 in merry-raven: the outside matches the escape's number of floors and windows, nothing else) draws four floors: the lobby with no window (the orchestrator's pick) and three upper floors with four windows each, because each escape hallway (src/interior/interior_map.gd: HALLWAY_LENGTH 14, WINDOW_COLUMNS [2, 4, 9, 11]) has four windows on its north wall.

4. **Read as:** (the assistant's interpretation, not the player's words)

   Her building's front looks like an ordinary house: windows across the whole front on every floor, the ground floor included, not four to a floor. The escape still matches the outside in floors and windows (inbox #1955 in merry-raven), so the escape's hallways gain windows along their wall to match, where the lift, the stair doors and the lamps leave room (the orchestrator's reading, open to overturn).

5. **The player's words.**

   > this is the correct layout

6. **Context** (the assistant's):

   Said in the chat on 2026-12-04 with a screenshot (saved at .claude/briefs/designs/home-windows/correct-layout-2026-12-04.png): her building's front, four rows of windows eight across on a brick face, the front door in the middle of the bottom row with three windows left of it and three right, a cornice band above, and below the face the stoop's steps between two lower bands, each with a row of windows.

7. **Read as:** (the assistant's interpretation, not the player's words)

   The screenshot is the outside as it should be: eight windows across on each floor, the door central on the ground floor. Read with the earlier two messages, "only four windows" is the escape's inside (each hallway has four), so the escape's hallways and lobby gain windows to match this front, and the front itself stays as the screenshot shows (the orchestrator's reading, open to overturn).

8. **The player's words.**

   > inside can differ slightly for artistic reasons. for example we want to be able to see the neighbors window boarded up. but that wouldn't work with how escape looks like. but that is fine

9. **Context** (the assistant's):

   Said in the chat on 2026-12-04, after the orchestrator's reading that the escape's hallways gain windows so the inside matches the outside per floor (inbox #1955 in merry-raven asked the outside match the escape's number of floors and windows). The neighbor's boarded window (Building.NEIGHBOR_WINDOW_SEALED, an upper-floor window boarded over on her front) is drawn on the outside only.

10. **Read as:** (the assistant's interpretation, not the player's words)

    The inside and the outside need not match window for window: the escape's hallways get windows along their wall like a normal house, close to the front's, and the outside keeps details the inside cannot show, such as the neighbor's boarded window. The strict per-floor count match is dropped; a test holds only that both read as the same building (floors equal, windows along each floor).

11. **The player's words.**

    > the number of floors must be correct. windows is a bit more relaxed. since it needs to look right both in the inside and in the outside

12. **Context** (the assistant's):

    Said in the chat on 2026-12-04, right after the note that the inside can differ slightly from the outside (the neighbor's boarded window).

13. **Read as:** (the assistant's interpretation, not the player's words)

    Floors match exactly between her building's outside and the escape; windows are matched loosely, each side drawn to look right on its own.

14. **The player's words.**

    > there are too few windows in the escape

15. **Context** (the assistant's):

    Said in the chat on 2026-12-04, after the floors-exact, windows-relaxed message. Each escape hallway today paints four windows on its 14-tile north wall (src/interior/interior_map.gd WINDOW_COLUMNS [2, 4, 9, 11]).

16. **The player's words.**

    > it should be (window walllamp) * 3 window elevator window (walllamp window) * 3

17. **Context** (the assistant's):

    Said in the chat on 2026-12-04, right after "there are too few windows in the escape". Today a hallway's north wall (src/interior/interior_map.gd, 14 tiles) is: stair door and lamp at column 0, windows at 2, 4, 9, 11, the lift at 6, stair door and lamp at 13.

18. **Read as:** (the assistant's interpretation, not the player's words)

    Each escape hallway's wall reads, left to right: window, wall lamp, window, wall lamp, window, wall lamp, window, elevator, window, wall lamp, window, wall lamp, window, wall lamp, window: fifteen tiles, eight windows (the front's eight across), six lamps, the lift in the middle. The stair doors stay at the hallway's two ends, outside this run.
