//! The command `tools/game.sh steps`.

use runner_and_comparer::cli;
use std::process::ExitCode;

fn main() -> ExitCode {
    let words: Vec<String> = std::env::args().skip(1).collect();
    // No game yet: the root hands itself in here once it plays a day.
    match cli::run(
        &words,
        None,
        &mut std::io::stdout().lock(),
        &mut std::io::stderr().lock(),
    ) {
        Ok(code) => ExitCode::from(code),
        // Whoever read the answer has gone.
        Err(_) => ExitCode::from(2),
    }
}
