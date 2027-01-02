//! The comparer over whole files, which the toy writes: what it says hangs on the reader and the writer agreeing.

use super::{Asked, AskedAt, Ended, Finding, Lack, Report, Steps, Verdict, compare};
use crate::bounds::Bounds;
use crate::groups::{GROUPS, place_of};
use crate::step::bits;
use crate::toy::{Answer, LARGE, SMALL, Said, Toy, read, recorded, recorded_as, steps};
use ports::StepPart;
use ports::fingerprint::Value::{self, F32, F64, I32, U8, U32, Word};

const STEPS: u32 = 12;

fn everything() -> Asked {
    Asked {
        bounds: Bounds::default(),
        before: 3,
        groups: (0..GROUPS.len()).collect(),
        left_out: Vec::new(),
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
    assert_eq!(report.verdict(), Verdict::Same);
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
        ("answers", 13),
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

/// They are equal as numbers and not as bits, and what is divided by them is not the same.
#[test]
fn the_two_zeros_are_a_difference() {
    let run_excess = |step: u32, said: &mut Said| {
        if step == 5 {
            said.of("her")[0][6] = F64(-0.0);
        }
    };
    both_ways(run_excess, |report, _| {
        let first = report.first.as_ref().expect("it is found");
        assert_eq!((first.step, first.group), (5, place_of("her")));
    });
    let an_answer = |zero: f64| {
        let toy = Toy::new(SMALL).changed_by(move |_, said| said.answers()[1].answer[0] = zero);
        recorded(toy, STEPS, steps(3, STEPS))
    };
    let report = of_files(&an_answer(0.0), &an_answer(-0.0), &everything());
    let tally = &report.tallies[place_of("answers")];
    assert_eq!((tally.differ, tally.by_fingerprint), (STEPS, 2));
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
        assert_eq!(
            of_files(&old, &sound, &everything()).verdict(),
            Verdict::Same
        );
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
    let report = of_files(&whole, &prints, &everything());
    assert_eq!(report.verdict(), Verdict::Same);
}

/// No fingerprint stops before the end of what it is over, however long that is.
#[test]
fn in_a_full_step_the_last_digit_of_the_last_thing_is_found_by_its_fingerprint() {
    let sound = recorded(Toy::new(LARGE), 2, vec![]);
    for name in ["walkers", "cars", "events", "drawn", "answers"] {
        let change = |step: u32, said: &mut Said| {
            if step != 2 {
                return;
            }
            if name == "answers" {
                let last = said.answers().last_mut().expect("many");
                last.answer[0] = f64::from_bits(last.answer[0].to_bits() ^ 1);
            } else {
                let last = said.of(name).last_mut().expect("many");
                let quantity = last.last_mut().expect("some");
                *quantity = a_digit_off(*quantity);
            }
        };
        let new = recorded(Toy::new(LARGE).changed_by(change), 2, vec![]);
        let first = of_files(&sound, &new, &everything()).first;
        let first = first.unwrap_or_else(|| panic!("nothing is found in {name}"));
        assert_eq!((first.step, first.group), (2, place_of(name)));
    }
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
    let late = |step: u32, said: &mut Said| {
        if step == 8 {
            said.of("day")[0][2] = I32(0);
        }
    };
    let first = compared(&none, late).first.expect("it is found");
    assert!(first.before.is_empty());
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
    assert_eq!(report.verdict(), Verdict::Same);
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

#[test]
fn a_quantity_within_its_bound_makes_up_for_none_before_it() {
    let asked = Asked {
        bounds: Bounds::read("her\tstride\t9\n").expect("a list"),
        ..everything()
    };
    let report = compared(&asked, |step, said| {
        if step == 5 {
            said.of("her")[0][1] = F32(9.0);
            said.of("her")[0][9] = F64(0.0);
        }
    });
    let first = report.first.expect("she stands elsewhere");
    let [Finding::Changed { values, .. }] = &first.findings[..] else {
        panic!("{:?}", first.findings);
    };
    assert_eq!((first.step, values.len(), values[0].0), (5, 1, 1));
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

/// The toy against the same with `change`, and the other way round; every step whole, one side whole, and none.
fn both_ways(change: impl Fn(u32, &mut Said) + Copy, look: impl Fn(&Report, bool)) {
    let of = |changed: bool, whole: bool| {
        let toy = Toy::new(SMALL).changed_by(move |step, said| {
            if changed {
                change(step, said);
            }
        });
        let whole = if whole { steps(1, STEPS) } else { vec![] };
        recorded(toy, STEPS, whole)
    };
    for (one, two) in [(true, true), (true, false), (false, true), (false, false)] {
        look(
            &of_files(&of(false, one), &of(true, two), &everything()),
            false,
        );
        look(
            &of_files(&of(true, one), &of(false, two), &everything()),
            true,
        );
    }
}

#[test]
fn a_question_only_one_game_asks_is_counted_and_no_difference() {
    let asks_more = |step: u32, said: &mut Said| {
        if step >= 5 {
            said.answers().insert(0, Answer::of("share_seen", &[2.0]));
            said.answers().push(Answer::of("bodies_on", &[0.0]));
            said.answers().reverse();
        }
    };
    both_ways(asks_more, |report, is_the_left| {
        assert_eq!(report.verdict(), Verdict::Same, "{report}");
        let tally = &report.tallies[place_of("answers")];
        let one = if is_the_left { (8, 0) } else { (0, 8) };
        for seam in [0, 3] {
            let asked = tally.seams[seam];
            assert_eq!((asked.only_left, asked.only_right), one, "{report}");
        }
        assert_eq!(
            (tally.things, tally.steps),
            (u64::from(STEPS) * 3, STEPS),
            "what both asked"
        );
        assert_eq!(tally.alone.as_ref().expect("two").first, 5);
    });
}

/// Two games that are built differently ask differently from the first step on. That may not stand before the step in
/// which something goes wrong, whatever goes wrong and however the steps are kept.
#[test]
fn what_one_game_alone_asks_hides_no_difference() {
    let asks_more = |said: &mut Said| said.answers().push(Answer::of("share_seen", &[2.0]));
    let a_walker = move |step: u32, said: &mut Said| {
        asks_more(said);
        if step == 9 {
            said.of("walkers")[2][0] = F32(9.0);
        }
    };
    both_ways(a_walker, |report, _| {
        let first = report.first.as_ref().expect("a walker is elsewhere");
        assert_eq!((first.step, first.group), (9, place_of("walkers")));
        assert_eq!(report.tallies[place_of("answers")].differ, 0);
    });
    let an_answer = move |step: u32, said: &mut Said| {
        asks_more(said);
        if step == 9 {
            said.answers()[1].answer[0] = 0.0;
        }
    };
    both_ways(an_answer, |report, _| {
        let first = report.first.as_ref().expect("an answer is another");
        assert_eq!((first.step, first.group), (9, place_of("answers")));
        assert_eq!(report.tallies[place_of("answers")].differ, 1);
    });
}

/// Both ask twice in a step. The old one is told 1 and then 0, the new one 1 both times: an answer kept too long.
#[test]
fn a_question_both_asked_and_only_one_had_another_answer_to_is_a_difference() {
    let asks_twice = |second: f64| {
        move |step: u32, said: &mut Said| {
            if step == 5 {
                said.answers().push(Answer::of("share_seen", &[1.0]));
                said.answers().push(Answer::of("share_seen", &[second]));
            }
        }
    };
    for whole in [vec![], steps(1, STEPS)] {
        let of = |second| {
            recorded(
                Toy::new(SMALL).changed_by(asks_twice(second)),
                STEPS,
                whole.clone(),
            )
        };
        let (changed, kept) = (of(0.0), of(1.0));
        for (left, right) in [(&changed, &kept), (&kept, &changed)] {
            let report = of_files(left, right, &everything());
            assert_eq!(report.verdict(), Verdict::Differs, "{report}");
            let first = report.first.expect("it is found");
            assert_eq!((first.step, first.things), (5, (4, 4)));
            assert_eq!(report.tallies[place_of("answers")].alone, None);
            if whole.is_empty() {
                assert_eq!(first.findings, [Finding::ByFingerprint]);
                continue;
            }
            let thing = match &first.findings[..] {
                [Finding::Missing { thing, .. }, Finding::Missing { .. }]
                | [Finding::Extra { thing, .. }, Finding::Extra { .. }] => thing,
                other => panic!("{other:?}"),
            };
            assert_eq!(thing[11], U8(1), "its second turn");
        }
    }
}

/// The toy with what stands on a stretch of the street in step 5, asked and answered once for each of `answers`.
fn with_bodies(answers: &'static [&'static [f64]]) -> Vec<u8> {
    let toy = Toy::new(SMALL).changed_by(move |step, said| {
        if step == 5 {
            let asked = answers.iter().map(|one| Answer::of("bodies_on", one));
            said.answers().extend(asked);
        }
    });
    recorded(toy, STEPS, steps(1, STEPS))
}

/// Each number is laid beside the one of its own turn, so nothing of the second answer is told for a first that is longer.
#[test]
fn an_answer_with_a_number_more_is_another_one() {
    let (long, short) = (
        with_bodies(&[&[2.0, 7.0, 9.0], &[1.0, 3.0]]),
        with_bodies(&[&[1.0, 7.0], &[1.0, 3.0]]),
    );
    let report = of_files(&long, &short, &everything());
    let tally = &report.tallies[place_of("answers")];
    assert_eq!((tally.differ, tally.counts_differ), (1, 0));
    let findings = report.first.expect("it is found").findings;
    let [
        Finding::Changed { values: count, .. },
        Finding::Changed { values: bodies, .. },
        Finding::Missing { thing, .. },
    ] = &findings[..]
    else {
        panic!("{findings:?}");
    };
    assert_eq!((count[0].1, count[0].2), (F64(3.0), F64(2.0)));
    assert_eq!((bodies[0].1, bodies[0].2), (F64(2.0), F64(1.0)));
    assert_eq!(thing[11..], [U8(0), U32(3), F64(9.0)]);
    let other = of_files(&short, &long, &everything()).first;
    let findings = other.expect("it is found").findings;
    assert!(matches!(findings[2], Finding::Extra { .. }), "{findings:?}");
}

/// Its part of the step, who asks, its name and each of its numbers: where one of them is another, it is
/// another question, and the first is asked by one game alone.
#[test]
fn each_part_of_a_question_says_which_it_is() {
    let parts: [fn(&mut Answer); 6] = [
        |one| one.asked_in = StepPart::Crowd,
        |one| one.asker = "car",
        |one| one.which += 9,
        |one| (one.asked, one.question) = ("bodies_on", vec![8.0; 4]),
        |one| one.question[0] = 0.5,
        |one| one.question[2] += 0.5,
    ];
    for (which, part) in parts.into_iter().enumerate() {
        let change = move |step: u32, said: &mut Said| {
            if step == 5 {
                part(&mut said.answers()[1]);
                said.answers()[1].answer[0] = 0.0;
            }
        };
        both_ways(change, |report, _| {
            assert_eq!(report.first, None, "{which}: {report}");
            let seams = &report.tallies[place_of("answers")].seams;
            let alone = seams.iter().fold((0, 0), |(left, right), seam| {
                (left + seam.only_left, right + seam.only_right)
            });
            assert_eq!(alone, (1, 1), "{which}");
        });
    }
}

#[test]
fn what_one_game_alone_asked_is_named_in_the_first_step_that_is_whole() {
    let asks_more = |step: u32, said: &mut Said| {
        if step >= 5 {
            for at in 0..12 {
                let mut one = Answer::of("share_seen", &[2.0]);
                one.which = at;
                said.answers().push(one);
            }
        }
    };
    let old = recorded(Toy::new(SMALL), STEPS, steps(7, STEPS));
    let new = recorded(
        Toy::new(SMALL).changed_by(asks_more),
        STEPS,
        steps(7, STEPS),
    );
    for (left, right, is_the_left) in [(&old, &new, false), (&new, &old, true)] {
        let report = of_files(left, right, &everything());
        let alone = report.tallies[place_of("answers")]
            .alone
            .as_ref()
            .expect("twelve");
        assert_eq!((alone.first, alone.named_in), (5, Some(7)));
        assert_eq!(alone.named.len(), 8, "no more than a person reads");
        for (of_the_left, thing) in &alone.named {
            assert_eq!(*of_the_left, is_the_left);
            assert_eq!(thing[12..], [U32(0), F64(1.0)], "how many numbers it got");
            let Word(asked) = thing[4] else {
                panic!("{thing:?}");
            };
            assert_eq!(report.words[&asked], "share_seen");
        }
    }
}

/// The question is asked about her place, so it stands elsewhere in each step.
#[test]
fn what_was_answered_before_is_told_of_the_same_question() {
    let asks = |answer: f64| {
        move |step: u32, said: &mut Said| {
            for at in 0..step {
                let mut one = Answer::of("loudest_at", &[5.0]);
                one.which = at;
                said.answers().push(one);
            }
            if step != 4 {
                let answer = if step == 6 { answer } else { f64::from(step) };
                said.answers().push(Answer::of("share_seen", &[answer]));
            }
        }
    };
    let of = |answer| {
        let toy = Toy::new(SMALL).changed_by(asks(answer));
        recorded(toy, STEPS, steps(3, STEPS))
    };
    let first = of_files(&of(6.0), &of(7.0), &everything())
        .first
        .expect("it is found");
    let said: Vec<_> = first
        .before
        .iter()
        .map(|before| {
            let answer = |thing: &Option<Vec<Value>>| thing.as_ref().map(|thing| thing[13]);
            (before.step, answer(&before.left), answer(&before.right))
        })
        .collect();
    let five = Some(F64(5.0));
    let three = Some(F64(3.0));
    assert_eq!(said, [(3, three, three), (4, None, None), (5, five, five)]);
}

/// The turn that one lacks stands at another place in each step and each file.
#[test]
fn what_was_answered_before_is_told_of_a_turn_that_one_lacks() {
    let of = |second: f64| {
        let toy = Toy::new(SMALL).changed_by(move |step, said| {
            let second = if step == 6 { second } else { 5.0 };
            for at in 0..(if second == 1.0 { 4 } else { 0 }) {
                let mut one = Answer::of("loudest_at", &[5.0]);
                one.which = at;
                said.answers().push(one);
            }
            said.answers().push(Answer::of("share_seen", &[1.0]));
            said.answers().push(Answer::of("share_seen", &[second]));
        });
        recorded(toy, STEPS, steps(5, STEPS))
    };
    let (sound, kept) = (of(5.0), of(1.0));
    for (left, right) in [(&sound, &kept), (&kept, &sound)] {
        let report = of_files(left, right, &everything());
        let before = report.first.expect("it is found").before;
        let [not_whole, five] = &before[before.len() - 2..] else {
            panic!("{before:?}");
        };
        assert_eq!((not_whole.step, &not_whole.left), (4, &None));
        assert_eq!((five.step, &five.left), (5, &five.right));
        let thing = five.left.as_ref().expect("both asked twice in step 5");
        assert_eq!(thing[11..], [U8(1), U32(0), F64(1.0)]);
    }
}

/// What two games lack that both say the toy's walk with `change`.
fn lacks_of(toy: &dyn Fn() -> Toy<'static>, change: impl Fn(u32, &mut Said) + Copy) -> Vec<Lack> {
    let of = || recorded(toy().changed_by(change), STEPS, vec![]);
    let report = of_files(&of(), &of(), &everything());
    let is_the_same = report.verdict() == Verdict::Same;
    assert_eq!(is_the_same, report.lacks().is_empty(), "{report}");
    report.lacks()
}

fn goes_on() -> Toy<'static> {
    Toy::new(SMALL)
}

/// Its day is over in the walk's last step.
fn ends() -> Toy<'static> {
    Toy::new(SMALL).ends_at(STEPS)
}

fn from(first: u32, many: u32) -> Steps {
    Steps { first, many }
}

/// A recorder that begins a group and never fills it, beside a game whose part is not there yet.
#[test]
fn a_group_that_both_leave_empty_is_not_proven() {
    let mut may_be_empty = Vec::new();
    for group in GROUPS.iter().filter(|group| group.name != "answers") {
        let name = group.name;
        let in_two = lacks_of(&goes_on, |step, said| {
            if step == 5 || step == 8 {
                said.of(name).clear();
            }
        });
        let in_all = lacks_of(&goes_on, |_, said| said.of(name).clear());
        let group = place_of(name);
        let lack = |steps| [Lack::AGroupIn { group, steps }];
        if in_all.is_empty() {
            may_be_empty.push(name);
            assert_eq!(in_two, []);
        } else if ["events", "told"].contains(&name) {
            assert_eq!(in_two, [], "{name}");
            assert_eq!(in_all, [Lack::AGroup(group)], "{name}");
        } else {
            let not_in_the_last = ["given", "drawn"].contains(&name);
            let many = if not_in_the_last { STEPS - 1 } else { STEPS };
            assert_eq!(in_two, lack(from(5, 2)), "{name}");
            assert_eq!(in_all, lack(from(1, many)), "{name}");
        }
    }
    let wanted = ["orders to her", "warnings", "ground written"];
    assert_eq!(may_be_empty, wanted);
}

/// The first day begins without cars, and she has to come some way before there are any.
#[test]
fn on_day_one_alone_there_may_be_no_car() {
    for (day, until, wanted) in [
        (1, 5, None),
        (1, STEPS, None),
        (
            2,
            5,
            Some(Lack::AGroupIn {
                group: place_of("cars"),
                steps: from(1, 5),
            }),
        ),
    ] {
        let head = crate::Head {
            day,
            ..crate::toy::head(STEPS)
        };
        let without = move |step: u32, said: &mut Said| {
            if step <= until {
                said.of("cars").clear();
            }
        };
        let of = || recorded_as(&head, goes_on().changed_by(without), vec![]);
        let report = of_files(&of(), &of(), &everything());
        assert_eq!(report.lacks().first(), wanted.as_ref(), "day {day}");
    }
}

/// She stands held, or marked, and neither game says who did it.
#[test]
fn where_she_comes_to_be_held_or_marked_somebody_gave_the_order() {
    let group = place_of("orders to her");
    for (quantity, value) in [(7, 1), (8, 2)] {
        let held = move |step: u32, said: &mut Said| {
            if (5..9).contains(&step) {
                said.of("her")[0][quantity] = U8(value);
            }
            said.of("orders to her").clear();
        };
        let of = || recorded(goes_on().changed_by(held), STEPS, vec![]);
        for before in [0, 3] {
            let asked = Asked {
                before,
                ..everything()
            };
            let lacks = of_files(&of(), &of(), &asked).lacks();
            let steps = from(5, 1);
            assert_eq!(lacks, [Lack::AGroupIn { group, steps }]);
        }
    }
}

/// The day ends in it before she takes hers, and the world stands still before it is drawn.
#[test]
fn in_the_walks_last_step_nothing_has_to_be_given_or_drawn() {
    for name in ["given", "drawn"] {
        let clear = |at: u32| {
            move |step: u32, said: &mut Said| {
                if step == at {
                    said.of(name).clear();
                }
            }
        };
        assert_eq!(lacks_of(&ends, clear(STEPS)), [], "{name}");
        assert_ne!(lacks_of(&ends, clear(STEPS - 1)), [], "{name}");
    }
    let others = |step: u32, said: &mut Said| {
        if step == STEPS {
            said.of("her").clear();
        }
    };
    assert_ne!(lacks_of(&ends, others), []);
}

/// What ends a day is told in that step.
#[test]
fn the_step_in_which_the_day_ends_tells_of_it() {
    let quiet = |step: u32, said: &mut Said| {
        if step == STEPS {
            said.of("told").clear();
        }
    };
    let group = place_of("told");
    let steps = from(STEPS, 1);
    assert_eq!(lacks_of(&goes_on, quiet), []);
    assert_eq!(lacks_of(&ends, quiet), [Lack::AGroupIn { group, steps }]);
}

/// Where only one of them is empty it is a difference, and nothing beside it is said to lack.
#[test]
fn a_group_that_one_leaves_empty_is_a_difference() {
    let change = |step: u32, said: &mut Said| {
        if step == 5 {
            said.of("her").clear();
        }
        said.of("told").clear();
    };
    both_ways(change, |report, _| {
        assert_eq!(report.verdict(), Verdict::Differs);
        assert_eq!(report.lacks(), []);
        let her = &report.tallies[place_of("her")];
        assert_eq!((her.things, her.steps), (11, 11));
    });
}

/// What both may leave empty, neither may leave empty alone.
#[test]
fn what_may_be_empty_in_both_is_a_difference_in_one_alone() {
    for name in [
        "given",
        "orders to her",
        "cars",
        "events",
        "warnings",
        "ground written",
        "told",
        "drawn",
    ] {
        let without = move |step: u32, said: &mut Said| {
            if step == 5 {
                said.of(name).clear();
            }
        };
        both_ways(without, |report, _| {
            let first = report.first.as_ref().expect("one has nothing there");
            assert_eq!((first.step, first.group), (5, place_of(name)), "{report}");
        });
    }
}

/// Also at a seam that may be silent in the whole walk. None of the generator's checks is written down, so nobody can
/// ask there.
#[test]
fn a_seam_that_may_be_silent_is_not_proven_where_one_game_alone_asks() {
    let each: [(usize, &str, &[f64]); 3] = [
        (2, "stands_at", &[1.0, 2.0]),
        (5, "holding", &[0.0]),
        (6, "may_take", &[1.0]),
    ];
    for (seam, asked, answer) in each {
        let asks = move |step: u32, said: &mut Said| {
            if step == 5 {
                said.answers().push(Answer::of(asked, answer));
            }
        };
        both_ways(asks, |report, _| {
            let steps = from(5, 1);
            assert_eq!(report.lacks(), [Lack::NothingShared { seam, steps }]);
        });
    }
}

/// Two games that number the day's phases wrongly in the same way, the walk home taken for its end, have not proven the
/// walk home by saying nothing of it.
#[test]
fn a_day_that_is_called_over_before_its_end_excuses_nothing() {
    let early = |step: u32, said: &mut Said| {
        if step >= 2 {
            said.of("day")[0][0] = U8(2);
            said.answers().clear();
        }
    };
    // The walk's last step is the one in which the day may end.
    let steps = from(2, STEPS - 2);
    let wanted = [0, 3].map(|seam| Lack::ASeamIn { seam, steps });
    assert_eq!(lacks_of(&goes_on, early), wanted);
}

/// In the first step nothing has moved, so both ask alike there. One that asks nothing from the second on, or in other
/// words than the other, has proven a single step.
#[test]
fn each_step_in_which_a_seam_is_asked_has_a_question_that_both_asked() {
    let stops = |step: u32, said: &mut Said| {
        if step >= 2 {
            said.answers().clear();
        }
    };
    let asks_as_another = |step: u32, said: &mut Said| {
        for one in said.answers() {
            if step >= 2 {
                one.which += 1;
                one.answer = vec![0.0];
            }
        }
    };
    let steps = from(2, STEPS - 1);
    let wanted = [0, 1, 3].map(|seam| Lack::NothingShared { seam, steps });
    for change in [stops as fn(u32, &mut Said), asks_as_another] {
        both_ways(change, |report, _| {
            assert_eq!(report.verdict(), Verdict::NotProven, "{report}");
            assert_eq!(report.lacks(), wanted, "{report}");
            let seams = &report.tallies[place_of("answers")].seams;
            assert_eq!([0, 1, 3].map(|seam| seams[seam].steps), [1; 3]);
        });
    }
}

/// One seam that is shared does not stand for another, nor a step for the one after.
#[test]
fn a_seam_is_judged_by_itself_and_step_by_step() {
    let others = |step: u32, said: &mut Said| {
        if [4, 7, 8].contains(&step) {
            said.answers()[0].which = 77;
        }
        if step == 9 {
            // Its own question beside one that both ask is only one more.
            said.answers().push(Answer::of("share_seen", &[1.0]));
        }
    };
    both_ways(others, |report, _| {
        let steps = from(4, 3);
        assert_eq!(report.lacks(), [Lack::NothingShared { seam: 3, steps }]);
        let seams = &report.tallies[place_of("answers")].seams;
        assert_eq!((seams[3].steps, seams[0].steps), (STEPS - 3, STEPS));
    });
    // Also where no step has to have a question, and each asks one of its own.
    let of = |hut| {
        let toy = goes_on().changed_by(move |_, said: &mut Said| {
            let mut one = Answer::of("seen_from", &[1.0]);
            one.question = vec![hut];
            said.answers().push(one);
        });
        recorded(toy, STEPS, vec![])
    };
    let report = of_files(&of(0.0), &of(1.0), &everything());
    let asked = AskedAt {
        both: 0,
        only_left: 12,
        only_right: 12,
        steps: 0,
        unshared: Some(from(1, STEPS)),
        lacks_in: None,
    };
    assert_eq!(report.tallies[place_of("answers")].seams[2], asked);
    assert_eq!(report.verdict(), Verdict::NotProven);
}

/// Neither asks from some step on: a recorder that lost the thread, beside a game that has none.
#[test]
fn a_seam_where_somebody_asks_in_every_step_is_silent_in_none() {
    let stops = |step: u32, said: &mut Said| {
        if step >= 2 {
            said.answers().clear();
        }
    };
    let lacks = |steps| [0, 3].map(|seam| Lack::ASeamIn { seam, steps });
    assert_eq!(lacks_of(&goes_on, stops), lacks(from(2, STEPS - 1)));
    assert_eq!(lacks_of(&ends, stops), lacks(from(2, STEPS - 2)));
    let in_the_last = |step: u32, said: &mut Said| {
        if step == STEPS {
            said.answers().clear();
        }
    };
    assert_eq!(
        lacks_of(&ends, in_the_last),
        [],
        "the day's end stopped them"
    );
    assert_eq!(lacks_of(&goes_on, in_the_last), lacks(from(STEPS, 1)));
    // One that asked in it all the same is not what the other did.
    let one = recorded(ends().changed_by(in_the_last), STEPS, vec![]);
    let report = of_files(&one, &recorded(ends(), STEPS, vec![]), &everything());
    assert_eq!(report.lacks().len(), 3, "{report}");
}

/// Things that move look for their way, and where nothing is live nobody does.
#[test]
fn on_a_walk_with_an_event_in_it_somebody_looks_for_a_way() {
    let asks_none = |said: &mut Said| {
        said.answers()
            .retain(|one| one.asked != "tiles_straight_from")
    };
    assert_eq!(
        lacks_of(&goes_on, move |_, said| asks_none(said)),
        [Lack::ASeam(1)]
    );
    let once = move |step: u32, said: &mut Said| {
        if step > 1 {
            asks_none(said);
        }
    };
    assert_eq!(lacks_of(&goes_on, once), []);
    let mut without_events = everything();
    without_events
        .groups
        .retain(|group| *group != place_of("events"));
    for (live_in, wanted) in [(0, vec![]), (7, vec![Lack::ASeam(1)])] {
        let quiet = move |step: u32, said: &mut Said| {
            asks_none(said);
            if step != live_in {
                said.of("events").clear();
            }
        };
        let of = || recorded(goes_on().changed_by(quiet), STEPS, vec![]);
        let report = of_files(&of(), &of(), &without_events);
        assert_eq!(report.lacks(), wanted, "live in step {live_in}");
    }
}

/// The recorder may quit after the last step it was asked for, and `play` ends where the recording does. The step a walk
/// loses most easily is its last, in which the day ends.
#[test]
fn two_files_that_end_before_the_walk_does_are_not_proven() {
    for last in [9, STEPS - 1] {
        let cut = recorded(goes_on().ends_at(last), STEPS, vec![]);
        let report = of_files(&cut, &cut, &everything());
        assert_eq!(report.verdict(), Verdict::NotProven);
        assert_eq!(report.lacks(), [Lack::TheEnd(last)]);
    }
    let whole = recorded(ends(), STEPS, vec![]);
    let report = of_files(&whole, &whole, &everything());
    assert_eq!((report.verdict(), report.lacks()), (Verdict::Same, vec![]));
}

#[test]
fn how_much_was_compared_is_counted() {
    let report = compared(&everything(), |step, said| {
        if step == 5 {
            said.of("walkers").pop();
        }
    });
    let of = |name| {
        let tally = &report.tallies[place_of(name)];
        (tally.things, tally.steps)
    };
    assert_eq!(of("walkers"), (4 * 12 - 1, 12));
    assert_eq!(of("drawn"), (5 * 12, 12));
    assert_eq!(of("answers"), (3 * 12, 12));
    let quiet = compared(&everything(), |_, _| {});
    assert_eq!(quiet.tallies[place_of("her")].things, 12);
}

#[test]
fn a_walk_that_ends_sooner_is_a_difference_from_its_last_step_on() {
    let long = recorded(Toy::new(SMALL), STEPS, vec![]);
    let short = recorded(Toy::new(SMALL).ends_at(9), STEPS, vec![]);
    for (left, right, is_the_left) in [(&long, &short, false), (&short, &long, true)] {
        // Its day is over there, and the other's is not.
        let first = of_files(left, right, &everything()).first;
        let first = first.expect("the phase is another");
        assert_eq!((first.step, first.group), (9, place_of("day")));
        let asked = Asked {
            groups: vec![place_of("her")],
            ..everything()
        };
        let report = of_files(left, right, &asked);
        assert_eq!(report.first, None);
        assert_eq!(
            report.ended,
            Some(Ended {
                is_the_left,
                after: 9
            })
        );
        assert_eq!(report.verdict(), Verdict::Differs);
    }
}

#[test]
fn only_the_groups_that_are_asked_for_are_compared() {
    let asked = Asked {
        groups: vec![place_of("cars"), place_of("day")],
        ..everything()
    };
    let change = |_: u32, said: &mut Said| said.of("walkers")[0][0] = F32(9.0);
    assert_eq!(compared(&asked, change).verdict(), Verdict::Same);
    assert_eq!(compared(&everything(), change).verdict(), Verdict::Differs);
}

/// The toy's second event is a cyclist, its first a flock.
#[test]
fn an_event_left_out_by_its_row_hides_no_other() {
    let asked = Asked {
        left_out: vec!["cyclist".to_string()],
        ..everything()
    };
    let elsewhere = |_: u32, said: &mut Said| said.of("events")[1][1] = F32(9.0);
    let gone = |step: u32, said: &mut Said| {
        if step > 6 {
            said.of("events").remove(1);
        }
    };
    let report = compared(&asked, elsewhere);
    assert_eq!(report.verdict(), Verdict::Same, "{report}");
    let counted = "cyclist, 12 of the left and 12 of the right";
    assert!(report.to_string().contains(counted), "{report}");
    assert_eq!(compared(&asked, gone).verdict(), Verdict::Same);
    assert_eq!(
        compared(&everything(), elsewhere).verdict(),
        Verdict::Differs
    );
    // The flock beside it is held to the last digit of every quantity, in the steps with a cyclist and in those without.
    for quantity in 1..GROUPS[place_of("events")].quantities.len() {
        for at in [1, STEPS] {
            let report = compared(&asked, |step, said| {
                gone(step, said);
                if step == at {
                    let flock = &mut said.of("events")[0][quantity];
                    *flock = a_digit_off(*flock);
                }
            });
            let first = report.first.expect("it is found");
            assert_eq!((first.step, first.group), (at, place_of("events")));
        }
    }
}

/// So a walk that is kept small is cut without the event, and one that was not says so by being another.
#[test]
fn a_fingerprint_is_held_to_the_events_it_was_made_of() {
    let asked = Asked {
        left_out: vec!["cyclist".to_string()],
        ..everything()
    };
    let without = |_: u32, said: &mut Said| drop(said.of("events").remove(1));
    let whole = recorded(Toy::new(SMALL), STEPS, steps(1, STEPS));
    let cut = recorded(Toy::new(SMALL).changed_by(without), STEPS, vec![]);
    let with_it = recorded(Toy::new(SMALL), STEPS, vec![]);
    assert_eq!(of_files(&cut, &whole, &asked).verdict(), Verdict::Same);
    let differs = of_files(&with_it, &whole, &asked).tallies;
    let events = differs
        .iter()
        .find(|tally| tally.group == place_of("events"));
    assert_eq!(events.expect("it is compared").differ, STEPS);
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
    let toy = Toy::new(SMALL).changed_by(|_, said| said.does_not_say("day"));
    let file = recorded(toy, STEPS, vec![]);
    let sound = recorded(Toy::new(SMALL), STEPS, vec![]);
    for (left, right, side) in [(&file, &sound, "left"), (&sound, &file, "right")] {
        let why = refused(left, right);
        assert!(
            why.contains(&format!("the {side} does not say \"day\" in step 1")),
            "{why}"
        );
    }
    let mut asked = everything();
    asked.groups.retain(|group| *group != place_of("day"));
    assert_eq!(of_files(&file, &file, &asked).verdict(), Verdict::Same);
}

#[test]
fn two_files_of_other_walks_are_refused() {
    use crate::{Head, WalkWriter};
    let of = |head: &Head| {
        let mut to = WalkWriter::new(Vec::new(), head, vec![]).expect("a head");
        to.step(1, |book| {
            for group in &GROUPS {
                book.begin(group.name);
            }
        })
        .expect("a list takes all");
        to.end().expect("a list takes all")
    };
    let other = Head {
        seed: 4243,
        ..crate::toy::head(1)
    };
    let why = refused(&of(&crate::toy::head(1)), &of(&other));
    assert!(why.contains("these are two walks: `seed`"), "{why}");
}

/// A word is written by its number alone, so where two texts have one number, one is taken for the other.
#[test]
fn two_words_of_one_number_are_refused_where_the_files_say_so() {
    let saying = |word: &'static str| {
        let toy = Toy::new(SMALL).changed_by(move |step, said| {
            if step == 5 {
                let mut one = Answer::of("loudest_at", &[1.0]);
                one.asker = word;
                said.answers().push(one);
            }
        });
        recorded(toy, STEPS, steps(5, 5))
    };
    let why = refused(&saying("1Q"), &saying("20"));
    assert!(
        why.contains("is \"1Q\" in the left and \"20\" in the right"),
        "{why}"
    );
    let (one, same) = (saying("1Q"), saying("1Q"));
    let report = of_files(&one, &same, &everything());
    assert_eq!(report.verdict(), Verdict::Same);
}
