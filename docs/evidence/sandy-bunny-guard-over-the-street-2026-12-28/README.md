# The guard with his hand up, over whoever stands in front of him

**Claim.** In the Godot game the hunting roadblock's guard, standing for his notice with his hand up,
is drawn over the pram that stands in front of him. The new game drew the pram over him and now draws
him over the pram, as the Godot game does. The rule over rows, moments and layers is held by tests and
by the old game's recording (`game/recordings/event-looks`), not by this picture.

**Picture.** `guard-before-the-pram.webp`: the same patch of one street of seed 4242, day 13, twice the
size, cut from three 1280x720 pictures. Left the Godot game, middle the new game without the change,
right the new game with it. The mark over her head flashes and is off in the left picture's moment, and
she stands a few px apart between the pictures, since each was taken at its own moment of her warning.

**Revision.** `8dda6b277f91221a548e380a596367df5fb1e318` (`refs/pull/3044/head`). The middle picture is that commit with the raise switched
off by hand in `game/crates/event-looks/src/common.rs` (`if false && self.is_over_the_street`).

**Commands.** New game: `tools/game.sh page`, then
`node game/crates/the-game/page/look.mjs --browser CHROME --query "debug=1&seed=4242&day=13&tasks=4&invincible=1&at=970,3295" --walk "ArrowLeft:250,Stand:150" --picture new.png`.
Godot game: the scene recipe `recipe.json` (the same street, the roadblock at heat 4, nothing else of
the day), her start set to `[970, 3295]` facing west, played with
`godot --path . --resolution 1280x720 -- --screenshot old.png --after 0.4 --recipe scene-recipes/<copy>.json --recipe-mode scripted`.
The copy under `scene-recipes/` is removed again.

**The order inside one layer.** `order-probe.gd` asks Godot which of two items on z 9 under a y-sorted
parent is drawn over the other: the one with the southern feet, whichever was added first. That is why
the new game sorts its warning layer by the feet. Run with
`godot --path . --resolution 320x240 --script <path to order-probe.gd> -- --no-save`, on a display.
It prints, for both orders of adding, `the overlap is the south one's`.
