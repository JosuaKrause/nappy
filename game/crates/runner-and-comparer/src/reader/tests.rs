use super::WalkReader;
use crate::groups::GROUPS;
use crate::md5::Md5;
use crate::step::{Kept, Step};
use crate::toy::{SMALL, Toy, head, read, recorded, steps};

/// Reads to the end and says why it is refused.
fn refused(file: &[u8]) -> Option<String> {
    let mut walk = match read("a file", file) {
        Ok(walk) => walk,
        Err(fault) => return Some(fault.to_string()),
    };
    let mut step = Step::default();
    loop {
        match walk.next(&mut step) {
            Ok(true) => {}
            Ok(false) => return None,
            Err(fault) => return Some(fault.to_string()),
        }
    }
}

/// `records` behind a sound head of a walk of 9 steps, with the number of steps they are said to be and a sound sum.
fn file_of(records: &[u8], steps: u32) -> Vec<u8> {
    let text = head(9).text().expect("a head");
    let mut file = b"NWLK\x01\0\0\0".to_vec();
    file.extend(u32::try_from(text.len()).expect("short").to_le_bytes());
    file.extend(text.as_bytes());
    file.extend(records);
    file.push(b'E');
    file.extend(steps.to_le_bytes());
    let mut sum = Md5::default();
    sum.add(&file);
    file.extend(sum.sum());
    file
}

/// A step that says nothing but `told`, which holds `things`.
fn step_with(number: u32, group: &str, things: &[u8], count: u32) -> Vec<u8> {
    let mut step = b"S".to_vec();
    step.extend(number.to_le_bytes());
    for one in &GROUPS {
        if one.name == group {
            step.push(1);
            step.extend(count.to_le_bytes());
            step.extend(things);
        } else {
            step.push(2);
        }
    }
    step
}

fn empty_step(number: u32) -> Vec<u8> {
    step_with(number, "", &[], 0)
}

fn assert_refused(file: &[u8], why: &str) {
    let said = refused(file).unwrap_or_else(|| panic!("nothing refused where {why:?} was wrong"));
    assert!(said.contains(why), "{said:?} does not say {why:?}");
    assert!(
        said.starts_with("a file: "),
        "{said:?} does not say which file"
    );
}

#[test]
fn what_was_told_is_read() {
    let file = recorded(Toy::new(SMALL), 12, steps(5, 5));
    let mut walk = read("a file", &file).expect("a head");
    assert_eq!(walk.head(), &head(12));
    let mut step = Step::default();
    for number in 1..=12 {
        assert_eq!(walk.next(&mut step), Ok(true));
        assert_eq!(step.number(), number);
        assert_eq!(step.things("walkers"), SMALL.walkers);
        assert_eq!(step.kept("walkers") == Kept::Whole, number == 5);
        assert_eq!(step.thing("walkers", 0).is_some(), number == 5);
        assert_eq!(step.thing("camera", 1), None, "there is one");
    }
    assert_eq!(walk.next(&mut step), Ok(false));
    assert_eq!(walk.next(&mut step), Ok(false), "asked again");
    assert_eq!(walk.steps(), 12);
    let number = u32::try_from(base::hash::hash_text("pigeon_flock")).expect("32 bits");
    assert_eq!(walk.word(number), Some("pigeon_flock"));
}

/// The comparer never says anything of a file that was cut, wherever the cut is.
#[test]
fn a_file_that_was_cut_anywhere_is_refused() {
    let file = recorded(Toy::new(SMALL), 3, steps(2, 2));
    assert_eq!(refused(&file), None);
    for long in 0..file.len() {
        let why = refused(&file[..long]).unwrap_or_else(|| panic!("{long} bytes pass"));
        assert!(
            why.contains("cut short") || why.contains("no recorded walk"),
            "{long} bytes: {why}"
        );
    }
}

#[test]
fn a_file_with_any_one_bit_changed_is_refused() {
    let file = recorded(Toy::new(SMALL), 2, steps(2, 2));
    for at in 0..file.len() {
        let mut changed = file.clone();
        changed[at] ^= 1 << (at % 8);
        assert!(refused(&changed).is_some(), "byte {at}");
    }
}

#[test]
fn what_is_no_recorded_walk_is_said_to_be_none() {
    assert_refused(b"PK\x03\x04 a zip", "does not begin with `NWLK`");
    assert_refused(b"", "no recorded walk");
    let mut other = file_of(&empty_step(1), 1);
    other[4] = 2;
    assert_refused(&other, "form 2");
    let mut long = file_of(&empty_step(1), 1);
    long[11] = 0xff;
    assert_refused(&long, "which none has");
}

#[test]
fn a_record_that_cannot_be_is_named_with_its_place() {
    assert_eq!(refused(&file_of(&empty_step(1), 1)), None);
    let two = |second| [empty_step(1), empty_step(second)].concat();
    assert_eq!(refused(&file_of(&two(2), 2)), None);
    assert_refused(&file_of(&two(3), 2), "step 1 is followed by 3");
    assert_refused(&file_of(&two(1), 2), "step 1 is followed by 1");
    assert_refused(&file_of(&two(2), 3), "says that it has 3 steps, and has 2");
    assert_refused(&file_of(b"", 0), "it has no step");
    for first in [0, 2] {
        assert_refused(
            &file_of(&empty_step(first), 1),
            &format!("its first step is {first}"),
        );
    }
    let nine: Vec<u8> = (1..=9).flat_map(empty_step).collect();
    assert_eq!(refused(&file_of(&nine, 9)), None);
    assert_refused(
        &file_of(&[nine, empty_step(10)].concat(), 10),
        "a step 10, and its head says that the walk has 9",
    );
    let stray = [empty_step(1), b"X".to_vec()].concat();
    assert_refused(&file_of(&stray, 1), "after step 1 stands the byte 88");
    let mut odd = empty_step(1);
    odd[5] = 9;
    assert_refused(
        &file_of(&odd, 1),
        "in \"given\" of step 1 stands the byte 9",
    );
    let many = step_with(1, "told", &[], 4_000_000_000);
    assert_refused(&file_of(&many, 1), "4000000000 things");
    let more = [file_of(&empty_step(1), 1), b"\n".to_vec()].concat();
    assert_refused(&more, "something follows its end");
}

#[test]
fn a_word_has_its_own_number_and_stands_once_before_it_is_used() {
    let word = b"W\x06\xb6\x02\0\x01\0a";
    let used = step_with(1, "told", b"\x06\xb6\x02\0\x06\xb6\x02\0", 1);
    let sound = [word.to_vec(), used.clone()].concat();
    assert_eq!(refused(&file_of(&sound, 1)), None);
    assert_refused(
        &file_of(&used, 1),
        "the word 177670, whose text was not said before",
    );
    let twice = [word.to_vec(), word.to_vec(), used.clone()].concat();
    assert_refused(&file_of(&twice, 1), "is said again");
    let other = [b"W\x07\xb6\x02\0\x01\0a".to_vec(), used].concat();
    assert_refused(&file_of(&other, 1), "has the number 177671");
}

/// Two lines of answers of the function `asked`, whose name stands in every place of a word, or two prints.
fn two_lines(asked: &str, kept: u8, first: &[u8], second: &[u8]) -> Vec<u8> {
    let long = u16::try_from(asked.len()).expect("a name").to_le_bytes();
    let word = [b"W", &number_of(asked)[..], &long, asked.as_bytes()].concat();
    let mut step = step_with(1, "answers", &[first, second].concat(), 2);
    let at = step.len() - first.len() - second.len() - 5;
    step[at] = kept;
    file_of(&[word, step].concat(), 1)
}

fn number_of(word: &str) -> [u8; 4] {
    let number = u32::try_from(base::hash::hash_text(word)).expect("32 bits");
    number.to_le_bytes()
}

/// One line: which function of which seam it is of, the first number of the question, the line and its number.
fn a_line(asked: &str, seam: u8, first: f64, line: u32, answer: f64) -> Vec<u8> {
    let a = number_of(asked);
    let mut thing = [
        &[seam][..],
        &a,
        &a,
        &[0; 4],
        &a,
        &first.to_le_bytes(),
        &[0; 41],
    ]
    .concat();
    thing.extend(line.to_le_bytes());
    thing.extend(answer.to_le_bytes());
    thing
}

/// Two answers of a hut that is asked how far off it is seen.
fn two_answers(kept: u8, first: &[u8], second: &[u8]) -> Vec<u8> {
    two_lines("seen_from", kept, first, second)
}

fn an_answer(seam: u8, line: u32, answer: f64) -> Vec<u8> {
    a_line("seen_from", seam, 0.0, line, answer)
}

/// Whoever records in other words than the table's is told so by the first step that is whole.
#[test]
fn a_whole_answer_that_is_not_spelled_as_the_table_says_is_refused() {
    let file = |asked: &str, seam, first, answers: [f64; 2]| {
        let [one, two] = [(0, answers[0]), (1, answers[1])]
            .map(|(line, answer)| a_line(asked, seam, first, line, answer));
        two_lines(asked, 1, &one, &two)
    };
    assert_eq!(refused(&file("sees", 3, 7.0, [1.0, 1.0])), None);
    for (file, why) in [
        (file("a", 3, 7.0, [1.0, 1.0]), "answers.tsv does not have"),
        (
            file("landed", 0, 7.0, [1.0, 1.0]),
            "answers.tsv does not have",
        ),
        (
            file("sees", 1, 7.0, [1.0, 1.0]),
            "\"sees\" is of seam 1, and it is of 3",
        ),
        (
            file("picture", 3, 7.0, [1.0, 1.0]),
            "\"picture\" was asked with other numbers",
        ),
        (
            file("sees", 3, 7.0, [2.0, 1.0]),
            "an answer of \"sees\" is not there whole",
        ),
        (
            file("sees", 3, 7.0, [1.0, 0.5]),
            "\"sees\" answered with other numbers",
        ),
        (
            file("picture", 3, 0.0, [1.0, 1.0]),
            "\"picture\" answered with other numbers",
        ),
    ] {
        assert_refused(&file, "in \"answers\" of step 1 ");
        assert_refused(&file, why);
    }
    let gap = two_answers(1, &an_answer(2, 0, 1.0), &an_answer(2, 2, 1.0));
    assert_refused(&gap, "is not there whole");
}

#[test]
fn answers_that_do_not_stand_in_their_order_are_refused() {
    let file = |first: &[u8], second: &[u8]| two_answers(1, first, second);
    let (one, two) = (an_answer(2, 0, 1.0), an_answer(2, 1, 0.5));
    assert_eq!(refused(&file(&one, &two)), None);
    assert_refused(&file(&two, &one), "the number 1 is not behind");
    assert_refused(
        &file(&an_answer(1, 0, 0.5), &an_answer(1, 0, 1.0)),
        "the number 1 is not behind",
    );
    let prints = |first: u8, second: u8| {
        two_answers(
            3,
            &[6, 0, 0, 0, 0, 0, 0, 0, 0, first],
            &[6, 0, 0, 0, 0, 0, 0, 0, 0, second],
        )
    };
    assert_eq!(refused(&prints(1, 2)), None);
    assert_refused(&prints(2, 1), "the number 1 is not behind");
    assert_refused(&prints(1, 1), "the number 1 is not behind");
}

#[test]
fn an_answer_at_a_seam_that_is_none_is_refused() {
    let file = two_answers(1, &an_answer(2, 0, 1.0), &an_answer(7, 0, 1.0));
    assert_refused(&file, "an answer is of seam 7, and the last is 6");
    let file = two_answers(3, &[6; 10], &[7; 10]);
    assert_refused(&file, "an answer is of seam 7, and the last is 6");
}

/// A fingerprint over all answers says nothing where one game asked a question more, so no file has one.
#[test]
fn only_the_answers_are_kept_by_their_questions_and_never_as_one_fingerprint() {
    let file = two_answers(0, &[6; 10], &[6; 10]);
    assert_refused(&file, "in \"answers\" of step 1 stands the byte 0");
    let mut other = step_with(1, "told", &[], 0);
    let at = other
        .iter()
        .rposition(|byte| *byte == 1)
        .expect("it is whole");
    other[at] = 3;
    assert_refused(
        &file_of(&other, 1),
        "in \"told\" of step 1 stands the byte 3",
    );
}

/// A walk is read from a pipe as from a file, so a read may hand out less than was asked for.
#[test]
fn it_reads_on_where_little_comes_at_once() {
    struct Drops<'a>(&'a [u8]);
    impl std::io::Read for Drops<'_> {
        fn read(&mut self, to: &mut [u8]) -> std::io::Result<usize> {
            let some = to.len().min(3);
            self.0.read(&mut to[..some])
        }
    }
    let file = recorded(Toy::new(SMALL), 2, steps(2, 2));
    let mut walk = WalkReader::open("a pipe", Drops(&file)).expect("a head");
    let mut step = Step::default();
    while walk.next(&mut step).expect("it is sound") {}
    assert_eq!(walk.steps(), 2);
}
