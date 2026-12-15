# gentle-plover — Do the parked vans read along their street · 2026-12-14

Run `tools/run.sh --seed 4242 --day 8 --spawn event:delivery_van --invincible --player-view`: two
delivery vans stand either side of a street running up, the one on the west sidewalk seen from the
front and the one on the east from behind, with a repair van seen from behind beyond them. For the
ice cream van, `tools/run.sh --seed 4242 --day 9 --spawn event:ice_cream_van --invincible
--player-view`; for the riot van, `--day 10 --spawn event:night_raid`; for the moving vans,
`--day 8 --spawn event:moving_van` (a street running up) and `--day 1 --spawn event:moving_van`
(one running across). Day 7's task van, the package's delivery van, stands the same way.

The question a run answers: does a van parked along a street running up read as a van at the curb,
its nose the way the traffic beside it goes?

What is told rather than asked, each open to the player's overturn:
- The repair van has one end picture, from behind with the manhole in front of it, so on a street
  running up it shows it on both sidewalks. The moving van shows its front where its lane goes down
  the screen and its ramp where it goes up.
- The truck that backs into a building keeps standing across the sidewalk, its tail in the
  building: the entry's reading of "always", since it is backing into the wall.
- The burnt-out cars keep lying across the street, read from "broken cars look good" (inbox #2333
  in pebbly-otter), said of the four wrecks lying across both kinds of street.
- A van end on is taller on screen than side on, so it hides more of whatever stands just above it.

![Before and after on a street running up](../evidence/parked-along-the-street-2026-12-14/up.png)

![Before and after on a street running across](../evidence/parked-along-the-street-2026-12-14/across.png)
