//! Her: what the others read of her, and what is told to her.

use crate::{AllThatLands, Landed, Told};
use base::{GroundShape, HerGround, Rect, Vec2, eight_direction, sixteen_direction};
use facts::{CityNow, WorldMap};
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
    /// What holds, leads and hides her now.
    pub hold: HerHold,
    /// A hut has her inside and looks her over: a man who would stop her waits outside, and nobody bumps into her. **The
    /// events' manager fills it**, whose checkpoints alone know, in the value it hands round
    /// ([`crate::EventsPart::TellWhereSheIs`]). As `her` makes it and as every other part has it, it is `false`.
    pub is_held_at_a_door: bool,
    /// The baby is on her arm and not in the stroller, as in the escape.
    pub is_carrying: bool,
    /// How often she was put down again since the day began; a checkpoint counts these.
    pub times_put_down: u32,
    /// Whether the baby is awake now. The baby's meter steps after her, so this is made anew after its step
    /// ([`crate::StepPart::Baby`]); until then it is that of the step before.
    pub baby_is_awake: bool,
    /// What stands over her head.
    pub alert: Alert,
    /// She has moved by her own keys since the day began.
    pub has_stepped: bool,
}

/// What the keys and the touch buttons ask of her in this step. `controls` makes it, the root hands it to her step.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct HerKeys {
    /// The way on the picture, no longer than 1, zero for none.
    pub way: Vec2,
    pub runs: bool,
}

/// What keeps her from her own keys. Each comes and goes by itself, so more than one can hold at once: in a hut she is
/// detained and out of the picture, and one who is led is led on though she is detained.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct HerHold {
    /// Seconds she still stands and the keys are not asked, 0 for none.
    pub detained_for: f64,
    /// The way she is led and how fast, in px a second; `None` for nobody. Nothing solid stops her then.
    pub led: Option<(Vec2, f64)>,
    /// She is inside a hut and not drawn.
    pub is_hidden: bool,
}

impl HerHold {
    /// Her own keys move her.
    pub fn is_free(self) -> bool {
        self.detained_for <= 0.0 && self.led.is_none()
    }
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
    /// Whoever led her lets go, and her speed is gone. One who is detained stands out her time.
    Release,
    /// She is at this place at once and her speed is gone; the camera goes with her by its own ease.
    TeleportTo(Vec2),
    /// She stands at a place as a day begins, turned this way, and the camera is there at once.
    ResetAt(Vec2, Vec2),
    /// She stands behind the wall of this doorway, at this place, and is seen in it alone until her feet are past the
    /// wall's foot. She is not in the world yet; [`HerOrder::ResetAt`] puts her there.
    ComeFromBehind {
        doorway: Rect,
        inside: Vec2,
    },
    /// She goes out of the picture, into a hut.
    HideForInspection,
    /// She comes out of the hut and stands. **Whoever gives this order tells [`crate::Told::LetOutOfTheHold`] with it**, the
    /// events' manager at its doors: the on-screen controls hear of it by that line alone.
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

/// Her as a recorded walk had her right after her own step, handed in in place of what her keys' walk and her slide would
/// come to.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct HerPlaced {
    pub place: Vec2,
    pub facing: Vec2,
    pub velocity: Vec2,
    /// [`HerNow::run_excess`].
    pub run_excess: f64,
    /// [`HerSeen::stride`].
    pub stride: f64,
}

/// Puts her and her camera where a recorded walk had them, so that all else of a step can be held to the old game although
/// her own slide may end a last digit elsewhere. Implemented by `her`. The root asks it in place of her step at
/// [`crate::StepPart::Her`] and of the camera's note at [`crate::StepPart::CameraPlace`] when it plays a recording, and
/// hands her keys on as ever.
///
/// **Everything else of her step runs as in her own**: the hold, what is left of a shove and the mark over her run down.
/// What hangs on where she came from is worked out from where she stood, and a push under way counts into it, since a
/// recording has her place after the push.
pub trait TakesHerPlace {
    /// Her step of `delta` seconds with `keys` held, ending as `at` says.
    fn step_to(
        &mut self,
        delta: f64,
        keys: &HerKeys,
        world: &dyn WorldMap,
        at: &HerPlaced,
    ) -> HerNow;
    /// The camera looks from `place`, and the drawn one can stand `margin` off it: in place of following her and of
    /// reckoning the margin.
    fn note_the_camera_at(&mut self, place: Vec2, margin: f64);
}

/// She as she is given, moved by the orders that move her at once; every order is written down.
#[derive(Clone, Debug)]
pub struct FakeHer {
    pub now: HerNow,
    pub taken: Vec<HerOrder>,
    /// What the camera was last put at, `None` while nobody did.
    pub camera: Option<(Vec2, f64)>,
}

impl TakesHerPlace for FakeHer {
    fn step_to(
        &mut self,
        _delta: f64,
        _keys: &HerKeys,
        _world: &dyn WorldMap,
        at: &HerPlaced,
    ) -> HerNow {
        (self.now.place, self.now.facing) = (at.place, at.facing);
        (self.now.velocity, self.now.run_excess) = (at.velocity, at.run_excess);
        self.now.clone()
    }
    fn note_the_camera_at(&mut self, place: Vec2, margin: f64) {
        self.camera = Some((place, margin));
    }
}

impl TakesOrders for FakeHer {
    fn carry_out(&mut self, orders: &[HerOrder]) -> HerNow {
        for order in orders {
            match order {
                HerOrder::TeleportTo(at) => self.now.place = *at,
                HerOrder::ResetAt(at, facing) => (self.now.place, self.now.facing) = (*at, *facing),
                HerOrder::Detain(seconds) => {
                    let hold = &mut self.now.hold;
                    hold.detained_for = hold.detained_for.max(*seconds);
                }
                HerOrder::Lead(way, speed) => self.now.hold.led = Some((*way, *speed)),
                HerOrder::Release => self.now.hold.led = None,
                HerOrder::HideForInspection => self.now.hold.is_hidden = true,
                HerOrder::ShowAfterInspection => self.now.hold.is_hidden = false,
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
    /// 0 to [`base::tuning`]'s most.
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
    /// What she put on the meter herself by running and by standing in an alley: in the window the halo is colored by,
    /// and on the last step, a second, as it reached the meter.
    pub from_herself: f64,
    pub incoming_from_herself: f64,
    /// What went out in that same window, for the share of it each source is credited with.
    pub decay_lately: f64,
    /// Why the baby does not get sleepier, a key of the texts; empty where it does.
    pub stall: &'static str,
}

impl BabyNow {
    /// A baby that is awake with both meters empty and nothing coming in: what a test changes from.
    pub fn awake() -> Self {
        Self {
            excitement: 0.0,
            sleepiness: 0.0,
            state: base::BabyState::Awake,
            is_asleep: false,
            incoming: 0.0,
            decay: 0.0,
            decay_rate: 0.0,
            sensitivity: 1.0,
            from_herself: 0.0,
            incoming_from_herself: 0.0,
            decay_lately: 0.0,
            stall: "",
        }
    }
}

/// What would go out of the meter if `income` came in, a second, one entry for each `step` seconds. It keeps the old
/// order of adding, since a caret's height is compared. The old `Baby.decay_taken_over()`.
pub fn decay_taken_over(baby: &BabyNow, income: &[f64], step: f64) -> f64 {
    let goes_out = baby.decay_rate * step;
    let (mut bar, mut taken) = (baby.excitement, 0.0);
    for rate in income {
        let arriving = (rate + baby.incoming_from_herself) * step;
        taken += base::floats::minf(goes_out, bar + arriving);
        bar = base::floats::clampf(bar + arriving - goes_out, 0.0, base::tuning::METER_MAX);
    }
    taken
}

/// She as her look draws her, beside [`HerNow`]. `her` makes it once a step; `figures` draws from it.
#[derive(Clone, Debug, PartialEq)]
pub struct HerSeen {
    /// A tick's two places; a picture is drawn between them.
    pub place_before: Vec2,
    pub place: Vec2,
    /// The way of sixteen she and the stroller are drawn in, kept until she has turned well past it.
    pub way: u8,
    /// The way she is turned itself, of length 1: to which side the mark over the stroller moves, and whether up.
    pub facing: Vec2,
    /// How fast she is of a walk, 0 to 1.6, and whether that is a run.
    pub gait: f64,
    pub is_running: bool,
    /// How far she is in her steps, in shares of a cycle, since a walk and a run have cycles of different length and she
    /// goes from one into the other in mid-step; and what the last step took of it, for a picture between two steps
    /// ([`base::DrawnStep::between_ticks`]).
    pub stride: f64,
    pub covered_last_step: f64,
    /// How far her body goes on the ground while one cycle runs, in px, by which the picture is moved to keep her planted
    /// foot on its place.
    pub goes_in_a_cycle: Vec2,
    /// What the wheels rolled, in px.
    pub rolled: f64,
    pub is_the_father: bool,
    pub is_carrying: bool,
    /// Whether her body, and the stroller's, are drawn at all.
    pub is_shown: bool,
    /// What stands over the stroller of the baby, and over her, and the clock both flash by.
    pub cue: BabyCue,
    pub alert: Alert,
    pub alert_phase: f64,
    /// How far what hangs over her is gone into the dark, 0 to 1.
    pub in_the_dark: f64,
    /// She comes out through this doorway: she is seen in it alone.
    pub doorway: Option<Rect>,
}

/// What the ground she stands on does to the baby. The root makes it right before the baby's step for her place of now: in
/// the city by [`GroundForTheBaby::of_the_city`], in the escape's building by asking `escape-building`, which knows whose floor a tile is
/// and answers with one of the values below. Replaces what the baby asked `WorldContext`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct GroundForTheBaby {
    /// How many times as fast as on an ordinary street the excitement goes out of the meter.
    pub quiets: f64,
    /// How many times as fast it gets sleepy.
    pub lulls: f64,
    /// An alley puts a little on the meter all the time.
    pub is_an_alley: bool,
}

impl GroundForTheBaby {
    /// An ordinary street, and the building's floors and stairs.
    pub const ORDINARY: Self = Self {
        quiets: 1.0,
        lulls: 1.0,
        is_an_alley: false,
    };
    /// The building's lobby, where the baby quiets before the street, and its basement, where nothing goes out.
    pub const LOBBY: Self = Self {
        quiets: 3.8,
        ..Self::ORDINARY
    };
    pub const BASEMENT: Self = Self {
        quiets: 0.0,
        ..Self::ORDINARY
    };

    /// How many times as fast the excitement goes out on calm ground, in a pedestrian street, in an alley and by the main
    /// road, its sidewalks included.
    pub const QUIETS_ON_CALM_GROUND: f64 = 2.0;
    pub const QUIETS_IN_A_PRECINCT: f64 = 1.5;
    pub const QUIETS_IN_AN_ALLEY: f64 = 0.58;
    pub const QUIETS_BY_THE_MAIN_ROAD: f64 = 0.02;
    /// Taken on top while the resistance's package lies in the stroller, on every ground.
    pub const QUIETS_WITH_THE_PACKAGE: f64 = 0.5;

    /// What a place of the city does. Calm ground is asked first, then an alley, then the streets, of which a pedestrian one
    /// is stronger than the main road where the two cross. How fast it lulls goes by how many blocks the calm ground she is
    /// on has ([`base::tuning::sleepiness_calm_multiplier`]). Replaces `City.decay_multiplier()` and
    /// `City.sleepiness_multiplier()`.
    pub fn of_the_city(city: CityNow<'_>, at: Vec2, carries_the_package: bool) -> Self {
        let kind = city.tile_type_at_world(at);
        let is_calm = facts::map::tiles::Tile::is_calm(kind);
        let quiets = if is_calm {
            Self::QUIETS_ON_CALM_GROUND
        } else if facts::map::tiles::Tile::is_alley(kind) {
            Self::QUIETS_IN_AN_ALLEY
        } else {
            let tile = city.world_to_tile(at);
            let streets = [true, false].map(|vertical| city.map.street_kind_at(vertical, tile));
            if streets.contains(&base::StreetKind::Pedestrian) {
                Self::QUIETS_IN_A_PRECINCT
            } else if streets.contains(&base::StreetKind::Main) {
                Self::QUIETS_BY_THE_MAIN_ROAD
            } else {
                1.0
            }
        };
        let package = if carries_the_package {
            Self::QUIETS_WITH_THE_PACKAGE
        } else {
            1.0
        };
        let lulls = if is_calm {
            let block = city.map.lot_holding(at);
            base::tuning::sleepiness_calm_multiplier(city.map.calm_lot_blocks(block))
        } else {
            1.0
        };
        Self {
            quiets: quiets * package,
            lulls,
            is_an_alley: city.is_alley(at),
        }
    }
}

/// Which figure she is drawn as: `figures` picks its picture, and `her` counts its steps, so its cycles stand here.
/// Replaces those numbers of `parent_figure.gd`, `pushing_figure.gd` and `carrying_figure.gd`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct HerFigure {
    pub is_the_father: bool,
    /// The baby is on the arm: another figure, drawn in eight ways and not in sixteen.
    pub is_carrying: bool,
}

impl HerFigure {
    /// The unshortened ground of one cycle of two steps, in px.
    pub fn cycle(self, runs: bool) -> f64 {
        match (runs, self.is_carrying, self.is_the_father) {
            (false, _, false) => 47.022,
            (false, _, true) => 48.45,
            (true, false, _) => 76.364,
            (true, true, false) => 72.84,
            (true, true, true) => 75.05,
        }
    }
    /// The way it is drawn in for somebody turned to `facing`, with the one it was drawn in, `None` for one put down anew:
    /// of eight or of sixteen, and kept until she has turned well past it.
    pub fn way_after(self, last: Option<u8>, facing: Vec2) -> u8 {
        let way = match (self.is_carrying, last) {
            (false, None) => sixteen_direction::nearest(facing),
            (false, Some(last)) => sixteen_direction::update(i64::from(last), facing),
            (true, None) => eight_direction::nearest(facing),
            // The eight keep a way for a heading of no length, the sixteen have no such rule.
            (true, Some(last)) => eight_direction::update(i64::from(last), facing, 0.0),
        };
        way as u8
    }
}

/// The mark over the stroller.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum BabyCue {
    #[default]
    None,
    Unsettled,
    NearlyCrying,
    Asleep,
    Stirring,
}

/// Whether her picture lies over a place. Implemented by `figures`, which knows it; `day-flow` asks, whose door stands
/// open until nothing of her or the stroller is in it.
pub trait HerPicture {
    /// `between` is how far the picture is into the step, 0 to 1.
    fn covers(&self, her: &HerSeen, between: f64, area: Rect) -> bool;
}

/// She covers a square of this many px round her feet.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct FakeHerPicture(pub f64);

impl HerPicture for FakeHerPicture {
    fn covers(&self, her: &HerSeen, between: f64, area: Rect) -> bool {
        let at = her.place_before + (her.place - her.place_before) * between;
        let size = Vec2::new(self.0, self.0);
        Rect::at(at - size / 2.0, size).intersects(area)
    }
}

/// What costs her, asked by the baby once a step and by the halo and the carets. The crowd's cars and walkers, the
/// events, the resistance's own: each part that owns such things implements it, and the root hands the baby all of
/// them in the order it lists them, which is the order the sum is taken in.
pub trait ExcitementSources {
    /// Every source that is on, in its owner's order.
    fn sources(&self) -> Vec<SourceId>;
    /// Every source that gives anything at `at` now, with what it gives, a second, walls counted, in its owner's order. Of
    /// several barriers that count as one the strongest alone is among them, and stands last.
    fn sources_at(&self, world: &dyn WorldMap, at: Vec2) -> Vec<(SourceId, f64)>;
    /// The same for the halo, which goes round whatever is loud at `at` **also while a door holds her and nothing outside
    /// reaches her meter**: the guard who came after her keeps his rim until she is let out.
    fn loud_at(&self, world: &dyn WorldMap, at: Vec2) -> Vec<(SourceId, f64)> {
        self.sources_at(world, at)
    }
    /// She is inside something at `at`, a hut that is looking her over, and nothing outside its owner's list reaches her.
    fn holds_her_alone(&self, at: Vec2) -> bool {
        let _ = at;
        false
    }
    /// These points of the source reached her meter in this step. The baby says it of each source it charged, right after
    /// it did, so that the halo reads the cost the meter took. The owner tells it where that is the first of a pelican.
    fn take_what_landed(&mut self, source: SourceId, points: f64, told: &mut Vec<Told>);
    /// What it will net her by the time the next seconds are over, if both go on as they do now ([`crate::expected_impact`],
    /// which the owner calls with what it keeps of the source). A caret is this number, so no second table of costs stands
    /// anywhere. `at` is where she stands.
    fn expected_impact(
        &self,
        source: SourceId,
        world: &dyn WorldMap,
        at: Vec2,
        lands: Option<&AllThatLands>,
    ) -> f64;
    /// What it has put on her meter ([`ExcitementSources::take_what_landed`]), by which its halo is colored.
    fn landed(&self, source: SourceId) -> Landed;
    /// Another barrier that counts as one with it is stronger here: it gives nothing, has no halo and no cost ahead.
    fn is_outranked(&self, source: SourceId) -> bool {
        let _ = source;
        false
    }
    /// Adds what it will give her in each moment ahead to `series`, a second, one entry for each
    /// [`crate::AHEAD_IN_STEPS_OF`] seconds, before what the baby makes of it ([`crate::add_what_it_will_give`], which the
    /// owner calls). Nothing for one that is outranked.
    fn add_what_it_will_give(
        &self,
        source: SourceId,
        world: &dyn WorldMap,
        her: &HerNow,
        series: &mut [f64],
    );
    /// Whether its own way ends her day with her standing still.
    fn will_be_lethal(&self, source: SourceId, world: &dyn WorldMap, her: &HerNow) -> bool;
    /// Its row, `None` for one of the crowd.
    fn row_of(&self, source: SourceId) -> Option<Rc<EventDef>>;
}

/// What charges her at `at`: of all owners in the order they are listed, or of the first alone that holds her for itself.
/// The order is the one the sum is taken in. Replaces `ExcitementSources.all_at()`.
pub fn everything_at(
    owners: &[&dyn ExcitementSources],
    world: &dyn WorldMap,
    at: Vec2,
) -> Vec<(SourceId, f64)> {
    if let Some(alone) = owners.iter().find(|owner| owner.holds_her_alone(at)) {
        return alone.sources_at(world, at);
    }
    let all = owners.iter().map(|owner| owner.sources_at(world, at));
    all.flatten().collect()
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
    fn sources_at(&self, _world: &dyn WorldMap, _at: Vec2) -> Vec<(SourceId, f64)> {
        let gives = self.0.iter().map(|line| (line.0, line.1));
        gives.filter(|(_, gives)| *gives > 0.0).collect()
    }
    fn take_what_landed(&mut self, _source: SourceId, _points: f64, _told: &mut Vec<Told>) {}
    fn expected_impact(
        &self,
        source: SourceId,
        _world: &dyn WorldMap,
        _at: Vec2,
        _lands: Option<&AllThatLands>,
    ) -> f64 {
        self.line(source).2
    }
    fn landed(&self, _source: SourceId) -> Landed {
        Landed::default()
    }
    fn add_what_it_will_give(
        &self,
        source: SourceId,
        _world: &dyn WorldMap,
        _her: &HerNow,
        series: &mut [f64],
    ) {
        for moment in series {
            *moment += self.line(source).1;
        }
    }
    fn will_be_lethal(&self, source: SourceId, _world: &dyn WorldMap, _her: &HerNow) -> bool {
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
            hold: HerHold::default(),
            is_held_at_a_door: false,
            is_carrying: false,
            times_put_down: 0,
            baby_is_awake: true,
            alert: Alert::None,
            has_stepped: true,
        }
    }
}

#[cfg(test)]
mod tests;
