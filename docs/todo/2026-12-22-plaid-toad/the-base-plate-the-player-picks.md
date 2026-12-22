# The ornaments over the portico keep one way, on the base plate or without it

**What the player gets:** the ornaments over a public building's door the way they pick, on the flat
framed panel (the "base plate") or straight on the brick.

**The player's words it rests on:** "One thing is do the door ornaments need a base plate?" and
"Let's look at a version without base plates" (inbox #2624).

**What waits on them:** the pick (the review item plaid-toad, with the pictures of both ways). The
builder's pick is without the panel.

**What is made then:** the six pictures of the other way are deleted from
`art/illustrated/house-fronts/` (`over_portico_*`, whole and burnt), with their lines in
`assets/atlases/membership.json`, `tools/render_models.py` and `CityKit.over_the_portico()`, whose
argument for the plate goes.

**Not here:** the game draws the carvings once the houses wear the new fronts, which is the entry
sandy-penguin's step N (its plan, section 13, says how they are laid).
