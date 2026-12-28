//! The route walk held to the old game, step by step: `game/recordings/rigs/ask.sh` had the old rig walk days of several
//! cities and wrote down what it was lent in each step and what it did. Here the same is lent to the new one with her place
//! led from the recording, and what is held for her, the places it walks to and its lines in the log are compared, to the
//! bit; and so is what the planner alone answered to questions beside the walk. The small set stands in `answers/`;
//! `OLD_GAME_ANSWERS` names the folder of the large one, with `--features base/old-game-angles`.

mod lent;
mod rows_of;
mod walked;
mod words;

use std::path::PathBuf;

fn folder() -> PathBuf {
    std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    )
}

/// The city of a walk: beside it, or, for the small set, where the tests of `facts` have it.
fn city(seed: &str) -> String {
    let name = format!("city-{seed}.json");
    let of_facts = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../facts/tests/old_game/answers"
    );
    std::fs::read_to_string(folder().join(&name))
        .or_else(|_| std::fs::read_to_string(PathBuf::from(of_facts).join(&name)))
        .unwrap_or_else(|why| panic!("{name}: {why}"))
}

#[test]
fn old_game_walks_every_day_the_same_way() {
    let mut walks: Vec<PathBuf> = std::fs::read_dir(folder())
        .expect("the folder of the walks")
        .map(|entry| entry.expect("an entry").path())
        .filter(|path| path.extension().is_some_and(|end| end == "walk"))
        .collect();
    walks.sort();
    assert!(!walks.is_empty(), "no walk");
    let mut differing = Vec::new();
    for path in &walks {
        let name = path.file_stem().expect("a file").to_string_lossy();
        let text = std::fs::read_to_string(path).expect("a walk in letters");
        match walked::replay(&text) {
            Ok(seen) => println!("{name}: {seen}"),
            Err(first) => differing.push(format!("{name}: {first}")),
        }
    }
    assert!(differing.is_empty(), "{}", differing.join("\n"));
}
