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
    todo!()
}

/// Writes a whole file, to the letter as the old game's recorder does.
pub fn write_file<R: Recorded>(value: &R, head: &FileHead) -> String {
    todo!()
}

/// Whether `value` has the fields of `form` and no other, each written as it says.
pub fn check(value: &Json, form: &Form) -> Result<(), NotRead> {
    todo!()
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
mod tests {
    use super::*;

    #[test]
    fn a_number_comes_back_to_the_bit() {
        for number in [
            0.0,
            -0.0,
            0.1,
            1.0 / 3.0,
            f64::INFINITY,
            f64::MIN_POSITIVE,
            1e300,
        ] {
            assert_eq!(
                from_bits(&bits(number)).map(f64::to_bits),
                Some(number.to_bits())
            );
        }
        assert_eq!(bits(1.0), Json::Text("3ff0000000000000".into()));
        assert_eq!(from_bits(&Json::Text("3ff".into())), None);
    }

    /// Every form that is a result has a name of its own, and no form names a field twice.
    #[test]
    fn a_form_names_each_field_once() {
        fn look(form: &Form) {
            for (at, field) in form.fields.iter().enumerate() {
                assert!(
                    form.fields[..at]
                        .iter()
                        .all(|other| other.name != field.name),
                    "{}.{}",
                    form.name,
                    field.name
                );
                inside(field.written);
            }
        }
        fn inside(written: Written) {
            match written {
                Written::Of(form) => look(form),
                Written::Maybe(one) | Written::List(one) => inside(*one),
                Written::Pairs(one, other) => {
                    inside(*one);
                    inside(*other);
                }
                _ => {}
            }
        }
        for (at, form) in RESULTS.iter().enumerate() {
            assert!(
                RESULTS[..at].iter().all(|other| other.name != form.name),
                "{}",
                form.name
            );
            look(form);
        }
    }
}
