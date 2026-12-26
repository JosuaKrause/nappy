//! How a command line's words are read as numbers, as the old game's text functions read them: `int()`, `float()`,
//! `is_valid_int()`, `is_valid_float()` and `uri_decode()`. A flag is typed by hand or written by a page, so each takes
//! any text and answers without stopping.
//!
//! Replaces the `String` functions `src/dev/dev_flags.gd` calls.

/// `int(text)`: the digits read in the order they stand, up to the first point, every other character skipped but a
/// minus before the first digit that is not 0, which turns the sign. Past what fits, the largest or the smallest.
pub(super) fn to_int(text: &str) -> i64 {
    let mut whole: i64 = 0;
    let mut sign: i64 = 1;
    for letter in text.chars().take_while(|&letter| letter != '.') {
        if let Some(digit) = letter.to_digit(10) {
            let Some(next) = whole
                .checked_mul(10)
                .and_then(|w| w.checked_add(i64::from(digit)))
            else {
                return if sign == 1 { i64::MAX } else { i64::MIN };
            };
            whole = next;
        } else if letter == '-' && whole == 0 {
            sign = -sign;
        }
    }
    whole.saturating_mul(sign)
}

/// `text.is_valid_int()`: an optional sign and at least one digit, nothing else.
pub(super) fn is_valid_int(text: &str) -> bool {
    let digits = text.strip_prefix(['+', '-']).unwrap_or(text);
    !digits.is_empty() && digits.chars().all(|letter| letter.is_ascii_digit())
}

/// `text.is_valid_float()`: a sign, digits with at most one point, and an exponent after `e`.
pub(super) fn is_valid_float(text: &str) -> bool {
    let rest = text.strip_prefix(['+', '-']).unwrap_or(text);
    let mut exponent_found = false;
    let mut period_found = false;
    let mut sign_found = false;
    let mut exponent_values_found = false;
    let mut numbers_found = false;
    for letter in rest.chars() {
        match letter {
            '0'..='9' => {
                if exponent_found {
                    exponent_values_found = true;
                } else {
                    numbers_found = true;
                }
            }
            'e' if numbers_found && !exponent_found => exponent_found = true,
            '.' if !period_found && !exponent_found => period_found = true,
            '+' | '-' if exponent_found && !exponent_values_found && !sign_found => {
                sign_found = true;
            }
            _ => return false,
        }
    }
    numbers_found
}

/// The powers of ten the engine scales by, one per bit of the exponent.
const POWERS_OF_TEN: [f64; 9] = [1e1, 1e2, 1e4, 1e8, 1e16, 1e32, 1e64, 1e128, 1e256];

/// The most digits of a number that are read; the rest only move the point.
const MOST_DIGITS: usize = 18;

/// `float(text)`: the number at the start of `text`, after any blanks, as the engine's own reader makes it (the first 18
/// digits of it, scaled by powers of ten), or `0.0` where there is none.
pub(super) fn to_float(text: &str) -> f64 {
    let mut letters = text.trim_start().chars().peekable();
    let negative = match letters.peek() {
        Some('-') => {
            letters.next();
            true
        }
        Some('+') => {
            letters.next();
            false
        }
        _ => false,
    };
    let mut digits: Vec<u32> = Vec::new();
    let mut point_at: Option<usize> = None;
    while let Some(&letter) = letters.peek() {
        if let Some(digit) = letter.to_digit(10) {
            digits.push(digit);
        } else if letter == '.' && point_at.is_none() {
            point_at = Some(digits.len());
        } else {
            break;
        }
        letters.next();
    }
    if digits.is_empty() {
        return 0.0;
    }
    let read = digits.len();
    let point = point_at.unwrap_or(read);
    let used = read.min(MOST_DIGITS);
    // What the digits that are used have to be scaled by: down for those behind the point, up for those left out.
    let mut exponent = point as i64 - used as i64;
    let split = used.saturating_sub(9);
    let high = digits[..split]
        .iter()
        .fold(0i64, |sum, &digit| sum * 10 + i64::from(digit));
    let low = digits[split..used]
        .iter()
        .fold(0i64, |sum, &digit| sum * 10 + i64::from(digit));
    let mut value = 1.0e9 * high as f64 + low as f64;
    if matches!(letters.peek(), Some('e' | 'E')) {
        letters.next();
        let down = match letters.peek() {
            Some('-') => {
                letters.next();
                true
            }
            Some('+') => {
                letters.next();
                false
            }
            _ => false,
        };
        let mut written: i64 = 0;
        while let Some(digit) = letters.peek().and_then(|letter| letter.to_digit(10)) {
            written = written.saturating_mul(10).saturating_add(i64::from(digit));
            letters.next();
        }
        exponent = exponent.saturating_add(if down { -written } else { written });
    }
    let down = exponent < 0;
    let mut steps = exponent.unsigned_abs().min(511);
    let mut scale = 1.0;
    let mut powers = POWERS_OF_TEN.iter();
    while steps != 0 {
        let Some(power) = powers.next() else { break };
        if steps & 1 == 1 {
            scale *= power;
        }
        steps >>= 1;
    }
    value = if down { value / scale } else { value * scale };
    if negative { -value } else { value }
}

/// `text.uri_decode()`: `%` and two hexadecimal digits as one byte, `+` as a blank.
pub(super) fn uri_decode(text: &str) -> String {
    let bytes = text.as_bytes();
    let mut decoded = Vec::with_capacity(bytes.len());
    let mut at = 0;
    while at < bytes.len() {
        let byte = bytes[at];
        let hex = |offset: usize| {
            bytes
                .get(at + offset)
                .and_then(|&b| char::from(b).to_digit(16))
        };
        if byte == b'%'
            && let (Some(high), Some(low)) = (hex(1), hex(2))
        {
            decoded.push((high * 16 + low) as u8);
            at += 3;
            continue;
        }
        decoded.push(if byte == b'+' { b' ' } else { byte });
        at += 1;
    }
    String::from_utf8_lossy(&decoded).into_owned()
}

#[cfg(test)]
mod tests;
