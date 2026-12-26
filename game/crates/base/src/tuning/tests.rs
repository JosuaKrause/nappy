//! Carries over `tests/test_tuning_fairness.gd`, the part that is arithmetic over shared numbers: the traffic's and
//! the signals' fairness contracts, on the game's streets and on the ones the player chose. What a car or a walker does
//! on the road, and how long a warning it really gives her, is the cars', the walkers' and the events' to hold: these
//! are only the numbers they are built on. Also the one rule of `Tuning` that had a test of its own.

use super::*;
use crate::crowd_numbers::braking_distance;
use crate::test_lattices::{game, the_players_streets};
use crate::{StreetLattice, VehicleFootprint, vehicle_footprint};

fn lattices() -> [StreetLattice; 2] {
    [game(), the_players_streets()]
}

fn roads(lattice: &StreetLattice) -> [f64; 2] {
    [lattice.up().road_px(), lattice.across().road_px()]
}

fn car() -> VehicleFootprint {
    VehicleFootprint::of(vehicle_footprint::CROWD_CAR)
}

#[test]
fn out_of_sight_is_the_corner_of_the_view_led_the_furthest() {
    let across =
        VIEW_HALF_EXTENT.x() + CAMERA_LOOK_AHEAD + CAMERA_LEAD_GROWS_ACROSS_MOST + VIEW_SHAKE_PX;
    let up = VIEW_HALF_EXTENT.y() + CAMERA_LOOK_AHEAD_UP + VIEW_SHAKE_PX;
    assert_eq!(
        OUT_OF_SIGHT,
        (across * across + up * up).sqrt() + OUT_OF_SIGHT_SPARE
    );
}

/// The traffic fairness contract, by formula: a car that is going to hit somebody sounds its horn long enough before
/// for her to walk the whole width of the road with the doubled margin a hard fail is owed.
#[test]
fn a_horn_is_long_enough_to_walk_off_the_road_it_sounds_on() {
    for lattice in lattices() {
        for road in roads(&lattice) {
            let (horn, needed) = (car_horn_time(road), required_horn_time(road));
            assert!(
                horn >= needed,
                "unfair traffic: a horn of {horn} s under the {needed} s a road of {road} px needs"
            );
        }
    }
}

/// The horn is only as long as the crowd watches far enough to let the fastest car sound it, measured to the car's
/// middle where the horn is timed from its nose.
#[test]
fn the_crowd_watches_far_enough_for_the_fastest_car_on_every_road() {
    let half_car = car().half_length(false);
    for lattice in lattices() {
        let watch = car_horn_watch(lattice.widest_road_px());
        for road in roads(&lattice) {
            let needed = CAR_SPEED.y() * car_horn_time(road) + half_car;
            assert!(
                watch >= needed,
                "watches {watch} px, the fastest car needs {needed}"
            );
        }
    }
}

/// On a main road nobody gives way: the side street's green has to be long enough to walk the main road, which runs up
/// the screen, with the margin every lethal thing owes.
#[test]
fn the_side_streets_green_clears_the_main_road() {
    for lattice in lattices() {
        let road = lattice.up().road_px();
        assert!(
            SIGNAL_SIDE_GREEN_SECONDS > required_horn_time(road),
            "unfair signal: {SIGNAL_SIDE_GREEN_SECONDS} s of green for {road} px"
        );
    }
}

/// The slowest car commits as the amber begins with its nose just nearer the box than it can stop in, and has driven
/// that distance, the box and its own front half by the time the amber is over; and the two ambers still leave the main
/// road the longer green.
#[test]
fn the_amber_clears_a_committed_car_before_she_steps_onto_the_main_road() {
    for lattice in lattices() {
        let slowest = CAR_SPEED.x();
        let square = lattice.across().width_px();
        let drives = braking_distance(slowest) + square + car().half_length(true);
        let amber = signal_amber_seconds(square);
        assert!(
            amber * slowest > drives,
            "unfair signal: {amber} s of amber, {drives} px to drive"
        );
        let main = signal_main_green_seconds(lattice.across().period_px(), square);
        assert!(main > SIGNAL_SIDE_GREEN_SECONDS, "{main} s");
    }
}

/// A walker steps far enough to the side to be clear of her (`BUMP_CLEAR_RADIUS`) when it moves over.
#[test]
fn a_walker_that_steps_aside_is_clear_of_her() {
    const { assert!(BUMP_STEP_ASIDE > BUMP_CLEAR_RADIUS) };
}
