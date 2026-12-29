//! The colours the *code* still decides.
//!
//! The art is authored SVG under `assets/`, so a tree's green or a pram's navy lives in the file that draws it.
//! What is left here is everything chosen at runtime: the light, the act cast, the excitement fields, the
//! chalk, and the per-variant building colour that one asset set is multiplied by. A colour that no longer
//! paints anything does not belong in this file — a constant that looks authoritative and controls nothing is
//! worse than no constant at all.
//!
//! Act I is the warm, pleasant baseline. Later acts desaturate and cool this down, applied as a per-act tint
//! function rather than a second set of constants.
//!
//! Replaces `src/palette.gd`.

use crate::Color;
use crate::whole::posmod;

pub const OUTLINE: Color = Color::hex(0x221f28);

/// Daylight over the whole city canvas, from midday to dusk. The act cast below multiplies into it.
pub const LIGHT_MIDDAY: Color = Color::new(1.0, 1.0, 1.0);

pub const LIGHT_DUSK: Color = Color::new(0.52, 0.54, 0.74);

/// Per-act cast over the whole city, multiplied into the daylight. The escalation in docs/NARRATIVE.md is told
/// by the streets, and this is the quietest part of that telling: the same corner, four times, getting colder.
pub(crate) const ACT_TINT: &[Color] = &[
    Color::new(1.02, 0.99, 0.93), // I   - warm afternoon
    Color::new(0.96, 0.95, 0.93), // II  - drained, a notch off
    Color::new(0.82, 0.86, 0.95), // III - cold and overcast; the streets are empty
    Color::new(0.88, 0.79, 0.75), // IV  - smoke
];

/// The light inside her building on the night of the escape, which is the night of the blackout: nothing in it
/// has power. *(The player, 2026-09-20: "it can be gloomy in the hallways and basement and maybe emergency
/// (red?) lighting in the stairs".)* Multiplied over the whole part she is standing in, her included, since she
/// is standing in the same dark. See `InteriorScene::_lighting_at()`.
///
/// The hallways: what comes in through the windows from a dark city, cold and dim. Their pictures are dark
/// themselves (`BuildingRooms`), so it is lighter than the lobby's, or she is hard to see on a phone.
pub const ESCAPE_HALLWAY_GLOOM: Color = Color::new(0.70, 0.72, 0.86);

/// The lobby, whose drawings are not dark themselves: the same light, laid on harder.
pub const ESCAPE_GLOOM: Color = Color::new(0.46, 0.48, 0.62);

/// The basement's own: its picture is dark already, lit by its battery lamps and the sign over the exit alone,
/// and this is the light the approved pictures of it were laid under, in which she and the way are seen at a
/// glance.
pub const ESCAPE_BASEMENT_GLOOM: Color = Color::new(0.76, 0.77, 0.84);

/// The stairwells run on the emergency lighting, a battery lamp's red.
pub const ESCAPE_EMERGENCY_RED: Color = Color::new(0.86, 0.34, 0.32);

/// A hallway while its windows flash: the blast outside lights the corridor as well as the glass, which is what
/// keeps the flash reading as a flash in a dark hall.
pub const ESCAPE_FLASH_LIGHT: Color = Color::new(0.95, 0.94, 0.90);

pub const ASPHALT: Color = Color::hex(0x46464f);

pub const SIDEWALK: Color = Color::hex(0x8b8478);

pub const GRASS: Color = Color::hex(0x6d9159);

pub const ALLEY_FLOOR: Color = Color::hex(0x3c3a42);

pub const SQUARE_STONE: Color = Color::hex(0x9a9184);

pub const HOME_STOOP: Color = Color::hex(0xb8836a);

/// Lighter than either floor a playground has, so that it shows on a map between a lawn and a street.
pub const PLAYGROUND: Color = Color::hex(0xcbb083);

pub const FOREST_FLOOR: Color = Color::hex(0x4d6b45);

pub const QUIET_STONE: Color = Color::hex(0x7f8a86);

pub const COURTYARD_STONE: Color = Color::hex(0x9b9384);

/// The gravel of the power station's yard, the ground of its picture (`power_station_yard.svg`).
pub const STATION_YARD_GRAVEL: Color = Color::hex(0x8f8b82);

/// What calm ground looks like once it has been taken or burnt: churned, colourless.
pub const SPOILED_GROUND: Color = Color::hex(0x6b6357);

/// The danger marks. **Two colours, and they are a scale rather than a sequence**: amber for something worth
/// going round, deep red for something that ends the day.
///
/// Nothing here paints an aura ring: a ring communicates a falloff radius, which is a number, where a mark over
/// the thing communicates a threat.
///
/// **Two, and they are not phases.** Three colours for amber telegraphing, red live and deep red lethal is
/// wrong twice over: a telegraph is almost always over before the event is on screen, so the amber is only ever
/// seen on the rows sited in front of the player and reads as "near"; and two reds is a distinction a player is
/// asked to make on a 15px caret. Phase is carried by the **flash** and by the caret's **shape** (hollow until
/// its thing starts, `Sprites::draw_caret()`), and the colour carries the only thing a colour is good at: how
/// bad. See `EventLook::_mark_colour()`.
pub const MARK_COSTLY: Color = Color::hex(0xe8b64a);

pub const MARK_LETHAL: Color = Color::hex(0x8f2f38);

/// The middle of a hollow caret, the form a caret takes while its thing is still in its warning: pale, so the
/// doubled red stays as easy to find on dark asphalt as a filled amber caret, where a middle left open or dark
/// leaves only a thin dark red band there (`docs/evidence/amber-yak-hollow-caret-2026-12-04/`). It is the
/// palette's own near-white, the colour a button's glyph is drawn in, so the caret takes no new colour.
pub const MARK_HOLLOW_MIDDLE: Color = BUTTON_SYMBOL;

/// The halo's own colour ramp — pale for a source that has cost her almost nothing over its own
/// `ExcitementSource::WINDOW`, red for one that has actually hurt. See `ExcitementHalo::_colour_for()`.
///
/// **Not `MARK_COSTLY`/`MARK_LETHAL`.** A mark colour is drawn small and opaque over a caret; a glow that dark
/// under an entity reads as a shadow on the ground rather than as a glow around it, which is the whole reason
/// this ramp needs its own two constants rather than reaching for the danger marks it otherwise resembles in
/// *purpose*. **Not `SIGNAL_AMBER`/`GREEN` either**, for the reason given beside them below: a lamp says
/// whether she may go and this ramp says what a thing has already cost her, and borrowing between the two
/// vocabularies is exactly what that note exists to stop.
pub const HALO_WEAK: Color = Color::hex(0xf3e0a0);

pub const HALO_STRONG: Color = Color::hex(0xcf4235);

/// The ramp's own midpoint, read at directly rather than left to fall out of an RGB lerp between the two ends
/// above. *(Playtest 38, finding 4: "there is also no real fade from yellow to red".)*
/// `HALO_WEAK.lerp(HALO_STRONG, 0.5)` lands on a desaturated salmon — averaging a saturated yellow and a
/// saturated red pulls the *saturation* down along with the hue, the same way mixing two bright paints gives a
/// duller one — so a source half way up the ramp read as barely different from either end. This is a real,
/// separately chosen orange (88% saturated, hue between the other two) that `ExcitementHalo::_colour_for()`
/// lerps *through* rather than *past*.
pub const HALO_MID: Color = Color::hex(0xe8791a);

/// The two lamp colours the code still draws, for the loudspeaker mast's lamp (`FigureLook`). The traffic
/// lights' lamps are in their pictures (`signal_<way>_<red, amber, green>` of
/// `art/illustrated/street-fixtures/`). **Not** the mark colours, deliberately: a caret says how bad a thing is
/// and a lamp says whether you may go, and borrowing `MARK_LETHAL` for a red light would make the one
/// instruction in the game that is about permission look like a threat. These are lamp colours — saturated,
/// self-lit, and readable against the asphalt at dusk. The strike on the save symbol
/// (`art/ui/save_unavailable.svg`) is a red of its own in the picture, the lamp's red kept because the player
/// chose "Keep signal red" for it (cozy-pelican, 2026-10-02) — a decided exception, not a licence for other
/// pictures to borrow it.
pub const SIGNAL_AMBER: Color = Color::hex(0xf0a92e);

pub const SIGNAL_GREEN: Color = Color::hex(0x5fc46a);

/// The route's kerb tint (M145, a trial — see `docs/CITY.md`, "Guiding her to the calm"). **A cast, not a
/// mark**: `GroundLayers` blends the curbstone's own pixels toward this colour by
/// `GroundLayers::ROUTE_KERB_TINT_ALPHA` rather than drawing a warning on top of anything, so it is stated a
/// full step away from `MARK_COSTLY`'s amber rather than a paler version of it — a straw yellow the caret's own
/// family cannot be mistaken for even where the two stand on the same curbstone. RGB only: the blend amount is
/// `GroundLayers::ROUTE_KERB_TINT_ALPHA`, so this colour's own alpha (opaque, unread by the blend) would be a
/// second place the dial could be set and is not one.
pub const ROUTE_KERB_TINT: Color = Color::hex(0xf2e07a);

/// The two words on the screens either side of a run, and they are the only colours in this file that paint
/// text rather than the world.
///
/// **Neither borrows from the danger vocabulary**, for the reason the signal lamps do not borrow from the
/// marks: a caret says *how bad a thing is* and these say *which screen you are on*, and a title in
/// `MARK_COSTLY` would be a game named after a warning. `TITLE_TEXT` is the doorstep — a brighter `HOME_STOOP`,
/// which is the thing the title screen is standing in front of, and it has to be a colour rather than an
/// off-white indistinguishable from its own subtitle. `GAME_OVER` is `MARK_LETHAL` opened up until it is
/// readable at 88px on a dark scrim, which is the one place the two vocabularies genuinely mean the same thing.
pub const TITLE_TEXT: Color = Color::hex(0xd2765a);

pub const GAME_OVER: Color = Color::hex(0xb2434a);

/// `GAME_OVER` as a loss's screen draws it, a step lighter, inside a black outline: 4.5 to 1 or better against
/// that outline.
pub const GAME_OVER_ON_GREY: Color = Color::hex(0xdb6a6e);

/// The touched mark's own text colour elsewhere on the HUD (`save_indicator.gd`, `day_summary.gd`) — the mark
/// itself now turns `chalk_mark_touched.svg` rather than this colour, in `ContactPoint::_draw_chalk()`.
pub const CHALK_DONE: Color = Color::with_alpha(0.78, 0.88, 0.72, 0.9);

pub const HOME_ARROW: Color = Color::hex(0x8fb4d9);

/// `HomeArrow`'s own form, in red, for the resistance task — a decided exception to "no quest log or marker for
/// the resistance" (`CLAUDE.md`, "Things deliberately not done") that every task has while it is active; the
/// last night's task is active from dawn because it has no mark. *(PLAYTEST-117: "a red arrow (like the blue
/// home arrow but red) to point to tasks where we need to go to a specific location"; busy-quail: "yeah let's
/// just always do arrows".)* Distinct from every other red in this file — `MARK_LETHAL`, `GAME_OVER` — since
/// none of those is about a place to walk to.
pub const TASK_ARROW: Color = Color::hex(0xd1453a);

/// Warm and opaque enough to read as a raised surface rather than another layer of the title screen's own scrim
/// (`TopScrim`/`BottomScrim`, `Color(0.04, 0.04, 0.06, 0.62)`, near-black) — anything that dark would still
/// look like more of the dimness behind it.
pub const BUTTON_FILL: Color = Color::with_alpha(0.18, 0.15, 0.13, 0.88);

/// The midpoint of `BUTTON_FILL` and `BUTTON_PRESSED`, for a pointer resting on the button before it is
/// pressed. *(Playtest 35 finding 3: "make the hover white more subtle (50% transparent compared to the full
/// click).")* The two used to be a shade apart from each other — `(0.24, 0.2, 0.17, 0.92)`, barely lighter than
/// `BUTTON_FILL` — with `BUTTON_PRESSED`'s near-white sitting off on its own: a brown pair and a white outlier
/// rather than one scale. Halfway between them puts hover and pressed on that one scale instead — half the
/// white, read against the same resting fill.
pub const BUTTON_HOVER: Color = Color::with_alpha(0.57, 0.54, 0.51, 0.92);

/// Brighter than both, for the moment a button is actually held down. *(2026-09-07: "buttons should light up
/// white when pressed" — overturning the earlier reasoning here, that darker was the pressed reading.)* With
/// one hue doing every button, hover and pressed are the only feedback left that a press registered at all, so
/// the two have to stay clearly apart from each other as well as from the resting fill — bright rather than
/// merely lighter is what makes a press read as a flash rather than as one more shade of hover.
pub const BUTTON_PRESSED: Color = Color::with_alpha(0.95, 0.93, 0.88, 0.95);

/// The glyph colour drawn on top of every button's fill.
pub const BUTTON_SYMBOL: Color = Color::with_alpha(0.97, 0.96, 0.94, 1.0);

pub(crate) const ROOFS: &[Color] = &[
    Color::hex(0xc2a179),
    Color::hex(0xb08968),
    Color::hex(0xa8907a),
    Color::hex(0xcbb391),
    Color::hex(0x9d7f68),
    Color::hex(0xbda386),
];

/// The bricks of the houses, one for each variant's roof: yellow, red and brown ones, the yellow and the red of
/// the fronts the player said yes to (inbox #2608 in dappled-stork) and a darker one of each. They are drawn
/// near white with their own shading and multiplied by this, and stay darker than the sidewalk and duller than
/// any cue's color, so whoever walks before them and a mark over them read first.
pub(crate) const WALLS: &[Color] = &[
    Color::hex(0xb08a5c),
    Color::hex(0xa3746a),
    Color::hex(0x83715f),
    Color::hex(0x9a7a50),
    Color::hex(0x9a6a55),
    Color::hex(0x937c68),
];

/// **The four color pairs the resistance's tags are sprayed in**, each the fill and then the outline, which
/// tint the sign's two white layers (`art/graffiti/`): pink in pale green, violet in sand, peach in dark teal,
/// dark green in rose. Two colors with drips are what tell a tag from the chalk mark, one pale color on an
/// alley's ground; none of the eight is a danger cue's amber or red, so a tag never borrows what a color means
/// in the vocabulary.
pub const GRAFFITI_PAIRS: &[[Color; 2]] = &[
    [Color::hex(0xc4708f), Color::hex(0x9fcab0)],
    [Color::hex(0x5a4580), Color::hex(0xd2a684)],
    [Color::hex(0xe89f80), Color::hex(0x1f474a)],
    [Color::hex(0x2f6b50), Color::hex(0xe8a9c0)],
];

pub const COATS: &[Color] = &[
    Color::hex(0x6b7a8c),
    Color::hex(0x7d6a5b),
    Color::hex(0x59636e),
    Color::hex(0x8a7d6b),
    Color::hex(0x6e5f6b),
    Color::hex(0x4f5b52),
    Color::hex(0x94806a),
    Color::hex(0x5c6a76),
];

pub const CAR_PAINT: &[Color] = &[
    Color::hex(0x8d9299),
    Color::hex(0x6d7a86),
    Color::hex(0x8a6f60),
    Color::hex(0x5f6b5c),
    Color::hex(0x9a9384),
    Color::hex(0x57606b),
];

/// The one yellow of a taxi among the crowd's cars, tinted onto its white body as `CAR_PAINT`'s six are.
/// Brighter than any of them on purpose: it is the paint that says taxi at the size on screen.
pub const TAXI_PAINT: Color = Color::hex(0xe3a21c);

pub const SHADOW: Color = Color::with_alpha(0.0, 0.0, 0.0, 0.22);

pub fn act_tint(act: i64) -> Color {
    ACT_TINT[(act - 1).clamp(0, ACT_TINT.len() as i64 - 1) as usize]
}

/// Roof colour for a building variant index.
pub fn building_roof(variant: i64) -> Color {
    ROOFS[posmod(variant, ROOFS.len() as i64) as usize]
}

/// Which of the colors of brick (`building_wall()`) a building variant index has, from 0.
pub fn color_of_brick(variant: i64) -> i64 {
    posmod(variant, WALLS.len() as i64)
}

/// How many colors of brick there are.
pub fn colors_of_brick() -> i64 {
    WALLS.len() as i64
}

/// The colour of a house's bricks for a building variant index.
pub fn building_wall(variant: i64) -> Color {
    WALLS[posmod(variant, WALLS.len() as i64) as usize]
}

/// The bricks of her own house: its roof's brown in shade, which no other house wears.
pub fn her_wall(variant: i64) -> Color {
    building_roof(variant).darkened(0.22)
}

/// A burnt-out block keeps its own colour underneath, drained and darkened, so the corner is recognisably the
/// corner it was — which is the whole point of a scar.
pub fn burnt(color: Color) -> Color {
    color.lerp(Color::hex(0x2e2a2c), 0.72)
}

/// A burnt building's front wall: drained to ash rather than blackened outright, so the soot over its burnt-out
/// windows and door (`CityKit::WindowLook::Burnt`, `CityKit::Door::Burnt`) is black against it. A wall as dark
/// as the soot hides the one mark that says the building burned, and reads as a building merely left dark. The
/// roof above it keeps `burnt()`.
pub fn burnt_wall(color: Color) -> Color {
    color.lerp(Color::hex(0x5b5550), 0.62)
}

#[cfg(test)]
mod tests;
