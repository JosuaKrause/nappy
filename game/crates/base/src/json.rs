//! A small reader and writer of JSON, for the saves, the sheets' tables and the recipes.

use crate::OrderedMap;

/// One value of a JSON text.
#[derive(Clone, Debug, PartialEq)]
pub enum Json {
    Null,
    Bool(bool),
    /// Every number that is read, a whole one too: the engine reads them all as floats.
    Number(f64),
    /// A whole number to be written without a point. [`Json::parse`] never gives one.
    Whole(i64),
    Text(String),
    List(Vec<Json>),
    /// The keys in the order they stand in the text.
    Record(OrderedMap<String, Json>),
}

/// Why a text is no JSON: the line it stops at, from 0, and what is wrong there.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct JsonFault {
    pub line: usize,
    pub what: String,
}

impl Json {
    /// Reads `text`. **It never stops the program**, whatever it is handed: a save comes from outside.
    pub fn parse(text: &str) -> Result<Self, JsonFault> {
        todo!()
    }

    /// The text of it as `JSON.stringify(value, indent, sort_keys)` writes it, byte for byte, since a save the old
    /// game wrote and one this writes have to be the same file. With `indent` empty it is one line with no spaces.
    pub fn write(&self, indent: &str, sort_keys: bool) -> String {
        todo!()
    }

    /// What stands under `key`, or `None` where it has none or this is no record.
    pub fn get(&self, key: &str) -> Option<&Json> {
        todo!()
    }

    /// The number it is, of either kind.
    pub fn as_f64(&self) -> Option<f64> {
        todo!()
    }

    /// The number it is, cut toward zero: `int(value)`.
    pub fn as_i64(&self) -> Option<i64> {
        todo!()
    }

    pub fn as_bool(&self) -> Option<bool> {
        match self {
            Self::Bool(value) => Some(*value),
            _ => None,
        }
    }

    pub fn as_str(&self) -> Option<&str> {
        match self {
            Self::Text(text) => Some(text),
            _ => None,
        }
    }

    pub fn as_list(&self) -> Option<&[Json]> {
        match self {
            Self::List(values) => Some(values),
            _ => None,
        }
    }

    pub fn as_record(&self) -> Option<&OrderedMap<String, Json>> {
        match self {
            Self::Record(entries) => Some(entries),
            _ => None,
        }
    }
}
