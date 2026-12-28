//! A recipe's values as the old game read them: what counts as a whole number or a pair, how a value is written into a
//! message, and the refusal of a field nobody asked for.

use base::{Json, floats, words};

/// An empty object, what an absent section reads as.
pub(crate) const NOTHING: &[Json] = &[];

pub(crate) fn number(value: &Json) -> Option<f64> {
    match value {
        Json::Number(number) => Some(*number),
        Json::Whole(number) => Some(*number as f64),
        _ => None,
    }
}

/// A number with no fraction, however it is written.
pub(crate) fn is_integer(value: Option<&Json>) -> bool {
    value
        .and_then(number)
        .is_some_and(|number| number.is_finite() && number == number.floor())
}

/// A list of `count` finite numbers, whole ones if `integral`.
pub(crate) fn is_tuple(value: Option<&Json>, count: usize, integral: bool) -> bool {
    let Some(Json::List(list)) = value else {
        return false;
    };
    list.len() == count
        && list.iter().all(|part| {
            number(part).is_some_and(|number| number.is_finite())
                && (!integral || is_integer(Some(part)))
        })
}

/// `int()` of the number under a value, `otherwise` where there is none.
pub(crate) fn int_or(value: Option<&Json>, otherwise: i64) -> i64 {
    value.and_then(number).map_or(otherwise, floats::to_whole)
}

/// The whole number at `index` of a list that was checked to hold one; 0 past its end, as the old reading gave.
pub(crate) fn whole_at(value: Option<&Json>, index: usize) -> i64 {
    value
        .and_then(Json::as_list)
        .and_then(|list| list.get(index))
        .and_then(number)
        .map_or(0, floats::to_whole)
}

/// The list under `key`, empty where there is none.
pub(crate) fn list<'a>(from: &'a Json, key: &str) -> &'a [Json] {
    from.get(key).and_then(Json::as_list).unwrap_or(NOTHING)
}

/// The object under `key`, `Null` (which holds nothing) where there is none.
pub(crate) fn object<'a>(from: &'a Json, key: &str) -> &'a Json {
    match from.get(key) {
        Some(value @ Json::Record(_)) => value,
        _ => &Json::Null,
    }
}

/// The text under `key`, empty where there is none.
pub(crate) fn text<'a>(from: &'a Json, key: &str) -> &'a str {
    from.get(key).and_then(Json::as_str).unwrap_or("")
}

/// Whether the field under `key` counts as yes where the old game asks only that: a number that is not 0 and a text, a
/// list or an object that holds something count as `true` does.
pub(crate) fn counts_as_yes(from: &Json, key: &str) -> bool {
    match from.get(key) {
        None | Some(Json::Null) => false,
        Some(Json::Bool(flag)) => *flag,
        Some(Json::Text(text)) => !text.is_empty(),
        Some(Json::List(list)) => !list.is_empty(),
        Some(Json::Record(record)) => !record.is_empty(),
        Some(other) => number(other).is_some_and(|number| number != 0.0),
    }
}

/// The flag under `key`, `false` where there is none.
pub(crate) fn flag(from: &Json, key: &str) -> bool {
    from.get(key).and_then(Json::as_bool).unwrap_or(false)
}

/// Whether the field is there and is no `true` or `false`.
pub(crate) fn is_no_flag(from: &Json, key: &str) -> bool {
    from.get(key).is_some_and(|value| value.as_bool().is_none())
}

/// Whether the field is there and is no object.
pub(crate) fn is_no_object(from: &Json, key: &str) -> bool {
    from.get(key)
        .is_some_and(|value| value.as_record().is_none())
}

/// Whether the field is there and is no list.
pub(crate) fn is_no_list(from: &Json, key: &str) -> bool {
    from.get(key).is_some_and(|value| value.as_list().is_none())
}

/// How the engine writes a value into a message (`str()`): a number always with a point, a text in quotes only inside a
/// list or an object, a missing value `<null>`.
pub(crate) fn written(value: Option<&Json>) -> String {
    match value {
        None | Some(Json::Null) => "<null>".to_owned(),
        Some(Json::Text(text)) => text.clone(),
        Some(value) => written_inside(value),
    }
}

fn written_inside(value: &Json) -> String {
    match value {
        Json::Null => "<null>".to_owned(),
        Json::Bool(flag) => flag.to_string(),
        Json::Number(number) => words::float(*number),
        Json::Whole(number) => number.to_string(),
        Json::Text(text) => format!("\"{text}\""),
        Json::List(list) => {
            let parts: Vec<String> = list.iter().map(written_inside).collect();
            format!("[{}]", parts.join(", "))
        }
        Json::Record(record) => {
            let parts: Vec<String> = record
                .iter()
                .map(|(key, value)| format!("\"{key}\": {}", written_inside(value)))
                .collect();
            format!("{{ {} }}", parts.join(", "))
        }
    }
}

/// Says of every field of `data` that is not in `allowed` that the schema has none of the name.
pub(crate) fn unsupported(data: &Json, allowed: &[&str], at: &str, errors: &mut Vec<String>) {
    for key in data
        .as_record()
        .into_iter()
        .flat_map(|record| record.keys())
    {
        if !allowed.contains(&key.as_str()) {
            errors.push(format!("{at}.{key}: unsupported field"));
        }
    }
}

/// The same for what a scene's setup and playback hold, which is told in other words.
pub(crate) fn unknown(data: &Json, allowed: &[&str], at: &str, errors: &mut Vec<String>) {
    for key in data
        .as_record()
        .into_iter()
        .flat_map(|record| record.keys())
    {
        if !allowed.contains(&key.as_str()) {
            errors.push(format!("{at}.{key} is unknown"));
        }
    }
}

/// Refuses a value that is no number from `low` to `high`, both written as the old game wrote its `float` bounds.
pub(crate) fn within(
    value: Option<&Json>,
    at: &str,
    (low, high): (f64, f64),
    integral: bool,
    errors: &mut Vec<String>,
) {
    let Some(number) = value.and_then(number) else {
        errors.push(format!("{at} must be numeric"));
        return;
    };
    if !number.is_finite() || number < low || number > high || integral && number != number.floor()
    {
        let whole = if integral { "an integer " } else { "" };
        let (low, high) = (words::float(low), words::float(high));
        errors.push(format!("{at} must be {whole}between {low} and {high}"));
    }
}

/// A place is the name of an anchor or `[x, y]` in px.
pub(crate) fn a_position(value: Option<&Json>, at: &str, errors: &mut Vec<String>) {
    if let Some(Json::Text(name)) = value
        && !name.is_empty()
    {
        return;
    }
    let Some(list) = value.and_then(Json::as_list).filter(|list| list.len() == 2) else {
        errors.push(format!("{at} must name an anchor or be [world_x, world_y]"));
        return;
    };
    for (index, part) in list.iter().enumerate() {
        let at = format!("{at}[{index}]");
        within(Some(part), &at, (-1_000_000.0, 1_000_000.0), false, errors);
    }
}

#[cfg(test)]
mod tests;
