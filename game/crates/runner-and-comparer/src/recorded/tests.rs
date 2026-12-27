use super::{KINDS, Misfit, Piece, RECORDED, TABLE, lines, pieces, recorded, take};
use crate::owed::SEAMS;
use ports::{BUILDING_STEP, CITY_STEP};
use std::collections::BTreeSet;

fn beside_the_crate(path: &str) -> String {
    let file = format!("{}/../../{path}", env!("CARGO_MANIFEST_DIR"));
    std::fs::read_to_string(&file).unwrap_or_else(|error| panic!("{file}: {error}"))
}

/// The traits of each seam, as the table at the head of `ports` has them.
fn traits_of_the_seams() -> Vec<Vec<String>> {
    let ports = beside_the_crate("crates/ports/src/lib.rs");
    let lines = ports
        .lines()
        .skip_while(|line| *line != "//! | Seam | Traits |");
    let seams = lines.skip(2).take(SEAMS.len());
    seams
        .zip(&SEAMS)
        .map(|(line, seam)| {
            assert!(line.contains(seam.name), "{line}");
            let names = line.split("[`").skip(1);
            names
                .filter_map(|rest| Some(rest.split_once('`')?.0.to_string()))
                .collect()
        })
        .collect()
}

/// The functions of a trait of `ports`, read off its text.
fn functions_of(name: &str) -> Vec<String> {
    let folder = format!("{}/../ports/src", env!("CARGO_MANIFEST_DIR"));
    let files = std::fs::read_dir(folder).expect("ports stands beside");
    let texts = files.filter_map(|file| std::fs::read_to_string(file.ok()?.path()).ok());
    let head = [
        format!("pub trait {name} {{"),
        format!("pub trait {name}: "),
    ];
    for text in texts {
        let mut lines = text
            .lines()
            .skip_while(|line| !head.iter().any(|head| line.starts_with(head)));
        if lines.next().is_none() {
            continue;
        }
        let own = lines.take_while(|line| *line != "}");
        return own
            .filter_map(|line| line.strip_prefix("    fn ")?.split(['(', '<']).next())
            .map(str::to_string)
            .collect();
    }
    panic!("ports has no trait {name}");
}

/// The recorder in the old game reads its questions there, and the table can only be changed here.
#[test]
fn the_table_for_the_recorder_is_this_one() {
    assert!(
        beside_the_crate("recordings/steps/answers.tsv") == TABLE,
        "write it anew: tools/game.sh steps answers > game/recordings/steps/answers.tsv"
    );
}

/// Two builders who never meet go by it, so it leaves no function open: a new one of `ports` has to come here too.
#[test]
fn every_function_of_the_seven_seams_has_a_line_and_no_other_has() {
    let mut wanted = Vec::new();
    for (seam, traits) in traits_of_the_seams().iter().enumerate() {
        assert!(!traits.is_empty());
        for name in traits.iter().flat_map(|name| functions_of(name)) {
            wanted.push((seam.to_string(), name));
        }
    }
    let written: Vec<_> = lines()
        .map(|line| (line[0].to_string(), line[1].to_string()))
        .collect();
    assert_eq!(written, wanted);
    let names: BTreeSet<_> = written.iter().map(|(_, name)| name).collect();
    assert_eq!(names.len(), written.len(), "a name says its seam");
}

/// A function that is left out says why, and one that is written down who asks it, how it is spelled and where it stands in
/// the old game.
#[test]
fn a_line_says_all_of_it_or_why_it_is_left_out() {
    let parts: BTreeSet<String> = CITY_STEP
        .iter()
        .chain(&BUILDING_STEP)
        .map(|part| format!("{part:?}"))
        .collect();
    for [_, name, asked_in, asks, answers, old] in lines() {
        assert!(!old.is_empty() && !old.contains('|'), "{name}");
        let left_out = [asked_in, asks, answers].map(|column| column == "-");
        if left_out == [true; 3] {
            continue;
        }
        assert_eq!(left_out, [false; 3], "{name}");
        assert!(
            old.contains('`') && old.contains("()"),
            "{name} names what stands behind it"
        );
        for part in asked_in.split(' ') {
            assert!(parts.contains(part), "{name} is asked in {part}");
        }
    }
    let written = lines().filter(|line| line[2] != "-").count();
    assert_eq!(
        RECORDED.len(),
        written,
        "each is read, and no two words have one number"
    );
}

#[test]
fn the_readme_says_how_each_kind_is_spelled_and_in_how_many_numbers() {
    let readme = beside_the_crate("recordings/steps/README.md");
    for (kind, many) in KINDS {
        let line = format!("| `{kind}` | {many} | ");
        assert!(readme.contains(&line), "no line {line}");
    }
}

#[test]
fn a_column_is_read_with_its_names_and_brackets() {
    use Piece::{List, Maybe, Numbers, Yes};
    assert_eq!(pieces("nothing"), []);
    assert_eq!(
        pieces("at:place yes mover:maybe(mover)"),
        [Numbers(2), Yes, Maybe(vec![Numbers(2)])]
    );
    assert_eq!(
        pieces("maybe(list(middle:place reach:number)) near:number"),
        [Maybe(vec![List(vec![Numbers(2), Numbers(1)])]), Numbers(1)]
    );
}

#[test]
fn numbers_are_what_the_pieces_say_or_not() {
    let of = |text: &str, numbers: &[f64]| take(&pieces(text), numbers);
    assert_eq!(of("nothing", &[]), Ok(0));
    assert_eq!(of("place yes", &[7.5, -2.0, 1.0, 9.0]), Ok(3));
    assert_eq!(of("place yes", &[7.5, -2.0]), Err(Misfit::TooFew));
    assert_eq!(of("place yes", &[7.5]), Err(Misfit::TooFew));
    for no_yes in [2.0, -1.0, 0.5, f64::NAN] {
        assert_eq!(of("yes", &[no_yes]), Err(Misfit::NoSuchNumber));
        assert_eq!(of("maybe(place)", &[no_yes]), Err(Misfit::NoSuchNumber));
    }
    assert_eq!(of("maybe(place)", &[0.0, 5.0]), Ok(1));
    assert_eq!(of("maybe(place)", &[1.0, 5.0, 6.0]), Ok(3));
    assert_eq!(of("maybe(place)", &[1.0, 5.0]), Err(Misfit::TooFew));
    let list = "list(place number)";
    assert_eq!(of(list, &[0.0]), Ok(1));
    assert_eq!(of(list, &[2.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0]), Ok(7));
    assert_eq!(
        of(list, &[2.0, 1.0, 2.0, 3.0, 4.0, 5.0]),
        Err(Misfit::TooFew)
    );
    for no_count in [-1.0, 0.5, f64::NAN, f64::INFINITY] {
        assert_eq!(
            of(list, &[no_count, 1.0, 2.0, 3.0]),
            Err(Misfit::NoSuchNumber)
        );
    }
}

fn named(name: &str) -> &'static super::Recorded {
    let word = u32::try_from(base::hash::hash_text(name)).expect("32 bits");
    recorded(word).unwrap_or_else(|| panic!("{name} is written down"))
}

/// Of a longer question the sixth number is one for all the rest, which nobody can read.
#[test]
fn six_numbers_may_be_a_question_with_zeros_or_with_a_sum_behind_them() {
    let sees = named("sees");
    assert!(sees.may_be_asked_with(&[1.0, 2.0, 0.0, 0.0, 0.0, 0.0]));
    assert!(!sees.may_be_asked_with(&[1.0, 2.0, 0.0, 0.0, 0.0, 3.0]));
    assert!(!sees.may_be_asked_with(&[1.0, 2.0, 3.0, 0.0, 0.0, 0.0]));
    assert!(named("step").may_be_asked_with(&[1.0, 2.0, 3.0, 4.0, 5.0, 6.0]));
    assert!(named("walker_near").may_be_asked_with(&[1.0, 2.0, 3.0, 4.0, 5.0, 4e9]));
    assert!(!named("hold_new_cars").may_be_asked_with(&[2.0, 0.0, 0.0, 0.0, 0.0, 0.0]));
    assert!(sees.is_asked_with(&[1.0, 2.0]) && !sees.is_asked_with(&[1.0, 2.0, 0.0]));
    assert!(sees.answers_with(&[1.0]) && !sees.answers_with(&[]));
    assert!(!sees.answers_with(&[1.0, 1.0]));
}
