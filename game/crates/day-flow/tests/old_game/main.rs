//! What the part does beside what the old game did, to the bit: what `game/recordings/day-flow/ask.sh` wrote, read and
//! done again. `scenes` asks the opening shot, the beat on a loss and the morning fade one by one, `starts` the order in
//! which a walk starts, and `days` walks short days as a root would. `OLD_GAME_ANSWERS` names the folder of a larger
//! set.

mod days;
mod files;
mod scenes;
mod starts;
mod walks;

use std::path::PathBuf;

/// The folder the answers are read from.
fn folder() -> PathBuf {
    std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    )
}

fn answers(name: &str) -> String {
    let path = folder().join(name);
    std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
}

/// The numbers of a word of the answers: each the 8 bytes of a `float` in hex, the least first.
fn numbers(hex: &str) -> Vec<f64> {
    (0..hex.len() / 16)
        .map(|i| {
            let word = u64::from_str_radix(&hex[i * 16..i * 16 + 16], 16).expect("hex");
            f64::from_bits(word.swap_bytes())
        })
        .collect()
}
