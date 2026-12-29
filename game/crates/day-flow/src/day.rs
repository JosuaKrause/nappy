//! A day in the flow: which moment it is in, its clock, how it ends, and the scenes at its two ends. **The moment is
//! one value** ([`Moment`]), and what follows from it (whether the day runs, what a stopped game still steps, whether
//! a pause may open) is answered from that. Replaces the phases of `src/day/day_controller.gd` and the order the old
//! `main.gd` ran a morning and a day's end in.

use crate::clock::Clock;
use crate::door::DoorOpening;
use crate::doorstep::DoorstepHold;
use crate::fade::{IN_SECONDS, MorningFade};
use crate::loss::{LossFraming, LossHold, LossMarks, LossView};
use crate::shot::{OpeningShot, ShotWay};
use crate::step_out::StepOut;
use crate::walk_in::EscapeWalkIn;
use base::{BabyState, CityExit, DayPhase, DayResult, Rect, RunTrace, TileType, Vec2};
use facts::{CityMap, CityNow, RunState, Today, TutorialRoute, WalkPlace};
use paint::DrawList;
use ports::{DayNow, FrontOrder, HeldGround, HerNow, HerOrder, HerPicture, HerSeen, Pause, Told};
use rows::{DaySpec, day_spec::Goal, texts};

/// What the run's flags say of every day (`--invincible`, `--daylight`).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct DayRules {
    /// Nothing but a win ends the day, and its clock stands.
    pub is_invincible: bool,
    /// The share of its light and of its clock a day starts with.
    pub daylight: f64,
}

/// What the day is told of the ground she walks: the map her front door is on, `None` on a walk that is not won there,
/// where neither home, the road nor calm ground is asked; and the day's tutorial route, `None` for a walk with none.
#[derive(Clone, Copy)]
pub struct Ground<'a> {
    pub home: Option<CityNow<'a>>,
    pub route: Option<&'a TutorialRoute>,
}

/// Which way the walk goes: putting the baby to sleep, or carrying her home asleep.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Leg {
    Out,
    Home,
}

/// The morning, from the world's standing until she is the player's. The day's clock does not run.
#[derive(Clone, Debug, PartialEq)]
pub struct Morning {
    /// A scene may put the baby to sleep before the day begins.
    leg: Leg,
    fade: Option<MorningFade>,
    shot: Option<OpeningShot>,
    /// Her walk, waiting inside until the door opens.
    walk: Option<StepOut>,
}

/// How a day ended: the value told to whoever runs it.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct DayOver {
    pub result: DayResult,
    /// What struck or caught her, as [`Told::HardFail`] names it; empty for every other end.
    pub cause: String,
    /// Which way out of the city she took, on a walk won at one.
    pub exit: Option<CityExit>,
}

impl DayOver {
    /// What the day's loss says before it is worded by its cause, empty for a win.
    pub fn loss_reason(&self) -> String {
        match self.result {
            DayResult::Won => String::new(),
            DayResult::LostTimeout => texts::DAY_LOST_DUSK.to_owned(),
            DayResult::LostCrying => texts::crying_reason("").to_owned(),
            DayResult::LostHardFail => texts::HARD_FAIL_TEXT
                .iter()
                .find(|(id, _)| *id == self.cause)
                .map_or(texts::DAY_LOST_DEFAULT, |&(_, line)| line)
                .to_owned(),
        }
    }
}

/// Which moment the day is in. **What is done once to an end moves the day on to the next of these**, so that asked
/// a second time it finds nothing to do: the calendar is charged once, one beat is held and one walk taken.
#[derive(Clone, Debug, PartialEq)]
pub enum Moment {
    Morning(Box<Morning>),
    Walking(Leg),
    /// Ended, and not yet settled ([`crate::finish_day`]).
    Ended(DayOver),
    /// Settled: what follows its end may begin.
    Settled(DayOver),
    /// Lost, and the beat on what did it runs.
    LossHeld(Box<(DayOver, LossHold, LossMarks)>),
    /// The beat ran out: the summary stands, and the view stays on what was lost to.
    LossShown(Box<(DayOver, LossHold)>),
    /// Won at a way out of the city, and walked on into it.
    WalkingIn(Box<(DayOver, EscapeWalkIn)>),
    /// She is in: the epilogue stands.
    WalkedIn(DayOver),
}

/// What the scenes of a day ask of the root or tell it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum SceneNews {
    /// Keep the crowd's cars off this ground.
    HoldCarsOn(HeldGround),
    /// The view stays where it is, for nobody knows how long: cars may come in everywhere until the next
    /// [`SceneNews::HoldCarsOn`].
    LetCarsIn,
    /// A press cut the shot to her door: what stood for its way goes, the cars in the picture and the walkers are
    /// set anew, before it is drawn.
    ShotCutToHerDoor,
    /// Her camera has the view back: what stood for the shot alone goes, and the cars out of sight are held.
    ShotOver,
    /// She is the player's: the day begins.
    DayBegins,
    /// The beat on the loss ran out: the summary may come up.
    LossShown,
    /// She is in the tunnel or across the bridge: the epilogue may come up.
    WalkedIn,
}

/// Where she stood at the last tick, so that an arrival is told once.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct StoodOn {
    a_road: bool,
    calm_ground: bool,
    place: WalkPlace,
}

impl StoodOn {
    fn at(at: Vec2, ground: Ground<'_>) -> Self {
        let Some(city) = ground.home else {
            return Self {
                a_road: false,
                calm_ground: false,
                place: WalkPlace::None,
            };
        };
        let tile = city.map.grid().tile_at(at);
        Self {
            a_road: facts::Tile::is_road(city.tile_type_at_world(at)),
            calm_ground: city.is_calm_zone(at),
            place: ground
                .route
                .map_or(WalkPlace::None, |route| route.place_at(city, tile)),
        }
    }
}

/// One day or section of the escape in the flow. The root makes it once the walk's world stands and she is put down,
/// and drops it for the next.
#[derive(Clone, Debug)]
pub struct Day {
    spec: DaySpec,
    clock: Clock,
    is_invincible: bool,
    stood_on: StoodOn,
    moment: Moment,
    /// Her door, from the morning it opened on: it shuts once she is clear of it, which may be after the day has begun.
    door: Option<DoorOpening>,
    doorstep: Option<DoorstepHold>,
    /// The window was left in the morning: the pause opens as play begins.
    owes_a_pause: bool,
}

impl Day {
    /// The walk `spec` describes, its clock started and her standing at `at`, in its morning.
    pub fn new(spec: DaySpec, rules: DayRules, at: Vec2, ground: Ground<'_>) -> Self {
        let clock = Clock::starting(spec.seconds_on_the_clock(), rules.daylight);
        Self {
            spec,
            clock,
            is_invincible: rules.is_invincible,
            stood_on: StoodOn::at(at, ground),
            moment: Moment::Morning(Box::new(Morning {
                leg: Leg::Out,
                fade: None,
                shot: None,
                walk: None,
            })),
            door: None,
            doorstep: None,
            owes_a_pause: false,
        }
    }

    pub fn spec(&self) -> &DaySpec {
        &self.spec
    }

    pub fn clock(&self) -> &Clock {
        &self.clock
    }

    pub fn moment(&self) -> &Moment {
        &self.moment
    }

    /// How it ended, `None` while it runs.
    pub fn over(&self) -> Option<&DayOver> {
        match &self.moment {
            Moment::Morning(_) | Moment::Walking(_) => None,
            Moment::LossHeld(held) => Some(&held.0),
            Moment::LossShown(shown) => Some(&shown.0),
            Moment::WalkingIn(walking) => Some(&walking.0),
            Moment::Ended(over) | Moment::Settled(over) | Moment::WalkedIn(over) => Some(over),
        }
    }

    /// The end that waits to be settled ([`crate::finish_day`]), `None` while the day runs and once it has been.
    pub fn end_to_settle(&self) -> Option<&DayOver> {
        match &self.moment {
            Moment::Ended(over) => Some(over),
            _ => None,
        }
    }

    /// Takes the end to settle it: there is one once.
    pub(crate) fn settle(&mut self) -> Option<DayOver> {
        let over = self.end_to_settle()?.clone();
        self.moment = Moment::Settled(over.clone());
        Some(over)
    }

    pub fn is_running(&self) -> bool {
        self.over().is_none()
    }

    pub fn phase(&self) -> DayPhase {
        match self.leg() {
            Some(Leg::Out) => DayPhase::Walking,
            Some(Leg::Home) => DayPhase::Returning,
            None => DayPhase::Over,
        }
    }

    /// What the screens, the log and the counts read of the day; `day` is the number they name it by.
    pub fn now(&self, day: u32) -> DayNow {
        DayNow {
            day,
            phase: self.phase(),
            is_running: self.is_running(),
            seconds_left: self.clock.seconds_left(),
            seconds_total: self.clock.seconds_total(),
            exit_taken: self.over().and_then(|over| over.exit),
        }
    }

    /// What a stopped game still steps for this day. A screen over the game stops more, which its owner says.
    pub fn pause(&self) -> Pause {
        match self.moment {
            Moment::Morning(_) => Pause::HerAndTheCity,
            Moment::Walking(_) => Pause::No,
            Moment::Ended(_)
            | Moment::Settled(_)
            | Moment::LossHeld(_)
            | Moment::LossShown(_)
            | Moment::WalkedIn(_) => Pause::Still,
            Moment::WalkingIn(_) => Pause::SheAlone,
        }
    }

    /// Whether Escape opens the pause, as far as the day's moment says: while she walks, over a brief before anything
    /// of its morning is under way, and over a won day's summary. Not under the fade, the shot or her door, over a loss,
    /// its beat or its summary, nor on the way out of the city and behind its epilogue. Which screen stands over an
    /// unbegun morning is the flow's ([`crate::RunFlow::takes_a_pause`]).
    pub fn takes_a_pause(&self) -> bool {
        match &self.moment {
            Moment::Walking(_) => true,
            Moment::Morning(morning) => {
                self.fade().is_none() && morning.shot.is_none() && self.door.is_none()
            }
            Moment::Ended(over) | Moment::Settled(over) => {
                over.result == DayResult::Won && over.exit.is_none()
            }
            Moment::LossHeld(_)
            | Moment::LossShown(_)
            | Moment::WalkingIn(_)
            | Moment::WalkedIn(_) => false,
        }
    }

    /// The window was left. Answers whether the pause opens now, which it does while she walks alone: no screen after
    /// an end is paused over. Left while the morning goes on, it opens as play begins ([`Day::take_the_owed_pause`]),
    /// and left before it began, behind the title or a brief, not at all.
    pub fn focus_lost(&mut self) -> bool {
        if let Moment::Morning(morning) = &self.moment {
            self.owes_a_pause |=
                self.fade().is_some() || morning.shot.is_some() || self.door.is_some();
        }
        matches!(self.moment, Moment::Walking(_))
    }

    pub fn take_the_owed_pause(&mut self) -> bool {
        std::mem::take(&mut self.owes_a_pause)
    }

    /// The day's own tick ([`ports::StepPart::Day`]): the clock, what ground she has come to, and whether she stands
    /// at her goal. Nothing outside the walk.
    pub fn tick(&mut self, delta: f64, at: Vec2, ground: Ground<'_>, told: &mut Vec<Told>) {
        let Moment::Walking(leg) = self.moment else {
            return;
        };
        if self.clock.run(delta, self.is_invincible) {
            self.end(DayResult::LostTimeout, "", None);
            return;
        }
        let before = std::mem::replace(&mut self.stood_on, StoodOn::at(at, ground));
        let now = self.stood_on;
        if now.a_road && !before.a_road {
            told.push(Told::RoadEntered);
        }
        if now.calm_ground && !before.calm_ground {
            told.push(Told::CalmGroundEntered);
        }
        if now.place != WalkPlace::None && now.place != before.place {
            told.push(Told::TutorialPlaceEntered(now.place));
        }
        match self.spec.goal_kind() {
            Goal::Home => {
                if leg == Leg::Home && is_home(ground, at) {
                    self.end(DayResult::Won, "", None);
                }
            }
            Goal::CityEdge => {
                if let Some(exit) = self.exit_at(at) {
                    self.end(DayResult::Won, "", Some(exit));
                }
            }
            // The building says when she is through ([`Day::reach_the_exit`]).
            Goal::ServiceExit => {}
        }
    }

    /// The building's service exit, reached, its fade over the screen.
    pub fn reach_the_exit(&mut self) {
        if self.spec.goal_kind() == Goal::ServiceExit {
            self.end(DayResult::Won, "", None);
        }
    }

    /// What of `told` turns the day: the baby sleeps, wakes or cries, or something struck or caught her. Heard before
    /// the next part of the step runs. `at` is where she stands.
    pub fn hear(
        &mut self,
        told: &Told,
        at: Vec2,
        ground: Ground<'_>,
        run: &mut RunState,
        trace: &mut RunTrace,
    ) {
        match told {
            Told::ReturnBegan => {
                if self.leg() != Some(Leg::Out) {
                    return;
                }
                // Where she was as the baby went under, which the city remembers for the days that come.
                if let Some(city) = ground.home
                    && facts::Tile::is_calm(city.tile_type_at_world(at))
                {
                    run.remember_where_she_settled(city.map.lot_holding(at), trace);
                }
                self.go(Leg::Home);
                // Asleep on the doorstep needs no lap of the block.
                if self.spec.goal_kind() == Goal::Home && is_home(ground, at) {
                    self.end(DayResult::Won, "", None);
                }
            }
            Told::BabyStateChanged(BabyState::Awake) => self.go(Leg::Out),
            Told::BabyStateChanged(BabyState::Crying) if !self.is_invincible => {
                self.end(DayResult::LostCrying, "", None);
            }
            Told::HardFail(cause) if !self.is_invincible => {
                self.end(DayResult::LostHardFail, cause, None);
            }
            _ => {}
        }
    }

    /// The title has been dismissed: the morning fade begins over it. A morning has one fade, so a press in it starts
    /// none again.
    pub fn fade_from_the_title(&mut self) {
        if let Moment::Morning(morning) = &mut self.moment {
            morning.fade.get_or_insert_with(MorningFade::default);
        }
    }

    /// The fade over the screen, from the title's press until the picture is whole.
    pub fn fade(&self) -> Option<&MorningFade> {
        match &self.moment {
            Moment::Morning(morning) => morning.fade.as_ref().filter(|fade| !fade.0.is_done()),
            _ => None,
        }
    }

    /// A picture `delta` seconds after the last: the fade goes on. True on the picture that reaches black, when the
    /// title closes and the morning is put up behind it.
    pub fn advance_the_fade(&mut self, delta: f64) -> bool {
        let Moment::Morning(morning) = &mut self.moment else {
            return false;
        };
        let Some(fade) = &mut morning.fade else {
            return false;
        };
        fade.0.advance(delta)
    }

    /// Day 1's morning: her `walk` waits inside while the view comes back along `line` from the park to `her_view`,
    /// the middle of what her camera shows, `picture` the ground it shows. The ground to keep cars off is asked for at
    /// once, since `her` already waits inside. A morning is opened once: nothing where a shot or her door is under way.
    pub fn open_with_a_shot(
        &mut self,
        walk: StepOut,
        line: &[Vec2],
        her_view: Vec2,
        picture: Rect,
        her: &HerNow,
        news: &mut Vec<SceneNews>,
    ) {
        let is_under_a_fade = self.fade().is_some();
        if let Moment::Morning(morning) = &mut self.moment
            && morning.shot.is_none()
            && self.door.is_none()
        {
            // The rest on the park is counted from the picture's being whole, so under a fade it waits for that.
            let whole_in = if is_under_a_fade { IN_SECONDS } else { 0.0 };
            let shot = OpeningShot::begin(line, her_view, whole_in, picture);
            news.extend(held_for_the_shot(Some(&walk), &shot, None, her));
            morning.shot = Some(shot);
            morning.walk = Some(walk);
        }
    }

    /// Every other morning at her door: it opens at once, and the day begins as she has stepped out. Nothing where a
    /// shot or her door is under way.
    pub fn open_the_door(&mut self, walk: StepOut, fronts: &mut Vec<FrontOrder>) {
        if let Moment::Morning(morning) = &self.moment
            && morning.shot.is_none()
            && self.door.is_none()
        {
            self.door = Some(DoorOpening::begin(walk, fronts));
        }
    }

    /// The opening shot while it runs.
    pub fn shot(&self) -> Option<&OpeningShot> {
        match &self.moment {
            Moment::Morning(morning) => morning.shot.as_ref(),
            _ => None,
        }
    }

    /// The opening shot stays where it is for the step that comes ([`OpeningShot::stay_for_a_step`]). Nothing without one.
    pub fn stay_on_the_shot_for_a_step(&mut self) {
        if let Moment::Morning(morning) = &mut self.moment
            && let Some(shot) = &mut morning.shot
        {
            shot.stay_for_a_step();
        }
    }

    /// The shot's way for the crowd, which seats its cars along it as the shot begins; `None` without a shot.
    pub fn way_of_the_shot(&self, her: &HerNow) -> Option<ShotWay> {
        let Moment::Morning(morning) = &self.moment else {
            return None;
        };
        let shot = morning.shot.as_ref()?;
        Some(shot.way(door_takes(morning.walk.as_ref(), her)))
    }

    /// She is the player's at once, on a walk that starts at no door. Nothing while a shot or her door is under way,
    /// which hands her over itself as she has stepped out.
    pub fn engage(&mut self, news: &mut Vec<SceneNews>) {
        if self.shot().is_none() && self.door.is_none() {
            self.hand_over(news);
        }
    }

    fn hand_over(&mut self, news: &mut Vec<SceneNews>) {
        let Moment::Morning(morning) = &self.moment else {
            return;
        };
        if morning.shot.is_some() {
            news.push(SceneNews::ShotOver);
        }
        self.moment = Moment::Walking(morning.leg);
        news.push(SceneNews::DayBegins);
    }

    /// A press: on the opening shot's way back the view cuts to her door, and at her door she is out at once. Nothing
    /// else takes one; the beat on a loss none.
    pub fn press(
        &mut self,
        her: &HerNow,
        orders: &mut Vec<HerOrder>,
        fronts: &mut Vec<FrontOrder>,
        news: &mut Vec<SceneNews>,
    ) {
        let Moment::Morning(morning) = &mut self.moment else {
            return;
        };
        let Some(shot) = &mut morning.shot else {
            return;
        };
        // Where cars were let in, those round her door go before anybody sees it.
        let held = shot
            .has_stayed()
            .then(|| held_for_the_shot(morning.walk.as_ref(), shot, self.door.as_ref(), her));
        if shot.cut_to_her_door() {
            news.extend(held.flatten());
            if let Some(fade) = &mut morning.fade {
                fade.0.skip();
            }
            news.push(SceneNews::ShotCutToHerDoor);
            if let Some(walk) = morning.walk.take() {
                self.door = Some(DoorOpening::begin(walk, fronts));
            }
        } else if self
            .door
            .as_mut()
            .is_some_and(|door| door.step_out_now(her, orders))
        {
            self.hand_over(news);
        }
    }

    /// The scenes that lead her ([`ports::StepPart::LedByAScene`]): out of her door, and on into the tunnel or over
    /// the bridge. Answers the height she is set on, where her walk came down.
    ///
    /// **The step in which her walk hands her over is the day's first**: the day's own tick stands before the scenes in
    /// a step and found a morning, so it is made here, over where she stands now.
    pub fn lead(
        &mut self,
        delta: f64,
        her: &HerNow,
        ground: Ground<'_>,
        orders: &mut Vec<HerOrder>,
        told: &mut Vec<Told>,
        news: &mut Vec<SceneNews>,
    ) -> Option<f64> {
        if let Moment::WalkingIn(walking) = &mut self.moment {
            if walking.1.step(her, orders) {
                self.moment = Moment::WalkedIn(walking.0.clone());
                news.push(SceneNews::WalkedIn);
            }
            return None;
        }
        let (stand_at, has_stepped_out) = self.door.as_mut()?.lead(delta, her, orders);
        if has_stepped_out {
            self.hand_over(news);
            let at = stand_at.map_or(her.place, |height| Vec2::new(her.place.x(), height));
            self.tick(delta, at, ground, told);
        }
        stand_at
    }

    /// The scenes over the world ([`ports::StepPart::Scenes`]): the door's open beat, the opening shot, the beat on
    /// a loss.
    pub fn scenes(
        &mut self,
        delta: f64,
        her: &HerNow,
        orders: &mut Vec<HerOrder>,
        fronts: &mut Vec<FrontOrder>,
        news: &mut Vec<SceneNews>,
    ) {
        if let Moment::LossHeld(held) = &mut self.moment {
            if held.1.step(delta, orders) {
                self.moment = Moment::LossShown(Box::new((held.0.clone(), held.1)));
                news.push(SceneNews::LossShown);
            }
            return;
        }
        // The shot looks at her door before it counts: the cars' ground goes by what is left as this step begins, and a
        // door the shot opens here is counted from the next one.
        let mut opens_with = None;
        if let Moment::Morning(morning) = &mut self.moment
            && let Some(shot) = &mut morning.shot
        {
            if shot.stays() {
                news.push(SceneNews::LetCarsIn);
            } else {
                news.extend(held_for_the_shot(
                    morning.walk.as_ref(),
                    shot,
                    self.door.as_ref(),
                    her,
                ));
            }
            if shot.step(delta) {
                opens_with = morning.walk.take();
            }
        }
        if self
            .door
            .as_mut()
            .is_some_and(|door| door.count(delta, her, orders))
        {
            self.hand_over(news);
        }
        if let Some(walk) = opens_with {
            self.door = Some(DoorOpening::begin(walk, fronts));
        }
    }

    /// Once a picture, after hers: the door shuts behind her.
    pub fn watch_the_door(
        &mut self,
        her: &HerSeen,
        between: f64,
        picture: &dyn HerPicture,
        doorway: Rect,
        fronts: &mut Vec<FrontOrder>,
    ) {
        if let Some(door) = &mut self.door {
            door.watch(her, between, picture, doorway, fronts);
        }
    }

    /// Nobody walks where she comes out: the doorstep is kept until she has walked off it.
    pub fn hold_the_doorstep(&mut self, map: &CityMap, today: &mut Today) {
        if let Some(hold) = &mut self.doorstep {
            hold.give_back(today);
        }
        self.doorstep = Some(DoorstepHold::over(map, today));
    }

    /// Where she stands, as play begins and in each step of it.
    pub fn watch_the_doorstep(&mut self, map: &CityMap, today: &mut Today, at: Vec2) {
        if let Some(hold) = &mut self.doorstep {
            hold.watch_her(map, today, at);
        }
    }

    /// A lost day's beat begins, `cause` the one thing that did it where one did. Nothing on a day that is not lost,
    /// before its end is settled, or a second time. Asked behind this step's [`Day::scenes`], which counts the beat's
    /// time from the next step on.
    pub fn hold_the_loss(
        &mut self,
        framing: LossFraming,
        cause: Option<ports::SourceId>,
        orders: &mut Vec<HerOrder>,
    ) {
        let Moment::Settled(over) = &self.moment else {
            return;
        };
        if over.result == DayResult::Won {
            return;
        }
        let held = (
            over.clone(),
            LossHold::begin(framing, orders),
            LossMarks { cause },
        );
        self.moment = Moment::LossHeld(Box::new(held));
    }

    /// The beat on the loss while it runs: what it takes off the screen.
    pub fn loss_marks(&self) -> Option<LossMarks> {
        match &self.moment {
            Moment::LossHeld(held) => Some(held.2),
            _ => None,
        }
    }

    pub fn loss_hold(&self) -> Option<&LossHold> {
        match &self.moment {
            Moment::LossHeld(held) => Some(&held.1),
            _ => None,
        }
    }

    /// The view the beat holds in place of her camera's, while it runs and behind the screen after it.
    pub fn framed(&self, between: f64) -> Option<LossView> {
        match &self.moment {
            Moment::LossHeld(held) => Some(held.1.drawn_from(between)),
            Moment::LossShown(shown) => Some(shown.1.drawn_from(between)),
            _ => None,
        }
    }

    /// The screen turned: the beat's framing is worked out again, during it and behind the screen after it.
    pub fn screen_turned(&mut self, turned: f64, view_size: Vec2) {
        match &mut self.moment {
            Moment::LossHeld(held) => held.1.turn(turned, view_size),
            Moment::LossShown(shown) => shown.1.turn(turned, view_size),
            _ => {}
        }
    }

    /// The city's section, won at a way out and settled: she is walked on into it, led in this step already. Asked
    /// behind this step's [`Day::lead`], which runs the walk from the next step on. Nothing a second time.
    pub fn walk_into_the_way_out(&mut self, her: &HerNow, orders: &mut Vec<HerOrder>) {
        let Moment::Settled(over) = &self.moment else {
            return;
        };
        let Some(exit) = over.exit else {
            return;
        };
        let Some(&threshold) = self.spec.exit_points().get(&exit) else {
            return;
        };
        let walk = EscapeWalkIn::begin(exit, threshold, self.spec.exit_row_px(), her, orders);
        self.moment = Moment::WalkingIn(Box::new((over.clone(), walk)));
    }

    /// The morning's cover and the beat on a loss, over the world's `view` and the whole `screen`.
    pub fn draw(&self, view: Rect, screen: Rect, list: &mut DrawList) {
        if let Some(hold) = self.loss_hold() {
            hold.draw(view, screen, list);
        }
        if let Some(fade) = self.fade() {
            fade.draw(screen, list);
        }
    }

    fn leg(&self) -> Option<Leg> {
        match &self.moment {
            Moment::Morning(morning) => Some(morning.leg),
            Moment::Walking(leg) => Some(*leg),
            _ => None,
        }
    }

    fn go(&mut self, to: Leg) {
        match &mut self.moment {
            Moment::Morning(morning) => morning.leg = to,
            Moment::Walking(leg) => *leg = to,
            _ => {}
        }
    }

    /// Ends a day that runs; one that is over stays as it ended.
    fn end(&mut self, result: DayResult, cause: &str, exit: Option<CityExit>) {
        if self.is_running() {
            self.moment = Moment::Ended(DayOver {
                result,
                cause: cause.to_owned(),
                exit,
            });
        }
    }

    /// The way out of the city she stands on the threshold of: within half the last row's depth of it along the road
    /// and half the road's width across.
    fn exit_at(&self, at: Vec2) -> Option<CityExit> {
        let half_width = self.spec.exit_road_px() * 0.5;
        let half_row = self.spec.exit_row_px() * 0.5;
        self.spec
            .exit_points()
            .iter()
            .find(|&(_, &point)| {
                let away = at - point;
                away.x().abs() <= half_width && away.y().abs() <= half_row
            })
            .map(|(&exit, _)| exit)
    }
}

/// The ground the shot keeps cars off as it stands, by what her door still takes: the whole sequence while she waits
/// (`walk`), its rest once it runs (`door`).
fn held_for_the_shot(
    walk: Option<&StepOut>,
    shot: &OpeningShot,
    door: Option<&DoorOpening>,
    her: &HerNow,
) -> Option<SceneNews> {
    let takes = door_takes(walk, her);
    let has_left = door.map_or(0.0, |door| door.seconds_until_she_steps_out(her));
    shot.held_ground(takes, has_left).map(SceneNews::HoldCarsOn)
}

/// The seconds her door's whole sequence will take while her `walk` waits inside.
fn door_takes(walk: Option<&StepOut>, her: &HerNow) -> f64 {
    walk.map_or(0.0, |walk| DoorOpening::takes(walk, her))
}

fn is_home(ground: Ground<'_>, at: Vec2) -> bool {
    ground
        .home
        .is_some_and(|city| city.tile_type_at_world(at) == TileType::Home)
}

#[cfg(test)]
mod tests;
