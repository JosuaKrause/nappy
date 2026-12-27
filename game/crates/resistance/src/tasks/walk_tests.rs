//! The day's step while she walks: the mark she notices or that moves, the touch of a place, and what it does.

use super::*;
use crate::testing::{Stage, across_start, lattice, town, town_with, up_start};
use base::{CellRect, Rect, TileType};
use facts::WorldMap;
use ports::{EventWord, FakeConfirms, FakePark, FakeSweep, SeenGround};

/// An alley that leads through the house block in this column of the second row, a tile wide.
fn alley(column: i32) -> CellRect {
    let lattice = lattice();
    let wide = i32::try_from(lattice.across().width()).expect("tiles");
    let from = across_start(&lattice, 1) + wide;
    let x = up_start(&lattice, column) + i32::try_from(lattice.up().width()).expect("tiles") + 3;
    CellRect::new(x, from, 1, across_start(&lattice, 2) - from)
}

/// A town with two such alleys, too far apart for the one's mark to be within a move of the other's end.
fn two_alleys() -> Stage {
    let lots = [alley(1), alley(4)];
    let mut stage = Stage::on(town_with(|draft, _| {
        for lot in lots {
            for y in lot.position.y..lot.position.y + lot.size.y {
                draft.set_tile(Cell::new(lot.position.x, y), TileType::Alley);
            }
            draft.add_alley(lot);
        }
    }));
    stage.run.start_run(7);
    stage
}

/// What a step's call is lent besides, with nothing of the districts.
fn for_the_task<'a>(
    beside: &'a mut crate::BesideHer<'_>,
    confirms: &'a mut FakeConfirms,
    happenings: &'a mut ResistanceHappenings,
    walks: &'a mut [FakePark; 2],
    sweeps: &'a mut [FakeSweep; 4],
) -> ForTheTask<'a> {
    let [first, second] = walks;
    let [all, all_next, one, one_next] = sweeps;
    ForTheTask {
        confirms,
        sender: &mut *beside.sender,
        happenings,
        cordon: &mut *beside.cordon,
        neighbors_walks: [first, second],
        sweeps: [[all, all_next], [one, one_next]],
        districts: None,
    }
}

/// Day 6 begun with its mark, the guard asleep at his post.
fn begun(stage: &mut Stage, day: i64, lines: &'static [TaskLine]) -> ResistanceTasks {
    let mut tasks = ResistanceTasks::with(lines);
    stage.lend(|around, _| tasks.begin_day(day, around, &mut FakeConfirms(true)));
    if let Some(id) = tasks.guard_of_the_mark() {
        stage.events.live.get_mut(id).expect("he stands").is.waiting = true;
    }
    stage.said();
    stage.told.clear();
    tasks
}

/// Her at `at`, the picture round her.
fn put(stage: &mut Stage, at: Vec2) {
    stage.her.place = at;
    stage.view = SeenGround {
        picture: Rect::at(at - Vec2::new(200.0, 200.0), Vec2::new(400.0, 400.0)),
        margin: 0.0,
        covered: None,
    };
}

fn walk(stage: &mut Stage, tasks: &mut ResistanceTasks, seconds: f64, a_way_stands: bool) {
    stage.lend(|around, beside| {
        let mut confirms = FakeConfirms(a_way_stands);
        let mut happenings = ResistanceHappenings::new();
        let mut walks = <[FakePark; 2]>::default();
        tasks.step(
            seconds,
            around,
            &mut for_the_task(
                beside,
                &mut confirms,
                &mut happenings,
                &mut walks,
                &mut <[FakeSweep; 4]>::default(),
            ),
        );
    });
}

fn touch(stage: &mut Stage, tasks: &mut ResistanceTasks) {
    stage.lend(|around, beside| {
        let mut happenings = ResistanceHappenings::new();
        let mut walks = <[FakePark; 2]>::default();
        tasks.touch(0.5, around);
        let mut confirms = FakeConfirms(true);
        tasks.carry_out_the_touch(
            around,
            &mut for_the_task(
                beside,
                &mut confirms,
                &mut happenings,
                &mut walks,
                &mut <[FakeSweep; 4]>::default(),
            ),
        );
    });
}

/// The mark's place and a place near the alley its mark is not in.
fn far_from_the_mark(stage: &Stage, mark: Vec2) -> (Vec2, i32) {
    let column = stage.city.world_to_tile(mark).x;
    let other = if column == alley(1).position.x {
        alley(4)
    } else {
        alley(1)
    };
    let top = stage.city.tile_to_world(other.position);
    (top + Vec2::new(0.0, -250.0), other.position.x)
}

#[test]
fn an_unseen_mark_moves_to_the_alley_she_comes_near_and_its_guard_with_it() {
    let mut stage = two_alleys();
    let mut tasks = begun(&mut stage, 6, &[]);
    let mark = tasks.mark_on_offer().expect("a mark");
    let first = tasks.guard_of_the_mark().expect("a guard");
    let (her, column) = far_from_the_mark(&stage, mark);
    put(&mut stage, her);
    walk(&mut stage, &mut tasks, 0.5, true);
    let moved = tasks.mark_on_offer().expect("still a mark");
    assert_eq!(stage.city.world_to_tile(moved).x, column);
    let taken = stage
        .events
        .told
        .iter()
        .any(|(id, word)| *id == first && matches!(word, EventWord::TakeAway));
    assert!(taken);
    assert!(tasks.guard_of_the_mark().is_some_and(|new| new != first));
    let said = stage.said();
    assert!(said[0].starts_with("step 1 moved to (") && said[0].contains(": never seen at ("));
    assert!(said[1].starts_with("chalk mark guarded (two-thirds in): robber "));
}

#[test]
fn a_mark_stays_with_a_guard_who_is_awake_and_where_no_way_stands() {
    let mut stage = two_alleys();
    let mut tasks = begun(&mut stage, 6, &[]);
    let mark = tasks.mark_on_offer().expect("a mark");
    let guard = tasks.guard_of_the_mark().expect("a guard");
    let (her, _) = far_from_the_mark(&stage, mark);
    put(&mut stage, her);
    stage
        .events
        .live
        .get_mut(guard)
        .expect("he stands")
        .is
        .waiting = false;
    walk(&mut stage, &mut tasks, 0.5, true);
    assert_eq!(tasks.mark_on_offer(), Some(mark));
    assert!(stage.said().is_empty());
    stage
        .events
        .live
        .get_mut(guard)
        .expect("he stands")
        .is
        .waiting = true;
    // The same day with no way to the new place: it stays, and says so.
    let mut tasks = begun(&mut stage, 6, &[]);
    put(&mut stage, her);
    walk(&mut stage, &mut tasks, 0.5, false);
    assert_eq!(tasks.mark_on_offer(), Some(mark));
    assert!(stage.said()[0].contains("no way stands to"));
}

#[test]
fn a_mark_she_has_noticed_is_told_and_never_moves() {
    let mut stage = two_alleys();
    let mut tasks = begun(&mut stage, 6, &[]);
    let mark = tasks.mark_on_offer().expect("a mark");
    let (her, _) = far_from_the_mark(&stage, mark);
    put(&mut stage, mark + Vec2::new(100.0, 0.0));
    walk(&mut stage, &mut tasks, 1.0, true);
    assert_eq!(stage.told, [Told::ResistanceMarkSeen(1)]);
    assert!(stage.said()[0].starts_with("step 1 seen at ("));
    put(&mut stage, her);
    walk(&mut stage, &mut tasks, 0.5, true);
    assert_eq!(tasks.mark_on_offer(), Some(mark));
}

/// Rules that place every task 500 px east of its mark and say when it is done.
struct Placed;

impl Task for Placed {
    fn place(&mut self, step: &Step, mark: Vec2, _: &mut Lent<'_, '_, '_>) -> Option<OnOffer> {
        let at = mark + Vec2::new(500.0, 0.0);
        Some(OnOffer::of_a_place(
            step.clone(),
            at,
            Cell::default(),
            Touch::Near,
            REACH,
        ))
    }
    fn done(&mut self, _: &OnOffer, lent: &mut Lent<'_, '_, '_>) {
        lent.around
            .trace
            .note("contact", "done by its rules".to_owned());
    }
}

const PLACED: &[TaskLine] = &[TaskLine {
    is_of: |_| true,
    make: || Box::new(Placed),
}];

#[test]
fn a_mark_touched_is_done_and_places_its_task_in_the_same_step() {
    let mut stage = two_alleys();
    let mut tasks = begun(&mut stage, 6, PLACED);
    let mark = tasks.mark_on_offer().expect("a mark");
    put(&mut stage, mark + Vec2::new(36.5, 0.0));
    touch(&mut stage, &mut tasks);
    assert_eq!(tasks.mark_on_offer(), Some(mark));
    assert_eq!(tasks.pulsed_for(), 0.5);
    put(&mut stage, mark);
    touch(&mut stage, &mut tasks);
    let task = tasks.on_offer().expect("the task");
    assert_eq!(
        (task.step.index, task.at),
        (2, mark + Vec2::new(500.0, 0.0))
    );
    assert_eq!(tasks.arrow_points_at(&stage.events), Some(task.at));
    assert_eq!(tasks.read_mark(), Some(mark));
    assert_eq!(tasks.mark_on_offer(), None);
    assert!(stage.run.resistance().has_completed(1));
    let tile = stage.city.world_to_tile(mark);
    assert_eq!(stage.run.facts().completed_resistance_alley_tiles(), [tile]);
    assert_eq!(
        stage.told,
        [
            Told::ResistanceStepCompleted(1),
            Told::ResistanceContactAvailable(2)
        ]
    );
    // The task done: counted, its own rules asked, and no arrow back to it.
    let at = task.at;
    put(&mut stage, at);
    stage.said();
    touch(&mut stage, &mut tasks);
    assert!(stage.run.resistance().has_completed(2));
    assert_eq!(stage.run.resistance().progress(), 1);
    assert_eq!(tasks.arrow_points_at(&stage.events), None);
    // Nobody has an open way at her, so whoever comes for it is owed.
    let said = stage.said();
    assert_eq!(said[..2], ["step 2 completed", "done by its rules"]);
    assert!(said[2].starts_with("robber_giving_chase has no open way at her"));
}

#[test]
fn a_task_of_no_rules_leaves_the_day_without_one() {
    let mut stage = two_alleys();
    let mut tasks = begun(&mut stage, 6, &[]);
    put(&mut stage, tasks.mark_on_offer().expect("a mark"));
    touch(&mut stage, &mut tasks);
    assert!(tasks.on_offer().is_none() && tasks.read_mark().is_some());
}

#[test]
fn a_task_whose_thing_is_gone_is_failed_for_good() {
    let mut stage = two_alleys();
    let mut tasks = begun(&mut stage, 6, PLACED);
    put(&mut stage, tasks.mark_on_offer().expect("a mark"));
    touch(&mut stage, &mut tasks);
    let gone = EventId {
        seat: 9,
        filling: 9,
    };
    if let Today::Open { offer, .. } = &mut tasks.today {
        offer.rider = Some(gone);
    }
    stage.told.clear();
    walk(&mut stage, &mut tasks, 0.5, true);
    assert!(tasks.on_offer().is_none());
    assert_eq!(stage.run.resistance().failed_steps(), [2]);
    assert_eq!(stage.told, [Told::ResistanceStepFailed(2)]);
}

#[test]
fn a_package_weighs_once_its_task_is_done() {
    let step = resistance_steps::all()
        .into_iter()
        .find(|step| step.applies_package_weight)
        .expect("a task with a package");
    let mut stage = two_alleys();
    let mut tasks = begun(&mut stage, step.day, PLACED);
    put(&mut stage, tasks.mark_on_offer().expect("a mark"));
    touch(&mut stage, &mut tasks);
    assert!(!stage.run.resistance().is_carrying_package());
    put(&mut stage, tasks.on_offer().expect("the task").at);
    touch(&mut stage, &mut tasks);
    assert!(stage.run.resistance().is_carrying_package());
}

#[test]
fn the_last_nights_door_is_offered_at_dawn_touched_at_its_reach_and_is_the_sabotage() {
    let mut stage = Stage::on(town());
    stage.run.start_run(7);
    stage.run.resistance_mut().set_progress(14);
    let mut tasks = begun(&mut stage, 14, &[]);
    let door = tasks
        .arrow_points_at(&stage.events)
        .expect("the door, with its arrow");
    let reach = base::frontage::door_reach(&lattice());
    put(&mut stage, door + Vec2::new(0.0, reach + 0.5));
    touch(&mut stage, &mut tasks);
    assert!(!stage.run.resistance().sabotage_went_through());
    // No distance but its own: a door is not one she is let through.
    stage.lend(|around, _| tasks.crossed_a_door(door, Vec2::UP, true, around));
    assert!(tasks.arrow_points_at(&stage.events).is_some());
    put(&mut stage, door + Vec2::new(0.0, reach - 0.5));
    touch(&mut stage, &mut tasks);
    assert!(stage.run.resistance().sabotage_went_through());
}
