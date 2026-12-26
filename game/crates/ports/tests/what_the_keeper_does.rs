//! How the crowd's keeper makes and steps walkers and cars without naming the part that is one: the contract's own proof
//! of [`CrowdBody`] and [`MakesBodies`], no deeper than its calls need.

use base::{CitySizes, Random, Rect, StreetLattice, Vec2};
use facts::{CityDraft, CityNow, Moves, Today};
use ports::{
    CarId, CrowdBody, CrowdId, CrowdView, FakeCrowd, FakeField, FakeMakesBodies, FakePastHer,
    FakeTraffic, FakeWays, LaneBodyNow, Leader, MakesBodies, SetDown, Streets, WalkerId,
};
use std::rc::Rc;

/// The keeper's list, and how many of each it made today.
#[derive(Default)]
struct Keeper {
    bodies: Vec<Box<dyn CrowdBody>>,
    walkers: u32,
    cars: u32,
}

impl Keeper {
    fn next(&mut self, is_a_car: bool) -> CrowdId {
        let count = if is_a_car {
            &mut self.cars
        } else {
            &mut self.walkers
        };
        *count += 1;
        if is_a_car {
            CrowdId::Car(CarId(*count - 1))
        } else {
            CrowdId::Walker(WalkerId(*count - 1))
        }
    }

    /// `crowd.gd`, the day's start: walkers, then cars, one draw of the day's stream for each.
    fn begin_day(
        &mut self,
        (walkers, cars): (u32, u32),
        day: &mut Random,
        makes: &dyn MakesBodies,
        streets: &mut Streets<'_>,
    ) -> Vec<i64> {
        let mut seeds = Vec::new();
        for (is_a_car, how_many) in [(false, walkers), (true, cars)] {
            for number in 0..how_many {
                let id = self.next(is_a_car);
                let seed = day.randi();
                let down = SetDown::SomewhereInTheField {
                    axis_roll: f64::from(number % 2),
                };
                seeds.push(seed);
                let made = makes.make(id, seed, down, streets);
                self.bodies
                    .push(made.expect("a rolled place is never refused"));
            }
        }
        seeds
    }

    /// `crowd.gd`, `_keep_apart()` and the step: the order of the lanes, who follows whom, then every body.
    fn step(&mut self, delta: f64, streets: &mut Streets<'_>) {
        let now: Vec<LaneBodyNow> = self.bodies.iter().map(|body| body.now().clone()).collect();
        streets.traffic.rebuild(&now);
        for body in &mut self.bodies {
            let (lane, along) = (body.now().lane, body.now().along);
            let ahead = streets.traffic.room_ahead(lane, along);
            body.follow(ahead.map(|gap| Leader { gap, speed: 0.0 }));
        }
        for body in &mut self.bodies {
            if !body.goes_on_quietly(streets, delta, Rect::default()) {
                body.step(streets, delta);
            }
            streets.traffic.sees(body.now());
        }
    }
}

#[test]
#[ignore = "runs once the bodies of base and facts are in"]
fn walkers_and_then_cars_are_made_each_with_a_seed_of_its_own_and_stepped_in_that_order() {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let map = CityDraft::drawn(&lattice, &["....................", "===================="])
        .expect("letters it knows")
        .finish();
    let today = Today::new(&map);
    let mut moves = Moves::default();
    let (mut traffic, mut curbs, mut huts) = (
        FakeTraffic::default(),
        FakeTraffic::default(),
        FakeCrowd::default(),
    );
    let (past_her, ways) = (FakePastHer::default(), FakeWays::default());
    let view = CrowdView::default();
    let field = FakeField(Rect::at(Vec2::default(), Vec2::new(640.0, 64.0)));
    let lights = facts::TrafficSignals::new(&map);
    let mut streets = Streets {
        lights: &lights,
        traffic: &mut traffic,
        curbs: &mut curbs,
        huts: &mut huts,
        past_her: &past_her,
        turns: &past_her,
        ways: &ways,
        field: &field,
        pockets: &field,
        clear: &field,
        view: &view,
        city: CityNow {
            map: &map,
            today: &today,
        },
        moves: &mut moves,
    };
    let makes = FakeMakesBodies {
        speed: 60.0,
        refused: vec![Vec2::new(8.0, 8.0)],
    };
    let mut keeper = Keeper::default();
    let seeds = keeper.begin_day((2, 2), &mut Random::new(7), &makes, &mut streets);
    let ids: Vec<CrowdId> = keeper.bodies.iter().map(|body| body.now().id).collect();
    let (walker, car) = (
        |it| CrowdId::Walker(WalkerId(it)),
        |it| CrowdId::Car(CarId(it)),
    );
    assert_eq!(ids, [walker(0), walker(1), car(0), car(1)]);
    // One draw for each and no more, whatever a body draws of its own.
    let mut same_day = Random::new(7);
    assert!(seeds.iter().all(|seed| *seed == same_day.randi()));
    // Every second one is told to go along the other axis.
    let ways: Vec<bool> = keeper
        .bodies
        .iter()
        .map(|body| body.now().runs_up)
        .collect();
    assert_eq!(ways, [false, true, false, true]);

    keeper.step(0.5, &mut streets);
    let middle = Vec2::new(320.0, 32.0);
    assert_eq!(keeper.bodies[0].now().place, middle + Vec2::new(30.0, 0.0));
    assert_eq!(keeper.bodies[1].now().place, middle + Vec2::new(0.0, 30.0));

    // Only a body asked for at one place may be refused, and then none is there.
    let here = |place| SetDown::Here {
        place,
        heading: Vec2::new(1.0, 0.0),
        speed: Some(10.0),
    };
    let id = keeper.next(true);
    assert!(
        makes
            .make(id, 0, here(Vec2::new(8.0, 8.0)), &mut streets)
            .is_err()
    );
    let made = makes.make(id, 0, here(middle), &mut streets);
    assert_eq!(made.expect("it may stand there").now().speed, 10.0);
    // One that goes off the street is out of the list of moves.
    keeper.bodies[0].go_off_the_street(&mut streets);
    keeper.bodies.remove(0);
    assert_eq!(keeper.bodies.len(), 3);
}
