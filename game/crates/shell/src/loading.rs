//! What the page says while the game is not there yet.

/// **What the start still waits for**, each named as the player would name it. The page shows something at once and says from then on what
/// it waits for.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Loading {
    parts: Vec<Part>,
    a_screen_stands: bool,
}

#[derive(Clone, Debug, PartialEq)]
struct Part {
    what: &'static str,
    done: usize,
    of: usize,
}

impl Loading {
    /// `what` is `done` so far, of so many pieces: "the city", "the pictures".
    pub fn say(&mut self, what: &'static str, done: usize, of: usize) {
        let now = Part { what, done, of };
        match self.parts.iter_mut().find(|part| part.what == what) {
            Some(part) => *part = now,
            None => self.parts.push(now),
        }
    }

    /// Whether a screen stands over the game: then nobody walks, and what has come is made ready as fast as it can be.
    pub fn behind_a_screen(&mut self, stands: bool) {
        self.a_screen_stands = stands;
    }

    /// Whether somebody plays, whom a long picture would jerk.
    pub(crate) fn may_not_jerk(&self) -> bool {
        self.is_done() && !self.a_screen_stands
    }

    pub fn is_done(&self) -> bool {
        self.parts.iter().all(|part| part.done >= part.of)
    }

    /// The first thing that is not there, in one line; `None` once all is.
    pub fn sentence(&self) -> Option<String> {
        let part = self.parts.iter().find(|part| part.done < part.of)?;
        Some(rows::texts::loading(part.what, part.done, part.of))
    }
}

#[cfg(test)]
mod tests;
