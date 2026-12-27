use super::*;
use crate::Event;
use crate::that_drive_or_leave::testing::{MAIN, STEP, Town, car, vehicle};
use base::OrderedMap;
use ports::{EventWord, LiveEvent};
use rows::RouteSpec;
use rows::route_spec::Kind;

fn half_long(kind: &str) -> f64 {
    VehicleFootprint::of(kind).half_length(false)
}
/// A car in the middle of a block that has set off, with her far away.
fn driving(town: &mut Town) -> Event {
    town.put_her(town.past(1, 2000.0));
    let mut event = town.event(&car(|_| {}), &[town.past(1, 60.0), town.past(1, 1900.0)]);
    town.steps(&mut event, 60);
    assert!(event.now().velocity.x() > 59.0);
    event
}
/// Where she stands `gap` px before its body, on its lane's line.
fn before(event: &Event, gap: f64) -> Vec2 {
    let nose = half_long("police_car") + tuning::PLAYER_BODY_RADIUS + gap;
    event.now().place + Vec2::new(nose, 0.0)
}

#[test]
fn it_never_drives_into_her_and_strikes_her_on_the_road_alone() {
    let mut town = Town::new();
    let mut event = driving(&mut town);
    town.put_her(before(&event, 12.0));
    let (mut has_struck, touch) = (
        false,
        VehicleTouch::new(&VehicleFootprint::of("police_car")),
    );
    for _ in 0..60 {
        town.steps(&mut event, 1);
        let there = touch.there(event.now().place, Vec2::RIGHT);
        assert!(there.gap(&town.street.her.ground) >= DRIVEN_CLEARANCE - 0.01);
        has_struck |= town.strikes(&event);
    }
    assert!(has_struck);
    // The same on a sidewalk: it stands, and its nose is no danger.
    let curb = town.lattice.streets(false).start_px(1) + 20.0;
    let from = town.past(1, 0.0).x();
    let on = |x: f64| Vec2::new(from + x, curb);
    let route = [on(60.0), on(900.0)];
    town.put_her(on(200.0));
    let mut event = town.event(&car(|_| {}), &route);
    for _ in 0..240 {
        town.steps(&mut event, 1);
        assert!(!town.strikes(&event) && !town.warns(&event, town.street.her.place));
    }
    assert!((before(&event, 0.0).x() - on(200.0).x()).abs() < 2.0);
}

#[test]
fn its_strike_is_a_tenth_of_a_second_before_its_nose_and_nowhere_else() {
    let mut town = Town::new();
    let event = driving(&mut town);
    let struck = |town: &mut Town, at: Vec2| {
        town.put_her(at);
        town.strikes(&event)
    };
    let reach = 60.0 * STRIKE_LEAD;
    assert!(struck(&mut town, before(&event, reach - 0.1)));
    assert!(!struck(&mut town, before(&event, reach + 0.1)));
    let half = VehicleFootprint::of("police_car").half_extents(Vec2::RIGHT);
    let beside = half.y() + tuning::PLAYER_BODY_RADIUS;
    let place = event.now().place;
    let at = |x: f64, y: f64| place + Vec2::new(x, y);
    assert!(struck(&mut town, at(half.x() + 2.0, 0.1 - beside)));
    assert!(!struck(&mut town, at(half.x() + 2.0, -0.1 - beside)));
    assert!(!struck(&mut town, at(0.0, -beside + 2.0)), "beside it");
    assert!(!struck(&mut town, at(-half.x() - 2.0, 0.0)), "behind it");
}

#[test]
fn it_warns_a_roads_horn_before_the_strike_and_a_standing_one_neither_warns_nor_strikes() {
    let mut town = Town::new();
    let mut event = driving(&mut town);
    let road = town.lattice.streets(false).road_px();
    let reach = 60.0 * (STRIKE_LEAD + tuning::car_horn_time(road));
    assert!(town.warns(&event, before(&event, reach - 0.1)));
    assert!(!town.warns(&event, before(&event, reach + 0.1)));
    let ahead = 60.0 * (tuning::EXPECTED_IMPACT_HORIZON + STRIKE_LEAD);
    assert!(town.will_strike(&event, before(&event, ahead - 0.1)));
    assert!(!town.will_strike(&event, before(&event, ahead + 0.1)));
    // She comes to its way: it stands, and for as long as it stands it is no danger.
    town.put_her(before(&event, 3.0));
    town.says.past_her.set(PastHerAnswer {
        pace: 0.0,
        may_set_off: false,
        ..PastHerAnswer::NOTHING
    });
    town.steps(&mut event, 120);
    let her = town.street.her.place;
    assert!(!town.strikes(&event) && !town.warns(&event, her) && !town.will_strike(&event, her));
}

#[test]
fn it_comes_into_the_world_standing_and_sets_off_once_it_may() {
    let mut town = Town::new();
    let from = town.past(1, 60.0);
    town.put_her(town.past(1, 170.0));
    town.says.past_her.set(PastHerAnswer {
        may_set_off: false,
        ..PastHerAnswer::NOTHING
    });
    let mut event = town.event(&car(|_| {}), &[from, town.past(1, 900.0)]);
    town.steps(&mut event, 60);
    assert_eq!((event.now().place, event.seen().travelled), (from, 0.0));
    let ways = town.says.ways.take();
    assert!(ways.iter().any(|way| way.1), "asked whether it may set off");
    town.says.past_her.set(PastHerAnswer::NOTHING);
    town.put_her(town.past(1, 300.0));
    town.steps(&mut event, 60);
    assert!(event.now().place.x() > from.x() + 10.0);
    town.says.ways.take();
    town.steps(&mut event, 1);
    let ways = town.says.ways.take();
    assert!(
        !ways.is_empty() && ways.iter().all(|way| !way.1),
        "one that drives is not asked that"
    );
    town.put_her(town.past(1, 2000.0));
    town.steps(&mut event, 1);
    assert!(
        town.says.ways.take().is_empty(),
        "nor anything of one far away"
    );
}

#[test]
fn it_stands_at_the_box_for_her_and_at_a_red_light_and_drives_on_after() {
    let mut town = Town::new();
    let row = car(|_| {});
    let stands = half_long("police_car") + tuning::CAR_STOP_LINE_SPARE;
    town.put_her(town.past(1, 700.0));
    let mut event = town.event(&row, &[town.past(1, 60.0), town.past(4, 0.0)]);
    town.says.past_her.set(PastHerAnswer {
        holds_before_the_junction: true,
        ..PastHerAnswer::NOTHING
    });
    town.steps(&mut event, 900);
    let line = town.lattice.streets(true).start_px(2) - stands;
    let at = event.now().place.x();
    assert!(at <= line + 0.01 && at > line - 1.5, "{at} short of {line}");
    town.says.past_her.set(PastHerAnswer::NOTHING);
    town.steps(&mut event, 120);
    assert!(event.now().place.x() > line + 30.0);

    let mut has_waited = 0;
    let mut event = town.event(
        &row,
        &[town.past(MAIN - 1, 200.0), town.past(MAIN + 1, 0.0)],
    );
    let line = town.lattice.streets(true).start_px(MAIN) - stands;
    town.put_her(town.past(MAIN, 900.0));
    for _ in 0..3000 {
        town.street.lights.advance(STEP);
        let was = event.now().place.x();
        town.steps(&mut event, 1);
        let now = event.now().place.x();
        let is_red = town.street.lights.is_red(Cell::new(MAIN as i32, 1), false);
        assert!(
            !is_red || was > line || now <= line + 0.01,
            "over the line on red"
        );
        has_waited += i32::from(is_red && now == was && now > line - 2.0);
    }
    assert!(
        has_waited > 30 && event.now().place.x() > line,
        "{has_waited}"
    );
}

#[test]
fn it_goes_past_her_at_the_pace_and_only_as_far_as_it_is_told() {
    let mut town = Town::new();
    let mut event = driving(&mut town);
    town.put_her(event.now().place + Vec2::new(150.0, 40.0));
    town.says.past_her.set(PastHerAnswer {
        pace: 20.0,
        ..PastHerAnswer::NOTHING
    });
    town.steps(&mut event, 120);
    assert!((event.seen().covered_last_step / STEP - 20.0).abs() < 0.01);
    town.says.past_her.set(PastHerAnswer {
        room: 0.0,
        ..PastHerAnswer::NOTHING
    });
    let was = event.now().place;
    town.steps(&mut event, 5);
    assert_eq!(
        (event.now().place, event.seen().covered_last_step),
        (was, 0.0)
    );
    // It keeps over toward the middle of its road for her, and is back on its line once she is gone.
    town.says.past_her.set(PastHerAnswer::NOTHING);
    town.says.berth.set(5.0);
    town.steps(&mut event, 90);
    assert!((town.lane() - event.now().place.y() - 5.0).abs() < 0.01);
    town.says.berth.set(0.0);
    town.steps(&mut event, 90);
    assert_eq!(event.now().place.y(), Vec2::new(0.0, town.lane()).y());
}

#[test]
fn one_that_paces_stands_rather_than_turn_onto_her() {
    let mut town = Town::new();
    let row = car(|d| d.route = RouteSpec::at(60.0, Kind::AlongStreet).pacing());
    let (from, to) = (town.past(1, 60.0), town.past(1, 200.0));
    town.put_her(town.past(1, 1900.0));
    let mut event = town.event(&row, &[from, to]);
    town.steps(&mut event, 60);
    // Behind it, on the road, within the warning it would owe her once turned.
    town.put_her(to - Vec2::new(120.0, 0.0));
    town.steps(&mut event, 300);
    assert_eq!(event.now().facing, Vec2::RIGHT);
    assert!((to.x() - event.now().place.x()).abs() < 1.5 && !town.strikes(&event));
    town.put_her(town.past(1, 1900.0));
    town.steps(&mut event, 60);
    assert_eq!(event.now().facing, -Vec2::RIGHT);
    assert!(event.now().place.x() < to.x() - 10.0);
}

#[test]
fn one_that_parks_neither_warns_nor_stands_for_her_past_where_it_stops() {
    let mut town = Town::new();
    let row = car(|d| d.route = RouteSpec::at(60.0, Kind::AlongStreet).parking_where_it_arrives());
    let (from, to) = (town.past(1, 60.0), town.past(1, 200.0));
    let touch = half_long("police_car") + tuning::PLAYER_BODY_RADIUS;
    let her = to + Vec2::new(touch + 1.0, 0.0);
    town.put_her(her);
    let mut event = town.event(&row, &[from, to]);
    for _ in 0..400 {
        town.steps(&mut event, 1);
        assert!(
            !town.warns(&event, her) && !town.strikes(&event) && !town.will_strike(&event, her)
        );
    }
    assert_eq!(
        (event.now().place, event.now().phase),
        (to, EventPhase::Parked)
    );
}

#[test]
fn a_step_that_is_taken_back_leaves_nothing_of_itself() {
    let mut town = Town::new();
    let mut event = driving(&mut town);
    town.put_her(before(&event, 0.6));
    town.steps(&mut event, 1);
    let (was, seen) = (event.now().clone(), event.seen().clone());
    town.steps(&mut event, 30);
    assert_eq!(event.now().place, was.place);
    assert_eq!(event.seen().travelled, seen.travelled);
    assert_eq!(event.now().phase, EventPhase::Running);
}

#[test]
fn one_whose_men_are_back_stands_while_she_is_before_it_as_near_as_it_stopped_for_her() {
    let mut town = Town::new();
    let event = driving(&mut town);
    town.put_her(before(&event, 250.0));
    let within = 300.0;
    let row = car(|_| {});
    let place = event.now().place;
    let mut car = CarDriving::of(&row);
    car.stands_for_her_within = within;
    car.noted = Noted {
        heading_was: Vec2::RIGHT,
        known: true,
        ..Noted::default()
    };
    let mut core = ports::FakeCore::of(&row, place);
    core.her = Some(town.street.her.clone());
    assert!(car.stands_on_for_her(&core, &town.street.ground, place));
    core.her = Some(HerNow::standing(before(&event, within + 1.0), Vec2::RIGHT));
    assert!(!car.stands_on_for_her(&core, &town.street.ground, place));
}

/// The long one on its way to the right, with one of the crowd's cars told each step.
fn long_one(town: &mut Town, to: Vec2, crowd: Option<(Vec2, Vec2)>, steps: u32) -> Event {
    let row = vehicle("fire_truck", |_| {});
    town.put_her(town.past(1, 2000.0));
    let mut event = town.event(&row, &[town.past(1, 60.0), to]);
    for _ in 0..steps {
        tell(town, crowd);
        town.steps(&mut event, 1);
    }
    event
}
fn tell(town: &mut Town, crowd: Option<(Vec2, Vec2)>) {
    let mut held = OrderedMap::default();
    let cars: Vec<CarOnTheRoad> = crowd
        .iter()
        .map(|&(at, way)| {
            let world: &dyn WorldMap = &town.street.ground;
            let junction = town.lattice.junction_at(world.world_to_tile(at));
            if junction.x >= 0 {
                held.insert(
                    junction,
                    if way.y() == 0.0 {
                        2
                    } else {
                        RoadShare::HELD_UP
                    },
                );
            }
            CarOnTheRoad::new(
                at,
                way,
                VehicleFootprint::of(base::vehicle_footprint::CROWD_CAR).half_extents(way),
            )
        })
        .collect();
    town.street.moves.road.tell(&cars, &held);
}

#[test]
fn the_long_one_waits_behind_a_car_and_before_a_box_somebody_is_in() {
    let mut town = Town::new();
    let far = town.past(5, 0.0);
    let ahead = town.past(1, 262.0);
    let crowd_half = VehicleFootprint::of(base::vehicle_footprint::CROWD_CAR).half_length(false);
    let event = long_one(&mut town, far, Some((ahead, Vec2::RIGHT)), 900);
    let gap = ahead.x() - crowd_half - event.now().place.x() - half_long("fire_truck");
    assert!(
        (FIGURE_SETBACK - 0.1..FIGURE_SETBACK + 8.0).contains(&gap),
        "{gap}"
    );
    let mut event = event;
    town.street.moves.road.boxes_taken();
    tell(&mut town, Some((ahead, Vec2::RIGHT)));
    town.steps(&mut event, 1);
    let taken = town.street.moves.road.boxes_taken();
    assert!(taken.is_empty(), "with a car before it: {taken:?}");

    let lattice = Rc::clone(&town.lattice);
    let up = lattice.streets(true);
    let crossing = Vec2::new(up.middle_px(2), town.lane());
    let event = long_one(&mut town, far, Some((crossing, Vec2::DOWN)), 1200);
    let nose = event.now().place.x() + half_long("fire_truck");
    assert!(
        nose <= up.start_px(2) - tuning::CAR_STOP_LINE_SPARE + 0.1,
        "{nose}"
    );
    // Free, it takes the box for itself until its tail is out of it.
    town.street.moves.road.boxes_taken();
    let mut event = long_one(&mut town, far, None, 1);
    let junction = Cell::new(2, 1);
    let mut held = Vec::new();
    while event.now().place.x() < up.end_px(2) + 300.0 {
        tell(&mut town, None);
        town.street.moves.road.boxes_taken();
        town.steps(&mut event, 1);
        if town.street.moves.road.boxes_taken().contains(&junction) {
            held.push(event.now().place.x());
        }
    }
    let half = half_long("fire_truck");
    assert!(held[0] < up.start_px(2) - half, "before it is there");
    assert!(
        (held[held.len() - 1] - half - up.end_px(2)).abs() < 40.0,
        "{held:?}"
    );
}

#[test]
fn one_she_stands_still_takes_no_box_and_a_short_one_none_ever() {
    let mut town = Town::new();
    let far = town.past(5, 0.0);
    let mut event = long_one(&mut town, far, None, 40);
    let nose = event.now().place.x() + half_long("fire_truck");
    assert!(nose < town.lattice.streets(true).start_px(2));
    town.put_her(event.now().place + Vec2::new(260.0, 0.0));
    town.says.past_her.set(PastHerAnswer {
        pace: 0.0,
        may_set_off: false,
        ..PastHerAnswer::NOTHING
    });
    town.street.moves.road.boxes_taken();
    town.street.moves.road.boxes_cleared();
    town.steps(&mut event, 10);
    assert!(town.street.moves.road.boxes_taken().is_empty());
    assert!(
        town.street
            .moves
            .road
            .boxes_cleared()
            .iter()
            .next()
            .is_none()
    );
    town.says.past_her.set(PastHerAnswer::NOTHING);
    town.put_her(town.past(1, 2000.0));
    let mut short = driving(&mut town);
    town.steps(&mut short, 600);
    assert!(!town.street.moves.road.is_asked() || town.street.moves.road.boxes_taken().is_empty());
}

#[test]
fn a_long_one_saved_in_a_turn_faces_as_it_did() {
    let mut town = Town::new();
    let corner = town.past(1, 200.0);
    let row = vehicle("fire_truck", |_| {});
    let route = [
        town.past(1, 60.0),
        corner,
        corner + Vec2::new(40.0, 40.0),
        corner + Vec2::new(40.0, 400.0),
    ];
    town.put_her(town.past(1, 2000.0));
    let mut event = town.event(&row, &route);
    let straight = Vec2::new(1.0, 1.0).normalized();
    let mut most: f64 = 0.0;
    for _ in 0..230 {
        town.steps(&mut event, 1);
        let along = if event.now().place.x() > corner.x() {
            straight
        } else {
            Vec2::RIGHT
        };
        most = most.max((event.now().facing - along).length());
    }
    assert!(most > 0.1, "its back cuts the corner: {most}");
    let saved = event.save();
    let mut again = town.event(&row, &route);
    town.street
        .around(|around| again.restore(&saved, &mut around.on));
    assert_eq!(
        (again.now().place, again.now().facing),
        (event.now().place, event.now().facing)
    );
}

#[test]
fn a_departing_one_is_no_danger_and_leaves_only_out_of_her_sight() {
    let mut town = Town::new();
    let mut event = driving(&mut town);
    town.put_her(event.now().place + Vec2::new(120.0, 0.0));
    town.street.tell(&mut event, &EventWord::Retire);
    for _ in 0..900 {
        town.steps(&mut event, 1);
        assert!(!town.strikes(&event));
    }
    assert_eq!(
        event.now().phase,
        EventPhase::Leaving,
        "she stands in its way"
    );
    town.put_her(event.now().place - Vec2::new(300.0, 0.0));
    town.steps(&mut event, 400);
    assert_eq!(event.now().phase, EventPhase::Gone);
}
