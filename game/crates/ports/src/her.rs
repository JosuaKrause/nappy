//! Her: what the others read of her, and what is told to her.

use base::{GroundShape, HerGround, Vec2};
use rows::EventDef;
use std::rc::Rc;

/// Her as every other part reads her: a value made right after her own step and made again after orders were carried
/// out ([`crate::StepPart::HerOrders`]). Before her step the resistance and the day are handed the one of the step
/// before.
#[derive(Clone, Debug, PartialEq)]
pub struct HerNow {
    /// Where her feet are.
    pub place: Vec2,
    /// The way she and the stroller are turned, of length 1. A turn takes time, so this lags behind the keys.
    pub facing: Vec2,
    /// How fast she wants to go and where to, in px a second on the picture, before anything stops her.
    pub velocity: Vec2,
    /// How far she got in the last step over the step's length: shorter than `velocity` against a wall.
    pub went: Vec2,
    /// The way the keys or whoever leads her ask for, zero for none.
    pub steering: Vec2,
    /// The keys' own way, also while somebody else moves her.
    pub keys: Vec2,
    /// How much faster than a walk she is, 0 at a walk and 1 at a full run; what the baby's meter is charged by.
    pub run_excess: f64,
    /// The ground she and the stroller stand on together, for a car that asks whether it could touch her.
    pub ground: HerGround,
    /// Her own body, without the stroller.
    pub body: GroundShape,
    /// The stroller's body, `None` while the baby is on her arm.
    pub stroller: Option<GroundShape>,
    /// What moves her now.
    pub hold: HerHold,
    /// A door holds her, on her way in or before the boom: a man who would stop her waits outside.
    pub is_held_at_a_door: bool,
    /// The baby is on her arm and not in the stroller, as in the escape.
    pub is_carrying: bool,
    /// How often she was put down again since the day began; a checkpoint counts these.
    pub times_put_down: u32,
    /// Whether the baby is awake, as of the step before: the baby's meter steps after her.
    pub baby_is_awake: bool,
    /// What stands over her head.
    pub alert: Alert,
    /// She has moved by her own keys since the day began.
    pub has_stepped: bool,
}

/// Who moves her.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub enum HerHold {
    /// Her own keys.
    #[default]
    Free,
    /// She stands for as long as this many seconds more.
    Detained(f64),
    /// She walks this way at this many px a second and the keys are not asked.
    Led(Vec2, f64),
    /// She is inside a hut and not drawn.
    Hidden,
}

/// The mark over her head.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, PartialOrd, Ord)]
pub enum Alert {
    #[default]
    None,
    /// The ground she stands on is soon bad.
    Soon,
    /// The day ends here unless she moves.
    Now,
}

/// Who raised a mark over her head. Each raises and lowers its own alone, so that the crowd's lowers nothing of the
/// events'.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum AlertSource {
    Crowd,
    Events,
}

/// One thing told to her. Whoever wants something of her puts it on the [`HerOrders`] of the step; nobody reaches into
/// her. The old game's calls of `Stroller` from outside are these, one each.
#[derive(Clone, Debug, PartialEq)]
pub enum HerOrder {
    /// A push in px a second that runs out by itself. **The strongest wins**: a push takes the place of what is left of the
    /// last one only where it is longer, so a walker's nudge never undoes the shove of something larger.
    Shove(Vec2),
    /// She stands for this many seconds. A longer one under way is not cut short.
    Detain(f64),
    /// She is led this way at this speed until [`HerOrder::Release`].
    Lead(Vec2, f64),
    /// Whoever led or held her lets go.
    Release,
    /// She is at this place at once and her speed is gone; the camera goes with her by its own ease.
    TeleportTo(Vec2),
    /// She stands at a place as a day begins, turned this way, and the camera is there at once.
    ResetAt(Vec2, Vec2),
    /// She goes out of the picture, into a hut.
    HideForInspection,
    ShowAfterInspection,
    /// The camera looks here in place of ahead of her.
    FocusCameraOn(Vec2),
    ReleaseCameraFocus,
    /// The picture shakes, by this share of the most it may.
    ShakeTheView(f64),
    /// The mark over her head goes up for this many seconds.
    Warn(Alert, f64, AlertSource),
    /// The mark of this source alone comes down.
    StandDown(AlertSource),
    /// No mark is drawn, for a scene that has its own.
    MuteAlert(bool),
    /// How deep she stands in the dark of a doorway, 0 to 1.
    GoIntoTheDark(f64),
}

/// The orders of one step, in the order they were given. They are carried out at fixed places ([`crate::CITY_STEP`]): what
/// the events told her right after the events' step, before the crowd reads her, but where a door lets her out, which is
/// carried out on the spot ([`crate::EventsPart::Doors`]); and what the crowd told her right after the crowd's, so that
/// its mark stands over her in this step's picture. She reads a shove in her next step either way.
///
/// Every order is compared with the old game's ([`crate::fingerprint`]), since her place is given in those runs and a
/// wrong shove would be written over by the next given place.
pub type HerOrders = Vec<HerOrder>;

/// Carries orders out. Implemented by `her`; the root calls it at the places named above, and lends it to the manager's
/// doors, which need her new place at once.
pub trait TakesOrders {
    /// Every order in its turn; then what she is now.
    fn carry_out(&mut self, orders: &[HerOrder]) -> HerNow;
}

/// She as she is given, moved by the orders that move her at once; every order is written down.
#[derive(Clone, Debug)]
pub struct FakeHer {
    pub now: HerNow,
    pub taken: Vec<HerOrder>,
}

impl TakesOrders for FakeHer {
    fn carry_out(&mut self, orders: &[HerOrder]) -> HerNow {
        for order in orders {
            match order {
                HerOrder::TeleportTo(at) => self.now.place = *at,
                HerOrder::ResetAt(at, facing) => (self.now.place, self.now.facing) = (*at, *facing),
                HerOrder::Detain(seconds) => self.now.hold = HerHold::Detained(*seconds),
                HerOrder::Lead(way, speed) => self.now.hold = HerHold::Led(*way, *speed),
                HerOrder::Release => self.now.hold = HerHold::Free,
                HerOrder::HideForInspection => self.now.hold = HerHold::Hidden,
                _ => {}
            }
            self.taken.push(order.clone());
        }
        self.now.clone()
    }
}

/// What the baby's meter answers after its step.
#[derive(Clone, Debug, PartialEq)]
pub struct BabyNow {
    /// 0 to [`base::Tuning`]'s most.
    pub excitement: f64,
    pub sleepiness: f64,
    pub state: base::BabyState,
    pub is_asleep: bool,
    /// What came in on the last step, a second.
    pub incoming: f64,
    /// What went out on the last step, a second.
    pub decay: f64,
    /// What goes out where she stands if nothing comes in, a second.
    pub decay_rate: f64,
    /// How much of a source's cost reaches the meter now.
    pub sensitivity: f64,
    /// What she put on the meter herself today, by running.
    pub from_herself: f64,
    /// Why the baby does not get sleepier, a key of the texts; empty where it does.
    pub stall: &'static str,
}

/// What costs her, asked by the baby once a step and by the halo and the carets. The crowd's cars and walkers, the
/// events, the resistance's own: each part that owns such things implements it, and the root hands the baby all of
/// them in the order it lists them, which is the order the sum is taken in.
pub trait ExcitementSources {
    /// Every source that is on, in its owner's order.
    fn sources(&self) -> Vec<SourceId>;
    /// What the source gives at `at` now, a second, walls counted.
    fn contribution_at(&self, source: SourceId, at: Vec2) -> f64;
    /// What it will have netted her by the time it is past, if both go on as they do now. A caret and a halo are this
    /// number, so no second table of costs stands anywhere.
    fn expected_impact(&self, source: SourceId, her: &HerNow) -> f64;
    /// Whether its own way ends her day with her standing still.
    fn will_be_lethal(&self, source: SourceId, her: &HerNow) -> bool;
    /// Its row, `None` for one of the crowd.
    fn row_of(&self, source: SourceId) -> Option<Rc<EventDef>>;
}

/// One thing that costs her.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum SourceId {
    Event(facts::EventId),
    Crowd(crate::CrowdId),
    /// A bump's own short burst, by its number in the day.
    Bump(u32),
}

/// Sources that answer from a list: what each gives at every place, what it will net, whether it kills.
#[derive(Clone, Debug, Default)]
pub struct FakeSources(pub Vec<(SourceId, f64, f64, bool)>);

impl FakeSources {
    fn line(&self, source: SourceId) -> (SourceId, f64, f64, bool) {
        *self
            .0
            .iter()
            .find(|line| line.0 == source)
            .expect("a source of this fake")
    }
}

impl ExcitementSources for FakeSources {
    fn sources(&self) -> Vec<SourceId> {
        self.0.iter().map(|line| line.0).collect()
    }
    fn contribution_at(&self, source: SourceId, _at: Vec2) -> f64 {
        self.line(source).1
    }
    fn expected_impact(&self, source: SourceId, _her: &HerNow) -> f64 {
        self.line(source).2
    }
    fn will_be_lethal(&self, source: SourceId, _her: &HerNow) -> bool {
        self.line(source).3
    }
    fn row_of(&self, _source: SourceId) -> Option<Rc<EventDef>> {
        None
    }
}

impl HerNow {
    /// She as she stands at `place` and looks along `facing`, with no stroller and nothing on: what a test changes from.
    pub fn standing(place: Vec2, facing: Vec2) -> Self {
        let still = Vec2::new(0.0, 0.0);
        Self {
            place,
            facing,
            velocity: still,
            went: still,
            steering: still,
            keys: still,
            run_excess: 0.0,
            ground: HerGround::new(place),
            body: GroundShape::point(base::tuning::PLAYER_BODY_RADIUS),
            stroller: None,
            hold: HerHold::Free,
            is_held_at_a_door: false,
            is_carrying: false,
            times_put_down: 0,
            baby_is_awake: true,
            alert: Alert::None,
            has_stepped: true,
        }
    }
}
