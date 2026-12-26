//! Replaces `src/events/data/parts/vehicle_spec.gd`.

use base::{GroundShape, VehicleFootprint};

/// What calls a car out: nothing, her as it stops for her, or a scene it was sent to from the start.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Call {
    Nothing,
    Her,
    AScene,
}

/// **A car: solid at its own `shape` in every state, and lethal only in front of it while it drives.**
/// *(azure-koala, inbox #601: "police cars don't have a hitbox"; leafy-puffin, inbox #648, offered "solid in
/// every state, lethal only in front while driving": "yes to the police car hitbox".)* `police_patrol` and
/// every copy of it carry one, and so does `fire_truck` *(calm-kestrel, inbox #558: "Lethal driving, solid
/// parked")*.
///
/// **These are the only bodies that move, and the spec answers the reason a moving thing is otherwise exempt
/// from being solid** — a moving wall pins her. `EventInstance` never moves the body into her: a step or a turn
/// that would bring it into contact with her or her pram is refused and the car stands where it is until she
/// moves, a car stopping for her rather than a wall shoving her. She is stopped by it the way she is stopped by
/// anything solid, and nothing follows her into a wall.
///
/// **`obstructs_within()` stays zero, because it closes no ground**: it drives down a carriageway she walks
/// round it on. So the planners' disc, the crowd's per-tile record and the director's refusal of a
/// director-sited body know nothing about it, and the body is `shape` itself, laid along the car's heading
/// (`EventInstance::solid_axis()`).
///
/// **What kills is not the body**: a strike area ahead of the nose, only while it drives its route, and only
/// with her on the carriageway (`EventInstance::is_lethal_at()`) — a crowd car's own contract, the painted
/// carriageway she chooses to step onto and the warning of a horn (`tuning::car_horn_time()` of the road she
/// stands on, in seconds of its travel) ahead of the strike (`EventCarDriving::closes_on()`), which
/// `tests/test_tuning_fairness.gd`'s traffic check holds against the time it takes to walk off the carriageway.
/// It never ends the day: every rule it drives — a route wall, a field kept clear, the doubled telegraph margin
/// — is about a place that ends the day, and this is a car on a road.
#[derive(Clone, Debug)]
pub struct VehicleSpec {
    /// Starts as `Call::Nothing`.
    call: Call,
    /// The vehicle it is, by its name in `VehicleFootprint`; empty for one still drawn at the size its row
    /// declares. Starts as `""`.
    named: &'static str,
}

impl VehicleSpec {
    /// A car that drives.
    pub fn driving() -> Self {
        Self {
            call: Call::Nothing,
            named: "",
        }
    }

    /// The same car as the vehicle `vehicle` of `VehicleFootprint`'s table, at its real size.
    pub fn on_the_ground_of(self, vehicle: &'static str) -> Self {
        let mut next = self;
        next.named = vehicle;
        next
    }

    /// The ground it drives on: its vehicle's, or the `shape` its row declares for one drawn at a size of its
    /// own.
    pub fn ground(&self, shape: GroundShape) -> VehicleFootprint {
        if self.has_its_real_size() {
            VehicleFootprint::of(self.named)
        } else {
            VehicleFootprint::drawn_at(&shape)
        }
    }

    /// Whether it stands on the ground of its model (`on_the_ground_of()`).
    pub fn has_its_real_size(&self) -> bool {
        !self.named.is_empty()
    }

    /// It is on a call while it stands for her and its men are out, and drives by on none otherwise: the patrol
    /// car.
    pub fn called_by_her(self) -> Self {
        let mut next = self;
        next.call = Call::Her;
        next
    }

    /// It is on a call from the moment it is in the world: the fire engine, and the patrol car of the raid at
    /// her door.
    pub fn called_to_a_scene(self) -> Self {
        let mut next = self;
        next.call = Call::AScene;
        next
    }

    /// Whether it is on a call now, given whether it `stands_for_her` with its men out or on their way.
    pub fn answers_a_call(&self, stands_for_her: bool) -> bool {
        self.call == Call::AScene || (self.call == Call::Her && stands_for_her)
    }
}

#[cfg(test)]
mod tests;
