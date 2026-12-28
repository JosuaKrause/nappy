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

/// Whether the new game has taken the old one's place. The switch sets it, once.
pub const THE_NEW_GAME_HAS_TAKEN_OVER: bool = false;

/// Whether a page with no save of its own asks for the old game's. **Not before the switch**: until then the new game keeps
/// its own save beside it, and the old one is neither offered nor read into a run. It is nobody's to write, move or delete
/// at any time. The switch sets this, and has to see to it that a run which ended under the new name does not come back
/// from the old one.
const THE_OLD_SAVE_IS_TAKEN_UP: bool = false;

/// The old game's file to ask the shell for, `None` as long as its save is left alone.
pub fn old_file_to_ask_for(build: &BuildInfo) -> Option<&'static str> {
    THE_OLD_SAVE_IS_TAKEN_UP.then(|| crate::name_of_the_old_file(build))
}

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
