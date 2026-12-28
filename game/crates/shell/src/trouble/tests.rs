use super::*;

fn fault() -> Fault {
    Fault {
        what: "index out of bounds\n\"3\"".to_owned(),
        place: "crates/crowd/src/lib.rs:12:5".to_owned(),
        build: "rc 7".to_owned(),
    }
}

#[test]
fn a_fault_is_read_back_as_it_was_kept() {
    assert_eq!(Fault::read(&fault().text()), fault());
}

#[test]
fn its_line_for_the_log_is_one_line() {
    let line = fault().line();
    assert!(
        line.contains("crates/crowd/src/lib.rs:12:5")
            && line.contains("rc 7")
            && !line.contains('\n')
    );
}

#[test]
fn a_text_nobody_can_read_is_a_fault_all_the_same() {
    for text in ["", "{", "[]", "{\"what\": 3}"] {
        assert!(!Fault::read(text).what.is_empty(), "{text}");
    }
}

#[test]
fn an_endless_message_takes_no_room_from_the_save() {
    let long = Fault {
        what: "ä".repeat(LONGEST * 5),
        ..fault()
    };
    assert_eq!(Fault::read(&long.text()).what.chars().count(), LONGEST);
}

#[test]
fn the_pages_own_script_says_the_same_fault_sentences() {
    let page = include_str!("../../page/index.html");
    for word in [FAULT_SENTENCE, NO_START_SENTENCE] {
        assert!(page.contains(&format!("\"{word}\"")), "{word}");
    }
}

/// The page's own script is handed the name by the program, since only the program knows whether it is a trial.
#[test]
fn a_fault_of_a_trial_is_kept_under_a_name_of_its_own() {
    assert_eq!(fault_name(true), "nappy-rust-trial/fault");
    assert_eq!(fault_name(false), "nappy-game/fault");
    let page = include_str!("../../page/index.html");
    assert!(page.contains("localStorage.setItem(window.nappyFaultName, "));
}

/// Where a fault stopped names its count, the same from every machine: nothing of the folder the page was built in.
#[test]
fn a_fault_is_counted_by_its_crate_file_and_line_alone() {
    let counted = [
        ("crates/crowd/src/lib.rs:12:5", "nappy-fault-crowd-lib-12"),
        (
            "crates/the-game/src/page/Old_stage.rs:7:1",
            "nappy-fault-the-game-page-old-stage-7",
        ),
        (
            "/somewhere/registry/src/index-1/indexmap-2.0.0/src/map.rs:3:9",
            "nappy-fault-indexmap-2.0.0-map-3",
        ),
        ("made.rs:4:2", "nappy-fault-made-4"),
        ("", "nappy-fault"),
    ];
    for (place, name) in counted {
        assert_eq!(counted_as(place), name, "{place}");
    }
}
