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

/// `records` behind a sound head, with the number of steps they are said to be and a sound sum.
fn file_of(records: &[u8], steps: u32) -> Vec<u8> {
    let text = head().text().expect("a head");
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
    assert_eq!(walk.head(), &head());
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
    assert_eq!(refused(&file_of(&empty_step(7), 1)), None);
    let two = |second| [empty_step(7), empty_step(second)].concat();
    assert_eq!(refused(&file_of(&two(8), 2)), None);
    assert_refused(&file_of(&two(9), 2), "step 7 is followed by 9");
    assert_refused(&file_of(&two(7), 2), "step 7 is followed by 7");
    assert_refused(&file_of(&two(8), 3), "says that it has 3 steps, and has 2");
    assert_refused(&file_of(b"", 0), "it has no step");
    let stray = [empty_step(7), b"X".to_vec()].concat();
    assert_refused(&file_of(&stray, 1), "after step 7 stands the byte 88");
    let mut odd = empty_step(7);
    odd[5] = 9;
    assert_refused(
        &file_of(&odd, 1),
        "in \"given\" of step 7 stands the byte 9",
    );
    let many = step_with(7, "told", &[], 4_000_000_000);
    assert_refused(&file_of(&many, 1), "4000000000 things");
    let more = [file_of(&empty_step(7), 1), b"\n".to_vec()].concat();
    assert_refused(&more, "something follows its end");
}

#[test]
fn a_word_has_its_own_number_and_stands_once_before_it_is_used() {
    let word = b"W\x06\xb6\x02\0\x01\0a";
    let used = step_with(7, "told", b"\x06\xb6\x02\0\x06\xb6\x02\0", 1);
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

#[test]
fn answers_that_do_not_stand_in_their_order_are_refused() {
    let word = b"W\x06\xb6\x02\0\x01\0a".to_vec();
    let answer = |seam: u8, line: u32, answer: f64| {
        let mut thing = vec![seam, 6, 0xb6, 2, 0];
        thing.extend([0; 48]);
        thing.push(0);
        thing.extend(line.to_le_bytes());
        thing.extend(answer.to_le_bytes());
        thing
    };
    let file = |first: Vec<u8>, second: Vec<u8>| {
        let things = [first, second].concat();
        file_of(
            &[word.clone(), step_with(7, "answers", &things, 2)].concat(),
            1,
        )
    };
    assert_eq!(refused(&file(answer(1, 0, 1.0), answer(1, 1, 0.5))), None);
    assert_refused(
        &file(answer(1, 1, 1.0), answer(1, 0, 0.5)),
        "the number 1 is not behind",
    );
    assert_refused(
        &file(answer(1, 0, 0.5), answer(1, 0, 1.0)),
        "the number 1 is not behind",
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
