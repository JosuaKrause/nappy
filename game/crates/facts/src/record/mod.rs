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

/// The number of the file's form, one for every form below. It goes up when a form changes of which a file has landed in
/// `main`, so that a reader of such a file is told at its head that it is of another form. Before that there is no such
/// file to tell apart, so a form changes under the number it has, however much it grows. Which files of a dawn are the
/// current ones, `files.list` of the small set and `dawn/large.sha256` of the large one say.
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
    /// Bytes: the text of two hexadecimal digits each, small letters, in order. For a tile's type, the number is
    /// `TileType`'s.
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
    let file = Json::parse(text).map_err(|fault| not_read("", &fault.what))?;
    let entries = file
        .as_record()
        .ok_or_else(|| not_read("", "not a record"))?;
    if let Some(key) = entries
        .keys()
        .find(|key| !["form", "result", "seed", "day", "value"].contains(&key.as_str()))
    {
        return Err(not_read(key, "no part of a file"));
    }
    let number = |key: &str| {
        file.get(key)
            .filter(|found| is_whole(found))
            .and_then(Json::as_i64)
            .ok_or_else(|| not_read(key, "no whole number"))
    };
    if number("form")? != FORM_NUMBER {
        return Err(not_read("form", "another form of file"));
    }
    if file.get("result").and_then(Json::as_str) != Some(result) {
        return Err(not_read("result", "another result"));
    }
    let head = FileHead {
        result: result.to_owned(),
        seed: number("seed")?,
        day: number("day")?,
    };
    let value = file
        .get("value")
        .ok_or_else(|| not_read("value", "missing"))?;
    check(value, form)?;
    Ok((head, value.clone()))
}

/// Writes a whole file, to the letter as the old game's recorder does.
pub fn write_file<R: Recorded>(value: &R, head: &FileHead) -> String {
    record([
        ("form", Json::Whole(FORM_NUMBER)),
        ("result", Json::Text(head.result.clone())),
        ("seed", Json::Whole(head.seed)),
        ("day", Json::Whole(head.day)),
        ("value", value.to_json()),
    ])
    .write("", false)
}

/// Whether `value` has the fields of `form` and no other, each written as it says.
pub fn check(value: &Json, form: &Form) -> Result<(), NotRead> {
    check_record(value, form, "value")
}

fn not_read(at: &str, why: &str) -> NotRead {
    NotRead {
        at: at.to_owned(),
        why: why.to_owned(),
    }
}

/// A hexadecimal digit as the files write one.
fn is_small_hex(byte: u8) -> bool {
    matches!(byte, b'0'..=b'9' | b'a'..=b'f')
}

/// A number with no fraction.
fn is_whole(value: &Json) -> bool {
    match value {
        Json::Whole(_) => true,
        Json::Number(number) => number.fract() == 0.0,
        Json::Null | Json::Bool(_) | Json::Text(_) | Json::List(_) | Json::Record(_) => false,
    }
}

fn check_record(value: &Json, form: &Form, at: &str) -> Result<(), NotRead> {
    let entries = value
        .as_record()
        .ok_or_else(|| not_read(at, "not a record"))?;
    for field in form.fields {
        let found = value
            .get(field.name)
            .ok_or_else(|| not_read(&format!("{at}.{}", field.name), "missing"))?;
        check_written(found, field.written, &format!("{at}.{}", field.name))?;
    }
    match entries
        .keys()
        .find(|key| form.fields.iter().all(|field| field.name != key.as_str()))
    {
        Some(key) => Err(not_read(&format!("{at}.{key}"), "no field of the form")),
        None => Ok(()),
    }
}

fn check_written(value: &Json, written: Written, at: &str) -> Result<(), NotRead> {
    let is = |fits: bool, why: &str| {
        if fits { Ok(()) } else { Err(not_read(at, why)) }
    };
    // A list of exactly `length`, each as `each` says.
    let tuple = |length: usize, each: Written| match value.as_list() {
        Some(values) if values.len() == length => values
            .iter()
            .enumerate()
            .try_for_each(|(nth, value)| check_written(value, each, &format!("{at}[{nth}]"))),
        _ => Err(not_read(at, "not a list of that length")),
    };
    match written {
        Written::YesNo => is(value.as_bool().is_some(), "not true or false"),
        Written::Whole => is(is_whole(value), "not a whole number"),
        Written::Bits => is(
            value
                .as_str()
                .is_some_and(|text| text.len() == 16 && text.bytes().all(is_small_hex)),
            "not the bits of a number",
        ),
        Written::Text | Written::Named(_) => is(value.as_str().is_some(), "not a text"),
        Written::Place => tuple(2, Written::Bits),
        Written::Tile => tuple(2, Written::Whole),
        Written::Area => tuple(4, Written::Bits),
        Written::Tiles => tuple(4, Written::Whole),
        Written::Disc => tuple(3, Written::Bits),
        Written::Street => {
            tuple(3, Written::Whole)?;
            let axis = value.as_list().and_then(|values| values[2].as_i64());
            is(
                matches!(axis, Some(0 | 1)),
                "neither 0 nor 1 for the way it runs",
            )
        }
        Written::Bytes => is(
            value
                .as_str()
                .is_some_and(|text| text.len() % 2 == 0 && text.bytes().all(is_small_hex)),
            "not bytes",
        ),
        Written::Maybe(one) => match value {
            Json::Null => Ok(()),
            _ => check_written(value, *one, at),
        },
        Written::List(one) => match value.as_list() {
            Some(values) => values
                .iter()
                .enumerate()
                .try_for_each(|(nth, value)| check_written(value, *one, &format!("{at}[{nth}]"))),
            None => Err(not_read(at, "not a list")),
        },
        Written::Pairs(key, under) => match value.as_list() {
            Some(pairs) => pairs.iter().enumerate().try_for_each(|(nth, pair)| {
                let at = format!("{at}[{nth}]");
                match pair.as_list() {
                    Some([one, other]) => {
                        check_written(one, *key, &format!("{at}[0]"))?;
                        check_written(other, *under, &format!("{at}[1]"))
                    }
                    _ => Err(not_read(&at, "not a pair")),
                }
            }),
            None => Err(not_read(at, "not a list")),
        },
        Written::Of(form) => check_record(value, form, at),
    }
}

// ------------------------------------------------------------------ the pieces a save is read and written with

/// A record with `entries` in their order.
pub(crate) fn record<const N: usize>(entries: [(&str, Json); N]) -> Json {
    Json::Record(
        entries
            .into_iter()
            .map(|(key, value)| (key.to_owned(), value))
            .collect(),
    )
}

/// Adds the entries of the record `from` to `into`, as `Dictionary.merge()` does: a key that is there keeps what it
/// holds.
pub(crate) fn merge(into: &mut OrderedMap<String, Json>, from: Json) {
    if let Json::Record(entries) = from {
        for (key, value) in entries.iter() {
            into.get_or_insert_with(key.clone(), || value.clone());
        }
    }
}

/// `int(value)` of a saved number, or of a yes-or-no; none for anything else or for nothing.
pub(crate) fn whole(value: Option<&Json>) -> Option<i64> {
    match value? {
        Json::Bool(yes) => Some(i64::from(*yes)),
        other => other.as_i64(),
    }
}

/// `float(value)` the same way.
pub(crate) fn number(value: Option<&Json>) -> Option<f64> {
    match value? {
        Json::Bool(yes) => Some(f64::from(u8::from(*yes))),
        other => other.as_f64(),
    }
}

/// `bool(value)` of a saved yes-or-no or number.
pub(crate) fn truth(value: Option<&Json>) -> Option<bool> {
    match value? {
        Json::Bool(yes) => Some(*yes),
        other => other.as_f64().map(|number| number != 0.0),
    }
}

/// The values of a saved list, none for anything else.
pub(crate) fn list(value: Option<&Json>) -> &[Json] {
    value.and_then(Json::as_list).unwrap_or(&[])
}

pub(crate) fn texts(values: &[String]) -> Json {
    Json::List(values.iter().cloned().map(Json::Text).collect())
}

pub(crate) fn texts_of(value: Option<&Json>) -> Vec<String> {
    list(value)
        .iter()
        .filter_map(|text| text.as_str().map(str::to_owned))
        .collect()
}

pub(crate) fn wholes(values: &[i64]) -> Json {
    Json::List(values.iter().copied().map(Json::Whole).collect())
}

pub(crate) fn wholes_of(value: Option<&Json>) -> Vec<i64> {
    list(value)
        .iter()
        .filter_map(|value| whole(Some(value)))
        .collect()
}

/// A tile as the save writes it, `{"x", "y"}`.
pub(crate) fn cell_record(tile: Cell) -> Json {
    record([
        ("x", Json::Whole(i64::from(tile.x))),
        ("y", Json::Whole(i64::from(tile.y))),
    ])
}

/// The tile a record with `x` and `y` names.
pub(crate) fn cell_of(value: &Json) -> Option<Cell> {
    Some(Cell {
        x: whole(value.get("x"))? as i32,
        y: whole(value.get("y"))? as i32,
    })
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
