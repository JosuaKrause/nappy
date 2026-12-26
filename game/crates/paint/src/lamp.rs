//! A lit lamp: its glass, and the light it lays on the ground.

use crate::{DrawList, Drawn, Layer, PictureId, Shape, Shine};
use base::{Color, Rect};

/// What of a lamp shines, for whoever draws one: the street's, the parks', the quay's and the bridge's, the tunnel's. The
/// lamp's own picture is drawn before it, as any picture is. Replaces `src/city/lamp_light.gd` and
/// `src/city/lamp_shine.gd`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct LampLight {
    /// The glass, laid over the lamp's picture on the lamp's own layer, in its own color whatever the light of the day.
    pub glass: (PictureId, Rect),
    /// The soft light on the ground, added to what lies there; none for a light that only shines, as the walk light's.
    pub pool: Option<(PictureId, Rect)>,
}

impl LampLight {
    /// Draws both over a lamp that stands at `feet` on `layer`, or nothing where the lamps are out. `strength` is how
    /// strong the light on the ground is, 0 to 1 ([`crate::PictureNow::lamps`]); the glass has one strength.
    pub fn shine(&self, strength: f64, layer: Layer, feet: f64, list: &mut DrawList) {
        if strength <= 0.0 {
            return;
        }
        let (glass, on) = self.glass;
        list.add(Drawn::new(layer, feet, Shape::picture(glass, on)).shining(Shine::InItsOwnColor));
        if let Some((pool, on)) = self.pool {
            list.add(
                Drawn::new(Layer::GroundLight, feet, Shape::picture(pool, on))
                    .tinted(Color::WHITE.faded_to(strength))
                    .shining(Shine::Light),
            );
        }
    }
}

#[cfg(test)]
mod tests;
