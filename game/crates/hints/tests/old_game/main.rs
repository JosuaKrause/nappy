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

/// **Where this game speaks otherwise than the old one on purpose**: the walk, and how the first step that differs begins.
/// Up to there the walk is held to the bit; what comes after it stands under another thought and is not compared. Day 1's
/// thought to turn comes as she steps off the near curb of the crossing street, which the player asked for (inbox #3062 in
/// amber-hedgehog), and in the old game once she is across.
const SAID_OTHERWISE: [(&str, &str); 1] = [(
    "turn.walk",
    "step 334, what was told:\n  old \n  new told\tup\tturn_here\t",
)];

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
        let on_purpose = SAID_OTHERWISE.iter().find(|(walk, _)| *walk == name);
        match said::replay(&folder, &text) {
            Err(first) if on_purpose.is_some_and(|(_, begins)| first.starts_with(begins)) => {
                println!("{name}: otherwise on purpose from here on: {first}");
            }
            Ok(_) if on_purpose.is_some() => differing.push(format!("{name}: it differs no more")),
            Ok(seen) => println!("{name}: {seen}"),
            Err(first) => differing.push(format!("{name}: {first}")),
        }
    }
    assert!(differing.is_empty(), "{}", differing.join("\n"));
}
