//! The beat a lost day holds before its summary, so the player sees what caused it: the world stops, a white flash
//! goes up, under it the picture turns grey with only the cause in color, and the view eases in on her and the cause
//! together, or on her alone where no one thing did it. **Nothing skips it.** Replaces `src/day/loss_hold.gd`,
//! `loss_focus.gd`, `loss_flash.gd` and the drawing side of `loss_drain.gd`; the cause's own picture over the grey
//! (`loss_cause_copy.gd`) is drawn by the root from [`LossMarks::cause`].

use base::{
    Color, Rect, Vec2,
    floats::{clampf, lerpf, maxf, smoothstep},
};
use paint::{DrawList, Drawn, Layer, Shape, Shine};
use ports::{HerOrder, SourceId};
use rows::picture_names::CLOUD;

/// Seconds the frame stands frozen from the loss before the view moves; the flash fades within it.
const STILL_SECONDS: f64 = 0.35;
/// Seconds the white flash takes to fade out. One flash, never repeated.
const FLASH_SECONDS: f64 = 0.15;
/// The flash's opacity at its start. White, since red already means danger.
const FLASH_STRENGTH: f64 = 0.6;
/// Seconds the view takes to ease to the framing.
const EASE_SECONDS: f64 = 0.7;
/// Seconds the framing holds before the summary.
const HOLD_SECONDS: f64 = 1.5;
/// How dark the corners get as the view closes in.
const VIGNETTE_STRENGTH: f64 = 0.85;
/// How much of each half of the screen the vignette leaves clear.
const CLEAR_SHARE: f64 = 0.35;
/// The room, in screen px, kept between her or the cause and the screen's edge.
const MARGIN: f64 = 90.0;
/// The room, in screen px, between the loss's sentence and the thought over her.
const WORDS_GAP: f64 = 12.0;
/// How far the framing zooms in past her own zoom.
const ZOOM_IN: f64 = 1.25;

/// Where a view looks and how close, as her camera has it or as the beat's does. **The middle is not held inside her
/// camera's limits**: whoever draws the world by it holds it inside them, as it does her own view, since the old beat's
/// camera took them over (the building has them, at its walls).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct LossView {
    pub center: Vec2,
    pub zoom: f64,
}

/// What the beat frames, told as it begins.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct LossFraming {
    /// The view her camera has now.
    pub drawn: LossView,
    /// How far that view is turned, in radians; 0 while the screen is not rotated.
    pub turned: f64,
    /// The screen's size in its own px.
    pub view_size: Vec2,
    pub her: Vec2,
    /// Where the one thing that did it stands, `None` where no one thing did.
    pub cause: Option<Vec2>,
    /// The design-box row the loss's sentence ends at, which she is framed below; 0 frames her at the middle. Read
    /// only without a cause.
    pub words_end: f64,
}

/// What the beat takes off the screen and what it lights: every halo but the cause's, every caret, the edge badges
/// and her mark come down, and the cause's halo stands full and white, lit for it where it had none. Whoever draws
/// those reads it while the beat runs.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct LossMarks {
    pub cause: Option<SourceId>,
}

/// The beat as it runs, and the view it keeps behind the summary.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct LossHold {
    framing: LossFraming,
    from: LossView,
    to: LossView,
    now: LossView,
    /// Its middle a step ago.
    was_at: Vec2,
    elapsed: f64,
}

impl LossHold {
    /// Stops her mark and begins the beat.
    pub fn begin(framing: LossFraming, orders: &mut Vec<HerOrder>) -> Self {
        orders.push(HerOrder::MuteAlert(true));
        let from = framing.drawn;
        Self {
            to: aim(&framing),
            framing,
            from,
            now: from,
            was_at: from.center,
            elapsed: 0.0,
        }
    }

    /// Whether it has begun and not run out: nothing opens a pause over it then.
    pub fn is_running(&self) -> bool {
        self.elapsed < STILL_SECONDS + EASE_SECONDS + HOLD_SECONDS
    }

    /// One step of `delta` seconds ([`ports::StepPart::Scenes`]). Answers whether it ran out in this step, when the
    /// cues come back and the summary may come up; the view stays as it is.
    pub fn step(&mut self, delta: f64, orders: &mut Vec<HerOrder>) -> bool {
        if !self.is_running() {
            return false;
        }
        self.elapsed += delta;
        self.was_at = self.now.center;
        let share = self.eased();
        self.now = LossView {
            center: self.from.center.lerp(self.to.center, share),
            zoom: f64::from(lerpf(self.from.zoom, self.to.zoom, share) as f32),
        };
        if self.is_running() {
            return false;
        }
        orders.push(HerOrder::MuteAlert(false));
        true
    }

    /// The view the beat holds.
    pub fn view(&self) -> LossView {
        self.now
    }

    /// The view of the picture `between` the last two steps. Its middle glides there; its zoom is the last step's.
    pub fn drawn_from(&self, between: f64) -> LossView {
        LossView {
            center: self.was_at.lerp(self.now.center, between),
            zoom: self.now.zoom,
        }
    }

    /// The flash's opacity now, 0 once it has faded.
    pub fn flash(&self) -> f64 {
        FLASH_STRENGTH * clampf(1.0 - self.elapsed / FLASH_SECONDS, 0.0, 1.0)
    }

    /// Whether the loss's sentence stands yet: once the flash has gone.
    pub fn shows_the_words(&self) -> bool {
        self.elapsed >= FLASH_SECONDS
    }

    /// How dark the corners are now.
    pub fn vignette(&self) -> f64 {
        VIGNETTE_STRENGTH * self.eased()
    }

    /// The screen turned under the beat: the framing is worked out again, and the ease carries on from where the view
    /// had got to.
    pub fn turn(&mut self, turned: f64, view_size: Vec2) {
        let share = self.eased();
        self.framing.turned = turned;
        self.framing.view_size = view_size;
        self.to = aim(&self.framing);
        if share < 0.999 {
            self.from = LossView {
                center: (self.now.center - self.to.center * share) / (1.0 - share),
                zoom: (self.now.zoom - self.to.zoom * share) / (1.0 - share),
            };
        } else {
            self.from = self.to;
        }
        self.now = LossView {
            center: self.from.center.lerp(self.to.center, share),
            zoom: f64::from(lerpf(self.from.zoom, self.to.zoom, share) as f32),
        };
        self.was_at = self.now.center;
    }

    /// While it runs: the grey and the vignette over the world's `view`, and the flash over the whole `screen`. The
    /// cause in color is drawn over the grey by the caller.
    pub fn draw(&self, view: Rect, screen: Rect, list: &mut DrawList) {
        if !self.is_running() {
            return;
        }
        let drain = Shine::LossDrain {
            drained: 1.0,
            rim: self.vignette(),
            clear: CLEAR_SHARE,
        };
        list.add(Drawn::new(Layer::Overhead, 0.0, Shape::Filled(view)).shining(drain));
        let flash = self.flash();
        if flash > 0.0 {
            let white = Color::WHITE.faded_to(flash);
            list.add(Drawn::new(Layer::Screen, 0.0, Shape::Filled(screen)).tinted(white));
        }
    }

    fn eased(&self) -> f64 {
        let along = clampf((self.elapsed - STILL_SECONDS) / EASE_SECONDS, 0.0, 1.0);
        smoothstep(0.0, 1.0, along)
    }
}

/// The framing the view eases to.
fn aim(framing: &LossFraming) -> LossView {
    let her = framing.her;
    let cause = framing.cause.unwrap_or(her);
    let zoom = zoom_for(
        her,
        cause,
        framing.view_size,
        framing.drawn.zoom,
        framing.turned,
    );
    let mut center = center_for(her, cause, framing.view_size, zoom, framing.turned);
    if framing.cause.is_none() && framing.words_end > 0.0 {
        // The screen's down is the world's down: the world is turned to stand upright in that box.
        let drop = drop_for(framing.words_end, framing.view_size, zoom, framing.turned);
        center += Vec2::new(0.0, -drop / zoom);
    }
    LossView { center, zoom }
}

/// The closest zoom at which her and the cause both stand inside the vignette's clear middle, at most [`ZOOM_IN`]
/// times hers and never below hers.
fn zoom_for(her: Vec2, cause: Vec2, view_size: Vec2, zoom: f64, turned: f64) -> f64 {
    let half = (cause - her).rotated(-turned).abs() * 0.5;
    if half.is_zero_approx() {
        return zoom * ZOOM_IN;
    }
    let clear = view_size * 0.5 * CLEAR_SHARE;
    let inside_clear = 1.0 / Vec2::new(half.x() / clear.x(), half.y() / clear.y()).length();
    clampf(inside_clear, zoom, zoom * ZOOM_IN)
}

/// Halfway between her and the cause, moved toward her as far as it takes to keep her inside the screen's margin.
fn center_for(her: Vec2, cause: Vec2, view_size: Vec2, zoom: f64, turned: f64) -> Vec2 {
    let apart = (cause - her).rotated(-turned);
    let reach = (view_size / 2.0 - Vec2::new(MARGIN, MARGIN)).max(Vec2::ZERO) / zoom;
    let center = Vec2::new(
        clampf(apart.x() * 0.5, -reach.x(), reach.x()),
        clampf(apart.y() * 0.5, -reach.y(), reach.y()),
    );
    her + center.rotated(turned)
}

/// How far, in screen px, she stands below the middle so that her thought's top clears the sentence; at most as far
/// as keeps her inside the margin, and 0 where the middle already clears it.
fn drop_for(words_end: f64, view_size: Vec2, zoom: f64, turned: f64) -> f64 {
    let height = view_size.rotated(-turned).abs().y();
    let wanted = words_end + WORDS_GAP - f64::from(CLOUD.position.y) * zoom - height * 0.5;
    clampf(wanted, 0.0, maxf(height * 0.5 - MARGIN, 0.0))
}

#[cfg(test)]
mod tests;
