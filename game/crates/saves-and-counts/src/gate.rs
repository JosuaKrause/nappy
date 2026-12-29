//! Whether this page may count at all, and what holds a name until the counter's script is there.
//!
//! **One gate, one rule**: a page counts only when it is the game's own page as the player meets it. Not outside a
//! browser, not on a debug build, not behind `?debug=1` and not on a release candidate.
//!
//! Replaces `src/telemetry/goatcounter_outbox.gd` and `src/telemetry/goatcounter_platform.gd`.

use base::BuildInfo;
use ports::Page;
use rows::RunConfig;

/// Whether this page may ever send a count. None of its parts changes while the page is open.
#[derive(Clone, Copy, Debug)]
pub struct Gate {
    may_send: bool,
}

impl Gate {
    /// The gate of the page this build runs in. `on_web` is false where the game runs outside a browser.
    pub fn of(config: &RunConfig, build: &BuildInfo, on_web: bool) -> Self {
        Self {
            may_send: on_web
                && !config.is_debug_build()
                && !config.asks_for_the_readout()
                && !build.is_the_release_candidate(),
        }
    }

    pub fn may_send(self) -> bool {
        self.may_send
    }

    /// A gate that lets through, for the counter's own rules, which the gate of this build would all refuse.
    #[cfg(test)]
    pub(crate) fn open() -> Self {
        Self { may_send: true }
    }
}

/// The names asked for before the counter's script had loaded, in the order they were asked for.
#[derive(Clone, Debug, Default)]
pub struct Outbox {
    waiting: Vec<String>,
}

impl Outbox {
    /// Counts `name` after whatever waited before it, or keeps it where the page has no counter yet. What waits goes out
    /// with the next name asked for.
    pub fn send(&mut self, name: &str, page: &mut dyn Page) {
        if !page.has_the_counter() {
            self.waiting.push(name.to_owned());
            return;
        }
        for waiting in std::mem::take(&mut self.waiting) {
            page.count(&waiting);
        }
        page.count(name);
    }
}

#[cfg(test)]
mod tests;
