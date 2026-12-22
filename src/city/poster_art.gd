class_name PosterArt
extends RefCounted
## The kinds of poster the run pastes, and the kit's picture of each (`part_for()`): whole, or torn one of three
## ways (`docs/GRAPHICS.md`, "Posters"). `PosterState` holds the kinds, and a front lays the pictures.

## The four kinds of poster, in the order the run brings them to the walls. `WANTED` draws the one-X
## copy, or the two-X copy once the neighbor has been taken — see
## `part_for()`. The copy is a picture, not a kind: `PosterState` holds `WANTED` either way, so a
## wall pasted before day 10 shows the neighbor crossed out once the raid has happened, which is
## what a wanted notice is.
enum Kind { LEADER, RULES, CURFEW, UNIFORM, WANTED }

## Where a pair of sheets stands on its cell when a newer one was pasted over an older one with an
## offset (`PosterState`'s `under`): the older one shifted `-side` and up, the newer one `+side`.
## Eight pixels apart across, two up and down, which shows two fifths of the older 20px sheet — more
## than a sliver, so it reads as pasted over rather than as a drawing glitch (PLAYTEST-123,
## statement 31) — and keeps both inside their 32px cell with a gap on every side: the older sheet
## spans x 2–22 and y 1–23, the newer x 10–30 and y 3–25, clear of the plinth from y 26. Stated for
## `side` +1; `Building._draw_posters()` multiplies the x by the cell's own side.
const UNDER_OFFSET := Vector2(-4.0, -2.0)
const OVER_OFFSET := Vector2(4.0, 0.0)

## How many ways a sheet is torn.
const TEARS := CityKit.TEARS

## The sheet of `kind` as `PosterState` holds it: whole, or torn the `tear`th way. The wanted notice has both
## faces crossed out once the neighbor was taken.
static func part_for(kind: int, tear: int, neighbor_taken: bool) -> CityKit.Part:
	var sheet := CityKit.Sheet.WANTED_CROSSED if kind == Kind.WANTED and neighbor_taken else kind as CityKit.Sheet
	return CityKit.sheet(sheet) if tear == PosterState.INTACT else CityKit.torn_sheet(sheet, tear)
