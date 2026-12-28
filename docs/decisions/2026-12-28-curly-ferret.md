# curly-ferret — The day's map on the M key of the new game · 2026-12-28 · not from an entry


The player asked for the map on the M key in the debug build (inbox #3023 in crisp-badger).

**What was built.** `frame-figures` holds the map as one more layer of the debug view (`map`, `map/still.rs`,
`map/legend.rs`), its switch in `Switches` beside the seven number keys. It draws what the old game's day map drew
(`src/telemetry/telemetry_map.gd`): the ground, the closed tiles darkened, the main road, the day's routes, what
the day placed by its role with a band where it goes along a way, what was built over, the calm areas' outlines,
the closed streets' mouths and home; and new on it her place with the way she faces, the way she walked and ran
since the dawn, and a line of words for each color. `?layers=map` (and `--layers map`) is read by
`RunConfig::asks_for_the_map()`. The root hands it nothing yet.

**Held beside the old game.** On city 4242, days 1, 5 and 12, the new map and the picture `TelemetryMap` writes at
dawn agree tile for tile but for her mark and the grown home. Day 12 has one more wall mark in the old picture,
which the new game's day on the builders' base has no plan for: the difference is the day's, not the map's.

**Cost**, a release build on the builders' machine, a whole city of 194 by 204 tiles: some 2,500 lines on the
list; the first picture that shows it 1.3 to 2.2 ms, each later one 50 to 80 microseconds. Off, nothing is asked
of it; her way is one comparison of distance a step, in a debug build alone.

**Choices, each open to the player's overturn.**

- The day's routes are the whole tree of them, as the old map drew its corridor, and the main road stays on it.
- The white tile the old picture put in a thing she came near is left out: no part measures that any more.
- Her way is kept in every debug build whether or not the map shows, so that it holds the whole day.
- A release page asked for its readout (`?debug=1`) has no map, though it has the number keys' layers by address.
- A tap on the map or on its words takes it away; a tap beside them goes to the game.
- Home is grown to 4 by 4 tiles and her way is stronger than in the old picture, for a phone.

**Rejected.** A picture of the grid drawn once into a texture: the list the parts draw into holds no picture made
at run time, so the ground is laid as rectangles of one color, merged across and down, made once and kept.
