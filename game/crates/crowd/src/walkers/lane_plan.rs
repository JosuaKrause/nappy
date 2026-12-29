//! For how many steps nothing has to be decided for a body nobody sees. Replaces `src/crowd/lane_plan.gd`.
//!
//! The step is held in 64 bits and added to a place in 64 bits, as a whole step does it, so that a walker stands to the
//! last bit where he would without a plan.

use base::Vec2;

#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct LanePlan {
    covered: f64,
    across: f64,
    up: f64,
    steps_left: u32,
    /// Of those, how many need nothing of the kind either; and how many went by so since its kind was told of them.
    quiet: u32,
    went_quietly: u32,
}

impl LanePlan {
    /// `steps` steps of `covered` px each along `heading`, from the next one on.
    pub fn lay(&mut self, covered: f64, heading: Vec2, steps: u32) {
        self.covered = covered;
        self.across = covered * heading.x();
        self.up = covered * heading.y();
        self.steps_left = steps;
        self.quiet = 0;
    }
    pub fn end(&mut self) {
        self.steps_left = 0;
        self.quiet = 0;
    }
    pub fn be_quiet_for(&mut self, steps: u32) {
        self.quiet = steps.min(self.steps_left);
    }
    /// Where the next step leads when nobody has to be asked anything, `None` where somebody has to.
    pub fn go_quietly(&mut self, from: Vec2) -> Option<Vec2> {
        if self.quiet == 0 {
            return None;
        }
        self.quiet -= 1;
        self.steps_left -= 1;
        self.went_quietly += 1;
        Some(Vec2::new(from.x() + self.across, from.y() + self.up))
    }
    /// The step just taken quietly was none after all.
    pub fn give_the_step_back(&mut self) {
        self.quiet += 1;
        self.steps_left += 1;
        self.went_quietly -= 1;
    }
    /// How many went by quietly since this was asked last.
    pub fn take_the_quiet_steps(&mut self) -> u32 {
        std::mem::take(&mut self.went_quietly)
    }
    pub fn is_laid(&self) -> bool {
        self.steps_left > 0
    }
    pub fn is_for(&self, covered: f64) -> bool {
        covered == self.covered
    }
    pub fn step(&self) -> Vec2 {
        Vec2::new(self.across, self.up)
    }
    pub fn cut_to(&mut self, steps: u32) {
        self.steps_left = self.steps_left.min(steps);
        self.quiet = self.quiet.min(self.steps_left);
    }
    pub fn pass_a_step(&mut self) {
        self.steps_left = self.steps_left.saturating_sub(1);
    }
}
