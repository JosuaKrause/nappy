//! Whether this page may count at all, and what holds a name until the counter's script is there.
//!
//! **One gate, one rule**: a page counts only when it is the game's own page as the player meets it. Not outside a
//! browser, not on a debug build, not behind `?debug=1`, not on a release candidate, and **not before the new game has
//! taken the old one's place**: until then its page is one for trying out and counts nothing, as the old game's
//! candidate page does.
//!
//! Replaces `src/telemetry/goatcounter_outbox.gd` and `src/telemetry/goatcounter_platform.gd`.

use base::BuildInfo;
use ports::Page;
use rows::RunConfig;

/// **Whether the new game has taken the old one's place; `false` while its page is a trial.** The counts' gate is shut
/// by it, the names the browser keeps things under are chosen by it (a trial keeps its own, which the released game
/// never reads), and the old game's save is left alone by it ([`crate::GameSave`]). The switch sets it, once, among its
/// other steps: docs/todo/2026-12-25-sandy-bunny/the-new-game-takes-the-old-ones-place.md has them all.
pub const THE_NEW_GAME_HAS_TAKEN_OVER: bool = false;

/// Whether this page may ever send a count. None of its parts changes while the page is open.
#[derive(Clone, Copy, Debug)]
pub struct Gate {
    may_send: bool,
}

impl Gate {
    /// The gate of the page this build runs in. `has_taken_over` is [`THE_NEW_GAME_HAS_TAKEN_OVER`], and `on_web` is false
    /// where the game runs outside a browser.
    pub fn of(has_taken_over: bool, config: &RunConfig, build: &BuildInfo, on_web: bool) -> Self {
        Self {
            may_send: has_taken_over
                && on_web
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
