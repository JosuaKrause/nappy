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

#[test]
fn a_step_aside_takes_no_more_ground_than_a_stop() {
    let going = Vec2::new(100.0, 0.0);
    assert_eq!(quickness(Vec2::ZERO, going), ACCELERATION);
    assert_eq!(quickness(going, going), ACCELERATION);
    assert_eq!(quickness(going, Vec2::ZERO), FRICTION);
    assert_eq!(quickness(going, Vec2::new(0.0, 100.0)), FRICTION);
    assert_eq!(quickness(going, -going), FRICTION);
}

#[test]
fn a_single_block_fills_her_twice_as_fast_as_four() {
    assert_eq!(
        sleepiness_calm_multiplier(1),
        2.0 * sleepiness_calm_multiplier(4)
    );
    assert_eq!(sleepiness_calm_multiplier(0), sleepiness_calm_multiplier(1));
}

#[test]
fn the_acts_cover_the_run_without_a_gap() {
    let mut next = 1;
    for act in 1..=ACT_START_DAYS.len() as i64 {
        let days = act_days(act);
        assert_eq!(i64::from(days.x), next);
        for day in days.x..=days.y {
            assert_eq!(act_for_day(i64::from(day)), act);
        }
        next = i64::from(days.y) + 1;
    }
    assert_eq!(next, RUN_LENGTH_DAYS + 1);
    assert_eq!(calm_areas_needed(), longest_act_days() + 1);
    assert_eq!(crowd_cars(0), crowd_cars(1));
    assert_eq!(crowd_cars(99), crowd_cars(ACT_START_DAYS.len() as i64));
}

#[test]
fn a_warning_shorter_than_the_walk_out_is_refused() {
    let needed = required_telegraph_time(20.0, 144.2, false, 0.0);
    assert_eq!(
        unfair_warning_for("row", needed, 20.0, 144.2, false, 0.0),
        None
    );
    assert!(unfair_warning_for("row", needed - 0.01, 20.0, 144.2, false, 0.0).is_some());
    assert_eq!(
        required_telegraph_time(20.0, 144.2, true, 0.0),
        needed * TELEGRAPH_HARD_FAIL_MARGIN
    );
    assert_eq!(
        unfair_warning_before_it_is_there("row", 0.5, 1.0).as_deref(),
        Some("Unfair event 'row': warned 0.50s before it can reach her < required 1.00s")
    );
}

#[test]
fn a_pursuit_is_refused_for_its_first_broken_clause_alone() {
    let fair = Chase {
        id: "man",
        speed: PURSUER_SPEED,
        chase_time: PURSUIT_TIME,
        inner: 20.0,
        telegraph: 2.0,
        notice_within: 0.0,
        outer: 0.0,
        standoff_from: 0.0,
        arrives_chasing: false,
        sets_off_beside_her: false,
        least_gap: 0.0,
    };
    assert_eq!(unfair_in_pursuit(&fair), Vec::<String>::new());
    let slow = Chase {
        speed: 100.0,
        telegraph: 0.0,
        ..fair
    };
    assert_eq!(
        unfair_in_pursuit(&slow),
        ["Unfair pursuit 'man': 100px/s is not enough faster than a walk (124)"]
    );
}

/// A pursuer that breaks nothing, for each refusal to break one rule of.
fn a_fair_chase() -> Chase<'static> {
    Chase {
        id: "man",
        speed: PURSUER_SPEED,
        chase_time: PURSUIT_TIME,
        inner: 20.0,
        telegraph: 2.0,
        notice_within: 0.0,
        outer: 0.0,
        standoff_from: 0.0,
        arrives_chasing: false,
        sets_off_beside_her: false,
        least_gap: 0.0,
    }
}

#[test]
fn each_way_a_pursuit_can_be_unfair_is_refused_in_its_own_words() {
    let fair = a_fair_chase();
    let cases = [
        (
            Chase {
                speed: 100.0,
                ..fair
            },
            "not enough faster than a walk",
        ),
        (
            Chase {
                speed: 220.0,
                ..fair
            },
            "cannot be outrun",
        ),
        (
            Chase {
                chase_time: 0.0,
                ..fair
            },
            "is not something a run can end",
        ),
        (
            Chase {
                chase_time: 61.0,
                ..fair
            },
            "is not something a run can end",
        ),
        (
            Chase {
                inner: 2000.0,
                ..fair
            },
            "less than the 2000px that ends the day",
        ),
        (
            Chase {
                telegraph: 1.4,
                ..fair
            },
            "of notice is not enough (1.5s)",
        ),
        (
            Chase {
                telegraph: 0.9,
                sets_off_beside_her: true,
                ..fair
            },
            "of notice is not enough (1.0s)",
        ),
        (
            Chase {
                chase_time: 0.3,
                inner: 10.0,
                ..fair
            },
            "of being outrun that ends it",
        ),
        (
            Chase {
                outer: 40.0,
                ..fair
            },
            "is spent outside its own field",
        ),
        (
            Chase {
                least_gap: 50.0,
                ..fair
            },
            "leaves her room to answer his raised hand",
        ),
        (
            Chase {
                least_gap: 400.0,
                telegraph: 0.5,
                arrives_chasing: true,
                ..fair
            },
            "running away from a walk toward him",
        ),
        (
            Chase {
                notice_within: 100.0,
                ..fair
            },
            "is spent standing still",
        ),
        (
            Chase {
                notice_within: 2000.0,
                outer: 400.0,
                ..fair
            },
            "before she can feel it at all",
        ),
    ];
    for (chase, words) in cases {
        let said = unfair_in_pursuit(&chase);
        assert!(
            said.len() == 1 && said[0].contains(words),
            "{words}: {said:?}"
        );
    }
    let sets_off = Chase {
        telegraph: 1.2,
        sets_off_beside_her: true,
        ..fair
    };
    assert!(unfair_in_pursuit(&sets_off).is_empty());
}

/// A pursuer may hold its stand-off at the very end of its own field's reach ahead, and not past it.
#[test]
fn a_stand_off_is_refused_just_past_the_fields_reach_ahead() {
    let fair = a_fair_chase();
    let standoff = pursuit::standoff(fair.speed, fair.inner);
    let outer = standoff / field::scale(field::eccentricity(fair.speed));
    let short = unfair_in_pursuit(&Chase {
        outer: outer * 0.999,
        ..fair
    });
    assert!(
        short.len() == 1 && short[0].contains("is spent outside its own field"),
        "{short:?}"
    );
    let reaches = unfair_in_pursuit(&Chase {
        outer: outer * 1.001,
        ..fair
    });
    assert!(reaches.is_empty(), "{reaches:?}");
}
