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

**A glyph of its own, the pram on bold stripes.** Use the crosswalk shows the pram standing on a
short run of bold, simplified stripes with a curb and a strip of sidewalk at either end; cross the
street shows the same stripes with no pram and its slim blue arrow lying on them, where the pram
stands in the other. Each comes in two layouts, laid the way the street she is on runs on the
screen, as the tiles were: `art/ui/hint_crosswalk_pram_upright.svg` and
`hint_crosswalk_upright.svg` for a street running up the screen (five or four upright stripes, the
pram in profile, `rig/pram_side` drawn with a bold outline) and `hint_crosswalk_pram_stacked.svg`
and `hint_crosswalk_stacked.svg` for one running across it (three stacked stripes, the pram from the
front, `rig/pram_front`). Each is 68x40, twice the bubble's scale, so the bubble fits it at 0.5 and
one texel lands on one screen pixel at the game's zoom of 2. The colours are the game's own: the
crosswalk tile's asphalt and bars, the kerb tile's sidewalk and curb, the pram's body and hood, the
outline's near-black for the pram's line and wheels. They are regions of the `ui` atlas page, which
the bubble already holds for its signs.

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
names the crosswalk as the exception, a glyph of its own, and says use the crosswalk shows the same
stripes with no arrow and the pram standing where the arrow lies.

## Tried and set aside

The sheet in `docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/` (`sheet.png`,
`options.png`) shows each beside today's picture, the park tree and the barrier with its U-turn
arrow, at bubble size and at 4x.

- **A, the pedestrian-crossing road sign** (a walking figure on a crosswalk in a blue square): the
  most recognisable sign for the idea in the world, and the one the player is likeliest to know, but
  blue is the one colour an arrow takes in the bubble's vocabulary and no other sign is blue (the
  cues skill), so it would read as a fourth arrow, and a road sign is not a thing in her street.
  Kept as `sources/crosswalk_sign.svg` in the evidence folder only.
- **C, a bolder zebra alone** (fewer, thicker stripes between their curbs): reads better than the
  tiles did, but is still the picture the player said does not make a good glyph, only cleaner; it
  is what cross the street now shows, under its arrow, and not what use the crosswalk shows.
- **The pram under cross the street's arrow** (the sheet's "B, other way"): at bubble size the arrow
  over the pram blurs both; the bare stripes keep the arrow clear.
- **The pram on a full zebra**, stripes the whole width of the picture behind it: the stripes
  behind the pram read as a cage. The short band it stands on reads as ground.
- **The picture taken from the crossing nearest to her** (the entry's first answer, the main road's
  dotted tiles on the main road): it keeps the tiles, the thing the player said is not a good glyph,
  and a dotted-line crossing at bubble size is two faint rows of dashes.

## Proposed, not asked for, each open to the player's overturn

- B, the pram on bold stripes, over A and C (the brief's pick, as the sheet shows it).
- Cross the street lays its arrow on the bare stripes rather than over the pram.
- One picture on every street, a signalled crossing included, as brisk-squirrel's resolution.
- The two layouts the way the street runs on the screen, kept from the tile picture.
- The glyph drawn in the game's own colours and with its own pram: the bubble's rule that its
  picture is never a drawing in the likeness of a thing (cozy-finch) is narrowed for the crosswalk,
  since the thing in the street is what the player asked to replace. The cost cozy-finch named is
  real here: the pram's paths are copied from `rig/pram_side` and `rig/pram_front`, so a pram
  redrawn in the street is redrawn in these two files by hand, or the two drift apart (speckled-elk #1811 is
  the player's word on pictures that do not look like their in-game
  counterparts).

## Evidence

`docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/`: the review sheet, the three options in
the use-the-crosswalk bubble, and stills of the bubble in play on seed 4242, day 1, before (main) and
after (this change) on the doorstep's street, on the main road and beside a signalled junction
(`in-play.png`, with the six full frames under `in-play/`); its README gives the commands.
