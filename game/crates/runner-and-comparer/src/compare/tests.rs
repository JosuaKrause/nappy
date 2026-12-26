//! The comparer over whole files, which the toy writes: what it says hangs on the reader and the writer agreeing.

use super::{Asked, Ended, Finding, Report, compare};
use crate::bounds::Bounds;
use crate::groups::{GROUPS, place_of};
use crate::step::bits;
use crate::toy::{Answer, LARGE, SMALL, Said, Toy, read, recorded, steps};
use ports::fingerprint::Value::{self, F32, F64, I32, U8, U32, Word};

const STEPS: u32 = 12;

fn everything() -> Asked {
    Asked {
        bounds: Bounds::default(),
        before: 3,
        groups: (0..GROUPS.len()).collect(),
    }
}

/// The toy's walk against the same with `change`, every step whole.
fn compared(asked: &Asked, change: impl Fn(u32, &mut Said)) -> Report {
    let old = recorded(Toy::new(SMALL), STEPS, steps(1, STEPS));
    let new = recorded(Toy::new(SMALL).changed_by(change), STEPS, steps(1, STEPS));
    of_files(&old, &new, asked)
}

fn of_files(old: &[u8], new: &[u8], asked: &Asked) -> Report {
    let mut left = read("old", old).expect("a head");
    let mut right = read("new", new).expect("a head");
    compare(&mut left, &mut right, asked).expect("both are sound")
}

/// The next number its width can hold.
fn a_digit_off(value: Value) -> Value {
    match value {
        F32(value) => F32(f32::from_bits(value.to_bits() ^ 1)),
        F64(value) => F64(f64::from_bits(value.to_bits() ^ 1)),
        I32(value) => I32(value ^ 1),
        U32(value) => U32(value ^ 1),
        U8(value) => U8(value ^ 1),
        Word(_) => Word(u32::try_from(base::hash::hash_text("cyclist")).expect("32 bits")),
    }
}

#[test]
fn a_walk_is_the_same_as_itself() {
    let report = compared(&everything(), |_, _| {});
    assert!(report.is_the_same());
    assert_eq!(report.steps, (STEPS, STEPS));
    assert!(report.tallies.iter().all(|tally| tally.differ == 0));
    assert_eq!(report.tallies.len(), GROUPS.len());
}

/// The last digit of each quantity of each group, in the first step, in the middle and in the last.
#[test]
fn a_last_digit_is_found_in_every_quantity_at_any_step() {
    // Another event, warning or generator is another thing, and a question that was never asked no difference.
    let says_which = [
        ("events", 1),
        ("warnings", 1),
        ("draws", 1),
        ("answers", 10),
    ];
    let mut planted = 0;
    for (group, one) in GROUPS.iter().enumerate() {
        let skipped = says_which
            .iter()
            .find(|(name, _)| *name == one.name)
            .map_or(0, |(_, some)| *some);
        for quantity in skipped..one.quantities.len() {
            for at in [1, 6, STEPS] {
                let report = compared(&everything(), |step, said| {
                    if step != at {
                        return;
                    }
                    if one.name == "answers" {
                        said.answers()[1].answer[0] = 0.0;
                    } else {
                        let value = &mut said.of(one.name)[0][quantity];
                        *value = a_digit_off(*value);
                    }
                });
                let first = report.first.expect("it is found");
                assert_eq!(
                    (first.step, first.group),
                    (at, group),
                    "{} {quantity}",
                    one.name
                );
                let [Finding::Changed { values, .. }] = &first.findings[..] else {
                    panic!("{:?}", first.findings);
                };
                let [(found, left, right)] = values[..] else {
                    panic!("{values:?}");
                };
                assert_eq!(found, quantity, "{}", one.name);
                assert_ne!(bits(left), bits(right));
                assert_eq!(first.before.len(), (at as usize - 1).min(3));
                assert!(first.also.is_empty() && first.more == 0);
                assert_eq!(report.tallies[group].differ, 1);
                planted += 1;
            }
        }
    }
    assert!(planted > 3 * GROUPS.len());
}

/// As the files are in a proof: the many groups are fingerprints, so the step and the group are all there is to say.
#[test]
fn a_fingerprint_names_the_step_and_the_group() {
    for name in ["walkers", "cars", "events", "drawn", "answers"] {
        let change = |step, said: &mut Said| {
            if step == 6 && name == "answers" {
                said.answers()[2].answer[0] = 0.0;
            } else if step == 6 {
                let value = &mut said.of(name)[1][3];
                *value = a_digit_off(*value);
            }
        };
        let old = recorded(Toy::new(SMALL), STEPS, vec![]);
        let new = recorded(Toy::new(SMALL).changed_by(change), STEPS, vec![]);
        let half = recorded(Toy::new(SMALL).changed_by(change), STEPS, steps(1, STEPS));
        for new in [&new, &half] {
            let report = of_files(&old, new, &everything());
            let first = report.first.expect("it is found");
            assert_eq!((first.step, first.group), (6, place_of(name)));
            assert_eq!(first.findings, [Finding::ByFingerprint]);
            let tally = &report.tallies[place_of(name)];
            assert_eq!((tally.differ, tally.by_fingerprint), (1, 1));
        }
        // One whole and one not are the same where they are.
        let sound = recorded(Toy::new(SMALL), STEPS, steps(1, STEPS));
        assert!(of_files(&old, &sound, &everything()).is_the_same());
    }
}

#[test]
fn of_two_differences_the_earlier_is_told_and_both_are_counted() {
    let report = compared(&everything(), |step, said| {
        if step == 4 {
            said.of("cars")[1][4] = F64(9.0);
        }
        if step >= 9 {
            said.of("walkers")[2][0] = F32(9.0);
        }
    });
    let first = report.first.expect("it is found");
    assert_eq!((first.step, first.group), (4, place_of("cars")));
    let (cars, walkers) = (
        &report.tallies[place_of("cars")],
        &report.tallies[place_of("walkers")],
    );
    assert_eq!((cars.differ, cars.first), (1, Some(4)));
    assert_eq!((walkers.differ, walkers.first), (4, Some(9)));
}

#[test]
fn in_one_step_the_first_group_is_told_and_the_others_named() {
    let report = compared(&everything(), |step, said| {
        if step == 4 {
            said.of("drawn")[0][6] = F32(9.0);
            for walker in said.of("walkers") {
                walker[0] = F32(9.0);
            }
        }
    });
    let first = report.first.expect("it is found");
    assert_eq!(first.group, place_of("walkers"));
    assert_eq!(first.also, [place_of("drawn")]);
    assert_eq!(first.findings.len(), SMALL.walkers);
}

#[test]
fn no_more_is_told_than_a_person_reads() {
    let report = compared(&everything(), |step, said| {
        if step == 4 {
            let one = said.of("drawn")[0].clone();
            said.of("drawn").extend(vec![one; 20]);
        }
    });
    let first = report.first.expect("it is found");
    assert_eq!((first.findings.len(), first.more), (8, 12));
}

/// What was seen a moment late: it lacks in one step, and from the next on all is the same.
#[test]
fn a_thing_that_comes_a_step_late_is_missing_in_that_step() {
    let came = |from: u32| {
        move |step: u32, said: &mut Said| {
            if step >= from {
                let mut one = said.of("events")[0].clone();
                one[1] = F32(300.0);
                said.of("events").insert(1, one);
            }
        }
    };
    let old = recorded(Toy::new(SMALL).changed_by(came(5)), STEPS, steps(1, STEPS));
    let new = recorded(Toy::new(SMALL).changed_by(came(6)), STEPS, steps(1, STEPS));
    let late = of_files(&old, &new, &everything());
    let first = late.first.expect("it is found");
    assert_eq!((first.step, first.things), (5, (3, 2)));
    let [Finding::Missing { left: 1, thing }] = &first.findings[..] else {
        panic!("{:?}", first.findings);
    };
    assert_eq!(thing[1], F32(300.0));
    let tally = &late.tallies[place_of("events")];
    assert_eq!((tally.differ, tally.counts_differ), (1, 1));
    let Word(row) = thing[0] else {
        panic!("{thing:?}");
    };
    assert_eq!(
        late.words[&row], "pigeon_flock",
        "its word is there to be said"
    );
    // And the other way round it is extra.
    let early = of_files(&new, &old, &everything())
        .first
        .expect("it is found");
    assert!(matches!(
        early.findings[..],
        [Finding::Extra { right: 1, .. }]
    ));
}

#[test]
fn an_event_a_warning_or_a_generator_of_another_name_is_another_one() {
    for name in ["events", "warnings", "draws"] {
        let report = compared(&everything(), |step, said| {
            if step == 5 {
                let other = said.of("told")[0][0];
                said.of(name)[0][0] = other;
            }
        });
        let findings = report.first.expect("it is found").findings;
        assert!(
            matches!(
                findings[..],
                [
                    Finding::Missing { left: 0, .. },
                    Finding::Extra { right: 0, .. }
                ]
            ),
            "{findings:?}"
        );
    }
}

/// The whole of a full street is longer than what is read at once.
#[test]
fn a_full_step_written_whole_is_the_same_as_its_fingerprints() {
    let whole = recorded(Toy::new(LARGE), 2, steps(2, 2));
    let prints = recorded(Toy::new(LARGE), 2, vec![]);
    assert!(of_files(&whole, &prints, &everything()).is_the_same());
}

#[test]
fn a_word_only_the_right_has_can_be_said_too() {
    // The left has it among what is drawn, and so in a fingerprint alone.
    let other = |_: u32, said: &mut Said| said.of("told")[0][1] = said.of("drawn")[0][0];
    let old = recorded(Toy::new(SMALL), STEPS, vec![]);
    let new = recorded(Toy::new(SMALL).changed_by(other), STEPS, vec![]);
    let report = of_files(&old, &new, &everything());
    let first = report.first.expect("it is found");
    let [Finding::Changed { values, .. }] = &first.findings[..] else {
        panic!("{:?}", first.findings);
    };
    for value in [values[0].1, values[0].2] {
        let Word(number) = value else {
            panic!("{value:?}");
        };
        assert!(report.words.contains_key(&number), "{number}");
    }
}

#[test]
fn two_that_have_changed_places_are_said_to_have() {
    let report = compared(&everything(), |step, said| {
        if step == 5 {
            said.of("walkers").swap(0, 3);
        }
    });
    assert_eq!(
        report.first.expect("it is found").findings,
        [
            Finding::Moved { left: 0, right: 3 },
            Finding::Moved { left: 3, right: 0 }
        ]
    );
}

/// One of the two has changed on the way, so it alone is told of beside the one that moved.
#[test]
fn beside_one_that_moved_the_other_is_missing_and_extra() {
    let report = compared(&everything(), |step, said| {
        if step == 5 {
            said.of("walkers").swap(0, 3);
            said.of("walkers")[0][0] = F32(9.0);
        }
    });
    let findings = report.first.expect("it is found").findings;
    assert!(
        matches!(
            findings[..],
            [
                Finding::Moved { left: 0, right: 3 },
                Finding::Extra { right: 0, .. },
                Finding::Missing { left: 3, .. }
            ]
        ),
        "{findings:?}"
    );
}

#[test]
fn what_differs_is_told_in_the_order_of_the_things() {
    let report = compared(&everything(), |step, said| {
        if step == 5 {
            said.of("walkers")[0][0] = F32(9.0);
            said.of("walkers").swap(1, 3);
        }
    });
    let findings = report.first.expect("it is found").findings;
    assert!(
        matches!(
            findings[..],
            [
                Finding::Changed { left: 0, .. },
                Finding::Moved { left: 1, right: 3 },
                Finding::Moved { left: 3, right: 1 }
            ]
        ),
        "{findings:?}"
    );
}

#[test]
fn what_was_said_before_is_told_of_the_thing_that_differs() {
    let asked = Asked {
        before: 2,
        ..everything()
    };
    let mut said_before = Vec::new();
    for step in [6, 7] {
        let mut left = Vec::new();
        let whole = recorded(Toy::new(SMALL), STEPS, steps(1, STEPS));
        let mut walk = read("old", &whole).expect("a head");
        let mut now = crate::Step::default();
        while now.number() < step {
            assert!(walk.next(&mut now).expect("it is sound"));
        }
        left.extend(now.thing("walkers", 2).expect("it is whole"));
        said_before.push((step, left));
    }
    let first = compared(&asked, |step, said| {
        if step == 8 {
            said.of("walkers")[2][0] = F32(9.0);
        }
    })
    .first
    .expect("it is found");
    let told: Vec<_> = first
        .before
        .into_iter()
        .map(|before| {
            assert_eq!(before.left, before.right);
            (before.step, before.left.expect("it was there"))
        })
        .collect();
    assert_eq!(told, said_before);
    let none = Asked {
        before: 0,
        ..everything()
    };
    let first = compared(&none, |_, said| said.of("day")[0][2] = I32(0)).first;
    assert!(first.expect("it is found").before.is_empty());
}

#[test]
fn within_its_bound_a_quantity_is_the_same_and_how_far_it_was_off_is_told() {
    let asked = Asked {
        bounds: Bounds::read("her\tplace.x\t0.5\nwalkers\tspeed\t2\n").expect("a list"),
        ..everything()
    };
    let nudged = |by: f32| {
        move |step: u32, said: &mut Said| {
            let F32(x) = said.of("her")[0][0] else {
                panic!("a place");
            };
            if step == 7 || step == 9 {
                said.of("her")[0][0] = F32(x + if step == 7 { by } else { 0.125 });
            }
        }
    };
    let report = compared(&asked, nudged(0.5));
    assert!(report.is_the_same());
    let gap = report.tallies[place_of("her")].gaps[0];
    assert_eq!((gap.values, gap.largest, gap.step), (2, 0.5, 7));
    let report = compared(&asked, nudged(0.75));
    let first = report.first.expect("it is too far");
    assert_eq!((first.step, first.group), (7, place_of("her")));
    assert_eq!(
        report.tallies[place_of("her")].differ,
        1,
        "the smaller one passes"
    );
}

/// The missing thing is found though everybody else is a little off too, as far as the bounds let pass.
#[test]
fn a_missing_one_is_found_among_things_that_are_near() {
    let asked = Asked {
        bounds: Bounds::read("walkers\tplace.x\t0.01\n").expect("a list"),
        ..everything()
    };
    let report = compared(&asked, |step, said| {
        if step == 5 {
            for walker in said.of("walkers") {
                walker[0] = a_digit_off(walker[0]);
            }
            said.of("walkers").remove(1);
        }
    });
    let findings = report.first.expect("it is found").findings;
    assert!(
        matches!(findings[..], [Finding::Missing { left: 1, .. }]),
        "{findings:?}"
    );
}

#[test]
fn a_question_only_one_game_asks_is_counted_and_no_difference() {
    let asks_more = |step: u32, said: &mut Said| {
        if step == 5 {
            said.answers().insert(
                0,
                Answer {
                    seam: 1,
                    asked: "path",
                    question: vec![8.0],
                    answer: vec![2.0, 3.0],
                },
            );
            said.answers().push(Answer {
                seam: 6,
                asked: "may_take",
                question: vec![8.0],
                answer: vec![1.0],
            });
            said.answers().reverse();
        }
    };
    let report = compared(&everything(), asks_more);
    assert!(report.is_the_same(), "{report}");
    assert_eq!(report.tallies[place_of("answers")].asked_by_one, 5);
    let old = recorded(Toy::new(SMALL), STEPS, steps(1, STEPS));
    let new = recorded(
        Toy::new(SMALL).changed_by(asks_more),
        STEPS,
        steps(1, STEPS),
    );
    let report = of_files(&new, &old, &everything());
    assert!(report.is_the_same(), "{report}");
    assert_eq!(report.tallies[place_of("answers")].asked_by_one, 5);
    let report = compared(&everything(), |step, said| {
        asks_more(step, said);
        if step == 5 {
            said.answers()[1].answer = vec![1.0, 1.0];
        }
    });
    let first = report.first.expect("an answer has a number more");
    let [Finding::Changed { values, .. }] = &first.findings[..] else {
        panic!("{:?}", first.findings);
    };
    assert_eq!(values[0].1, F64(1.0), "how many numbers it has");
    assert_eq!(values[0].2, F64(2.0));
    let tally = &report.tallies[place_of("answers")];
    assert_eq!((tally.differ, tally.counts_differ), (1, 0));
}

#[test]
fn a_walk_that_ends_sooner_is_a_difference_from_its_last_step_on() {
    let long = recorded(Toy::new(SMALL), STEPS, vec![]);
    let short = recorded(Toy::new(SMALL).ends_at(9), STEPS, vec![]);
    for (left, right, is_the_left) in [(&long, &short, false), (&short, &long, true)] {
        let report = of_files(left, right, &everything());
        assert_eq!(report.first, None);
        assert_eq!(
            report.ended,
            Some(Ended {
                is_the_left,
                after: 9
            })
        );
        assert!(!report.is_the_same());
    }
}

#[test]
fn only_the_groups_that_are_asked_for_are_compared() {
    let asked = Asked {
        groups: vec![place_of("cars"), place_of("day")],
        ..everything()
    };
    let change = |_: u32, said: &mut Said| said.of("walkers")[0][0] = F32(9.0);
    assert!(compared(&asked, change).is_the_same());
    assert!(!compared(&everything(), change).is_the_same());
}

fn refused(old: &[u8], new: &[u8]) -> String {
    let mut left = read("old", old).expect("a head");
    let mut right = read("new", new).expect("a head");
    compare(&mut left, &mut right, &everything())
        .expect_err("it is refused")
        .to_string()
}

/// A difference in step 1 does not make up for a file that is cut behind it.
#[test]
fn a_file_that_is_cut_behind_the_difference_is_refused_all_the_same() {
    let old = recorded(Toy::new(SMALL), STEPS, vec![]);
    let new = recorded(
        Toy::new(SMALL).changed_by(|_, said| said.of("day")[0][2] = I32(0)),
        STEPS,
        vec![],
    );
    let cut = &new[..new.len() - 40];
    assert!(refused(&old, cut).starts_with("new: cut short"));
    assert!(refused(cut, &old).starts_with("old: cut short"));
    // Also where the other has long ended.
    let short = recorded(Toy::new(SMALL).ends_at(2), STEPS, vec![]);
    assert!(refused(&short, cut).starts_with("new: cut short"));
    assert!(refused(cut, &short).starts_with("old: cut short"));
}

#[test]
fn a_group_that_a_game_does_not_say_has_to_be_left_out_by_name() {
    use crate::{StepBook, WalkWriter};
    let mut to = WalkWriter::new(Vec::new(), &crate::toy::head(), vec![]).expect("a head");
    let tell = |book: &mut StepBook| {
        for group in &GROUPS {
            if group.name == "day" {
                book.does_not_say(group.name);
            } else {
                book.begin(group.name);
            }
        }
    };
    to.step(1, tell).expect("a list takes all");
    let file = to.end().expect("a list takes all");
    let why = refused(&file, &file);
    assert!(
        why.contains("the left does not say \"day\" in step 1"),
        "{why}"
    );
    let mut asked = everything();
    asked.groups.retain(|group| *group != place_of("day"));
    assert!(of_files(&file, &file, &asked).is_the_same());
}

#[test]
fn two_files_of_other_walks_or_that_begin_at_other_steps_are_refused() {
    use crate::{Head, StepBook, WalkWriter};
    let of = |head: &Head, step: u32| {
        let mut to = WalkWriter::new(Vec::new(), head, vec![]).expect("a head");
        let tell = |book: &mut StepBook| {
            for group in &GROUPS {
                book.begin(group.name);
            }
        };
        to.step(step, tell).expect("a list takes all");
        to.end().expect("a list takes all")
    };
    let head = crate::toy::head();
    let why = refused(&of(&head, 1), &of(&head, 2));
    assert!(
        why.contains("the left begins at step 1 and the right at step 2"),
        "{why}"
    );
    let other = Head {
        seed: 4243,
        ..head.clone()
    };
    let why = refused(&of(&head, 1), &of(&other, 1));
    assert!(why.contains("these are two walks: `seed`"), "{why}");
}
