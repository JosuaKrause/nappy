//! The hints held to the old game, step by step: `game/recordings/hints/ask.sh` played walks of the old game and
//! wrote down what its hints were lent in each step and what they said. Here the same is lent to the new watch, and
//! what it says is compared, to the bit. The small set stands in `answers/`; `OLD_GAME_ANSWERS` names the folder of
//! the large one.
//!
//! **What is lent is the recording's**: her, the view, the live events and what their noise is at each place the old
//! game asked about. A place only the new watch asks about fails the walk, since it asks otherwise than the old one.

mod ground;
mod live;
mod said;

use std::path::PathBuf;

fn folder() -> PathBuf {
    std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    )
}

#[test]
fn old_game_says_the_same_in_every_step_of_every_walk() {
    let folder = folder();
    let mut walks: Vec<PathBuf> = std::fs::read_dir(&folder)
        .expect("the folder of the walks")
        .map(|entry| entry.expect("an entry").path())
        .filter(|path| path.extension().is_some_and(|end| end == "walk"))
        .collect();
    walks.sort();
    assert!(!walks.is_empty(), "no walk in {}", folder.display());
    let mut differing = Vec::new();
    for path in &walks {
        let name = path
            .file_name()
            .expect("a file")
            .to_string_lossy()
            .into_owned();
        let text = std::fs::read_to_string(path).expect("a walk in letters");
        match said::replay(&folder, &text) {
            Ok(seen) => println!("{name}: {seen}"),
            Err(first) => differing.push(format!("{name}: {first}")),
        }
    }
    assert!(differing.is_empty(), "{}", differing.join("\n"));
}
