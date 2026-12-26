//! What every look of one picture shares: what it shows, the second it is, and the light that lies over the world.

use base::{Color, Rect, floats, palette};

/// Laid on the list by the root before the looks draw ([`crate::DrawList::begin`]). It answers for what the old game told
/// each thing that hangs on the light or on what is near: a look reads it anew for each picture, so nothing is switched
/// on, off or let go of.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct PictureNow {
    /// The ground the picture shows, in the world's px: a look draws nothing that lies wholly outside it
    /// ([`crate::DrawList::shows`]). Everything, where nobody says.
    pub view: Rect,
    /// The scenery's clock, which stands while the game is stopped: the water, a crane's load, who moves behind a window.
    pub seconds: f64,
    /// Laid over every color of the world but what is lit by itself ([`crate::Shine::InItsOwnColor`],
    /// [`crate::Shine::Light`]); [`crate::Layer::Screen`] is no part of the world. White for none. In the city it is
    /// [`light_of_the_day`], in the escape's building the light of the hallway.
    pub light: Color,
    /// How much of the day is left, 1 to 0, which the windows light up by.
    pub daylight: f64,
    /// How strongly a lit street lamp lights the ground now, 0 for lamps that are out ([`street_lamps_strength`]).
    pub lamps: f64,
    /// Whether the city has power, for what burns by day too: the lamps in the tunnel, her own door's.
    pub is_powered: bool,
}

impl Default for PictureNow {
    fn default() -> Self {
        Self {
            view: Rect::new(-1.0e6, -1.0e6, 2.0e6, 2.0e6),
            seconds: 0.0,
            light: Color::WHITE,
            daylight: 1.0,
            lamps: 0.0,
            is_powered: true,
        }
    }
}

/// The light over the city with `left` of the day left, 1 to 0, in this act: white at dawn, blue at dusk, and each act's own
/// tint on it. Replaces `City.set_daylight()`.
pub fn light_of_the_day(left: f64, act: i64) -> Color {
    let light = palette::LIGHT_MIDDAY.lerp(palette::LIGHT_DUSK, 1.0 - left);
    let tint = palette::act_tint(act);
    let part = |one: f32, other: f32| f64::from(one) * f64::from(other);
    Color::new(
        part(light.r, tint.r),
        part(light.g, tint.g),
        part(light.b, tint.b),
    )
}

/// `light` lifted toward a blast's, by how lit the sky is, 0 to 1: a blast lights the street as it lights the corridor.
/// Replaces `City.light_the_sky()`.
pub fn lit_by_a_blast(light: Color, level: f64) -> Color {
    light.lerp(palette::ESCAPE_FLASH_LIGHT, floats::clampf(level, 0.0, 1.0))
}

/// The share of the day left below which the street lamps are lit.
pub const LAMPS_LIT_BELOW: f64 = 0.5;
/// How strong their light is as they come on, as a share of what it is at dusk.
pub const LAMPS_GLOW_AT_FIRST: f64 = 0.35;
/// The steps it changes in, between nothing and full.
pub const LAMPS_GLOW_STEPS: f64 = 32.0;

/// How strongly the street lamps light the ground with `left` of the day left, 0 for out: by day, and in a city without
/// power. The same at every lamp, and nothing in the game's rules reads it. Replaces `src/city/street_lamps.gd`.
pub fn street_lamps_strength(left: f64, is_powered: bool) -> f64 {
    if !is_powered || left >= LAMPS_LIT_BELOW {
        return 0.0;
    }
    let gone = 1.0 - floats::maxf(left, 0.0) / LAMPS_LIT_BELOW;
    floats::snappedf(
        floats::lerpf(LAMPS_GLOW_AT_FIRST, 1.0, gone),
        1.0 / LAMPS_GLOW_STEPS,
    )
}

#[cfg(test)]
mod tests;
