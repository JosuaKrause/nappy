# A sweep over the tile grid

Read this before writing a flood fill, a reach field or any loop that asks a question of every
tile.

## What a sweep must stop at

`Tile::is_walkable()` decides every tile type, and it is not the whole answer: the
precinct bollards and a quiet square's statue or fountain footing are posts standing on
otherwise walkable tiles (`CityMap::post_tiles()`), so a sweep over the tiles that a body or a
flood must obey also blocks those tiles, as `walk_field_from()` does, or it walks straight
through every row; a sweep that a figure walks lays the day's record
over it too (`ground_for()`, the closures, the soft seals and the bodies its `Mover` names).
Only `wall_between()`'s sight walk leaves the posts open, on purpose; `clear_line()`, the
pursuers' notice and lunge line, asks `passable()` for the mover it is handed and is blocked by a
post. The sweeps of `facts` keep a field as one flat array over the grid.
