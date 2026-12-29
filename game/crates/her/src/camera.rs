//! Her camera: the lead, the ease onto a hut and back, the shake, and the place each step notes for whoever asks what is
//! in view. Replaces the camera's part of `src/player/stroller.gd`, `src/player/camera_tick_place.gd`,
//! `src/player/stroller_view_focus.gd` and what the old scene left to the engine's `Camera2D`.
//!
//! **The place it eases to is taken twice in every step**: once before the place is noted and once at the end of
//! the step, as the old engine did (it eases whenever it is asked where the camera is, and it asks again once her body is
//! told of its new place). Taken once, the picture would trail her by more than the old one does.

mod lead_growth;
mod view_shake;

use base::floats::{clampf, lerpf, maxf, smoothstep};
use base::{Rect, Vec2, tuning};
use lead_growth::LeadGrowth;
use ports::SeenGround;
use view_shake::ViewShake;

/// Seconds the camera takes onto a hut and back.
const EASE_SECONDS: f64 = 0.5;
/// How much of the way ahead of her the picture shows up and down the screen of what it does across.
const OBLIQUE_Y: f64 = 0.7;
/// How fast the lead eases in, a second, how fast the picture follows her, and how fast the further reach up the screen
/// comes in. Worked from her walk, so that she stands at the same place on the screen whatever her pace.
const LEAD_EASE: f64 = tuning::WALK_SPEED / 30.7;
const FOLLOWS: f64 = tuning::WALK_SPEED / 14.4;
const UP_REACH_EASE: f64 = LEAD_EASE * 0.4;
/// How fast she must be going, as a share of her walk, for the growing lead to read it as going a way at all.
const GOING_AT: f64 = 0.3;

/// How far the drawn picture can stand off the noted place, by how far the camera went in the last step, how much farther
/// that was than in the one before, and what a camera at rest can move by in its next step.
const TRAVEL_FACTOR: f64 = 1.5;
const GROWTH_WEIGHT: f64 = 2.0;
const MARGIN_FLOOR: f64 = 6.5;

/// What the camera is on.
#[derive(Clone, Copy, Debug, PartialEq)]
enum On {
    Her,
    /// On its way to this place, or there.
    Focus {
        from: Vec2,
        to: Vec2,
        since: f64,
    },
    BackToHer {
        from: Vec2,
        since: f64,
    },
}

/// What of her the camera goes by in a step.
#[derive(Clone, Copy, Debug)]
pub struct Followed {
    pub place: Vec2,
    pub facing: Vec2,
    /// How far she got in the step over its length, zero while she is led.
    pub went: Vec2,
    pub has_stepped: bool,
}

#[derive(Clone, Copy, Debug)]
pub struct Camera {
    on: On,
    /// It stands where it wants to be in each step and eases nowhere.
    is_steady: bool,
    /// It eases after where it wants to be. A focus ends that, whose own way onto the place and back is the ease, until the
    /// picture is on her again; who gives it back to her with no focus before has it trail on.
    trails: bool,
    /// Where the camera is to be, without its lead, and where it has eased to.
    wants: Vec2,
    eased: Vec2,
    /// The lead, the shake in it included.
    offset: Vec2,
    shaken_by: Vec2,
    shake: ViewShake,
    up_reach: f64,
    growth: LeadGrowth,
    limits: Option<Rect>,
    /// Half the ground the picture shows.
    half: Vec2,
    noted: Vec2,
    /// Where the last two steps ended, between which the picture is drawn.
    drawn: [Vec2; 2],
    travel: f64,
    grew: f64,
    /// The margin of a noted place that was handed in, `None` where the camera worked its own out.
    margin_given: Option<f64>,
}

impl Camera {
    /// One at rest over `place` whose lead grows by up to `growth` px.
    pub fn new(place: Vec2, growth: Vec2) -> Self {
        Self {
            on: On::Her,
            is_steady: false,
            trails: true,
            wants: place,
            eased: place,
            offset: Vec2::ZERO,
            shaken_by: Vec2::ZERO,
            shake: ViewShake::still(),
            up_reach: 0.0,
            growth: LeadGrowth::new(growth),
            limits: None,
            half: tuning::VIEW_HALF_EXTENT,
            noted: place,
            drawn: [place, place],
            travel: 0.0,
            grew: 0.0,
            margin_given: None,
        }
    }

    /// A camera that looks from the step's own place, which the old game took wherever it had no window: its recorded walks
    /// are seen by it. Replaces `Stroller.use_a_steady_camera()`.
    pub fn be_steady(&mut self, is_steady: bool) {
        self.is_steady = is_steady;
    }

    /// How far to each side of its middle the picture shows ground: the screen's own, told when the window changes.
    pub fn shows(&mut self, half: Vec2) {
        self.half = half;
    }

    /// The ground the picture may not leave, an interior's; `None` for the street.
    pub fn stays_within(&mut self, limits: Option<Rect>) {
        self.limits = limits;
    }

    /// Her step has moved her: the lead goes on by `delta` seconds.
    pub fn follow(&mut self, her: &Followed, delta: f64) {
        let eased = |since: f64| {
            let share = clampf(since / EASE_SECONDS, 0.0, 1.0);
            (share, smoothstep(0.0, 1.0, share))
        };
        match &mut self.on {
            On::Focus { from, to, since } => {
                *since += delta;
                self.wants = from.lerp(*to, eased(*since).1);
            }
            On::BackToHer { from, since } => {
                *since += delta;
                let (share, eased) = eased(*since);
                self.wants = from.lerp(her.place, eased);
                if share >= 1.0 {
                    // The picture of this step begins where the camera is as it is handed back, not where the last one ended.
                    self.ease(delta);
                    self.drawn[1] = self.middle();
                    self.rest_on(her.place);
                }
            }
            On::Her => {
                self.wants = her.place;
                self.lead(her, delta);
            }
        }
    }

    fn lead(&mut self, her: &Followed, delta: f64) {
        // The shake rides on the lead and is taken off again before the lead goes on, so that it never drags it.
        let shake = self.shake.step(delta);
        let share = clampf(delta * LEAD_EASE, 0.0, 1.0);
        self.up_reach = lerpf(
            self.up_reach,
            up_reach(her),
            clampf(delta * UP_REACH_EASE, 0.0, 1.0),
        );
        let goes = her.went.length() > tuning::WALK_SPEED * GOING_AT;
        let way = if goes {
            her.went.normalized()
        } else {
            Vec2::ZERO
        };
        self.growth.step(way, delta);
        let target = lead(her) + Vec2::new(0.0, -self.up_reach) + self.growth.offset();
        self.offset = (self.offset - self.shaken_by).lerp(target, share) + shake;
        self.shaken_by = shake;
    }

    /// Eases on by one step of `delta` seconds; a steady one, and one on its way to a hut or back, is where it wants to be.
    pub fn ease(&mut self, delta: f64) {
        if !self.trails || self.is_steady {
            self.eased = self.wants;
            return;
        }
        let share = f64::from(FOLLOWS as f32 * delta as f32);
        self.eased = (self.wants - self.eased) * share + self.eased;
    }

    /// Notes where the picture is, and how far the drawn one can stand off it.
    pub fn note(&mut self) {
        let place = self.middle();
        let travel = self.noted.distance_to(place);
        self.grew = maxf(travel - self.travel, 0.0);
        (self.travel, self.noted) = (travel, place);
        self.margin_given = None;
    }

    /// Notes `place` and `margin` as they are handed in, in place of following her and of [`Camera::note`]. The camera is
    /// left at rest over the place, without a lead, so the end of the step draws the picture there.
    pub fn note_at(&mut self, place: Vec2, margin: f64) {
        (self.wants, self.eased) = (place, place);
        (self.offset, self.shaken_by) = (Vec2::ZERO, Vec2::ZERO);
        (self.noted, self.margin_given) = (place, Some(margin));
    }

    /// The end of a step of `delta` seconds: it eases once more, and that is the place the picture is drawn toward.
    pub fn end_the_step(&mut self, delta: f64) {
        self.ease(delta);
        self.drawn = [self.drawn[1], self.middle()];
    }

    /// The middle of the picture: the eased place held within the limits, and the lead.
    fn middle(&self) -> Vec2 {
        let mut corner = Vec2::ZERO - self.half + self.eased;
        if let Some(limits) = self.limits {
            let size = self.half * 2.0;
            let held = |corner: f64, size: f64, low: f64, high: f64| {
                // The old engine kept a limit as a whole number.
                let (low, high) = (low.trunc(), high.trunc());
                if low > high - size {
                    (low + high - size) / 2.0
                } else if corner < low {
                    low
                } else if corner + size > high {
                    high - size
                } else {
                    corner
                }
            };
            corner = Vec2::new(
                held(corner.x(), size.x(), limits.position.x(), limits.end().x()),
                held(corner.y(), size.y(), limits.position.y(), limits.end().y()),
            );
        }
        self.half + (corner + self.offset)
    }

    /// The noted picture, with the ground the on-screen controls cover, for whoever asks what is in view.
    pub fn view(&self, covered: Option<[Rect; 2]>) -> SeenGround {
        SeenGround {
            picture: Rect::at(self.noted - self.half, self.half * 2.0),
            margin: self.margin(),
            covered,
        }
    }

    /// Where the camera looked from at the end of its last step.
    pub fn place(&self) -> Vec2 {
        self.noted
    }

    /// Where to draw the picture from, `between` of the way from the step before to the last one, 0 to 1.
    pub fn drawn_from(&self, between: f64) -> Vec2 {
        self.drawn[0].lerp(self.drawn[1], between)
    }

    /// How far the drawn picture can stand off [`Camera::place`] on each side, in px.
    pub fn margin(&self) -> f64 {
        let own = (self.travel + self.grew * GROWTH_WEIGHT) * TRAVEL_FACTOR + MARGIN_FLOOR;
        self.margin_given.unwrap_or(own)
    }

    /// Eases onto `point` from where the picture is; the lead ends there.
    pub fn focus_on(&mut self, point: Vec2) {
        let from = self.noted;
        self.on = On::Focus {
            from,
            to: point,
            since: 0.0,
        };
        self.trails = false;
        (self.offset, self.shaken_by) = (Vec2::ZERO, Vec2::ZERO);
        self.up_reach = 0.0;
        self.growth.forget();
        (self.wants, self.eased) = (from, from);
        self.drawn = [from, from];
    }

    /// Eases back to her from where the picture is.
    pub fn release(&mut self) {
        self.on = On::BackToHer {
            from: self.noted,
            since: 0.0,
        };
    }

    pub fn shake(&mut self, share: f64) {
        self.shake.start(share);
    }

    /// She was put down at `place` as a day begins: the picture is there at once, without a lead and at rest.
    pub fn put_down(&mut self, place: Vec2) {
        self.rest_on(place);
        (self.offset, self.shaken_by) = (Vec2::ZERO, Vec2::ZERO);
        self.shake = ViewShake::still();
        self.up_reach = 0.0;
        self.growth.forget();
        self.noted = self.middle();
        self.drawn = [self.noted, self.noted];
        (self.travel, self.grew) = (0.0, 0.0);
        self.margin_given = None;
    }

    fn rest_on(&mut self, place: Vec2) {
        self.on = On::Her;
        self.trails = true;
        (self.wants, self.eased) = (place, place);
    }

    /// She was put at `place` at once in the middle of a day: the picture follows by its own ease.
    pub fn went_to(&mut self, place: Vec2, delta: f64) {
        if self.on == On::Her {
            self.wants = place;
            self.ease(delta);
            self.drawn = [self.middle(), self.middle()];
        }
    }

    /// The lead stands as if she had walked the way she faces, for a picture that begins in the middle of a walk.
    pub fn rest_the_lead(&mut self, her: &Followed) {
        self.up_reach = up_reach(her);
        self.offset = lead(her) + Vec2::new(0.0, -self.up_reach);
    }

    /// The picture is over `place` with the lead it has, at once and at rest: none of it is on its way there.
    pub fn arrive_over(&mut self, place: Vec2) {
        self.rest_on(place);
        self.noted = self.middle();
        self.drawn = [self.noted, self.noted];
    }
}

/// Where the lead comes to rest for somebody facing `facing`, `up` px more straight up the screen.
fn lead_for(facing: Vec2, up: f64) -> Vec2 {
    Vec2::new(facing.x(), facing.y() * OBLIQUE_Y) * tuning::CAMERA_LOOK_AHEAD
        + Vec2::new(0.0, -up * share_up(facing))
}

/// The furthest the picture leads her going `way`, of length 1, once the part that grows is whole.
pub fn longest_lead_for(way: Vec2) -> Vec2 {
    lead_for(way, tuning::CAMERA_LOOK_AHEAD_UP) + lead_growth::furthest_for(way)
}

/// How much of the further reach up the screen a way takes: 1 straight up, none across or down.
fn share_up(facing: Vec2) -> f64 {
    let up = maxf(-facing.y(), 0.0);
    up * up
}

/// The lead without the further reach up: none until she has stepped, so that the picture stands still on her at first.
fn lead(her: &Followed) -> Vec2 {
    if her.has_stepped {
        lead_for(her.facing, 0.0)
    } else {
        Vec2::ZERO
    }
}

fn up_reach(her: &Followed) -> f64 {
    if her.has_stepped {
        tuning::CAMERA_LOOK_AHEAD_UP * share_up(her.facing)
    } else {
        0.0
    }
}

#[cfg(test)]
mod tests;
