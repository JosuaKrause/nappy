# merry-finch — A task's touch circle is held to include her body radius · 2026-12-13

The whole entry "The sixteen-bearing touch case cannot see her body radius in the touch circle", found by the builder of minty-quail's resistance row (#1652). Not the player's request. No `src/` change.

**What was missing.** A task at a thing she cannot walk into (the delivery van, the roadblock) is touched within a circle round the body: the body's furthest reach, her own body's radius and `ContactPoint.REACH`. The case that walks her up to both bodies from sixteen sides stood her pressed against the body, inside the circle with or without her radius, and two pixels past the whole circle, outside it either way. So the radius could be taken out of the circle and nothing failed.

**Built.** A third place on each side, halfway between the circle without her radius and the one with it, where a touch completes the task. It is worked out from the same named parts as the circle, so it stays between the two if a constant moves. The case first checks that the place lies between the circles and out past where the body stops her, since a place she cannot stand on would prove nothing.

**Shown.** Taking `Tuning.PLAYER_BODY_RADIUS` out of `ContactPoint.body_reach()` fails the suite for the van and for the roadblock, 0 of 16 sides each.

**Rejected:** a place at a fixed distance in pixels, which would not follow the constants, and a suite of its own for `ContactPoint`, since this case already rides a real contact on a fake event.
