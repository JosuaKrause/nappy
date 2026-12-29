//! The settings of a run from the words of the page's address.

use base::{BuildInfo, Cell, Vec2};
use facts::CityMap;
use rows::RunConfig;

/// What stands behind `?` in the address, read as the old game's flags: `?daylight=0.1&controls=joystick` is
/// `--daylight 0.1 --controls joystick`. A developer's build, which takes every flag: the one tried out, and the one the
/// rigs play.
pub fn run_config(query: &str) -> RunConfig {
    read(query, true)
}

/// The same as the page of `build` reads it. **From the switch on a published page is a release build**, which takes
/// the flags the old one takes (those `?debug=1` opens) and may count, at the root and at `/rc/` alike; every other
/// build stays a developer's, which never counts.
pub(crate) fn run_config_of_the_page(
    query: &str,
    build: &BuildInfo,
    has_taken_over: bool,
) -> RunConfig {
    read(query, !(has_taken_over && build.is_published()))
}

fn read(query: &str, is_debug_build: bool) -> RunConfig {
    let mut args = Vec::new();
    for pair in query.trim_start_matches('?').split('&') {
        let (name, value) = pair.split_once('=').unwrap_or((pair, ""));
        if name.is_empty() {
            continue;
        }
        args.push(format!("--{name}"));
        if LISTS.contains(&name) {
            let known = value.split(',').filter(|word| *word != READOUT);
            args.push(known.collect::<Vec<_>>().join(","));
            continue;
        }
        // A list of numbers is several words to the others, and one here.
        args.extend(
            value
                .split(',')
                .filter(|word| !word.is_empty())
                .map(str::to_owned),
        );
    }
    RunConfig::parse(&args, query, is_debug_build, false, None, false)
}

/// The flags that take their list as one word, its commas in it.
const LISTS: [&str; 2] = ["layers", "skip"];
/// The number of the readout's key among the layers of the debug view.
const READOUT: &str = "4";

/// Whether `layers` names the readout, for whoever has no key. The old game's flag does not know that number, since there it
/// stood from the start.
pub(crate) fn names_the_readout(query: &str) -> bool {
    layers_of(query).any(|layer| layer == READOUT)
}

fn layers_of(query: &str) -> impl Iterator<Item = &str> {
    let pairs = query.trim_start_matches('?').split('&');
    let named = pairs.filter_map(|pair| pair.strip_prefix("layers="));
    named.flat_map(|layers| layers.split(','))
}

/// **Where a developer's words put her down**: `at` a place of the ground, or else `tile`, the middle of a tile. Both
/// are a developer's alone, so a published page takes neither from the switch on, and a place that is none, off the
/// city's ground, is refused as any other bad word is.
pub(crate) fn put_down(query: &str, config: &RunConfig, map: &CityMap) -> Option<Vec2> {
    if !config.is_debug_build() {
        return None;
    }
    let ground = map.grid().start_of(map.size_in_tiles());
    let on_the_ground =
        |at: &Vec2| (0.0..ground.x()).contains(&at.x()) && (0.0..ground.y()).contains(&at.y());
    let tile = || {
        let tile = place(query, "tile")?;
        Some(
            map.grid()
                .middle_of(Cell::new(tile.x as i32, tile.y as i32)),
        )
    };
    let at = place(query, "at").filter(on_the_ground);
    at.or_else(|| tile().filter(on_the_ground))
}

/// The two numbers behind a word of the address, for a place.
pub(crate) fn place(query: &str, name: &str) -> Option<Vec2> {
    let pairs = query.trim_start_matches('?').split('&');
    let mut said = pairs.filter_map(|pair| pair.split_once('='));
    let (_, value) = said.find(|(here, _)| *here == name)?;
    let (x, y) = value.split_once(',')?;
    Some(Vec2::new(
        base::words::float_in(x)?,
        base::words::float_in(y)?,
    ))
}

#[cfg(test)]
mod tests;
