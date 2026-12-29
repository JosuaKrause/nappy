//! The tracer held to the engine over made pictures: `tests/fixtures/made_outlines.txt` is what
//! `game/recordings/bake/ask.sh` had the engine answer, and `outlines.gd` beside that says the form of a
//! line. Its pictures are a few of many drawn ones, those where a fault of the tracer shows. The pictures
//! of the record itself stand in the crate's `tests/outlines.rs`.

use super::traced_with;
use crate::picture::Picture;

const ENGINE: &str = include_str!("../../tests/fixtures/made_outlines.txt");

/// A picture whose solid px are those marked `#`, its rows split by `/`.
fn drawn(rows: &str) -> Picture {
    let rows: Vec<&str> = rows.split('/').collect();
    let mut picture = Picture::new(rows[0].len() as i32, rows.len() as i32);
    for (i, px) in rows.concat().chars().enumerate() {
        picture.data[i * 4 + 3] = if px == '#' { 255 } else { 0 };
    }
    picture
}

/// The lines of `engine` whose picture the bake traces otherwise.
fn traced_otherwise(engine: &str) -> Vec<&str> {
    engine
        .lines()
        .filter(|line| {
            let words: Vec<&str> = line.split(' ').collect();
            let outlines: Vec<String> = traced_with(&drawn(words[1]), words[0].parse().unwrap())
                .iter()
                .map(|outline| {
                    let numbers: Vec<String> = outline.iter().map(i32::to_string).collect();
                    numbers.join(",")
                })
                .collect();
            let ours = if outlines.is_empty() {
                "-".to_owned()
            } else {
                outlines.join(";")
            };
            ours != words[2]
        })
        .collect()
}

/// The first two lines are the smallest pictures whose px touch by a corner alone, one each way. The
/// lines with the wide slack are the only ones where an outline's last corner is joined to its first:
/// with the shipped slack the two are never that near.
#[test]
fn made_pictures_are_traced_as_the_engine_traces_them() {
    let differ = traced_otherwise(ENGINE);
    assert!(differ.is_empty(), "traced otherwise: {differ:#?}");
}

/// As many made pictures as one likes: `game/recordings/bake/ask.sh --many <count> <file>`, then
/// `NAPPY_GODOT_OUTLINES=<file> cargo test -- --ignored` with the file's whole path.
#[test]
#[ignore = "needs a file of the engine's answers"]
fn every_picture_of_a_long_file_is_traced_as_the_engine_traces_it() {
    let file = std::env::var("NAPPY_GODOT_OUTLINES").expect("NAPPY_GODOT_OUTLINES names a file");
    let engine = std::fs::read_to_string(file).unwrap();
    let differ = traced_otherwise(&engine);
    assert!(
        differ.is_empty(),
        "{} traced otherwise, the first: {:#?}",
        differ.len(),
        &differ[..differ.len().min(5)]
    );
}
