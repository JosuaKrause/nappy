# amber-walrus — A standing event's physics body is read against the map's record, and a body that ignores its piece's axis fails it · 2026-12-04

The entry (filed 2026-11-24 from the review of the world-passability check) said the check "a body and its
record are one footprint" in `tests/test_world_passability.gd` read only the record and the laid-out pieces
(`StandingPiece`s), never the instance's physics body, so making the physics body ignore its piece's
direction passed every suite. It named two fixes and picked neither: a check that reads the body, or
renaming the check to what it reads.

## What was built

The first. `_test_a_body_and_its_record_are_one_footprint` builds an `EventInstance` from each planned
body's plan as before, now stands it in the tree so it puts its body down as the game does (a row whose body
waits for its notice to end, `BodySpec.SolidWhen.ONCE_IT_STARTS`, is stepped through the notice first), and
reads the `StaticBody2D` it made: each `CollisionShape2D`, placed and turned as the engine has it
(`global_transform`), covers the tiles whose middle lies inside its rectangle, capsule or circle, and the tile
its own middle stands on. Those tiles, over all its shapes, are compared with the plan's recorded tiles
(`EventSpawner.footprint_of()`). The check also requires some compared body to stand turned off its own
axis and no planned body to be without its physics body, so the comparison cannot pass by reading nothing.

No event row's body is a rectangle, so the planned bodies exercise only discs and capsules; the guard
requires a capsule lying off both axes, and a second case lays a rectangle by hand along five axes and
compares the tiles its turned body covers with its piece's, so a break that only rectangles suffer fails
it (the rectangles' rotation set to none: three of five axes fail).

Shown failing: with `Footprint.body()` made to ignore each piece's axis (the segment's and the rectangle's
rotations set to a constant), the suite fails on it (5 of 60 bodies differ); the change was reverted.

## Rejected: rename the check

Naming the check for what it read (the record against the pieces' own footprint) would have left the
physics body, the one the engine collides with, unread. The entry's own words call the body the one that
stops the stroller and the crowd; reading it is the check the gap asks for.

## Open to the player's overturn

The choice between the two fixes was the entry's open point and holds no player quote; the pick (read the
body) is the orchestrator's plainest, and the band `later` was the filer's. The tile rule applied to the
body's shapes (a tile is covered when its middle is inside, and the shape's own middle's tile always) is
`GroundShape.tiles_under()`'s rule restated over the engine's shapes, so a change to that rule changes both.
