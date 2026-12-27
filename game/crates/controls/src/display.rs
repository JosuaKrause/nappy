//! What of the device the page may be told to see otherwise. Replaces `src/ui/touch_input.gd` and `src/web_display.gd`.

use base::words;
use rows::RunConfig;

/// Whether the game is laid out for fingers: the browser's own answer, or yes where `--touch` asks for it.
pub fn has_touch(config: &RunConfig, browser_says: bool) -> bool {
    config.forces_touch() || browser_says
}

/// The smallest cap that is taken. Below it the picture is a few px wide, and the number a slip.
const LEAST: f64 = 0.25;

/// The most px of the picture for each px of the page, from the page's `?dpr=`, for testing a phone alone; `None` for no
/// cap. Only a page that shows its figures (`?debug=1`) is asked.
pub fn dpr_cap(config: &RunConfig) -> Option<f64> {
    if !config.is_live_debug() {
        return None;
    }
    cap_from_query(&config.page_query_string())
}

/// The first `dpr` decides, also where it says nothing that can be used.
fn cap_from_query(query: &str) -> Option<f64> {
    let query = query.strip_prefix('?').unwrap_or(query);
    let said = query.split('&').find_map(|pair| {
        let (name, value) = pair.split_once('=')?;
        (name == "dpr" && !value.contains('=')).then_some(value)
    })?;
    let cap = words::float_in(said).filter(|cap| *cap >= LEAST)?;
    // The old page writes the number into a script with three decimals.
    words::float_in(&words::fixed(cap, 3))
}

#[cfg(test)]
mod tests;
