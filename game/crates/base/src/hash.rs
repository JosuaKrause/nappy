//! Godot's `hash()`, which turns a name into a seed all over the old game.
//!
//! Every answer lies from 0 to 4,294,967,295 and is given as the `i64` a script reads.

use crate::{Cell, Vec2};

/// One value inside a list that is hashed as a whole, as `hash([roll, "stone"])`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Hashed<'a> {
    Whole(i64),
    Float(f64),
    Text(&'a str),
    Cell(Cell),
    Vec2(Vec2),
}

/// `hash("...")`, over the text's characters and not its bytes.
pub fn hash_text(text: &str) -> i64 {
    todo!()
}

/// `hash(7)`.
pub fn hash_whole(value: i64) -> i64 {
    todo!()
}

/// `hash(0.1)`; the two zeros are one.
pub fn hash_float(value: f64) -> i64 {
    todo!()
}

/// `hash(Vector2i(3, -9))`.
pub fn hash_cell(cell: Cell) -> i64 {
    todo!()
}

/// `hash(Vector2(1.5, -2.25))`.
pub fn hash_vec2(place: Vec2) -> i64 {
    todo!()
}

/// `hash([...])`: the values' own hashes, one after another.
pub fn hash_list(values: &[Hashed]) -> i64 {
    todo!()
}
