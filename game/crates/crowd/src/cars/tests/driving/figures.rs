//! `test_crowd_yields.gd`, the crowd's cars: an event's figure keeps its course and a car stands for it. The figure here
//! is only what an event puts on the list of moves.

use super::turning::JUNCTION;
use super::{STEP, Street};
use base::{Vec2, VehicleFootprint, tuning};
use facts::{MoveId, MoveProposal};
use ports::{CarId, LaneBodyNow};

pub const REACH: f64 = 20.0;

impl Street {
    pub fn a_figure(&mut self, at: Vec2, has_parked: bool) -> MoveId {
        let mut figure = MoveProposal::new(false);
        figure.use_body_radius(REACH);
        figure.be_walked_round(true);
        figure.be_parked(has_parked);
        // It steps into its place: a queue gives way to no figure that has never moved.
        let id = self.moves.proposed.join(figure, at + Vec2::new(6.0, 0.0));
        self.step();
        let its = self.moves.proposed.the_move_mut(id);
        its.expect("it was just put on the list").place(at);
        id
    }
    /// A car at speed in the block above the junction, and where a figure `on` px before it stands.
    fn car_and_the_place(&mut self, on: f64) -> (CarId, Vec2) {
        let begins = self.lattice().across().end_px(JUNCTION - 1) + 40.0;
        let car = self.car(true, JUNCTION, begins, 1.0, tuning::CAR_SPEED.x());
        let at = self.now(car).place + Vec2::DOWN * on;
        (car, at)
    }
    /// It is stepped, and never is its nose in the figure's body.
    fn stepped_clear_of(&mut self, car: CarId, figure: Vec2, steps: u32) -> LaneBodyNow {
        for step in 0..steps {
            self.step();
            let now = self.now(car);
            if now.runs_up && now.direction > 0.0 {
                let nose = now.place.y() + now.nose;
                let edge = figure.y() - REACH;
                assert!(nose <= edge + 0.01, "in it at step {step}: {now:?}");
            }
        }
        self.now(car)
    }
}

#[test]
fn a_car_stands_behind_a_stopped_figure_and_goes_on_when_it_goes() {
    let mut street = Street::new();
    let (car, at) = street.car_and_the_place(150.0);
    let figure = street.a_figure(at, false);
    let stood = street.stepped_clear_of(car, at, 180);
    assert!(stood.speed < tuning::CAR_STOPPED_SPEED && stood.turn.is_none());
    street.moves.proposed.leave(figure);
    for _ in 0..120 {
        street.step();
    }
    assert!(street.now(car).place.y() > at.y());
}

/// One that appears nearer than it can brake for is held off by its step, however long it stands.
#[test]
fn a_car_never_drives_through_a_figure_that_appears_right_before_it() {
    let mut street = Street::new();
    let (car, at) = street.car_and_the_place(64.0);
    let speed = street.now(car).speed;
    assert!(speed * speed / (2.0 * tuning::CAR_BRAKE) > 64.0 - REACH - street.now(car).nose);
    street.a_figure(at, false);
    street.stepped_clear_of(car, at, 150);
    assert!(street.now(car).speed * STEP < 0.01);
}

#[test]
fn a_car_turns_round_behind_a_figure_that_has_parked() {
    let mut street = Street::new();
    let (car, at) = street.car_and_the_place(200.0);
    street.a_figure(at, true);
    let mut has_turned = false;
    for _ in 0..240 {
        let now = street.stepped_clear_of(car, at, 1);
        has_turned |= now.turn.is_some() || now.direction < 0.0;
    }
    assert!(has_turned);
}

/// A car never stands in a junction box for a figure standing just past it: it holds at the line.
#[test]
fn a_car_holds_at_the_line_for_a_figure_standing_past_the_box() {
    let mut street = Street::new();
    let crossing = street.lattice().across().clone();
    let car = street.coming(true, 1.0, 0.0);
    let line = street.now(car).place.x();
    let at = Vec2::new(line, crossing.end_px(JUNCTION) + REACH + 8.0);
    street.a_figure(at, false);
    let nose = VehicleFootprint::of("crowd_car").half_length(true);
    for step in 0..180 {
        street.step();
        let now = street.now(car);
        let front = now.place.y() + nose;
        assert!(front <= crossing.start_px(JUNCTION), "step {step}: {now:?}");
    }
    assert!(street.now(car).speed < tuning::CAR_STOPPED_SPEED);
}
