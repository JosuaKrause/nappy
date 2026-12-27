use super::*;
use base::{CitySizes, StreetLattice};
use rows::event_def::Look;
use rows::vehicle_kit::VehicleKit;
use rows::{EventCatalogue, SidewalkFilling, StreetLoop};
use std::rc::Rc;

fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

#[test]
fn every_row_of_the_catalogue_is_drawn_by_the_family_its_parts_ask_for() {
    for row in catalogue().all() {
        let look = row.look().picture();
        let family = look_family(look);
        let id = row.id();
        if row.is_a_flock() {
            assert_eq!(family, LookFamily::Flock, "{id}");
        }
        if VehicleKit::driving_as(look).is_some() || VehicleKit::standing_as(look).next().is_some()
        {
            // The van that lets men out and the ice cream truck are vehicles; the food cart is pushed and no vehicle.
            assert_eq!(family, LookFamily::Vehicle, "{id}");
        }
        if SidewalkFilling::drawn_as(look).is_some() {
            assert_eq!(family, LookFamily::SidewalkFilling, "{id}");
        }
        if StreetLoop::drawn_as(look).is_some() {
            assert_eq!(family, LookFamily::StreetLoop, "{id}");
        }
        if family == LookFamily::Roadblock {
            assert!(!row.look().guard_sides().is_empty(), "{id}");
        }
        if family == LookFamily::Pursuer {
            // A pursuer's look draws one man, from his model.
            assert_eq!(crate::modelled(look).len(), 1, "{id}");
        }
    }
}

#[test]
fn a_thing_that_shows_nothing_in_the_street_is_plain() {
    for look in [Look::None, Look::BurntShell, Look::Explosion] {
        assert_eq!(look_family(look), LookFamily::Plain);
    }
}

#[test]
fn whatever_shows_in_the_street_has_a_family_that_draws_it() {
    for row in catalogue().all() {
        let look = row.look().picture();
        if row.look().is_drawn_in_the_world() && look != Look::BurntShell {
            assert_ne!(look_family(look), LookFamily::Plain, "{}", row.id());
        }
    }
}

#[test]
fn a_thing_with_a_drawing_of_its_own_is_drawn_by_it() {
    for (look, family) in [
        (Look::Rat, LookFamily::Rat),
        (Look::Steam, LookFamily::Steam),
        (Look::DogWalker, LookFamily::DogWalker),
        (Look::LooseDog, LookFamily::LooseDog),
        (Look::ChargingDog, LookFamily::ChargingDog),
        (Look::LeafBlower, LookFamily::LeafBlower),
        (Look::CarAccident, LookFamily::Crash),
        (Look::BurningBuilding, LookFamily::Fire),
        (Look::CheckpointHut, LookFamily::Checkpoint),
        (Look::CheckpointGate, LookFamily::Boom),
        // What lies across what it shuts, and what stands in a row.
        (Look::Barricade, LookFamily::Spread),
        (Look::FallenTree, LookFamily::Spread),
        (Look::Protest, LookFamily::Rank),
        (Look::Firefight, LookFamily::Rank),
        (Look::Roadblock, LookFamily::Roadblock),
        (Look::ClosingRoadblock, LookFamily::Roadblock),
        (Look::Robber, LookFamily::Pursuer),
    ] {
        assert_eq!(look_family(look), family, "{}", look.name());
    }
}
