//! A day as it starts and runs on, the crowd's own walkers and cars on bare streets: what holds of them all, however
//! their places were drawn.

use super::*;
use base::vehicle_footprint::CROWD_CAR;
use base::{HerGround, VehicleFootprint, tuning};
use facts::WorldMap;
use ports::Gives;

const STEP: f64 = 1.0 / 60.0;

impl Street {
    /// The first day, its field round the middle of the city.
    fn starts_a_day(&mut self) -> Vec2 {
        let day = crate::DayOfTheCrowd {
            day: 1,
            focus: None,
            is_empty: false,
            is_city_view: false,
            walkers_uniformly: false,
            walkers_by: 1.0,
            cars_by: 1.0,
        };
        self.keeper
            .start_day(&mut around!(self), None, &day, &mut base::Random::new(7));
        let city = CityNow {
            map: &self.map,
            today: &self.today,
        };
        city.world_size() * 0.5
    }

    fn runs_on(&mut self) {
        let (mut orders, mut told) = (Vec::new(), Vec::new());
        self.keeper
            .step(&mut around!(self), None, STEP, &mut orders, &mut told);
    }

    /// Every car somebody at `middle` sees: its place and its nose's way.
    fn cars_in_view(&self, middle: Vec2) -> Vec<(CrowdId, Vec2, Vec2)> {
        let bodies = self.keeper.bodies.iter().map(|body| body.now());
        bodies
            .filter(|now| matches!(now.id, CrowdId::Car(_)))
            .filter(|now| now.place.distance_to(middle) < tuning::OUT_OF_SIGHT)
            .map(|now| (now.id, now.place, now.heading))
            .collect()
    }
}

/// The ground under a car: its middle and how far it reaches each way, straight along its street.
fn overlap(one: (Vec2, Vec2), other: (Vec2, Vec2)) -> bool {
    let car = VehicleFootprint::of(CROWD_CAR);
    let reach = |heading: Vec2| {
        let is_up = heading.y().abs() > heading.x().abs();
        let (long, wide) = (car.half_length(is_up), car.half_width(is_up));
        if is_up { (wide, long) } else { (long, wide) }
    };
    let (first, second) = (reach(one.1), reach(other.1));
    let apart = one.0 - other.0;
    apart.x().abs() < first.0 + second.0 && apart.y().abs() < first.1 + second.1
}

#[test]
fn a_day_starts_the_lights_at_the_top_of_their_cycle() {
    let mut street = Street::new();
    let fresh = TrafficSignals::new(&street.map);
    let junction = Cell::new(2, 3);
    while street.lights.green_for(junction, true) == fresh.green_for(junction, true) {
        street.lights.advance(0.1);
    }
    street.starts_a_day();
    assert_eq!(
        street.lights.green_for(junction, true),
        fresh.green_for(junction, true)
    );
}

/// The morning places each car without asking the others, and what that leaves is mended before the first step: no car
/// is then moved further than it could drive, and none stands in another.
#[test]
fn a_morning_is_unpacked_before_its_first_step() {
    let mut street = Street::new();
    let middle = street.starts_a_day();
    let before = street.cars_in_view(middle);
    assert!(before.len() > 3, "{}", before.len());
    street.runs_on();
    let after = street.cars_in_view(middle);
    for (id, place, _) in &before {
        if let Some((_, now, _)) = after.iter().find(|car| car.0 == *id) {
            let moved = now.distance_to(*place);
            assert!(
                moved <= tuning::CAR_SPEED.y() * STEP + 0.01,
                "{id:?} {moved}"
            );
        }
    }
}

#[test]
fn no_car_in_view_drives_into_another_in_a_minute_of_traffic() {
    let mut street = Street::new();
    let middle = street.starts_a_day();
    for step in 0..3600 {
        street.runs_on();
        let cars = street.cars_in_view(middle);
        for (line, one) in cars.iter().enumerate() {
            for other in &cars[line + 1..] {
                let met = overlap((one.1, one.2), (other.1, other.2));
                assert!(!met, "step {step}: {one:?} and {other:?}");
            }
        }
    }
}

/// A body asked at every moment, whatever it says of its own reach.
struct AskedEveryMoment<'a>(&'a dyn Gives);

impl Gives for AskedEveryMoment<'_> {
    fn gives_at(&self, world: &dyn WorldMap, at: Vec2, after: f64) -> f64 {
        self.0.gives_at(world, at, after)
    }
    fn horizon(&self) -> f64 {
        self.0.horizon()
    }
    fn strikes(&self, world: &dyn WorldMap, her: &HerGround) -> bool {
        self.0.strikes(world, her)
    }
    fn goes_at(&self) -> Vec2 {
        self.0.goes_at()
    }
}

/// The bodies the sums leave out for being out of reach add nothing: what lands on her from a day's crowd is the same
/// to the bit with every one of them asked moment by moment.
#[test]
fn what_lands_is_the_same_to_the_bit_with_nobody_left_out() {
    let mut street = Street::new();
    let middle = street.starts_a_day();
    let (mut left_out, mut heard) = (0, 0);
    for round in 0..20 {
        for _ in 0..30 {
            street.runs_on();
        }
        let city = CityNow {
            map: &street.map,
            today: &street.today,
        };
        for velocity in [Vec2::ZERO, Vec2::RIGHT * 90.0, Vec2::UP * 170.0] {
            let at = middle
                + Vec2::new(
                    f64::from(round % 5 - 2) * 90.0,
                    f64::from(round % 3 - 1) * 70.0,
                );
            let her = HerNow::standing(at, velocity);
            let (mut kept, mut asked) = ([0.0; 20], [0.0; 20]);
            for body in &street.keeper.bodies {
                let gives: &dyn Gives = &**body;
                left_out += i32::from(gives.is_out_of_reach(her.place, her.velocity));
                ports::add_what_it_will_give(gives, &her, &city, &mut kept);
                ports::add_what_it_will_give(&AskedEveryMoment(gives), &her, &city, &mut asked);
            }
            assert_eq!(
                kept.map(f64::to_bits),
                asked.map(f64::to_bits),
                "{round} {velocity:?}"
            );
            heard += i32::from(asked.iter().any(|moment| *moment > 0.0));
        }
    }
    assert!(left_out > 0 && heard > 0, "{left_out} {heard}");
}
