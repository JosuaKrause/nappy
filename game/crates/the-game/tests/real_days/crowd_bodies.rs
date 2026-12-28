//! **Nobody of the crowd is ever inside a body the day's plan stood in the street**, on real days: the plan writes its
//! bodies on the ground, and the crowd walks and drives round what is written there.
//!
//! The old suite is `tests/test_crowd_bodies_on_a_real_day.gd`: its cities, days, twenty seconds and bounds. **She stands
//! where the day has her begin**, so the crowd lives round her door, as the old one's focus did. Without `OLD_SWEEPS=all`
//! the city of 4242 alone is asked, on both days; with it, all three.

use crate::rig::{self, STEP};
use base::{GroundShape, Vec2};
use facts::{BodyStance, WorldMap};
use ports::Crowd as _;
use the_game::Play;

/// How long the crowd is watched, in seconds.
const WATCHED: f64 = 20.0;
const DAYS: [i64; 2] = [1, 6];

#[test]
fn nobody_stands_in_a_body_of_the_day_in_the_city_of_4242() {
    holds_in(4242);
}

#[test]
fn nobody_stands_in_a_body_of_the_day_in_the_city_of_24757() {
    if rig::is_the_large_set_asked_for() {
        holds_in(24757);
    }
}

#[test]
fn nobody_stands_in_a_body_of_the_day_in_the_city_of_91117() {
    if rig::is_the_large_set_asked_for() {
        holds_in(91117);
    }
}

fn holds_in(seed: i64) {
    let mut cars_seen = 0;
    for day in DAYS {
        cars_seen += holds_on(seed, day);
    }
    assert!(
        cars_seen > 0,
        "seed {seed}: these days stood crashed cars somewhere at all"
    );
}

/// The day's crashed cars, each piece where the plan stands it and the ground it covers. A crash's two cars are asked
/// about apart from the ground written: a car is a disc over the carriageway that reaches a few pixels over the curb, so
/// a walker beside a wreck is not one in it, and what holds there is that the street of a crash is held for the day.
fn car_bodies(play: &Play) -> Vec<(Vec2, GroundShape)> {
    let city = play.city().now();
    let mut bodies = Vec::new();
    for plan in play.events().plans().plans() {
        if !plan.is_placed() || plan.row().body().declared_pieces().is_empty() {
            continue;
        }
        let stance = BodyStance::of_plan(&city, plan);
        for piece in plan.row().body().pieces() {
            let laid = BodyStance::lay_a_piece(
                piece,
                stance.center(),
                Vec2::RIGHT,
                stance.lies_vertically(),
            );
            bodies.push((laid.center(), laid.ground_shape().clone()));
        }
    }
    bodies
}

fn holds_on(seed: i64, day: i64) -> usize {
    let mut play = rig::play(seed, seed, &format!("day={day}"));
    let cars = car_bodies(&play);
    let city = play.city().now();
    let written = city.today.blocked().todays_body_tiles().len();
    assert!(
        written > 0,
        "seed {seed} day {day}: it stands solid bodies somewhere to be asked about"
    );
    let off_the_record = cars
        .iter()
        .filter(|(middle, _)| !city.is_obstructed(city.world_to_tile(*middle)))
        .count();
    assert_eq!(
        off_the_record, 0,
        "seed {seed} day {day}: every crashed car's middle is on ground the record holds"
    );
    let (mut inside, mut reached_a_car, mut asked) = (Vec::new(), 0, 0);
    for number in 0..(WATCHED / STEP).round() as usize {
        rig::step(&mut play, Vec2::ZERO, false);
        let city = play.city().now();
        for body in play.people().crowd().bodies() {
            asked += 1;
            let tile = city.world_to_tile(body.place);
            if city.is_obstructed(tile) {
                inside.push((number, tile));
            }
            for (middle, ground) in &cars {
                if ground.covers(body.place, *middle, Vec2::RIGHT) && !city.is_held_at(tile) {
                    reached_a_car += 1;
                }
            }
        }
    }
    assert!(asked > 0, "seed {seed} day {day}: there is a crowd to ask");
    assert!(
        inside.is_empty(),
        "seed {seed} day {day}: nobody in the crowd stands inside a solid body: {} times, first {:?}",
        inside.len(),
        inside.first()
    );
    assert_eq!(
        reached_a_car, 0,
        "seed {seed} day {day}: nobody reaches a crashed car across open ground"
    );
    cars.len()
}
