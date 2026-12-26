//! The command line's two paths: help, and a refusal before any work.

use super::parse;

fn words(line: &str) -> std::vec::IntoIter<String> {
    line.split_whitespace()
        .map(str::to_owned)
        .collect::<Vec<_>>()
        .into_iter()
}

#[test]
fn help_is_asked_for_and_nothing_else_happens() {
    assert!(matches!(parse(words("--help")), Ok(None)));
    assert!(matches!(parse(words("-h")), Ok(None)));
}

#[test]
fn what_is_not_understood_is_refused() {
    for line in ["", "--into", "--into --svg", "--into out --loud", "out"] {
        assert!(parse(words(line)).is_err(), "{line}");
    }
}
