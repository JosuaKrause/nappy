use super::{StepBook, WalkWriter};
use crate::answers::Question;
use crate::groups::{GROUPS, place_of};
use crate::step::{Kept, Step};
use crate::toy::{A_DAY, LARGE, SMALL, Size, Toy, head, read, recorded, steps};
use ports::StepPart;
use ports::fingerprint::Value::{self, F32, F64, I32, U8, U32, Word};
use std::ops::RangeInclusive;

/// A walk of one step in which every group is empty but those that `tell` tells; `tell` names them in `told`.
fn one_step(
    whole: Vec<RangeInclusive<u32>>,
    told: &[&str],
    tell: impl FnOnce(&mut StepBook),
) -> Vec<u8> {
    let mut to = WalkWriter::new(Vec::new(), &head(1), whole).expect("a head");
    to.step(1, |book| {
        for group in GROUPS.iter().filter(|group| !told.contains(&group.name)) {
            book.does_not_say(group.name);
        }
        tell(book);
    })
    .expect("a list takes all");
    to.end().expect("a list takes all")
}

/// A question that an event asks in the events' step.
fn of<'a>(asked: &'a str, numbers: &'a [f64]) -> Question<'a> {
    Question {
        asked_in: StepPart::Events,
        asker: "event",
        which: 0,
        asked,
        numbers,
    }
}

fn step_of(file: &[u8]) -> Step {
    let mut step = Step::default();
    let mut walk = read("a file", file).expect("a head");
    assert_eq!(walk.next(&mut step), Ok(true));
    let mut end = Step::default();
    assert_eq!(walk.next(&mut end), Ok(false));
    step
}

/// The recorder in the old game writes the same bytes from the README alone, so they are written out here, the
/// fingerprint as another program's MD5 has it.
#[test]
fn a_step_stands_in_the_file_as_the_readme_says() {
    let file = one_step(vec![], &["camera", "walkers", "told"], |book| {
        book.begin("walkers");
        book.thing(&[
            F32(1.5),
            F32(-2.0),
            F32(0.0),
            F32(30.0),
            F64(30.0),
            I32(7),
            U8(1),
        ]);
        book.begin("camera");
        book.thing(&[F32(1.0), F32(2.0), F64(12.0)]);
        book.begin("told");
        let word = book.word("a");
        book.thing(&[word, word]);
    });
    let text = head(1).text().expect("a head");
    let mut wanted = b"NWLK\x01\0\0\0".to_vec();
    wanted.extend(u32::try_from(text.len()).expect("short").to_le_bytes());
    wanted.extend(text.as_bytes());
    // The hash of "a" is 33 * 5381 + 97 = 177,670.
    wanted.extend(b"W\x06\xb6\x02\0\x01\0a");
    wanted.extend(b"S\x01\0\0\0");
    wanted.extend(b"\x02\x02"); // given, her
    wanted.extend(b"\x01\x01\0\0\0\0\0\x80\x3f\0\0\0\x40\0\0\0\0\0\0\x28\x40"); // camera
    wanted.extend(b"\x02\x02\x02"); // baby, day, orders to her
    wanted.extend(b"\0\x01\0\0\0\x9f\x0e\xb0\x92\x32\xd9\xfa\x0a"); // walkers
    wanted.extend(b"\x02\x02\x02\x02"); // cars, events, warnings, ground written
    wanted.extend(b"\x01\x01\0\0\0\x06\xb6\x02\0\x06\xb6\x02\0"); // told
    wanted.extend(b"\x02\x02\x02"); // drawn, draws, answers
    wanted.extend(b"E\x01\0\0\0");
    assert_eq!(file[..file.len() - 16], wanted);
    let mut sum = crate::md5::Md5::default();
    sum.add(&wanted);
    assert_eq!(file[file.len() - 16..], sum.sum());
}

#[test]
fn a_step_that_was_asked_for_is_whole() {
    let small = recorded(Toy::new(SMALL), 9, vec![3..=4, 6..=6]);
    let mut walk = read("a file", &small).expect("a head");
    let mut step = Step::default();
    while walk.next(&mut step).expect("it is sound") {
        let is_asked_for = [3, 4, 6].contains(&step.number());
        for (group, is_small) in [
            ("her", true),
            ("draws", true),
            ("walkers", false),
            ("drawn", false),
        ] {
            let wanted = if is_small || is_asked_for {
                Kept::Whole
            } else {
                Kept::Fingerprint
            };
            assert_eq!(
                step.kept(group),
                wanted,
                "{group} in step {}",
                step.number()
            );
        }
    }
}

/// The longest day with the fullest streets and 600 questions in each step stays under 45 MB, and without the questions
/// under 3 MB.
#[test]
fn a_full_day_stays_small() {
    let a_day_of = |size: Size| {
        let long = |steps| recorded(Toy::new(size), steps, vec![]).len();
        let (short, long) = (long(10), long(20));
        short + (long - short) / 10 * A_DAY as usize
    };
    let all = a_day_of(LARGE);
    assert!(all < 45_000_000, "{all} bytes");
    let unasked = a_day_of(Size {
        answers: 0,
        ..LARGE
    });
    assert!(unasked < 3_000_000, "{unasked} bytes");
}

#[test]
fn a_question_stands_once_and_again_where_its_answer_has_changed() {
    let file = one_step(steps(1, 1), &["answers"], |book| {
        book.begin("answers");
        book.answer(&of("sees", &[2.0, 5.0]), &[1.0]);
        book.answer(&of("sees", &[2.0, 5.0]), &[1.0]);
        book.answer(&of("tiles_straight_from", &[1.0, 2.0]), &[7.5]);
        book.answer(&of("sees", &[2.0, 5.0]), &[0.0]);
        book.answer(&of("let_cars_in", &[]), &[]);
    });
    let step = step_of(&file);
    let mut said: Vec<(u8, u8, u32, f64)> = Vec::new();
    for thing in 0..step.things("answers") {
        let thing = step.thing("answers", thing).expect("it is whole");
        let [
            U8(seam),
            Word(_),
            Word(_),
            U32(_),
            Word(_),
            F64(_),
            F64(_),
            F64(_),
            F64(_),
            F64(_),
            F64(_),
            U8(turn),
            U32(line),
            F64(answer),
        ] = thing[..]
        else {
            panic!("{thing:?}");
        };
        said.push((seam, turn, line, answer));
    }
    said.sort_by(|one, two| one.partial_cmp(two).expect("numbers"));
    assert_eq!(
        said,
        [
            (1, 0, 0, 1.0),
            (1, 0, 1, 7.5),
            (2, 0, 0, 0.0), // it answers nothing
            (3, 0, 0, 1.0),
            (3, 0, 1, 1.0),
            (3, 1, 0, 1.0),
            (3, 1, 1, 0.0),
        ]
    );
}

#[test]
fn an_answer_that_only_got_longer_has_changed() {
    let file = one_step(steps(1, 1), &["answers"], |book| {
        book.begin("answers");
        book.answer(&of("bodies_on", &[1.0; 4]), &[1.0, 7.0]);
        book.answer(&of("bodies_on", &[1.0; 4]), &[2.0, 7.0, 8.0]);
    });
    assert_eq!(step_of(&file).things("answers"), 3 + 4);
}

/// What was asked in one step is asked anew in the next, whatever the answer was.
#[test]
fn a_question_stands_in_every_step_that_asks_it() {
    let mut to = WalkWriter::new(Vec::new(), &head(9), vec![]).expect("a head");
    for step in 1..=2 {
        let tell = |book: &mut StepBook| {
            for group in &GROUPS {
                book.begin(group.name);
            }
            book.answer(&of("seen_from", &[1.0]), &[7.0]);
        };
        to.step(step, tell).expect("a list takes all");
    }
    let file = to.end().expect("a list takes all");
    let mut walk = read("a file", &file).expect("a head");
    let mut step = Step::default();
    while walk.next(&mut step).expect("it is sound") {
        assert_eq!(step.things("answers"), 1, "step {}", step.number());
    }
}

#[test]
fn a_question_of_six_numbers_is_written_as_it_is() {
    let file = one_step(steps(1, 1), &["answers"], |book| {
        book.begin("answers");
        book.answer(&of("step", &[1.0, 2.0, 3.0, 4.0, 5.0, 6.0]), &[0.0, 0.0]);
    });
    let thing = step_of(&file).thing("answers", 0).expect("it is whole");
    assert_eq!(thing[5..11], [1.0, 2.0, 3.0, 4.0, 5.0, 6.0].map(F64));
}

#[test]
fn a_long_question_is_told_from_another_by_its_last_number_too() {
    let numbers = |last: f64| [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, last];
    let file = one_step(steps(1, 1), &["answers"], |book| {
        book.begin("answers");
        book.answer(&of("walker_near", &numbers(7.0)), &[1.0, 2.0, 3.0]);
        book.answer(&of("walker_near", &numbers(8.0)), &[0.0]);
    });
    let step = step_of(&file);
    assert_eq!(step.things("answers"), 4 + 2);
    let turns = (0..6).map(|thing| step.thing("answers", thing).expect("whole")[11]);
    assert!(turns.into_iter().all(|turn| turn == U8(0)), "two questions");
}

fn camera() -> [Value; 3] {
    [F32(1.0), F32(2.0), F64(12.0)]
}

#[test]
#[should_panic(expected = "\"camera\" is told twice")]
fn a_group_is_told_once() {
    one_step(vec![], &["camera"], |book| {
        book.begin("camera");
        book.begin("camera");
    });
}

#[test]
#[should_panic(expected = "does not tell \"camera\"")]
fn no_group_is_left_out_in_silence() {
    one_step(vec![], &["camera"], |_| {});
}

#[test]
#[should_panic(expected = "\"margin\" of \"camera\"")]
fn a_quantity_has_its_width() {
    one_step(vec![], &["camera"], |book| {
        book.begin("camera");
        book.thing(&[F32(1.0), F32(2.0), F32(12.0)]);
    });
}

#[test]
#[should_panic(expected = "how many quantities")]
fn a_thing_has_all_its_quantities() {
    one_step(vec![], &["camera"], |book| {
        book.begin("camera");
        book.thing(&camera()[..2]);
    });
}

#[test]
#[should_panic(expected = "was never said")]
fn a_word_has_a_text() {
    one_step(vec![], &["told"], |book| {
        book.begin("told");
        book.thing(&[Word(12), Word(12)]);
    });
}

#[test]
#[should_panic(expected = "the step after 1")]
fn no_step_is_skipped() {
    let mut to = WalkWriter::new(Vec::new(), &head(9), vec![]).expect("a head");
    for step in [1, 3] {
        let tell = |book: &mut StepBook| {
            for group in &GROUPS {
                book.does_not_say(group.name);
            }
        };
        to.step(step, tell).expect("a list takes all");
    }
}

#[test]
fn the_answers_stand_in_the_order_of_their_bytes() {
    let file = one_step(steps(1, 1), &["answers"], |book| {
        book.begin("answers");
        for number in [3.0, -1.0, 2.0, 0.5] {
            book.answer(&of("seen_from", &[number]), &[number]);
        }
    });
    let step = step_of(&file);
    let bytes = &step.groups[place_of("answers")].bytes;
    let things: Vec<&[u8]> = bytes.chunks(78).collect();
    assert_eq!(things.len(), 8);
    assert!(things.is_sorted());
}

/// The place 0 and the place -0 are one, so they ask the same; an answer of -0 is another than one of 0.
#[test]
fn the_two_zeros_ask_the_same_and_answer_differently() {
    let file = one_step(steps(1, 1), &["answers"], |book| {
        book.begin("answers");
        book.answer(&of("seen_from", &[0.0]), &[0.0]);
        book.answer(&of("seen_from", &[-0.0]), &[0.0]);
        book.answer(&of("seen_from", &[-0.0]), &[-0.0]);
    });
    let step = step_of(&file);
    let turns: Vec<_> = (0..step.things("answers"))
        .map(|thing| step.thing("answers", thing).expect("it is whole")[11])
        .collect();
    assert_eq!(turns, [U8(0), U8(0), U8(1), U8(1)]);
    let long = |last: f64| [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, last];
    let file = one_step(steps(1, 1), &["answers"], |book| {
        book.begin("answers");
        book.answer(&of("walker_near", &long(0.0)), &[0.0]);
        book.answer(&of("walker_near", &long(-0.0)), &[0.0]);
    });
    assert_eq!(step_of(&file).things("answers"), 2, "also in a long one");
}

/// Its number is Godot's own `hash([1.0, 2.0])`, of a list of floats, behind the first five.
#[test]
fn the_rest_of_a_long_question_is_one_number() {
    let file = one_step(steps(1, 1), &["answers"], |book| {
        book.begin("answers");
        book.answer(
            &of("walker_near", &[1.0, 2.0, 3.0, 4.0, 5.0, 1.0, 2.0]),
            &[0.0],
        );
    });
    let thing = step_of(&file).thing("answers", 0).expect("it is whole");
    assert_eq!(
        thing[5..11],
        [1.0, 2.0, 3.0, 4.0, 5.0, 188_094_798.0].map(F64)
    );
}

fn tell_one(asked: &str, numbers: &[f64], answer: &[f64]) {
    one_step(vec![], &["answers"], |book| {
        book.begin("answers");
        book.answer(&of("may_take", &[7.0, 1.0, 2.0, 3.0]), &[1.0]);
        book.answer(&of(asked, numbers), answer);
    });
}

/// A game that asks in words of its own is told so by the first question, and not after a day in which nothing it asked was
/// compared.
#[test]
#[should_panic(expected = "\"may_go\" is not written down")]
fn a_question_has_a_line_in_the_table() {
    tell_one("may_go", &[], &[1.0]);
}

/// The table says of some why they are left out, and that is no line to ask by.
#[test]
#[should_panic(expected = "\"landed\" is not written down")]
fn a_function_the_table_leaves_out_is_not_told() {
    tell_one("landed", &[1.0], &[1.0]);
}

#[test]
#[should_panic(expected = "\"sees\" is not asked with [1.0]")]
fn a_question_is_asked_with_the_numbers_of_the_table() {
    tell_one("sees", &[1.0], &[1.0]);
}

#[test]
#[should_panic(expected = "\"sees\" does not answer with [2.0]")]
fn an_answer_has_the_numbers_of_the_table() {
    tell_one("sees", &[1.0, 2.0], &[2.0]);
}
