# leafy-chipmunk — Everything that comes from beyond the screen's edge has its pictogram · 2026-12-29

**What the player gets** in the game in Rust: the badge at the screen's edge shows a white pictogram of whatever is coming, and never the
game's own picture, which was dark on the dark round and hard to read. The fire truck and the robber had theirs (the record leafy-chipmunk);
now so have the cyclist, the dog that charges her, the policeman, the soldiers, the army's trucks, the unmarked van and the explosion.
When a badge goes up, where it stands and for how long did not change. The drawings and the game's part are pull request #3096's; the pictures are in
`docs/evidence/leafy-chipmunk-the-pictograms-still-missing-at-the-edge-2026-12-29/`, whose README has the public symbol each follows, with its license.

## What stands now

- **A row names its own pictogram** beside its look (`LookSpec::announced_as()`, `Pictogram` in `game/crates/rows/src/pictogram.rs`), and the badge
  draws what the row names. Before, a list in the badge's own file said which look has which, and what was not on it got the game's picture.
  `EventDef::validate()` faults a row that is warned of before it is there and names none.
- **The game's own picture in a badge is gone from the code**, since nothing reached it any more. Every row that can have a badge was read off the catalogue, and
  each has a pictogram. The ice cream truck and the police van of the night raid never have one: they stand where they stand, and nothing announces them. Their open sign is
  the thought bubble's alone (the item the-loud-vans-sign).
- **One helmet for all soldiers**: the guardsman from day 9, the guard the van's task sends and the masked man on the stairs of the escape are one drawing,
  `edge_soldier.svg`, as in the game they are one man.
- **The policeman's head is the reference's own**, point for point, a little larger than its shoulders would have it, since the whole figure of the
  reference made the head and its badge too small for the round. The shoulders are ours.
- **The star is larger on the helmet than on the reference's**, a little over half as large again: at the reference's size it is a dot on the smallest phone. That size is our
  pick, not asked for, and open to the player's overturn.

## What was turned down

The beret for the van's guard (5B), the hood for the masked man (6B), the van with its door closed (8A) and the burst for the explosion (9B), and the first drawings of the
policeman and of the helmet, without badge and star. All six are in the evidence folder, in `turned-down/`.

**What is no longer compared with the old game:** which picture stands in a badge (`game/crates/screens/src/old_game.rs`). Its place, its round, its rim and its pointer still are.

## What the player said of it

- 2026-12-28: "Showing what is coming should also be a pictogram and not the in-game graphic" (inbox #3062 in amber-hedgehog): met for everything that comes; `rows/tests/catalogue_rules.rs` holds each row to its pictogram and `the-sheet.webp` shows them.
- 2026-12-28: "Also, actually use the references. Do not guess" (inbox #3062 in amber-hedgehog): each follows a public symbol that was looked up, and `beside-the-references.webp` lays it beside that.
- 2026-12-28: "make it shorter and more stylized. like the idea of a fire truck not the ingame model" (inbox #3062 in amber-hedgehog): said of the fire truck and read as the manner of every vehicle; the army's truck and the van are drawn in its box, with its wheels.
- 2026-12-29: "make the robber one a bit smaller" · "right now it fills up the whole circle" (inbox #3062 in amber-hedgehog): said of the robber and read as the size of all; each leaves the same room to the rim as he does.
- 2026-12-29: "bike and dog is good." (inbox #3105): `edge_bicycle.svg` and `edge_dog.svg`, the two approved signs' symbols in white, as shown.
- 2026-12-29: "explosion is 9A." (inbox #3105): `edge_explosion.svg` is the cloud over torn ground, as shown.
- 2026-12-29: "unmarked van 8B." (inbox #3105): `edge_van.svg` is the van with its side door open, as shown.
- 2026-12-29: "7 looks good." (inbox #3105): `edge_army_truck.svg`, as shown.
- 2026-12-29: "follow the head of the police officer reference more closely. no change needed there." (inbox #3105): `edge_policeman.svg` has the reference's own cap with its badge and its own face; `before-and-now.webp` has both versions.
- 2026-12-29: "add the star to 5A" (inbox #3105): `edge_soldier.svg` is that helmet with its reference's star. Read as the guardsman's too (4), since he wears the same helmet.
- 2026-12-29: "aren't robber and masked man the same? why two different symbols for them?" (inbox #3105): they are two people. The robber waits in the alley; the masked man runs down the stairs after her in the escape and looks like the guards, green helmet and all. The player was told so and answered with the next line.
- 2026-12-29: "oh, then the masked man is just the updated 5a" (inbox #3105): he has the helmet with the star, and the robber keeps his hat and mask.
