use super::{GROUPS_THAT_MAY, IN_EACH_STEP, SEAMS, Says, of_group};
use crate::groups::{GROUPS, place_of};
use crate::step::{Kept, Step, put};
use ports::fingerprint::Value::{F32, F64, I32, U8, U32};

/// A step with what decides: her hold and the mark over her, the day's phase and how many events are live.
fn a_step(number: u32, hold: u8, alert: u8, phase: u8, events: u32) -> Step {
    let mut step = Step {
        number,
        ..Step::default()
    };
    let zeros = [F32(0.0); 6];
    let her = [&zeros[..], &[F64(0.0), U8(hold), U8(alert), F64(0.0)]].concat();
    let day = [U8(phase), F64(9.0), I32(3), I32(0), U32(0)];
    for (name, thing) in [("her", &her[..]), ("day", &day[..])] {
        let filled = &mut step.groups[place_of(name)];
        (filled.kept, filled.things) = (Kept::Whole, 1);
        for value in thing {
            put(*value, &mut filled.bytes);
        }
    }
    let live = &mut step.groups[place_of("events")];
    (live.kept, live.things) = (Kept::Fingerprint, events);
    step
}

fn says(now: (Step, Step), before: Option<(Step, Step)>) -> Says {
    Says::of(&now, before.as_ref(), 6, 12)
}

fn twice(step: Step) -> (Step, Step) {
    (step.clone(), step)
}

#[test]
fn she_comes_to_be_held_where_a_hold_or_the_mark_over_her_comes_up_in_either_game() {
    let of = |hold, alert| a_step(5, hold, alert, 0, 1);
    for (before, now, wanted) in [
        ((0, 0), (0, 0), false),
        ((0, 0), (1, 0), true),
        ((1, 0), (1, 0), false),
        ((1, 0), (0, 0), false),
        ((1, 0), (4, 0), true), // let go and hidden in one step
        ((0, 0), (0, 1), true),
        ((0, 1), (0, 2), true),
        ((0, 2), (0, 1), false),
    ] {
        let (was, still, is) = (
            of(before.0, before.1),
            of(before.0, before.1),
            of(now.0, now.1),
        );
        let looked = |now| says(now, Some(twice(was.clone()))).she_is_held;
        assert_eq!(looked(twice(is.clone())), wanted, "{before:?} {now:?}");
        assert_eq!(
            looked((still.clone(), is.clone())),
            wanted,
            "the right alone"
        );
        assert_eq!(looked((is, still)), wanted, "the left alone");
    }
    // What was before the first step nobody says.
    assert!(!says(twice(of(1, 2)), None).she_is_held);
}

/// A comparison that leaves her out is no proof that nobody held her: what nobody knows excuses nothing.
#[test]
fn where_neither_says_how_she_is_nothing_says_that_she_was_not_held() {
    let quiet = a_step(5, 0, 0, 0, 1);
    let mut unsaid = quiet.clone();
    unsaid.groups[place_of("her")].kept = Kept::Unsaid;
    let held = |now, before| says(now, Some(before)).she_is_held;
    assert!(held(twice(unsaid.clone()), twice(unsaid.clone())));
    assert!(held(twice(unsaid.clone()), twice(quiet.clone())));
    assert!(held(twice(quiet.clone()), twice(unsaid.clone())));
    // Where one of the two says, it decides.
    for now in [
        (quiet.clone(), unsaid.clone()),
        (unsaid.clone(), quiet.clone()),
    ] {
        assert!(!held(now.clone(), now));
    }
    assert!(!says(twice(unsaid), None).she_is_held, "the first step");
}

#[test]
fn a_day_is_over_where_both_say_so_and_an_event_is_live_where_one_does() {
    let of = |phase, events| a_step(5, 0, 0, phase, events);
    assert!(says(twice(of(2, 0)), None).is_over);
    for (one, two) in [(1, 1), (2, 1), (1, 2)] {
        assert!(!says((of(one, 0), of(two, 0)), None).is_over);
    }
    assert!(!says(twice(of(1, 0)), None).has_an_event);
    assert!(says((of(1, 0), of(1, 3)), None).has_an_event);
    let mut unsaid = of(1, 0);
    unsaid.groups[place_of("events")].kept = Kept::Unsaid;
    assert!(says((of(1, 0), unsaid), None).has_an_event, "nobody knows");
    let mut unsaid = of(2, 0);
    unsaid.groups[place_of("day")].kept = Kept::Unsaid;
    assert!(!says(twice(unsaid), None).is_over);
}

#[test]
fn the_last_step_and_the_first_day_are_told_by_the_head() {
    let of = |number, day| Says::of(&twice(a_step(number, 0, 0, 0, 0)), None, day, 12);
    assert!(!of(11, 1).is_the_last && of(12, 1).is_the_last);
    assert!(of(3, 1).is_day_one && !of(3, 2).is_day_one);
}

/// Each condition of the list is met and not met once, and says in which way.
#[test]
fn what_is_owed_hangs_on_what_the_step_says() {
    let quiet = Says {
        is_day_one: false,
        is_the_last: false,
        is_over: false,
        she_is_held: false,
        has_an_event: true,
    };
    let owed = |name: &str, says: Says| of_group(place_of(name)).is_owed_in(says);
    let at_the_end = Says {
        is_the_last: true,
        is_over: true,
        ..quiet
    };
    let held = Says {
        she_is_held: true,
        ..quiet
    };
    let day_one = Says {
        is_day_one: true,
        ..quiet
    };
    assert!(owed("given", quiet) && !owed("given", at_the_end));
    assert!(owed("drawn", quiet) && !owed("drawn", at_the_end));
    assert!(owed("her", quiet) && owed("her", at_the_end));
    assert!(owed("cars", quiet) && !owed("cars", day_one));
    assert!(!owed("orders to her", quiet) && owed("orders to her", held));
    assert!(!owed("told", quiet) && owed("told", at_the_end));
    assert!(!owed("events", quiet) && !owed("warnings", quiet));
    for seam in &SEAMS {
        let always = ["the live events", "what is in view"].contains(&seam.name);
        assert_eq!(seam.is_owed_in(quiet), always, "{}", seam.name);
        assert!(!seam.is_owed_in(at_the_end), "{}", seam.name);
        // Over in an earlier step, or the last step of a day that still runs.
        for half in [
            Says {
                is_over: true,
                ..quiet
            },
            Says {
                is_the_last: true,
                ..quiet
            },
        ] {
            assert_eq!(seam.is_owed_in(half), always, "{}", seam.name);
        }
        for day_one in [true, false] {
            let with = seam.is_owed_in_a_walk(day_one, true);
            assert_eq!(with, always || seam.name == "the way-finder");
            assert_eq!(seam.is_owed_in_a_walk(day_one, false), always);
        }
    }
    let cars = of_group(place_of("cars"));
    assert!(cars.is_owed_in_a_walk(false, false) && !cars.is_owed_in_a_walk(true, true));
}

/// Whoever writes the recorder reads there what may be empty, in the same words.
#[test]
fn the_readme_says_where_both_games_may_leave_something_empty() {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../recordings/steps/README.md"
    );
    let readme = std::fs::read_to_string(file).expect("it stands there");
    for one in GROUPS_THAT_MAY.iter().chain(&SEAMS) {
        let line = format!("| {} | {} |", one.name, one.may_be_empty);
        assert!(readme.contains(&line), "no line {line}");
    }
    let named = |name: &str| GROUPS_THAT_MAY.iter().any(|one| one.name == name);
    for (at, group) in GROUPS.iter().enumerate() {
        assert_eq!(named(group.name), of_group(at) != IN_EACH_STEP);
    }
    for one in &GROUPS_THAT_MAY {
        assert!(GROUPS.iter().any(|group| group.name == one.name));
    }
}
