//! The form of each finished result in a file, which the old game writes and the parts' proofs read.
//!
//! **A file is one JSON record**, `{"form": 1, "result": ..., "seed": ..., "day": ..., "value": {...}}`, in UTF-8 with no
//! spaces, one file for each result and, for the ground today, for each moment it is read at: `<result>-<seed>.json` for what a run has once and `<result>-<seed>-<day>.json` for
//! what a day has. `day` is 0 in the first kind. `value` holds the fields of the result's `Form`, in the form's order,
//! every one of them, and no other: a reader fails on one that is missing or unknown, so that a form that changed is
//! noticed at the first file.
//!
//! **How each kind of thing is written** is `Written`. Two rules hold everywhere:
//!
//! - **A number with a point is written by its bits**, as the text of the sixteen hexadecimal digits of the 64-bit
//!   number, the highest first, small letters. Godot's JSON rounds, and a proof to the bit cannot. (In the old game:
//!   `PackedByteArray` of eight, `encode_double()`, turned round, `hex_encode()`.) A number of 32 bits is widened first.
//! - **What has an order keeps it.** A list is a list. A dictionary is a list of pairs `[key, value]` and a set a list
//!   of keys, each in the order the old dictionary gives them, since that order is part of the result.
//!
//! The forms name where the old game has each field. The old code is a tag that stands still, so the name is exact:
//! what follows `.` is a method or, with an underscore before it, a field the recorder reads.

mod dawn;
mod forms;

pub use dawn::*;
pub use forms::*;

use crate::below::*;

/// The number of the file's form. It goes up with every change of a form below.
pub const FORM_NUMBER: i64 = 1;

/// How a field is written.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Written {
    /// `true` or `false`.
    YesNo,
    /// A whole number, as one.
    Whole,
    /// A number with a point, by its bits.
    Bits,
    /// Text.
    Text,
    /// A text that names a value of an enum, as the old enum spells it: `"SIDE_AMBER"`.
    Named(&'static str),
    /// `Vec2`: two numbers by their bits, `[x, y]`.
    Place,
    /// `Cell`: two whole numbers, `[x, y]`.
    Tile,
    /// `Rect`: four numbers by their bits, `[x, y, width, height]`.
    Area,
    /// `CellRect`: four whole numbers, `[x, y, width, height]`.
    Tiles,
    /// `StreetId`: three whole numbers, `[x, y, 1 where it runs up the screen and 0 where it runs across]`.
    Street,
    /// `Disc`: three numbers by their bits, `[x, y, radius]`.
    Disc,
    /// Bytes: the text of two hexadecimal digits each, in order. For a tile's type, the number is `TileType`'s.
    Bytes,
    /// `null` where there is none, else as said.
    Maybe(&'static Written),
    /// A list, each as said.
    List(&'static Written),
    /// A dictionary as a list of pairs, or a pair of any two things.
    Pairs(&'static Written, &'static Written),
    /// A record with the fields of a form of its own.
    Of(&'static Form),
}

/// One field of a result.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct FormField {
    pub name: &'static str,
    pub written: Written,
    /// Where the old game has it, on the object named by the form (`Form::old`).
    pub old: &'static str,
}

/// The fields of one result or of a record in it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Form {
    /// The result's name in a file, or what a record in one is called.
    pub name: &'static str,
    /// The old class it is written from.
    pub old: &'static str,
    pub fields: &'static [FormField],
}

/// Why a file was not read.
#[derive(Clone, Debug, PartialEq)]
pub struct NotRead {
    /// The way to the fault from the top: `value.block_plans[3][1].steps`.
    pub at: String,
    pub why: String,
}

/// What a file is read over, beside the results that come before it: what a run is started with.
///
/// Two results cannot be made from their own fields. A city needs its lattice, which follows from the sizes; a plan needs
/// its row, which follows from the catalogue and what the file says of the row (`ROW_FORM`).
#[derive(Clone, Copy, Debug)]
pub struct Reading<'a> {
    /// The results made so far. The file's own is not there yet.
    pub made: &'a Dawn,
    pub rows: &'a EventCatalogue,
    pub sizes: &'a CitySizes,
    pub lattice: &'a Rc<StreetLattice>,
    pub ground_rule: &'a GroundRule,
    /// The seed and the day the file names.
    pub seed: i64,
    pub day: i64,
}

/// A finished result that a file holds.
pub trait Recorded: Sized {
    const FORM: &'static Form;

    /// The record under `value`.
    fn to_json(&self) -> Json;

    /// Reads what `to_json()` writes and what the old game's recorder writes, which are the same.
    fn from_json(value: &Json, over: &Reading<'_>) -> Result<Self, NotRead>;
}

/// What stands in a file beside the value.
#[derive(Clone, Debug, PartialEq)]
pub struct FileHead {
    /// The result's name: its form's, or a moment's where the result is recorded at several (`TODAY_MOMENTS`).
    pub result: String,
    pub seed: i64,
    pub day: i64,
}

/// Reads a whole file: checks the form's number, that it holds `result`, and every field against `form`.
pub fn read_file(text: &str, result: &str, form: &Form) -> Result<(FileHead, Json), NotRead> {
    let file = Json::parse(text).or_else(|why| fault("", &format!("no JSON: {}", why.what)))?;
    let entries = entries(&file, "", &["form", "result", "seed", "day", "value"])?;
    let [number, named, seed, day, value] = entries[..] else {
        unreachable!("entries() gives one value for each of the five names");
    };
    if whole(number, "form")? != FORM_NUMBER {
        return fault("form", "another number of the form");
    }
    if named.as_str() != Some(result) {
        return fault("result", &format!("it does not hold {result}"));
    }
    check(value, form)?;
    let head = FileHead {
        result: result.to_owned(),
        seed: whole(seed, "seed")?,
        day: whole(day, "day")?,
    };
    Ok((head, value.clone()))
}

/// Writes a whole file, to the letter as the old game's recorder does.
pub fn write_file<R: Recorded>(value: &R, head: &FileHead) -> String {
    let parts = [
        ("form", Json::Whole(FORM_NUMBER)),
        ("result", Json::Text(head.result.clone())),
        ("seed", Json::Whole(head.seed)),
        ("day", Json::Whole(head.day)),
        ("value", value.to_json()),
    ];
    Json::Record(
        parts
            .into_iter()
            .map(|(name, part)| (name.to_owned(), part))
            .collect(),
    )
    .write("", false)
}

/// Whether `value` has the fields of `form` and no other, each written as it says.
pub fn check(value: &Json, form: &Form) -> Result<(), NotRead> {
    check_record(value, form, "value")
}

fn fault<T>(at: &str, why: &str) -> Result<T, NotRead> {
    Err(NotRead {
        at: at.to_owned(),
        why: why.to_owned(),
    })
}

/// The way to `name` under `at`.
fn under(at: &str, name: &str) -> String {
    if at.is_empty() {
        name.to_owned()
    } else {
        format!("{at}.{name}")
    }
}

/// The values of the record `value`, which has `names` and no other key, in their order.
fn entries<'a>(value: &'a Json, at: &str, names: &[&str]) -> Result<Vec<&'a Json>, NotRead> {
    let Some(record) = value.as_record() else {
        return fault(at, "no record");
    };
    if let Some(name) = names.iter().find(|name| value.get(name).is_none()) {
        return fault(at, &format!("it has no {name}"));
    }
    if let Some(name) = record.keys().find(|key| !names.contains(&key.as_str())) {
        return fault(at, &format!("it has {name}, which is no field"));
    }
    if let Some((name, _)) = names
        .iter()
        .zip(record.keys())
        .find(|(name, key)| name != key)
    {
        return fault(at, &format!("{name} stands out of its order"));
    }
    Ok(record.values().collect())
}

fn whole(value: &Json, at: &str) -> Result<i64, NotRead> {
    match value {
        Json::Whole(number) => Ok(*number),
        Json::Number(number) if *number == (*number as i64) as f64 => Ok(*number as i64),
        _ => fault(at, "no whole number"),
    }
}

/// Whether `text` is small hexadecimal digits and no other letter.
fn is_hex(text: &str) -> bool {
    text.bytes()
        .all(|letter| matches!(letter, b'0'..=b'9' | b'a'..=b'f'))
}

fn check_record(value: &Json, form: &Form, at: &str) -> Result<(), NotRead> {
    let names: Vec<&str> = form.fields.iter().map(|field| field.name).collect();
    let values = entries(value, at, &names)?;
    for (field, value) in form.fields.iter().zip(values) {
        check_written(value, field.written, &under(at, field.name))?;
    }
    Ok(())
}

/// The entries of the list `value`.
fn list<'a>(value: &'a Json, at: &str) -> Result<&'a [Json], NotRead> {
    value.as_list().map_or_else(|| fault(at, "no list"), Ok)
}

/// A list of `count` entries, each written as `one`.
fn check_numbers(value: &Json, one: Written, count: usize, at: &str) -> Result<(), NotRead> {
    let entries = list(value, at)?;
    if entries.len() != count {
        return fault(at, &format!("not {count} numbers"));
    }
    check_each(entries, one, at)
}

fn check_each(entries: &[Json], one: Written, at: &str) -> Result<(), NotRead> {
    for (number, entry) in entries.iter().enumerate() {
        check_written(entry, one, &format!("{at}[{number}]"))?;
    }
    Ok(())
}

fn check_written(value: &Json, written: Written, at: &str) -> Result<(), NotRead> {
    match written {
        Written::YesNo if value.as_bool().is_some() => Ok(()),
        Written::YesNo => fault(at, "neither true nor false"),
        Written::Whole => whole(value, at).map(|_| ()),
        Written::Bits if value.as_str().is_some_and(is_hex) && from_bits(value).is_some() => Ok(()),
        Written::Bits => fault(at, "no bits of a number"),
        Written::Text if value.as_str().is_some() => Ok(()),
        Written::Named(_) if value.as_str().is_some_and(|name| !name.is_empty()) => Ok(()),
        Written::Text | Written::Named(_) => fault(at, "no text"),
        Written::Place => check_numbers(value, Written::Bits, 2, at),
        Written::Tile => check_numbers(value, Written::Whole, 2, at),
        Written::Area => check_numbers(value, Written::Bits, 4, at),
        Written::Tiles => check_numbers(value, Written::Whole, 4, at),
        Written::Disc => check_numbers(value, Written::Bits, 3, at),
        Written::Street => {
            check_numbers(value, Written::Whole, 3, at)?;
            match whole(&list(value, at)?[2], at)? {
                0 | 1 => Ok(()),
                _ => fault(at, "a street runs up (1) or across (0)"),
            }
        }
        Written::Bytes
            if value
                .as_str()
                .is_some_and(|text| text.len() % 2 == 0 && is_hex(text)) =>
        {
            Ok(())
        }
        Written::Bytes => fault(at, "not two digits for each byte"),
        Written::Maybe(_) if *value == Json::Null => Ok(()),
        Written::Maybe(one) => check_written(value, *one, at),
        Written::List(one) => check_each(list(value, at)?, *one, at),
        Written::Pairs(first, second) => {
            for (number, pair) in list(value, at)?.iter().enumerate() {
                let at = format!("{at}[{number}]");
                let [one, other] = list(pair, &at)? else {
                    return fault(&at, "no pair");
                };
                check_written(one, *first, &format!("{at}[0]"))?;
                check_written(other, *second, &format!("{at}[1]"))?;
            }
            Ok(())
        }
        Written::Of(form) => check_record(value, form, at),
    }
}

/// A number with a point as its bits.
pub fn bits(number: f64) -> Json {
    Json::Text(format!("{:016x}", number.to_bits()))
}

/// The number whose bits `written` holds.
pub fn from_bits(written: &Json) -> Option<f64> {
    let text = written.as_str().filter(|text| text.len() == 16)?;
    u64::from_str_radix(text, 16).ok().map(f64::from_bits)
}

#[cfg(test)]
mod tests;
