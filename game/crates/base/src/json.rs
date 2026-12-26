//! A small reader and writer of JSON, for the saves, the sheets' tables and the recipes.
//!
//! Follows the engine's `core/io/json.cpp`; its notice stands in the crate's `LICENSE-godot.txt`.

use crate::{OrderedMap, angles, words};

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
        let mut reader = Reader {
            // The engine's texts end in a zero, and it finds the end by it.
            letters: text.chars().chain(['\0']).collect(),
            at: 0,
            line: 0,
        };
        reader.whole_text().map_err(|what| JsonFault {
            line: reader.line,
            what,
        })
    }

    /// The text of it as `JSON.stringify(value, indent, sort_keys)` writes it, byte for byte, since a save the old
    /// game wrote and one this writes have to be the same file. With `indent` empty it is one line with no spaces.
    pub fn write(&self, indent: &str, sort_keys: bool) -> String {
        let mut text = String::new();
        self.write_at(&mut text, indent, 0, sort_keys);
        text
    }

    /// What stands under `key`, or `None` where it has none or this is no record.
    pub fn get(&self, key: &str) -> Option<&Json> {
        self.as_record()?.get(&key.to_owned())
    }

    /// The number it is, of either kind.
    pub fn as_f64(&self) -> Option<f64> {
        match self {
            Self::Number(value) => Some(*value),
            Self::Whole(value) => Some(*value as f64),
            _ => None,
        }
    }

    /// The number it is, cut toward zero: `int(value)`.
    pub fn as_i64(&self) -> Option<i64> {
        match self {
            Self::Number(value) => Some(*value as i64),
            Self::Whole(value) => Some(*value),
            _ => None,
        }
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

/// How deep lists and records may stand in each other: the engine's `Variant::MAX_RECURSION_DEPTH`.
const DEEPEST: usize = 1024;

impl Json {
    fn write_at(&self, text: &mut String, indent: &str, depth: usize, sort_keys: bool) {
        if depth > DEEPEST {
            text.push_str("...");
            return;
        }
        let line_end = if indent.is_empty() { "" } else { "\n" };
        match self {
            Self::Null => text.push_str("null"),
            Self::Bool(value) => text.push_str(if *value { "true" } else { "false" }),
            Self::Whole(value) => text.push_str(&value.to_string()),
            Self::Number(value) => text.push_str(&written_number(*value)),
            Self::Text(value) => write_text(text, value),
            Self::List(values) if values.is_empty() => text.push_str("[]"),
            Self::Record(entries) if entries.is_empty() => text.push_str("{}"),
            Self::List(values) => {
                text.push('[');
                for (nth, value) in values.iter().enumerate() {
                    text.push_str(if nth == 0 { "" } else { "," });
                    text.push_str(line_end);
                    text.push_str(&indent.repeat(depth + 1));
                    value.write_at(text, indent, depth + 1, sort_keys);
                }
                text.push_str(line_end);
                text.push_str(&indent.repeat(depth));
                text.push(']');
            }
            Self::Record(entries) => {
                let mut entries: Vec<_> = entries.iter().collect();
                if sort_keys {
                    entries.sort_by_key(|(key, _)| *key);
                }
                text.push('{');
                for (nth, (key, value)) in entries.into_iter().enumerate() {
                    text.push_str(if nth == 0 { "" } else { "," });
                    text.push_str(line_end);
                    text.push_str(&indent.repeat(depth + 1));
                    write_text(text, key);
                    text.push_str(if indent.is_empty() { ":" } else { ": " });
                    value.write_at(text, indent, depth + 1, sort_keys);
                }
                text.push_str(line_end);
                text.push_str(&indent.repeat(depth));
                text.push('}');
            }
        }
    }
}

/// A float with 14 digits after its first one that is not 0, fewer where they end in zeros. JSON has no endless number
/// and none that is none: the engine writes one too great to hold, and `null`.
fn written_number(value: f64) -> String {
    if value.is_nan() {
        "null".into()
    } else if value.is_infinite() {
        if value > 0.0 { "1e99999" } else { "-1e99999" }.into()
    } else if value == 0.0 {
        "0.0".into()
    } else {
        let before_the_point = angles::log10(value.abs()).floor() as i32;
        words::digits(value, (14 - before_the_point).max(1))
    }
}

fn write_text(text: &mut String, value: &str) {
    text.push('"');
    for letter in value.chars() {
        match letter {
            '\\' => text.push_str("\\\\"),
            '\u{8}' => text.push_str("\\b"),
            '\u{c}' => text.push_str("\\f"),
            '\n' => text.push_str("\\n"),
            '\r' => text.push_str("\\r"),
            '\t' => text.push_str("\\t"),
            '\u{b}' => text.push_str("\\v"),
            '"' => text.push_str("\\\""),
            _ => text.push(letter),
        }
    }
    text.push('"');
}

/// One piece of a JSON text.
enum Token {
    /// One of `{ } [ ] : ,`.
    Mark(char),
    Word(String),
    Text(String),
    Number(f64),
    End,
}

impl Token {
    /// What the engine calls it when it stands where a value has to.
    fn name(&self) -> String {
        match self {
            Self::Mark(mark) => format!("'{mark}'"),
            Self::Word(_) => "identifier".into(),
            Self::Text(_) => "string".into(),
            Self::Number(_) => "number".into(),
            Self::End => "EOF".into(),
        }
    }
}

/// The engine's reader, letter for letter: it lets some texts pass that are no JSON (a comma behind the last entry, a
/// line's end inside a text), and a save it read is read here too.
struct Reader {
    letters: Vec<char>,
    at: usize,
    line: usize,
}

impl Reader {
    /// The letter `ahead` of where it stands, and the zero at the end for every place past it.
    fn letter(&self, ahead: usize) -> char {
        self.letters.get(self.at + ahead).copied().unwrap_or('\0')
    }

    /// Whether every letter is read. The zero behind them does not count.
    fn is_done(&self) -> bool {
        self.at + 1 >= self.letters.len()
    }

    fn whole_text(&mut self) -> Result<Json, String> {
        if self.is_done() {
            return Err("Unknown error getting token".into());
        }
        let first = self.token()?;
        let value = self.value(first, 0)?;
        if !self.is_done() && !matches!(self.token(), Ok(Token::End)) {
            return Err("Expected 'EOF'".into());
        }
        Ok(value)
    }

    fn token(&mut self) -> Result<Token, String> {
        loop {
            let letter = self.letter(0);
            match letter {
                '\0' => return Ok(Token::End),
                '\n' => {
                    self.line += 1;
                    self.at += 1;
                }
                '{' | '}' | '[' | ']' | ':' | ',' => {
                    self.at += 1;
                    return Ok(Token::Mark(letter));
                }
                '"' => {
                    self.at += 1;
                    return self.text().map(Token::Text);
                }
                '\u{1}'..=' ' => self.at += 1,
                '-' | '0'..='9' => {
                    let (number, letters) = float_at(&self.letters[self.at..]);
                    self.at += letters;
                    return Ok(Token::Number(number));
                }
                'a'..='z' | 'A'..='Z' => {
                    let start = self.at;
                    while self.letter(0).is_ascii_alphabetic() {
                        self.at += 1;
                    }
                    return Ok(Token::Word(self.letters[start..self.at].iter().collect()));
                }
                _ => return Err("Unexpected character".into()),
            }
        }
    }

    /// The text whose opening mark is read.
    fn text(&mut self) -> Result<String, String> {
        let mut text = String::new();
        loop {
            let letter = self.letter(0);
            self.at += 1;
            match letter {
                '\0' => return Err("Unterminated string".into()),
                '"' => return Ok(text),
                '\\' => text.push(self.escaped()?),
                '\n' => {
                    self.line += 1;
                    text.push('\n');
                }
                _ => text.push(letter),
            }
        }
    }

    /// The letter a `\` stands before.
    fn escaped(&mut self) -> Result<char, String> {
        let letter = self.letter(0);
        self.at += 1;
        Ok(match letter {
            '\0' => return Err("Unterminated string".into()),
            'b' => '\u{8}',
            't' => '\t',
            'n' => '\n',
            'f' => '\u{c}',
            'r' => '\r',
            '"' | '\\' | '/' => letter,
            'u' => {
                let unpaired = |which: &str| {
                    format!("Invalid UTF-16 sequence in string, unpaired {which} surrogate")
                };
                let code = self.four_hex_digits()?;
                let code = match code {
                    0xD800..=0xDBFF => {
                        if (self.letter(0), self.letter(1)) != ('\\', 'u') {
                            return Err(unpaired("lead"));
                        }
                        self.at += 2;
                        let trail = self.four_hex_digits()?;
                        if !(0xDC00..=0xDFFF).contains(&trail) {
                            return Err(unpaired("lead"));
                        }
                        0x1_0000 + ((code - 0xD800) << 10) + (trail - 0xDC00)
                    }
                    0xDC00..=0xDFFF => return Err(unpaired("trail")),
                    _ => code,
                };
                // The engine keeps no character zero in a text: it stands as the replacement character, as a number
                // that is none does.
                char::from_u32(code)
                    .filter(|letter| *letter != '\0')
                    .unwrap_or(char::REPLACEMENT_CHARACTER)
            }
            _ => return Err("Invalid escape sequence".into()),
        })
    }

    fn four_hex_digits(&mut self) -> Result<u32, String> {
        let mut code = 0;
        for _ in 0..4 {
            let letter = self.letter(0);
            if letter == '\0' {
                return Err("Unterminated string".into());
            }
            let digit = letter
                .to_digit(16)
                .ok_or("Malformed hex constant in string")?;
            code = code * 16 + digit;
            self.at += 1;
        }
        Ok(code)
    }

    fn value(&mut self, token: Token, depth: usize) -> Result<Json, String> {
        if depth > DEEPEST {
            return Err("JSON structure is too deep".into());
        }
        match token {
            Token::Mark('{') => self.record(depth + 1),
            Token::Mark('[') => self.list(depth + 1),
            Token::Word(word) => match word.as_str() {
                "true" => Ok(Json::Bool(true)),
                "false" => Ok(Json::Bool(false)),
                "null" => Ok(Json::Null),
                _ => Err(format!("Expected 'true', 'false', or 'null', got '{word}'")),
            },
            Token::Number(value) => Ok(Json::Number(value)),
            Token::Text(value) => Ok(Json::Text(value)),
            Token::Mark(_) | Token::End => Err(format!("Expected value, got '{}'", token.name())),
        }
    }

    fn list(&mut self, depth: usize) -> Result<Json, String> {
        let mut values = Vec::new();
        let mut needs_comma = false;
        while !self.is_done() {
            let token = self.token()?;
            if matches!(token, Token::Mark(']')) {
                return Ok(Json::List(values));
            }
            if needs_comma {
                if !matches!(token, Token::Mark(',')) {
                    return Err("Expected ','".into());
                }
                needs_comma = false;
                continue;
            }
            values.push(self.value(token, depth)?);
            needs_comma = true;
        }
        Err("Expected ']'".into())
    }

    fn record(&mut self, depth: usize) -> Result<Json, String> {
        let mut entries = OrderedMap::new();
        let mut needs_comma = false;
        while !self.is_done() {
            let token = self.token()?;
            if matches!(token, Token::Mark('}')) {
                return Ok(Json::Record(entries));
            }
            if needs_comma {
                if !matches!(token, Token::Mark(',')) {
                    return Err("Expected '}' or ','".into());
                }
                needs_comma = false;
                continue;
            }
            let Token::Text(key) = token else {
                return Err("Expected key".into());
            };
            if !matches!(self.token()?, Token::Mark(':')) {
                return Err("Expected ':'".into());
            }
            if self.is_done() {
                break;
            }
            let token = self.token()?;
            let value = self.value(token, depth)?;
            entries.insert(key, value);
            needs_comma = true;
        }
        Err("Expected '}'".into())
    }
}

/// The number at the front of `text`, as the engine reads one out of any text.
pub(crate) fn float_in(text: &str) -> f64 {
    float_at(&text.chars().collect::<Vec<_>>()).0
}

/// Ten to the power of 1, 2, 4 and so on, of which every power up to 511 is multiplied together.
const POWERS_OF_TEN: [f64; 9] = [
    10.0, 100.0, 1.0e4, 1.0e8, 1.0e16, 1.0e32, 1.0e64, 1.0e128, 1.0e256,
];

/// The number at the front of `letters` and how many letters it takes: the engine's `built_in_strtod()`.
///
/// **It is not the nearest float to what is written**, as Rust's own reading is: the first 18 digits are gathered in two
/// halves and then multiplied or divided by a power of ten, so the last digit can come out one off. A place read from a
/// save has to come out as the old game reads it.
fn float_at(letters: &[char]) -> (f64, usize) {
    let letter = |at: usize| letters.get(at).copied().unwrap_or('\0');
    let is_negative = letter(0) == '-';
    let start = usize::from(is_negative || letter(0) == '+');
    let signed = |value: f64| if is_negative { -value } else { value };

    let mut end = start;
    let mut point = None;
    let mut digits = Vec::new();
    loop {
        match letter(end) {
            '.' if point.is_none() => point = Some(digits.len()),
            digit @ '0'..='9' => digits.push(f64::from(u32::from(digit) - u32::from('0'))),
            _ => break,
        }
        end += 1;
    }
    if digits.is_empty() {
        return (signed(0.0), 0);
    }
    let before_the_point = point.unwrap_or(digits.len());
    digits.truncate(18);
    let gathered = |digits: &[f64]| digits.iter().fold(0.0, |sum, digit| sum * 10.0 + digit);
    let (front, back) = digits.split_at(digits.len().saturating_sub(9));
    let mut value = 1.0e9 * gathered(front) + gathered(back);

    let mut exponent = 0_i32;
    if matches!(letter(end), 'e' | 'E') {
        let is_below = letter(end + 1) == '-';
        let mut at = end + 1 + usize::from(matches!(letter(end + 1), '-' | '+'));
        // Without a digit behind it the letter is no exponent, and the power of the digits after the point is left out
        // too: the engine goes on from "1.5e" with 15.
        if !letter(at).is_ascii_digit() {
            return (signed(value), end);
        }
        while let Some(digit) = letter(at).to_digit(10) {
            exponent = exponent.saturating_mul(10).saturating_add(digit as i32);
            at += 1;
        }
        end = at;
        if is_below {
            exponent = -exponent;
        }
    }
    exponent = exponent.saturating_add(before_the_point as i32 - digits.len() as i32);

    let left = exponent.unsigned_abs().min(511);
    let mut power = 1.0;
    for (bit, factor) in POWERS_OF_TEN.iter().enumerate() {
        if left & (1 << bit) != 0 {
            power *= factor;
        }
    }
    if exponent < 0 {
        value /= power;
    } else {
        value *= power;
    }
    (signed(value), end)
}

#[cfg(test)]
mod tests;
