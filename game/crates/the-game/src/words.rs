//! The settings of a run from the words of the page's address.

use rows::RunConfig;

/// What stands behind `?` in the address, read as the old game's flags: `?daylight=0.1&controls=joystick` is
/// `--daylight 0.1 --controls joystick`. **This page is for trying the new game out**, so it takes every flag; the page
/// players open takes those the old one does, from the switch on
/// (docs/todo/2026-12-25-sandy-bunny/the-new-game-takes-the-old-ones-place.md).
pub fn run_config(query: &str) -> RunConfig {
    let mut args = Vec::new();
    for pair in query.trim_start_matches('?').split('&') {
        let (name, value) = pair.split_once('=').unwrap_or((pair, ""));
        if name.is_empty() {
            continue;
        }
        args.push(format!("--{name}"));
        // A list of numbers is several words to a flag, and one here.
        args.extend(
            value
                .split(',')
                .filter(|word| !word.is_empty())
                .map(str::to_owned),
        );
    }
    RunConfig::parse(&args, query, true, false, None, false)
}

/// The two numbers behind a word of the address, for a place.
pub(crate) fn place(query: &str, name: &str) -> Option<base::Vec2> {
    let pairs = query.trim_start_matches('?').split('&');
    let mut said = pairs.filter_map(|pair| pair.split_once('='));
    let (_, value) = said.find(|(here, _)| *here == name)?;
    let (x, y) = value.split_once(',')?;
    Some(base::Vec2::new(
        base::words::float_in(x)?,
        base::words::float_in(y)?,
    ))
}

#[cfg(test)]
mod tests;
