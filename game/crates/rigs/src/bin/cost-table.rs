//! The program behind `tools/cost-table.sh`: writes what each event costs to a file, or holds the file to it.

use rigs::cost_table::{fresh, moved};
use std::io::Write as _;
use std::process::ExitCode;

const USAGE: &str = "\
usage: cost-table FILE [--check] [--help|-h]

Writes the table of what each row of the events costs to FILE; with --check writes nothing and fails, naming every row
and column that moved, old -> new, if FILE is not that table. tools/cost-table.sh runs it for docs/COSTS.md.
";

fn main() -> ExitCode {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let mut file = None;
    let mut is_a_check = false;
    for word in &words {
        match word.as_str() {
            "--help" | "-h" => return say(USAGE, ExitCode::SUCCESS),
            "--check" => is_a_check = true,
            flag if flag.starts_with('-') => return refuse(&format!("unknown argument '{flag}'")),
            path if file.is_none() => file = Some(path),
            extra => return refuse(&format!("unknown argument '{extra}'")),
        }
    }
    let Some(file) = file else {
        return refuse("no file named");
    };
    match run(file, is_a_check) {
        Ok((text, code)) => say(&text, code),
        Err(why) => {
            complain(&format!("cost-table: {why}\n"));
            ExitCode::FAILURE
        }
    }
}

/// What is said of the run, and how it ends.
fn run(file: &str, is_a_check: bool) -> Result<(String, ExitCode), String> {
    let costs = fresh()?;
    if !is_a_check {
        std::fs::write(file, &costs.text)
            .map_err(|why| format!("could not write {file}: {why}"))?;
        return Ok((format!("wrote {file}\n"), ExitCode::SUCCESS));
    }
    let old = std::fs::read_to_string(file).map_err(|why| {
        format!("could not read {file}: {why} (run tools/cost-table.sh once to create it)")
    })?;
    if old == costs.text {
        return Ok((format!("{file} is up to date\n"), ExitCode::SUCCESS));
    }
    let (lines, problems) = moved(&old, &costs);
    let mut said = format!("FAIL: {file} is stale. tools/cost-table.sh to regenerate it.\n");
    for line in problems.iter().chain(&lines) {
        said += &format!("  {line}\n");
    }
    if lines.is_empty() && problems.is_empty() {
        said += "  (the file differs outside the data rows this parser reads: the header prose or a constant line \
                 likely moved; regenerate and read the file diff)\n";
    }
    Ok((said, ExitCode::FAILURE))
}

fn refuse(why: &str) -> ExitCode {
    complain(&format!("cost-table: {why}\n\n{USAGE}"));
    ExitCode::from(2)
}

/// A reader that has gone leaves nothing to say it to.
fn say(text: &str, code: ExitCode) -> ExitCode {
    let _ = std::io::stdout().write_all(text.as_bytes());
    code
}

fn complain(text: &str) {
    let _ = std::io::stderr().write_all(text.as_bytes());
}
