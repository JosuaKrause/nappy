//! The chalk mark: when today's mark is in her view, the bubble hints that she can go into the alley to reach it.
//!
//! Replaces `src/player/hints/chalk_mark_watcher.gd`.

use crate::{
    HintKind,
    frame::HintFrame,
    watcher::{Ask, Watcher},
};

/// Once a walk; a few times in all, as every lesson's bubble.
#[derive(Debug, Default)]
pub(crate) struct ChalkMark {
    shown: bool,
}

impl Watcher for ChalkMark {
    fn kind(&self) -> HintKind {
        HintKind::ChalkMark
    }

    fn begin_walk(&mut self, _ask: &mut Ask<'_, '_>) {
        self.shown = false;
    }

    fn asks(&mut self, ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        if self.shown {
            return false;
        }
        ask.around
            .mark
            .is_some_and(|mark| ask.around.view.sees(mark))
    }

    fn shown(&mut self, _ask: &mut Ask<'_, '_>) {
        self.shown = true;
    }
}

#[cfg(test)]
mod tests;
