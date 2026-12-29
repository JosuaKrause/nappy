//! What the keeper of a run writes, reads, deletes and says, and in what order.

use super::*;
use base::screen::DESIGN_SIZE;
use base::tuning;
use ports::{FakePage, FakeStore};
use saves_and_counts::file_text;

/// The page as it stands once the new game has taken over, with a browser that keeps what it is given.
struct Around {
    kept: KeptRun,
    config: RunConfig,
    store: FakeStore,
    page: FakePage,
}

impl Around {
    /// What it noted for the log since this was asked last.
    fn notes(&mut self) -> Vec<String> {
        let notes = self.kept.notes().take().into_iter();
        notes
            .map(|note| format!("{} {}", note.kind, note.text))
            .collect()
    }

    fn with(store: FakeStore) -> Self {
        let config = RunConfig::parse(&[], "", false, false, None, false);
        let build = BuildInfo {
            version: "v1",
            commit: "abc",
            channel: BuildInfo::RELEASE,
        };
        let gate = Gate::of(true, &config, &build, true);
        Self {
            kept: KeptRun::new(&build, "v1".to_owned(), &config, gate),
            config,
            store,
            page: FakePage::default(),
        }
    }

    /// A browser in which `run` was closed.
    fn holding(run: &RunState, walk: Walk) -> Self {
        let text = file_text(run, walk, "v1");
        Self::with(FakeStore(vec![("save".to_owned(), text)]))
    }

    fn begin(&mut self, has_broken: bool) -> (RunState, Option<TakenUp>) {
        self.begin_with(has_broken, None)
    }

    /// The same where the old game's file was asked for, and what became of it.
    fn begin_with(
        &mut self,
        has_broken: bool,
        old_save: Option<&OldFile>,
    ) -> (RunState, Option<TakenUp>) {
        let begins = (4242, &self.config);
        let outside = (
            &mut self.store as &mut dyn Store,
            &mut self.page as &mut dyn Page,
        );
        self.kept.begin(begins, has_broken, old_save, outside)
    }

    fn carry_out(&mut self, dues: Vec<Due>) {
        self.kept.carry_out(dues, (&mut self.store, &mut self.page));
    }

    fn settle(&mut self, is_deletion: bool, refused: Option<&str>) {
        let settled = Settled {
            key: "save".to_owned(),
            is_deletion,
            refused: refused.map(str::to_owned),
        };
        self.kept.settle(&[settled], &mut self.page);
    }

    fn saved(&self) -> Option<&str> {
        let mut kept = self.store.0.iter();
        kept.find(|(name, _)| name == "save")
            .map(|(_, text)| text.as_str())
    }
}

fn a_run(day: i64, nerves: i64, is_hard: bool) -> RunState {
    let mut run = RunState::new();
    run.start_run(77);
    run.header_mut().set_day(day);
    run.header_mut().set_nerves(nerves);
    run.restore_mode(is_hard);
    run
}

#[test]
fn a_browser_that_keeps_nothing_begins_a_new_run_and_writes_nothing() {
    let mut around = Around::with(FakeStore::default());
    let (run, taken_up) = around.begin(false);
    assert_eq!((run.header().run_seed(), run.day()), (4242, 1));
    assert_eq!(taken_up, None);
    assert_eq!(around.saved(), None);
    assert_eq!(around.page.counts, ["nappy-run-fresh"]);
}

/// The nerve is counted off in the run, and not in the file before the dawn is made: closed until then, it costs the same one
/// again and never two.
#[test]
fn a_day_the_page_was_closed_in_costs_its_nerve_and_the_file_waits_for_the_dawn() {
    let mut around = Around::holding(&a_run(5, 3, false), Walk::Day);
    let before = around.saved().map(str::to_owned);
    let (run, taken_up) = around.begin(false);
    assert_eq!((run.header().run_seed(), run.day()), (77, 5));
    assert_eq!(run.header().nerves(), 2);
    let taken_up = taken_up.expect("a saved run");
    assert!(taken_up.cost_a_nerve && taken_up.writes_the_dawn);
    assert_eq!(around.saved().map(str::to_owned), before);
    assert_eq!(around.page.counts, ["nappy-run-resumed-day-5"]);
    assert!(around.notes()[0].starts_with("nerve spent a nerve on day 5"));
}

#[test]
fn a_run_closed_between_two_days_goes_on_as_it_was() {
    let mut around = Around::holding(&a_run(5, 3, false), Walk::Nothing);
    let (run, taken_up) = around.begin(false);
    assert_eq!((run.day(), run.header().nerves()), (5, 3));
    let taken_up = taken_up.expect("a saved run");
    assert!(!taken_up.cost_a_nerve && !taken_up.writes_the_dawn);
}

#[test]
fn the_last_nerve_goes_back_to_the_checkpoint_and_says_from_where() {
    let mut around = Around::holding(&a_run(6, 1, false), Walk::Day);
    let (run, taken_up) = around.begin(false);
    assert_eq!(
        (run.day(), run.header().nerves()),
        (1, tuning::STARTING_NERVES)
    );
    assert!(taken_up.is_some_and(|run| run.went_back_to_the_checkpoint));
    let counts = ["nappy-run-resumed-day-6", "nappy-checkpoint-1-from-day-6"];
    assert_eq!(around.page.counts, counts);
    assert!(
        around.saved().is_some(),
        "kept until the dawn is written, or a page closed while the city is made has lost the run"
    );
}

/// Left there, the run would be back at every visit with its last nerve and be lost again.
#[test]
fn a_hard_run_the_load_ends_leaves_no_save() {
    let mut around = Around::holding(&a_run(6, 1, true), Walk::Day);
    let (run, taken_up) = around.begin(false);
    assert_eq!(run.header().ending(), Ending::Bad);
    assert!(taken_up.is_some(), "it is no new run");
    assert_eq!(around.saved(), None);
    assert_eq!(
        around.page.counts,
        ["nappy-run-resumed-day-6", "nappy-ending-bad"]
    );
}

/// The page says so as it stops. What the attempt had spent is there again, as after a day that was lost.
#[test]
fn a_day_a_fault_of_ours_stopped_costs_no_nerve_and_begins_at_its_dawn() {
    let mut run = a_run(5, 1, true);
    run.begin_day(&mut RunTrace::new());
    run.attempt_spend_mut().consume_one_shot("a_one_shot");
    run.settled_mut().remember(5, base::Cell::new(3, 3));
    let mut around = Around::holding(&run, Walk::Day);
    let (mut run, taken_up) = around.begin(true);
    assert_eq!((run.day(), run.header().nerves()), (5, 1));
    assert!(run.attempt_spend().consumed_one_shots().is_empty());
    run.header_mut().set_day(6);
    assert!(run.settled_this_act().is_empty());
    let taken_up = taken_up.expect("a saved run");
    assert!(taken_up.writes_the_dawn && !taken_up.cost_a_nerve);
    assert!(!taken_up.went_back_to_the_checkpoint);
}

#[test]
fn what_is_owed_is_carried_out_in_its_order() {
    let mut around = Around::with(FakeStore::default());
    let write = |day| Due::Write(Walk::Nothing, Box::new(a_run(day, 3, false)));
    around.carry_out(vec![write(2), write(3)]);
    let (run, _) = around.begin(false);
    assert_eq!(run.day(), 3);
    around.carry_out(vec![write(4), Due::Clear]);
    assert_eq!(around.saved(), None);
    around.carry_out(vec![Due::Clear, write(5)]);
    assert!(around.saved().is_some());
}

#[test]
fn a_run_thrown_away_is_counted_and_leaves_no_save_and_one_that_ended_is_no_restart() {
    for (has_ended, counts) in [(false, vec!["nappy-day-6-restarted"]), (true, vec![])] {
        let mut run = a_run(6, 2, false);
        let mut around = Around::holding(&run, Walk::Day);
        if has_ended {
            run.header_mut().set_ending(Ending::Neutral);
        }
        around
            .kept
            .throw_away(&run, (&mut around.store, &mut around.page));
        assert_eq!(around.saved(), None);
        assert_eq!(around.page.counts, counts);
    }
}

/// The pictures of the sign as it stands.
fn sign(around: &Around) -> Vec<String> {
    let made = crate::Made::of(&crate::tried::table()).expect("the table is read");
    let paper = crate::front::paper(&made);
    let mut list = DrawList::default();
    around.kept.draw(&paper, &mut list);
    let named = list.drawn().iter().map(|drawn| match &drawn.what {
        paint::Shape::Picture { picture, on, .. } => {
            assert!(on.end().x() < DESIGN_SIZE.x() && on.end().y() < DESIGN_SIZE.y());
            made.pictures().name(*picture).to_owned()
        }
        other => panic!("{other:?}"),
    });
    named.collect()
}

#[test]
fn a_change_the_browser_keeps_shows_the_disk_until_it_answered_and_a_while_after() {
    let mut around = Around::with(FakeStore::default());
    assert!(sign(&around).is_empty());
    let run = Box::new(a_run(2, 3, false));
    around.carry_out(vec![Due::Write(Walk::Day, run)]);
    around.kept.step(5.0);
    assert_eq!(sign(&around), ["ui/save"], "no answer came yet");
    around.settle(false, None);
    around.kept.step(5.0);
    assert!(sign(&around).is_empty());
    let lines = [
        "save wrote the save (day under way)",
        "save the browser kept the save",
    ];
    assert_eq!(around.notes(), lines);
}

/// A window in which nothing is kept: she plays on, the disk is struck through, and the log has the browser's own words.
#[test]
fn a_change_the_browser_refuses_is_said_once() {
    let mut around = Around::with(FakeStore::default());
    let run = Box::new(a_run(2, 3, false));
    around.carry_out(vec![Due::Write(Walk::Day, run)]);
    around.settle(false, Some("it is full"));
    assert_eq!(sign(&around), ["ui/save_unavailable"]);
    around.settle(false, Some("it is full"));
    let refused = |line: &&String| line.contains("did not keep the save (it is full)");
    assert_eq!(around.notes().iter().filter(refused).count(), 1);
}

#[test]
fn everything_the_run_says_reaches_whoever_counts_it() {
    let said = [
        (RunNews::NervesChanged(2), Told::NervesChanged(2)),
        (
            RunNews::ResistanceProgressChanged(4),
            Told::ResistanceProgress(4),
        ),
        (
            RunNews::WentBackToACheckpoint {
                to_day: 8,
                lost_on: 10,
            },
            Told::WentBackToACheckpoint {
                day: 8,
                lost_day: 10,
            },
        ),
        (
            RunNews::ResistanceStepCompleted(3),
            Told::ResistanceStepCompleted(3),
        ),
        (
            RunNews::ResistanceStepFailed(5),
            Told::ResistanceStepFailed(5),
        ),
        (
            RunNews::RunEnded(Ending::Good),
            Told::RunEnded(Ending::Good),
        ),
    ];
    for (news, told) in said {
        assert_eq!(told_of(news), told);
    }
}

/// Why there is no run to go on with is said in the log, and counted where it is a fault. A new run begins each time.
#[test]
fn an_old_file_that_gives_no_run_begins_a_new_one_and_says_why() {
    let run = a_run(5, 3, false);
    let whole = file_text(&run, Walk::Nothing, "v0");
    let there = |text: &str| OldFile::There(text.to_owned());
    for (file, line, fault) in [
        (
            OldFile::NotThere,
            "save no run of the old game's goes on here",
            None,
        ),
        (
            OldFile::DidNotCome("refused".to_owned()),
            "save the old game's save did not come (refused)",
            Some("nappy-fault-old-save-did-not-come"),
        ),
        (
            there(&whole[..200]),
            "save the old game's save cannot be read",
            Some("nappy-fault-old-save-broken"),
        ),
        (
            there(&whole.replace("\"format_version\":7", "\"format_version\":1")),
            "save the old game's save is of another format, and stays there",
            None,
        ),
    ] {
        let mut around = Around::with(FakeStore::default());
        let (run, taken_up) = around.begin_with(false, Some(&file));
        assert_eq!((run.header().run_seed(), run.day()), (4242, 1), "{file:?}");
        assert_eq!(taken_up, None);
        assert_eq!(around.notes(), [line]);
        let faults: Vec<&str> = around.page.counts.iter().map(String::as_str).collect();
        let fresh = Some("nappy-run-fresh");
        let expected: Vec<&str> = fault.into_iter().chain(fresh).collect();
        assert_eq!(faults, expected, "{file:?}");
    }
}

#[test]
fn a_run_of_the_old_game_goes_on_and_says_so() {
    let mut around = Around::with(FakeStore::default());
    let run = a_run(5, 3, true);
    let file = OldFile::There(file_text(&run, Walk::Nothing, "v0"));
    let (found, taken_up) = around.begin_with(false, Some(&file));
    assert_eq!(found, run);
    assert!(taken_up.is_some_and(|run| !run.cost_a_nerve));
    let line = "save the old game's run goes on here, on day 5";
    assert_eq!(around.notes(), [line]);
    assert_eq!(around.page.counts, ["nappy-run-resumed-day-5"]);
}

/// Another window can write this page's save while the old file is still on its way.
#[test]
fn a_save_that_came_while_the_old_file_was_asked_for_goes_before_it() {
    let own = a_run(6, 2, false);
    let mut around = Around::holding(&own, Walk::Nothing);
    let old = OldFile::There(file_text(&a_run(5, 3, true), Walk::Nothing, "v0"));
    let (found, _) = around.begin_with(false, Some(&old));
    assert_eq!(found, own);
    assert!(around.notes().is_empty(), "nothing is said of the old one");
}

#[test]
fn a_save_of_this_page_that_is_none_is_said_and_counted() {
    let broken = FakeStore(vec![("save".to_owned(), "{\"format_ver".to_owned())]);
    let mut around = Around::with(broken);
    let (run, taken_up) = around.begin(false);
    assert_eq!((run.day(), taken_up), (1, None));
    assert_eq!(around.notes(), ["save the save cannot be read"]);
    assert_eq!(
        around.page.counts,
        ["nappy-fault-save-broken", "nappy-run-fresh"]
    );
}
