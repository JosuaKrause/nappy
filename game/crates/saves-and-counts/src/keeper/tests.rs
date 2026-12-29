//! The rules of where and when the save is kept.

use super::*;
use ports::FakeStore;

const BUILD_TEXT: &str = "v1 (abc)";

fn release() -> BuildInfo {
    BuildInfo {
        version: "v1",
        commit: "abc",
        channel: BuildInfo::RELEASE,
    }
}

fn candidate() -> BuildInfo {
    BuildInfo {
        channel: BuildInfo::RELEASE_CANDIDATE,
        ..release()
    }
}

/// A page that is not published, as `/rc/next/` is.
fn tried_out() -> BuildInfo {
    BuildInfo {
        channel: "next",
        ..release()
    }
}

/// A windowed run of a release build, with `args` as its flags.
fn config(args: &[&str], query: &str, debug_build: bool) -> RunConfig {
    let args: Vec<String> = args.iter().map(|&word| word.to_owned()).collect();
    RunConfig::parse(&args, query, debug_build, false, None, false)
}

fn a_keeper() -> GameSave {
    let mut save = GameSave::new(&tried_out());
    save.configure(&config(&[], "", false));
    save
}

fn a_run() -> RunState {
    let mut run = RunState::new();
    run.start_run(4242);
    run
}

/// The store, the log and the list of what is told, as one test holds them.
#[derive(Default)]
struct Around {
    store: FakeStore,
    trace: RunTrace,
    told: Vec<Told>,
}

impl Around {
    fn write(&mut self, save: &mut GameSave, run: &RunState, walk: Walk) -> Option<u32> {
        save.write(
            run,
            walk,
            BUILD_TEXT,
            &mut self.store,
            &mut self.trace,
            &mut self.told,
        )
    }

    fn clear(&mut self, save: &mut GameSave) -> Option<u32> {
        save.clear(&mut self.store, &mut self.trace, &mut self.told)
    }

    fn settle(&mut self, save: &mut GameSave, key: &str, is_deletion: bool, refused: Option<&str>) {
        save.settle(key, is_deletion, refused, &mut self.trace, &mut self.told);
    }

    fn lines(&mut self) -> Vec<String> {
        self.trace
            .take()
            .into_iter()
            .map(|note| format!("{}: {}", note.kind, note.text))
            .collect()
    }
}

#[test]
fn the_release_and_the_candidate_keep_saves_of_their_own() {
    // The browser's store holds these names, so a change of one loses every run kept under it.
    assert_eq!(key_of(&release()), "save");
    assert_eq!(key_of(&candidate()), "save-rc");
    assert_eq!(name_of_the_old_file(&release()), "save.json");
    assert_eq!(name_of_the_old_file(&candidate()), "save-rc.json");
}

#[test]
fn nothing_is_ever_written_or_deleted_under_an_old_name() {
    for build in [release(), candidate()] {
        let old = ["save.json", "save-rc.json"];
        assert!(!old.contains(&key_of(&build)));
        let mut around = Around::default();
        for name in old {
            around
                .store
                .0
                .push((name.to_owned(), "the old save".to_owned()));
        }
        let mut save = GameSave::new(&build);
        save.configure(&config(&[], "", false));
        around.write(&mut save, &a_run(), Walk::Day);
        around.clear(&mut save);
        around.write(&mut save, &a_run(), Walk::Nothing);
        for name in old {
            assert_eq!(around.store.read(name), Some("the old save".to_owned()));
        }
        assert_eq!(around.store.0.len(), 4, "its save and the mark beside it");
    }
}

#[test]
fn only_the_players_own_game_has_a_save() {
    for (args, query, debug_build, uses) in [
        (&[][..], "", false, true),
        (&[][..], "", true, true),
        (&["--seed", "3"][..], "", true, false),
        (&["--no-save"][..], "", true, false),
        // A release build reads no command line.
        (&["--seed", "3"][..], "", false, true),
        (&[][..], "?debug=1", false, true),
        (&[][..], "?debug=1&day=12", false, false),
    ] {
        assert_eq!(
            uses_save(&config(args, query, debug_build)),
            uses,
            "{args:?} {query} {debug_build}"
        );
    }
    let headless = RunConfig::parse(&[], "", false, false, None, true);
    assert!(!uses_save(&headless));
}

#[test]
fn without_a_configuration_nothing_is_read_written_or_deleted() {
    let mut around = Around::default();
    let mut save = GameSave::new(&tried_out());
    around.store.0.push((
        key_of(&release()).to_owned(),
        file_text(&a_run(), Walk::Nothing, BUILD_TEXT),
    ));
    assert_eq!(save.try_resume(&mut RunState::new(), &around.store), None);
    assert_eq!(around.write(&mut save, &a_run(), Walk::Day), None);
    assert_eq!(around.clear(&mut save), None);
    assert!(around.told.is_empty());
    assert_eq!(around.store.0.len(), 1);
}

#[test]
fn a_run_that_is_not_the_players_own_writes_nothing() {
    let mut around = Around::default();
    let mut save = a_keeper();
    save.configure(&config(&["--seed", "3"], "", true));
    assert_eq!(around.write(&mut save, &a_run(), Walk::Day), None);
    assert!(around.store.0.is_empty());
}

#[test]
fn a_write_is_told_numbered_and_logged_and_can_be_read_back() {
    let mut around = Around::default();
    let mut save = a_keeper();
    let run = a_run();
    assert_eq!(around.write(&mut save, &run, Walk::Nothing), Some(1));
    assert_eq!(around.write(&mut save, &run, Walk::Section), Some(2));
    assert_eq!(around.write(&mut save, &run, Walk::Day), Some(3));
    assert_eq!(
        around.told,
        [
            Told::SaveWritten(1),
            Told::SaveWritten(2),
            Told::SaveWritten(3)
        ]
    );
    assert_eq!(
        around.lines(),
        [
            "save: wrote the save (between days)",
            "save: wrote the save (section under way)",
            "save: wrote the save (day under way)",
        ]
    );
    let mut back = RunState::new();
    assert_eq!(
        save.try_resume(&mut back, &around.store),
        Some(Resumed {
            day_under_way: true
        })
    );
    assert_eq!(back.header().run_seed(), 4242);
}

#[test]
fn a_run_that_has_ended_in_any_way_is_not_written() {
    for ending in [Ending::Bad, Ending::Neutral, Ending::Good] {
        let mut around = Around::default();
        let mut save = a_keeper();
        let mut run = a_run();
        run.header_mut().set_ending(ending);
        assert_eq!(around.write(&mut save, &run, Walk::Nothing), None);
        assert!(around.store.0.is_empty(), "{ending:?}");
        assert!(around.told.is_empty(), "{ending:?}");
    }
}

#[test]
fn a_number_is_never_used_twice_however_soon_the_browser_answers() {
    let mut around = Around::default();
    let mut save = a_keeper();
    let key = key_of(&release());
    for (nth, deletes) in [false, false, true, false].into_iter().enumerate() {
        let number = if deletes {
            around.clear(&mut save)
        } else {
            around.write(&mut save, &a_run(), Walk::Nothing)
        };
        assert_eq!(number, u32::try_from(nth + 1).ok());
        around.settle(&mut save, key, deletes, None);
    }
}

#[test]
fn a_deletion_is_told_only_where_there_was_a_save() {
    let mut around = Around::default();
    let mut save = a_keeper();
    assert_eq!(around.clear(&mut save), None);
    around.write(&mut save, &a_run(), Walk::Nothing);
    around.told.clear();
    around.lines();
    assert_eq!(around.clear(&mut save), Some(2));
    assert!(around.store.0.is_empty());
    assert_eq!(around.told, [Told::SaveDeleted(2)]);
    assert_eq!(around.lines(), ["save: deleted the save"]);
}

#[test]
fn the_browsers_answer_settles_the_oldest_change_of_its_kind() {
    let mut around = Around::default();
    let mut save = a_keeper();
    around.write(&mut save, &a_run(), Walk::Nothing);
    around.write(&mut save, &a_run(), Walk::Nothing);
    around.clear(&mut save);
    around.write(&mut save, &a_run(), Walk::Nothing);
    around.told.clear();
    around.lines();
    let key = key_of(&release());
    around.settle(&mut save, "settings", false, None);
    around.settle(&mut save, key, true, None);
    around.settle(&mut save, key, false, Some("full"));
    around.settle(&mut save, key, false, None);
    around.settle(&mut save, key, false, None);
    // Nothing of either kind waits any more.
    around.settle(&mut save, key, false, None);
    around.settle(&mut save, key, true, None);
    assert_eq!(
        around.told,
        [
            Told::SaveDeletionSettled {
                operation: 3,
                kept: true
            },
            Told::SaveSettled {
                operation: 1,
                kept: false
            },
            Told::SaveSettled {
                operation: 2,
                kept: true
            },
            Told::SaveSettled {
                operation: 4,
                kept: true
            },
        ]
    );
    assert_eq!(
        around.lines(),
        [
            "save: the browser dropped the deleted save",
            "save: the browser did not keep the save (full)",
            "save: the browser kept the save",
            "save: the browser kept the save",
        ]
    );
}

#[test]
fn a_deletion_the_browser_refuses_is_logged_as_one() {
    let mut around = Around::default();
    let mut save = a_keeper();
    around.write(&mut save, &a_run(), Walk::Nothing);
    around.clear(&mut save);
    around.lines();
    around.told.clear();
    around.settle(&mut save, key_of(&release()), true, Some("no"));
    assert_eq!(
        around.told,
        [Told::SaveDeletionSettled {
            operation: 2,
            kept: false
        }]
    );
    assert_eq!(
        around.lines(),
        ["save: the browser did not drop the deleted save (no)"]
    );
}

#[test]
fn a_run_carried_in_memory_comes_back_whole_and_unmarked() {
    let mut run = a_run();
    run.header_mut().set_day(8);
    run.restore_checkpoint(Some(&a_run().run_data()));
    let before = file_text(&run, Walk::Nothing, BUILD_TEXT);
    let mut carried = run.clone();
    GameSave::load_in_memory(&mut carried, BUILD_TEXT);
    assert!(!carried.facts().total_time_is_short());
    assert_eq!(carried.header().day(), 8);
    // The checkpoint comes back with its numbers as a file's are, so the text is compared after the same trip.
    let mut read_back = RunState::new();
    read(&mut read_back, &before);
    assert_eq!(
        file_text(&carried, Walk::Nothing, BUILD_TEXT),
        file_text(&read_back, Walk::Nothing, BUILD_TEXT)
    );
}

#[test]
fn an_old_save_is_read_by_the_same_reader_from_its_text() {
    let mut run = a_run();
    run.header_mut().set_day(11);
    let old = file_text(&run, Walk::Day, "v0.29.3 (a7972ae)");
    let mut taken_over = RunState::new();
    assert_eq!(
        read(&mut taken_over, &old),
        Some(Resumed {
            day_under_way: true
        })
    );
    assert_eq!(taken_over.header().day(), 11);
}

#[test]
fn a_run_with_no_save_yet_resumes_nothing() {
    let around = Around::default();
    let mut run = a_run();
    let before = run.clone();
    assert_eq!(a_keeper().try_resume(&mut run, &around.store), None);
    assert_eq!(run, before);
}

/// A keeper of a page the site publishes, at its own address.
fn a_published_keeper(build: &BuildInfo) -> GameSave {
    let mut save = GameSave::new(build);
    save.configure(&config(&[], "", false));
    save
}

/// The old game's file with a run of the seed `seed` on day 7, between two days.
fn an_old_run(seed: i64) -> String {
    let mut run = RunState::new();
    run.start_run(seed);
    run.header_mut().set_day(7);
    file_text(&run, Walk::Nothing, "v0 (old)")
}

/// What a page does with the old game's file as it opens, `None` where it does not ask for it.
fn opens(save: &GameSave, file: Option<&str>, store: &mut FakeStore) -> Option<OldRun> {
    save.old_file_to_ask_for(store)?;
    Some(save.try_the_old_run(&mut RunState::new(), file, store))
}

const GOES_ON: OldRun = OldRun::GoesOn(Resumed {
    day_under_way: false,
});

#[test]
fn a_page_tried_out_never_asks_for_an_old_run_and_keeps_only_its_save() {
    let mut around = Around::default();
    let mut save = a_published_keeper(&tried_out());
    assert_eq!(save.old_file_to_ask_for(&around.store), None);
    around.write(&mut save, &a_run(), Walk::Day);
    let names: Vec<&str> = around
        .store
        .0
        .iter()
        .map(|(name, _)| name.as_str())
        .collect();
    assert_eq!(names, ["save"]);
    around.clear(&mut save);
    assert!(around.store.0.is_empty());
}

#[test]
fn an_old_run_goes_on_until_this_page_has_a_save_and_never_once_a_run_has_ended_here() {
    for (build, file) in [(release(), "save.json"), (candidate(), "save-rc.json")] {
        let mut around = Around::default();
        let mut save = a_published_keeper(&build);
        for _ in 0..2 {
            assert_eq!(save.old_file_to_ask_for(&around.store), Some(file));
            let old = an_old_run(77);
            assert_eq!(opens(&save, Some(&old), &mut around.store), Some(GOES_ON));
        }
        around.write(&mut save, &a_run(), Walk::Day);
        assert_eq!(save.old_file_to_ask_for(&around.store), None, "its own");
        // The run ends, and the old file still lies where it lay.
        around.clear(&mut save);
        assert_eq!(save.old_file_to_ask_for(&around.store), None);
    }
}

/// The old game stays on the site: what is begun there after this page has looked is its own.
#[test]
fn a_run_begun_in_the_old_game_after_the_first_look_stays_there() {
    // A run was there, and another is now.
    let save = a_published_keeper(&candidate());
    let mut store = FakeStore::default();
    let (first, later) = (an_old_run(77), an_old_run(78));
    assert_eq!(opens(&save, Some(&first), &mut store), Some(GOES_ON));
    assert_eq!(
        opens(&save, Some(&later), &mut store),
        Some(OldRun::NotOurs)
    );
    assert_eq!(opens(&save, Some(&later), &mut store), None);

    // There was none.
    let mut store = FakeStore::default();
    assert_eq!(opens(&save, None, &mut store), Some(OldRun::NotOurs));
    assert_eq!(opens(&save, Some(&later), &mut store), None);
}

/// The same run played on in the old game is still the one that goes on, from where it stands now.
#[test]
fn an_old_run_played_on_there_is_taken_up_where_it_stands() {
    let save = a_published_keeper(&candidate());
    let mut store = FakeStore::default();
    opens(&save, Some(&an_old_run(77)), &mut store);
    let mut later = RunState::new();
    later.start_run(77);
    later.header_mut().set_day(9);
    let text = file_text(&later, Walk::Nothing, "v0 (old)");
    let mut run = RunState::new();
    let old = save.try_the_old_run(&mut run, Some(&text), &mut store);
    assert_eq!((old, run.day()), (GOES_ON, 9));
}

/// It may be whole the next time, and until then nothing says whose run it is.
#[test]
fn a_file_that_holds_no_run_this_game_reads_is_asked_for_again() {
    let whole = an_old_run(77);
    let earlier = whole.replace("\"format_version\":7", "\"format_version\":1");
    assert_ne!(whole, earlier);
    let save = a_published_keeper(&release());
    for (text, came_to) in [
        (&whole[..300], OldRun::Broken),
        ("", OldRun::Broken),
        ("{}", OldRun::Broken),
        ("{\"format_version\":7}", OldRun::Broken),
        (earlier.as_str(), OldRun::OfAnotherFormat),
    ] {
        let mut store = FakeStore::default();
        assert_eq!(opens(&save, Some(text), &mut store), Some(came_to));
        assert!(store.0.is_empty());
        assert_eq!(opens(&save, Some(&whole), &mut store), Some(GOES_ON));
    }
}

/// A run taken up from the old game can end before this page has written it anywhere.
#[test]
fn a_run_that_ends_before_it_was_ever_written_is_not_asked_for_again() {
    let mut around = Around::default();
    let mut save = a_published_keeper(&release());
    opens(&save, Some(&an_old_run(77)), &mut around.store);
    assert_eq!(around.clear(&mut save), None, "there is nothing to delete");
    assert!(around.told.is_empty());
    assert_eq!(save.old_file_to_ask_for(&around.store), None);
}

/// The run it holds is the one to go on with, whichever of the two was begun first.
#[test]
fn a_page_with_a_save_of_its_own_asks_for_no_other() {
    let save = a_published_keeper(&release());
    let store = FakeStore(vec![(key_of(&release()).to_owned(), "a save".to_owned())]);
    assert_eq!(save.old_file_to_ask_for(&store), None);
}

/// The release candidate is served beside the release, and each looks at the old game of its own channel.
#[test]
fn what_ended_in_one_channel_stops_nothing_for_the_other() {
    let mut around = Around::default();
    around.write(&mut a_published_keeper(&release()), &a_run(), Walk::Day);
    around.clear(&mut a_published_keeper(&release()));
    let candidate = a_published_keeper(&candidate());
    assert_eq!(
        candidate.old_file_to_ask_for(&around.store),
        Some("save-rc.json")
    );
}

#[test]
fn a_day_tried_out_asks_for_no_old_save() {
    let mut save = GameSave::new(&release());
    assert_eq!(save.old_file_to_ask_for(&FakeStore::default()), None);
    save.configure(&config(&["--seed", "3"], "", true));
    assert_eq!(save.old_file_to_ask_for(&FakeStore::default()), None);
}

/// A save of another format is dropped as the old game drops it; one that is no save at all is a fault.
#[test]
fn a_save_that_is_none_is_broken_and_one_of_another_format_is_not() {
    let save = a_keeper();
    let whole = an_old_run(77);
    let other = whole.replace("\"format_version\":7", "\"format_version\":8");
    for (text, is_broken) in [(&whole[..], false), (&other, false), (&whole[..300], true)] {
        let store = FakeStore(vec![("save".to_owned(), text.to_owned())]);
        assert_eq!(save.is_broken(&store), is_broken);
    }
    assert!(!save.is_broken(&FakeStore::default()), "there is none");

    // A day tried out leaves the save alone, whatever is in it.
    let mut save = GameSave::new(&release());
    save.configure(&config(&["--seed", "3"], "", true));
    let store = FakeStore(vec![("save".to_owned(), whole[..300].to_owned())]);
    assert!(!save.is_broken(&store));
}
