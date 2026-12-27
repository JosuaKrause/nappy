use super::*;
use crate::Event;
use crate::that_drive_or_leave::make_one_that_drives_or_leaves;
use crate::that_drive_or_leave::testing::{STEP, Town, With, walker};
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

#[test]
fn it_goes_away_from_her_and_is_gone_past_her_sight_or_after_six_seconds() {
    let mut town = Town::new();
    let (mut event, at) = over(&mut town, Vec::new());
    town.street.tell(&mut event, &EventWord::Retire);
    town.steps(&mut event, 60);
    assert!((event.now().place - at + Vec2::new(60.0, 0.0)).length() < 0.01);
    assert_eq!(event.now().facing, -Vec2::RIGHT);
    let took = run_until_gone(&mut town, &mut event);
    assert!((took + 1.0 - LEAVING_GIVES_UP).abs() < 0.05, "{took}");
    assert!(event.now().place.distance_to(town.street.her.place) < tuning::OUT_OF_SIGHT);
}

#[test]
fn one_beside_her_faces_away_and_is_gone_only_out_of_her_sight() {
    let mut town = Town::new();
    let (mut event, _) = over(&mut town, Vec::new());
    town.street
        .tell(&mut event, &EventWord::LeaveForACompletedTask);
    assert_eq!(event.now().facing, -Vec2::RIGHT);
    let took = run_until_gone(&mut town, &mut event);
    let beyond = event.now().row.out_of_sight_beyond();
    assert!(took > LEAVING_GIVES_UP);
    let far = event.now().place.distance_to(town.street.her.place);
    assert!(far > beyond && far < beyond + 1.1, "{far}");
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
    let took = run_until_gone(&mut town, &mut event);
    assert!(took > LEAVING_GIVES_UP, "{took}");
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
        must_clear_sight: true,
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
            (of.begun, of.must_clear_sight, of.walks_a_way, of.avoids),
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
fn with_nobody_to_watch_it_the_backstop_ends_even_what_must_clear_her_sight() {
    let row = walker(|_| {});
    let mut town = Town::new();
    let mut core = ports::FakeCore::of(&row, Vec2::new(500.0, 500.0));
    let mut leaving = Departure {
        begun: true,
        must_clear_sight: true,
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
        let mut fresh = Departure::default();
        town.street.around(|around| {
            fresh.begin(&plain(), &mut core, Some(&her), &mut around.on);
        });
        // A barrier's guard plans a way of his own as he begins; every other keeps the one it came back with.
        if name != "out of his barrier" {
            assert_eq!(again.way, way, "{name}");
            assert_eq!(again.walks_a_way, was.walks_a_way, "{name}");
        }
        assert_eq!(again.leaving_for, fresh.leaving_for, "{name}");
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
