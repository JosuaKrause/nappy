//! An opening shot: its cars, which come and go with its picture, and the people of the streets it comes to.

use super::*;
use facts::LaneRun;
use ports::LanePlaces;

/// A camera over one place.
#[derive(Clone, Copy)]
pub(super) struct Camera {
    pub at: Vec2,
    pub now: f64,
}

const VIEW: Vec2 = Vec2 { x: 640.0, y: 360.0 };

impl CameraWay for Camera {
    fn now(&self) -> f64 {
        self.now
    }
    fn point_at(&self, _: f64) -> Vec2 {
        self.at
    }
    fn ends_at(&self) -> f64 {
        60.0
    }
    fn lets_a_car_drive(&self, _: Vec2, _: Vec2, _: f64, _: f64) -> bool {
        true
    }
    fn kept(&self) -> Box<dyn CameraWay> {
        Box::new(*self)
    }
}

/// The cars named, each given out when its moment has come.
struct Timetable(Vec2, Vec<PannedCar>);

impl PanOverTheCity for Timetable {
    fn plan(
        &mut self,
        _: CityNow<'_>,
        _: &dyn CameraWay,
        _: &dyn LanePlaces,
        _: f64,
        _: &mut Random,
    ) {
    }
    fn picture_at(&self, _: f64) -> Rect {
        Rect::at(self.0 - VIEW * 0.5, VIEW)
    }
    fn is_unseen(&self, at: Vec2, moment: f64) -> bool {
        !self.picture_at(moment).has_point(at)
    }
    fn next(&mut self, now: f64) -> Option<PannedCar> {
        let due = self.1.iter().position(|car| car.since <= now)?;
        Some(self.1.remove(due))
    }
}

/// A car that goes right in the lane of [`Street::in_a_lane`], from `along` at the moment `since`.
pub(super) fn car(street: &Street, along: f64, since: f64, speed: f64) -> PannedCar {
    let lanes = street.map.lattice().across();
    PannedCar {
        lane: LaneRun {
            vertical: false,
            corridor: 4,
            offset: CrowdLanes::road_lane(lanes, 1.0),
            direction: 1.0,
        },
        across: street.in_a_lane(true).y(),
        speed,
        along,
        since,
        enters: since,
        leaves: since + 5.0,
    }
}

impl Street {
    /// The shot's cars are seated over the middle of [`Street::in_a_lane`]'s block, each given how far left of it it is.
    pub(super) fn seats(&mut self, cars: &[PannedCar]) {
        let at = self.in_a_lane(true);
        self.camera = Some(Camera { at, now: 0.0 });
        self.focus = Some(at);
        let places = self.kit.places_of_cars();
        let timetable = Box::new(Timetable(at, cars.to_vec()));
        let way = Camera { at, now: 0.0 };
        self.keeper.seat_cars_for_the_shot(
            &mut around!(self),
            &way,
            timetable,
            &places,
            Random::new(1),
        );
    }
    fn at_the_moment(&mut self, now: f64) -> usize {
        self.camera.as_mut().expect("a shot").now = now;
        self.keeper.seat_the_shots_next_car(&mut around!(self));
        self.keeper.shot_cars.len()
    }
}

#[test]
fn a_car_of_the_shot_is_seated_while_its_picture_has_fewer_than_two() {
    let mut street = Street::new();
    let at = street.in_a_lane(true).x();
    let all = [210.0, -20.0, -250.0].map(|off| car(&street, at + off, 0.0, 130.0));
    street.seats(&all[..2]);
    assert_eq!(street.keeper.shot_cars.len(), 2);
    let mut street = Street::new();
    street.seats(&all);
    assert_eq!(street.keeper.shot_cars.len(), 2, "a third is one too many");
    // Two that are out of the picture before the third has been in it for long make room for it.
    let mut street = Street::new();
    let all = [(310.0, 180.0), (80.0, 180.0), (-200.0, 130.0)];
    let all = all.map(|(off, speed)| car(&street, at + off, 0.0, speed));
    street.seats(&all);
    assert_eq!(street.keeper.shot_cars.len(), 3);
}

#[test]
fn a_car_of_the_shot_comes_unseen_and_goes_unseen() {
    let mut street = Street::new();
    let at = street.in_a_lane(true).x();
    let mut comes = car(&street, at - 330.0, 1.0, 130.0);
    comes.leaves = 3.0;
    let shows = car(&street, at + 100.0, 2.0, 130.0);
    street.seats(&[comes, shows]);
    assert_eq!(street.at_the_moment(0.5), 0, "its moment has not come");
    // A step in which nobody hands the camera in takes nothing of the timetable.
    let camera = street.camera.take();
    street.keeper.seat_the_shots_next_car(&mut around!(street));
    street.camera = camera;
    assert_eq!(street.at_the_moment(1.0), 1);
    assert_eq!(street.at_the_moment(2.0), 1, "one would come from nowhere");
    let line = street.keeper.bodies.len() - 1;
    let far = Vec2::new(-tuning::OUT_OF_SIGHT * 2.0, 0.0);
    street.keeper.grounds.field.center_on(
        CityNow {
            map: &street.map,
            today: &street.today,
        },
        street.keeper.bodies[line].now().place - far,
    );
    assert_eq!(
        street.at_the_moment(3.0),
        1,
        "it is in the picture until then"
    );
    assert_eq!(street.at_the_moment(3.1), 0);
}

#[test]
fn a_car_of_the_shot_needs_room_in_its_lane() {
    let room = {
        let street = Street::new();
        street.keeper.shot_car_room()
    };
    for (gap, seated) in [(room - 2.0, 0), (room + 2.0, 1)] {
        let mut street = Street::new();
        let at = street.in_a_lane(true);
        street.stands(true, at, Vec2::RIGHT, 130.0);
        let least = street.keeper.car.least_gap(false);
        assert!(gap > least, "the lane's own gap would let it in");
        let car = car(&street, at.x() - gap, 0.0, 130.0);
        street.seats(&[car]);
        assert_eq!(street.keeper.shot_cars.len(), seated, "{gap} px behind");
        // One that is refused has drawn nothing: the next one has the seed it would have had.
        let drawn = street.keeper.shot_draws.as_ref().map(Random::state);
        let mut nobody = Street::new();
        nobody.seats(&[]);
        let undrawn = nobody.keeper.shot_draws.as_ref().map(Random::state);
        assert_eq!(drawn == undrawn, seated == 0);
    }
}

#[test]
fn a_hold_lets_a_car_of_the_shot_go_for_good() {
    let mut street = Street::new();
    let at = street.in_a_lane(true);
    let shots = car(&street, at.x() - 200.0, 0.0, 130.0);
    street.seats(&[shots]);
    street.stands(true, at, Vec2::RIGHT, 130.0);
    let area = Rect::at(at - VIEW, VIEW * 2.0);
    street.keeper.park_cars_in(&mut around!(street), area);
    assert_eq!(street.keeper.bodies.len(), 0);
    assert_eq!(street.keeper.parked.len(), 1, "the day's own comes again");
}

/// The camera sets out far from where the field lay: the streets round it get their people at once, and those it comes to
/// so many a step.
#[test]
fn the_streets_a_shot_comes_to_get_their_people() {
    let mut street = Street::new();
    let at = street.in_a_lane(false);
    let line = |number: usize| at + Vec2::new(4.0 * number as f64, 0.0);
    for number in 0..40 {
        street.stands(false, line(number), Vec2::RIGHT, 60.0);
    }
    let from = street.city().world_size() * 0.5;
    street.focus = Some(from);
    street
        .keeper
        .seat_walkers_for_the_shot(&mut around!(street), Random::new(1));
    assert!(street.keeper.grounds.field.center().distance_to(from) < 1.0);
    street.focus = Some(from + Vec2::new(700.0, 0.0));
    let places = |street: &Street| -> Vec<Vec2> {
        street
            .keeper
            .bodies
            .iter()
            .map(|body| body.now().place)
            .collect()
    };
    let mut most = 0;
    for _ in 0..4 {
        let before = places(&street);
        street.goes_on(1);
        let after = places(&street);
        let moved = before
            .iter()
            .zip(&after)
            .filter(|(one, two)| one.distance_to(**two) > 20.0);
        most = most.max(moved.count() + after.len() - before.len());
    }
    assert_eq!(most, Keeper::WALKER_SEATS_PER_TICK);
}

#[test]
fn of_the_walkers_over_the_days_number_the_farthest_go() {
    let mut street = Street::new();
    let at = street.in_a_lane(false);
    street.stands(false, at, Vec2::RIGHT, 60.0);
    street.keeper.streets_coming_in = Some(StreetsComingIn::new(1, Random::new(1)));
    street.keeper.day_walkers = 2;
    let city = CityNow {
        map: &street.map,
        today: &street.today,
    };
    street.keeper.grounds.field.center_on(city, at);
    // One in the middle of each of the three blocks before.
    let up = street.map.lattice().up();
    let block = |number: i64| (up.middle_px(number) + up.middle_px(number + 1)) * 0.5;
    let blocks = [1, 0, 2].map(block);
    for x in blocks {
        street.stands(false, Vec2::new(x, at.y()), Vec2::RIGHT, 60.0);
    }
    street
        .keeper
        .let_go_of_the_shot_walkers(&mut around!(street));
    let left: Vec<f64> = street
        .keeper
        .bodies
        .iter()
        .map(|body| body.now().place.x())
        .collect();
    assert_eq!(left, [at.x(), blocks[2]]);
}

#[test]
fn the_walkers_of_a_cut_are_put_on_the_streets_of_both_ways_in_turn() {
    let mut street = Street::new();
    let at = street.in_a_lane(false);
    for _ in 0..4 {
        street.stands(false, at, Vec2::RIGHT, 60.0);
    }
    street.keeper.place_the_walkers_anew(&mut around!(street));
    let ways: Vec<bool> = street
        .keeper
        .bodies
        .iter()
        .map(|body| body.now().runs_up)
        .collect();
    assert_eq!(ways.iter().filter(|up| **up).count(), 2, "{ways:?}");
}

/// A car taken off and let in again at once leaves the list as it was, and the look for a gap is begun anew all the same.
#[test]
fn a_gap_is_looked_for_anew_once_a_car_is_gone() {
    let mut street = Street::new();
    let across = street.map.lattice().across();
    let junction = Cell::new(4, 4);
    let over = ports::WalkOver {
        who: WalkerId(9),
        junction,
        road: 4,
        road_runs_up: false,
        line: street.map.lattice().up().middle_px(4) - 60.0,
        place: Vec2::new(
            street.map.lattice().up().middle_px(4) - 60.0,
            across.middle_px(4) - across.road_px() * 0.5 - 4.0,
        ),
        going: Vec2::DOWN,
        pace: 60.0,
        goes: 60.0,
        has_waited: 0.0,
    };
    let mut car = street.car(0, over.line - 90.0);
    car.now.place.y = street.in_a_lane(true).y;
    car.now.speed = 150.0;
    car.now.cruise = 150.0;
    car.now.corridor = 4;
    street.push(car.clone());
    let finds = |street: &mut Street| {
        street.keeper.index_the_queues();
        let road = &mut street.keeper.grounds.road;
        road.has_a_gap(&over, &street.lights, &street.moves.road)
    };
    assert!(finds(&mut street), "no car comes to the junction");
    car.now.junction_ahead = Some((junction, 20.0));
    street.keeper.bodies = vec![Box::new(car.clone())];
    assert!(finds(&mut street), "who comes is gathered every third step");
    street
        .keeper
        .take_off_the_street(&mut around!(street), CrowdId::Car(CarId(0)));
    street.push(car);
    assert!(!finds(&mut street));
}
