//! One step as it stands in memory, the same whether a game has just told it or a file was read.

use crate::groups::{GROUPS, bytes_before, place_of};
use crate::md5::Md5;
use ports::fingerprint::{Value, Width};

/// What is kept of a group.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kept {
    /// How many things there are and the sum over them.
    Fingerprint,
    /// Every quantity of every thing.
    Whole,
    /// A print for each question that was asked, of the answers alone.
    ByQuestion,
    /// This game does not say it.
    Unsaid,
}

#[derive(Clone, Debug)]
pub(crate) struct Filled {
    pub kept: Kept,
    /// How many things there are; questions, where `kept` is [`Kept::ByQuestion`].
    pub things: u32,
    /// Holds only where `kept` is [`Kept::Fingerprint`].
    pub print: [u8; 8],
    /// The things one after another, where `kept` is [`Kept::Whole`]; the prints, where it is [`Kept::ByQuestion`].
    pub bytes: Vec<u8>,
}

impl Filled {
    /// The group's fingerprint, reckoned where the group is whole.
    pub fn fingerprint(&self) -> [u8; 8] {
        if self.kept != Kept::Whole {
            return self.print;
        }
        let mut sum = Md5::default();
        sum.add(&self.things.to_le_bytes());
        sum.add(&self.bytes);
        let [a, b, c, d, e, f, g, h, ..] = sum.sum();
        [a, b, c, d, e, f, g, h]
    }
}

/// A step, its groups in the order of [`GROUPS`]. One is filled again and again, so that a long walk asks for no memory.
#[derive(Clone, Debug)]
pub struct Step {
    pub(crate) number: u32,
    pub(crate) groups: Vec<Filled>,
}

impl Default for Step {
    fn default() -> Self {
        let empty = Filled {
            kept: Kept::Unsaid,
            things: 0,
            print: [0; 8],
            bytes: Vec::new(),
        };
        Self {
            number: 0,
            groups: vec![empty; GROUPS.len()],
        }
    }
}

impl Step {
    pub fn number(&self) -> u32 {
        self.number
    }

    pub fn kept(&self, group: &str) -> Kept {
        self.groups[place_of(group)].kept
    }

    pub fn things(&self, group: &str) -> usize {
        self.groups[place_of(group)].things as usize
    }

    /// Everything a thing says, `None` where the group is not whole or has no such thing.
    pub fn thing(&self, group: &str, thing: usize) -> Option<Vec<Value>> {
        self.thing_of(place_of(group), thing)
    }

    pub(crate) fn thing_of(&self, group: usize, thing: usize) -> Option<Vec<Value>> {
        let filled = &self.groups[group];
        if filled.kept != Kept::Whole || thing >= filled.things as usize {
            return None;
        }
        Some(thing_of(group, filled, thing))
    }
}

/// Everything a thing of a whole group says.
pub(crate) fn thing_of(group: usize, filled: &Filled, thing: usize) -> Vec<Value> {
    let bytes = bytes_of(group, &filled.bytes, thing);
    (0..GROUPS[group].quantities.len())
        .map(|quantity| value_in(group, bytes, quantity))
        .collect()
}

/// The bytes of one thing of a group.
pub(crate) fn bytes_of(group: usize, bytes: &[u8], thing: usize) -> &[u8] {
    let long = GROUPS[group].bytes();
    &bytes[thing * long..(thing + 1) * long]
}

/// A quantity out of the bytes of its thing.
pub(crate) fn value_in(group: usize, thing: &[u8], quantity: usize) -> Value {
    let from = bytes_before(group, quantity);
    value_at(GROUPS[group].quantities[quantity].1, &thing[from..])
}

/// The value that stands first in `bytes`.
pub(crate) fn value_at(width: Width, bytes: &[u8]) -> Value {
    let four = || {
        *bytes
            .first_chunk::<4>()
            .expect("a thing holds all its quantities")
    };
    match width {
        Width::F32 => Value::F32(f32::from_le_bytes(four())),
        Width::I32 => Value::I32(i32::from_le_bytes(four())),
        Width::U32 => Value::U32(u32::from_le_bytes(four())),
        Width::Word => Value::Word(u32::from_le_bytes(four())),
        Width::U8 => Value::U8(bytes[0]),
        Width::F64 => {
            let eight = bytes
                .first_chunk::<8>()
                .expect("a thing holds all its quantities");
            Value::F64(f64::from_le_bytes(*eight))
        }
    }
}

/// Writes a value behind `bytes`, and says as what.
pub(crate) fn put(value: Value, bytes: &mut Vec<u8>) -> Width {
    match value {
        Value::F32(value) => {
            bytes.extend(value.to_le_bytes());
            Width::F32
        }
        Value::F64(value) => {
            bytes.extend(value.to_le_bytes());
            Width::F64
        }
        Value::I32(value) => {
            bytes.extend(value.to_le_bytes());
            Width::I32
        }
        Value::U32(value) => {
            bytes.extend(value.to_le_bytes());
            Width::U32
        }
        Value::Word(value) => {
            bytes.extend(value.to_le_bytes());
            Width::Word
        }
        Value::U8(value) => {
            bytes.push(value);
            Width::U8
        }
    }
}

/// The value as a number, for how far two are apart; a word is a name and has none.
pub(crate) fn as_number(value: Value) -> Option<f64> {
    match value {
        Value::F32(value) => Some(f64::from(value)),
        Value::F64(value) => Some(value),
        Value::I32(value) => Some(f64::from(value)),
        Value::U32(value) => Some(f64::from(value)),
        Value::U8(value) => Some(f64::from(value)),
        Value::Word(_) => None,
    }
}

/// The value's bits, so that two zeros differ and a number that is none is itself.
pub(crate) fn bits(value: Value) -> u64 {
    match value {
        Value::F32(value) => u64::from(value.to_bits()),
        Value::F64(value) => value.to_bits(),
        Value::I32(value) => u64::from(value.cast_unsigned()),
        Value::U32(value) | Value::Word(value) => u64::from(value),
        Value::U8(value) => u64::from(value),
    }
}

#[cfg(test)]
mod tests;
