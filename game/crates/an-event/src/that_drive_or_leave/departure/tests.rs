use super::*;
use crate::Event;
use crate::that_drive_or_leave::make_one_that_drives_or_leaves;
use crate::that_drive_or_leave::testing::{MAIN, STEP, Town, With, walker};
use ports::{EventWord, LiveEvent};
use rows::RouteSpec;
use std::rc::Rc;

/// Something that stands, 100 px to the left of her, and is over.
fn over(town: &mut Town, says: Vec<AbilityAsk>) -> (Event, Vec2) {
    let at = town.past(1, 60.0);
    town.put_her(at + Vec2::new(100.0, 0.0));
    let row = walker(|d| {
        d.route = RouteSpec::none();
        d.departs_at = 60.0;
    });
    let event = town.event_with(&row, &[at], &With(says));
    (event, at)
}
fn leave_along(way: Vec<Vec2>, speed: Option<f64>, keep_off: CellRect) -> EventWord {
    EventWord::LeaveAlong {
        way,
        speed,
        keep_off,
    }
}
fn run_until_gone(town: &mut Town, event: &mut Event) -> f64 {
    let mut steps = 0;
    while event.now().phase != EventPhase::Gone {
        town.steps(event, 1);
        steps += 1;
        assert!(steps < 6000, "it goes at last");
    }
    f64::from(steps) * STEP
}

/// However it came to leave: "Nothing vanishes while you are looking at it" (`docs/EVENTS.md`, "Going away").
#[test]
fn whoever_leaves_goes_away_from_her_and_is_gone_only_out_of_her_sight() {
    for word in [
        EventWord::Retire,
        EventWord::GiveUpTheChase,
        EventWord::LeaveForACompletedTask,
    ] {
        let mut town = Town::new();
        let (mut event, at) = over(&mut town, Vec::new());
        town.street.tell(&mut event, &word);
        town.steps(&mut event, 60);
        assert!((event.now().place - at + Vec2::new(60.0, 0.0)).length() < 0.01);
        assert_eq!(event.now().facing, -Vec2::RIGHT);
        let took = run_until_gone(&mut town, &mut event);
        assert!(took > LEAVING_GIVES_UP, "{word:?}: {took}");
        let beyond = event.now().row.out_of_sight_beyond();
        let far = event.now().place.distance_to(town.street.her.place);
        assert!(far > beyond && far < beyond + 1.1, "{word:?}: {far}");
    }
}

/// She walks after it as fast as it goes, so it never comes out of her sight; and she stands by one that has no way out.
#[test]
fn one_she_never_loses_sight_of_goes_on_and_one_shut_in_stands_until_she_has_gone() {
    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    town.street.tell(&mut event, &EventWord::Retire);
    for step in 1..=450 {
        town.steps(&mut event, 1);
        town.put_her(event.now().place + Vec2::new(100.0, 0.0));
        assert_eq!(event.now().phase, EventPhase::Leaving, "{step}");
    }
    assert!(at.x() - event.now().place.x() > 400.0);

    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    town.street.ways.out = Some(Vec::new());
    town.street.ways.ends_at = Some(at);
    town.street.tell(&mut event, &EventWord::Retire);
    town.steps(&mut event, 900);
    let now = event.now();
    assert_eq!((now.phase, now.place), (EventPhase::Leaving, at));
    assert!(now.solid.is_none(), "it is no wall");
    let world = &town.street.ground;
    assert_eq!(event.loudest_at(at), 0.0);
    assert!(!event.will_strike(world, &town.street.her));
    town.put_her(at + Vec2::new(event.now().row.out_of_sight_beyond() + 1.0, 0.0));
    town.steps(&mut event, 1);
    assert_eq!(event.now().phase, EventPhase::Gone);
}

/// The main road alone goes on past the map, by the tunnel and the bridge.
#[test]
fn what_goes_by_the_road_leaves_the_city_by_the_main_road_and_by_no_other_edge() {
    let by = |tile: base::TileType| {
        walker(move |d| {
            d.route = RouteSpec::at(120.0, rows::route_spec::Kind::AlongStreet);
            d.ground(&[tile]);
        })
    };
    let (car, on_foot) = (by(base::TileType::Road), by(base::TileType::Sidewalk));
    for (row, corridor, goes_out) in [
        (&car, MAIN, true),
        (&car, MAIN + 1, false),
        (&on_foot, MAIN, false),
    ] {
        let mut town = Town::new();
        let up = town.lattice.streets(true);
        let lane =
            facts::CrowdLanes::lane_center(up, corridor, facts::CrowdLanes::road_lane(up, 1.0));
        let world: &dyn WorldMap = &town.street.ground;
        let edge = world.world_size().y();
        let from = Vec2::new(lane, edge - 60.0);
        let end = Vec2::new(lane, edge - 16.0);
        town.put_her(from - Vec2::new(60.0, 100.0));
        let mut event = town.event(row, &[from, end]);
        let mut headings = Vec::new();
        while event.now().phase != EventPhase::Leaving {
            town.steps(&mut event, 1);
        }
        // The map ends here, and nobody is let past it.
        town.street.ways.ends_at = Some(event.now().place);
        while event.now().phase != EventPhase::Gone && headings.len() < 600 {
            town.steps(&mut event, 1);
            headings.push(event.now().facing);
        }
        let went = event.now().place;
        assert_eq!(went.y() > edge + 300.0, goes_out, "{corridor}: {went:?}");
        if goes_out {
            assert!(headings.iter().all(|way| *way == Vec2::DOWN), "straight on");
            assert_eq!(event.now().phase, EventPhase::Gone);
        }
    }
}

#[test]
fn it_walks_the_way_it_is_given_at_its_speed_and_then_one_of_its_own() {
    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    let corner = at + Vec2::new(0.0, 60.0);
    let way = vec![corner, corner + Vec2::new(60.0, 0.0)];
    town.street.tell(
        &mut event,
        &leave_along(way.clone(), Some(120.0), CellRect::default()),
    );
    assert_eq!(event.now().way_left, way);
    town.steps(&mut event, 45);
    assert!((event.now().place - corner - Vec2::new(30.0, 0.0)).length() < 0.01);
    assert_eq!(
        (event.now().facing, event.now().way_left.len()),
        (Vec2::RIGHT, 1)
    );
    let planned = corner + Vec2::new(60.0, 400.0);
    town.street.ways.out = Some(vec![planned]);
    town.steps(&mut event, 30);
    assert_eq!(event.now().facing, Vec2::DOWN);
    // A way with no place in it is planned at once.
    let (mut event, at) = over(&mut town, Vec::new());
    town.street.ways.out = Some(vec![at + Vec2::new(0.0, 500.0)]);
    town.street.tell(
        &mut event,
        &leave_along(Vec::new(), None, CellRect::default()),
    );
    town.steps(&mut event, 60);
    assert!((event.now().place - at - Vec2::new(0.0, 60.0)).length() < 0.01);
}

#[test]
fn it_never_enters_the_ground_it_keeps_off_and_looks_round_where_it_is_shut_in() {
    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    town.street.ways.out = Some(Vec::new());
    let world: &dyn WorldMap = &town.street.ground;
    let tile = world.world_to_tile(at);
    let keep_off = CellRect::new(tile.x - 1, tile.y - 4, 1, 9);
    town.street
        .tell(&mut event, &leave_along(vec![at], None, keep_off));
    for _ in 0..120 {
        town.steps(&mut event, 1);
        let world: &dyn WorldMap = &town.street.ground;
        assert!(!holds_tile(
            keep_off,
            world.world_to_tile(event.now().place)
        ));
    }
    let along = (event.now().place - at).length();
    assert!(along > 25.0, "along it: {along}");

    let (mut event, at) = over(&mut town, Vec::new());
    let side = town.street.ways.tile;
    let shut = Cell::new((at.x() / side) as i32 - 1, (at.y() / side) as i32);
    town.street.ways.shut = vec![shut];
    town.street.ways.out = Some(vec![at + Vec2::new(0.0, 300.0)]);
    town.street.tell(&mut event, &EventWord::Retire);
    town.steps(&mut event, (LOOKS_ROUND_AFTER / STEP) as u32 + 120);
    assert!(event.now().facing.y() > 0.99, "round what it stood at");
}

#[test]
fn a_tile_lies_in_a_rectangle_but_for_its_far_edges() {
    let rect = CellRect::new(2, 3, 2, 1);
    let holds = |x, y| holds_tile(rect, Cell::new(x, y));
    assert!(holds(2, 3) && holds(3, 3));
    assert!(!holds(1, 3) && !holds(4, 3) && !holds(2, 2) && !holds(2, 4));
    let around = around_the_tiles(&[Cell::new(5, 1), Cell::new(2, 4)]);
    assert_eq!(around, CellRect::new(2, 1, 4, 4));
}

#[test]
fn it_goes_on_by_legs_two_a_step_at_the_most_and_faces_along_the_last() {
    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    // What is leaving asks its legs by no rule of the day, whatever it went on by while it was live.
    town.street
        .tell(&mut event, &EventWord::GoOnBy(GoesOnBy::TheDaysRule));
    let end = at + Vec2::new(0.0, 60.0);
    *town.says.legs.borrow_mut() = vec![vec![at, end]];
    town.street.tell(&mut event, &EventWord::Retire);
    town.steps(&mut event, 60);
    assert_eq!((event.now().place, event.now().facing), (end, Vec2::DOWN));
    let asked = town.says.asked_for_legs.take();
    assert_eq!((asked[0].at, asked[0].rule), (at, GoesOnBy::AnyWay));
    let her = town.street.her.place;
    assert_eq!((asked[0].heading, asked[0].her), (-Vec2::RIGHT, her));
    run_until_gone(&mut town, &mut event);
    // Where no leg goes on it plans a way of its own, and asks for none while it has that.
    assert_eq!(town.says.asked_for_legs.take().len(), 1);
}

/// Every field of what is saved, as it stands in the middle of a way out, comes back.
#[test]
fn a_departure_is_saved_whole() {
    let row = walker(|_| {});
    let mut core = ports::FakeCore::of(&row, Vec2::ZERO);
    assert_eq!(Departure::default().save(&core), None);
    let was = Departure {
        begun: true,
        told_to_go: true,
        leaving_for: 1.5,
        stood_for: 0.25,
        stands_for: 0.75,
        way: vec![Vec2::new(1.0, 2.0)],
        way_on: vec![Vec2::new(3.0, 4.0), Vec2::new(5.0, 6.0)],
        avoids: CellRect::new(1, 2, 3, 4),
        walks_a_way: true,
        way_speed: 90.0,
        goes_on_by: GoesOnBy::ItsRouteAlone,
    };
    let state = was.save(&core).expect("it has begun");
    let mut town = Town::new();
    let mut again = Departure::default();
    town.street
        .around(|around| again.restore(&state, &mut core, &mut around.on));
    let all = |of: &Departure| {
        (
            (of.begun, of.walks_a_way, of.avoids),
            (of.leaving_for, of.stood_for, of.stands_for, of.way_speed),
            (of.way.clone(), of.way_on.clone()),
        )
    };
    assert_eq!(all(&again), all(&was));
}

#[test]
fn told_to_face_her_it_turns_to_her_and_says_so_until_it_has_stood_its_time() {
    let row = walker(|_| {});
    let at = Vec2::new(500.0, 500.0);
    let her = HerNow::standing(at + Vec2::new(0.0, 80.0), Vec2::RIGHT);
    let mut town = Town::new();
    let mut core = ports::FakeCore::of(&row, at);
    core.heading = Vec2::RIGHT;
    let mut leaving = Departure::default();
    assert!(!leaving.says(AbilityAsk::IsFacingHer));
    town.street.around(|around| {
        let on = &mut around.on;
        assert!(leaving.begin(&Begin::FacingHerFirst(1.0), &mut core, Some(&her), on));
    });
    assert_eq!(core.heading, Vec2::DOWN);
    assert!(leaving.says(AbilityAsk::IsFacingHer));
    assert!(!leaving.says(AbilityAsk::RunsItsRoute));
    town.street.around(|around| {
        leaving.step_leaving(&mut core, around, 2.0);
    });
    assert!(!leaving.says(AbilityAsk::IsFacingHer));
}

#[test]
fn a_completed_task_turns_it_from_her_and_one_no_longer_leaving_starts_over() {
    let row = walker(|_| {});
    let at = Vec2::new(500.0, 500.0);
    let her = HerNow::standing(at + Vec2::new(80.0, 0.0), Vec2::RIGHT);
    let mut town = Town::new();
    let mut core = ports::FakeCore::of(&row, at);
    let mut leaving = Departure::default();
    town.street.around(|around| {
        let on = &mut around.on;
        assert!(leaving.begin(&Begin::LeavingACompletedTask, &mut core, Some(&her), on));
        assert_eq!(core.heading, -Vec2::RIGHT);
        assert!(leaving.save(&core).is_some());
        assert!(leaving.begin(&Begin::NoLongerLeaving, &mut core, Some(&her), on));
    });
    assert_eq!(leaving.save(&core), None);
}

/// A barrier a guard has walked out of: the ground under its band, and whether the far guard was told to go.
struct Band(Vec<Cell>, Rc<std::cell::Cell<bool>>);

impl Ability for Band {
    fn kind(&self) -> AbilityKind {
        AbilityKind::BarrierPost
    }
    fn step(&mut self, _: &mut dyn EventCore, _: &mut AroundAnEvent<'_>, _: f64) {}
    fn says(&self, ask: AbilityAsk) -> bool {
        ask == AbilityAsk::HasLeftItsBody
    }
    fn tiles_under_the_band(&self) -> Vec<Cell> {
        self.0.clone()
    }
    fn begin(
        &mut self,
        what: &Begin,
        _: &mut dyn EventCore,
        _: Option<&HerNow>,
        _: &mut GroundAndPlans<'_>,
    ) -> bool {
        let far_goes = matches!(what, Begin::TheFarGuardGoes);
        self.1.set(self.1.get() || far_goes);
        far_goes
    }
}

#[test]
fn a_guard_who_leaves_his_barrier_takes_the_far_one_along_and_keeps_off_the_band() {
    let mut town = Town::new();
    let at = town.past(1, 60.0);
    town.put_her(at + Vec2::new(100.0, 0.0));
    let tile = town.street.ground.world_to_tile(at);
    // The band lies on the side away from her.
    let band = vec![tile + Cell::new(-2, -1), tile + Cell::new(-2, 1)];
    let told = Rc::new(std::cell::Cell::new(false));
    // One that has left its barrier goes at the pace it chases at.
    let row = walker(|d| {
        d.route = RouteSpec::none();
        d.pursuit = Some(rows::PursuitSpec::at(70.0));
    });
    let departs = make_one_that_drives_or_leaves(AbilityKind::Departure, &row).expect("one of its");
    let abilities: Vec<Box<dyn Ability>> =
        vec![departs, Box::new(Band(band.clone(), Rc::clone(&told)))];
    let mut spawn = crate::the_event::testing::asked(&row);
    spawn.at = at;
    let mut event = town.street.spawned(&spawn, abilities);
    town.street.ways.out = Some(Vec::new());
    town.street.tell(&mut event, &EventWord::Retire);
    town.steps(&mut event, 1);
    assert!(told.get());
    let keeps_off = around_the_tiles(&band);
    let asked = town.street.ways.asked_out.take();
    let her = town.street.her.place;
    assert_eq!(asked[0], (at, her, tuning::OUT_OF_SIGHT, keeps_off));
    for _ in 0..200 {
        town.steps(&mut event, 1);
        let on = town.street.ground.world_to_tile(event.now().place);
        assert!(!holds_tile(keeps_off, on));
    }
}

#[test]
fn one_that_slides_along_something_keeps_its_way_while_it_still_makes_ground() {
    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    town.street.tell(&mut event, &EventWord::Retire);
    // A step gets nine tenths of what it wants, along the way it goes.
    let step = 60.0 * STEP;
    for _ in 0..60 {
        let from = event.now().place;
        town.street.ways.ends_at = Some(from - Vec2::new(step * 0.9, 0.0));
        town.steps(&mut event, 1);
        // It strides as far as it moved and no further.
        assert!((event.seen().covered_last_step - step * 0.9).abs() < 1e-3);
    }
    town.street.ways.ends_at = None;
    assert_eq!(event.now().facing, -Vec2::RIGHT);
    assert!(at.x() - event.now().place.x() > 50.0);
}

#[test]
fn one_that_paces_leaves_away_from_her_when_its_task_is_done_on_either_half_of_its_beat() {
    for steps in [30, 90] {
        let mut town = Town::new();
        let from = town.past(1, 100.0);
        town.put_her(from + Vec2::new(30.0, 60.0));
        let row =
            walker(|d| d.route = RouteSpec::at(60.0, rows::route_spec::Kind::AlongStreet).pacing());
        let mut event = town.event(&row, &[from, from + Vec2::new(60.0, 0.0)]);
        town.steps(&mut event, steps);
        town.street
            .tell(&mut event, &EventWord::LeaveForACompletedTask);
        let away = (event.now().place - town.street.her.place).normalized();
        assert!(event.now().facing.distance_to(away) < 0.01, "{steps}");
    }
}

#[test]
fn it_looks_round_after_half_a_second_of_making_no_ground() {
    for (held, looks) in [(28, false), (33, true)] {
        let mut town = Town::new();
        let (mut event, at) = over(&mut town, Vec::new());
        town.street.ways.out = Some(vec![at + Vec2::new(0.0, 300.0)]);
        town.street.tell(&mut event, &EventWord::Retire);
        // A step gets a tenth of what it wants, which is no ground made.
        for _ in 0..held {
            let from = event.now().place;
            town.street.ways.ends_at = Some(from - Vec2::new(0.1, 0.0));
            town.steps(&mut event, 1);
        }
        town.street.ways.ends_at = None;
        town.steps(&mut event, 5);
        assert_eq!(event.now().facing.y() > 0.9, looks, "{held}");
    }
}

#[test]
fn while_she_is_nobodys_it_is_gone_after_its_six_seconds() {
    let row = walker(|_| {});
    let mut town = Town::new();
    let mut core = ports::FakeCore::of(&row, Vec2::new(500.0, 500.0));
    let mut leaving = Departure {
        begun: true,
        leaving_for: LEAVING_GIVES_UP,
        ..Departure::default()
    };
    town.street.around(|around| {
        around.her = None;
        leaving.step_leaving(&mut core, around, STEP);
    });
    assert_eq!(core.phase, EventPhase::Gone);
}

#[test]
fn what_it_trails_behind_it_counts_before_it_is_gone() {
    let mut town = Town::new();
    let row = town
        .street
        .row(|row| row.out_of_sight_beyond() > tuning::OUT_OF_SIGHT + 40.0);
    let at = town.past(1, 60.0);
    town.put_her(at + Vec2::new(100.0, 0.0));
    let departs = make_one_that_drives_or_leaves(AbilityKind::Departure, &row).expect("one of its");
    let mut spawn = crate::the_event::testing::asked(&row);
    spawn.at = at;
    let mut event = town.street.spawned(&spawn, vec![departs]);
    town.street
        .tell(&mut event, &EventWord::LeaveForACompletedTask);
    let mut last = 0.0;
    while event.now().phase != EventPhase::Gone {
        town.steps(&mut event, 1);
        last = event.now().place.distance_to(town.street.her.place);
        assert!(last < 3000.0);
    }
    assert!(last > row.out_of_sight_beyond(), "{last}");
}

#[test]
fn once_it_has_faced_her_it_turns_away() {
    let row = walker(|_| {});
    let at = Vec2::new(500.0, 500.0);
    let her = HerNow::standing(at + Vec2::new(0.0, 80.0), Vec2::RIGHT);
    let mut town = Town::new();
    let mut core = ports::FakeCore::of(&row, at);
    let mut leaving = Departure::default();
    town.street.her = her.clone();
    town.street.around(|around| {
        let on = &mut around.on;
        leaving.begin(&Begin::FacingHerFirst(1.0), &mut core, Some(&her), on);
        leaving.step_leaving(&mut core, around, 2.0);
    });
    assert_eq!(core.heading, Vec2::UP);
}

#[test]
fn walled_off_straight_away_it_goes_along_the_side_that_takes_it_farther() {
    for (her_off, down) in [(-20.0, true), (20.0, false)] {
        let mut town = Town::new();
        let at = town.past(1, 60.0);
        town.put_her(at + Vec2::new(-100.0, her_off));
        let row = walker(|d| {
            d.route = RouteSpec::none();
            d.departs_at = 60.0;
        });
        let mut event = town.event_with(&row, &[at], &With(Vec::new()));
        town.street.ways.out = Some(Vec::new());
        let side = town.street.ways.tile;
        let column = (at.x() / side) as i32;
        let row_of = (at.y() / side) as i32;
        // Every tile of the column to the right of her is shut.
        town.street.ways.shut = (-9..10)
            .map(|off| Cell::new(column + 1, row_of + off))
            .collect();
        town.street.tell(
            &mut event,
            &leave_along(Vec::new(), None, CellRect::default()),
        );
        town.steps(&mut event, 200);
        assert_eq!(event.now().place.y() > at.y(), down, "{her_off}");
        assert!(event.now().facing.y().abs() > 0.9, "along the wall");
    }
}

#[test]
fn it_walks_two_legs_in_a_step_where_one_is_shorter_than_the_step() {
    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    town.street
        .tell(&mut event, &EventWord::GoOnBy(GoesOnBy::AnyWay));
    let short = at + Vec2::new(0.0, 0.25);
    *town.says.legs.borrow_mut() = vec![vec![short, short + Vec2::new(0.0, 90.0)], vec![at, short]];
    town.street.tell(&mut event, &EventWord::Retire);
    town.steps(&mut event, 1);
    assert_eq!(town.says.asked_for_legs.take().len(), 2);
    assert!((event.now().place.y() - at.y() - 1.0).abs() < 0.01);
}

#[test]
fn one_leaving_by_further_legs_is_held_to_her_sight_and_not_to_the_backstop() {
    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    town.street
        .tell(&mut event, &EventWord::GoOnBy(GoesOnBy::AnyWay));
    // To and fro beside her.
    let below = at + Vec2::new(0.0, 60.0);
    *town.says.legs.borrow_mut() = (0..30)
        .map(|leg| {
            if leg % 2 == 0 {
                vec![below, at]
            } else {
                vec![at, below]
            }
        })
        .collect();
    town.street.tell(&mut event, &EventWord::Retire);
    town.steps(&mut event, (LEAVING_GIVES_UP / STEP) as u32 + 120);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    town.put_her(at + Vec2::new(tuning::OUT_OF_SIGHT + 200.0, 0.0));
    town.steps(&mut event, 2);
    assert_eq!(event.now().phase, EventPhase::Gone);
}

/// What comes back is told to go anew, as the first time: the word is no second one that chooses it a way.
#[test]
fn saved_while_it_leaves_by_any_way_and_come_back_it_begins_to_go_anew() {
    let row = walker(|d| d.route = RouteSpec::none());
    let at = Vec2::new(500.0, 500.0);
    let her = HerNow::standing(at + Vec2::new(80.0, 0.0), Vec2::RIGHT);
    let go = |way: Vec<Vec2>, speed: Option<f64>| Begin::Leaving {
        way,
        speed,
        keep_off: CellRect::default(),
    };
    let plain = || go(Vec::new(), None);
    let ways: [(&str, Vec<Begin>, Vec<AbilityAsk>); 6] = [
        ("as it can", vec![plain()], Vec::new()),
        (
            "by a way",
            vec![plain(), go(vec![at + Vec2::new(0.0, 90.0)], Some(90.0))],
            Vec::new(),
        ),
        (
            "for a task",
            vec![plain(), Begin::LeavingACompletedTask],
            Vec::new(),
        ),
        (
            "facing her",
            vec![plain(), Begin::FacingHerFirst(1.0)],
            Vec::new(),
        ),
        (
            "back to the vehicle",
            vec![plain()],
            vec![AbilityAsk::WalksBack],
        ),
        (
            "out of his barrier",
            vec![plain()],
            vec![AbilityAsk::HasLeftItsBody],
        ),
    ];
    for (name, told, says) in ways {
        let mut town = Town::new();
        let mut core = ports::FakeCore::of(&row, at);
        core.says = says;
        let mut was = Departure::default();
        town.street.around(|around| {
            for word in &told {
                was.begin(word, &mut core, Some(&her), &mut around.on);
            }
        });
        was.leaving_for = 2.0;
        was.stood_for = 0.3;
        let state = was.save(&core).expect("it has begun");
        let mut again = Departure::default();
        core.heading = Vec2::RIGHT;
        town.street
            .around(|around| again.restore(&state, &mut core, &mut around.on));
        let way = again.way.clone();
        town.street.around(|around| {
            again.begin(&plain(), &mut core, Some(&her), &mut around.on);
        });
        assert_eq!(core.heading, -Vec2::RIGHT, "{name}: it turns away");
        // A barrier's guard plans a way of his own as he begins; every other keeps the one it came back with.
        if name != "out of his barrier" {
            assert_eq!(again.way, way, "{name}");
            assert_eq!(again.walks_a_way, was.walks_a_way, "{name}");
        }
        assert_eq!((again.leaving_for, again.stood_for), (0.0, 0.0), "{name}");
    }
}

#[test]
fn what_goes_straight_away_from_her_strides_as_far_as_it_moves() {
    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    // No way out is found, so it goes straight away.
    town.street.ways.out = Some(Vec::new());
    town.street.tell(
        &mut event,
        &leave_along(Vec::new(), None, CellRect::default()),
    );
    town.steps(&mut event, 1);
    let moved = event.now().place.distance_to(at);
    assert!((moved - 1.0).abs() < 1e-3, "{moved}");
    assert!((event.seen().covered_last_step - moved).abs() < 1e-6);
}

/// A departure told the plain way, for what is asked of the ability alone.
fn plain_leaving() -> Begin {
    Begin::Leaving {
        way: Vec::new(),
        speed: None,
        keep_off: CellRect::default(),
    }
}

/// What a guard back at his barrier keeps: the way he was given, its pace and how he goes on.
#[test]
fn one_no_longer_leaving_keeps_the_way_it_had_and_how_it_goes_on() {
    let row = walker(|d| d.route = RouteSpec::none());
    let at = Vec2::new(500.0, 500.0);
    let planned = vec![at + Vec2::new(0.0, 40.0)];
    let mut town = Town::new();
    let mut core = ports::FakeCore::of(&row, at);
    let mut leaving = Departure::default();
    leaving.way_on.clone_from(&planned);
    town.street.around(|around| {
        let on = &mut around.on;
        let way = Begin::Leaving {
            way: vec![at + Vec2::new(0.0, 90.0)],
            speed: Some(90.0),
            keep_off: CellRect::default(),
        };
        leaving.begin(&way, &mut core, None, on);
        leaving.way_on.clone_from(&planned);
        leaving.begin(&Begin::NoLongerLeaving, &mut core, None, on);
    });
    assert_eq!(leaving.way, [at + Vec2::new(0.0, 90.0)]);
    assert_eq!(
        (leaving.way_on.clone(), leaving.leaves_at(&core)),
        (planned, Some(90.0))
    );
    assert!(!leaving.walks_a_way);
    // Told how it goes on before it was stood again, it still goes on so: it starts to walk a way, the old one dropped.
    town.street.around(|around| {
        let on = &mut around.on;
        leaving.begin(&Begin::GoingOnBy(GoesOnBy::AnyWay), &mut core, None, on);
        leaving.begin(&Begin::NoLongerLeaving, &mut core, None, on);
        leaving.begin(&plain_leaving(), &mut core, None, on);
    });
    assert!(leaving.walks_a_way);
    assert!(leaving.way.is_empty() && leaving.way_on.is_empty());
}

#[test]
fn a_guard_out_of_his_barrier_walks_a_way_of_his_own_for_as_long_as_she_could_watch() {
    let row = walker(|d| d.route = RouteSpec::none());
    let at = Vec2::new(500.0, 500.0);
    let her = HerNow::standing(at + Vec2::new(80.0, 0.0), Vec2::RIGHT);
    let mut town = Town::new();
    town.street.her = her.clone();
    town.street.ways.out = Some(Vec::new());
    let mut core = ports::FakeCore::of(&row, at);
    core.says = vec![AbilityAsk::HasLeftItsBody];
    // A way left from before he stood at his barrier.
    let mut leaving = Departure {
        way: vec![at],
        way_on: vec![at],
        ..Departure::default()
    };
    town.street.around(|around| {
        leaving.begin(&plain_leaving(), &mut core, Some(&her), &mut around.on);
    });
    assert!(leaving.way.is_empty() && leaving.way_on.is_empty());
    leaving.leaving_for = LEAVING_GIVES_UP;
    town.street
        .around(|around| leaving.step_leaving(&mut core, around, STEP));
    assert!(
        leaving.begun && leaving.walks_a_way,
        "it has not stood again"
    );
}

/// A departure that walks a way, for what is asked of the ability alone: she stands to its right.
fn walking(way: Vec<Vec2>, speed: f64) -> (Town, ports::FakeCore, Departure) {
    let row = walker(|d| d.route = RouteSpec::none());
    let at = Vec2::new(500.0, 500.0);
    let mut town = Town::new();
    town.street.her = HerNow::standing(at + Vec2::new(80.0, 0.0), Vec2::RIGHT);
    let mut core = ports::FakeCore::of(&row, at);
    let mut leaving = Departure::default();
    let her = town.street.her.clone();
    let way = Begin::Leaving {
        way: way.iter().map(|&off| at + off).collect(),
        speed: Some(speed),
        keep_off: CellRect::default(),
    };
    town.street.around(|around| {
        leaving.begin(&plain_leaving(), &mut core, Some(&her), &mut around.on);
        leaving.begin(&way, &mut core, Some(&her), &mut around.on);
    });
    (town, core, leaving)
}
fn goes(town: &mut Town, core: &mut ports::FakeCore, leaving: &mut Departure, seconds: f64) {
    town.street
        .around(|around| leaving.step_leaving(core, around, seconds));
}

#[test]
fn a_place_of_a_given_way_reached_to_the_digit_turns_no_one_who_goes_on_by_no_leg() {
    let (mut town, mut core, mut leaving) = walking(vec![Vec2::new(0.0, 1.0)], 60.0);
    let faced = core.heading;
    goes(&mut town, &mut core, &mut leaving, STEP);
    assert_eq!(core.heading, faced);
}

#[test]
fn a_leg_is_asked_from_the_way_the_leg_before_it_went() {
    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    town.street
        .tell(&mut event, &EventWord::GoOnBy(GoesOnBy::AnyWay));
    let short = at + Vec2::new(0.0, 0.25);
    // The first ends to the digit inside the step, so only the way it went says how it faces.
    *town.says.legs.borrow_mut() = vec![Vec::new(), vec![at, short]];
    town.street.tell(&mut event, &EventWord::Retire);
    town.steps(&mut event, 1);
    let asked = town.says.asked_for_legs.take();
    assert_eq!((asked.len(), asked[1].heading), (2, Vec2::DOWN));
}

#[test]
fn a_leg_of_one_place_is_asked_for_once_a_step() {
    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    town.street
        .tell(&mut event, &EventWord::GoOnBy(GoesOnBy::AnyWay));
    *town.says.legs.borrow_mut() = vec![vec![at], vec![at]];
    town.street.tell(&mut event, &EventWord::Retire);
    town.steps(&mut event, 1);
    assert_eq!(town.says.asked_for_legs.take().len(), 1);
}

#[test]
fn with_nobody_there_a_leg_is_asked_from_nobody_and_it_goes_on_by_its_heading() {
    let (mut town, mut core, mut leaving) = walking(Vec::new(), 60.0);
    leaving.goes_on_by = GoesOnBy::AnyWay;
    core.heading = Vec2::UP;
    let from = core.place;
    town.street.around(|around| {
        around.her = None;
        leaving.step_leaving(&mut core, around, STEP);
    });
    let asked = town.says.asked_for_legs.take();
    assert!(!asked[0].her.is_finite());
    assert!((core.place - from - Vec2::UP).length() < 0.001);
}

#[test]
fn past_the_end_of_its_way_it_plans_one_and_walks_that_to_its_end() {
    let (mut town, mut core, mut leaving) = walking(Vec::new(), 60.0);
    let from = core.place;
    let turn = from + Vec2::new(0.0, 5.0);
    town.street.ways.out = Some(vec![turn, turn + Vec2::new(0.0, 500.0)]);
    goes(&mut town, &mut core, &mut leaving, 1.0);
    town.street.ways.out = Some(vec![from]);
    goes(&mut town, &mut core, &mut leaving, 1.0);
    assert!((core.place - from - Vec2::new(0.0, 120.0)).length() < 0.01);
    assert_eq!(town.street.ways.asked_out.take().len(), 1);
}

#[test]
fn where_no_way_leads_on_it_goes_straight_away_from_her_and_not_on_as_it_faced() {
    let (mut town, mut core, mut leaving) = walking(vec![Vec2::new(0.0, 60.0)], 60.0);
    town.street.ways.out = Some(Vec::new());
    goes(&mut town, &mut core, &mut leaving, 0.5);
    assert_eq!(core.heading, Vec2::DOWN);
    let end = core.place + Vec2::new(0.0, 30.0);
    goes(&mut town, &mut core, &mut leaving, 1.0);
    let away = (end - town.street.her.place).normalized();
    assert!(core.heading.distance_to(away) < 0.001, "{:?}", core.heading);
}

#[test]
fn a_way_something_solid_stands_across_is_given_up_where_it_stops() {
    let (mut town, mut core, mut leaving) = walking(vec![Vec2::new(0.0, 200.0)], 60.0);
    let from = core.place;
    town.street.ways.out = Some(Vec::new());
    town.street.ways.ends_at = Some(from);
    goes(&mut town, &mut core, &mut leaving, STEP);
    assert!(leaving.way.is_empty());
}

#[test]
fn it_stands_facing_her_for_the_time_it_is_told_and_no_shorter() {
    let (mut town, mut core, mut leaving) = walking(Vec::new(), 60.0);
    let her = town.street.her.clone();
    town.street.around(|around| {
        leaving.begin(
            &Begin::FacingHerFirst(1.0),
            &mut core,
            Some(&her),
            &mut around.on,
        );
    });
    goes(&mut town, &mut core, &mut leaving, 0.6);
    assert!(leaving.says(AbilityAsk::IsFacingHer));
    goes(&mut town, &mut core, &mut leaving, 0.6);
    assert!(!leaving.says(AbilityAsk::IsFacingHer));
}

#[test]
fn a_man_with_no_way_back_to_his_door_walks_off_until_he_is_out_of_her_sight() {
    let row = walker(|d| d.route = RouteSpec::none());
    let mut town = Town::new();
    let mut core = ports::FakeCore::of(&row, Vec2::new(500.0, 500.0));
    core.says = vec![AbilityAsk::WalksBack];
    let mut leaving = Departure::default();
    let beyond = row.out_of_sight_beyond();
    for (away, ends_as) in [
        (beyond - 100.0, EventPhase::Leaving),
        (beyond + 100.0, EventPhase::Gone),
    ] {
        town.street.her = HerNow::standing(core.place + Vec2::new(away, 0.0), Vec2::RIGHT);
        town.street.around(|around| {
            leaving.begin(&plain_leaving(), &mut core, around.her, &mut around.on);
            core.phase = EventPhase::Leaving;
            leaving.step_leaving(&mut core, around, STEP);
        });
        assert_eq!(core.phase, ends_as);
        assert!(leaving.walks_a_way);
    }
}

#[test]
fn ground_made_starts_the_half_second_over() {
    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    town.street.ways.out = Some(vec![at + Vec2::new(0.0, 300.0)]);
    town.street.tell(&mut event, &EventWord::Retire);
    for held in [true, false, true] {
        for _ in 0..20 {
            let from = event.now().place;
            town.street.ways.ends_at = held.then(|| from - Vec2::new(0.1, 0.0));
            town.steps(&mut event, 1);
        }
    }
    assert_eq!(event.now().facing, -Vec2::RIGHT);
}

#[test]
fn with_no_step_left_to_it_it_looks_round_at_once() {
    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    town.street.ways.out = Some(vec![at + Vec2::new(0.0, 300.0)]);
    town.street.tell(&mut event, &EventWord::Retire);
    town.street.ways.ends_at = Some(at);
    town.steps(&mut event, 1);
    town.street.ways.ends_at = None;
    town.steps(&mut event, 1);
    assert_eq!(event.now().facing, Vec2::DOWN);
}

#[test]
fn a_step_of_no_time_shuts_nothing() {
    let row = walker(|d| {
        d.route = RouteSpec::none();
        d.departs_at = 60.0;
    });
    let mut town = Town::new();
    let mut core = ports::FakeCore::of(&row, Vec2::new(500.0, 500.0));
    core.heading = Vec2::LEFT;
    let mut leaving = Departure::default();
    town.street
        .around(|around| leaving.step_leaving(&mut core, around, 0.0));
    assert!(!leaving.walks_a_way);
}

#[test]
fn it_looks_round_in_the_step_it_is_shut_in_and_keeps_to_the_way_it_then_plans() {
    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    let corner = at + Vec2::new(0.0, 10.0);
    town.street.ways.out = Some(vec![corner, corner + Vec2::new(100.0, 0.0)]);
    town.street.tell(&mut event, &EventWord::Retire);
    town.street.ways.stops_once.set(Some(at));
    town.steps(&mut event, 1);
    assert!((event.now().place - at - Vec2::new(0.0, 1.0)).length() < 0.01);
    town.steps(&mut event, 30);
    assert_eq!(event.now().facing, Vec2::RIGHT);
}

#[test]
fn one_that_is_shut_in_drops_the_way_it_had_and_plans_none_with_nobody_there() {
    for has_her in [true, false] {
        let row = walker(|d| {
            d.route = RouteSpec::none();
            d.departs_at = 60.0;
        });
        let at = Vec2::new(500.0, 500.0);
        let mut town = Town::new();
        town.street.her = HerNow::standing(at + Vec2::new(80.0, 0.0), Vec2::RIGHT);
        // Its step straight on alone is refused.
        town.street.ways.stops_once.set(Some(at));
        let mut core = ports::FakeCore::of(&row, at);
        core.heading = Vec2::LEFT;
        let mut leaving = Departure {
            way: vec![at + Vec2::new(0.0, 90.0)],
            way_on: vec![at + Vec2::new(90.0, 0.0)],
            ..Departure::default()
        };
        town.street.ways.out = Some(Vec::new());
        town.street.around(|around| {
            around.her = around.her.filter(|_| has_her);
            leaving.step_leaving(&mut core, around, STEP);
        });
        assert_eq!(leaving.walks_a_way, has_her);
        assert_eq!(leaving.way.is_empty() && leaving.way_on.is_empty(), has_her);
    }
}

#[test]
fn a_guard_gone_stands_as_his_barrier_again_and_has_nothing_to_save() {
    let row = walker(|d| d.route = RouteSpec::none());
    let mut town = Town::new();
    town.street.ways.out = Some(Vec::new());
    let mut core = ports::FakeCore::of(&row, Vec2::new(500.0, 500.0));
    core.says = vec![AbilityAsk::HasLeftItsBody];
    let mut leaving = Departure::default();
    town.street.her = HerNow::standing(Vec2::new(5000.0, 500.0), Vec2::RIGHT);
    town.street.around(|around| {
        leaving.begin(&plain_leaving(), &mut core, around.her, &mut around.on);
        leaving.step_leaving(&mut core, around, STEP);
    });
    assert_eq!(leaving.save(&core), None);
}

#[test]
fn a_way_chosen_for_it_replaces_what_it_had_planned() {
    let (mut town, mut core, mut leaving) = walking(Vec::new(), 60.0);
    leaving.way_on = vec![core.place];
    let her = town.street.her.clone();
    let way = Begin::Leaving {
        way: vec![core.place + Vec2::new(0.0, 9.0)],
        speed: None,
        keep_off: CellRect::default(),
    };
    town.street.around(|around| {
        leaving.begin(&way, &mut core, Some(&her), &mut around.on);
    });
    assert!(leaving.way_on.is_empty());
}

#[test]
fn a_telling_that_names_a_way_a_pace_or_ground_is_no_plain_start() {
    let row = walker(|d| d.route = RouteSpec::none());
    let at = Vec2::new(500.0, 500.0);
    let her = HerNow::standing(at + Vec2::new(80.0, 0.0), Vec2::RIGHT);
    let told = |way, speed, keep_off| Begin::Leaving {
        way,
        speed,
        keep_off,
    };
    for word in [
        told(vec![at], None, CellRect::default()),
        told(Vec::new(), Some(90.0), CellRect::default()),
        told(Vec::new(), None, CellRect::new(1, 1, 2, 2)),
    ] {
        let mut town = Town::new();
        let mut core = ports::FakeCore::of(&row, at);
        core.heading = Vec2::RIGHT;
        let mut leaving = Departure::default();
        town.street.around(|around| {
            leaving.begin(&word, &mut core, Some(&her), &mut around.on);
        });
        // The plain start would turn it away from her.
        assert_eq!((core.heading, leaving.walks_a_way), (Vec2::RIGHT, true));
        assert!(leaving.save(&core).is_some());
    }
}
