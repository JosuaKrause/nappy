# Playtest jolly-bison — The water splashes up the sea wall

2026-12-04.

## #2017

1. **The note.**

   > one thing about the water and the boardwalk wall. the sdf could allow some overdraw up the wall. white should be allowed at the highest point (eg 1/8 of a tile up) and then smaller numbers go less high up. that way we could emulate waves splashing against the walls

2. **Context** (the assistant's):

   Said in the orchestrating session on 2026-12-05. "The boardwalk wall" is the sea wall on the city's south edge: the bulkhead row (`art/tiles/bulkhead.svg`, an opaque tile in the three-quarter view, the promenade's coping at its top), with the south water starting at its foot on the row below (docs/CITY.md, docs/GRAPHICS.md). The water is `assets/shaders/south_water.gdshader`, drawn into one repeating tile by `SouthWaterTile` (`src/city/south_water_tile.gd`): a blue base crossed by white outlines between drifting Voronoi centroids, the outline's whiteness coming from each pixel's distance to the nearest region edge (the "sdf").

3. **Read as:** (the assistant's interpretation, not the player's words)

   Let the water draw a little way up the sea wall's face, from the waterline: where the water's value at the wall's foot is full white, it may reach the highest, about an eighth of a tile up; dimmer values reach proportionally less high. As the outlines drift, the white flickers up and down the wall like waves splashing against it. A drawing change at the water's edge only; how the height maps from the value, and the exact maximum, are open.
