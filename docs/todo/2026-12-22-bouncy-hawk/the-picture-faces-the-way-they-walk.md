# The picture faces the way they walk

**What happens:** somebody in the crowd wants to step aside, and the edge of the part of the sidewalk they walk on, or a figure, stops the step. They walk straight on but are drawn at a slant, since the picture follows where they want to go and not where they go. In city 90210 on day 9, at (1087, 2066), a walker goes straight up the screen for 22 ticks drawn facing up and to the right. With the 32 pictures the foot slides 2.6 px a tick meanwhile.

**What it should do:** a walker is drawn facing the way they really move.

**Not looked into yet:** how often it happens, and whether a picture that follows the real step flickers between two views where the step aside is stopped and let go in turn.

**Files:** the crowd's walkers (`src/crowd/walker_strategy.gd`, `walker_figure.gd`) and their suites; **crowd-traffic** governs them. **Check:** the same place and day, and the count of ticks in which the view and the way walked differ, over several cities, before and after; nobody moves differently, and nobody's view goes back and forth.
