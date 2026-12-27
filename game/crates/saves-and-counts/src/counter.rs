//! Which name is sent for what happens, once or each time.
//!
//! Replaces `src/autoload/visit_counter.gd`. It only listens: nothing here changes the run.

use crate::gate::{Gate, Outbox};
use ports::{Page, Told};

/// What the counter is handed of the run and the day beside the line it hears.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Counted {
    /// The run's calendar day, which names what happens before any walk has begun.
    pub run_day: i64,
    /// Whether the run is a hard one.
    pub hard: bool,
    /// The day number of the walk the run flow holds (`DaySpec::day_number()`): 1 to 14, or a section of the escape.
    pub walk_day: i64,
}

/// One for as long as the page is open: what it knows of the run outlives every restart.
#[derive(Clone, Debug)]
pub struct VisitCounter {
    gate: Gate,
    outbox: Outbox,
}

impl VisitCounter {
    pub fn new(gate: Gate) -> Self {
        Self {
            gate,
            outbox: Outbox::default(),
        }
    }

    /// Counts what `told` stands for.
    pub fn hear(&mut self, told: &Told, at: Counted, page: &mut dyn Page) {
        let _ = (told, at, page, self.gate, &mut self.outbox);
        todo!()
    }
}
