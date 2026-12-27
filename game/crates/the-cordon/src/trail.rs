//! Where a taper stands while he has stopped short of where his round has come to. His round goes on by the clock, so
//! the close is timed over it; what it walks on is kept here, and he comes on along the very same way afterwards.
//!
//! Replaces `src/resistance/cordon_trail.gd`.

use base::Vec2;

#[derive(Clone, Debug)]
pub(crate) struct Trail {
    stands: Vec2,
    ahead: Vec<Vec2>,
    stopped: bool,
    heading: Vec2,
}

impl Trail {
    pub fn new(at: Vec2) -> Self {
        Self {
            stands: at,
            ahead: Vec::new(),
            stopped: false,
            heading: Vec2::ZERO,
        }
    }

    /// His round has come to `at`: he is there too, or, once he has stopped, it is a further piece of his way.
    pub fn round_is_at(&mut self, at: Vec2) {
        if !self.stopped {
            if at != self.stands {
                self.heading = (at - self.stands).normalized();
            }
            self.stands = at;
        } else if at != *self.ahead.last().unwrap_or(&self.stands) {
            self.ahead.push(at);
        }
    }

    pub fn stop(&mut self) {
        self.stopped = true;
    }

    pub fn has_stopped(&self) -> bool {
        self.stopped
    }

    pub fn stands_at(&self) -> Vec2 {
        self.stands
    }

    /// Which way he last walked, or nothing before he has.
    pub fn heading(&self) -> Vec2 {
        self.heading
    }

    /// How much of his round he has still to walk to come up with it, in px.
    pub fn left(&self) -> f64 {
        let mut length = 0.0;
        let mut at = self.stands;
        for &point in &self.ahead {
            length += at.distance_to(point);
            at = point;
        }
        length
    }

    /// He comes on by up to `step` px, to `short_of` px from where his round is; come up with it, he goes with it again.
    pub fn come_on(&mut self, step: f64, short_of: f64) {
        let mut may = base::floats::minf(step, self.left() - short_of);
        while may > 0.0 && !self.ahead.is_empty() {
            let away = self.stands.distance_to(self.ahead[0]);
            if away > 0.0 {
                self.heading = (self.ahead[0] - self.stands) / away;
            }
            if away > may {
                self.stands += self.heading * may;
                return;
            }
            self.stands = self.ahead.remove(0);
            may -= away;
        }
        if self.ahead.is_empty() && short_of <= 0.0 {
            self.stopped = false;
        }
    }
}

#[cfg(test)]
mod tests;
