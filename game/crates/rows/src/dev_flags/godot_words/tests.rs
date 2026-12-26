//! The readers of a flag's words, held to what the old game's text functions answer (`game/recordings/rows/days.sh`
//! writes them as the `word` lines of `tests/old_game_days/answers.txt`), and to the rule each follows.

use super::{is_valid_float, is_valid_int, to_float, to_int, uri_decode};

const ANSWERS: &str = include_str!("../../../tests/old_game_days/answers.txt");

fn escape(value: &str) -> String {
    value
        .replace('\\', "\\\\")
        .replace('\n', "\\n")
        .replace('\r', "\\r")
        .replace('\t', "\\t")
        .replace('\u{1f}', "\\u")
        .replace('"', "\\\"")
}

fn unescape(value: &str) -> String {
    value
        .replace("\\\"", "\"")
        .replace("\\n", "\n")
        .replace("\\r", "\r")
        .replace("\\t", "\t")
        .replace("\\\\", "\\")
}

fn number(value: f64) -> String {
    let hex: String = value
        .to_le_bytes()
        .iter()
        .map(|byte| format!("{byte:02x}"))
        .collect();
    format!("f{hex}")
}

#[test]
fn every_word_is_read_as_the_old_game_reads_it() {
    let mut differences = Vec::new();
    let mut asked = 0;
    for line in ANSWERS.lines().filter(|line| line.starts_with("word\t")) {
        let mut parts = line.splitn(3, '\t');
        let (_, key, old) = (parts.next(), parts.next(), parts.next());
        let (Some(key), Some(old)) = (key, old) else {
            continue;
        };
        let (function, argument) = key.split_once('(').expect("a key names a function");
        let word = unescape(argument.strip_suffix(')').expect("a key ends its argument"));
        let ours = match function {
            "to_int" => to_int(&word).to_string(),
            "to_float" => number(to_float(&word)),
            "is_valid_int" => is_valid_int(&word).to_string(),
            "is_valid_float" => is_valid_float(&word).to_string(),
            "uri_decode" => format!("\"{}\"", escape(&uri_decode(&word))),
            other => panic!("no such reader: {other}"),
        };
        asked += 1;
        if ours != old {
            differences.push(format!("{key}: we {ours}, they {old}"));
        }
    }
    assert!(asked > 0, "the old game was asked about words");
    assert!(
        differences.is_empty(),
        "{} of {asked} differ:\n{}",
        differences.len(),
        differences.join("\n")
    );
}

#[test]
fn a_word_that_is_no_number_is_zero() {
    assert_eq!(to_float("abc").to_bits(), 0.0f64.to_bits());
    assert_eq!(to_int("abc"), 0);
}

#[test]
fn a_minus_before_the_first_digit_turns_the_sign() {
    assert_eq!(to_int("a-5"), -5);
    assert_eq!(to_int("--5"), 5);
}
