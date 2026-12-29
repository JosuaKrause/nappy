//! Whether this page keeps a run log at all, in one place. Replaces `src/telemetry/telemetry_page.gd` and the web half
//! of `Telemetry.begin_run()`.
//!
//! **The release's page logs nobody**, but for a debug build whose address asks by `?telemetry=1`. **Every other page is
//! there to be tried**, the release candidate's and one built with no channel, and keeps its log without being asked, for
//! its link that saves it. Outside a browser every run is logged but for `--no-telemetry`, on every build. Nothing is ever
//! sent anywhere: the log stays in the page.

use base::BuildInfo;
use rows::RunConfig;

/// Whether a run of the page built as `build` says is logged. `on_web` is false where the game runs outside a browser.
/// The root opens the book only where this says so.
pub fn keeps_a_log(config: &RunConfig, build: &BuildInfo, on_web: bool) -> bool {
    may_keep(
        !config.refuses_telemetry(),
        on_web,
        build.is_the_release(),
        was_asked_for(config),
    )
}

/// Whether the address asks to be logged, which only a debug build listens to.
fn was_asked_for(config: &RunConfig) -> bool {
    config.is_debug_build() && asks_for_telemetry(&config.page_query_string())
}

fn may_keep(is_wanted: bool, on_web: bool, is_the_release: bool, was_asked_for: bool) -> bool {
    is_wanted && (!on_web || !is_the_release || was_asked_for)
}

/// `telemetry=1` among the address's parameters, with or without the `?` before them.
fn asks_for_telemetry(query: &str) -> bool {
    let trimmed = query.strip_prefix('?').unwrap_or(query);
    for pair in trimmed.split('&') {
        let mut parts = pair.split('=');
        if let (Some("telemetry"), Some(value), None) = (parts.next(), parts.next(), parts.next()) {
            return value == "1";
        }
    }
    false
}

#[cfg(test)]
mod tests;
