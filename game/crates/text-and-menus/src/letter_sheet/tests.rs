use super::*;
use std::path::Path;

fn sheet() -> LetterSheet {
    LetterSheet::new(SheetId(3))
}

fn width(words: &str, size: f64) -> f64 {
    let letters = sheet();
    let wide = |letter| {
        letters
            .letter(letter, size, None)
            .expect("on the sheet")
            .width
    };
    words.chars().map(wide).sum()
}

/// What no keyboard has, among the letters the code of every file under this folder stands for: those written as
/// they are, and those written by their code, `\u{2026}`, which the compiler makes the same letter of. Comments and
/// tests are left out, and so is one file whose words are the catalogue's refusals of a row, which a developer reads
/// where the game stops and no screen shows.
fn rare_letters(folder: &Path, found: &mut Vec<char>) {
    for entry in std::fs::read_dir(folder).expect("a folder of the game") {
        let path = entry.expect("a file of the game").path();
        let name = path.file_name().and_then(|name| name.to_str());
        if path.is_dir() {
            rare_letters(&path, found);
        } else if path.extension().is_some_and(|kind| kind == "rs")
            && !matches!(name, Some("tests.rs" | "event_refusal.rs"))
        {
            let text = std::fs::read_to_string(&path).expect("a file of code");
            for line in text.lines() {
                let code = line.split("//").next().unwrap_or("");
                found.extend(code.chars().filter(|letter| !letter.is_ascii()));
                found.extend(written_by_code(code));
            }
        }
    }
}

/// The letters a line of code writes as `\u{...}`, but for those a keyboard has.
fn written_by_code(code: &str) -> impl Iterator<Item = char> {
    let numbers = code.split("\\u{").skip(1);
    numbers
        .filter_map(|rest| rest.split('}').next())
        .filter_map(|hex| u32::from_str_radix(&hex.replace('_', ""), 16).ok())
        .filter_map(char::from_u32)
        .filter(|letter| !letter.is_ascii())
}

/// Every text of the game is written in `rows`, and what puts them together in `screens` and `hints`.
#[test]
fn every_letter_the_games_texts_can_have_is_on_the_sheet() {
    let letters = sheet();
    let crates = Path::new(env!("CARGO_MANIFEST_DIR")).join("..");
    let mut found: Vec<char> = (' '..='~').collect();
    for part in ["rows", "screens", "hints"] {
        rare_letters(&crates.join(part).join("src"), &mut found);
    }
    assert!(found.contains(&'\u{b7}'), "the texts were read");
    for letter in found {
        assert!(
            letters.letter(letter, 20.0, None).is_some(),
            "no {letter:?} on the sheet"
        );
    }
}

#[test]
fn a_letter_written_by_its_code_is_read_as_the_letter() {
    let code = r#"const LAST: &str = "night\u{2026} \u{b7}\u{41}";"#;
    assert_eq!(
        written_by_code(code).collect::<Vec<_>>(),
        ['\u{2026}', '\u{b7}']
    );
}

#[test]
fn a_letter_the_sheet_has_not_is_none() {
    assert_eq!(sheet().letter('\u{e9}', 20.0, None), None);
    assert_eq!(sheet().letter('\n', 20.0, None), None);
}

#[test]
fn a_space_goes_on_and_shows_nothing() {
    let space = sheet().letter(' ', 64.0, Some(2.0)).unwrap();
    assert!(!space.from.has_area());
    assert_eq!(space.width, 532.0 / 32.0);
}

/// An `I` of the font is 1462 of 2048 of an em high and stands on the base line.
#[test]
fn a_letter_stands_on_its_line_with_room_for_its_edge_and_its_outline() {
    let letters = sheet();
    for (size, outline) in [
        (12.8, 0.0),
        (64.0, 0.0),
        (64.0, 2.0),
        (128.0, 3.0),
        (12.0, 1.25),
    ] {
        let laid = letters
            .letter('I', size, (outline > 0.0).then_some(outline))
            .unwrap();
        assert_eq!(laid.sheet, SheetId(3));
        // `tools/bake-without-godot/tests/letters.rs` holds the sheet's px to the same number.
        assert_eq!(laid.reach, 24.0);
        let px = size / 64.0;
        let room = |side: f64| (side - outline) / px;
        let above = room(-laid.on.position.y() - 1462.0 / 2048.0 * size);
        let below = room(laid.on.end().y());
        // At least five px of the sheet for the edge to grow soft in, and not all the sheet has.
        for left in [above, below] {
            assert!((4.999..7.5).contains(&left), "{size} {outline}: {left}");
        }
        // And as much room on its left as on its right, since an `I` stands in the middle of its way.
        let middle = laid.on.position.x() + laid.on.size.x() / 2.0;
        assert!(
            (middle - laid.width / 2.0).abs() < 1.5 * px,
            "{size}: {middle}"
        );
        assert!((laid.on.size.x() / laid.from.size.x() - px).abs() < 1e-5);
        assert!((laid.on.size.y() / laid.from.size.y() - px).abs() < 1e-5);
    }
}

/// One letter's px are never read for its neighbor's, whatever the outline.
#[test]
fn no_two_letters_share_a_px() {
    let letters = sheet();
    let all: Vec<Rect> = (' '..='~')
        .chain(['\u{b7}', '\u{2014}'])
        .map(|letter| letters.letter(letter, 12.0, Some(3.0)).unwrap().from)
        .filter(|from| from.has_area())
        .collect();
    for (line, one) in all.iter().enumerate() {
        for other in &all[line + 1..] {
            assert!(!one.intersection(*other).has_area(), "{one:?} {other:?}");
        }
    }
}

/// A line the old game drew, as the screens' recording has it: its size, its words and its width in whole px.
fn lines_of_the_old_game() -> Vec<(f64, String, f64)> {
    let answers =
        Path::new(env!("CARGO_MANIFEST_DIR")).join("../screens/tests/old_game/answers/screens.txt");
    let text = std::fs::read_to_string(answers).expect("what the old game drew");
    let mut found = Vec::new();
    for line in text.lines() {
        let parts: Vec<&str> = line.split('\t').collect();
        if parts[0] != "text" || parts.len() < 9 || parts[7].contains("\\n") {
            continue;
        }
        let bits = u32::from_str_radix(parts[8], 16).expect("hex").swap_bytes();
        let size = parts[3].parse().expect("a size");
        found.push((size, parts[7].to_owned(), f64::from(f32::from_bits(bits))));
    }
    found
}

#[test]
fn a_line_is_as_wide_as_in_the_old_game() {
    let lines = lines_of_the_old_game();
    assert!(lines.len() > 100);
    for (size, words, old) in lines {
        let new = width(&words, size);
        assert!(
            (new - old).abs() < 3.0,
            "{words:?} at {size}: {new}, was {old}"
        );
    }
}
