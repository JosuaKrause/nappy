use super::*;
use base::Json;
use base::work_budgets::WORK_AHEAD_BUDGET_USEC;

/// A display of 10 ms: slow after 15.
fn ledger(rows: usize) -> Ledger {
    Ledger::new(rows, 10_000)
}

/// A kept picture that spends so long in the crowd and then waits until `length`.
fn picture(ledger: &mut Ledger, at: i64, crowd: i64, length: i64) -> i64 {
    ledger.begin_picture(at);
    ledger.keep_this_picture(true);
    ledger.switch_to(Bucket::Crowd, at);
    ledger.drawn(at + crowd);
    at + length
}

#[test]
fn the_buckets_of_a_picture_add_up_to_it() {
    let mut ledger = ledger(4);
    ledger.begin_picture(100);
    ledger.keep_this_picture(true);
    ledger.physics_step(110);
    ledger.switch_to(Bucket::Crowd, 130);
    ledger.switch_to(Bucket::PhysicsRest, 170);
    ledger.physics_step(175);
    ledger.steps_done(180);
    ledger.draw(200);
    ledger.render(260);
    ledger.drawn(300);
    ledger.begin_picture(1100);
    let row = *ledger.rows().next().expect("one");
    let spent = |bucket: Bucket| row.spent[bucket as usize];
    assert_eq!((row.start, row.length), (100, 1000));
    assert_eq!(row.spent.iter().sum::<i64>(), row.length);
    assert_eq!(spent(Bucket::PhysicsRest), 20 + 10);
    assert_eq!(spent(Bucket::Crowd), 40);
    assert_eq!(spent(Bucket::ProcessRest), 10 + 20);
    assert_eq!((spent(Bucket::Draw), spent(Bucket::Render)), (60, 40));
    assert_eq!(spent(Bucket::Wait), 800);
    assert_eq!(row.work(), 200);
    assert_eq!(row.counter(Counter::PhysicsSteps), 2);
    assert_eq!(row.counter(Counter::Drawn), 1);
    // The next picture begins in the rest of its own work and not in the wait the one before ended in.
    ledger.keep_this_picture(true);
    ledger.switch_to(Bucket::Crowd, 1130);
    ledger.drawn(1150);
    ledger.begin_picture(2000);
    let next = ledger.rows().nth(1).expect("two");
    assert_eq!(next.spent[Bucket::ProcessRest as usize], 30);
}

#[test]
fn a_timed_call_inside_another_is_charged_to_itself_alone() {
    let mut ledger = ledger(1);
    ledger.begin_picture(0);
    ledger.keep_this_picture(true);
    let at = std::cell::Cell::new(0.0);
    let clock = || at.get();
    let mut timed = Timed {
        ledger: &mut ledger,
        clock: &clock,
    };
    assert!(timed.is_on());
    at.set(1.0);
    let outer = timed.enter(Bucket::Events);
    at.set(2.0);
    let inner = timed.enter(Bucket::UnitDraw);
    at.set(5.0);
    timed.leave(inner);
    at.set(6.0);
    timed.leave(outer);
    timed.drew(DrawKind::Events);
    ledger.drew_many(DrawKind::Events, 3);
    ledger.begin_picture(7000);
    let row = ledger.rows().next().expect("one");
    assert_eq!(row.spent[Bucket::Events as usize], 2000);
    assert_eq!(row.spent[Bucket::UnitDraw as usize], 3000);
    assert_eq!(row.spent[Bucket::ProcessRest as usize], 2000);
    assert_eq!(row.counter(Counter::TimerCalls), 2);
    assert_eq!(row.counter(Counter::DrawsEvents), 4);
}

#[test]
fn only_a_picture_that_is_to_be_kept_is_kept_and_the_ring_holds_the_newest() {
    let mut ledger = ledger(3);
    ledger.begin_picture(0);
    ledger.begin_picture(50);
    assert_eq!(ledger.count(), 0);
    let mut at = 100;
    for crowd in 1..=5 {
        at = picture(&mut ledger, at, crowd, 1000);
    }
    ledger.begin_picture(at);
    let kept: Vec<i64> = ledger
        .rows()
        .map(|row| row.spent[Bucket::Crowd as usize])
        .collect();
    assert_eq!(kept, [3, 4, 5]);
    assert_eq!(ledger.overwritten, 2);
    let (name, last) = ledger
        .last_by_system()
        .expect("kept")
        .find(|(name, _)| *name == "crowd")
        .expect("named");
    assert_eq!((name, last), ("crowd", 0.005));
}

#[test]
fn a_picture_is_slow_past_one_and_a_half_budgets_and_named_after_its_largest_work() {
    let mut ledger = ledger(8);
    let fits = |_: &str| true;
    let at = picture(&mut ledger, 0, 12_000, 15_000);
    assert_eq!(ledger.readout_line(&fits), "slow  none yet");
    let at = picture(&mut ledger, at, 12_000, 15_001);
    let at = picture(&mut ledger, at, 9_999, 40_000);
    let at = picture(&mut ledger, at, 10_000, 30_000);
    ledger.begin_picture(at);
    let rows: Vec<Row> = ledger.rows().copied().collect();
    assert_eq!(
        rows.iter().map(|row| row.slow).collect::<Vec<_>>(),
        [false, true, true, true]
    );
    assert_eq!(ledger.slow_cause(&rows[2]), "outside_callbacks");
    assert_eq!(ledger.slow_cause(&rows[3]), "crowd");
    assert_eq!(
        ledger.readout_line(&fits),
        "slow 30.0/10.0 ms  crowd 10.0  phys 0.0  proc 0.0"
    );
}

#[test]
fn the_slow_line_drops_costs_until_it_fits_and_names_what_held_it_up_outside() {
    let mut ledger = ledger(8);
    let at = picture(&mut ledger, 0, 20_000, 30_000);
    ledger.begin_picture(at);
    assert_eq!(
        ledger.readout_line(&|line| line.len() < 40),
        "slow 30.0/20.0 ms  crowd 20.0  phys 0.0"
    );
    let at = picture(&mut ledger, at, 1_000, 30_000);
    ledger.begin_picture(at);
    assert_eq!(
        ledger.readout_line(&|_| false),
        "slow 30.0/1.0 ms  outside callbacks"
    );
}

#[test]
fn the_file_says_the_percentiles_the_means_and_the_causes_apart_by_scenery() {
    let mut ledger = ledger(8);
    let mut at = picture(&mut ledger, 0, 1_000, 8_000);
    at = picture(&mut ledger, at, 14_000, 20_000);
    ledger.add(Counter::SceneryJobs, 1);
    at = picture(&mut ledger, at, 1_000, 40_000);
    ledger.begin_picture(at);
    let text = ledger.report(&[("run_seed", Json::Whole(7))]);
    let file = Json::parse(&text).expect("a file");
    let at = |path: &[&str]| {
        path.iter()
            .try_fold(&file, |here, name| here.get(name))
            .unwrap_or_else(|| panic!("{path:?}"))
            .clone()
    };
    let figure = |name: &str| at(&["summary", name]).as_f64().expect("a number");
    assert_eq!(figure("frames"), 3.0);
    assert_eq!(figure("slow_frames"), 2.0);
    assert_eq!(figure("frame_p50_ms"), 20.0);
    assert_eq!(figure("frame_max_ms"), 40.0);
    assert_eq!(figure("frames_over_budget"), 2.0);
    assert_eq!(figure("slow_frames_with_scenery_jobs"), 1.0);
    assert_eq!(figure("slow_frames_without_scenery_jobs"), 1.0);
    let cause = |of: &str, name: &str| at(&["summary", of, name]).as_f64();
    let all = "largest_cost_in_slow_frames";
    assert_eq!(cause(all, "crowd"), Some(1.0));
    assert_eq!(cause(all, "outside_callbacks"), Some(1.0));
    let mean = cause("mean_ms_per_frame", "crowd").expect("a mean");
    assert!((mean - 16.0 / 3.0).abs() < 1e-9);
    assert_eq!(cause("mean_ms_per_slow_frame", "crowd"), Some(7.5));
    assert_eq!(at(&["schema"]).as_str(), Some("nappy-frame-record"));
    assert_eq!(at(&["schema_version"]).as_f64(), Some(3.0));
    let columns = at(&["columns"]);
    let rows = at(&["rows"]);
    let width = |list: &Json| list.as_list().expect("a list").len();
    assert_eq!(width(&columns), width(&rows.as_list().expect("rows")[0]));
    assert_eq!(at(&["environment", "run_seed"]).as_f64(), Some(7.0));
    assert_eq!(
        at(&["environment", "display_budget_usec"]).as_f64(),
        Some(10_000.0)
    );
}

#[test]
fn what_runs_after_the_parts_of_a_step_is_the_tails_until_the_next_step_or_the_picture() {
    let mut ledger = ledger(1);
    ledger.begin_picture(0);
    ledger.keep_this_picture(true);
    ledger.physics_step(0);
    ledger.switch_to(Bucket::PhysicsTail, 10);
    ledger.physics_step(30);
    ledger.switch_to(Bucket::PhysicsTail, 35);
    ledger.steps_done(75);
    ledger.begin_picture(100);
    let row = ledger.rows().next().expect("one");
    assert_eq!(row.spent[Bucket::PhysicsTail as usize], 20 + 40);
    assert_eq!(row.spent[Bucket::PhysicsRest as usize], 10 + 5);
    assert_eq!(row.spent.iter().sum::<i64>(), row.length);
}

#[test]
fn a_picture_nobody_draws_charges_nothing_to_the_renderer() {
    let mut ledger = ledger(1);
    ledger.begin_picture(0);
    ledger.keep_this_picture(true);
    ledger.draw(40);
    ledger.begin_picture(1000);
    let row = ledger.rows().next().expect("one");
    assert_eq!(row.spent[Bucket::Render as usize], 0);
    assert_eq!(row.counter(Counter::Drawn), 0);
    assert_eq!(row.spent.iter().sum::<i64>(), row.length);
}

#[test]
fn every_kind_of_drawing_lands_on_the_counter_of_its_own_name() {
    let mut ledger = ledger(1);
    ledger.begin_picture(0);
    ledger.keep_this_picture(true);
    let kinds = [
        (DrawKind::Crowd, Counter::DrawsCrowd),
        (DrawKind::Events, Counter::DrawsEvents),
        (DrawKind::Halos, Counter::DrawsHalos),
        (DrawKind::Scenery, Counter::DrawsScenery),
        (DrawKind::Badges, Counter::DrawsBadges),
        (DrawKind::Player, Counter::DrawsPlayer),
        (DrawKind::Other, Counter::DrawsOther),
    ];
    for (many, (kind, _)) in (1..).zip(kinds) {
        ledger.drew_many(kind, many);
    }
    ledger.begin_picture(10);
    let row = ledger.rows().next().expect("one");
    for (many, (_, counter)) in (1..).zip(kinds) {
        assert_eq!(row.counter(counter), many, "{counter:?}");
    }
}

#[test]
fn a_picture_over_its_time_by_the_rigs_cost_alone_is_not_over_it_without() {
    let mut ledger = ledger(8);
    let mut at = 0;
    for (bucket, spent) in [(Bucket::Rig, 30_000), (Bucket::Crowd, 30_000)] {
        ledger.begin_picture(at);
        ledger.keep_this_picture(true);
        ledger.switch_to(bucket, at);
        ledger.drawn(at + 20_000);
        at += spent;
    }
    ledger.begin_picture(at);
    let file = Json::parse(&ledger.report(&[])).expect("a file");
    let summary = file.get("summary").expect("a summary");
    let figure = |name: &str| summary.get(name).and_then(Json::as_f64).expect("a number");
    assert_eq!(figure("frames_over_budget"), 2.0);
    assert_eq!(figure("frames_over_budget_without_rig"), 1.0);
    assert_eq!(figure("frame_max_ms"), 30.0);
    assert_eq!(figure("frame_without_rig_max_ms"), 30.0);
}

#[test]
fn each_value_of_a_row_stands_under_its_own_name_and_the_next_picture_is_not_kept_unasked() {
    let mut ledger = ledger(8);
    ledger.begin_picture(0);
    ledger.keep_this_picture(true);
    ledger.add(Counter::SceneryJobs, 3);
    ledger.drawn(10);
    ledger.begin_picture(100);
    // Nothing says to keep this one.
    ledger.begin_picture(200);
    assert_eq!(ledger.count(), 1);
    let file = Json::parse(&ledger.report(&[])).expect("a file");
    let list = |name: &str| file.get(name).and_then(Json::as_list).expect("a list");
    let row = list("rows")[0].as_list().expect("a row");
    let value = |name: &str| {
        let columns = list("columns").iter();
        let at = columns
            .map(Json::as_str)
            .position(|said| said == Some(name));
        row[at.expect("a column")].as_f64()
    };
    assert_eq!(value("jobs_scenery"), Some(3.0));
    assert_eq!(value("drawn"), Some(1.0));
}

#[test]
fn a_long_picture_nobody_asked_to_keep_is_not_kept_nor_counted_slow() {
    let mut ledger = ledger(8);
    ledger.begin_picture(0);
    ledger.begin_picture(100_000);
    assert_eq!(ledger.count(), 0);
    assert_eq!(ledger.readout_line(&|_| true), "slow  none yet");
    let file = Json::parse(&ledger.report(&[])).expect("a file");
    assert_eq!(
        file.get("slow_frames_ever").and_then(Json::as_f64),
        Some(0.0)
    );
}

#[test]
fn the_times_by_system_are_told_once_for_a_kept_picture_and_not_again_while_none_is_kept() {
    let mut ledger = ledger(8);
    assert!(ledger.last_by_system().is_none());
    let at = picture(&mut ledger, 0, 3_000, 10_000);
    ledger.begin_picture(at);
    let crowd = ledger
        .last_by_system()
        .and_then(|mut all| all.find(|(name, _)| *name == "crowd"));
    assert_eq!(crowd, Some(("crowd", 3.0)));
    // The game is paused: this picture and the ones after it are timed and not kept.
    ledger.begin_picture(at + 10_000);
    assert!(ledger.last_by_system().is_none());
    ledger.begin_picture(at + 20_000);
    assert!(ledger.last_by_system().is_none());
}

#[test]
fn a_picture_whose_unit_draws_take_just_their_budget_is_not_over_it() {
    let mut ledger = ledger(8);
    let mut at = 0;
    for spent in [WORK_AHEAD_BUDGET_USEC, WORK_AHEAD_BUDGET_USEC + 1] {
        ledger.begin_picture(at);
        ledger.keep_this_picture(true);
        ledger.switch_to(Bucket::UnitDraw, at);
        ledger.drawn(at + spent);
        at += 100_000;
    }
    ledger.begin_picture(at);
    let file = Json::parse(&ledger.report(&[])).expect("a file");
    let summary = file.get("summary").expect("a summary");
    let figure = |name: &str| summary.get(name).and_then(Json::as_f64);
    assert_eq!(figure("unit_draw_frames_over_budget"), Some(1.0));
    let most = (WORK_AHEAD_BUDGET_USEC + 1) as f64 / 1000.0;
    assert_eq!(figure("unit_draw_max_ms"), Some(most));
}
