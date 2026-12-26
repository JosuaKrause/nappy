//! The box from a car's middle forward in which it strikes, and how far it drives before that covers a place. Replaces
//! `src/crowd/car_strike.gd`; whether it strikes now is `base::crowd_numbers::hits`.

use base::Vec2;

/// Horn, caret and strike ask the same box, `widths` car's widths across.
#[derive(Clone, Copy, Debug)]
pub struct CarStrike;

impl CarStrike {
    pub fn covers(center: Vec2, heading: Vec2, here: Vec2, widths: f64) -> bool {
        todo!()
    }
    /// px it drives straight on before the box covers somebody `ahead` px before its middle and `across` px beside its line,
    /// infinite for never.
    pub fn straight_on_until(runs_up: bool, ahead: f64, across: f64, widths: f64) -> f64 {
        todo!()
    }
}
