use super::*;

const ZERO: Cell = Cell::ZERO;
const ARROWS: [Cell; 4] = [
    Cell::new(-1, 0),
    Cell::new(1, 0),
    Cell::new(0, -1),
    Cell::new(0, 1),
];
/// The hints that are said with no name, by the ids the hints give them. The other two, a thing seen and a door, are
/// said by what she calls it. A hint added to the game has to be added here: this part cannot ask the hints for theirs.
const PLAIN_HINTS: [&str; 8] = [
    "back_to_route",
    "use_zebra",
    "turn_back",
    "cross_street",
    "way_to_park",
    "chalk_mark",
    "turn_here",
    "head_home",
];
const CASES: [Kind; 2] = [Kind::Cross, Kind::KeepAway];

fn said_of_a_thing(case: Kind, called: &str) -> String {
    line_for("walk_wide", ZERO, seen_case::id_of(case), called)
}

#[test]
fn every_hint_has_a_line_with_and_without_an_arrow_and_each_is_listed() {
    let listed = every_line();
    for hint in PLAIN_HINTS {
        for arrow in ARROWS.into_iter().chain([ZERO]) {
            let line = line_for(hint, arrow, "", "");
            assert!(!line.is_empty(), "{hint} says nothing with {arrow:?}");
            assert!(listed.contains(&line), "{line} is not listed");
        }
    }
    let mut once = listed.clone();
    once.sort_unstable();
    once.dedup();
    assert_eq!(once.len(), listed.len(), "a line is listed twice");
}

/// She cannot know where the park is, so no line of the wrong way depends on the way its arrow points.
#[test]
fn the_wrong_way_says_one_line_for_every_arrow_another_on_a_shut_street_and_a_third_without() {
    let said = |arrow, about| line_for("back_to_route", arrow, about, "");
    let (going_on, shut) = (said(ARROWS[0], ""), said(ARROWS[0], SHUT_WAY));
    let without = said(ZERO, "");
    assert_eq!(said(ZERO, SHUT_WAY), without);
    for arrow in ARROWS {
        assert_eq!(said(arrow, ""), going_on, "{arrow:?}");
        assert_eq!(said(arrow, SHUT_WAY), shut, "{arrow:?}");
    }
    assert!(going_on != shut && going_on != without && shut != without);
    assert!(every_line().contains(&shut));
}

/// The arrow is what says which way: at a barrier one line stands with an arrow and another without.
#[test]
fn the_barrier_says_to_turn_back_only_with_an_arrow() {
    assert_eq!(line_for("turn_back", ZERO, "", ""), texts::THOUGHT_BLOCKED);
    for arrow in ARROWS {
        let line = line_for("turn_back", arrow, "", "");
        assert_eq!(line, texts::THOUGHT_BLOCKED_GO_BACK, "{arrow:?}");
    }
}

#[test]
fn an_id_no_hint_has_says_nothing() {
    for hint in ["no_such_hint", ""] {
        assert_eq!(line_for(hint, ARROWS[0], "", ""), "", "{hint}");
    }
}

/// A booth is a gatehouse to her (inbox #436 in minty-hedgehog), and a door she has no name for says nothing.
#[test]
fn a_door_she_may_walk_through_has_its_own_line() {
    let hut = line_for("walk_through_hut", ZERO, "", HUT);
    assert!(hut.to_lowercase().contains("gatehouse"), "{hut}");
    assert!(every_line().contains(&hut));
    for called in ["", "no_such_door"] {
        assert_eq!(line_for("walk_through_hut", ZERO, "", called), "");
    }
}

#[test]
fn every_thing_is_named_with_what_it_does_and_no_two_things_or_cases_say_one_line() {
    let listed = every_line();
    let mut said: Vec<String> = Vec::new();
    assert!(!texts::THING_NAMES.is_empty());
    for (called, name) in texts::THING_NAMES {
        let sound = texts::THING_SOUNDS.iter().find(|(key, _)| key == called);
        let sound = sound.expect("a thing she names makes a sound").1;
        for case in CASES {
            let line = said_of_a_thing(case, called);
            let lower = line.to_lowercase();
            assert!(lower.starts_with(&format!("{name} {sound}")), "{line}");
            assert!(
                line.starts_with(|first: char| first.is_uppercase()),
                "{line}"
            );
            assert!(listed.contains(&line), "{line} is not listed");
            assert!(!said.contains(&line), "{line} is said twice");
            said.push(line);
        }
    }
    for (case, sentence) in [
        (Kind::Cross, texts::THOUGHT_CROSS),
        (Kind::KeepAway, texts::THOUGHT_KEEP_AWAY),
    ] {
        let end = sentence.rsplit("%s").next().expect("an end");
        assert!(said_of_a_thing(case, "dog").ends_with(end), "{case:?}");
    }
}

#[test]
fn a_thing_with_no_case_or_no_name_says_nothing() {
    let keep_away = seen_case::id_of(Kind::KeepAway);
    for (about, called) in [
        ("", ""),
        (keep_away, ""),
        ("", "dog"),
        (keep_away, "no_such_thing"),
        ("no_such_case", "dog"),
    ] {
        let line = line_for("walk_wide", ZERO, about, called);
        assert_eq!(line, "", "{about}, {called}");
    }
}

/// "those diners are chattering" and "that guy is yelling", never "that guy are".
#[test]
fn a_name_and_its_sound_agree_in_number() {
    for (called, name) in texts::THING_NAMES {
        let sound = texts::THING_SOUNDS.iter().find(|(key, _)| key == called);
        let sound = sound.expect("a sound").1;
        let is_plural = name.starts_with("those ");
        assert!(is_plural || name.starts_with("that "), "{name}");
        assert_eq!(sound.starts_with("are "), is_plural, "{name} {sound}");
        assert_eq!(sound.starts_with("is "), !is_plural, "{name} {sound}");
    }
}

/// Her thoughts are to herself and name what a thing does (inbox #2079 and #2080 in dappled-otter): none speaks to a
/// listener or says a timing, a pattern or a measure of the noise.
#[test]
fn no_thought_speaks_to_a_listener_or_says_a_timing() {
    let banned = [
        "let's",
        "we",
        "we're",
        "us",
        "our",
        "you",
        "your",
        "burst",
        "bursts",
        "interval",
        "intervals",
        "pulse",
        "pulses",
        "every",
        "between",
        "stops",
        "seconds",
    ];
    for line in every_line() {
        let lower = line.to_lowercase();
        assert!(!lower.contains("let us"), "{line}");
        for word in lower.split([' ', '.', ',', '?']) {
            assert!(!banned.contains(&word), "'{line}' says '{word}'");
        }
    }
}
