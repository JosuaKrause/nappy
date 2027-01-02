//! The command as it is typed, over files in a folder of its own.

use super::run;
use crate::Step;
use crate::groups::head_lines;
use crate::runner::Game;
use crate::toy::{SMALL, Toy, read, recorded, steps};
use ports::fingerprint::Value::{F32, F64};
use std::path::PathBuf;

/// A folder that is gone with the test.
struct Folder(PathBuf);

impl Folder {
    fn new(name: &str) -> Self {
        let place =
            std::env::temp_dir().join(format!("recorded-walks-{name}-{}", std::process::id()));
        std::fs::create_dir(&place).expect("a folder of its own");
        Self(place)
    }

    fn place(&self, name: &str) -> String {
        self.0
            .join(name)
            .to_str()
            .expect("a plain name")
            .to_string()
    }

    fn file(&self, name: &str, bytes: &[u8]) -> String {
        let place = self.place(name);
        std::fs::write(&place, bytes).expect("room for a file");
        place
    }
}

impl Drop for Folder {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

/// The exit code, what was said and what was complained of.
fn typed(words: &[&str], game: Option<&mut dyn Game>) -> (u8, String, String) {
    let words: Vec<String> = words.iter().map(ToString::to_string).collect();
    let (mut out, mut err) = (Vec::new(), Vec::new());
    let code = run(&words, game, &mut out, &mut err).expect("a list takes all");
    let text = |bytes| String::from_utf8(bytes).expect("text");
    (code, text(out), text(err))
}

#[test]
fn help_is_told_wherever_it_is_asked_and_nothing_else_is_done() {
    for words in [
        &["--help"][..],
        &["-h"],
        &["compare", "--help"],
        &["play", "-h"],
        &["groups", "--help"],
        &["compare", "a", "b", "--help"],
        &["play", "a", "b", "--by", "feet", "-h"],
    ] {
        let (code, out, err) = typed(words, None);
        assert_eq!((code, err.as_str()), (0, ""), "{words:?}");
        for word in [
            "compare",
            "--bounds",
            "--before",
            "--only",
            "--without",
            "--without-events",
            "play",
            "--by",
            "--whole",
            "groups",
        ] {
            assert!(out.contains(word), "{words:?} tells of {word}");
        }
    }
}

#[test]
fn what_is_not_understood_is_refused_with_the_usage() {
    for (words, why) in [
        (&[][..], "nothing to do"),
        (&["campare", "a", "b"], "unknown command: campare"),
        (&["groups", "her"], "groups takes nothing: her"),
        (&["answers", "her"], "answers takes nothing: her"),
        (&["compare", "a"], "takes two files, not 1"),
        (&["compare", "a", "b", "c"], "takes two files, not 3"),
        (
            &["compare", "a", "b", "--bogus"],
            "unknown flag of compare: --bogus",
        ),
        (
            &["compare", "a", "b", "--by", "keys"],
            "unknown flag of compare: --by",
        ),
        (&["compare", "a", "b", "--before"], "--before needs a value"),
        (
            &["compare", "a", "--before", "--only", "her"],
            "--before needs a value",
        ),
        (
            &["compare", "a", "b", "--before", "few"],
            "from 0 to 1000: few",
        ),
        (
            &["compare", "a", "b", "--before", "1001"],
            "from 0 to 1000: 1001",
        ),
        (
            &["compare", "a", "b", "--before", "1", "--before", "2"],
            "--before is given twice",
        ),
        (
            &["compare", "a", "b", "--only", "she"],
            "no group \"she\": they are given, her",
        ),
        (
            &["compare", "a", "b", "--without", "her,she"],
            "no group \"she\"",
        ),
        (
            &["compare", "a", "b", "--only", "her", "--without", "her"],
            "no group is left",
        ),
        (&["compare", "a", "a"], "are one file"),
        (&["play", "a"], "play takes two files, not 1"),
        (
            &["play", "a", "b", "--by", "feet"],
            "`keys` or `places`: feet",
        ),
        (&["play", "a", "b", "--whole", "7"], "as 809-814: 7"),
        (&["play", "a", "b", "--whole", "9-7"], "as 809-814: 9-7"),
    ] {
        let (code, out, err) = typed(words, None);
        assert_eq!((code, out.as_str()), (2, ""), "{words:?}");
        assert!(
            err.contains(why) && err.contains("usage:"),
            "{words:?}: {err}"
        );
    }
}

/// A file is the same as itself, which says nothing of two games.
#[test]
fn one_file_under_two_names_is_not_compared() {
    let folder = Folder::new("one");
    let walk = folder.file("a.walk", &recorded(Toy::new(SMALL), 3, vec![]));
    let again = folder.place("./a.walk");
    let (code, out, err) = typed(&["compare", &walk, &again], None);
    assert_eq!((code, out.as_str()), (2, ""));
    assert!(err.contains("are one file"), "{err}");
}

#[test]
fn a_file_that_is_not_there_or_is_none_is_refused_by_its_name() {
    let folder = Folder::new("none");
    let walk = folder.file("a.walk", &recorded(Toy::new(SMALL), 3, vec![]));
    let other = folder.file("b.walk", &recorded(Toy::new(SMALL), 3, vec![]));
    let text = folder.file("text", b"her\tplace.z\t1\n");
    let gone = folder.place("gone");
    for (words, why) in [
        (["compare", &walk, &gone, "--before", "1"], &gone),
        (["compare", &walk, &text, "--before", "1"], &text),
        (["compare", &walk, &other, "--bounds", &gone], &gone),
        (["compare", &walk, &other, "--bounds", &text], &text),
    ] {
        let (code, out, err) = typed(&words, None);
        assert_eq!((code, out.as_str()), (2, ""), "{words:?}");
        assert!(err.starts_with(&format!("steps: {why}: ")), "{err}");
        assert!(!err.contains("usage:"), "the words were right: {err}");
    }
}

#[test]
fn an_event_is_left_out_by_the_name_of_its_row() {
    let folder = Folder::new("left-out");
    let old = folder.file("old.walk", &recorded(Toy::new(SMALL), 5, steps(1, 5)));
    let toy = Toy::new(SMALL).changed_by(|_, said| said.of("events")[1][1] = F32(9.0));
    let new = folder.file("new.walk", &recorded(toy, 5, steps(1, 5)));
    let code_of = |flags: &[&str]| typed(&[&["compare", &old, &new][..], flags].concat(), None).0;
    assert_eq!(code_of(&[]), 1);
    assert_eq!(code_of(&["--without-events", "pigeon_flock"]), 1);
    assert_eq!(code_of(&["--without-events", "cyclist"]), 0);
    // With both no event is left to compare, which proves nothing.
    assert_eq!(code_of(&["--without-events", "pigeon_flock,cyclist"]), 3);
}

#[test]
fn the_code_says_whether_they_are_the_same() {
    let folder = Folder::new("compared");
    let old = folder.file("old.walk", &recorded(Toy::new(SMALL), 5, vec![]));
    let toy = Toy::new(SMALL).changed_by(|_, said| {
        if let F32(x) = said.of("her")[0][0] {
            said.of("her")[0][0] = F32(x + 1.0);
        }
    });
    let new = folder.file("new.walk", &recorded(toy, 5, vec![]));
    let near = folder.file("near.tsv", b"her\tplace.x\t1\n");
    let code_of = |flags: &[&str]| typed(&[&["compare", &old, &new][..], flags].concat(), None).0;
    let again = folder.file("again.walk", &recorded(Toy::new(SMALL), 5, vec![]));
    assert_eq!(typed(&["compare", &old, &again], None).0, 0);
    assert_eq!(code_of(&[]), 1);
    assert_eq!(code_of(&["--bounds", &near]), 0);
    assert_eq!(code_of(&["--without", "her"]), 0);
    assert_eq!(code_of(&["--only", "walkers,cars"]), 0);
    assert_eq!(code_of(&["--only", "walkers,her"]), 1);
    let (_, out, _) = typed(&["compare", &old, &new, "--before", "0"], None);
    assert!(
        out.starts_with(&format!(
            "left   {old}: old, by keys, 5 of the walk's 5 steps\nright  {new}: "
        )),
        "{out}"
    );
    assert!(
        out.contains("The first difference is in step 1, in \"her\""),
        "{out}"
    );
}

/// Three steps, as the help says, or as many as are asked for.
#[test]
fn the_steps_before_the_difference_are_told() {
    let folder = Folder::new("before");
    let old = folder.file("old.walk", &recorded(Toy::new(SMALL), 6, vec![]));
    let toy = Toy::new(SMALL).changed_by(|step, said| {
        if step == 6 {
            said.of("day")[0][1] = F64(0.0);
        }
    });
    let new = folder.file("new.walk", &recorded(toy, 6, vec![]));
    for (flags, steps) in [
        (&[][..], 3),
        (&["--before", "1"], 1),
        (&["--before", "1000"], 5),
    ] {
        let words = [&["compare", &old, &new][..], flags].concat();
        let (code, out, _) = typed(&words, None);
        assert_eq!(code, 1);
        let told = out.lines().filter(|line| line.contains(", both: ")).count();
        assert_eq!(told, steps, "{flags:?}: {out}");
    }
}

#[test]
fn a_walk_is_played_into_a_new_file() {
    let folder = Folder::new("played");
    let old = folder.file("old.walk", &recorded(Toy::new(SMALL), 5, vec![]));
    let new = folder.place("new.walk");
    let words = [
        "play", &old, &new, "--by", "keys", "--whole", "2-3", "--whole", "5-5",
    ];
    let (code, out, err) = typed(&words, Some(&mut Toy::new(SMALL)));
    assert_eq!((code, err.as_str()), (0, ""));
    assert_eq!(out, format!("{new}: 5 of the walk's 5 steps\n"));
    let bytes = std::fs::read(&new).expect("it was written");
    let mut walk = read("new", &bytes).expect("a head");
    assert_eq!(walk.head().moved_by.word(), "keys");
    let mut step = Step::default();
    while walk.next(&mut step).expect("it is sound") {
        let is_whole = step.thing("walkers", 0).is_some();
        assert_eq!(is_whole, [2, 3, 5].contains(&step.number()));
    }
    // Without a word on it her place is given.
    let given = folder.place("given.walk");
    assert_eq!(
        typed(&["play", &old, &given], Some(&mut Toy::new(SMALL))).0,
        0
    );
    let given = std::fs::read(&given).expect("it was written");
    let given = read("given", &given).expect("a head");
    assert_eq!(given.head().moved_by.word(), "places");
    // What is there already stays as it is.
    let (code, _, err) = typed(&words, Some(&mut Toy::new(SMALL)));
    assert_eq!(code, 2);
    assert!(err.starts_with(&format!("steps: {new}: ")), "{err}");
    assert_eq!(std::fs::read(&new).expect("it is there"), bytes);
}

/// Nothing differs, and that is no yes: another code, for whoever asks the program and not a person.
#[test]
fn what_was_not_all_compared_has_a_code_of_its_own() {
    let folder = Folder::new("not-proven");
    let twice = |name: &str, toy: fn() -> Toy<'static>| {
        ["old", "new"]
            .map(|game| folder.file(&format!("{name}-{game}.walk"), &recorded(toy(), 5, vec![])))
    };
    let cut = twice("cut", || Toy::new(SMALL).ends_at(3));
    let (code, out, err) = typed(&["compare", &cut[0], &cut[1]], None);
    assert_eq!((code, err.as_str()), (3, ""), "{out}");
    assert!(out.contains(", 3 of the walk's 5 steps\n"), "{out}");
    let empty = twice("empty", || {
        Toy::new(SMALL).changed_by(|_, said| said.of("walkers").clear())
    });
    assert_eq!(typed(&["compare", &empty[0], &empty[1]], None).0, 3);
    let words = ["compare", &empty[0], &empty[1], "--without", "walkers"];
    assert_eq!(typed(&words, None).0, 0, "it was not asked about");
}

/// Half a file would only refuse the next try, since what is there already stays as it is.
#[test]
fn where_a_walk_cannot_be_played_no_file_is_left() {
    let folder = Folder::new("half");
    let walk = recorded(Toy::new(SMALL), 5, vec![]);
    let cut = folder.file("cut.walk", &walk[..walk.len() - 20]);
    let new = folder.place("new.walk");
    let words = ["play", &cut, &new];
    let (code, _, err) = typed(&words, Some(&mut Toy::new(SMALL)));
    assert_eq!(code, 2);
    assert!(err.contains("cut short"), "{err}");
    assert!(!std::fs::exists(&new).expect("the folder is there"));
}

#[test]
fn without_a_game_nothing_is_played_and_nothing_written() {
    let folder = Folder::new("no-game");
    let old = folder.file("old.walk", &recorded(Toy::new(SMALL), 5, vec![]));
    let new = folder.place("new.walk");
    let (code, _, err) = typed(&["play", &old, &new], None);
    assert_eq!(code, 2);
    assert!(err.contains("the-game, is not whole"), "{err}");
    assert!(!std::fs::exists(&new).expect("the folder is there"));
}

#[test]
fn the_groups_are_printed_as_a_head_has_them() {
    let (code, out, _) = typed(&["groups"], None);
    assert_eq!(code, 0);
    assert!(out.lines().eq(head_lines()));
}

#[test]
fn the_table_of_questions_is_printed_as_it_is() {
    let (code, out, _) = typed(&["answers"], None);
    assert_eq!((code, out.as_str()), (0, crate::recorded::TABLE));
}

/// Not a test but a measurement, since no crate of the game may read a clock: it writes and compares the longest day,
/// as full as days get, once each for `time` to tell apart. `WALKS=FOLDER WALKS_DO=write|compare cargo test --release -p
/// runner-and-comparer a_full_day -- --ignored`.
#[test]
#[ignore = "a measurement"]
fn a_full_day_is_written_and_compared() {
    use crate::toy::{A_DAY, LARGE, head, keys_at};
    use crate::{Given, WalkWriter};
    let folder = std::env::var("WALKS").expect("WALKS names a folder");
    let what = std::env::var("WALKS_DO").expect("WALKS_DO says what is measured");
    let place = format!("{folder}/a-full-day.walk");
    if what == "compare" {
        let other = format!("{folder}/a-full-day-again.walk");
        std::fs::copy(&place, &other).expect("room for a file");
        assert_eq!(typed(&["compare", &place, &other], None).0, 0);
        return;
    }
    let mut toy = Toy::new(LARGE);
    toy.begin(&head(A_DAY)).expect("it knows no setting");
    let to = std::io::BufWriter::new(std::fs::File::create(&place).expect("room for a file"));
    let mut to = WalkWriter::new(to, &head(A_DAY), vec![]).expect("a head");
    for step in 1..=A_DAY {
        toy.step(&Given {
            keys: keys_at(step),
            her: None,
        });
        if what == "write" {
            to.step(step, |book| toy.tell(book))
                .expect("room for a file");
        } else {
            toy.say_to_nobody();
        }
    }
    to.end().expect("room for a file");
}
