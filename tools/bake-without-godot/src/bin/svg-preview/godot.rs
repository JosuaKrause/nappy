//! The paints Godot's reader, which bakes the old game's pages, does not read, though this painter
//! may: it paints black there, or nothing, without a word. A drawing that writes one looks right
//! here and in the new game, and otherwise in the old one.
//!
//! What it does read was found by rendering drawings made for it with both: a color's name,
//! `#rgb` and `#rrggbb`, `rgb()` of three values with commas between them, all numbers up to 255 or
//! all shares up to 100%, `hsl()` of three values with no unit on the hue, `none`, `currentColor`
//! and `url()`. That is what those drawings showed, and no proof that the two differ nowhere else.

use resvg::usvg::roxmltree::{Document, ParsingOptions};

/// The properties that hand a paint on: `color` is what `currentColor` takes.
const PAINTS: [&str; 4] = ["fill", "stroke", "stop-color", "color"];

/// Each paint in `source` that Godot's reader does not read, once, as `property: value`. Nothing
/// for a drawing that does not parse, which the painter names itself.
#[must_use]
pub fn not_read_by_godot(source: &str) -> Vec<String> {
    let options = ParsingOptions {
        allow_dtd: true,
        ..ParsingOptions::default()
    };
    let Ok(xml) = Document::parse_with_options(source, options) else {
        return Vec::new();
    };
    let mut found: Vec<String> = Vec::new();
    for node in xml.descendants() {
        for given in node.attributes() {
            let declared = (given.name() == "style").then(|| {
                given
                    .value()
                    .split(';')
                    .filter_map(|one| one.split_once(':'))
            });
            let written = declared
                .into_iter()
                .flatten()
                .chain([(given.name(), given.value())]);
            for (property, value) in written {
                let (property, value) = (property.trim(), value.trim());
                if PAINTS.contains(&property) && !godot_reads(value) {
                    let said = format!("{property}: {value}");
                    if !found.contains(&said) {
                        found.push(said);
                    }
                }
            }
        }
    }
    found
}

fn godot_reads(value: &str) -> bool {
    let value = value.to_ascii_lowercase();
    if value.chars().all(|c| c.is_ascii_alphabetic()) {
        // A color's name, `none` or `currentColor`; the two words that are none of these are not
        // read.
        return value != "transparent" && value != "inherit";
    }
    if let Some(digits) = value.strip_prefix('#') {
        // With four or eight, the last say how solid the color is.
        return digits.len() == 3 || digits.len() == 6;
    }
    if value.starts_with("url(") {
        return true;
    }
    let arguments = |name: &str| value.strip_prefix(name)?.strip_suffix(')');
    if let Some(inside) = arguments("rgb(") {
        let parts: Vec<&str> = inside.split(',').map(str::trim).collect();
        let within =
            |part: &str, most: f64| part.parse::<f64>().is_ok_and(|n| (0.0..=most).contains(&n));
        return parts.len() == 3
            && (parts.iter().all(|p| within(p, 255.0))
                || parts
                    .iter()
                    .all(|p| p.strip_suffix('%').is_some_and(|p| within(p, 100.0))));
    }
    if let Some(inside) = arguments("hsl(") {
        let parts: Vec<&str> = inside
            .split(|c: char| c == ',' || c.is_whitespace())
            .filter(|part| !part.is_empty())
            .collect();
        return !inside.trim_end().ends_with(',')
            && matches!(parts.as_slice(), [hue, saturation, light]
                if hue.parse::<f64>().is_ok() && saturation.ends_with('%') && light.ends_with('%'));
    }
    false
}
