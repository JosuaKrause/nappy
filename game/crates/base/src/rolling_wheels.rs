//! How the wheels with spokes roll under a vehicle rendered from a model, and when that vehicle is drawn again:
//! the same for the crowd's cars and for any vehicle that takes these wheels.
//!
//! *(2026-12-14, the player: "if you draw the spokes they need to be turning".)* A wheel has `PICTURES`
//! pictures, each rolled on by a third of the way from one of its spokes to the next, and takes the next one
//! once in `STEP` pixels of road. **The eye joins a spoke to the nearest one in the next picture, which is a
//! third ahead and never two thirds behind, so the wheel rolls forward at every speed the cars drive at.**
//! Turned by the road it truly covers, the same wheel would flicker or run backward, since a picture is drawn
//! again at most once a tick. The faster car steps more often, and one that stands covers no road and takes no
//! step. `STEP` is more than any car covers in a tick, so no tick skips a step.
//!
//! **That holds on the screen while the game draws at least as many frames a second as it has ticks**
//! (`Engine::physics_ticks_per_second`). A slower game draws two ticks in one frame, and a car that covers more
//! than `STEP` in that time can take two steps at once. Two steps on look like one back, so a fast car's wheels
//! then flicker or seem to roll backward for a moment.
//!
//! **The body's bob is read on the same steps** (`lift()`), so one drawing serves both and a vehicle is drawn
//! again at even stretches of road. Read by its own height instead, the bob asks for three drawings close
//! together and then a long wait, on which the wheels would limp.
//!
//! Kept stateless and static, like `WheelBob`: the ground covered is the caller's own state.
//!
//! Replaces `src/visuals/rolling_wheels.gd`.

use crate::floats::{floori, roundi};
use crate::wheel_bob;
use crate::whole::posmod;

/// How much road lies between two drawings of a vehicle that drives on, in world px: eight of them to one bob
/// (`wheel_bob::WAVELENGTH`).
pub const STEP: f64 = 8.0;

/// How many pictures a wheel rolls through before it looks as it did at the start.
pub const PICTURES: i64 = 3;

/// How much road it takes until the wheels and the bob are both back where they started. A caller that wraps
/// the ground it has covered wraps it to this, or the wheels jump where it starts over.
pub const CYCLE: f64 = wheel_bob::WAVELENGTH * PICTURES as f64;

/// How finely `drawing()` reads the height of a bob that is settling, in steps to a world pixel: a quarter of a
/// pixel, half a screen pixel at the camera's zoom.
pub const SETTLING_STEPS_PER_PX: f64 = 4.0;

/// The sectors (`EightDirection`) a vehicle is seen in from the front or from behind, where nothing of a
/// wheel's inside shows: those views have one picture of the wheels and not `PICTURES`.
pub const SEEN_FROM_AN_END: &[i64] = &[2, 6];

/// The name of the wheels' picture for a vehicle that has covered `travelled` px and is seen in `sector`:
/// `name` as the wheels start, `name` with `_1` or `_2` behind it once they have rolled on.
pub fn picture(name: &str, sector: i64, travelled: f64) -> String {
    if SEEN_FROM_AN_END.contains(&sector) {
        name.to_owned()
    } else {
        rolled(name, travelled)
    }
}

/// The same for a vehicle seen from a way that shows its wheels' inside, however many ways it is drawn in.
pub fn rolled(name: &str, travelled: f64) -> String {
    match posmod(stretch(travelled), PICTURES) {
        0 => name.to_owned(),
        rolled_on => format!("{name}_{rolled_on}"),
    }
}

/// The body's vertical offset, `wheel_bob::lift()` where the stretch of road under it began, so it changes only
/// where the wheels take a step, or as `amplitude` does.
///
/// Where a caller has none of its own: `amplitude` is `1.0`.
pub fn lift(travelled: f64, amplitude: f64) -> f64 {
    wheel_bob::lift(stretch(travelled) as f64 * STEP, amplitude)
}

/// The drawing a vehicle owes, for a redraw key: a number that changes when its wheels take a step and, between
/// two steps, when a bob whose `amplitude` grows or fades has moved by a quarter of a pixel. At a steady
/// `amplitude` the second never happens, so a vehicle that drives on is drawn once in `STEP` px, and one that
/// stands is not drawn at all.
///
/// Where a caller has none of its own: `amplitude` is `1.0`.
pub fn drawing(travelled: f64, amplitude: f64) -> i64 {
    let heights = roundi(wheel_bob::HEIGHT * SETTLING_STEPS_PER_PX) + 1;
    let risen = roundi(-lift(travelled, amplitude) * SETTLING_STEPS_PER_PX);
    posmod(stretch(travelled), roundi(CYCLE / STEP)) * heights + risen
}

/// How many whole steps of the wheels are behind it.
fn stretch(travelled: f64) -> i64 {
    floori(travelled / STEP)
}

#[cfg(test)]
mod tests;
