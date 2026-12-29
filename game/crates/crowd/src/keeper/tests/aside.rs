//! Who is taken off the street and who is let in again: a day's start without cars, the holds on new cars, the ground
//! that is wanted, and the walker an event takes.

use super::spy::{Log, said};
use super::*;
use facts::{AuthoredScene, LaidLessonWalk, Stretch, TutorialRoute, WorldMap};
use ports::{HeldGround, InLine};
use rows::tutorial_lessons::Lesson;

/// A lesson's walk down one street from her door, its crossing on that street's upper or left sidewalk.
fn lesson(map: &CityMap) -> TutorialRoute {
    let street = |x, y, runs_up| StreetId {
        junction: Cell::new(x, y),
        runs_up,
    };
    let walk = LaidLessonWalk {
        doorstep_street: street(1, 2, false),
        junctions: vec![Cell::new(2, 2), Cell::new(2, 3)],
        lesson_streets: vec![street(2, 2, true)],
        lessons: [(Lesson::CrossingWithCars, 0)].into_iter().collect(),
        sides: vec![0],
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
    TutorialRoute::laid(walk, map)
}

fn cars(street: &Street) -> usize {
    let bodies = street.keeper.bodies.iter().map(|body| body.now().id);
    bodies.filter(|id| matches!(id, CrowdId::Car(_))).count()
}

/// With a title in front of the day the cars are held from her first step, without one from the start; and they are let
/// in once she is past the street of the second crossing. Every other day takes the start away.
#[test]
fn the_first_day_holds_the_cars_until_she_is_past_the_crossing() {
    for holds_now in [false, true] {
        let mut street = Street::new();
        let route = lesson(&street.map);
        street
            .keeper
            .use_car_free_start(Some(&route), &street.map, holds_now);
        assert_eq!(street.keeper.grounds.road.holds_every_entry(), holds_now);
        // A car nobody sees: the field looks at the city's corner.
        let car = street.car(0, 3000.0);
        street.push(car);
        let on_the_route = {
            let lattice = street.map.lattice();
            let tiles = facts::Segment::new(lattice, Cell::new(2, 2), false).run_rect();
            lattice.grid().rect_of(tiles).center()
        };
        let her = HerNow::standing(on_the_route, Vec2::DOWN);
        street.step_of(Some(&her), 0.1);
        assert!(
            street.keeper.grounds.road.holds_every_entry(),
            "{holds_now}"
        );
        // A day that holds them from the start makes its crowd under the hold, which takes them aside itself.
        let driving = usize::from(holds_now);
        assert_eq!(
            cars(&street),
            driving,
            "a car nobody sees is taken aside as the hold begins"
        );
        let past = route.ground_where_the_cars_come_in()[0];
        let past = street.map.lattice().grid().rect_of(past).center();
        street.step_of(Some(&HerNow::standing(past, Vec2::DOWN)), 0.1);
        assert!(!street.keeper.grounds.road.holds_every_entry());
        assert_eq!(cars(&street), 1, "and comes in again");
        street.keeper.use_car_free_start(None, &street.map, true);
        street.step_of(Some(&her), 0.1);
        assert!(!street.keeper.grounds.road.holds_every_entry());
    }
}

/// A cut-out stretch of the city is the field, every plan ends with it, and nobody is taken from it.
#[test]
fn a_stretch_is_the_field_and_ends_every_plan() {
    let lattice = bare_streets().0;
    let mut draft = Street::draft_of_the_streets();
    let across = lattice.across();
    let street = CellRect::at(
        Cell::new(0, across.start_of(4) as i32),
        Cell::new(40, across.width() as i32),
    );
    let mut tiles = OrderedMap::new();
    for tile in street.cells() {
        tiles.insert(tile, draft.so_far().tile_at(tile));
    }
    draft.lay_a_scene(AuthoredScene {
        stretch: Some(Stretch {
            tiles,
            ..Stretch::default()
        }),
        ..AuthoredScene::default()
    });
    let mut street = Street::on(lattice, draft.finish());
    let at = Vec2::new(500.0, street.map.lattice().across().middle_px(4));
    let spy = street.spy(CrowdId::Walker(WalkerId(0)), at, Vec2::DOWN);
    let log = street.add(spy);
    let city = CityNow {
        map: &street.map,
        today: &street.today,
    };
    street.keeper.use_stretch(city);
    assert!(street.keeper.grounds.field.has_stretch());
    assert_eq!(said(&log, "end_the_plan"), ["end_the_plan"]);
}

/// The cars at the places given, in a field that looks far to the west of them or among them.
fn cars_at(places: &[Vec2], looks_at: Vec2) -> (Street, Vec<Log>) {
    let mut street = Street::new();
    street.keeper.grounds.field.center_on(
        CityNow {
            map: &street.map,
            today: &street.today,
        },
        looks_at,
    );
    let logs = places
        .iter()
        .enumerate()
        .map(|(number, &at)| {
            let mut car = street.spy(CrowdId::Car(CarId(number as u32)), at, Vec2::RIGHT);
            car.body.now.nose = 100.0;
            street.add(car)
        })
        .collect();
    (street, logs)
}

fn ids(street: &Street) -> Vec<u32> {
    let bodies = street.keeper.bodies.iter();
    bodies
        .filter_map(|body| match body.now().id {
            CrowdId::Car(CarId(number)) => Some(number),
            CrowdId::Walker(_) => None,
        })
        .collect()
}

/// A hold on a patch takes aside the cars on it that nobody sees, at once and whenever one comes onto it, a car seen by
/// its nose included; the rest drive on.
#[test]
fn a_patchs_hold_takes_the_unseen_cars_on_it() {
    let far = Vec2::new(3000.0, 1000.0);
    // Out of sight of the middle of the field by a car's nose and a px, and within it by a px.
    let edge = tuning::OUT_OF_SIGHT + 100.0;
    let looks_at = Vec2::new(1000.0, 1000.0);
    let places = [
        looks_at + Vec2::new(edge + 1.0, 0.0),
        looks_at + Vec2::new(edge - 1.0, 0.0),
        far,
    ];
    let (mut street, _) = cars_at(&places, looks_at);
    let patch = HeldGround {
        area: Rect::at(Vec2::new(0.0, 900.0), Vec2::new(2500.0, 200.0)),
        drive: 0.0,
    };
    street
        .keeper
        .hold_new_cars(&mut around!(street), Some(patch));
    assert_eq!(ids(&street), [1, 2], "one is seen, one is not on the patch");
    assert!(street.keeper.grounds.road.holds_the_entry_at(places[0]));
    assert!(!street.keeper.grounds.road.holds_the_entry_at(far));
    let on_it = street.spy(
        CrowdId::Car(CarId(7)),
        Vec2::new(2400.0, 1000.0),
        Vec2::RIGHT,
    );
    street.add(on_it);
    street.step_of(None, 0.1);
    assert_eq!(ids(&street), [1, 2]);
    assert_eq!(street.keeper.parked.len(), 2);
}

/// A patch that is let go lets those aside in again, at once and not anew with each time it is said; the whole city's hold
/// stays.
#[test]
fn a_patch_is_let_go_once_and_the_whole_hold_is_not() {
    let looks_at = Vec2::new(1000.0, 1000.0);
    let far = Vec2::new(2400.0, 1000.0);
    let patch = HeldGround {
        area: Rect::at(Vec2::new(0.0, 900.0), Vec2::new(2500.0, 200.0)),
        drive: 0.0,
    };
    for (on, comes_in) in [(Some(patch), 2), (None, 0)] {
        let (mut street, _) = cars_at(&[far, far], looks_at);
        street.keeper.hold_new_cars(&mut around!(street), on);
        assert_eq!(street.keeper.parked.len(), 2);
        for _ in 0..4 {
            street.keeper.let_new_cars_in();
            let delta = Keeper::LET_IN_OVER / 4.0 + 0.01;
            street.keeper.let_the_parked_in(&mut around!(street), delta);
        }
        assert_eq!(street.keeper.bodies.len(), comes_in, "{on:?}");
    }
}

/// Under the whole city's hold a car that wants to leave its edge and is held off the street goes aside at once.
#[test]
fn under_the_whole_hold_the_held_back_go_aside() {
    let looks_at = Vec2::new(1000.0, 1000.0);
    let (mut street, _) = cars_at(&[looks_at, looks_at + Vec2::new(200.0, 0.0)], looks_at);
    street.keeper.hold_new_cars(&mut around!(street), None);
    assert_eq!(ids(&street), [0, 1], "both are seen");
    let mut back = street.spy(CrowdId::Car(CarId(2)), looks_at, Vec2::RIGHT);
    back.body.now.is_held_back = true;
    street.add(back);
    street.step_of(None, 0.1);
    assert_eq!(ids(&street), [0, 1]);
    assert_eq!(street.keeper.parked.len(), 1);
}

/// The first aside comes in at once, whatever the clock had left; the rest after it, spread over the seconds cars are
/// let in over, to the very moment; and one alone waits all of them.
#[test]
fn the_cars_taken_aside_come_in_over_so_many_seconds() {
    let everywhere = Rect::at(Vec2::ZERO, Vec2::new(9000.0, 9000.0));
    let looks_at = Vec2::new(1000.0, 1000.0);
    let (mut street, logs) = cars_at(&[looks_at; 3], looks_at);
    let let_in = |street: &mut Street, delta: f64| {
        street.keeper.let_the_parked_in(&mut around!(street), delta);
        street.keeper.bodies.len()
    };
    street.keeper.park_cars_in(&mut around!(street), everywhere);
    street.keeper.let_cars_in();
    let gap = Keeper::LET_IN_OVER / 3.0;
    assert_eq!(let_in(&mut street, 0.0), 1);
    assert_eq!(said(&logs[0], "comes_in_again"), ["comes_in_again"]);
    assert_eq!(let_in(&mut street, gap), 2, "to the moment");
    // Held and let in anew, the first is in at once again.
    street.keeper.park_cars_in(&mut around!(street), everywhere);
    street.keeper.let_cars_in();
    assert_eq!(let_in(&mut street, 0.001), 1);
    // One alone that is taken aside while the cars are coming in waits out the whole of it.
    let (mut street, _) = cars_at(&[looks_at], looks_at);
    street.keeper.park_cars_in(&mut around!(street), everywhere);
    street.keeper.let_cars_in();
    assert_eq!(let_in(&mut street, 0.001), 1);
    street.keeper.park_cars_in(&mut around!(street), everywhere);
    assert_eq!(let_in(&mut street, Keeper::LET_IN_OVER - 0.1), 0);
    assert_eq!(let_in(&mut street, 0.2), 1);
    // With nobody aside as they are let in, one aside later is not kept out for good.
    let (mut street, _) = cars_at(&[looks_at, looks_at], looks_at);
    street.keeper.let_cars_in();
    street.keeper.park_cars_in(&mut around!(street), everywhere);
    assert_eq!(let_in(&mut street, 0.001), 1);
    assert_eq!(let_in(&mut street, Keeper::LET_IN_OVER + 0.1), 2);
}

/// A day begins with its cars, whatever the day before held: with no start of its own, and with one that holds them only at
/// her first step.
#[test]
fn a_days_start_lifts_the_hold_of_the_day_before() {
    for (is_a_patch, has_a_title) in [(false, false), (false, true), (true, false), (true, true)] {
        let mut street = Street::new();
        let patch = HeldGround {
            area: Rect::at(Vec2::ZERO, Vec2::new(500.0, 500.0)),
            drive: 0.0,
        };
        let on = is_a_patch.then_some(patch);
        street.keeper.hold_new_cars(&mut around!(street), on);
        let somewhere = Vec2::new(100.0, 100.0);
        let holds = |street: &Street| {
            let road = &street.keeper.grounds.road;
            road.holds_every_entry() || road.holds_the_entry_at(somewhere)
        };
        assert!(holds(&street), "the case needs it held");
        let route = has_a_title.then(|| lesson(&street.map));
        street
            .keeper
            .use_car_free_start(route.as_ref(), &street.map, false);
        assert!(!holds(&street), "a title in front: {has_a_title}");
        assert!(!street.keeper.is_a_patch_held);
    }
}

/// The cars with anything of them on the tiles named are told to leave, and nobody on foot.
#[test]
fn the_cars_on_wanted_ground_are_told_to_leave() {
    let mut street = Street::new();
    let at = Vec2::new(1000.0, 1000.0);
    let mut car = street.spy(CrowdId::Car(CarId(0)), at, Vec2::RIGHT);
    car.body.now.nose = 60.0;
    let car = street.add(car);
    let walker = street.spy(CrowdId::Walker(WalkerId(0)), at, Vec2::RIGHT);
    let walker = street.add(walker);
    let grid = street.city().grid().clone();
    let under = street.keeper.bodies[0]
        .shape()
        .tiles_under(&grid, at, Vec2::RIGHT);
    assert!(under.len() > 1, "it lies on more than one tile");
    let elsewhere = [Cell::new(0, 0)];
    let last = &under[under.len() - 1..];
    for (tiles, leaves) in [(&elsewhere[..], 0), (&[], 0), (&under[..1], 1), (last, 1)] {
        car.borrow_mut().clear();
        street.keeper.recycle_cars_on(&mut around!(street), tiles);
        assert_eq!(said(&car, "leave_if_unseen").len(), leaves, "{tiles:?}");
        assert_eq!(said(&walker, "leave_if_unseen").len(), 0);
    }
}

#[test]
fn an_event_may_take_a_walker_from_the_street_only_and_one_who_is_free() {
    let mut street = Street::new();
    let at = street.spot(TileType::Sidewalk, 1000.0);
    let city_tile = |street: &Street, at: Vec2| street.city().tile_type_at_world(at);
    assert_eq!(city_tile(&street, at), TileType::Sidewalk);
    let building = Vec2::new(
        at.x() + 400.0,
        street.map.lattice().across().middle_px(3) + 250.0,
    );
    assert_eq!(city_tile(&street, building), TileType::Building);
    let mut held = street.spy(CrowdId::Walker(WalkerId(0)), at, Vec2::DOWN);
    held.body.now.is_held_at_a_hut = true;
    street.add(held);
    let inside = street.spy(CrowdId::Walker(WalkerId(1)), building, Vec2::DOWN);
    street.add(inside);
    let mut free = street.spy(
        CrowdId::Walker(WalkerId(2)),
        at + Vec2::new(0.0, 8.0),
        Vec2::DOWN,
    );
    free.body.seen.coat = Color::new(0.25, 0.5, 0.75);
    free.picture = Some(Rect::at(at - Vec2::new(5.0, 5.0), Vec2::new(10.0, 30.0)));
    let log = street.add(free);
    let car = street.spy(CrowdId::Car(CarId(0)), at, Vec2::DOWN);
    street.add(car);
    let city = CityNow {
        map: &street.map,
        today: &street.today,
    };
    let near = |reach: f64| street.keeper.walker_still_near(city, at, reach);
    assert_eq!(near(40.0).map(|found| found.0), Some(WalkerId(2)));
    assert_eq!(
        near(8.0).map(|found| found.0),
        Some(WalkerId(2)),
        "at the reach"
    );
    assert_eq!(near(7.9), None);
    // One to choose is whole in her view.
    let seen = |inside: Rect| street.keeper.walker_near(city, at, 40.0, inside);
    let whole = Rect::at(at - Vec2::new(5.0, 5.0), Vec2::new(10.0, 30.0));
    assert_eq!(seen(whole).map(|found| found.0), Some(WalkerId(2)));
    let cut = Rect::at(at - Vec2::new(5.0, 5.0), Vec2::new(10.0, 29.0));
    assert_eq!(seen(cut), None);
    for number in [0, 1, 3] {
        let got = street
            .keeper
            .give_up_the_walker(city, WalkerId(number), &mut street.huts);
        assert_eq!(got, None, "{number}");
    }
    street.huts.huts = vec![GateId(0), GateId(1)];
    street.huts.join(GateId(1), InLine::Walker(WalkerId(2)));
    let got = street
        .keeper
        .give_up_the_walker(city, WalkerId(2), &mut street.huts);
    assert_eq!(
        got,
        Some((at + Vec2::new(0.0, 8.0), Color::new(0.25, 0.5, 0.75)))
    );
    assert_eq!(
        street.huts.place_of(GateId(1), InLine::Walker(WalkerId(2))),
        None
    );
    assert_eq!(said(&log, "given_up"), [""; 0]);
}

/// A walker on a crosswalk may be chosen as one on a sidewalk may; on a cut-out stretch nobody is taken.
#[test]
fn a_walker_on_a_crosswalk_may_be_chosen() {
    let (lattice, map) = streets_of(&CitySizes::of_the_game(), true);
    let mut street = Street::on(lattice, map);
    let at = street.spot(
        TileType::Crossing,
        street.map.lattice().across().start_px(3) + 16.0,
    );
    let spy = street.spy(CrowdId::Walker(WalkerId(0)), at, Vec2::DOWN);
    street.add(spy);
    let city = CityNow {
        map: &street.map,
        today: &street.today,
    };
    let everywhere = Rect::at(at - Vec2::new(50.0, 50.0), Vec2::new(100.0, 100.0));
    assert!(
        street
            .keeper
            .walker_near(city, at, 40.0, everywhere)
            .is_some()
    );
}

/// Whoever is drawn is drawn in the list's order.
#[test]
fn the_pictures_stand_in_the_order_of_the_bodies() {
    let mut street = Street::new();
    for number in 0..3 {
        let walker = street.walker(number, Vec2::new(100.0, 100.0));
        street.push(walker);
    }
    let shown: Vec<CrowdId> = street.keeper.seen().iter().map(|seen| seen.id).collect();
    let there: Vec<CrowdId> = street.keeper.bodies().iter().map(|now| now.id).collect();
    assert_eq!(shown, there);
    assert_eq!(there.len(), 3);
}

/// An opening shot's walker who is let go gives back what he holds, his place at a curb with it, as he goes.
#[test]
fn a_shot_walker_let_go_leaves_the_street_as_one_recycled_does() {
    let mut street = Street::new();
    let at = Vec2::new(3000.0, 1000.0);
    let spy = street.spy(CrowdId::Walker(WalkerId(0)), at, Vec2::DOWN);
    let log = street.add(spy);
    street.keeper.streets_coming_in = Some(StreetsComingIn::new(0, Random::new(1)));
    street
        .keeper
        .let_go_of_the_shot_walkers(&mut around!(street));
    assert_eq!(street.keeper.bodies.len(), 0);
    assert_eq!(said(&log, "off_the_street"), ["off_the_street"]);
}

/// The cars aside come in by the length of each step.
#[test]
fn the_parked_cars_come_in_by_the_steps_length() {
    let looks_at = Vec2::new(1000.0, 1000.0);
    let (mut street, _) = cars_at(&[looks_at; 3], looks_at);
    let everywhere = Rect::at(Vec2::ZERO, Vec2::new(9000.0, 9000.0));
    street.keeper.park_cars_in(&mut around!(street), everywhere);
    street.keeper.let_cars_in();
    let gap = Keeper::LET_IN_OVER / 3.0;
    let mut waited = 0.0;
    street.step_of(None, 0.1);
    while waited + 0.2 < gap {
        street.step_of(None, 0.1);
        waited += 0.1;
    }
    assert_eq!(cars(&street), 1);
    for _ in 0..3 {
        street.step_of(None, 0.1);
    }
    assert_eq!(cars(&street), 2);
}
