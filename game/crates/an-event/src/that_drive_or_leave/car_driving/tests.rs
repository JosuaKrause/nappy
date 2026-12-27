use super::*;
use crate::Event;
use crate::that_drive_or_leave::testing::{MAIN, STEP, Town, car, vehicle};
use base::OrderedMap;
use ports::PastHerAnswer;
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
    // A tenth of a second of its 60 px a second.
    let reach = 6.0;
    let nose = VehicleFootprint::of("police_car")
        .core_extents(Vec2::RIGHT)
        .x();
    let inside = event.now().place + Vec2::new(nose - 1.0, 0.0);
    assert!(!struck(&mut town, inside), "within its own body");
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

fn on_its_way(row: &Rc<EventDef>, at: Vec2) -> ports::FakeCore {
    let mut core = ports::FakeCore::of(row, at);
    core.phase = EventPhase::Running;
    core.heading = Vec2::RIGHT;
    core.walks = vec![at, at + Vec2::new(900.0, 0.0)];
    core
}

#[test]
fn it_is_on_its_route_only_while_it_moves_along_one_and_could_strike() {
    let at = Vec2::new(800.0, 800.0);
    let row = car(|_| {});
    let car_of = CarDriving::of(&row);
    let drives = |row: &Rc<EventDef>, set: &dyn Fn(&mut ports::FakeCore)| {
        let mut core = on_its_way(row, at);
        set(&mut core);
        car_of.drives_its_route(&core)
    };
    assert!(drives(&row, &|_| {}));
    for phase in [EventPhase::Gone, EventPhase::Leaving, EventPhase::Parked] {
        assert!(!drives(&row, &|core| core.phase = phase), "{phase:?}");
    }
    assert!(!drives(&row, &|core| core.walks.truncate(1)), "no way");
    let stays = car(|d| d.route = RouteSpec::none());
    assert!(!drives(&stays, &|_| {}), "it never moves");
    let warns = car(|d| d.warning = rows::WarningSpec::lasting(2.0).holding_still());
    assert!(!drives(&warns, &|core| core.is_telegraphing = true));
    assert!(drives(&warns, &|_| {}));
    let pursues = car(|d| d.pursuit = Some(rows::PursuitSpec::at(70.0)));
    assert!(!drives(&pursues, &|_| {}));
    assert!(drives(&pursues, &|core| core.is_waiting = true));
    let looks = car(|d| d.hunting = Some(rows::HuntSpec::letting_out(1)));
    assert!(!drives(&looks, &|_| {}));
    assert!(drives(&looks, &|core| core.says = vec![AbilityAsk::RunsItsRoute]));
    let slow = tuning::CAR_STRIKE_MIN_SPEED;
    for (speed, strikes) in [(slow, true), (slow - 0.5, false)] {
        let row = car(|d| d.route = RouteSpec::at(speed, Kind::AlongStreet));
        assert_eq!(drives(&row, &|_| {}), strikes, "{speed}");
    }
}

#[test]
fn her_pram_alone_before_its_nose_is_enough() {
    let mut town = Town::new();
    let event = driving(&mut town);
    // She faces the car, so her pram stands between, with her body out of its reach.
    let at = before(&event, 60.0 * STRIKE_LEAD + 4.0);
    town.put_her(at);
    let beside = Vec2::new(tuning::PLAYER_BODY_RADIUS, 0.0);
    for (pram, struck) in [(at - beside, true), (at + beside, false)] {
        town.street.her.ground = base::HerGround::with_stroller(at, pram, PRAM_BODY_RADIUS);
        town.street.on_the_street.ground = town.street.her.ground;
        assert_eq!(town.strikes(&event), struck);
    }
}

#[test]
fn a_car_that_parks_takes_back_the_last_step_of_its_route_with_the_end_it_came_to() {
    let mut town = Town::new();
    let row = car(|d| d.route = RouteSpec::at(60.0, Kind::AlongStreet).parking_where_it_arrives());
    let (from, to) = (town.past(1, 60.0), town.past(1, 200.0));
    let half = half_long("police_car") + tuning::PLAYER_BODY_RADIUS;
    town.put_her(town.past(1, 2000.0));
    let mut event = town.event(&row, &[from, to]);
    // Just past its kerb, so near that only the step that would end its route is refused her.
    town.put_her(to + Vec2::new(half - 0.3, 0.0));
    town.steps(&mut event, 400);
    assert_eq!(event.now().phase, EventPhase::Running);
    assert!(event.now().place.x() < to.x());
    town.put_her(town.past(1, 2000.0));
    town.steps(&mut event, 60);
    assert_eq!(
        (event.now().place, event.now().phase),
        (to, EventPhase::Parked)
    );
}

#[test]
fn a_car_saves_nothing_and_comes_back_standing() {
    let row = car(|_| {});
    let driving = CarDriving::of(&row);
    let core = ports::FakeCore::of(&row, Vec2::ZERO);
    assert_eq!(driving.save(&core), None);
    assert!(driving.standing);
}

#[test]
fn it_hears_to_stand_for_her_and_passes_the_rest_to_its_walk() {
    let mut town = Town::new();
    let row = car(|_| {});
    let mut car = CarDriving::of(&row);
    car.standing = false;
    let mut core = on_its_way(&row, Vec2::ZERO);
    town.street.around(|around| {
        assert!(car.begin(
            &Begin::StandingForHer(120.0),
            &mut core,
            None,
            &mut around.on
        ));
        assert_eq!((car.standing, car.stands_for_her_within), (true, 120.0));
        let points = vec![Vec2::ZERO, Vec2::new(5.0, 0.0)];
        assert!(car.begin(
            &Begin::ItsWalk(points.clone()),
            &mut core,
            None,
            &mut around.on
        ));
        assert_eq!(core.walks, points);
        assert!(!car.begin(&Begin::LettingGo, &mut core, None, &mut around.on));
    });
}

/// The long one as if it had taken its first step, facing right in the middle of its lane.
fn long_at(town: &mut Town, at: Vec2) -> (CarDriving, ports::FakeCore) {
    let row = vehicle("fire_truck", |_| {});
    let mut car = CarDriving::of(&row);
    car.learn_what_it_is(&row, &town.street.ground);
    assert!(car.is_long);
    car.standing = false;
    car.past_her = PastHerAnswer::NOTHING;
    car.noted = Noted {
        heading_was: Vec2::RIGHT,
        ..Noted::default()
    };
    (car, on_its_way(&row, at))
}

#[test]
fn the_long_one_takes_the_box_its_nose_or_its_tail_is_in() {
    let mut town = Town::new();
    let up = town.lattice.streets(true).clone();
    let half = half_long("fire_truck");
    for x in [up.start_px(2) - half + 3.0, up.end_px(2) + half - 3.0] {
        let at = Vec2::new(x, town.lane());
        let (mut car, core) = long_at(&mut town, at);
        town.street.moves.road.boxes_taken();
        let mut road = std::mem::take(&mut town.street.moves.road);
        car.asks_for_room(
            &core,
            &town.street.ground,
            &town.street.lights,
            &mut road,
            at,
        );
        assert!(road.boxes_taken().contains(&Cell::new(2, 1)), "{x}");
    }
}

#[test]
fn it_clears_the_next_box_the_one_after_and_the_street_it_turns_into() {
    let mut town = Town::new();
    let at = town.past(1, 60.0);
    let straight = town.past(5, 0.0);
    let turns = Vec2::new(town.lattice.streets(true).middle_px(2), town.lane());
    let down = turns + Vec2::new(0.0, 400.0);
    for (walks, cleared) in [
        (
            vec![at, straight],
            vec![((2, 1), Vec2::RIGHT), ((3, 1), Vec2::RIGHT)],
        ),
        (
            vec![at, turns, down],
            vec![
                ((2, 1), Vec2::RIGHT),
                ((3, 1), Vec2::RIGHT),
                ((2, 2), Vec2::DOWN),
            ],
        ),
    ] {
        let (mut car, mut core) = long_at(&mut town, at);
        car.noted.left = f64::INFINITY;
        core.walks = walks;
        let mut road = facts::RoadShare::default();
        car.asks_for_room(
            &core,
            &town.street.ground,
            &town.street.lights,
            &mut road,
            at,
        );
        let mut said: Vec<((i32, i32), Vec2)> = (road.boxes_cleared().iter())
            .map(|(cell, way)| ((cell.x, cell.y), *way))
            .collect();
        said.sort_by_key(|one| one.0);
        let mut cleared = cleared;
        cleared.sort_by_key(|one| one.0);
        assert_eq!(said, cleared);
    }
}

#[test]
fn what_it_asks_of_her_way_says_how_it_brakes_and_where_it_drives() {
    let mut town = Town::new();
    let row = vehicle("police_car", |_| {});
    let at = town.past(1, 200.0);
    let her = town.past(1, 320.0) + Vec2::new(0.0, 40.0);
    town.put_her(her);
    town.street.on_the_street.going = Vec2::new(3.0, -2.0);
    let mut event = town.event(&row, &[at, town.past(1, 900.0)]);
    town.says.berths.take();
    town.says.brakes.take();
    town.steps(&mut event, 1);
    let speed = row.speed();
    let brakes = town.says.brakes.take()[0];
    let real = row.drives_at_its_real_size();
    assert!(real, "the police car is drawn at its real size");
    assert_eq!(
        brakes,
        Brakes::StandsAtOnce {
            drives_on: speed * Brakes::NOTICES_WITHIN,
            gently: CAR_ZEBRA_APPROACH_BRAKE,
            crawl: CRAWLS_AT,
        }
    );
    let asked = town.says.berths.take().remove(0);
    let street = town.lattice.streets(false).clone();
    let lane = CrowdLanes::road_lane(&street, 1.0);
    assert_eq!(asked.her, town.street.her.ground);
    assert_eq!(asked.going, Vec2::new(3.0, -2.0));
    assert_eq!(asked.vehicle, row.vehicle_ground().expect("it drives"));
    assert_eq!(asked.lane, street.lane(lane).expect("a lane"));
    assert!(!asked.runs_up);
    assert_eq!(asked.line, town.lane());
    assert_eq!((asked.at, asked.heading), (at, Vec2::RIGHT));
    let sees = tuning::CAR_JUNCTION_SIGHT + town.lattice.widest_street_px();
    assert!(asked.runs > sees - 1.0, "{} of {sees}", asked.runs);
}

#[test]
fn a_long_body_is_handed_to_the_move_of_a_vehicle_at_its_real_size() {
    let mut town = Town::new();
    let row = vehicle("fire_truck", |_| {});
    town.put_her(town.past(1, 2000.0));
    let mut event = town.event(&row, &[town.past(1, 60.0), town.past(1, 900.0)]);
    town.steps(&mut event, 3);
    let ground = row.vehicle_ground().expect("it drives");
    let across = ground.half_extents(Vec2::RIGHT).y();
    let bodies: Vec<f64> = (town.street.moves.proposed.all().iter())
        .map(|(_, one)| one.body_radius())
        .collect();
    assert!(bodies.contains(&across), "{bodies:?}");
}

#[test]
fn a_berth_is_asked_of_each_stretch_where_it_begins_and_of_the_lane_it_lies_in() {
    let mut town = Town::new();
    let row = vehicle("police_car", |d| {
        d.route = RouteSpec::at(60.0, Kind::AlongStreet).pacing();
    });
    let (from, to) = (town.past(1, 60.0), town.past(1, 200.0));
    town.put_her(to + Vec2::new(100.0, 40.0));
    let mut event = town.event(&row, &[from, to]);
    town.steps(&mut event, 1);
    let asked = town.says.berths.take();
    let street = town.lattice.streets(false).clone();
    let with = street
        .lane(CrowdLanes::road_lane(&street, 1.0))
        .expect("a lane");
    let back = asked
        .iter()
        .find(|one| one.heading == -Vec2::RIGHT)
        .expect("its way back");
    assert_eq!(
        (back.at, back.lane),
        (to, with),
        "back in the lane it went out in"
    );
}

#[test]
fn one_that_stands_does_not_set_off_while_it_would_strike_her_as_it_did() {
    let mut town = Town::new();
    let mut event = driving(&mut town);
    town.put_her(before(&event, 3.0));
    town.says.past_her.set(PastHerAnswer {
        pace: 0.0,
        may_set_off: false,
        ..PastHerAnswer::NOTHING
    });
    town.steps(&mut event, 30);
    // Its way is free again, and she is still a fifth of a second of its travel before its nose at the most.
    town.says.past_her.set(PastHerAnswer::NOTHING);
    let at = event.now().place;
    town.put_her(before(&event, 11.9));
    town.steps(&mut event, 30);
    assert_eq!(event.now().place, at);
    town.put_her(before(&event, 13.0));
    town.steps(&mut event, 2);
    assert!(event.now().place.x() > at.x());
}

#[test]
fn a_car_that_strikes_her_drives_on_and_one_told_no_pace_stands_and_is_no_danger() {
    let mut town = Town::new();
    let mut event = driving(&mut town);
    town.put_her(before(&event, 0.6));
    town.steps(&mut event, 30);
    assert!(
        town.strikes(&event),
        "it was driving, and its nose is at her"
    );

    let mut town = Town::new();
    let from = town.past(1, 60.0);
    town.put_her(town.past(1, 120.0));
    town.says.past_her.set(PastHerAnswer {
        pace: 0.0,
        ..PastHerAnswer::NOTHING
    });
    let mut event = town.event(&car(|_| {}), &[from, town.past(1, 900.0)]);
    // Long past its warning.
    town.steps(&mut event, 600);
    let her = town.street.her.place;
    assert_eq!(event.now().place, from);
    assert!(!town.strikes(&event) && !town.warns(&event, her));
}

#[test]
fn one_that_is_kept_from_moving_slides_no_further_over() {
    let mut town = Town::new();
    let row = vehicle("police_car", |_| {});
    town.put_her(town.past(1, 2000.0));
    let mut event = town.event(&row, &[town.past(1, 60.0), town.past(1, 900.0)]);
    town.steps(&mut event, 60);
    town.says.berth.set(20.0);
    town.put_her(before(&event, 0.6));
    town.steps(&mut event, 60);
    let held = event.now().place;
    town.put_her(town.past(1, 2000.0));
    town.steps(&mut event, 1);
    let moved = event.now().place - held;
    assert!(moved.y().abs() < 1.0, "{moved:?}");
}

#[test]
fn a_standing_one_asks_whether_it_may_set_off_for_somebody_walking_far_off() {
    let mut town = Town::new();
    let from = town.past(1, 60.0);
    town.put_her(town.past(1, 700.0));
    town.street.on_the_street.going = Vec2::new(-1200.0, 0.0);
    let mut event = town.event(&car(|_| {}), &[from, town.past(1, 900.0)]);
    town.says.ways.take();
    town.steps(&mut event, 1);
    assert!(town.says.ways.take().iter().any(|way| way.1));
}

/// A car of the police's size facing right at `at` as its step is noted, she at `her`.
fn noted_at(
    town: &mut Town,
    row: &Rc<EventDef>,
    at: Vec2,
    her: Vec2,
) -> (CarDriving, ports::FakeCore) {
    let mut car = CarDriving::of(row);
    car.learn_what_it_is(row, &town.street.ground);
    car.standing = false;
    car.noted = Noted {
        heading_was: Vec2::RIGHT,
        known: true,
        warning: 2.0,
        ..Noted::default()
    };
    town.put_her(her);
    let mut core = on_its_way(row, at);
    core.her = Some(town.street.her.clone());
    (car, core)
}

#[test]
fn a_berth_is_asked_as_far_as_it_sees_or_warns_and_on_straight_pieces_alone() {
    let mut town = Town::new();
    let at = town.past(1, 60.0);
    let row = vehicle("police_car", |_| {});
    let asks = |town: &mut Town, row: &Rc<EventDef>, far: f64, walks: Option<Vec<Vec2>>| {
        let (mut car, mut core) = noted_at(town, row, at, at + Vec2::new(far, 40.0));
        if let Some(walks) = walks {
            core.walks = walks;
        }
        town.says.berths.take();
        town.street
            .around(|around| car.berth_for_her(&core, around, at));
        town.says.berths.take()
    };
    let touch = VehicleTouch::new(&VehicleFootprint::of("police_car"));
    let sees = tuning::CAR_JUNCTION_SIGHT + town.lattice.widest_street_px();
    let near = sees + touch.reach();
    assert!(!asks(&mut town, &row, near, None).is_empty());
    assert!(asks(&mut town, &row, near + 100.0, None).is_empty());
    // A fast one sees as far as its warning.
    let fast = vehicle("police_car", |d| {
        d.route = RouteSpec::at(400.0, Kind::AlongStreet)
    });
    assert!(!asks(&mut town, &fast, near + 300.0, None).is_empty());
    let slant = vec![at, at + Vec2::new(60.0, 40.0), at + Vec2::new(900.0, 40.0)];
    let asked = asks(&mut town, &row, 100.0, Some(slant));
    assert!(!asked.is_empty() && asked.iter().all(|one| one.heading == Vec2::RIGHT));
}

#[test]
fn a_long_one_is_on_its_lanes_line_again_before_its_turn() {
    let mut town = Town::new();
    let at = town.past(1, 60.0);
    for (turns_after, is_over) in [(40.0, false), (300.0, true)] {
        let (mut car, mut core) = long_at(&mut town, at);
        let corner = at + Vec2::new(turns_after, 0.0);
        core.walks = vec![at, corner, corner + Vec2::new(0.0, 400.0)];
        town.put_her(at + Vec2::new(100.0, 40.0));
        core.her = Some(town.street.her.clone());
        car.noted.known = true;
        town.says.berth.set(5.0);
        let by = town
            .street
            .around(|around| car.berth_for_her(&core, around, at));
        assert_eq!(by > 0.0, is_over, "{turns_after}");
    }
}

#[test]
fn it_holds_its_line_only_before_a_box_it_is_coming_up_to_along_a_street() {
    let mut town = Town::new();
    let row = car(|_| {});
    let up = town.lattice.streets(true).clone();
    let lane = town.lane();
    let holds = PastHerAnswer {
        holds_before_the_junction: true,
        ..PastHerAnswer::NOTHING
    };
    let room = |town: &mut Town, x: f64, heading: Vec2| {
        let at = Vec2::new(x, lane);
        let (mut car, mut core) = noted_at(town, &row, at, at + Vec2::new(0.0, 900.0));
        car.past_her = holds;
        core.heading = heading;
        let road = facts::RoadShare::default();
        town.street
            .around(|around| car.room_to_its_line(&core, around, &road, at))
    };
    let coming = up.start_px(2) - 100.0;
    assert!(room(&mut town, coming, Vec2::RIGHT) < 100.0);
    let slant = Vec2::new(0.8, 0.6);
    assert_eq!(room(&mut town, coming, slant), f64::INFINITY);
    assert_eq!(
        room(&mut town, up.middle_px(2), Vec2::RIGHT),
        f64::INFINITY,
        "inside it"
    );
    let far = up.start_px(2) - tuning::CAR_JUNCTION_SIGHT - 100.0;
    assert_eq!(room(&mut town, far, Vec2::RIGHT), f64::INFINITY);
}

#[test]
fn a_long_one_alone_waits_for_the_crowds_cars_in_a_box_and_for_any_where_it_turns_there() {
    let mut town = Town::new();
    let up = town.lattice.streets(true).clone();
    let lane = town.lane();
    let at = Vec2::new(up.start_px(2) - 150.0, lane);
    let junction = Cell::new(2, 1);
    let half = VehicleFootprint::of(base::vehicle_footprint::CROWD_CAR).half_extents(Vec2::RIGHT);
    let mut held = OrderedMap::default();
    held.insert(junction, RoadShare::HELD_UP);
    let room = |town: &mut Town, long: bool, held_as: i64, turns: bool| {
        let row = if long {
            vehicle("fire_truck", |_| {})
        } else {
            car(|_| {})
        };
        let (mut car, mut core) = noted_at(town, &row, at, at + Vec2::new(0.0, 900.0));
        if turns {
            let corner = Vec2::new(up.middle_px(2), lane);
            core.walks = vec![at, corner, corner + Vec2::new(0.0, 400.0)];
        }
        let mut road = facts::RoadShare::default();
        let mut boxes = OrderedMap::default();
        boxes.insert(junction, held_as);
        road.asks(
            &CarOnTheRoad::new(at, Vec2::RIGHT, half),
            &DrivenWay::new(&VehicleFootprint::of("fire_truck")),
        );
        road.tell(&[], &boxes);
        town.street
            .around(|around| car.room_to_its_line(&core, around, &road, at))
    };
    // One of the crossing street's in the box stops the long one and not the short one.
    assert!(room(&mut town, true, RoadShare::HELD_UP, false) < 100.0);
    assert_eq!(
        room(&mut town, false, RoadShare::HELD_UP, false),
        f64::INFINITY
    );
    // One going its own way does not stop it, unless it turns there.
    assert_eq!(room(&mut town, true, 2, false), f64::INFINITY);
    assert!(room(&mut town, true, 2, true) < 100.0);
}

/// Somebody setting out across its way a little ahead: whether it comes over him.
fn comes_over(road: &facts::RoadShare, at: Vec2) -> bool {
    road.comes_over(at + Vec2::new(150.0, -100.0), Vec2::DOWN)
}
fn asks(town: &mut Town, car: &mut CarDriving, core: &ports::FakeCore) -> facts::RoadShare {
    let mut road = facts::RoadShare::default();
    let at = core.place;
    car.asks_for_room(
        core,
        &town.street.ground,
        &town.street.lights,
        &mut road,
        at,
    );
    // The next tick's telling keeps what it asked.
    road.tell(&[], &OrderedMap::default());
    road
}

#[test]
fn one_that_is_held_comes_over_nobody_and_one_in_a_box_is_not_held() {
    let mut town = Town::new();
    let at = town.past(1, 200.0);
    let (mut car, core) = long_at(&mut town, at);
    assert!(comes_over(&asks(&mut town, &mut car, &core), at));
    car.past_her = PastHerAnswer {
        pace: 0.0,
        ..PastHerAnswer::NOTHING
    };
    assert!(
        !comes_over(&asks(&mut town, &mut car, &core), at),
        "she holds it"
    );
    car.past_her = PastHerAnswer {
        holds_before_the_junction: true,
        ..PastHerAnswer::NOTHING
    };
    assert!(
        !comes_over(&asks(&mut town, &mut car, &core), at),
        "before the box"
    );
    let inside = Vec2::new(town.lattice.streets(true).middle_px(2), town.lane());
    let (mut car, core) = long_at(&mut town, inside);
    car.past_her = PastHerAnswer {
        holds_before_the_junction: true,
        ..PastHerAnswer::NOTHING
    };
    assert!(
        comes_over(&asks(&mut town, &mut car, &core), inside),
        "in the box"
    );
}

#[test]
fn it_clears_nothing_on_red_nor_past_where_it_stops() {
    let mut town = Town::new();
    let lane = town.lane();
    let at = town.past(MAIN - 1, 100.0);
    let junction = Cell::new(MAIN as i32, 1);
    for _ in 0..6000 {
        if town.street.lights.is_red(junction, false) {
            break;
        }
        town.street.lights.advance(STEP);
    }
    assert!(town.street.lights.is_red(junction, false));
    let at = Vec2::new(at.x(), lane);
    let (mut car, mut core) = long_at(&mut town, at);
    car.noted.left = f64::INFINITY;
    core.walks = vec![at, at + Vec2::new(900.0, 0.0)];
    let mut road = asks(&mut town, &mut car, &core);
    assert!(road.boxes_cleared().iter().next().is_none(), "on red");
    let at = town.past(1, 60.0);
    let (mut car, core) = long_at(&mut town, at);
    car.noted.left = 50.0;
    let mut road = asks(&mut town, &mut car, &core);
    assert!(
        road.boxes_cleared().iter().next().is_none(),
        "it stops before it"
    );
}

#[test]
fn a_long_one_comes_down_behind_a_car_rather_than_stop_at_once() {
    let mut town = Town::new();
    let row = vehicle("fire_truck", |_| {});
    let ahead = town.past(1, 600.0);
    town.put_her(town.past(1, 2000.0));
    let mut event = town.event(&row, &[town.past(1, 60.0), town.past(5, 0.0)]);
    let full = row.speed() * STEP;
    let mut in_between = 0;
    for _ in 0..600 {
        tell(&mut town, Some((ahead, Vec2::RIGHT)));
        town.steps(&mut event, 1);
        let covered = event.seen().covered_last_step;
        in_between += i32::from(covered > 0.1 * full && covered < 0.9 * full);
    }
    assert!(in_between > 3, "{in_between}");
}

#[test]
fn a_turn_it_was_already_facing_her_before_is_not_refused_nor_one_that_begins_its_leaving() {
    let mut town = Town::new();
    let row = car(|_| {});
    let at = town.past(1, 200.0);
    let refused = |town: &mut Town, ahead_before: bool, leaving: bool, her: Vec2, to: Vec2| {
        let (mut car, mut core) = noted_at(town, &row, at, her);
        car.noted.ahead_before = ahead_before;
        car.noted.was = f64::INFINITY;
        core.heading = Vec2::UP;
        if leaving {
            core.phase = EventPhase::Leaving;
        }
        core.its_move = (town.street.moves.proposed).join(facts::MoveProposal::new(false), at);
        let moving = town.street.moves.proposed.the_move_mut(core.its_move);
        moving.expect("it joined").propose_to(at, to);
        town.street
            .around(|around| car.check(&mut core, around, false));
        (core.heading, car.standing)
    };
    // She is above it on the road, in front of it once it faces up the screen.
    let below = at + Vec2::new(0.0, -60.0);
    let (turned, _) = refused(&mut town, false, false, below, at);
    assert_eq!(turned, Vec2::RIGHT, "it turns onto her: taken back");
    let (turned, _) = refused(&mut town, true, false, below, at);
    assert_eq!(turned, Vec2::UP);
    // Refused a step into her as it sets out to leave, it keeps the way it leaves in.
    let ahead = at + Vec2::new(0.0, -75.0);
    let into = at + Vec2::new(0.0, -40.0);
    let (turned, _) = refused(&mut town, false, true, ahead, into);
    assert_eq!(turned, Vec2::UP);
    let moved = town
        .street
        .moves
        .proposed
        .all()
        .last()
        .map(|(_, one)| one.steps_to());
    assert_eq!(moved, Some(at), "the step itself is taken back");
}

#[test]
fn it_projects_and_warns_no_further_than_the_line_it_will_hold_at() {
    let mut town = Town::new();
    let row = car(|_| {});
    let at = town.past(1, 200.0);
    let (mut car, core) = noted_at(&mut town, &row, at, at + Vec2::new(0.0, 900.0));
    car.noted.line = 30.0;
    car.noted.asked_at = at;
    let reach = half_long("police_car") + tuning::PLAYER_BODY_RADIUS;
    // Past the line by more than its strike reaches, and well within its warning's way.
    let her = HerNow::standing(at + Vec2::new(reach + 60.0, 0.0), Vec2::RIGHT);
    assert!(!car.will_strike(&core, &town.street.ground, &her));
    assert!(!car.closes_on(&core, &town.street.ground, &her));
    car.noted.line = f64::INFINITY;
    assert!(car.will_strike(&core, &town.street.ground, &her));
    assert!(car.closes_on(&core, &town.street.ground, &her));
    // Short of the line both reach a tenth of a second of its travel past it, its strike's lead, and no further.
    car.noted.line = 30.0;
    for (on, is_reached) in [(30.0 + 6.0 - 0.1, true), (30.0 + 6.0 + 0.1, false)] {
        let her = HerNow::standing(at + Vec2::new(reach + on, 0.0), Vec2::RIGHT);
        assert_eq!(car.closes_on(&core, &town.street.ground, &her), is_reached);
        assert_eq!(
            car.will_strike(&core, &town.street.ground, &her),
            is_reached
        );
    }
}

#[test]
fn one_that_stops_where_it_arrives_projects_no_further_than_there() {
    let mut town = Town::new();
    let row = car(|d| d.route = RouteSpec::at(60.0, Kind::AlongStreet).parking_where_it_arrives());
    let at = town.past(1, 200.0);
    let (mut car, mut core) = noted_at(&mut town, &row, at, at + Vec2::new(0.0, 900.0));
    car.noted.line = f64::INFINITY;
    core.walks = vec![at, at + Vec2::new(30.0, 0.0)];
    let reach = half_long("police_car") + tuning::PLAYER_BODY_RADIUS;
    let past = HerNow::standing(at + Vec2::new(reach + 60.0, 0.0), Vec2::RIGHT);
    assert!(!car.will_strike(&core, &town.street.ground, &past));
    let before = HerNow::standing(at + Vec2::new(reach + 20.0, 0.0), Vec2::RIGHT);
    assert!(car.will_strike(&core, &town.street.ground, &before));
}

#[test]
fn one_that_stands_and_proposes_no_step_stands_on() {
    let mut town = Town::new();
    let row = car(|_| {});
    let at = town.past(1, 200.0);
    let (mut car, mut core) = noted_at(&mut town, &row, at, at + Vec2::new(0.0, 900.0));
    car.standing = true;
    car.noted.was = f64::INFINITY;
    core.heading = Vec2::RIGHT;
    core.its_move = (town.street.moves.proposed).join(facts::MoveProposal::new(false), at);
    let moving = town.street.moves.proposed.the_move_mut(core.its_move);
    moving.expect("it joined").propose_to(at, at);
    town.street
        .around(|around| car.check(&mut core, around, false));
    assert!(car.standing);
}

#[test]
fn her_way_is_asked_with_her_as_the_street_has_her_and_with_her_crosswalks() {
    let mut town = Town::new();
    let crossing = ports::HerCrossing {
        ground: base::Rect::new(10.0, 20.0, 30.0, 40.0),
        road_runs_up: true,
        hers_in: 1.5,
        wants_to_cross: true,
        steps_out: false,
    };
    town.street.on_the_street.crossings = vec![crossing];
    town.street.on_the_street.going = Vec2::new(3.0, -2.0);
    town.street.on_the_street.horn_seconds = 0.7;
    // One that stands asks whether it may set off, one that drives what she means to its way.
    let from = town.past(1, 60.0);
    town.put_her(town.past(1, 170.0));
    town.says.past_her.set(PastHerAnswer {
        may_set_off: false,
        ..PastHerAnswer::NOTHING
    });
    let mut event = town.event(&car(|_| {}), &[from, town.past(1, 900.0)]);
    town.says.handed.take();
    town.steps(&mut event, 1);
    let handed = town.says.handed.take();
    assert!(handed.iter().any(|(_, crossings)| crossings.is_none()));
    assert!(handed.iter().any(|(_, crossings)| crossings.is_some()));
    for (her, crossings) in handed {
        assert_eq!(her, town.street.on_the_street);
        assert!(crossings.is_none_or(|crossings| crossings == [crossing]));
    }
}

#[test]
fn what_is_left_to_its_line_is_measured_from_where_the_line_was_asked() {
    let mut town = Town::new();
    let mut event = driving(&mut town);
    town.says.past_her.set(PastHerAnswer {
        room: 120.0,
        ..PastHerAnswer::NOTHING
    });
    town.put_her(before(&event, 20.0));
    town.steps(&mut event, 1);
    let her = town.street.her.place;
    assert!(town.warns(&event, her) && town.will_strike(&event, her));
}

#[test]
fn her_pram_counts_to_its_own_side_before_the_nose() {
    let mut town = Town::new();
    let event = driving(&mut town);
    let half = VehicleFootprint::of("police_car").half_extents(Vec2::RIGHT);
    let at = event.now().place + Vec2::new(half.x() + 2.0, 0.0);
    // Her body stands clear of it, on the road toward the middle.
    let body = at - Vec2::new(0.0, half.y() + 30.0);
    let beside = half.y() + PRAM_BODY_RADIUS;
    for (off, struck) in [(beside - 0.1, true), (beside + 0.1, false)] {
        town.put_her(body);
        let pram = at - Vec2::new(0.0, off);
        town.street.her.ground = base::HerGround::with_stroller(body, pram, PRAM_BODY_RADIUS);
        town.street.on_the_street.ground = town.street.her.ground;
        assert_eq!(town.strikes(&event), struck, "{off}");
    }
}

#[test]
fn the_long_body_it_hands_on_lies_along_the_way_it_drives() {
    let mut town = Town::new();
    let up = town.lattice.streets(true).clone();
    let x = CrowdLanes::lane_center(&up, 2, CrowdLanes::road_lane(&up, 1.0));
    let from = Vec2::new(x, town.lattice.streets(false).end_px(0) + 30.0);
    let row = vehicle("fire_truck", |_| {});
    town.put_her(town.past(1, 2000.0));
    let mut event = town.event(&row, &[from, from + Vec2::new(0.0, 500.0)]);
    town.steps(&mut event, 3);
    assert_eq!(event.now().facing, Vec2::DOWN);
    let moves = town.street.moves.proposed.all();
    let (_, moving) = moves.last().expect("it joined the list");
    let places = moving.body_places();
    assert!(places.len() > 2, "{places:?}");
    assert!(places.iter().all(|place| place.x() == 0.0), "{places:?}");
    assert!(places.iter().any(|place| place.y() > 20.0), "{places:?}");
}

#[test]
fn a_paced_one_on_its_way_back_keeps_over_toward_the_middle_as_it_did_on_its_way_out() {
    let mut town = Town::new();
    let row = vehicle("police_car", |d| {
        d.route = RouteSpec::at(60.0, Kind::AlongStreet).pacing();
    });
    let (from, to) = (town.past(1, 60.0), town.past(1, 500.0));
    town.put_her(from + Vec2::new(200.0, 60.0));
    let mut event = town.event(&row, &[from, to]);
    // It turns round with nothing to keep over for, and only then finds her at the curb.
    while event.now().facing.x() > 0.0 {
        town.steps(&mut event, 1);
    }
    town.says.berth.set(5.0);
    town.steps(&mut event, 90);
    assert_eq!(event.now().facing, -Vec2::RIGHT);
    let over = town.lane() - event.now().place.y();
    assert!((over - 5.0).abs() < 0.01, "{over}");
}

#[test]
fn only_a_car_that_stops_where_it_arrives_has_an_end_to_cut_its_warning_at() {
    let mut town = Town::new();
    let at = town.past(1, 200.0);
    let reach = half_long("police_car") + tuning::PLAYER_BODY_RADIUS;
    // One drives on past the end of its route, and one that paces never comes to it.
    for paces in [false, true] {
        let row = car(|d| {
            let route = RouteSpec::at(60.0, Kind::AlongStreet);
            d.route = if paces {
                route.pacing().parking_where_it_arrives()
            } else {
                route
            };
        });
        let (mut car, mut core) = noted_at(&mut town, &row, at, at + Vec2::new(0.0, 900.0));
        car.noted.line = f64::INFINITY;
        core.walks = vec![at, at + Vec2::new(30.0, 0.0)];
        let past = HerNow::standing(at + Vec2::new(reach + 60.0, 0.0), Vec2::RIGHT);
        assert!(car.will_strike(&core, &town.street.ground, &past));
        assert!(car.closes_on(&core, &town.street.ground, &past));
    }
}

#[test]
fn a_car_whose_step_noted_nobody_does_not_stand_for_the_one_it_holds() {
    let mut town = Town::new();
    let at = town.past(1, 200.0);
    let row = car(|_| {});
    let nose = half_long("police_car") + tuning::PLAYER_BODY_RADIUS;
    let (mut car, core) = noted_at(&mut town, &row, at, at + Vec2::new(nose + 3.0, 0.0));
    car.standing = true;
    car.past_her = PastHerAnswer {
        may_set_off: true,
        ..PastHerAnswer::NOTHING
    };
    assert!(car.stands_on_for_her(&core, &town.street.ground, at));
    car.noted.known = false;
    assert!(!car.stands_on_for_her(&core, &town.street.ground, at));
}

#[test]
fn the_way_asked_about_keeps_a_turn_it_is_still_in() {
    let mut town = Town::new();
    let row = car(|_| {});
    let corner = town.past(1, 200.0);
    let street = town.lattice.widest_street_px();
    let half = VehicleTouch::new(&VehicleFootprint::of("police_car")).reach();
    town.put_her(town.past(1, 260.0));
    let (mut car, mut core) = noted_at(&mut town, &row, corner, corner + Vec2::new(20.0, 100.0));
    core.walks = vec![
        corner - Vec2::new(100.0, 0.0),
        corner,
        corner + Vec2::new(0.0, 900.0),
    ];
    core.heading = Vec2::DOWN;
    // Past the corner by less than a street and its own reach, and by more.
    for (past, turns) in [(street + half - 5.0, true), (street + half + 5.0, false)] {
        core.travelled = 100.0 + past;
        car.noted.known = true;
        town.says.turns.take();
        town.street
            .around(|around| car.asks_its_way(&core, around, corner));
        assert_eq!(town.says.turns.take(), [turns], "{past}");
    }
}

#[test]
fn whether_it_may_set_off_is_asked_as_far_as_it_warns_along_the_way_it_will_drive() {
    let mut town = Town::new();
    let row = car(|_| {});
    let at = town.past(1, 200.0);
    let (mut car, mut core) = noted_at(&mut town, &row, at, at + Vec2::new(100.0, 40.0));
    car.standing = true;
    core.walks = vec![at, at + Vec2::new(10.0, 0.0), at + Vec2::new(900.0, 0.0)];
    let warns = 60.0 * car.noted.warning;
    town.says.ways.take();
    town.says.horizons.take();
    town.street
        .around(|around| car.asks_its_way(&core, around, at));
    assert_eq!(town.says.horizons.take(), [warns]);
    let asked: Vec<f64> = (town.says.ways.take().iter())
        .filter(|way| way.1)
        .map(|way| way.0)
        .collect();
    assert!(
        asked.len() == 1 && asked[0] >= warns,
        "{asked:?} of {warns}"
    );
}

#[test]
fn one_that_keeps_over_for_nobody_comes_down_to_no_crawl() {
    let mut town = Town::new();
    let row = car(|d| d.vehicle = Some(rows::VehicleSpec::driving()));
    assert!(!row.drives_at_its_real_size());
    let at = town.past(1, 200.0);
    let (mut car, core) = noted_at(&mut town, &row, at, at + Vec2::new(100.0, 40.0));
    town.says.brakes.take();
    town.street
        .around(|around| car.asks_its_way(&core, around, at));
    assert_eq!(
        town.says.brakes.take(),
        [Brakes::StandsAtOnce {
            drives_on: 60.0 * Brakes::NOTICES_WITHIN,
            gently: 0.0,
            crawl: 0.0,
        }]
    );
}

#[test]
fn one_that_is_off_its_route_asks_nothing_of_her_way() {
    let mut town = Town::new();
    let row = car(|_| {});
    let at = town.past(1, 200.0);
    let (mut car, mut core) = noted_at(&mut town, &row, at, at + Vec2::new(100.0, 40.0));
    core.phase = EventPhase::Leaving;
    town.says.handed.take();
    town.says.berths.take();
    town.street.around(|around| {
        car.asks_its_way(&core, around, at);
        car.berth_for_her(&core, around, at);
    });
    assert!(town.says.handed.take().is_empty());
    assert!(town.says.berths.take().is_empty());
}

#[test]
fn a_berth_is_asked_up_the_map_of_the_lane_that_runs_that_way() {
    let mut town = Town::new();
    let row = vehicle("police_car", |_| {});
    let up = town.lattice.streets(true).clone();
    let across = town.lattice.streets(false).clone();
    for (heading, way) in [(Vec2::DOWN, 1.0), (Vec2::UP, -1.0)] {
        let lane = CrowdLanes::road_lane(&up, way);
        let x = CrowdLanes::lane_center(&up, 2, lane);
        let at = Vec2::new(x, across.end_px(0) + 120.0);
        let (mut car, mut core) = noted_at(&mut town, &row, at, at + Vec2::new(40.0, 60.0 * way));
        core.heading = heading;
        core.walks = vec![at, at + heading * 500.0];
        town.says.berths.take();
        town.street
            .around(|around| car.berth_for_her(&core, around, at));
        let asked = town.says.berths.take().remove(0);
        assert!(asked.runs_up, "{way}");
        assert_eq!(asked.lane, up.lane(lane).expect("a lane"));
        assert_eq!((asked.line, asked.at, asked.heading), (x, at, heading));
    }
}

#[test]
fn a_long_one_asks_no_berth_of_the_piece_after_its_turn() {
    let mut town = Town::new();
    let at = town.past(1, 60.0);
    let (mut car, mut core) = long_at(&mut town, at);
    let corner = at + Vec2::new(150.0, 0.0);
    core.walks = vec![at, corner, corner + Vec2::new(0.0, 400.0)];
    town.put_her(at + Vec2::new(100.0, 40.0));
    core.her = Some(town.street.her.clone());
    car.noted.known = true;
    town.says.berths.take();
    town.street
        .around(|around| car.berth_for_her(&core, around, at));
    let asked = town.says.berths.take();
    assert!(
        !asked.is_empty() && asked.iter().all(|one| !one.runs_up),
        "{asked:?}"
    );
}

#[test]
fn a_car_down_the_map_holds_at_the_box_too() {
    let mut town = Town::new();
    let row = car(|_| {});
    let up = town.lattice.streets(true).clone();
    let across = town.lattice.streets(false).clone();
    let x = CrowdLanes::lane_center(&up, 2, CrowdLanes::road_lane(&up, 1.0));
    let at = Vec2::new(x, across.start_px(1) - 100.0);
    let (mut car, mut core) = noted_at(&mut town, &row, at, at + Vec2::new(900.0, 0.0));
    car.past_her = PastHerAnswer {
        holds_before_the_junction: true,
        ..PastHerAnswer::NOTHING
    };
    core.heading = Vec2::DOWN;
    let road = facts::RoadShare::default();
    let room = town
        .street
        .around(|around| car.room_to_its_line(&core, around, &road, at));
    assert!(room < 100.0, "{room}");
}

/// A car that drives at `at` as its step is about to be noted, joined to the list of moves, she at `her`.
fn about_to_step(
    town: &mut Town,
    row: &Rc<EventDef>,
    at: Vec2,
    her: Vec2,
) -> (CarDriving, ports::FakeCore) {
    let (mut car, mut core) = noted_at(town, row, at, her);
    car.noted = Noted::default();
    core.its_move = (town.street.moves.proposed).join(facts::MoveProposal::new(false), at);
    (car, core)
}
fn note(town: &mut Town, car: &mut CarDriving, core: &ports::FakeCore) {
    town.street.around(|around| car.note_the_pose(core, around));
}
/// The step it proposes, from where it stands to `to`, checked; whether the end of its route it says it reached stands.
fn checks(
    town: &mut Town,
    car: &mut CarDriving,
    core: &mut ports::FakeCore,
    to: Vec2,
    ends: bool,
) -> bool {
    let at = core.place;
    let moving = town.street.moves.proposed.the_move_mut(core.its_move);
    moving.expect("it joined").propose_to(at, to);
    town.street.around(|around| car.check(core, around, ends))
}
/// Where she stands `gap` px before its nose.
fn ahead_of(at: Vec2, gap: f64) -> Vec2 {
    at + Vec2::new(
        half_long("police_car") + tuning::PLAYER_BODY_RADIUS + gap,
        0.0,
    )
}

#[test]
fn a_step_refused_into_her_keeps_the_way_it_faced_and_its_stride() {
    let mut town = Town::new();
    let row = car(|_| {});
    let at = town.past(1, 200.0);
    let her = at - (ahead_of(at, 0.6) - at);
    let (mut car, mut core) = about_to_step(&mut town, &row, at, her);
    core.heading = -Vec2::RIGHT;
    core.stride = 5.0;
    note(&mut town, &mut car, &core);
    core.stride = 9.0;
    core.heading = Vec2::new(-1.0, 0.05).normalized();
    assert!(!checks(
        &mut town,
        &mut car,
        &mut core,
        at - Vec2::new(1.0, 0.0),
        true
    ));
    assert_eq!((core.heading, core.stride), (-Vec2::RIGHT, 5.0));
}

#[test]
fn one_already_leaving_keeps_its_heading_where_its_step_is_refused() {
    let mut town = Town::new();
    let row = car(|_| {});
    let at = town.past(1, 200.0);
    let (mut car, mut core) = about_to_step(&mut town, &row, at, ahead_of(at, 0.6));
    core.phase = EventPhase::Leaving;
    note(&mut town, &mut car, &core);
    core.heading = Vec2::new(1.0, 0.05).normalized();
    checks(
        &mut town,
        &mut car,
        &mut core,
        at + Vec2::new(1.0, 0.0),
        false,
    );
    assert_eq!(core.heading, Vec2::RIGHT);
}

#[test]
fn one_that_faced_her_as_its_step_was_noted_may_turn_while_it_still_does() {
    let mut town = Town::new();
    let row = car(|_| {});
    let at = town.past(1, 200.0);
    let (mut car, mut core) = about_to_step(&mut town, &row, at, ahead_of(at, 20.0));
    note(&mut town, &mut car, &core);
    let turned = Vec2::new(1.0, 0.05).normalized();
    core.heading = turned;
    checks(&mut town, &mut car, &mut core, at, false);
    assert_eq!(core.heading, turned);
}

#[test]
fn the_step_that_ends_its_route_is_not_refused_for_standing_on_for_her() {
    let mut town = Town::new();
    let row = car(|_| {});
    let at = town.past(1, 200.0);
    let (mut car, mut core) = about_to_step(&mut town, &row, at, ahead_of(at, 5.0));
    note(&mut town, &mut car, &core);
    car.standing = true;
    car.past_her.may_set_off = false;
    let to = at + Vec2::new(1.0, 0.0);
    assert!(checks(&mut town, &mut car, &mut core, to, true));
    // The same step with more of its route to come is refused.
    car.standing = true;
    assert!(!checks(&mut town, &mut car, &mut core, to, false));
    assert!(car.standing);
}

#[test]
fn a_refused_step_into_her_leaves_one_that_could_not_strike_her_standing() {
    for leaving in [true, false] {
        let mut town = Town::new();
        let row = car(|_| {});
        let at = town.past(1, 200.0);
        let (mut car, mut core) = about_to_step(&mut town, &row, at, ahead_of(at, 0.6));
        if leaving {
            core.phase = EventPhase::Leaving;
        }
        car.standing = !leaving;
        note(&mut town, &mut car, &core);
        car.past_her.may_set_off = true;
        core.heading = Vec2::RIGHT;
        car.standing = !leaving;
        checks(
            &mut town,
            &mut car,
            &mut core,
            at + Vec2::new(1.0, 0.0),
            false,
        );
        assert!(car.standing, "{leaving}");
    }
}

#[test]
fn once_it_drives_on_it_stands_no_longer_for_her_as_far_off_as_its_men_stopped_it() {
    let mut town = Town::new();
    let row = car(|_| {});
    let at = town.past(1, 200.0);
    let (mut car, mut core) = about_to_step(&mut town, &row, at, at + Vec2::new(0.0, 900.0));
    car.stands_for_her_within = 300.0;
    note(&mut town, &mut car, &core);
    checks(
        &mut town,
        &mut car,
        &mut core,
        at + Vec2::new(1.0, 0.0),
        false,
    );
    assert!(!car.standing);
    car.standing = true;
    car.past_her.may_set_off = true;
    core.her = Some(HerNow::standing(ahead_of(at, 250.0), Vec2::RIGHT));
    assert!(!car.stands_on_for_her(&core, &town.street.ground, at));
}

#[test]
fn what_it_notes_of_a_stop_it_is_near_cuts_how_far_it_asks_and_warns() {
    let mut town = Town::new();
    let row = car(|d| d.route = RouteSpec::at(60.0, Kind::AlongStreet).parking_where_it_arrives());
    let at = town.past(1, 200.0);
    let (mut car, mut core) = about_to_step(&mut town, &row, at, ahead_of(at, 9.0));
    core.walks = vec![at, at + Vec2::new(6.0, 0.0)];
    car.standing = true;
    town.says.horizons.take();
    note(&mut town, &mut car, &core);
    // Its strike's lead counts up to where it parks and no further, so she is no longer before it.
    assert_eq!(town.says.horizons.take(), [6.0]);
    car.past_her.may_set_off = true;
    assert!(!car.stands_on_for_her(&core, &town.street.ground, at));
}

#[test]
fn a_vehicle_drawn_at_a_size_of_its_own_keeps_the_body_its_move_has() {
    let mut town = Town::new();
    // The unmarked van's picture is not at its real size.
    let row = town
        .street
        .row(|row| row.drives() && !row.drives_at_its_real_size());
    let ground = row.vehicle_ground().expect("it drives");
    assert!(ground.half_extents(Vec2::RIGHT).x() > 0.0);
    let at = town.past(1, 200.0);
    let (mut car, mut core) = about_to_step(&mut town, &row, at, at + Vec2::new(0.0, 900.0));
    let body = |town: &Town, core: &ports::FakeCore| {
        let moving = town.street.moves.proposed.the_move(core.its_move);
        let moving = moving.expect("it joined");
        (moving.body_radius(), moving.body_places().to_vec())
    };
    core.axis = Vec2::RIGHT;
    let was = body(&town, &core);
    town.street
        .around(|around| car.after_its_step(&mut core, around));
    assert_eq!(body(&town, &core), was);
}

#[test]
fn a_long_one_in_a_turn_is_as_near_her_as_its_corners_come_round() {
    let mut town = Town::new();
    let at = town.past(1, 200.0);
    let (car, _) = long_at(&mut town, at);
    let heading = Vec2::new(1.0, 1.0).normalized();
    let touch = VehicleTouch::new(&VehicleFootprint::of("fire_truck"));
    // Somewhere round it its corners in a turn reach her where the rectangle it else is does not.
    let near = (-60..=60)
        .flat_map(|x| (-60..=60).map(move |y| Vec2::new(f64::from(x) * 2.0, f64::from(y) * 2.0)))
        .map(|off| HerNow::standing(at + off, Vec2::RIGHT))
        .find(|her| {
            touch.there(at, heading).gap(&her.ground) >= 0.0
                && touch.gap_in_a_turn(at, heading, &her.ground) < 0.0
        })
        .expect("a place its corners alone reach");
    assert!(car.gap_to_her(Some(&near), at, heading) < 0.0);
    assert!(
        car.gap_to_her(Some(&near), at, Vec2::RIGHT) >= car.gap_to_her(Some(&near), at, heading)
    );
}

#[test]
fn a_long_one_before_a_red_box_is_held_and_comes_over_nobody() {
    let mut town = Town::new();
    let junction = Cell::new(MAIN as i32, 1);
    for _ in 0..6000 {
        if town.street.lights.is_red(junction, false) {
            break;
        }
        town.street.lights.advance(STEP);
    }
    assert!(town.street.lights.is_red(junction, false));
    let at = town.past(MAIN - 1, 100.0);
    let (mut car, core) = long_at(&mut town, at);
    assert!(!comes_over(&asks(&mut town, &mut car, &core), at));
}

#[test]
fn a_car_up_or_down_the_map_keeps_over_toward_the_middle_of_its_road() {
    let mut town = Town::new();
    let row = vehicle("police_car", |_| {});
    let up = town.lattice.streets(true).clone();
    let across = town.lattice.streets(false).clone();
    for (heading, way) in [(Vec2::DOWN, 1.0), (Vec2::UP, -1.0)] {
        let x = CrowdLanes::lane_center(&up, 2, CrowdLanes::road_lane(&up, way));
        let from = Vec2::new(x, across.end_px(0) + 120.0);
        let from = if way > 0.0 {
            from
        } else {
            from + Vec2::new(0.0, 150.0)
        };
        // Beside it and behind the way it faces as it is made.
        town.put_her(from - Vec2::new(60.0, 0.0));
        town.says.berth.set(5.0);
        town.says.past_her.set(PastHerAnswer {
            may_set_off: true,
            ..PastHerAnswer::NOTHING
        });
        let mut event = town.event(&row, &[from, from + heading * 500.0]);
        town.steps(&mut event, 90);
        let over = event.now().place.x() - x;
        assert!(
            (over - 5.0 * (up.middle_px(2) - x).signum()).abs() < 0.01,
            "{over}"
        );
    }
}
