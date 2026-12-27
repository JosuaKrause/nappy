//! What the page says while the game is not there yet.

/// **What the start still waits for**, each named as the player would name it. The page shows something at once and says from then on what
/// it waits for.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Loading {
    parts: Vec<Part>,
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

    pub fn is_done(&self) -> bool {
        self.parts.iter().all(|part| part.done >= part.of)
    }

    /// The first thing that is not there, in one line; `None` once all is.
    pub fn sentence(&self) -> Option<String> {
        let part = self.parts.iter().find(|part| part.done < part.of)?;
        Some(if part.of > 1 {
            format!("Loading {}, {} of {}", part.what, part.done, part.of)
        } else {
            format!("Loading {}", part.what)
        })
    }
}

#[cfg(test)]
mod tests;
