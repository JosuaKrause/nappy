//! The files the old game wrote (`street.gd` says their form).

use base::Vec2;
use std::path::{Path, PathBuf};

#[derive(Clone)]
pub struct Recording {
    pub names: Vec<String>,
    /// The drawn lines, their picture given by its number.
    pub lines: Vec<String>,
    pub cases: Vec<Case>,
}

#[derive(Clone)]
pub struct Case {
    pub seed: i64,
    pub day: i64,
    /// `even` or `uneven`: the sizes the city is laid out by.
    pub sizes: String,
    /// What the day was, a line a fact: the word and what follows it.
    pub facts: Vec<(String, String)>,
    pub moments: Vec<Moment>,
}

#[derive(Clone)]
pub struct Moment {
    pub seconds: f64,
    pub is_dark: bool,
    pub daylight: f64,
    pub clock: f64,
    pub lamps: f64,
    pub drawn: Vec<usize>,
}

impl Case {
    /// Every line of `word`, split at its spaces.
    pub fn of<'a>(&'a self, word: &'a str) -> impl Iterator<Item = Vec<&'a str>> {
        self.facts
            .iter()
            .filter(move |(here, _)| here == word)
            .map(|(_, rest)| rest.split(' ').collect())
    }
}

pub fn folder() -> PathBuf {
    std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    )
}

pub fn files(folder: &Path) -> Vec<PathBuf> {
    let mut files: Vec<PathBuf> = std::fs::read_dir(folder)
        .expect("the folder of the recordings is read")
        .map(|entry| entry.expect("its entry is read").path())
        .filter(|path| path.extension().is_some_and(|end| end == "answers"))
        .collect();
    files.sort();
    files
}

pub fn whole(text: &str) -> i64 {
    text.parse().expect("a whole number")
}

/// A `float` written as its own bytes.
pub fn number(text: &str) -> f64 {
    let bits = u64::from_str_radix(text, 16).expect("16 hex digits");
    f64::from_bits(bits.swap_bytes())
}

/// A part of a place or of a color, written as its own bytes.
pub fn part(text: &str) -> f32 {
    let bits = u32::from_str_radix(text, 16).expect("8 hex digits");
    f32::from_bits(bits.swap_bytes())
}

pub fn place(x: &str, y: &str) -> Vec2 {
    Vec2::new(f64::from(part(x)), f64::from(part(y)))
}

fn ranges(text: &str) -> Vec<usize> {
    text.split(',')
        .filter(|run| !run.is_empty())
        .flat_map(|run| {
            let (from, to) = run.split_once('-').unwrap_or((run, run));
            let from: usize = from.parse().expect("a line's number");
            let to: usize = to.parse().expect("a line's number");
            from..=to
        })
        .collect()
}

pub fn recording(file: &Path) -> Recording {
    let text = std::fs::read_to_string(file).expect("the recording is read");
    let mut recording = Recording {
        names: Vec::new(),
        lines: Vec::new(),
        cases: Vec::new(),
    };
    for line in text.lines() {
        let (word, rest) = line.split_once(' ').expect("a word and what it says");
        match word {
            "N" => recording.names.push(rest.to_string()),
            "L" => recording.lines.push(rest.to_string()),
            "case" => {
                let words: Vec<&str> = rest.split(' ').collect();
                recording.cases.push(Case {
                    seed: whole(words[0]),
                    day: whole(words[1]),
                    sizes: words[2].to_string(),
                    facts: Vec::new(),
                    moments: Vec::new(),
                });
            }
            _ => {
                let case = recording.cases.last_mut().expect("a case comes first");
                if word == "m" {
                    let words: Vec<&str> = rest.split(' ').collect();
                    case.moments.push(Moment {
                        seconds: number(words[0]),
                        is_dark: words[1] == "1",
                        daylight: number(words[2]),
                        clock: number(words[3]),
                        lamps: number(words[4]),
                        drawn: ranges(words[5]),
                    });
                } else {
                    case.facts.push((word.to_string(), rest.to_string()));
                }
            }
        }
    }
    recording
}
