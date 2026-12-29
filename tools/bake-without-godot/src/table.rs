//! The table of pictures the new game reads, `pictures.txt`: what `painter::Table` needs of `regions.json`
//! and nothing else, a line a picture, so that a page reads it in a few milliseconds.
//!
//! ```text
//! pictures 1
//! <sheets> <pictures>
//! <sheet's name> <1 where its colors are numbers, 0 where not>        (one line a sheet, in name order)
//! <name> <sheet> <x> <y> <wide> <high> [<at x> <at y> <canvas wide> <canvas high>]   (in name order)
//! ```
//!
//! A sheet's number is its line among the sheets, from 0. `x`, `y`, `wide` and `high` are the picture's
//! rectangle on it. The last four stand where the rectangle is not the whole canvas: how far into the
//! canvas it was cut, and the canvas's size. **Left out** are the layers the grass is put together from,
//! which the new game never asks for, and all that only the bake and Godot's loader read.

use std::fmt::Write;

use serde_json::{Map, Value};

/// The table's first line: its name and the version of the form above.
const HEAD: &str = "pictures 1";
/// The pictures under these names are sources of composing alone (`composed.rs`).
const NEVER_ASKED: &str = "tiles/layers/";

/// The table of the pictures of `regions`, on the sheets `sheets`, which are in name order.
///
/// # Errors
/// Names the record that is not what the bake writes.
pub fn compact(sheets: &[&str], regions: &Map<String, Value>) -> Result<String, String> {
    let asked = || {
        regions
            .iter()
            .filter(|(name, _)| !name.starts_with(NEVER_ASKED))
    };
    let mut text = format!("{HEAD}\n{} {}\n", sheets.len(), asked().count());
    for sheet in sheets {
        let by_number = regions.contains_key(&format!("{sheet}_colors"));
        let _ = writeln!(text, "{sheet} {}", u8::from(by_number));
    }
    for (name, record) in asked() {
        let bad = || format!("the record of {name} is not one the table can hold");
        if name.contains(char::is_whitespace) {
            return Err(bad());
        }
        let group = record["group"].as_str().ok_or_else(bad)?;
        let sheet = sheets.iter().position(|s| *s == group).ok_or_else(bad)?;
        let numbers = |key: &str| -> Option<Vec<u16>> {
            record[key]
                .as_array()?
                .iter()
                .map(|number| u16::try_from(number.as_u64()?).ok())
                .collect()
        };
        let rect = numbers("rect").filter(|r| r.len() == 4).ok_or_else(bad)?;
        let size = numbers("size").filter(|s| s.len() == 2).ok_or_else(bad)?;
        let at = match record.get("at") {
            None => vec![0, 0],
            Some(_) => numbers("at").filter(|a| a.len() == 2).ok_or_else(bad)?,
        };
        let _ = write!(
            text,
            "{name} {sheet} {} {} {} {}",
            rect[0], rect[1], rect[2], rect[3]
        );
        if at != [0, 0] || size != rect[2..] {
            let _ = write!(text, " {} {} {} {}", at[0], at[1], size[0], size[1]);
        }
        text.push('\n');
    }
    Ok(text)
}
