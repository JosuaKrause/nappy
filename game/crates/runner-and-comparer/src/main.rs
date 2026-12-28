//! The command `tools/game.sh steps`.

use runner_and_comparer::{NewGame, cli};
use std::process::ExitCode;

fn main() -> ExitCode {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let mut game = NewGame::default();
    match cli::run(
        &words,
        Some(&mut game),
        &mut std::io::stdout().lock(),
        &mut std::io::stderr().lock(),
    ) {
        Ok(code) => ExitCode::from(code),
        // Whoever read the answer has gone.
        Err(_) => ExitCode::from(2),
    }
}
