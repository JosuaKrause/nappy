//! Godot's `hash()`, which turns a name into a seed all over the old game.
//!
//! Every answer lies from 0 to 4,294,967,295 and is given as the `i64` a script reads.
//!
//! Follows the engine's `core/templates/hashfuncs.h`; its notice stands in the crate's `LICENSE-godot.txt`.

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
    i64::from(text_32(text))
}

/// `hash(7)`.
pub fn hash_whole(value: i64) -> i64 {
    i64::from(whole_32(value))
}

/// `hash(0.1)`; the two zeros are one.
pub fn hash_float(value: f64) -> i64 {
    i64::from(float_32(value))
}

/// `hash(Vector2i(3, -9))`.
pub fn hash_cell(cell: Cell) -> i64 {
    i64::from(cell_32(cell))
}

/// `hash(Vector2(1.5, -2.25))`.
pub fn hash_vec2(place: Vec2) -> i64 {
    i64::from(vec2_32(place))
}

/// `hash([...])`: the values' own hashes, one after another.
pub fn hash_list(values: &[Hashed]) -> i64 {
    let mut hash = mixed(LIST, SEED);
    for value in values {
        let own = match *value {
            Hashed::Whole(value) => whole_32(value),
            Hashed::Float(value) => float_32(value),
            Hashed::Text(text) => text_32(text),
            Hashed::Cell(cell) => cell_32(cell),
            Hashed::Vec2(place) => vec2_32(place),
        };
        hash = mixed(own, hash);
    }
    i64::from(finished(hash))
}

/// What every hash of numbers begins with: the engine's `HASH_MURMUR3_SEED`.
const SEED: u32 = 0x07F0_7C65;
/// The number the engine has for the type of an array, which begins a list's hash.
const LIST: u32 = 28;

/// Bernstein's hash over the characters: times 33, plus the next.
fn text_32(text: &str) -> u32 {
    text.chars().fold(5381, |hash: u32, letter| {
        hash.wrapping_mul(33).wrapping_add(u32::from(letter))
    })
}

/// The engine's `hash_one_uint64()`, Thomas Wang's.
fn whole_32(value: i64) -> u32 {
    let mut v = value as u64;
    v = (!v).wrapping_add(v << 18);
    v ^= v >> 31;
    v = v.wrapping_mul(21);
    v ^= v >> 11;
    v = v.wrapping_add(v << 6);
    v ^= v >> 22;
    v as u32
}

fn float_32(value: f64) -> u32 {
    let bits = if value == 0.0 {
        0
    } else if value.is_nan() {
        f64::NAN.to_bits()
    } else {
        value.to_bits()
    };
    mixed((bits >> 32) as u32, mixed(bits as u32, SEED))
}

fn cell_32(cell: Cell) -> u32 {
    finished(mixed(cell.y as u32, mixed(cell.x as u32, SEED)))
}

fn vec2_32(place: Vec2) -> u32 {
    let bits = |part: f32| {
        if part == 0.0 {
            0
        } else if part.is_nan() {
            f32::NAN.to_bits()
        } else {
            part.to_bits()
        }
    };
    finished(mixed(bits(place.y), mixed(bits(place.x), SEED)))
}

/// One round of MurmurHash3: `value` worked into `hash`.
fn mixed(value: u32, hash: u32) -> u32 {
    let value = value
        .wrapping_mul(0xCC9E_2D51)
        .rotate_left(15)
        .wrapping_mul(0x1B87_3593);
    (hash ^ value)
        .rotate_left(13)
        .wrapping_mul(5)
        .wrapping_add(0xE654_6B64)
}

/// MurmurHash3's last turn, with the engine's own first factor.
fn finished(mut hash: u32) -> u32 {
    hash ^= hash >> 16;
    hash = hash.wrapping_mul(0x85EB_CA6B);
    hash ^= hash >> 13;
    hash = hash.wrapping_mul(0xC2B2_AE35);
    hash ^ (hash >> 16)
}

#[cfg(test)]
mod tests;
