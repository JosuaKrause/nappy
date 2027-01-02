//! The day's step while she walks: the mark she notices or that moves, the touch of a place, and what it does.

use super::*;
use crate::testing::{Stage, across_start, lattice, town, town_with, up_start};
use base::{CellRect, Rect, TileType};
use facts::CityNow;
use facts::WorldMap;
use facts::{mark_reach, mark_rings};
use ports::{EventWord, FakeConfirms, FakePark, FakeSweep, SeenGround, SendAsk, Sent};

/// An alley that leads through the house block in this column of the second row, a tile wide.
fn alley(column: i32) -> CellRect {
    let lattice = lattice();
    let wide = i32::try_from(lattice.across().width()).expect("tiles");
    let from = across_start(&lattice, 1) + wide;
    let x = up_start(&lattice, column) + i32::try_from(lattice.up().width()).expect("tiles") + 3;
    CellRect::new(x, from, 1, across_start(&lattice, 2) - from)
}

/// A town with two such alleys, too far apart for the one's mark to be within a move of the other's end.
pub(super) fn two_alleys() -> Stage {
    two_alleys_with(|_| {})
}

/// The same with what `write` adds to it.
pub(super) fn two_alleys_with(write: impl FnOnce(&mut facts::CityDraft)) -> Stage {
    let lots = [alley(1), alley(4)];
    let mut stage = Stage::on(town_with(|draft, _| {
        for lot in lots {
            for y in lot.position.y..lot.position.y + lot.size.y {
                draft.set_tile(Cell::new(lot.position.x, y), TileType::Alley);
            }
            draft.add_alley(lot);
        }
        write(draft);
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
    assert!(said[1].starts_with("chalk mark guarded (near enough, in the alley): robber "));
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

#[test]
fn an_unseen_mark_goes_to_the_nearer_alley_she_can_reach_and_never_within_her_near_or_view() {
    let mut stage = two_alleys();
    let mut tasks = begun(&mut stage, 6, &[]);
    let mark = tasks.mark_on_offer().expect("a mark");
    let (her, column) = far_from_the_mark(&stage, mark);
    let other: Vec<Cell> = tasks
        .marks
        .as_ref()
        .expect("marks")
        .tiles()
        .iter()
        .copied()
        .filter(|tile| tile.x == column)
        .collect();
    // Near the other alley, but what is over there has no way to it: it stays.
    stage.reach.shut = other.clone();
    put(&mut stage, her);
    walk(&mut stage, &mut tasks, 0.5, true);
    assert_eq!(tasks.mark_on_offer(), Some(mark));
    stage.reach.shut.clear();
    // With her picture over the mark it stays, however far she is.
    stage.siting = Some(by_her_view());
    put(&mut stage, her);
    stage.view.picture = Rect::at(mark - Vec2::new(1.0, 1.0), Vec2::new(2.0, 2.0));
    walk(&mut stage, &mut tasks, 0.5, true);
    assert_eq!(tasks.mark_on_offer(), Some(mark));
    // Within 400 px of it, too.
    put(&mut stage, mark + Vec2::new(399.0, 0.0));
    stage.view.picture = Rect::at(stage.her.place, Vec2::new(1.0, 1.0));
    walk(&mut stage, &mut tasks, 0.5, true);
    assert_eq!(tasks.mark_on_offer(), Some(mark));
    // And where it goes it is the mark tile nearest her.
    put(&mut stage, her);
    walk(&mut stage, &mut tasks, 0.5, true);
    let moved = tasks.mark_on_offer().expect("a mark");
    let nearest = other
        .iter()
        .map(|&tile| her.distance_to(stage.city.tile_to_world(tile)))
        .fold(f64::INFINITY, f64::min);
    assert_eq!(her.distance_to(moved), nearest);
}

#[test]
fn a_move_prefers_an_alley_no_earlier_task_used() {
    let mut stage = two_alleys();
    let mut tasks = begun(&mut stage, 6, &[]);
    let mark = tasks.mark_on_offer().expect("a mark");
    let column = far_from_the_mark(&stage, mark).1;
    // Beside the middle of the other alley, with both of its ends near enough to take the mark and out of the notice of
    // the guard who would wait past it.
    let ends: Vec<Vec2> = tasks
        .marks
        .as_ref()
        .expect("marks")
        .tiles()
        .iter()
        .filter(|tile| tile.x == column)
        .map(|&tile| stage.city.tile_to_world(tile))
        .collect();
    let her = (ends[0] + ends[1]) * 0.5 + Vec2::new(260.0, 0.0);
    let of_that_alley: Vec<Cell> = tasks.marks.as_ref().expect("marks").tiles().to_vec();
    let nearest = *of_that_alley
        .iter()
        .filter(|tile| tile.x == column)
        .min_by(|a, b| {
            let far = |tile: &Cell| her.distance_to(stage.city.tile_to_world(*tile));
            far(a).total_cmp(&far(b))
        })
        .expect("a mark tile");
    stage.run.facts_mut().record_completed_alley_tile(nearest);
    put(&mut stage, her);
    walk(&mut stage, &mut tasks, 0.5, true);
    let moved = tasks.mark_on_offer().expect("a mark");
    assert_ne!(moved, mark, "it moved");
    let moved = stage.city.world_to_tile(moved);
    assert_eq!(moved.x, column);
    assert_ne!(moved, nearest);
}

/// A siting that answers whether a drawing is off her view by the view itself.
fn by_her_view() -> crate::testing::Siting {
    let mut siting = crate::testing::Siting::that_allows(ports::StartRule::LegalGround);
    siting.by_the_view = true;
    siting
}

/// Keeps where she stood as a way was asked about.
struct AskedFrom(Vec<Vec2>);

impl ConfirmsAWay for AskedFrom {
    fn a_way_stands(
        &mut self,
        _: Cell,
        _: ports::WayOnFoot,
        _: &mut dyn FnMut(&mut AroundHer<'_>) -> bool,
        around: &mut AroundHer<'_>,
    ) -> bool {
        self.0.push(around.her.place);
        true
    }
}

#[test]
fn a_dawn_asks_for_a_way_with_her_nowhere_so_every_try_offers_the_same_mark() {
    let mut stage = two_alleys();
    let mut offers = Vec::new();
    for her in [Vec2::new(10.0, 10.0), Vec2::new(900.0, 500.0)] {
        put(&mut stage, her);
        let mut tasks = ResistanceTasks::with(&[]);
        let mut asked = AskedFrom(Vec::new());
        stage.lend(|around, _| tasks.begin_day(6, around, &mut asked));
        assert_eq!(asked.0, [Vec2::INF]);
        offers.push(tasks.mark_on_offer());
    }
    assert_eq!(offers[0], offers[1]);
}

/// Placed by its rules, lost at once where its offer is, and asked for its door.
struct Doored;

impl Task for Doored {
    fn place(&mut self, step: &Step, mark: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<OnOffer> {
        Placed.place(step, mark, lent)
    }
    fn door_crossed(&self, at: Vec2, _: Vec2, _: &AroundHer<'_>) -> Option<Vec2> {
        Some(at)
    }
}

const DOORED: &[TaskLine] = &[TaskLine {
    is_of: |_| true,
    make: || Box::new(Doored),
}];

/// The mark of `day` read, with the task it places left open.
fn read(stage: &mut Stage, day: i64, lines: &'static [TaskLine]) -> ResistanceTasks {
    let mut tasks = begun(stage, day, lines);
    put(stage, tasks.mark_on_offer().expect("a mark"));
    touch(stage, &mut tasks);
    stage.said();
    tasks
}

/// The placards of a protest point on at the one place of a task that is done, and at none of one several places answer.
#[test]
fn placards_point_where_the_arrow_does_and_on_at_the_one_place_of_a_task_that_is_done() {
    for (day, is_of_one_place) in [(6, false), (7, true), (8, true), (11, false), (13, false)] {
        let mut stage = two_alleys();
        let mut tasks = begun(&mut stage, day, PLACED);
        let mark = tasks.mark_on_offer().expect("a mark");
        assert_eq!(tasks.placards_point_at(&stage.events), None, "a mark");
        put(&mut stage, mark);
        touch(&mut stage, &mut tasks);
        let at = tasks.arrow_points_at(&stage.events).expect("the task's");
        assert_eq!(tasks.placards_point_at(&stage.events), Some(at));
        put(&mut stage, at);
        touch(&mut stage, &mut tasks);
        assert_eq!(tasks.arrow_points_at(&stage.events), None);
        let still = tasks.placards_point_at(&stage.events);
        assert_eq!(still, is_of_one_place.then_some(at), "day {day}");
    }
    // Lost, it is no place any more, whichever task it was.
    let mut stage = two_alleys();
    let mut tasks = read(&mut stage, 7, TASKS);
    let rider = tasks.on_offer().and_then(|offer| offer.rider);
    stage.events.live.take(rider.expect("it rides on the van"));
    walk(&mut stage, &mut tasks, 0.5, true);
    assert_eq!(tasks.placards_point_at(&stage.events), None);
    // A mark read with no place for its task leaves nothing to point at, the mark least of all.
    let mut stage = two_alleys();
    let tasks = read(&mut stage, 7, &[]);
    assert_eq!(tasks.placards_point_at(&stage.events), None);
}

#[test]
fn a_task_done_counts_once_and_is_not_touched_again() {
    let mut stage = two_alleys();
    let mut tasks = read(&mut stage, 6, PLACED);
    put(&mut stage, tasks.on_offer().expect("the task").at);
    touch(&mut stage, &mut tasks);
    stage.told.clear();
    stage.said();
    touch(&mut stage, &mut tasks);
    walk(&mut stage, &mut tasks, 0.5, true);
    assert_eq!(stage.run.resistance().progress(), 1);
    assert!(stage.told.is_empty() && stage.said().is_empty());
    assert_eq!(
        tasks.on_offer().map(|offer| offer.step.index),
        Some(2),
        "done, and known"
    );
}

/// What the log says of a robber once the task of `day` is done, under the boom or not.
fn sent_after_her(day: i64, under_the_boom: Option<bool>) -> (bool, Vec<String>) {
    let mut stage = two_alleys();
    let mut tasks = read(&mut stage, day, DOORED);
    // No start anywhere, so whoever is sent is owed and said so.
    stage.siting = Some(by_her_view());
    let at = tasks.on_offer().expect("the task").at;
    put(&mut stage, at);
    match under_the_boom {
        Some(boom) => {
            stage.lend(|around, _| tasks.crossed_a_door(at, Vec2::UP, !boom, around));
            touch(&mut stage, &mut tasks);
        }
        None => touch(&mut stage, &mut tasks),
    }
    let said = stage.said();
    let sent = said.iter().any(|line| line.contains("no open way at her"));
    (sent, said)
}

#[test]
fn a_task_sends_a_robber_but_not_the_neighbors_the_roadblocks_or_one_done_under_the_boom() {
    let steps = resistance_steps::all();
    for step in steps.iter().filter(|step| !step.is_pickup) {
        if step.target_kind() == TargetKind::StationDoor {
            continue;
        }
        let (sent, said) = sent_after_her(step.day, None);
        let nobody = step.is_a_guarded_band
            || step.target_kind() == TargetKind::Neighbor
            || two_alleys().rows.by_id(step.trap_row).is_none();
        assert_eq!(sent, !nobody, "day {}: {said:?}", step.day);
    }
    let day = 6;
    let (sent, said) = sent_after_her(day, Some(false));
    assert!(sent && said[0].ends_with("let through after the inspection"));
    let (sent, said) = sent_after_her(day, Some(true));
    assert!(!sent && said[0].ends_with("under the boom, not inspected"));
    assert!(said.iter().any(|line| line.contains("nobody else is sent")));
}

#[test]
fn a_mark_that_rigs_a_row_asks_the_sender_for_it_and_says_what_comes() {
    let steps = resistance_steps::all();
    for step in steps
        .iter()
        .filter(|step| !step.is_pickup && step.rigs_within > 0)
    {
        let mut stage = two_alleys();
        stage.sender.answer = Some(Sent::NextOnHerRoute(vec!["one".into(), "two".into()]));
        let mut tasks = begun(&mut stage, step.day, PLACED);
        put(&mut stage, tasks.mark_on_offer().expect("a mark"));
        touch(&mut stage, &mut tasks);
        let row = if step.target_kind() == TargetKind::Mast {
            stage.rows.mast()
        } else {
            stage.rows.by_id(step.task_event_id)
        };
        let asked = stage.sender.asked.iter().find_map(|ask| match ask {
            SendAsk::OnHerRoute {
                rows,
                size,
                just_ahead,
            } => Some((rows[0].id().to_owned(), *size, *just_ahead)),
            _ => None,
        });
        let size = u32::try_from(step.rigs_within).expect("a few");
        let wanted = row.expect("a row").id().to_owned();
        let ahead = step.lays_its_rigged_row_just_ahead();
        assert_eq!(asked, Some((wanted, size, ahead)), "day {}", step.day);
        assert!(
            stage
                .said()
                .iter()
                .any(|line| line.ends_with("drawn from a rigged bag: one, two"))
        );
    }
}

/// Has its arrow end on a thing of the street that is not where it was placed.
struct Followed(EventId);

impl Task for Followed {
    fn place(&mut self, step: &Step, mark: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<OnOffer> {
        Placed.place(step, mark, lent)
    }
    fn arrow(&self) -> Option<EventId> {
        Some(self.0)
    }
}

#[test]
fn the_arrow_ends_on_the_thing_as_it_stands_now_and_on_the_place_once_that_is_gone() {
    let mut stage = two_alleys();
    let mut tasks = read(&mut stage, 6, PLACED);
    let place = tasks.on_offer().expect("the task").at;
    let guard = tasks.guard_of_the_mark().expect("a thing in the street");
    tasks.task = Some(Box::new(Followed(guard)));
    let there = stage.events.live.get(guard).expect("he stands").place;
    assert_ne!(there, place);
    assert_eq!(tasks.arrow_points_at(&stage.events), Some(there));
    stage.events.live.get_mut(guard).expect("he stands").phase = EventPhase::Gone;
    assert_eq!(tasks.arrow_points_at(&stage.events), Some(place));
}

#[test]
fn a_new_day_holds_nothing_of_the_last_ones_task() {
    let mut stage = two_alleys();
    let mut tasks = read(&mut stage, 6, PLACED);
    put(&mut stage, tasks.on_offer().expect("the task").at);
    tasks.under_the_boom = true;
    touch(&mut stage, &mut tasks);
    // A day without a task: the calendar has none before day 6.
    stage.lend(|around, _| tasks.begin_day(5, around, &mut FakeConfirms(true)));
    assert!(tasks.on_offer().is_none() && tasks.read_mark().is_none());
    assert!(tasks.task.is_none() && !tasks.under_the_boom);
    assert_eq!(tasks.guard_of_the_mark(), None);
    assert_eq!(tasks.arrow_points_at(&stage.events), None);
    assert_eq!(tasks.pulsed_for(), 0.0);
}

#[test]
fn a_moved_mark_and_its_guard_stand_only_where_the_street_takes_them() {
    let mut stage = two_alleys();
    let mut tasks = begun(&mut stage, 6, &[]);
    let mark = tasks.mark_on_offer().expect("a mark");
    let (her, column) = far_from_the_mark(&stage, mark);
    stage.siting = Some(by_her_view());
    put(&mut stage, her);
    walk(&mut stage, &mut tasks, 0.5, true);
    let best = tasks.mark_on_offer().expect("moved");
    assert_eq!(stage.city.world_to_tile(best).x, column);
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let robber = stage.rows.mark_guard();
    let marks = tasks.marks.as_ref().expect("marks");
    let guard_at = guard::spot(city, marks, best, &robber, MARK_GUARD_WITHIN);
    // Ground the street refuses for the mark, a guard she would see, and a guard within his notice of her.
    let ground = (StartRule::LegalGround, best);
    let seen = (StartRule::DrawingOffTheView, guard_at);
    let mark_in_view = (StartRule::DrawingOffTheView, best);
    for refused in [ground, seen, mark_in_view] {
        let mut tasks = begun(&mut stage, 6, &[]);
        let mut siting = by_her_view();
        siting.refused = vec![refused];
        stage.siting = Some(siting);
        put(&mut stage, her);
        walk(&mut stage, &mut tasks, 0.5, true);
        assert_ne!(tasks.mark_on_offer(), Some(best), "{refused:?}");
    }
    let mut tasks = begun(&mut stage, 6, &[]);
    // The alley's other end refused, so that the best is the only place left: with her within his notice there, none.
    let other_end = tasks
        .marks
        .as_ref()
        .expect("marks")
        .tiles()
        .iter()
        .filter(|tile| tile.x == column)
        .map(|&tile| stage.city.tile_to_world(tile))
        .find(|&place| place != best)
        .expect("an alley has two ends");
    let mut siting = by_her_view();
    siting.refused = vec![(StartRule::LegalGround, other_end)];
    stage.siting = Some(siting);
    let beside_him = guard_at + Vec2::new(robber.notice_within() - 1.0, 0.0);
    put(&mut stage, beside_him);
    stage.view.picture = Rect::at(beside_him, Vec2::new(1.0, 1.0));
    walk(&mut stage, &mut tasks, 0.5, true);
    assert_eq!(tasks.mark_on_offer(), Some(mark));
}

#[test]
fn a_mark_at_dawn_has_its_guard_clear_of_her_door_and_a_moved_one_out_of_her_view() {
    let mut stage = two_alleys();
    let tasks = begun(&mut stage, 6, &[]);
    let guard = tasks.guard_of_the_mark().expect("a guard");
    let stood = stage.events.live.get(guard).expect("he stands").place;
    let robber = stage.rows.mark_guard();
    // The same day with that very ground refused: he stands a step on, or not at all.
    for rule in [StartRule::LegalGround, StartRule::OpenToIt] {
        let mut siting = by_her_view();
        siting.refused = vec![(rule, stood)];
        stage.siting = Some(siting);
        let tasks = begun(&mut stage, 6, &[]);
        let now = tasks
            .guard_of_the_mark()
            .map(|id| stage.events.live.get(id).expect("he stands").place);
        assert_ne!(now, Some(stood), "{rule:?}");
    }
    let door = stage.city.map.doorstep_world_position();
    assert!(stood.distance_to(door) > robber.notice_within());
    // Set again as she walks, he is kept out of her picture.
    stage.siting = Some(by_her_view());
    let marks = tasks.marks.as_ref().expect("marks");
    let mark = tasks.mark_on_offer().expect("a mark");
    stage.view.picture = Rect::at(mark - Vec2::new(900.0, 900.0), Vec2::new(1800.0, 1800.0));
    stage.her.place = mark + Vec2::new(5000.0, 0.0);
    let again = stage.lend(|around, _| {
        guard::set_over_the_mark(marks, mark, guard::ClearOf::Her, MARK_GUARD_WITHIN, around)
    });
    assert_eq!(again, None);
    // Nor where he would notice her from the start.
    put(&mut stage, stood + Vec2::new(10.0, 0.0));
    stage.view.picture = Rect::at(Vec2::ZERO, Vec2::ZERO);
    let near_her = stage.lend(|around, _| {
        guard::set_over_the_mark(marks, mark, guard::ClearOf::Her, MARK_GUARD_WITHIN, around)
    });
    let place = near_her.map(|id| stage.events.live.get(id).expect("he stands").place);
    assert!(place.is_none_or(|at| at.distance_to(stage.her.place) > robber.notice_within()));
}

#[test]
fn the_man_with_the_note_is_the_task_and_shouts_on_before_he_leaves_as_the_van_does_not() {
    for (day, lingers) in [(6, true), (7, false)] {
        let mut stage = two_alleys();
        let mut tasks = read(&mut stage, day, TASKS);
        let offer = tasks.on_offer().expect("the task").clone();
        let rider = offer.rider.expect("it rides on him");
        put(&mut stage, offer.at);
        stage.told.clear();
        touch(&mut stage, &mut tasks);
        assert!(
            stage.told.contains(&Told::ResistanceProgress(1)),
            "day {day}"
        );
        for _ in 0..6 {
            walk(&mut stage, &mut tasks, 0.5, true);
        }
        let left =
            stage.events.told.iter().any(|(id, word)| {
                *id == rider && matches!(word, EventWord::LeaveForACompletedTask)
            });
        assert_eq!(left, lingers, "day {day}");
    }
}

/// Takes the owner of the warnings through their time.
fn warnings_run(stage: &mut Stage, tasks: &mut ResistanceTasks, seconds: f64) {
    let mut left = seconds;
    let mut happenings = ResistanceHappenings::new();
    let mut owner = ResistanceWarnings {
        tasks,
        happenings: &mut happenings,
    };
    while left > 0.0 {
        stage.lend(|around, _| {
            ports::run_the_warnings(0.1, around, &mut |_, ask| ask(&mut owner));
        });
        left -= 0.1;
    }
}

#[test]
fn whoever_is_sent_after_her_comes_by_his_badge_and_is_owed_until_there_is_a_start() {
    let mut stage = two_alleys();
    let mut tasks = read(&mut stage, 6, PLACED);
    let mut siting = by_her_view();
    stage.siting = Some(siting.clone());
    put(&mut stage, tasks.on_offer().expect("the task").at);
    touch(&mut stage, &mut tasks);
    assert!(stage.warnings.badges().is_empty(), "no start: he is owed");
    let at = stage.her.place + Vec2::new(0.0, 500.0);
    siting.start = Some(ports::Start {
        at,
        clear: true,
        beside: false,
        across: false,
    });
    stage.siting = Some(siting);
    // Far enough on that he is looked for again.
    stage.her.place += Vec2::new(0.0, 2000.0);
    warnings_run(&mut stage, &mut tasks, 1.0);
    let badge = stage
        .warnings
        .badges()
        .first()
        .expect("his badge")
        .seconds_left;
    let before = stage.events.spawned.len();
    warnings_run(&mut stage, &mut tasks, badge + 0.5);
    assert_eq!(stage.events.spawned.len(), before + 1);
}

#[test]
fn a_mark_with_any_of_it_in_her_picture_stays_however_far_off_she_is() {
    // The picture's edge so far from the mark's middle: it is 16 px to each side.
    for (off, stays) in [(15.0, true), (17.0, false)] {
        for side in [Vec2::LEFT, Vec2::RIGHT, Vec2::UP, Vec2::DOWN] {
            let mut stage = two_alleys();
            stage.siting = Some(by_her_view());
            let mut tasks = begun(&mut stage, 6, &[]);
            let mark = tasks.mark_on_offer().expect("a mark");
            let (her, _) = far_from_the_mark(&stage, mark);
            assert!(her.distance_to(mark) > 400.0);
            stage.her.place = her;
            let guard = tasks.guard_of_the_mark().expect("a guard");
            stage.events.live.take(guard);
            stage.view.picture =
                Rect::at(mark + side * off - Vec2::new(0.5, 0.5), Vec2::new(1.0, 1.0));
            walk(&mut stage, &mut tasks, 0.5, true);
            let is_there = tasks.mark_on_offer() == Some(mark);
            assert_eq!(is_there, stays, "{off} px to {side:?}");
        }
    }
}

#[test]
fn the_last_nights_door_is_on_the_front_over_its_sidewalk_and_whoever_comes_is_from_across_the_street()
 {
    let mut stage = Stage::on(town());
    stage.run.start_run(7);
    stage.run.resistance_mut().set_progress(14);
    let mut tasks = begun(&mut stage, 14, &[]);
    let offer = tasks.on_offer().expect("the door").clone();
    let sidewalk = stage.city.map.power_station_door_position();
    let over = base::frontage::door_over_frontage(&lattice());
    assert!(over > 0.0);
    assert_eq!(offer.at, sidewalk + Vec2::UP * over);
    let mut siting = by_her_view();
    let across = offer.at + Vec2::new(40.0, 500.0);
    siting.start = Some(ports::Start {
        at: offer.at + Vec2::new(-700.0, 0.0),
        clear: true,
        beside: true,
        across: false,
    });
    siting.across = across;
    stage.siting = Some(siting);
    put(&mut stage, offer.at);
    touch(&mut stage, &mut tasks);
    let badges = stage.warnings.badges();
    assert_eq!(badges.len(), 1);
    assert_eq!(badges[0].points_at, across);
}

#[test]
fn no_task_but_the_last_nights_is_the_sabotage() {
    for step in resistance_steps::all()
        .into_iter()
        .filter(|step| !step.is_pickup)
    {
        if step.needs_goal {
            continue;
        }
        let mut stage = two_alleys();
        let mut tasks = read(&mut stage, step.day, PLACED);
        put(&mut stage, tasks.on_offer().expect("the task").at);
        touch(&mut stage, &mut tasks);
        assert!(stage.run.resistance().has_completed(step.index));
        assert!(
            !stage.run.resistance().sabotage_went_through(),
            "day {}",
            step.day
        );
    }
}

/// The protest's placards point at a task, never at the chalk mark that named it.
#[test]
fn a_mark_just_touched_is_pointed_at_by_no_placard() {
    let mut stage = two_alleys();
    let mut tasks = begun(&mut stage, 6, PLACED);
    put(&mut stage, tasks.mark_on_offer().expect("a mark"));
    stage.lend(|around, _| tasks.touch(0.5, around));
    assert_eq!(tasks.placards_point_at(&stage.events), None);
}

/// Has nowhere to go today.
struct Nowhere;

impl Task for Nowhere {
    fn place(&mut self, _: &Step, _: Vec2, _: &mut Lent<'_, '_, '_>) -> Option<OnOffer> {
        None
    }
}

const NOWHERE_TO_GO: &[TaskLine] = &[TaskLine {
    is_of: |_| true,
    make: || Box::new(Nowhere),
}];

/// The second of the task's things is on her way whether or not the task found its place.
#[test]
fn a_task_with_no_place_has_its_row_on_her_way_all_the_same() {
    let steps = resistance_steps::all();
    let step = steps
        .iter()
        .find(|step| !step.is_pickup && step.rigs_within > 0)
        .expect("a step that rigs a row");
    let mut stage = two_alleys();
    let mut tasks = begun(&mut stage, step.day, NOWHERE_TO_GO);
    put(&mut stage, tasks.mark_on_offer().expect("a mark"));
    touch(&mut stage, &mut tasks);
    assert!(tasks.on_offer().is_none());
    let rigged = stage
        .sender
        .asked
        .iter()
        .any(|ask| matches!(ask, SendAsk::OnHerRoute { .. }));
    assert!(rigged, "{:?}", stage.sender.asked);
}

std::thread_local! {
    /// What the listening rules of this test have been asked, in order. Each test has a thread of its own.
    static ASKED: std::cell::RefCell<Vec<String>> = const { std::cell::RefCell::new(Vec::new()) };
}

fn hears(what: String) {
    ASKED.with_borrow_mut(|asked| asked.push(what));
}

/// What has been asked since the last look.
fn asked() -> Vec<String> {
    ASKED.with_borrow_mut(std::mem::take)
}

/// Rules of a task that say which of them the day's step asks and with what, placed as [`Placed`] places, and lost or not
/// as made.
struct Listening {
    lost: bool,
}

impl Task for Listening {
    fn place(&mut self, step: &Step, mark: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<OnOffer> {
        hears("place".into());
        Placed.place(step, mark, lent)
    }
    fn is_told_of(&mut self, offer: &OnOffer, _: &mut Lent<'_, '_, '_>) {
        hears(format!("told of step {}", offer.step.index));
    }
    fn step(&mut self, delta: f64, offer: &mut OnOffer, _: &mut Lent<'_, '_, '_>) {
        hears(format!("step {delta}"));
        offer.at += Vec2::new(10.0, 0.0);
    }
    fn arrow(&self) -> Option<EventId> {
        hears("arrow".into());
        None
    }
    fn why_lost(&mut self, _: &OnOffer, _: &AroundHer<'_>) -> Option<&'static str> {
        hears("why lost".into());
        self.lost.then_some("was lost by its own rules")
    }
    fn done(&mut self, _: &OnOffer, _: &mut Lent<'_, '_, '_>) {
        hears("done".into());
    }
    fn after(&mut self, delta: f64, _: &mut Lent<'_, '_, '_>) {
        hears(format!("after {delta}"));
    }
    fn door_crossed(&self, at: Vec2, _: Vec2, _: &AroundHer<'_>) -> Option<Vec2> {
        hears("door crossed".into());
        Some(at)
    }
}

const LISTENING: &[TaskLine] = &[TaskLine {
    is_of: |_| true,
    make: || Box::new(Listening { lost: false }),
}];

const LOSING: &[TaskLine] = &[TaskLine {
    is_of: |_| true,
    make: || Box::new(Listening { lost: true }),
}];

/// **Every rule of its own that a task has is asked, each at its time**, whichever task hangs in the day's table.
#[test]
fn a_task_is_asked_each_rule_of_its_own_at_its_time() {
    let mut stage = two_alleys();
    let mut tasks = begun(&mut stage, 6, LISTENING);
    put(&mut stage, tasks.mark_on_offer().expect("a mark"));
    touch(&mut stage, &mut tasks);
    assert_eq!(asked(), ["place", "told of step 2"]);
    let at = tasks.on_offer().expect("the task").at;
    walk(&mut stage, &mut tasks, 0.25, true);
    assert_eq!(asked(), ["why lost", "step 0.25"]);
    let moved = at + Vec2::new(10.0, 0.0);
    assert_eq!(
        tasks.arrow_points_at(&stage.events),
        Some(moved),
        "where its step put it"
    );
    assert_eq!(asked(), ["arrow"]);
    put(&mut stage, moved);
    touch(&mut stage, &mut tasks);
    assert_eq!(asked(), ["done"]);
    walk(&mut stage, &mut tasks, 0.5, true);
    walk(&mut stage, &mut tasks, 0.5, true);
    assert_eq!(asked(), ["after 0.5", "after 0.5"]);
    // The door it asks her to cross: her crossing is put to it, and what it answers does the task.
    let mut tasks = read(&mut stage, 7, LISTENING);
    asked();
    stage.lend(|around, _| tasks.crossed_a_door(Vec2::ZERO, Vec2::UP, true, around));
    touch(&mut stage, &mut tasks);
    assert_eq!(asked(), ["door crossed", "done"]);
}

#[test]
fn a_task_lost_by_its_own_rules_is_failed_for_good_and_still_has_its_after() {
    let mut stage = two_alleys();
    let mut tasks = read(&mut stage, 6, LOSING);
    asked();
    stage.told.clear();
    walk(&mut stage, &mut tasks, 0.5, true);
    assert_eq!(asked(), ["why lost"]);
    assert!(tasks.on_offer().is_none());
    assert_eq!(stage.run.resistance().failed_steps(), [2]);
    assert_eq!(stage.told, [Told::ResistanceStepFailed(2)]);
    assert!(stage.said()[0].starts_with("step 2 was lost by its own rules"));
    walk(&mut stage, &mut tasks, 0.5, true);
    assert_eq!(asked(), ["after 0.5"]);
}

/// Day 10's place is the neighbor's, wherever the walk has taken them.
#[test]
fn a_place_that_rides_on_a_thing_is_where_the_thing_has_got_to_and_is_touched_there() {
    let mut stage = two_alleys();
    let mut tasks = read(&mut stage, 6, PLACED);
    let set_out = tasks.on_offer().expect("the task").at;
    let row = stage.rows.neighbor_heading_home();
    let rider = stage.events.stand(ports::EventNow::standing(&row, set_out));
    let off = Vec2::new(0.0, -4.0);
    if let Today::Open { offer, .. } = &mut tasks.today {
        offer.rider = Some(rider);
        offer.off_the_rider = off;
    }
    let got_to = set_out + Vec2::new(300.0, 0.0);
    stage.events.live.get_mut(rider).expect("it walks").place = got_to;
    put(&mut stage, set_out);
    touch(&mut stage, &mut tasks);
    assert!(!stage.run.resistance().has_completed(2), "nobody is there");
    assert_eq!(tasks.arrow_points_at(&stage.events), Some(got_to + off));
    put(&mut stage, got_to);
    touch(&mut stage, &mut tasks);
    assert!(stage.run.resistance().has_completed(2));
}

/// The days whose place is looked for in the street draw the ground round her first, as far as they look: a place is
/// judged by what stands on it, not by what has not drawn yet.
#[test]
fn the_ground_round_her_is_drawn_before_the_days_place_is_looked_for() {
    let near = mark_reach(&lattice());
    let farthest = mark_rings(&lattice())[2];
    for (day, looks) in [(6, near), (7, near), (11, near), (13, farthest)] {
        let mut stage = two_alleys();
        let mut tasks = begun(&mut stage, day, TASKS);
        let mark = tasks.mark_on_offer().expect("a mark");
        put(&mut stage, mark);
        stage.sender.asked.clear();
        touch(&mut stage, &mut tasks);
        let first = stage.sender.asked.first();
        assert!(
            matches!(
                first,
                Some(SendAsk::TheGroundRound(at, far))
                    if *at == mark && *far == looks + stage.draw.draw_ahead
            ),
            "day {day}: {first:?}"
        );
    }
}
