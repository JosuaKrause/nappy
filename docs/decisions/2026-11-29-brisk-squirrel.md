# brisk-squirrel — The crosswalk bubbles show a glyph: the pram on bold stripes, one picture on every street · 2026-12-03

The player, playing `main` on 2026-12-03, said the crosswalk bubbles' picture does not make a good
glyph and asked whether there is a better way (inbox #1952 in woolly-plover): "also the zebra crossing does not make a
good glyph. is there a better way?" The bubbles in question are use the crosswalk (she has stepped
onto the carriageway away from a crossing, and one is within reach) and cross the street (a solid
body closes her sidewalk, and crossing to the other side is her move). Until this change both drew
the ground's own zebra tiles (`CROSSING_V`, `CROSSING_H`) between a half curb tile on each side,
laid the way the street runs on the screen (speckled-egret, from the player's ask that the bubbles
read well and look like the street, inbox #1830 in jolly-llama).

The queue entry brisk-squirrel, the crosswalk bubble draws a signalled crossing as zebra stripes, was
filed the same week: on the main road a crossing is a signalled one, drawn as two dotted lines
(`CROSSING_MAIN_*`), where the traffic stops for the light rather than giving way, and the bubble
showed a zebra there. The entry offered two answers, the picture taken from the crossing nearest to
her, or one picture everywhere as a deliberate simplification. This change answers both notes at
once, and the entry's folder goes with it.

## What was built

**A glyph of its own for the stripes, and the pram she pushes standing on them.** Use the crosswalk
shows the pram standing on a short band of bold, simplified stripes; cross the street shows the
crosswalk's stripes between their curbs with no pram and its slim blue arrow lying on them, where
the pram stands in the other. The stripes are four SVGs on the `ui` atlas page, two for each bubble,
laid the way the street she is on runs on the screen, as the tiles were:

- `art/ui/hint_crosswalk_upright.svg` and `hint_crosswalk_stacked.svg`, cross the street's: four
  upright stripes between a curb and a strip of sidewalk on either side for a street running up the
  screen, three stacked between a curb above and one below for a street running across it.
- `art/ui/hint_crosswalk_band_upright.svg` and `hint_crosswalk_band_stacked.svg`, use the
  crosswalk's: a short band of five upright stripes with a curb and a strip of sidewalk at either end,
  and the edge of the sidewalk and its curb with three short stacked stripes below them. Each band
  lies under the pram's wheels and not behind its body, with the bubble's paper above it.

Each is 68x40, twice the bubble's scale, so the bubble fits it at 0.5 and one texel lands on one
screen pixel at the game's zoom of 2, in the crosswalk tile's asphalt and bars and the kerb tile's
sidewalk and curb.

**The pram is the game's own.** `HintPictures` lays the stroller's own atlas region over the band,
at its own size, centred, with its foot on a line that puts its wheels on the stripes
(`PRAM_FOOT_UPRIGHT`, `PRAM_FOOT_STACKED`): `rig/pram_side` (`Stroller.PRAM_SIDE`), in profile, on
the upright band, and `rig/pram_front` (`Stroller.PRAM_FRONT`), coming toward her, on the stacked
one. So the bubble shows whichever pram the bake drew: the illustrated pram the release draws, or the
SVG under `--svg`. Nothing in the glyph copies the pram, so nothing can drift from it. The `stroller`
page is one of the pages the bubble holds (`ThoughtBubble.GROUPS`); the run holds it anyway.

**One picture on every street.** The stripes are a glyph, not the ground, so the bubble shows the
same picture at a zebra and at a signalled crossing on the main road. That is the entry's second
answer, a deliberate simplification, now carried by a glyph that no longer claims to be the street's
own tiles: what the glyph says is *the crossing*, and the pram on it says *walk across here*, which is
true at both kinds.

**What went.** `GroundTilePictures` (`src/city/ground_tile_pictures.gd`), which cut the ground's
tiles into pictures for the bubble, and `City.ground_pictures()` that handed it out had no other
reader, so both are deleted with their test; so is a layer's *part* (a sub-rectangle of its texture)
in `HintPicture` and `ThoughtBubble`, which only the tile picture used.

**The cues skill.** Its paragraph on the bubble said the bubble holds "the picture of the thing as
the street draws it" and that using the crosswalk "shows the same picture with no arrow". It now
names the crosswalk as the exception: its stripes are a glyph of their own, since the street's own
tiles did not read at the bubble's size, and the pram on them is the pram's own picture. It says
using the crosswalk shows the same stripes with no arrow and the pram standing where the arrow lies.
Its "Proposed, not asked for" section names the picks below and their alternatives.

## Tried and set aside

The sheet in `docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/` (`sheet.png`,
`options.png`) shows each beside today's picture, the park tree and the barrier with its U-turn
arrow, at bubble size and at 4x.

- **A, the pedestrian-crossing road sign** (a walking figure on a crosswalk in a blue square): the
  most recognisable sign for the idea in the world, and the one the player is likeliest to know, but
  blue is the one colour an arrow takes in the bubble's vocabulary and no other sign is blue (the
  cues skill), so it would read as a third arrow beside the U-turn and the slim one, and a road sign is not a thing in her street.
  Kept as `sources/crosswalk_sign.svg` in the evidence folder only.
- **C, a bolder zebra alone** (fewer, thicker stripes between their curbs): reads better than the
  tiles did, but is still the picture the player said does not make a good glyph, only cleaner; it
  is what cross the street now shows, under its arrow, and not what use the crosswalk shows.
- **The pram under cross the street's arrow** (the sheet's "B, other way"): at bubble size the arrow
  over the pram blurs both; the bare stripes keep the arrow clear.
- **The pram on a full zebra**, stripes the whole width of the picture behind it: the stripes
  behind the pram read as a cage. The short band it stands on reads as ground.
- **The pram drawn into the glyph**, a bold copy of `art/rig/pram_side.svg` and `pram_front.svg`
  in the glyph's own SVG (the first build of this change). The release bakes the illustrated pram
  (`art/illustrated/svg-transfer/rig/pram_*.png`), so the copy looked like the SVG pram and not
  the one she pushes, the mismatch speckled-elk #1811 names, and a pram redrawn in the street would
  have had to be redrawn in the glyph by hand. The review of the pull request found it. The pram's
  own region reads finer than the bold copy at the bubble's size, and it is hers.
- **The stacked layout with its stripes behind the pram** (the first build): three stripes the
  width of the picture with the pram in front of the middle one, the cage above, on the first
  crosswalk bubble the player meets on day 1. The review found it. The stacked band now lies under
  the wheels.
- **The picture taken from the crossing nearest to her** (the entry's first answer, the main road's
  dotted tiles on the main road): it keeps the tiles, the thing the player said is not a good glyph,
  and a dotted-line crossing at bubble size is two faint rows of dashes.

## Proposed, not asked for, each open to the player's overturn

- B, the pram on bold stripes, over A and C (the brief's pick, as the sheet shows it).
- Cross the street lays its arrow on the bare stripes rather than over the pram.
- One picture on every street, a signalled crossing included, as brisk-squirrel's resolution.
- The two layouts the way the street runs on the screen, kept from the tile picture.
- The stripes a glyph of their own, in the crosswalk tile's colours, and the pram the stroller's own
  region on them: the bubble's rule that its picture is the thing as the street draws it, never a
  drawing in its likeness (cozy-finch), is narrowed for the crosswalk's stripes alone, since the
  street's own tiles are what the player said do not make a good glyph. The stripes have no thing in
  the street to drift from, and the pram is not drawn twice. The alternative is the street's own
  tiles, as before.

## Evidence

`docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/`: the review sheet, the three options in
the use-the-crosswalk bubble (B with the illustrated pram the release draws), and stills of the
bubble in play on seed 4242, before (main) and after (this change): on the doorstep's street on day
1, beside a signalled junction on day 2 and on the main road on day 3 (`in-play.png`, with the six
full frames under `in-play/`); its README gives the commands.
