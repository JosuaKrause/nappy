# The escape's flames and flash are held where they are

**What there is** (the review of #2778, two points):

- `tests/test_building_rooms.gd` keeps its own copy of where the flames on the stairs lie (`_ON_THE_STAIRS_BOX` in `fire_look.gd`): a picture moved there leaves the case asking about the old place, and it passes with flames over her. The recording drawer already has the box the flames were painted in (`flames.back().rect`).
- No suite holds the line that puts the rooms' light back as a flash ends (`_rooms.flash(false)` in `src/interior/interior_scene.gd`): with it taken out `test_building_rooms`, `test_interior` and `test_interior_masked_man` pass, and every flash ends in the wrong light.

**Built when:** the flames' case asks where they were painted, and a suite goes red with that line taken out.
