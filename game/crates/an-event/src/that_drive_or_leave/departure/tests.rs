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
    town.street
        .tell(&mut event, &EventWord::GoOnBy(GoesOnBy::AnyWay));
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
    for _ in 0..200 {
        town.steps(&mut event, 1);
        let on = town.street.ground.world_to_tile(event.now().place);
        assert!(!holds_tile(keeps_off, on));
    }
}
