//! The cars brought to the crosswalk she learns to look for them at (`Crowd.wait_with_a_car_at()` and `_bring_a_car()`):
//! real cars on bare streets, since a car is put down as the crowd puts down any, and drawn bodies where the lane has to
//! be taken.

use super::*;
use base::Cell;
use facts::LaidLessonWalk;
use rows::tutorial_lessons::Lesson;

/// The crosswalk at the near end of the street that runs east from junction (3, 3): its cars come from the east.
const JUNCTION: Cell = Cell::new(3, 3);
const STREET: StreetId = StreetId {
    junction: JUNCTION,
    runs_up: false,
};

impl Street {
    /// So many cars on far streets, all held aside, with the field round `her`.
    fn with_held_cars(held: usize, her: Vec2) -> Self {
        let mut street = Street::new();
        let city = CityNow {
            map: &street.map,
            today: &street.today,
        };
        street.keeper.grounds.field.center_on(city, her);
        let lattice = street.map.lattice().clone();
        for number in 0..held {
            let line = CrowdLanes::lane_center(
                lattice.across(),
                1,
                CrowdLanes::road_lane(lattice.across(), 1.0),
            );
            let along = lattice.up().middle_px(1 + number as i64);
            street.stands(true, Vec2::new(along, line), Vec2::RIGHT, 150.0);
        }
        street.keeper.hold_new_cars(&mut around!(street), None);
        assert_eq!(street.keeper.parked.len(), held, "nobody sees them");
        street
    }

    fn waits(&mut self) {
        self.keeper
            .wait_with_a_car_at(&mut around!(self), STREET, JUNCTION);
    }

    fn brings(&mut self, delta: f64) {
        self.keeper.let_the_parked_in(&mut around!(self), delta);
    }

    /// The cars on the streets that are not drawn ones of this file.
    fn cars_there(&self) -> Vec<LaneBodyNow> {
        let cars = self.keeper.bodies.iter().map(|body| body.now());
        cars.filter(|now| matches!(now.id, CrowdId::Car(_)) && now.speed > 0.0)
            .cloned()
            .collect()
    }

    /// The lane cars drive in to that crosswalk, and the crosswalk's place along the street.
    fn way(&self) -> (LaneKey, f64) {
        let lattice = self.map.lattice();
        let segment = Segment::new(lattice, JUNCTION, true);
        let way = CarsComingBy::new(lattice, &segment, JUNCTION).expect("a road has both ways");
        let crosswalk = lattice.grid().rect_of(segment.tile_rect()).position.x();
        (LaneKey::of(way.lane()), crosswalk)
    }

    /// A drawn car in `lane`, at `place`, `along` it.
    fn drawn(&mut self, number: u32, lane: LaneKey, place: Vec2, along: f64) {
        let mut car = self.body(CrowdId::Car(CarId(number)), place, Vec2::LEFT);
        car.now.lane = lane;
        car.now.along = along;
        self.push(car);
    }
}

/// Far beside the street, so that a car is put down at the line of the crosswalk.
fn beside() -> Vec2 {
    let lattice = bare_streets().0;
    Vec2::new(
        lattice.up().middle_px(3) + 100.0,
        lattice.across().middle_px(3) + 650.0,
    )
}

/// On the street's middle, past the crosswalk, where the car's place has to be far back to be out of her sight.
fn on_the_street() -> Vec2 {
    let lattice = bare_streets().0;
    Vec2::new(
        lattice.up().middle_px(3) - 300.0,
        lattice.across().middle_px(3),
    )
}

#[test]
fn a_parked_car_goes_for_one_put_down_on_its_way_out_of_her_sight() {
    let mut street = Street::with_held_cars(3, on_the_street());
    let (lane, crosswalk) = street.way();
    street.brings(0.1);
    assert!(street.cars_there().is_empty(), "nobody asked for one yet");
    street.waits();
    street.brings(0.1);
    let cars = street.cars_there();
    assert_eq!(cars.len(), 1);
    let car = &cars[0];
    assert_eq!(car.id, CrowdId::Car(CarId(3)), "the next number");
    assert_eq!(street.keeper.parked.len(), 2, "one of the day's own");
    assert_eq!(car.lane, lane);
    assert_eq!(car.speed, tuning::CAR_SPEED.x(), "the slowest, to be seen");
    let sight = tuning::OUT_OF_SIGHT + street.keeper.car.half_length(false);
    let off = car.place.distance_to(on_the_street());
    assert!(off > sight && off < sight + 2.0, "just out of sight: {off}");
    assert!(car.place.x() > crosswalk);
    assert_eq!(car.has_stood, f64::INFINITY, "the curb lets it go at once");
    // The last parked one went for it.
    let left: Vec<CrowdId> = street.keeper.parked.iter().map(|b| b.now().id).collect();
    assert_eq!(left, [CrowdId::Car(CarId(0)), CrowdId::Car(CarId(1))]);
}

#[test]
fn it_stands_before_the_crosswalk_until_the_cars_are_sent() {
    let mut street = Street::with_held_cars(2, beside());
    street.waits();
    street.brings(0.1);
    let line = street.keeper.bodies.len() - 1;
    street.keeper.sort_by_kind();
    let stands = |street: &mut Street| {
        street.keeper.give_way_at_junctions(&mut around!(street));
        street.now(line).junction_hold < f64::INFINITY
    };
    assert!(stands(&mut street), "its junction is free, and it waits");
    street.keeper.send_cars_by(true);
    assert!(!stands(&mut street));
}

/// One at a time: none while a car of that lane is in the field before the crosswalk, whoever it is.
#[test]
fn one_more_comes_only_once_none_is_on_its_way() {
    let her = beside();
    let (lane, crosswalk) = Street::new().way();
    let inside = |street: &Street, at: f64| {
        let line = CrowdLanes::lane_center(street.map.lattice().across(), 3, 0);
        Vec2::new(at, line)
    };
    for (what, its_lane, off, is_walker, keeps_it_away) in [
        ("in the lane, before it", lane, 200.0, false, true),
        ("past the crosswalk", lane, -200.0, false, false),
        ("outside the field", lane, 3000.0, false, false),
        ("in another lane", LaneKey(lane.0 + 1), 200.0, false, false),
        ("somebody on foot", lane, 200.0, true, false),
    ] {
        let mut street = Street::with_held_cars(2, her);
        let at = inside(&street, crosswalk + off);
        if is_walker {
            let mut walker = street.walker(0, at);
            walker.now.lane = its_lane;
            street.push(walker);
        } else {
            // Far along the lane, so that it takes no room where one is put down.
            street.drawn(9, its_lane, at, 1.0e6);
        }
        street.waits();
        street.brings(0.1);
        assert_eq!(street.keeper.parked.len() == 2, keeps_it_away, "{what}");
    }
}

#[test]
fn none_comes_past_the_last_or_once_the_cars_are_let_in_or_without_one_parked() {
    let mut street = Street::with_held_cars(2, beside());
    street.waits();
    street.keeper.send_cars_by(false);
    street.brings(0.1);
    assert!(street.cars_there().is_empty(), "the last has been sent");

    street.waits();
    street.keeper.let_cars_in();
    street.keeper.grounds.road.hold_entries(None);
    street.brings(0.0);
    assert!(street.cars_there().is_empty(), "no crosswalk any more");

    // She turns back from over it straight to the curb: it is the same crosswalk, and nobody says so again.
    let mut street = Street::with_held_cars(2, beside());
    street.waits();
    street.keeper.send_cars_by(false);
    street.keeper.send_cars_by(true);
    street.brings(0.1);
    assert_eq!(street.cars_there().len(), 1);

    let mut street = Street::with_held_cars(0, beside());
    street.waits();
    street.brings(0.1);
    assert!(street.cars_there().is_empty());
    assert_eq!(street.keeper.next_car, 0);

    let mut street = Street::with_held_cars(2, beside());
    street.waits();
    street.keeper.clear(&mut around!(street));
    assert!(street.keeper.brought_cars.wanted().is_none());
}

/// A car in the room a car put down takes: none is put down, no number is used up, and no other look is made for a
/// quarter of a second.
#[test]
fn where_there_is_no_room_the_place_is_looked_for_a_quarter_second_later() {
    let mut street = Street::with_held_cars(2, beside());
    street.waits();
    street.brings(0.1);
    let car = street.cars_there()[0].clone();
    let mut street = Street::with_held_cars(2, beside());
    let room = street.keeper.shot_car_room();
    let far = Vec2::new(car.place.x() + 3000.0, car.place.y());
    street.drawn(9, car.lane, far, car.along + room - 1.0);
    street.waits();
    street.brings(0.1);
    assert_eq!(street.keeper.parked.len(), 2);
    assert_eq!(street.keeper.next_car, 2);
    street
        .keeper
        .take_off_the_street(&mut around!(street), CrowdId::Car(CarId(9)));
    street.brings(0.125);
    assert_eq!(street.keeper.parked.len(), 2, "too soon");
    street.brings(0.125);
    assert_eq!(street.keeper.parked.len(), 1);
}

#[test]
fn the_waiting_car_taken_off_the_street_is_followed_by_another_that_waits() {
    let mut street = Street::with_held_cars(2, beside());
    street.waits();
    street.brings(0.1);
    let first = street.cars_there()[0].clone();
    let round_it = Rect::at(first.place - Vec2::ONE, Vec2::ONE * 2.0);
    street.keeper.park_cars_in(&mut around!(street), round_it);
    assert!(!street.keeper.brought_cars.holds_back(CarId(2)));
    street.brings(0.1);
    let next = street.cars_there()[0].id;
    assert_eq!(next, CrowdId::Car(CarId(3)));
    assert!(street.keeper.brought_cars.holds_back(CarId(3)));
}

/// Her first step on the street before the crossing holds the cars, and in the same step one is put down to wait.
#[test]
fn the_first_day_brings_a_car_as_she_comes_onto_the_street_before_the_crossing() {
    let mut street = Street::new();
    let walk = LaidLessonWalk {
        doorstep_street: StreetId {
            junction: Cell::new(3, 2),
            runs_up: false,
        },
        junctions: vec![Cell::new(4, 2), Cell::new(4, 3), JUNCTION],
        lesson_streets: vec![
            StreetId {
                junction: Cell::new(4, 2),
                runs_up: true,
            },
            STREET,
        ],
        lessons: [(Lesson::CrossingWithCars, 1)].into_iter().collect(),
        sides: vec![0, 0],
        also_open: Vec::new(),
        left_open: Vec::new(),
        park_block: Cell::new(5, 5),
        park_rect: CellRect::default(),
        park_street: None,
        remembered_park: CellRect::default(),
        units: Vec::new(),
        slots: Vec::new(),
        bend: None,
        side_street_mouths: Vec::new(),
        alley_mouths: Vec::new(),
        named_mouths: OrderedMap::new(),
        kept_ground: Default::default(),
        shut_across: Default::default(),
        roads_out: Default::default(),
    };
    let route = TutorialRoute::laid(walk, &street.map);
    street
        .keeper
        .use_car_free_start(Some(&route), &street.map, false);
    let lattice = street.map.lattice().clone();
    let before = Segment::new(&lattice, Cell::new(4, 2), false);
    let ground = lattice.grid().rect_of(before.tile_rect());
    // The far third of the street before, from which none is seen yet.
    let her = Vec2::new(ground.center().x(), ground.position.y() + 16.0);
    let city = CityNow {
        map: &street.map,
        today: &street.today,
    };
    street.keeper.grounds.field.center_on(city, her);
    let line = CrowdLanes::lane_center(
        lattice.across(),
        1,
        CrowdLanes::road_lane(lattice.across(), 1.0),
    );
    street.stands(
        true,
        Vec2::new(lattice.up().middle_px(1), line),
        Vec2::RIGHT,
        150.0,
    );
    let her = HerNow::standing(her, Vec2::DOWN);
    street
        .keeper
        .advance_the_world(&mut around!(street), Some(&her), 0.1);
    assert!(street.keeper.grounds.road.holds_every_entry());
    assert!(street.keeper.brought_cars.holds_back(CarId(1)));
    assert!(street.keeper.parked.is_empty());
}

/// A car brought by has its turn the moment its junction is free; a walker, who waits for no turn, is told nothing.
#[test]
fn a_car_said_to_have_stood_its_time_has_its_turn_at_once() {
    let mut street = Street::new();
    let at = street.in_a_lane(true);
    let city = CityNow {
        map: &street.map,
        today: &street.today,
    };
    street.keeper.grounds.field.center_on(city, at);
    let car = street.stands(true, at, Vec2::RIGHT, 150.0);
    let at = street.in_a_lane(false);
    let walker = street.stands(false, at, Vec2::RIGHT, tuning::PEDESTRIAN_SPEED.x());
    for line in [car, walker] {
        street.keeper.bodies[line].be_told_of_the_junction(true, false);
        assert!(!street.now(line).has_its_turn);
        street.keeper.bodies[line].has_stood_its_time_already();
    }
    assert!(street.now(car).has_its_turn);
    // Its own step keeps it at that junction: the time is not begun anew there.
    street.keeper.step_the_bodies(&mut around!(street), 0.1);
    assert_eq!(street.now(car).has_stood, f64::INFINITY);
    assert!(!street.now(walker).has_its_turn);
    assert_eq!(street.now(walker).has_stood, 0.0);
}
