//! The box from a car's middle forward in which it strikes, and how far it drives before that covers a place. Replaces
//! `src/crowd/car_strike.gd`; whether it strikes now is `base::crowd_numbers::hits`.

use base::floats::maxf;
use base::{Vec2, VehicleFootprint};

/// Horn, caret and strike ask the same box, `widths` car's widths across.
#[derive(Clone, Copy, Debug)]
pub struct CarStrike;

impl CarStrike {
    /// `car` is the crowd's car, handed by whoever asks many times over.
    pub fn covers(
        car: &VehicleFootprint,
        center: Vec2,
        heading: Vec2,
        here: Vec2,
        widths: f64,
    ) -> bool {
        car.front_covers(center, heading, here, widths)
    }
    /// px it drives straight on before the box covers somebody `ahead` px before its middle and `across` px beside its line,
    /// infinite for never.
    pub fn straight_on_until(
        car: &VehicleFootprint,
        runs_up: bool,
        ahead: f64,
        across: f64,
        widths: f64,
    ) -> f64 {
        if ahead < 0.0 || across.abs() > car.half_width(runs_up) * widths {
            return f64::INFINITY;
        }
        maxf(0.0, ahead - car.half_length(runs_up))
    }
}

#[cfg(test)]
mod tests;
