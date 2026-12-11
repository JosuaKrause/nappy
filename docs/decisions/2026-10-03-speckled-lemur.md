# speckled-lemur — A quiet square has a statue or a fountain · 2026-12-01

The player asked for variety on the concrete calm areas, statues or fountains at their centre
(minty-hedgehog #447), and, asked whether such a thing is solid or decoration, answered that a
fountain and a statue block at their footing. The entry proposed one per quiet square at its centre,
which of the two by the city's seed; that proposal is what was built, open to the player's overturn.

## What was built

**The footing is a fact of the map.** A quiet square's `BlockLayout` carries a footing rectangle
and which of the two stands on it (`BlockLayout.Monument`: none, statue, fountain), carved at
generation like a park's playground, saved with the layout (`capture()`, `restored()`) and, where
a recipe's saved context has one, in the context as an optional `monument` and `monument_kind`
(`RecipeCityContext`), so a context saved before stays valid. `CityGenerator._raise_the_monument()`
places it: the middle two by two tiles of the lot (`MONUMENT_FOOTING_TILES`), whose shared corner is
the lot's centre on every lot a square has (8 tiles a side, or a zone of 22 by 8 or 22 by 22),
the kind rolled from `hash("monument:<seed>:<block>")` on a stream of its own, so no other roll a
seed decided moves.

**The footing is solid in the one record every walker reads.** `CityMap.index_posts()` lays the
footing's tiles beside the precincts' posts, so `is_walkable()`, `is_open()`, the walk field, the
reachability grid, a pursuer's step and the red arrow's ground all see it as blocked, and the
generator indexes the posts again once the blocks are built. The prop (`Prop.Kind.STATUE`,
`FOUNTAIN`) stands a `StaticBody2D` on it: a circle of `Prop.MONUMENT_FOOTING_RADIUS`, 26px, which
is the base's own ground circle in both drawings and covers the middle of each of the four footing
tiles (22.6px from the centre), so the tiles the map records and the body she meets agree. The prop
stands at the footing's centre and sorts there against her, so the rest of it is drawn over her as
she passes behind it, and in front of her when she is south of it.

**Checked before it is accepted.** `_the_square_stays_crossable()` refuses a footing that touches
the lot's edge ring, where every way in arrives, or that splits the rest of the lot's walkable
ground into pieces (a flood over the lot's own tiles); a refused footing is not raised, and nothing
is repaired after. No route a day needs crosses a square's middle: the routes travel the lattice,
and a zone's absorbed streets are absent from it.

**The dressing and the ground round it.** `City._dress_block()` stands the prop wherever the layout
carved a footing, whatever the block is that day, and keeps the square's trees a canopy's width past
the base. The dawn's spoilers in a used calm area snap only to open tiles now (`CityMap.is_open()`
in `DawnSpoilers._spoil_one_park()`), since a single-block square's one spoiling cell has its
centre on the footing and snapped onto it before. The dev rig takes `--spawn statue` and
`--spawn fountain`.

**The two drawings**, `art/props/statue.svg` (60×98) and `art/props/fountain.svg` (60×76), in
the city's 2.5D projection: the ground from above and an upright face rising from its footprint, as a
building's front does. Each base is a drum, its ground circle the footing, its wall on the south
side and its top circle shifted up by its height. The statue is a green bronze figure with one arm
raised on a square pedestal with a plaque, on two round steps; the fountain a stone basin of water
with a column carrying a bowl whose jet falls back into it. Both use the civic portico's stone and
outline, lit from the west, and draw their own shadow round the base. The review sheet and its
script are `docs/evidence/speckled-lemur-square-monuments-2026-12-01/`.

## Tried and set aside

- **A body alone, with no tile record**, as a tree's picture has none: rejected because the tile
  readers (a pursuer's walk, a flood, the dawn's placements) would then walk through or stand on a
  base she cannot cross.
- **A new layer of the blocked record for the footing**: rejected, since the post record already
  means "walkable ground nobody can stand on, for the whole run", and every reader already obeys it.
- **A base drawn squashed like a contact shadow** (`GroundShape.SHADOW_SQUASH`): rejected because
  the city's ground is drawn top-down, so the body's circle would then disagree with the base she
  sees by up to 15px north and south.
- **A `GroundShadow` under the prop**: left out, since a point of the footing's radius casts an oval
  inside the base's own ground circle, which the drawing covers.

## What it leaves

- **Picks open to the player's overturn**: one per square at its centre and which of the two by the
  seed (the entry's proposal); the footing's size, 2 by 2 tiles with a 26px circle; the monument
  staying through a requisition, on the churned ground, since no purpose change moves a walkable
  tile; the trees' clearance; and the two drawings.
- **A stretch scene saved before this** restores with no monument, footing or prop alike, so the
  authored task scenes show their quiet squares bare until one is drafted again.
- **No crowd walker reaches a base**: a walker stands only on street tiles and turns back from any
  other (`WalkerStrategy` asks `CityMap.is_street()` of every tile it steps to), so a square's
  middle never has one; the review's probe found none on a square in 1,123,200 positions.

## How it is held

`tests/test_generator.gd` (`_test_a_quiet_square_has_its_monument_at_its_centre`) asks 24 cities:
every quiet square has its monument at its centre and no other calm lot has one, the footing's tiles
are not walkable, the rest of the square is all reached from her doorstep, and both kinds occur; the
200-seed guarantee sweep holds every city's guarantees with the footings standing, and the calm-zone
check holds a zone walkable throughout but for a square's footing. `tests/test_monument_footing.gd`
stands the real props: their body is the footing circle, it covers exactly the footing's four tiles,
and her real rig walking at the fountain from eight sides is stopped outside it while one walking
past beside it goes by. `tests/test_blocks.gd` dresses real cities: one monument of the carved
kind at each square's centre, no tree within a canopy of it, and still standing once the square is
requisitioned. `tests/test_spent_park.gd` holds that no plan of a dawn stands on a footing.
