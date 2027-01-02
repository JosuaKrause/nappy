//! The command: what it takes, what it refuses, and what it answers with.

use crate::bounds::Bounds;
use crate::compare::{Asked, Verdict, compare};
use crate::fault::Fault;
use crate::groups::{GROUPS, group_named, head_lines};
use crate::head::MovedBy;
use crate::logs::{compare_logs, lines_of_both};
use crate::reader::WalkReader;
use crate::recorded::TABLE;
use crate::runner::{Game, play};
use std::fs::File;
use std::io::{BufReader, BufWriter, Write};
use std::ops::RangeInclusive;

const USAGE: &str = "\
usage: tools/game.sh steps [--help|-h] compare LEFT RIGHT [FLAG...] | play WALK OUT [FLAG...] |
       logs OLD NEW | groups | answers

Says at which step, in which thing and in which number two recorded walks first differ, and plays one again with the
new game. What a recorded walk holds is in game/recordings/steps/README.md.

  compare LEFT RIGHT   Compares two files of one walk. The old game's is the left by custom.
    --bounds FILE      How far a quantity may be off: a line for each, the group, the quantity and the bound with tabs
                       between. What has no line is held to the bit, as everything is without this flag.
    --before N         How many steps before the first difference are told, 0 to 1000 (default 3).
    --only GROUPS      Compares these groups alone, a comma between.
    --without GROUPS   Leaves these out.
    --without-events ROWS  Leaves the events of these rows out of \"events\", a comma between: one that the new game moves
                       on purpose. A fingerprint holds what it was made of, so such a file has to be made without them.
  play WALK OUT        Plays the walk of a recording again and writes OUT, which may not be there yet.
    --by keys|places   She walks by the recorded keys, or is put where the recording has her (default places).
    --whole FROM-TO    Writes these steps whole. May be given more than once.
    --log FILE         Writes the lines of the run's log to FILE, as they stand beside a recording.
    --plans FILE       Writes all that is planned and shut anywhere in the city to FILE, as the walk begins and as it ends,
                       in the form of a recording's WALK.plans.txt.
    --run-left FILE    Writes the run the walk leaves to FILE, in the form of a save, as a recording's WALK.run.json.
  logs OLD NEW         Compares two logs of one walk, line by line, without the kinds of line one game alone writes.
  groups               Prints the groups of a step with their quantities, as game/recordings/steps/groups.tsv has them.
  answers              Prints the table of the questions that are written down, as game/recordings/steps/answers.tsv has
                       it.

Ends with 0 where two walks are the same or a walk was played, 1 where they differ, 2 where something is refused, and
3 where nothing differs and not everything was compared: a file that ends before the walk, a group or a seam that both
left empty where the walk has something of it, a step in which no question at a seam was asked by both.

  tools/game.sh steps compare old/day-06.walk new/day-06.walk --without drawn
  tools/game.sh steps play old/day-06.walk new/day-06.walk --whole 809-814
";

/// The program's answer to whoever started it.
const SAME: u8 = 0;
const DIFFERS: u8 = 1;
const REFUSED: u8 = 2;
const NOT_PROVEN: u8 = 3;

/// Why nothing came of it.
enum Refusal {
    /// The words were not understood: the usage is told too.
    Words(String),
    /// A file is not sound, or two do not go together.
    Work(Fault),
}

impl From<Fault> for Refusal {
    fn from(fault: Fault) -> Self {
        Self::Work(fault)
    }
}

impl From<std::io::Error> for Refusal {
    fn from(error: std::io::Error) -> Self {
        Self::Work(error.into())
    }
}

/// Does what `words` ask and answers with the program's exit code. `game` is what `play` plays, `None` as long as there
/// is none that is whole.
pub fn run(
    words: &[String],
    game: Option<&mut dyn Game>,
    out: &mut dyn Write,
    err: &mut dyn Write,
) -> std::io::Result<u8> {
    let refusal = match answer(words, game, out) {
        Ok(code) => return Ok(code),
        Err(refusal) => refusal,
    };
    match refusal {
        Refusal::Words(what) => writeln!(err, "steps: {what}\n\n{USAGE}")?,
        Refusal::Work(fault) => writeln!(err, "steps: {fault}")?,
    }
    Ok(REFUSED)
}

fn answer(
    words: &[String],
    game: Option<&mut dyn Game>,
    out: &mut dyn Write,
) -> Result<u8, Refusal> {
    let words: Vec<&str> = words.iter().map(String::as_str).collect();
    if words.iter().any(|word| matches!(*word, "--help" | "-h")) {
        out.write_all(USAGE.as_bytes())?;
        return Ok(SAME);
    }
    match words[..] {
        ["groups"] => {
            for line in head_lines() {
                writeln!(out, "{line}")?;
            }
            Ok(SAME)
        }
        ["answers"] => {
            out.write_all(TABLE.as_bytes())?;
            Ok(SAME)
        }
        ["answers", stray, ..] => Err(Refusal::Words(format!("answers takes nothing: {stray}"))),
        ["groups", stray, ..] => Err(Refusal::Words(format!("groups takes nothing: {stray}"))),
        ["compare", ref rest @ ..] => compare_files(rest, out),
        ["play", ref rest @ ..] => play_file(rest, game, out),
        ["logs", ref rest @ ..] => compare_two_logs(rest, out),
        [other, ..] => Err(Refusal::Words(format!("unknown command: {other}"))),
        [] => Err(Refusal::Words("nothing to do".to_string())),
    }
}

/// The two files a command takes, and its flags with their values.
struct Taken<'a> {
    files: [&'a str; 2],
    flags: Vec<(&'a str, &'a str)>,
}

fn take<'a>(
    command: &str,
    words: &[&'a str],
    known: &[&str],
    only_once: &[&str],
) -> Result<Taken<'a>, Refusal> {
    let mut files = Vec::new();
    let mut flags: Vec<(&str, &str)> = Vec::new();
    let mut words = words.iter();
    while let Some(word) = words.next() {
        if !word.starts_with('-') {
            files.push(*word);
            continue;
        }
        if !known.contains(word) {
            return Err(Refusal::Words(format!("unknown flag of {command}: {word}")));
        }
        if only_once.contains(word) && flags.iter().any(|(flag, _)| flag == word) {
            return Err(Refusal::Words(format!("{word} is given twice")));
        }
        match words.next() {
            Some(value) if !value.starts_with('-') && !value.is_empty() => {
                flags.push((word, value));
            }
            _ => return Err(Refusal::Words(format!("{word} needs a value"))),
        }
    }
    let files = files.try_into().map_err(|files: Vec<&str>| {
        Refusal::Words(format!("{command} takes two files, not {}", files.len()))
    })?;
    Ok(Taken { files, flags })
}

fn compare_files(words: &[&str], out: &mut dyn Write) -> Result<u8, Refusal> {
    let known = [
        "--bounds",
        "--before",
        "--only",
        "--without",
        "--without-events",
    ];
    let taken = take("compare", words, &known, &known)?;
    let mut bounds_from = None;
    let mut asked = Asked {
        bounds: Bounds::default(),
        before: 3,
        groups: (0..GROUPS.len()).collect(),
        left_out: Vec::new(),
    };
    for (flag, value) in taken.flags {
        match flag {
            "--bounds" => bounds_from = Some(value),
            "--before" => {
                asked.before = value
                    .parse()
                    .ok()
                    .filter(|before| *before <= 1000)
                    .ok_or_else(|| {
                        Refusal::Words(format!("--before takes a number from 0 to 1000: {value}"))
                    })?;
            }
            "--without-events" => {
                asked.left_out = value.split(',').map(str::to_string).collect();
            }
            "--only" => {
                let only = groups_of(value)?;
                asked.groups.retain(|group| only.contains(group));
            }
            _ => {
                let without = groups_of(value)?;
                asked.groups.retain(|group| !without.contains(group));
            }
        }
    }
    if asked.groups.is_empty() {
        return Err(Refusal::Words("no group is left to compare".to_string()));
    }
    if let Some(name) = bounds_from {
        let text = std::fs::read_to_string(name).map_err(|error| in_file(name, error))?;
        asked.bounds = Bounds::read(&text).map_err(|fault| fault.of_file(name))?;
    }
    let [left, right] = taken.files;
    let is_one_file = match (std::fs::canonicalize(left), std::fs::canonicalize(right)) {
        (Ok(left), Ok(right)) => left == right,
        _ => left == right,
    };
    if is_one_file {
        return Err(Refusal::Words(format!(
            "LEFT and RIGHT are one file, which is the same as itself: {left}"
        )));
    }
    let mut left = open(left)?;
    let mut right = open(right)?;
    let report = compare(&mut left, &mut right, &asked)?;
    for (side, walk) in [("left ", &left), ("right", &right)] {
        writeln!(
            out,
            "{side}  {}: {}, by {}, {} of the walk's {} steps",
            walk.name(),
            walk.head().game,
            walk.head().moved_by.word(),
            walk.steps(),
            walk.head().steps
        )?;
    }
    write!(out, "{report}")?;
    Ok(match report.verdict() {
        Verdict::Same => SAME,
        Verdict::Differs => DIFFERS,
        Verdict::NotProven => NOT_PROVEN,
    })
}

fn play_file(
    words: &[&str],
    game: Option<&mut dyn Game>,
    out: &mut dyn Write,
) -> Result<u8, Refusal> {
    let taken = take(
        "play",
        words,
        &["--by", "--whole", "--log", "--plans", "--run-left"],
        &["--by", "--log", "--plans", "--run-left"],
    )?;
    let mut moved_by = MovedBy::Places;
    let mut whole = Vec::new();
    let (mut log_to, mut plans_to, mut run_to) = (None, None, None);
    for (flag, value) in taken.flags {
        if flag == "--log" {
            log_to = Some(value);
        } else if flag == "--plans" {
            plans_to = Some(value);
        } else if flag == "--run-left" {
            run_to = Some(value);
        } else if flag == "--by" {
            moved_by = MovedBy::of_word(value)
                .ok_or_else(|| Refusal::Words(format!("--by takes `keys` or `places`: {value}")))?;
        } else {
            whole.push(steps_of(value)?);
        }
    }
    let game = game.ok_or_else(|| {
        Fault::new("the new game cannot be played yet: its root, the crate the-game, is not whole")
    })?;
    let [walk, to] = taken.files;
    let mut walk = open(walk)?;
    let file = File::create_new(to).map_err(|error| in_file(to, error))?;
    let played =
        play(&mut walk, game, moved_by, whole, BufWriter::new(file)).inspect_err(|_| {
            // It was made here a moment ago, and half of it would only stand in the way of the next try.
            let _ = std::fs::remove_file(to);
        })?;
    if let Some(log_to) = log_to {
        let log = game.log().join("\n") + "\n";
        std::fs::write(log_to, log).map_err(|error| in_file(log_to, error))?;
    }
    if let Some(plans_to) = plans_to {
        let plans = game.plans().join("\n") + "\n";
        std::fs::write(plans_to, plans).map_err(|error| in_file(plans_to, error))?;
    }
    if let Some(run_to) = run_to {
        let run = game.run_left() + "\n";
        std::fs::write(run_to, run).map_err(|error| in_file(run_to, error))?;
    }
    writeln!(
        out,
        "{to}: {played} of the walk's {} steps",
        walk.head().steps
    )?;
    Ok(SAME)
}

fn compare_two_logs(words: &[&str], out: &mut dyn Write) -> Result<u8, Refusal> {
    let [old, new] = take("logs", words, &[], &[])?.files;
    let read = |name: &str| std::fs::read_to_string(name).map_err(|error| in_file(name, error));
    let (old_log, new_log) = (read(old)?, read(new)?);
    for (name, log) in [(old, &old_log), (new, &new_log)] {
        if lines_of_both(log).is_empty() {
            return Err(Fault::new("no line of it is one of a run's log")
                .of_file(name)
                .into());
        }
    }
    let report = compare_logs(&old_log, &new_log);
    write!(out, "{report}")?;
    Ok(if report.is_the_same() { SAME } else { DIFFERS })
}

fn open(name: &str) -> Result<WalkReader<BufReader<File>>, Fault> {
    let file = File::open(name).map_err(|error| in_file(name, error))?;
    WalkReader::open(name, BufReader::with_capacity(1 << 16, file))
}

fn in_file(name: &str, error: std::io::Error) -> Fault {
    Fault::from(error).of_file(name)
}

fn groups_of(value: &str) -> Result<Vec<usize>, Refusal> {
    value
        .split(',')
        .map(|name| {
            group_named(name).ok_or_else(|| {
                let known: Vec<&str> = GROUPS.iter().map(|group| group.name).collect();
                Refusal::Words(format!("no group {name:?}: they are {}", known.join(", ")))
            })
        })
        .collect()
}

fn steps_of(value: &str) -> Result<RangeInclusive<u32>, Refusal> {
    let ends = value
        .split_once('-')
        .and_then(|(from, to)| Some(from.parse().ok()?..=to.parse().ok()?));
    ends.filter(|steps| !steps.is_empty()).ok_or_else(|| {
        Refusal::Words(format!(
            "--whole takes the first and the last step, as 809-814: {value}"
        ))
    })
}

#[cfg(test)]
mod tests;
