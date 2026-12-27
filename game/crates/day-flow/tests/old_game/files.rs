//! What `facts`' tests keep of the old game's cities and of its lesson walks, read where it stands.

use std::path::PathBuf;

pub fn text(name: &str) -> String {
    let path = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join("../facts/tests/old_game/answers")
        .join(name);
    std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
}
