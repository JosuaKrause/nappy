//! The prints over questions as the writer puts them together.

use super::{Question, prints, questions};
use crate::groups::place_of;
use crate::step::Step;
use crate::toy::{head, read, steps};
use crate::writer::{StepBook, WalkWriter};
use ports::StepPart;

/// The answers of one step, whole or as prints.
fn told(is_whole: bool, tell: impl FnOnce(&mut StepBook)) -> Step {
    let whole = if is_whole { steps(1, 1) } else { vec![] };
    let mut to = WalkWriter::new(Vec::new(), &head(1), whole).expect("a head");
    to.step(1, |book| {
        for group in crate::GROUPS.iter().filter(|group| group.name != "answers") {
            book.does_not_say(group.name);
        }
        book.begin("answers");
        tell(book);
    })
    .expect("a list takes all");
    let file = to.end().expect("a list takes all");
    let mut step = Step::default();
    let mut walk = read("a file", &file).expect("a head");
    assert_eq!(walk.next(&mut step), Ok(true));
    step
}

fn a_question(numbers: &[f64]) -> Question<'_> {
    Question {
        seam: 6,
        asked_in: StepPart::Crowd,
        asker: "car",
        which: 7,
        asked: "sees",
        numbers,
    }
}

/// The recorder in the old game reckons the same from the README alone, so these are Python's own: over the question's
/// 65 bytes, and over the turn, the line and the number of each of its four lines.
#[test]
fn a_print_is_reckoned_as_the_readme_says() {
    let tell = |book: &mut StepBook| {
        book.answer(&a_question(&[1.5]), &[-0.0]);
        book.answer(&a_question(&[1.5]), &[1.0]);
    };
    let wanted = [6, 0x93, 0x0a, 0x05, 0xde, 0x05, 0xf0, 0x29, 0x04, 0x2e];
    for is_whole in [false, true] {
        let step = told(is_whole, tell);
        assert_eq!(prints(&step.groups[place_of("answers")])[..], [wanted]);
    }
}

#[test]
fn whole_or_not_a_step_has_the_same_prints_in_their_order() {
    let tell = |book: &mut StepBook| {
        for at in 0..40 {
            book.answer(&a_question(&[f64::from(at)]), &[1.0, f64::from(at % 3)]);
        }
    };
    let (whole, not) = (told(true, tell), told(false, tell));
    let answers = place_of("answers");
    assert_eq!(
        (whole.things("answers"), not.things("answers")),
        (40 * 3, 40)
    );
    let prints_of = |step: &Step| prints(&step.groups[answers]).into_owned();
    assert_eq!(prints_of(&whole), prints_of(&not));
    assert!(prints_of(&not).is_sorted());
}

#[test]
fn the_lines_of_a_question_stand_together() {
    let step = told(true, |book| {
        book.answer(&a_question(&[2.0]), &[]);
        book.answer(&a_question(&[1.0]), &[5.0, 6.0]);
        book.answer(&a_question(&[1.0]), &[5.0]);
    });
    let bytes = &step.groups[place_of("answers")].bytes;
    let found: Vec<_> = questions(bytes)
        .iter()
        .map(|told| (told.from, told.lines.len()))
        .collect();
    // 2 stands before 1: its bytes do.
    assert_eq!(found, [(0, 1), (1, 3 + 2)]);
}

#[test]
fn two_questions_that_differ_in_the_sixth_number_alone_are_two() {
    let step = told(true, |book| {
        book.answer(&a_question(&[1.0, 2.0, 3.0, 4.0, 5.0, 6.0]), &[1.0]);
        book.answer(&a_question(&[1.0, 2.0, 3.0, 4.0, 5.0, 7.0]), &[1.0]);
    });
    let answers = &step.groups[place_of("answers")];
    assert_eq!(questions(&answers.bytes).len(), 2);
    let prints = prints(answers);
    assert_ne!(prints[0], prints[1]);
}
