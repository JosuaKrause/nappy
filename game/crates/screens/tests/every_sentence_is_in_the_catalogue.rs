//! Every sentence shown on screen lives in the text catalogue, `rows::texts`, and nowhere else in the code.
//! `tests/test_texts_catalogue.gd`, carried over to the Rust sources.
//!
//! **What counts as a sentence** is a quoted string with two words in it: a run of two or more letters, a space, and
//! another word or a placeholder. So `"Day {} of {}"` and `"The end."` are sentences, `"ui/pause"` and `"{}"` are not.
//! Comments, attributes and the arguments of a panic, an assertion or a line of the log are not judged.
//!
//! **Why it stands here and reads every crate**: the words reach the screen through the screens, and a sentence written
//! into any part could be handed to them. It names folders and depends on none. A sentence fails with its file and line:
//! it belongs in `rows::texts`. What is for a developer goes into one of the lists below, with its reason.

use base::tuning::RUN_LENGTH_DAYS;
use rows::texts;
use std::collections::BTreeSet;
use std::fs;
use std::path::Path;

/// Crates whose sentences nobody plays: log lines, the developer's readout and reports, and the errors a generator or a
/// reader reports to a developer. `rows/src/texts` is the catalogue itself.
const DEVELOPERS_CRATES: &[(&str, &str)] = &[
    (
        "base",
        "settings' refusals, fairness errors and the log's words",
    ),
    ("city-making", "map validation errors"),
    ("crowd", "placement checks"),
    ("dawn-phases", "the dawn's lines of the log"),
    ("escape-building", "the planner's lines of the log"),
    (
        "facts",
        "readers' errors, lines of the log and the closure kinds' log names",
    ),
    ("frame-figures", "the developer's readout, graph and map"),
    ("houses", "map and recipe checks"),
    ("painter", "shader text and errors"),
    ("ports", "the fingerprint's names and fakes' refusals"),
    ("resistance", "the director's lines of the log"),
    ("rigs", "the lines a scripted run writes for a developer"),
    (
        "runner-and-comparer",
        "a developer's program and its reports",
    ),
    ("scene-recipes", "recipe checks"),
    ("the-cordon", "lines of the log"),
    ("the-event-manager", "lines of the log"),
    ("the-run-log", "the run log"),
];

/// Single files of the other crates, with the reason.
const DEVELOPERS_FILES: &[(&str, &str)] = &[
    (
        "her/src/baby.rs",
        "the debug HUD's reason a baby is not settling",
    ),
    ("rows/src/dev_flags.rs", "refused flags"),
    ("rows/src/event_refusal.rs", "why a row is unfair"),
    ("rows/src/picture_sizes.rs", "errors of the table"),
    (
        "rows/src/sidewalk_stance.rs",
        "why a row may not stand on a sidewalk",
    ),
    ("saves-and-counts/src/keeper.rs", "lines of the log"),
    (
        "shell/src/bin/one_box.rs",
        "a try-out page of the developers",
    ),
    ("shell/src/browser/card.rs", "the drawing card's errors"),
    (
        "shell/src/browser/old_database.rs",
        "why the old game's save did not come, for the log",
    ),
    ("shell/src/browser/promise.rs", "a fetch's errors"),
    ("shell/src/browser/storage.rs", "the store's errors"),
    (
        "shell/src/old_files.rs",
        "why the old game's save did not come, for the log",
    ),
    ("shell/src/sent_home.rs", "what is sent home of a fault"),
    ("shell/src/sheets.rs", "a sheet's errors"),
    ("the-game/src/city.rs", "errors of the city's file"),
    ("the-game/src/kept_run.rs", "lines of the log"),
    ("the-game/src/made.rs", "errors of the pictures' table"),
    (
        "the-game/src/made/table_file.rs",
        "errors of the pictures' table",
    ),
    (
        "the-game/src/play/staged.rs",
        "why a staged scene does not stand",
    ),
    (
        "the-game/src/placements.rs",
        "the lines a measurement writes for a developer",
    ),
];

/// The name of a file that is the developer's wherever it stands: the debug view of a running game.
const DEVELOPERS_FILE_NAME: &str = "debug_view.rs";

/// One sentence in one file, with the reason. An entry here or among those owed excuses that sentence in that file and
/// nothing else, so one whose sentence has gone does not fail the check: a branch that takes a line out, or moves it
/// into the catalogue, need not touch this file.
const ONE_SENTENCE: &[(&str, &str, &str)] = &[
    (
        "an-event/src/that_chase/grab.rs",
        "none reached in time",
        "the run log's line says why the man took nobody",
    ),
    (
        "an-event/src/that_chase/grab.rs",
        "no passer-by in reach",
        "the run log's line says why the man took nobody",
    ),
    ("hints/src/watch.rs", "show %", "the run log's hint line"),
    (
        "hints/src/watch.rs",
        "counted once seen",
        "the run log's hint line",
    ),
    ("hints/src/watch.rs", ", case %", "the run log's hint line"),
    (
        "rows/src/run_config.rs",
        "a scene recipe is written for the game's own settings, not for %",
        "the refusal of a setting beside a recipe, for a developer",
    ),
    (
        "rows/src/run_config.rs",
        "up-the-screen %",
        "the setting as the run log and the debug readout name it",
    ),
    (
        "seals/src/mouths.rs",
        "day %'s tutorial: the % is refused its tile at the mouth of street %",
        "a line of the log",
    ),
    (
        "screens/src/hud.rs",
        "day % / %      act %      nerves %",
        "the debug HUD's header",
    ),
    (
        "screens/src/hud.rs",
        "resistance %%",
        "the debug HUD's progress line",
    ),
    (
        "screens/src/hud.rs",
        "asleep - go home",
        "the debug HUD's state line",
    ),
    (
        "screens/src/hud.rs",
        "crying - day lost",
        "the debug HUD's state line",
    ),
    (
        "screens/src/hud.rs",
        "   (not settling: %)",
        "the debug HUD's state line",
    ),
    (
        "shell/src/browser.rs",
        "start times",
        "a button's name in the code",
    ),
    (
        "shell/src/browser.rs",
        "game file",
        "a link's name in the code",
    ),
    (
        "shell/src/browser.rs",
        "the drawing surface did not come back",
        "a fault's description",
    ),
    (
        "shell/src/trouble.rs",
        "a fault that cannot be read",
        "a fault's description",
    ),
    (
        "shell/src/trouble.rs",
        "fault at % in %: %",
        "what is sent home of a fault",
    ),
    (
        "the-game/src/page.rs",
        "no answer",
        "why the old game's save did not come, for the log",
    ),
    (
        "the-game/src/page.rs",
        "a build of its own",
        "the build's name for a developer",
    ),
    (
        "the-game/src/page.rs",
        "the first picture needs %",
        "a line of the browser's console",
    ),
    (
        "the-game/src/page.rs",
        "the day is over: % %",
        "a line of the browser's console",
    ),
    (
        "the-game/src/play.rs",
        "no sheet has the picture %",
        "an error of the pictures",
    ),
    (
        "the-game/src/people/recorded.rs",
        "o shove %%",
        "a comparison's line of the old game",
    ),
    (
        "the-game/src/people/recorded.rs",
        "t bumped % %",
        "a comparison's line of the old game",
    ),
    (
        "the-game/src/people/recorded.rs",
        "t nearmiss % %",
        "a comparison's line of the old game",
    ),
    (
        "the-game/src/people/recorded.rs",
        "t hardfail %",
        "a comparison's line of the old game",
    ),
    (
        "the-game/src/run_log.rs",
        "the building",
        "where a section of the escape begins, in the run log",
    ),
    (
        "the-game/src/run_log.rs",
        "the city",
        "where a section of the escape begins, in the run log",
    ),
];

/// What the loading line calls the parts it waits for, in the root. The player reads them: they are owed to the
/// catalogue.
const OWED_TO_THE_CATALOGUE: &[(&str, &str)] = &[
    ("the-game/src/page.rs", "the city"),
    ("the-game/src/page.rs", "the pictures"),
];

/// The calls whose arguments are for a developer: what stops the program, and a line of the log.
const NOT_JUDGED: [&str; 14] = [
    "expect",
    "panic!",
    "unreachable!",
    "todo!",
    "unimplemented!",
    "assert!",
    "assert_eq!",
    "assert_ne!",
    "debug_assert!",
    "debug_assert_eq!",
    "debug_assert_ne!",
    ".note",
    "println!",
    "eprintln!",
];

/// `text` with each placeholder as one `%`.
fn without_the_names_of_its_values(text: &str) -> String {
    let mut out = String::new();
    let mut inside = false;
    for letter in text.chars() {
        match letter {
            '{' if !inside => inside = true,
            '}' if inside => {
                inside = false;
                out.push('%');
            }
            _ if inside => {}
            _ => out.push(letter),
        }
    }
    out
}

fn is_a_sentence(text: &str) -> bool {
    let words: Vec<&str> = text.split(' ').filter(|word| !word.is_empty()).collect();
    words.windows(2).any(|two| {
        let mut run = 0;
        let has_letters = two[0].chars().any(|letter| {
            run = if letter.is_alphabetic() { run + 1 } else { 0 };
            run >= 2
        });
        has_letters && two[1].starts_with(|first: char| first == '%' || first.is_alphabetic())
    })
}

/// Whether `before`, the source up to an opening parenthesis, ends in a call that is not judged.
fn opens_a_call_not_judged(before: &[char]) -> bool {
    NOT_JUDGED.iter().any(|call| {
        let Some(at) = before.len().checked_sub(call.len()) else {
            return false;
        };
        let is_it = before[at..].iter().copied().eq(call.chars());
        let goes_on = at > 0 && (before[at - 1].is_alphanumeric() || before[at - 1] == '_');
        is_it && (call.starts_with('.') || !goes_on)
    })
}

/// The first place from `from` where `end` stands, or the end of the source.
fn find(source: &[char], from: usize, end: &str) -> usize {
    let end: Vec<char> = end.chars().collect();
    (from..source.len())
        .find(|at| source[*at..].starts_with(&end))
        .unwrap_or(source.len())
}

/// The place of the quote that closes the string opened just before `from`.
fn closing_quote(source: &[char], from: usize) -> usize {
    let mut at = from;
    while at < source.len() && source[at] != '"' {
        at += if source[at] == '\\' { 2 } else { 1 };
    }
    at.min(source.len())
}

/// The sentences of `source` that are judged, each with its line.
fn sentences_in(source: &str) -> Vec<(usize, String)> {
    let source: Vec<char> = source.chars().collect();
    let mut found = Vec::new();
    let (mut at, mut depth) = (0, 0);
    let line_of = |at: usize| {
        1 + source[..at]
            .iter()
            .filter(|letter| **letter == '\n')
            .count()
    };
    while at < source.len() {
        let letter = source[at];
        let next = source.get(at + 1).copied().unwrap_or(' ');
        let starts_a_name = at > 0 && (source[at - 1].is_alphanumeric() || source[at - 1] == '_');
        if letter == '/' && next == '/' {
            at = find(&source, at, "\n");
        } else if letter == '#' && (next == '[' || next == '!') {
            let mut open = 0;
            while at < source.len() {
                match source[at] {
                    '[' => open += 1,
                    ']' if open == 1 => break,
                    ']' => open -= 1,
                    '"' => at = closing_quote(&source, at + 1),
                    _ => {}
                }
                at += 1;
            }
            at += 1;
        } else if letter == '\'' {
            // A character in quotes, or the mark of a lifetime.
            if next == '\\' {
                at = find(&source, at + 2, "'") + 1;
            } else if source.get(at + 2) == Some(&'\'') {
                at += 3;
            } else {
                at += 1;
            }
        } else if letter == '"' || (letter == 'r' && !starts_a_name && (next == '"' || next == '#'))
        {
            let marks = source[at + 1..]
                .iter()
                .take_while(|one| **one == '#')
                .count();
            let (from, end) = if letter == '"' {
                (at + 1, closing_quote(&source, at + 1))
            } else {
                let from = at + 2 + marks;
                (
                    from,
                    find(&source, from, &format!("\"{}", "#".repeat(marks))),
                )
            };
            let words: String = source[from.min(end)..end].iter().collect();
            let words = without_the_names_of_its_values(&words);
            if depth == 0 && is_a_sentence(&words) {
                found.push((line_of(at), words));
            }
            at = end + 1 + marks;
        } else {
            if letter == '(' && (depth > 0 || opens_a_call_not_judged(&source[..at])) {
                depth += 1;
            } else if letter == ')' && depth > 0 {
                depth -= 1;
            }
            at += 1;
        }
    }
    found
}

/// Whether a file of a crate's `src` is compiled for tests alone, by its name.
fn is_of_the_tests(name: &str) -> bool {
    let stem = name.strip_suffix(".rs").unwrap_or(name);
    ["tests", "testing", "old_game", "old_answers"]
        .iter()
        .any(|end| stem == *end || stem.ends_with(&format!("_{end}")))
}

fn sources_under(folder: &Path, found: &mut Vec<std::path::PathBuf>) {
    let entries = fs::read_dir(folder).expect("a folder of sources");
    for entry in entries {
        let path = entry.expect("an entry").path();
        let name = path
            .file_name()
            .and_then(|name| name.to_str())
            .unwrap_or("");
        if is_of_the_tests(name) {
            continue;
        }
        if path.is_dir() {
            sources_under(&path, found);
        } else if name.ends_with(".rs") {
            found.push(path);
        }
    }
}

#[test]
fn no_sentence_is_quoted_outside_the_catalogue() {
    let crates = Path::new(env!("CARGO_MANIFEST_DIR"))
        .parent()
        .expect("the folder of the crates");
    let mut files = Vec::new();
    for entry in fs::read_dir(crates).expect("the crates") {
        let source = entry.expect("a crate").path().join("src");
        if source.is_dir() {
            sources_under(&source, &mut files);
        }
    }
    files.sort();
    let mut used: BTreeSet<String> = BTreeSet::new();
    let mut outside = Vec::new();
    let mut is_the_catalogue_read = false;
    for path in &files {
        let inside = path.strip_prefix(crates).expect("under the crates");
        let name = inside.to_str().expect("a name").replace('\\', "/");
        if name.starts_with("rows/src/texts") {
            is_the_catalogue_read = true;
            continue;
        }
        let found = sentences_in(&fs::read_to_string(path).expect("a source"));
        if found.is_empty() || path.ends_with(DEVELOPERS_FILE_NAME) {
            continue;
        }
        let of_crate = name.split('/').next().expect("a crate's folder");
        let whole = DEVELOPERS_CRATES
            .iter()
            .map(|one| one.0)
            .find(|one| *one == of_crate);
        let file = DEVELOPERS_FILES
            .iter()
            .map(|one| one.0)
            .find(|one| *one == name);
        if let Some(entry) = whole.or(file) {
            used.insert(entry.to_owned());
            continue;
        }
        for (line, words) in found {
            let one = ONE_SENTENCE
                .iter()
                .find(|one| one.0 == name && one.1 == words);
            let owed = OWED_TO_THE_CATALOGUE
                .iter()
                .find(|one| one.0 == name && one.1 == words);
            if one.is_none() && owed.is_none() {
                outside.push(format!("{name}:{line} quotes \"{words}\""));
            }
        }
    }
    assert!(
        is_the_catalogue_read && files.len() > 100,
        "{} sources",
        files.len()
    );
    assert!(
        outside.is_empty(),
        "a text the player reads goes into rows/src/texts.rs, a developer's into a list of this test:\n{}",
        outside.join("\n")
    );
    // A whole file excused for nothing would hide whatever is written into it next.
    let stale: Vec<&str> = DEVELOPERS_FILES
        .iter()
        .map(|one| one.0)
        .filter(|file| !used.contains(*file))
        .collect();
    assert!(
        stale.is_empty(),
        "these files quote no sentence, drop their entries: {stale:?}"
    );
}

#[test]
fn the_catalogue_has_a_brief_for_every_day_of_the_run() {
    let days: Vec<i64> = texts::DAY_BRIEF.iter().map(|one| one.0).collect();
    assert_eq!(days, (1..=RUN_LENGTH_DAYS).collect::<Vec<_>>());
}

#[test]
fn a_file_is_of_the_tests_by_its_whole_name_or_the_last_of_its_words() {
    for name in [
        "tests",
        "tests.rs",
        "testing.rs",
        "walk_tests.rs",
        "old_game.rs",
        "modelled_old_game.rs",
        "old_answers.rs",
    ] {
        assert!(is_of_the_tests(name), "{name}");
    }
    for name in ["protests.rs", "contests", "attesting.rs", "bold_games.rs"] {
        assert!(!is_of_the_tests(name), "{name}");
    }
}

#[test]
fn a_sentence_is_found_and_a_name_is_not() {
    for sentence in [
        "Day {} of {of}",
        "press a button to begin",
        "The end.",
        "Loading {}",
    ] {
        assert!(
            is_a_sentence(&without_the_names_of_its_values(sentence)),
            "{sentence}"
        );
    }
    for name in [
        "move_left",
        "ui/pause",
        "{}",
        "{day} {word}",
        "Silence.",
        "",
        "{x} 2",
    ] {
        assert!(
            !is_a_sentence(&without_the_names_of_its_values(name)),
            "{name}"
        );
    }
}

#[test]
fn comments_attributes_and_developers_calls_are_not_judged() {
    let source = r##"
        let a = "Plain words here"; // "and a comment's words"
        #[doc = "words of an attribute"]
        x.expect("why it cannot be");
        trace.note("kind", format!("a line of the {log}"));
        assert_eq!(a, f("two words"),
            "over several lines");
        let b = ('"', '\'', r#"Raw "quoted" words"#);
        print("x"); say("Walk faster now please");
        my_expect("not the call it ends in");
    "##;
    let found: Vec<(usize, String)> = sentences_in(source);
    let lines: Vec<usize> = found.iter().map(|one| one.0).collect();
    assert_eq!(lines, [2, 8, 9, 10], "{found:?}");
}
