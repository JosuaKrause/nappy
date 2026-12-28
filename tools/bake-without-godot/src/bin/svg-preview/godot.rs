//! What Godot's reader, which bakes the old game's pages, reads otherwise than this painter without
//! a word of its own: a paint it does not know it paints black. A drawing that writes one looks
//! right here and in the new game, and black in the old one.
//!
//! What it paints otherwise was found by rendering drawings made for it with both. Everything else
//! that one of the two cannot read, this painter refuses by name.

use resvg::usvg::roxmltree::{Document, ParsingOptions};

/// The properties that take a paint.
const PAINTS: [&str; 3] = ["fill", "stroke", "stop-color"];

/// Each way of writing a paint in `source` that Godot's reader paints black, once, as it is written.
/// Nothing for a drawing that does not parse, which the painter names itself.
#[must_use]
pub fn painted_black(source: &str) -> Vec<String> {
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
                if PAINTS.contains(&property) && unknown_to_godot(value) {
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

fn unknown_to_godot(value: &str) -> bool {
    let value = value.to_ascii_lowercase();
    // `#rgba` and `#rrggbbaa`, the two that carry how solid the color is.
    let alpha_in_hex = value.starts_with('#') && (value.len() == 5 || value.len() == 9);
    alpha_in_hex || value.starts_with("rgba(") || value == "transparent" || value == "inherit"
}
