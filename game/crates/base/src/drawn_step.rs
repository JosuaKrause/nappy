//! Replaces `src/visuals/drawn_step.gd`.

/// How far somebody drawn from a model has walked, at their last tick and in the frame that is drawn: what
/// picks the picture of their step.
///
/// **The engine draws a body it interpolates between its last two ticks**, and in a walk of many pictures more
/// than one goes by in a tick. So the picture is picked for the moment that is drawn, or the foot in it would
/// run ahead of the ground the body is drawn on. Whoever moves the figure says what each tick covered
/// (`take()`), and whoever draws it says how far into the tick the frame is (`show_between_ticks()`, with
/// `into_the_tick()`).
///
/// It counts in whatever its owner's gait does: px of ground, or shares of a cycle where one figure goes from
/// one gait to another in mid-step (`PushingFigure`). `Stride` answers the picture for either.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct DrawnStep {
    /// What was covered up to the last tick, what the last tick covered of it, and what is covered in the frame
    /// that is drawn. Starts as `0.0`.
    covered: f64,
    /// Starts as `0.0`.
    last_tick: f64,
    /// Starts as `0.0`.
    shown: f64,
}

impl DrawnStep {
    /// Puts them at the start of a step.
    pub fn restart(&mut self) {
        self.covered = 0.0;
        self.last_tick = 0.0;
        self.shown = 0.0;
    }

    /// Takes them on by `covered` in one tick; under nothing, back by it.
    pub fn take(&mut self, covered: f64) {
        self.last_tick = covered;
        self.covered += covered;
        self.shown = self.covered;
    }

    /// Shows the step as it is `into`, 0 to 1, from the last tick but one to the last.
    pub fn show_between_ticks(&mut self, into: f64) {
        self.shown = Self::between_ticks(self.covered, self.last_tick, into);
    }

    /// What they have covered as of their last tick, for a gait that changes with a tick alone.
    pub fn at_the_tick(&self) -> f64 {
        self.covered
    }

    /// What they have covered in the frame that is drawn.
    pub fn shown(&self) -> f64 {
        self.shown
    }

    /// What is covered `into`, 0 to 1, from the last tick but one to the last, of `covered` in all, `last_tick`
    /// of it in the last tick: for whoever draws a body that counts its own ground (`EventInstance`).
    pub fn between_ticks(covered: f64, last_tick: f64, into: f64) -> f64 {
        covered - last_tick * (1.0 - into)
    }
}

#[cfg(test)]
mod tests;
