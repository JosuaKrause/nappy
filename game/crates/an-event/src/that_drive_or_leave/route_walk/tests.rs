use super::*;
use crate::that_drive_or_leave::testing::{Town, With, car, vehicle, walker};
use base::Cell;
use ports::Gives;
use ports::{EventWord, LiveEvent};
use rows::EventDef;
use rows::RouteSpec;
use rows::route_spec::Kind;
use std::rc::Rc;

#[test]
fn it_walks_its_route_round_a_corner_and_leaves_at_its_end() {
    let mut town = Town::new();
    let from = town.past(1, 20.0);
    let corner = from + Vec2::new(60.0, 0.0);
    town.put_her(from + Vec2::new(100.0, 30.0));
    let mut event = town.event(
        &walker(|_| {}),
        &[from, corner, corner + Vec2::new(0.0, 60.0)],
    );
    town.steps(&mut event, 90);
    assert!((event.now().place - corner - Vec2::new(0.0, 30.0)).length() < 0.01);
    assert_eq!(event.now().facing, Vec2::DOWN);
    assert!((event.seen().travelled - 90.0).abs() < 1e-9);
    town.steps(&mut event, 31);
    assert_eq!(event.now().phase, EventPhase::Leaving);
}

#[test]
fn one_that_paces_turns_at_both_ends_faces_the_way_it_walks_and_is_never_over() {
    let mut town = Town::new();
    let row = walker(|d| d.route = RouteSpec::at(60.0, Kind::AlongStreet).pacing());
    let from = town.past(1, 20.0);
    town.put_her(from + Vec2::new(100.0, 60.0));
    let mut event = town.event(&row, &[from, from + Vec2::new(60.0, 0.0)]);
    for (on, faces) in [(30.0, 1.0), (30.0, -1.0), (30.0, 1.0)] {
        let is_new = event.seen().travelled == 0.0;
        town.steps(&mut event, if is_new { 30 } else { 60 });
        assert!((event.now().place.x() - from.x() - on).abs() < 0.01);
        assert_eq!(event.now().facing.x(), faces);
    }
    assert_eq!(event.now().phase, EventPhase::Running);
}

#[test]
fn it_goes_on_by_a_further_leg_only_while_she_can_watch_it() {
    let mut town = Town::new();
    let (from, end) = (town.past(1, 20.0), town.past(1, 80.0));
    for (far, goes_on) in [
        (tuning::OUT_OF_SIGHT - 5.0, true),
        (tuning::OUT_OF_SIGHT + 5.0, false),
    ] {
        town.put_her(end + Vec2::new(far, 0.0));
        let mut event = town.event(&walker(|_| {}), &[from, end]);
        town.street
            .tell(&mut event, &EventWord::GoOnBy(GoesOnBy::AnyWay));
        *town.says.legs.borrow_mut() = vec![vec![end, end + Vec2::new(50.0, 0.0)]];
        town.steps(&mut event, 62);
        assert_eq!(event.now().phase == EventPhase::Running, goes_on);
        let asked = town.says.asked_for_legs.take();
        if goes_on {
            assert_eq!(
                (asked[0].at, asked[0].heading, asked[0].rule),
                (end, Vec2::RIGHT, GoesOnBy::AnyWay)
            );
            assert!(event.now().place.x() > end.x());
        }
    }
}

#[test]
fn something_put_down_in_its_way_ends_its_route_there_and_one_that_paces_waits() {
    for paces in [false, true] {
        let mut town = Town::new();
        let route = RouteSpec::at(60.0, Kind::AlongStreet);
        let row = walker(|d| d.route = if paces { route.pacing() } else { route });
        let from = town.past(1, 20.0);
        town.put_her(from + Vec2::new(0.0, 60.0));
        let mut event = town.event(&row, &[from, from + Vec2::new(200.0, 0.0)]);
        let ways = &mut town.street.ways;
        let shut = from + Vec2::new(100.0, 0.0);
        ways.shut = vec![Cell::new(
            (shut.x() / ways.tile) as i32,
            (shut.y() / ways.tile) as i32,
        )];
        town.steps(&mut event, 110);
        assert_eq!(event.now().phase == EventPhase::Running, paces);
        assert!(!paces || event.now().place.x() < shut.x());
    }
}

#[test]
fn whoever_stands_for_her_or_waits_or_has_parked_does_not_walk() {
    let mut town = Town::new();
    let (from, to) = (town.past(1, 20.0), town.past(1, 300.0));
    town.put_her(from + Vec2::new(0.0, 90.0));
    let row = car(|d| d.hunting = Some(rows::HuntSpec::letting_out(1)));
    let stands = With(vec![AbilityAsk::StandsForHer]);
    let mut event = town.event_with(&row, &[from, to], &stands);
    town.steps(&mut event, 60);
    assert_eq!(event.now().place, from);
    let warns = walker(|d| d.warning = rows::WarningSpec::lasting(0.5));
    let mut event = town.event(&warns, &[from, to]);
    town.steps(&mut event, 60);
    assert!(
        event.now().place != from,
        "it walks once, or while, it warns"
    );
}

#[test]
fn the_way_ahead_ends_where_one_parks_and_goes_on_past_the_end_for_the_others() {
    let vehicle = VehicleFootprint::of("police_car");
    let at = Vec2::new(800.0, 800.0);
    let way = |parks: bool, points: Vec<Vec2>, travelled: f64, leaves_after: f64| {
        let route = RouteSpec::at(60.0, Kind::AlongStreet);
        let row = car(|d| {
            d.route = if parks {
                route.parking_where_it_arrives()
            } else {
                route
            }
        });
        let mut core = ports::FakeCore::of(&row, at);
        core.heading = Vec2::RIGHT;
        core.travelled = travelled;
        core.walks = points;
        RouteWalk::default().its_way(&core, &vehicle, at, 300.0, leaves_after)
    };
    let straight = vec![at, at + Vec2::new(100.0, 0.0)];
    assert_eq!(way(true, straight.clone(), 0.0, 0.0).length(), 100.0);
    assert_eq!(way(false, straight, 0.0, 0.0).length(), 300.0);
    let corner = vec![at, at + Vec2::new(100.0, 0.0), at + Vec2::new(100.0, 500.0)];
    let ahead = way(false, corner.clone(), 0.0, 0.0);
    assert_eq!(
        (ahead.is_turning_onto(true), ahead.is_turning_onto(false)),
        (true, false)
    );
    assert!(ahead.length() >= 300.0);
    assert!(
        !way(false, corner.clone(), 130.0, 20.0).is_turning_onto(true),
        "it has turned"
    );
    assert!(
        way(false, corner, 130.0, 40.0).is_turning_onto(true),
        "its tail is still in the turn"
    );
}

#[test]
fn it_goes_in_at_its_door_and_is_given_another_way_no_more_than_so_often() {
    let lattice = Town::new().lattice;
    let (up, across) = (lattice.streets(true), lattice.streets(false));
    // The last sidewalk tile under the houses between two streets.
    let door = Cell::new((up.end_of(1) + 3) as i32, across.start_of(1) as i32);
    let mut town = Town::with(|draft| {
        let houses = base::CellRect::new(1, 0, 2, 1);
        let street = base::StreetId {
            junction: Cell::new(1, 0),
            runs_up: false,
        };
        draft.record_power_station(houses, street, base::CellRect::new(door.x, door.y, 1, 1));
    });
    let world: &dyn WorldMap = &town.street.ground;
    let at = world.tile_to_world(door);
    let from = at + Vec2::new(90.0, 0.0);
    town.put_her(from + Vec2::new(0.0, 60.0));
    let mut event = town.event(&walker(|_| {}), &[from, at]);
    let way_in = ports::DoorIn {
        door: at,
        inward: Vec2::UP,
        through: None,
    };
    town.street.tell(&mut event, &EventWord::GoInAt(way_in));
    town.steps(&mut event, 95);
    assert_eq!(event.now().facing, Vec2::UP, "it steps into the doorway");
    // It strides into it too.
    assert!(event.seen().travelled > 93.0, "{}", event.seen().travelled);
    assert_eq!(event.now().place.x(), at.x());
    town.steps(&mut event, 60);
    assert_eq!(event.now().phase, EventPhase::Gone);
}

#[test]
fn each_sort_of_row_walks_its_route_only_while_nothing_of_it_holds_it() {
    let walks = |row: &Rc<EventDef>, set: &dyn Fn(&mut ports::FakeCore)| {
        let mut core = ports::FakeCore::of(row, Vec2::ZERO);
        core.walks = vec![Vec2::ZERO, Vec2::new(90.0, 0.0)];
        set(&mut core);
        goes(&core)
    };
    let waits: &dyn Fn(&mut ports::FakeCore) = &|core| core.is_waiting = true;
    let warns: &dyn Fn(&mut ports::FakeCore) = &|core| core.is_telegraphing = true;
    let parked: &dyn Fn(&mut ports::FakeCore) = &|core| core.has_parked = true;
    let free: &dyn Fn(&mut ports::FakeCore) = &|_| {};
    let still = |d: &mut rows::EventDraft| {
        d.warning = rows::WarningSpec::lasting(2.0).holding_still();
    };
    let plain = walker(still);
    assert!(walks(&plain, free));
    assert!(!walks(&plain, warns));
    assert!(!walks(&plain, parked));
    assert!(!walks(&plain, &|core| core.walks.truncate(1)));
    let chaser = walker(|d| d.pursuit = Some(rows::PursuitSpec::at(70.0)));
    assert!(walks(&chaser, waits), "it walks while it waits");
    assert!(!walks(&chaser, free));
    let looks = car(|d| d.hunting = Some(rows::HuntSpec::letting_out(1)));
    assert!(walks(&looks, free));
    assert!(!walks(&looks, &|core| core.says = vec![AbilityAsk::StandsForHer]));
    let by_a_place = walker(|d| {
        still(d);
        d.set_off_within = 100.0;
    });
    assert!(walks(&by_a_place, warns));
    let waiting = walker(|d| {
        still(d);
        d.notice = Some(rows::NoticeSpec::at(120.0));
    });
    assert!(walks(&waiting, free));
    assert!(!walks(&waiting, waits));
    assert!(!walks(&waiting, warns));
}

#[test]
fn a_walk_given_it_is_walked_from_its_start() {
    let row = walker(|_| {});
    let mut core = ports::FakeCore::of(&row, Vec2::ZERO);
    core.travelled = 40.0;
    let points = vec![Vec2::ZERO, Vec2::new(0.0, 90.0)];
    assert!(RouteWalk::default().hears(&Begin::ItsWalk(points.clone()), &mut core));
    assert_eq!((core.walks, core.travelled), (points, 0.0));
    let mut core = ports::FakeCore::of(&row, Vec2::ZERO);
    assert!(!RouteWalk::default().hears(&Begin::LettingGo, &mut core));
}

#[test]
fn a_further_leg_is_asked_from_its_route_by_the_rule_told_with_where_she_is() {
    let mut town = Town::new();
    let (from, end) = (town.past(1, 20.0), town.past(1, 80.0));
    let her = end + Vec2::new(100.0, 40.0);
    town.put_her(her);
    town.says.berth.set(5.0);
    let row = vehicle("police_car", |_| {});
    let mut event = town.event(&row, &[from, end]);
    town.street
        .tell(&mut event, &EventWord::GoOnBy(GoesOnBy::TheDaysRule));
    town.steps(&mut event, 90);
    let asked = town.says.asked_for_legs.take().remove(0);
    assert!(event.now().place.y() < end.y() - 1.0, "it keeps over");
    assert_eq!((asked.at, asked.her), (end, her));
    assert_eq!(asked.rule, GoesOnBy::TheDaysRule);
}

#[test]
fn one_that_paces_asks_for_no_further_leg() {
    let mut town = Town::new();
    let route = RouteSpec::at(60.0, Kind::AlongStreet).pacing();
    let row = walker(|d| d.route = route);
    let from = town.past(1, 20.0);
    town.put_her(from + Vec2::new(0.0, 60.0));
    let mut event = town.event(&row, &[from, from + Vec2::new(60.0, 0.0)]);
    town.street
        .tell(&mut event, &EventWord::GoOnBy(GoesOnBy::AnyWay));
    town.steps(&mut event, 240);
    assert!(town.says.asked_for_legs.take().is_empty());
    assert_eq!(event.now().phase, EventPhase::Running);
}

#[test]
fn it_is_given_a_way_again_no_more_than_so_often() {
    let mut town = Town::new();
    let row = walker(|_| {});
    let at = town.past(1, 20.0);
    let mut walk = RouteWalk::default();
    let mut core = ports::FakeCore::of(&row, at);
    town.street.around(|around| {
        let city = around.on.ground.city().expect("streets");
        walk.way_in = Some(StationWay::lay(city, mover_for(&row)));
        // Eight times, and no more.
        walk.reroutes = 8;
        assert!(!walk.is_given_a_way_again(&mut core, &around.on));
        assert_eq!(walk.reroutes, 8);
        walk.reroutes = 7;
        walk.is_given_a_way_again(&mut core, &around.on);
        assert_eq!(walk.reroutes, 8);
    });
}

/// The one that steps aside for her has him walk back to the end of his way first.
struct StepsAside(Rc<std::cell::Cell<bool>>);

impl ports::Ability for StepsAside {
    fn kind(&self) -> ports::AbilityKind {
        ports::AbilityKind::Bump
    }
    fn step(&mut self, _: &mut dyn ports::EventCore, _: &mut ports::AroundAnEvent<'_>, _: f64) {}
    fn step_aside(
        &mut self,
        aside: ports::Aside,
        _: &mut dyn ports::EventCore,
        _: &mut ports::AroundAnEvent<'_>,
    ) -> Option<Vec2> {
        match aside {
            ports::Aside::Beside { on_its_way, .. } => Some(on_its_way),
            ports::Aside::GoesBackTo(to) => self.0.get().then_some(to),
            ports::Aside::StepsBack { .. } => None,
        }
    }
}

#[test]
fn one_who_has_stepped_aside_comes_back_to_the_end_of_his_way_before_it_is_over() {
    let mut town = Town::new();
    let from = town.past(1, 20.0);
    town.put_her(from + Vec2::new(0.0, 60.0));
    let row = walker(|_| {});
    let goes_back = Rc::new(std::cell::Cell::new(true));
    let abilities: Vec<Box<dyn ports::Ability>> = vec![
        Box::new(StepsAside(Rc::clone(&goes_back))),
        crate::that_drive_or_leave::make_one_that_drives_or_leaves(
            ports::AbilityKind::RouteWalk,
            &row,
        )
        .expect("one of its"),
    ];
    let mut spawn = crate::the_event::testing::asked(&row);
    spawn.at = from;
    spawn.route = vec![from, from + Vec2::new(30.0, 0.0)];
    let mut event = town.street.spawned(&spawn, abilities);
    town.steps(&mut event, 90);
    assert_eq!(event.now().phase, EventPhase::Running);
    goes_back.set(false);
    town.steps(&mut event, 1);
    assert_ne!(event.now().phase, EventPhase::Running);
}

#[test]
fn a_cyclist_on_course_for_her_will_strike_and_one_passing_wide_will_not() {
    let mut town = Town::new();
    let row = town.street.row(|row| row.id() == "cyclist");
    let from = town.past(1, 20.0);
    town.put_her(from + Vec2::new(150.0, 0.0));
    let mut event = town.event(&row, &[from, from + Vec2::new(900.0, 0.0)]);
    // Past its warning.
    town.steps(&mut event, (row.telegraphs_for() * 60.0) as u32 + 5);
    let ahead = event.now().place + Vec2::new(60.0, 0.0);
    assert!(town.will_strike(&event, ahead));
    assert!(!town.will_strike(&event, ahead + Vec2::new(0.0, 60.0)));
}

#[test]
fn passing_a_loose_dog_costs_more_a_second_than_passing_a_dog_walker() {
    // What each gives her a second while it is near enough to give anything, past its warning.
    let cost = |id: &str| {
        let mut town = Town::new();
        let row = town.street.row(|row| row.id() == id);
        let from = town.past(1, 20.0);
        town.put_her(from + Vec2::new(3000.0, 20.0));
        let mut event = town.event(&row, &[from, from + Vec2::new(900.0, 0.0)]);
        town.steps(&mut event, (row.telegraphs_for() * 60.0) as u32 + 5);
        let her = event.now().place + Vec2::new(150.0, 20.0);
        town.put_her(her);
        let mut given = Vec::new();
        for _ in 0..900 {
            town.steps(&mut event, 1);
            given.push(event.gives_at(&town.street.ground, her, 0.0));
        }
        given.retain(|&now| now > 0.0);
        given.iter().sum::<f64>() / given.len() as f64
    };
    let (loose, walked) = (cost("loose_dog"), cost("dog_walker"));
    assert!(loose > walked && walked > 0.0, "{loose} and {walked}");
}

#[test]
fn a_leg_of_one_place_is_no_leg_and_it_is_over_at_its_end() {
    let mut town = Town::new();
    let (from, end) = (town.past(1, 20.0), town.past(1, 80.0));
    town.put_her(end + Vec2::new(100.0, 0.0));
    let mut event = town.event(&walker(|_| {}), &[from, end]);
    town.street
        .tell(&mut event, &EventWord::GoOnBy(GoesOnBy::AnyWay));
    *town.says.legs.borrow_mut() = vec![vec![end]];
    while town.says.asked_for_legs.borrow().is_empty() {
        town.steps(&mut event, 1);
    }
    // In the step that asks it is over: it does not walk on to one place.
    assert_eq!(event.now().phase, EventPhase::Leaving);
}

#[test]
fn a_long_ones_way_round_a_corner_is_laid_every_few_px_while_its_back_swings_on() {
    let row = vehicle("fire_truck", |_| {});
    let at = Vec2::new(800.0, 800.0);
    let corner = at + Vec2::new(200.0, 0.0);
    // Two short pieces after the corner, then a long one.
    let points = vec![
        at,
        corner,
        corner + Vec2::new(0.0, 6.0),
        corner + Vec2::new(0.0, 12.0),
        corner + Vec2::new(0.0, 400.0),
    ];
    let mut core = ports::FakeCore::of(&row, at);
    core.heading = Vec2::RIGHT;
    core.walks = points;
    let mut walk = RouteWalk::default();
    let lattice = Town::new().lattice;
    walk.pull_its_back_by(TrailingBack::new(*lattice.ground_rule().drawn()));
    let vehicle = VehicleFootprint::of("fire_truck");
    let way = walk.its_way(&core, &vehicle, at, 600.0, 0.0);
    let swung: Vec<_> = (way.pieces().iter())
        .filter(|piece| {
            let heading = piece.heading();
            piece.place(0.0).y() > at.y() && heading.x().abs() > 0.02 && heading.y().abs() > 0.02
        })
        .collect();
    assert!(swung.len() > 8, "{}", swung.len());
    let gaps: Vec<f64> = (swung.windows(2))
        .map(|two| two[1].place(0.0).distance_to(two[0].place(0.0)))
        .collect();
    assert!(
        gaps.iter()
            .all(|gap| (gap - DrivenWay::PLACES_EVERY).abs() < 0.5),
        "{gaps:?}"
    );
}

#[test]
fn what_comes_on_over_her_is_marked_as_its_projection_says() {
    // A cyclist on course for her is marked red, one passing 60 px wide is not.
    let marked = |id: &str, off: f64| {
        let mut town = Town::new();
        let row = town.street.row(|row| row.id() == id);
        let from = town.past(1, 20.0);
        town.put_her(from + Vec2::new(3000.0, 0.0));
        let mut event = town.event(&row, &[from, from + Vec2::new(900.0, 0.0)]);
        town.steps(&mut event, (row.telegraphs_for() * 60.0) as u32 + 1);
        let her = event.now().place + Vec2::new(row.field_reach(), off);
        town.put_her(her);
        town.street.view = ports::SeenGround::around(her);
        town.steps(&mut event, 1);
        let projected = ports::expected_impact(&event, her, None, &town.street.ground);
        (event.seen().caret, projected)
    };
    assert!(
        marked("cyclist", 0.0)
            .0
            .is_some_and(|caret| caret.is_lethal)
    );
    assert!(
        marked("cyclist", 60.0)
            .0
            .is_none_or(|caret| !caret.is_lethal)
    );
    // A crowd of schoolchildren projects more on her line than across the street, and is marked only as that says.
    let (on_line, far) = (
        marked("schoolchildren", 0.0),
        marked("schoolchildren", 96.0),
    );
    assert!(
        on_line.1 > far.1 && on_line.1 > 0.0,
        "{} and {}",
        on_line.1,
        far.1
    );
    assert_eq!(
        on_line.0.is_some(),
        on_line.1 >= tuning::EXPECTED_IMPACT_POINTS
    );
    assert!(far.0.is_none());
    assert!(
        marked("cat_dash", 0.0).0.is_none(),
        "a cat costs too little to be marked"
    );
}

#[test]
fn a_paced_ones_way_ahead_goes_by_the_half_of_the_beat_it_is_on() {
    let row = walker(|d| d.route = RouteSpec::at(60.0, Kind::AlongStreet).pacing());
    let at = Vec2::new(800.0, 800.0);
    let vehicle = VehicleFootprint::of("police_car");
    for (beats, heading) in [(0.25, 1.0), (1.25, -1.0), (1.75, -1.0), (2.25, 1.0)] {
        let mut core = ports::FakeCore::of(&row, at);
        core.walks = vec![at, at + Vec2::new(100.0, 0.0)];
        core.travelled = beats * 100.0;
        core.heading = Vec2::RIGHT;
        let way = RouteWalk::default().its_way(&core, &vehicle, at, 20.0, 0.0);
        assert_eq!(way.pieces()[0].heading().x(), heading, "{beats}");
    }
}

/// One who has the figure step back where the flag says so, and go so far beside its way.
struct Beside(Rc<std::cell::Cell<bool>>, Vec2);

impl ports::Ability for Beside {
    fn kind(&self) -> ports::AbilityKind {
        ports::AbilityKind::Bump
    }
    fn step(&mut self, _: &mut dyn ports::EventCore, _: &mut ports::AroundAnEvent<'_>, _: f64) {}
    fn step_aside(
        &mut self,
        aside: ports::Aside,
        _: &mut dyn ports::EventCore,
        _: &mut ports::AroundAnEvent<'_>,
    ) -> Option<Vec2> {
        match aside {
            ports::Aside::Beside { on_its_way, .. } => Some(on_its_way + self.1),
            ports::Aside::GoesBackTo(_) => None,
            ports::Aside::StepsBack { .. } => self.0.get().then_some(Vec2::ZERO),
        }
    }
}

#[test]
fn it_walks_nowhere_while_it_steps_back_and_as_far_beside_its_way_as_it_has_stepped() {
    let mut town = Town::new();
    let from = town.past(1, 20.0);
    town.put_her(from + Vec2::new(0.0, 60.0));
    let row = walker(|_| {});
    let back = Rc::new(std::cell::Cell::new(true));
    let off = Vec2::new(0.0, -7.0);
    let abilities: Vec<Box<dyn ports::Ability>> = vec![
        Box::new(Beside(Rc::clone(&back), off)),
        crate::that_drive_or_leave::make_one_that_drives_or_leaves(
            ports::AbilityKind::RouteWalk,
            &row,
        )
        .expect("one of its"),
    ];
    let mut spawn = crate::the_event::testing::asked(&row);
    spawn.at = from;
    spawn.route = vec![from, from + Vec2::new(300.0, 0.0)];
    let mut event = town.street.spawned(&spawn, abilities);
    town.steps(&mut event, 60);
    assert_eq!((event.now().place, event.seen().travelled), (from, 0.0));
    back.set(false);
    town.steps(&mut event, 60);
    assert!((event.now().place - from - Vec2::new(60.0, 0.0) - off).length() < 0.01);
}

/// A walk on its own, with a core the test reads.
fn on_a_way(row: &Rc<EventDef>, points: Vec<Vec2>) -> ports::FakeCore {
    let mut core = ports::FakeCore::of(row, points[0]);
    core.heading = Vec2::RIGHT;
    core.walks = points;
    core
}

#[test]
fn a_long_one_come_back_past_a_corner_faces_as_its_back_still_swings() {
    let row = vehicle("fire_truck", |_| {});
    let at = Vec2::new(800.0, 800.0);
    let corner = at + Vec2::new(200.0, 0.0);
    let mut core = on_a_way(&row, vec![at, corner, corner + Vec2::new(0.0, 900.0)]);
    core.travelled = 240.0;
    let mut town = Town::new();
    let mut walk = RouteWalk::default();
    walk.pull_its_back_by(TrailingBack::new(*town.lattice.ground_rule().drawn()));
    town.street
        .around(|around| walk.set_on_its_route(&mut core, &mut around.on));
    assert!(
        core.heading.x() > 0.05 && core.heading.y() > 0.05,
        "{:?}",
        core.heading
    );
}

#[test]
fn a_walk_saves_nothing_and_leaves_one_with_no_way_as_it_is() {
    let mut town = Town::new();
    let row = walker(|_| {});
    let at = town.past(1, 20.0);
    let mut core = ports::FakeCore::of(&row, at);
    core.walks = vec![at];
    let mut walk = RouteWalk::default();
    town.street
        .around(|around| walk.set_on_its_route(&mut core, &mut around.on));
    assert!(core.ended.is_empty());
    assert_eq!(walk.save(&core), None);
    // One come back past the end of its way has ended it.
    core.walks = vec![at, at + Vec2::new(30.0, 0.0)];
    core.travelled = 40.0;
    town.street
        .around(|around| walk.set_on_its_route(&mut core, &mut around.on));
    assert_eq!(core.ended, [ports::CoreWord::RouteEnded]);
}

#[test]
fn one_that_keeps_over_is_set_beside_its_route_and_lays_its_way_from_where_it_is() {
    let row = vehicle("police_car", |_| {});
    let mut town = Town::new();
    let at = town.past(1, 20.0);
    let mut core = on_a_way(&row, vec![at, at + Vec2::new(900.0, 0.0)]);
    let mut berth = CarBerth::default();
    berth.keep(5.0);
    berth.faces(Vec2::RIGHT);
    berth.drives(2000.0);
    let beside = berth.beside();
    assert!(beside != Vec2::ZERO);
    let mut walk = RouteWalk::default();
    walk.keep_over_by(berth);
    core.travelled = 100.0;
    town.street
        .around(|around| walk.set_on_its_route(&mut core, &mut around.on));
    let there = at + Vec2::new(100.0, 0.0) + beside;
    assert!((core.place - there).length() < 0.01, "{:?}", core.place);
    let vehicle = VehicleFootprint::of("police_car");
    let way = walk.its_way(&core, &vehicle, core.place, 300.0, 0.0);
    let first = way.pieces().first().expect("a piece").place(0.0);
    assert!((first - core.place).length() < 0.01, "{first:?}");
}

#[test]
fn the_way_ahead_ends_with_the_leg_it_sees_far_enough_on_and_turns_onto_that_legs_street() {
    let row = car(|_| {});
    let at = Vec2::new(800.0, 800.0);
    let corner = at + Vec2::new(0.0, 100.0);
    let end = corner + Vec2::new(100.0, 0.0);
    let mut core = on_a_way(&row, vec![at, corner, end, end + Vec2::new(0.0, 100.0)]);
    core.heading = Vec2::DOWN;
    let vehicle = VehicleFootprint::of("police_car");
    let mut walk = RouteWalk::default();
    assert_eq!(walk.its_way(&core, &vehicle, at, 50.0, 0.0).length(), 100.0);
    let turned = walk.its_way(&core, &vehicle, at, 150.0, 0.0);
    assert!(turned.is_turning_onto(false) && !turned.is_turning_onto(true));
}

#[test]
fn a_further_leg_is_asked_the_way_it_faces_and_walked_on_from_the_way_it_had() {
    let mut town = Town::new();
    let from = town.past(1, 20.0);
    let end = from + Vec2::new(0.0, 30.0);
    town.put_her(from + Vec2::new(90.0, 0.0));
    let mut event = town.event(&walker(|_| {}), &[from, end]);
    town.street
        .tell(&mut event, &EventWord::GoOnBy(GoesOnBy::AnyWay));
    *town.says.legs.borrow_mut() = vec![vec![end, end + Vec2::new(0.0, 100.0)]];
    town.steps(&mut event, 40);
    assert_eq!(town.says.asked_for_legs.take()[0].heading, Vec2::DOWN);
    assert!(
        (event.seen().travelled - 40.0).abs() < 1e-6,
        "{}",
        event.seen().travelled
    );
}

/// The station's door on a tile under the houses, and the streets with it.
fn with_a_station(door: Cell) -> Town {
    Town::with(|draft| {
        let houses = base::CellRect::new(1, 0, 2, 1);
        let street = base::StreetId {
            junction: Cell::new(1, 0),
            runs_up: false,
        };
        draft.record_power_station(houses, street, base::CellRect::new(door.x, door.y, 1, 1));
    })
}
fn under_the_houses() -> Cell {
    let lattice = Town::new().lattice;
    let (up, across) = (lattice.streets(true), lattice.streets(false));
    Cell::new((up.end_of(1) + 3) as i32, across.start_of(1) as i32)
}
fn goes_in(town: &mut Town, event: &mut crate::Event, door: Vec2) {
    let way_in = ports::DoorIn {
        door,
        inward: Vec2::UP,
        through: None,
    };
    town.street.tell(event, &EventWord::GoInAt(way_in));
}

#[test]
fn stopped_on_its_way_to_the_door_it_comes_to_it_by_another() {
    let door = under_the_houses();
    let mut town = with_a_station(door);
    let at = town.street.ground.tile_to_world(door);
    let from = at + Vec2::new(160.0, 0.0);
    town.put_her(from + Vec2::new(0.0, 60.0));
    let mut event = town.event(&walker(|_| {}), &[from, at]);
    goes_in(&mut town, &mut event, at);
    let shut = door + Cell::new(2, 0);
    (town.street.ground.today).obstruct_tiles(facts::BodyOwner::Garbage(1), &[shut], false);
    let world = town.street.ground.tile_to_world(shut);
    let side = town.street.ways.tile;
    town.street.ways.shut = vec![Cell::new(
        (world.x() / side) as i32,
        (world.y() / side) as i32,
    )];
    town.steps(&mut event, 600);
    assert_eq!(event.now().phase, EventPhase::Gone);
    // It went in at the door: it did not give up and walk away.
    let place = event.now().place;
    assert!(
        place.x() == at.x() && place.y() < at.y(),
        "{place:?} at {at:?}"
    );
}

#[test]
fn one_whose_way_ends_off_its_door_goes_in_nowhere() {
    let door = under_the_houses();
    let mut town = with_a_station(door);
    let at = town.street.ground.tile_to_world(door);
    let from = at + Vec2::new(160.0, 0.0);
    town.put_her(from + Vec2::new(0.0, 60.0));
    let mut event = town.event(&walker(|_| {}), &[from, from - Vec2::new(64.0, 0.0)]);
    goes_in(&mut town, &mut event, at);
    town.steps(&mut event, 90);
    assert_eq!(event.now().phase, EventPhase::Leaving);
}

#[test]
fn at_a_door_with_no_house_beside_it_it_is_gone_as_it_comes_there() {
    // A tile in the middle of the carriageway.
    let lattice = Town::new().lattice;
    let (up, across) = (lattice.streets(true), lattice.streets(false));
    let door = Cell::new((up.end_of(1) + 8) as i32, across.start_of(1) as i32 + 2);
    let mut town = with_a_station(door);
    let at = town.street.ground.tile_to_world(door);
    let from = at + Vec2::new(64.0, 0.0);
    town.put_her(from + Vec2::new(0.0, 60.0));
    let mut event = town.event(&walker(|_| {}), &[from, at]);
    goes_in(&mut town, &mut event, at);
    town.steps(&mut event, 70);
    assert_eq!(event.now().phase, EventPhase::Gone);
}
