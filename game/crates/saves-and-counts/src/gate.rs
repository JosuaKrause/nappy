//! Whether this page may count at all, and what holds a name until the counter's script is there.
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
        let _ = (config, build, on_web);
        todo!()
    }

    pub fn may_send(self) -> bool {
        self.may_send
    }
}

/// The names asked for before the counter's script had loaded, in the order they were asked for.
#[derive(Clone, Debug, Default)]
pub struct Outbox {
    waiting: Vec<String>,
}

impl Outbox {
    /// Counts `name` after whatever waited before it, or keeps it where the page has no counter yet.
    pub fn send(&mut self, name: &str, page: &mut dyn Page) {
        let _ = (name, page, &mut self.waiting);
        todo!()
    }
}
