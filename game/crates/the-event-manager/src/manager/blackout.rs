//! The last night's blackout, and the one switch of the street lamps. Replaces `src/city/blackout.gd` and
//! `src/city/street_lamps.gd`.
//!
//! **Everything goes off in one step, once she is far enough from the power station**, so that she sees it happen to the
//! city round her and not to the building. It is stated over the run's flag alone: a day begun again, whose dawn gave the
//! sabotage back, has its power again, and once it is dark it stays dark wherever she walks.
//!
//! The lights in the houses, at the street's lamps and at the checkpoints burn by [`LampsNow`], which the root makes of
//! [`Blackout::lamps`] for all of them; the traffic lights and the masts are switched here.

use super::living::Living;
use base::floats::clampf;
use base::{Rect, Vec2};
use facts::{CityNow, TrafficSignals, WorldMap};
use ports::{GroundAndPlans, LampsNow, Told};
use rows::DaySpec;

/// How far from the nearest point of the station's lot she has to be, in px. No part of the station is in her picture then,
/// whichever way she left it.
const BLACKOUT_DISTANCE: f64 = 512.0;

/// Whether the city has power.
#[derive(Clone, Debug)]
pub struct Blackout {
    is_dark: bool,
    /// The station's lot, `None` in a city without one, where everywhere is far enough.
    station: Option<Rect>,
    /// The city is dark whatever was done and wherever she is: the escape is of the same night.
    from_the_start: bool,
    /// The dev flag that stands in for the sabotage.
    is_forced: bool,
}

impl Blackout {
    /// The power of a city, kept as long as the city is: a day begun again finds it dark and lights it. One that is dark from the start goes dark at its first step, before anything is drawn.
    pub fn of(city: CityNow<'_>, spec: &DaySpec, is_forced: bool) -> Self {
        let map = city.map;
        let lot = || map.lattice().blocks_rect(map.power_station_blocks());
        Self {
            is_dark: false,
            station: map
                .has_power_station()
                .then(|| city.tile_rect_to_world(lot())),
            from_the_start: spec.is_dark_from_the_start(),
            is_forced,
        }
    }

    pub fn has_power(&self) -> bool {
        !self.is_dark
    }

    /// The street lamps with `left` of the day left, 1 at dawn and 0 at dusk.
    pub fn lamps(&self, left: f64) -> LampsNow {
        LampsNow {
            has_power: self.has_power(),
            strength: paint::street_lamps_strength(left, self.has_power()),
        }
    }

    /// One step's decision with her at `her`: [`ports::StepPart::Blackout`]. `is_sabotaged` is what the run says.
    pub fn step(
        &mut self,
        her: Vec2,
        is_sabotaged: bool,
        lights: &mut TrafficSignals,
        living: &mut Living,
        on: &mut GroundAndPlans<'_>,
    ) {
        let is_to_be_dark = if self.from_the_start {
            true
        } else if is_sabotaged || self.is_forced {
            self.is_dark || self.is_far_from_the_station(her)
        } else {
            false
        };
        if is_to_be_dark == self.is_dark {
            return;
        }
        self.is_dark = is_to_be_dark;
        lights.use_power(self.has_power());
        // The masts of a day begun again are that day's own and speak.
        if self.is_dark {
            on.told.push(Told::CityWentDark);
            if living.silence_every_mast(on) > 0 {
                on.told.push(Told::CityWentQuiet);
            }
        }
    }

    fn is_far_from_the_station(&self, at: Vec2) -> bool {
        self.station.is_none_or(|lot| {
            let end = lot.end();
            let nearest = Vec2::new(
                clampf(at.x(), lot.position.x(), end.x()),
                clampf(at.y(), lot.position.y(), end.y()),
            );
            nearest.distance_to(at) >= BLACKOUT_DISTANCE
        })
    }
}
