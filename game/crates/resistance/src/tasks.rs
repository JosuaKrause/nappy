//! **The day's one task**: a chalk mark on offer from the dawn, or the last night's front door, and who stands guard over
//! it. From day 6 every day has one step on offer or none; a day without one is walked as if the resistance were not
//! there.
//!
//! The day's draws come from one stream of its own, so the same run offers the same mark behind the same guard on every
//! try of a day, whatever else the day draws.
//!
//! **What is on offer is one value** ([`OnOffer`]), never a step beside flags that say how far she is: the place she is
//! sent to, how it is touched and which step it is change together or not at all.
//!
//! **A walked step asks three things, in the root's order**: [`ResistanceTasks::step`] (the mark that moves, the thing
//! the task rides on), [`ResistanceTasks::touch`] once she has moved, and [`ResistanceTasks::carry_out_the_touch`] for
//! what a completed place does.
//!
//! A task whose place has rules of its own hangs in as a [`Task`] by a line of the table [`TASKS`].
//!
//! Replaces `src/resistance/resistance_director.gd` and `src/resistance/contact_point.gd`.

mod alley;
mod arrow;
mod burnt_door;
mod contact;
mod district_door;
mod errand;
mod guard;
mod kept;
mod look_alikes;
mod mark;
mod mast;
mod near;
mod neighbor_walks_home;
mod pick;
mod pinned;
mod pursuers;
mod roadblock;
mod swing;
mod warnings;
mod way;

use crate::ResistanceHappenings;
use base::{Cell, Random, Vec2, run_trace, words};
use facts::{ChalkMarks, EventId, RegionPlan, RunNews};
use mark::Notice;
use pinned::OfAScene;
use ports::{
    AroundHer, ConfirmsAWay, Cordon, EventPhase, EventWord, KeptWalk, LiveEvents, SendAsk,
    SendsToHer, Sent, StartRule, SweptWalks, Told, WayOnFoot,
};
use pursuers::Pursuers;
use rows::resistance_steps::{self, Step, TargetKind};
use way::Ways;

pub use contact::Touch;
pub use guard::MARK_GUARD_WITHIN;
pub use pinned::PinnedTask;
pub use warnings::ResistanceWarnings;

/// How far from her middle a bare place is touched, in px: a chalk mark, and what stands on no body.
const REACH: f64 = 36.0;

/// The first day a mark is guarded, and so the first with any task at all.
const FIRST_GUARDED_DAY: i64 = 6;

/// The step she is offered, whole.
#[derive(Clone, Debug)]
pub struct OnOffer {
    pub step: Step,
    /// Where it stands: the mark on its tile, the door on its front.
    pub at: Vec2,
    /// The tile she is sent to for it, which a way from home was confirmed to.
    pub ground: Cell,
    /// How near her middle has to come, in px, where nothing else says how it is touched.
    pub reach: f64,
    pub touch: Touch,
    /// The thing it rides on, and where it stands from it.
    pub rider: Option<EventId>,
    pub off_the_rider: Vec2,
}

impl OnOffer {
    /// The offer of a bare place: nothing carries it.
    pub fn of_a_place(step: Step, at: Vec2, ground: Cell, touch: Touch, reach: f64) -> Self {
        Self {
            step,
            at,
            ground,
            reach,
            touch,
            rider: None,
            off_the_rider: Vec2::ZERO,
        }
    }
}

/// What the tasks are lent besides what everybody is lent who sends things to her ([`AroundHer`]).
pub struct ForTheTask<'a> {
    pub confirms: &'a mut dyn ConfirmsAWay,
    /// Who draws the ground round her at once, and lays a row on her way.
    pub sender: &'a mut dyn SendsToHer,
    /// Day 12's park is taken in the middle of what its swing does.
    pub happenings: &'a mut ResistanceHappenings,
    pub cordon: &'a mut dyn Cordon,
    /// Every tile's walk home, for day 10's neighbor: with the roads left out, and over them.
    pub neighbors_walks: [&'a mut dyn KeptWalk; 2],
    /// The day's districts, whose doors are day 9's task; `None` before they are walled.
    pub districts: Option<&'a RegionPlan>,
    /// The red arrow's sweeps, kept from day to day: two from every place that answers the task, of which one is read while
    /// the other is under way, and two from the place it points at.
    pub sweeps: [[&'a mut dyn SweptWalks; 2]; 2],
}

/// All that a task's own rules ask with, lent for one call.
struct Lent<'l, 'a, 'b> {
    around: &'l mut AroundHer<'a>,
    task: &'l mut ForTheTask<'b>,
    chance: &'l mut Random,
    ways: &'l mut Ways,
    pursuers: &'l mut Pursuers,
    scene: &'l mut OfAScene,
    day: i64,
}

/// **A task whose place has rules of its own**, with what it keeps while the day lasts. It is made as its mark is read.
trait Task {
    /// Places the task of the mark she has just read at `mark`, `None` where it has nowhere to go today.
    fn place(&mut self, step: &Step, mark: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<OnOffer>;
    /// It is told of as on offer: who guards it is set now.
    fn is_told_of(&mut self, _offer: &OnOffer, _lent: &mut Lent<'_, '_, '_>) {}
    /// A step while it is on offer: which of several things she is at, and which the arrow points at.
    fn step(&mut self, _delta: f64, _offer: &mut OnOffer, _lent: &mut Lent<'_, '_, '_>) {}
    /// The thing in the street the red arrow ends on, where that need not be the one the place rides on.
    fn arrow(&self) -> Option<EventId> {
        None
    }
    /// Why it is lost in this step, for a task with an end of its own.
    fn why_lost(&mut self, _offer: &OnOffer, _around: &AroundHer<'_>) -> Option<&'static str> {
        None
    }
    /// What doing it changes, beside what every step's completion does.
    fn done(&mut self, _offer: &OnOffer, _lent: &mut Lent<'_, '_, '_>) {}
    /// A step after it is done or lost: whoever has still to go.
    fn after(&mut self, _delta: f64, _lent: &mut Lent<'_, '_, '_>) {}
    /// The door the task asks her to cross, where her crossing at `at`, going along `axis`, is of that one.
    fn door_crossed(&self, _at: Vec2, _axis: Vec2, _around: &AroundHer<'_>) -> Option<Vec2> {
        None
    }
}

/// One line of the table of tasks: which steps it is of, and how its task is made.
struct TaskLine {
    is_of: fn(&Step) -> bool,
    make: fn() -> Box<dyn Task>,
}

/// The tasks with rules of their own. A task no line is of has no place, so reading its mark leaves the day without one.
const TASKS: &[TaskLine] = &[
    TaskLine {
        is_of: |step| step.target_kind() == TargetKind::Event && !step.is_a_guarded_band,
        make: || Box::new(errand::Errand::default()),
    },
    TaskLine {
        is_of: |step| step.target_kind() == TargetKind::Scar,
        make: || Box::new(burnt_door::BurntDoor),
    },
    TaskLine {
        is_of: |step| step.target_kind() == TargetKind::Door,
        make: || Box::new(district_door::DistrictDoor::default()),
    },
    TaskLine {
        is_of: |step| step.target_kind() == TargetKind::Neighbor,
        make: || Box::new(neighbor_walks_home::NeighborWalksHome::default()),
    },
    TaskLine {
        is_of: |step| step.target_kind() == TargetKind::Mast,
        make: || Box::new(mast::Mast::default()),
    },
    TaskLine {
        is_of: |step| step.target_kind() == TargetKind::ParkSwing,
        make: || Box::new(swing::Swing),
    },
    TaskLine {
        is_of: |step| step.is_a_guarded_band,
        make: || Box::new(roadblock::Roadblock::default()),
    },
];

/// Where the day's step stands. **One value**: she is offered one place or none, and it is open, touched or done.
#[derive(Clone, Debug, Default)]
enum Today {
    #[default]
    Nothing,
    /// On offer, and how long it has been in seconds, which the mark's picture pulses by.
    Open {
        offer: OnOffer,
        pulsed: f64,
    },
    /// She touched it in this step: what that does is still to be carried out.
    Touched(OnOffer),
    Done(OnOffer),
}

/// The resistance's task of the day that is walked.
#[derive(Default)]
pub struct ResistanceTasks {
    /// The tasks with rules of their own.
    lines: &'static [TaskLine],
    /// How far from a mark its guard stands at the most, in px.
    mark_guards_within: f64,
    /// The day's task from the step its mark is read in.
    task: Option<Box<dyn Task>>,
    day: i64,
    /// The day's own stream, none before a day has begun.
    chance: Option<Random>,
    today: Today,
    /// Where the mark she read stands, with her line under it, until the day ends.
    read_mark: Option<Vec2>,
    notice: Notice,
    /// The robber who waits by the mark.
    guard: Option<EventId>,
    ways: Ways,
    /// She crossed the day's door under its boom, so its own guard is after her already.
    under_the_boom: bool,
    /// Who was sent after her for what she did.
    pursuers: Pursuers,
    /// Where a mark may stand on the day, made as a day with a mark begins. **A day's repaint moves some of them**, so
    /// they are the day's and not the laid city's.
    marks: Option<ChalkMarks>,
    /// What a staged scene pinned, and why it cannot have it. Nothing on a day.
    scene: OfAScene,
}

impl ResistanceTasks {
    pub fn new() -> Self {
        Self::with(TASKS)
    }

    fn with(lines: &'static [TaskLine]) -> Self {
        Self {
            lines,
            mark_guards_within: MARK_GUARD_WITHIN,
            ..Self::default()
        }
    }

    /// The same with the guard of a mark no farther from it than `px`, where that is not the game's own
    /// [`MARK_GUARD_WITHIN`]: what a walk was recorded with that is played again.
    #[must_use]
    pub fn with_mark_guards_within(mut self, px: f64) -> Self {
        self.mark_guards_within = px;
        self
    }

    /// Nothing of the day before is left.
    fn forget_the_day(&mut self) {
        *self = Self::with(self.lines).with_mark_guards_within(self.mark_guards_within);
    }

    /// Begins `day`: puts the package down, chooses the day's step by what the run did, failed and left on the days
    /// before, places it and sets its guard.
    ///
    /// The root calls this after [`crate::ResistanceHappenings::begin_day`], since both put things into the street and the
    /// order they come in is the order the day keeps them in.
    pub fn begin_day(
        &mut self,
        day: i64,
        around: &mut AroundHer<'_>,
        confirms: &mut dyn ConfirmsAWay,
    ) {
        self.forget_the_day();
        self.offer_the_days_step(day, None, around, confirms);
    }

    /// Begins the task of a staged scene on `day`: the day's own, but that its mark stands where the scene has it, unread,
    /// and that the neighbor sets out from where it says. **Nothing is moved to make it fit**: the answer is all that may
    /// not stand as it is asked for, and nothing once the mark, or the task of a day without one, is on offer.
    ///
    /// The task behind the mark is placed as on a day, once she has read it. What that refuses is told by
    /// [`ResistanceTasks::refusals`].
    pub fn begin_in_a_scene(
        &mut self,
        day: i64,
        pinned: PinnedTask,
        around: &mut AroundHer<'_>,
        confirms: &mut dyn ConfirmsAWay,
    ) -> Vec<String> {
        self.forget_the_day();
        self.scene = OfAScene::with(pinned.neighbor);
        self.offer_the_days_step(day, pinned.mark, around, confirms);
        let mut refused = self.refusals().to_vec();
        if refused.is_empty() && self.on_offer().is_none() {
            refused.push(format!(
                "setup.task: day {day}'s task has nowhere to go in this scene"
            ));
        }
        refused
    }

    /// Why a staged scene cannot have what it pinned, so far.
    pub fn refusals(&self) -> &[String] {
        self.scene.refusals()
    }

    fn offer_the_days_step(
        &mut self,
        day: i64,
        pinned_mark: Option<Vec2>,
        around: &mut AroundHer<'_>,
        confirms: &mut dyn ConfirmsAWay,
    ) {
        self.day = day;
        let mut chance = around.run.day_rng(day, "resistance");
        // A try of a day begins without the package, the first and each one after a lost nerve.
        around.run.resistance_mut().put_down_package();
        let steps = resistance_steps::all();
        let resistance = around.run.resistance();
        let step = resistance_steps::for_day(
            day,
            resistance.completed_steps(),
            resistance.failed_steps(),
            around.run.sabotage_available(),
            &steps,
        );
        if let Some(step) = step {
            self.offer_at_dawn(step, pinned_mark, &mut chance, around, confirms);
        }
        self.chance = Some(chance);
    }

    fn offer_at_dawn(
        &mut self,
        step: Step,
        pinned_mark: Option<Vec2>,
        chance: &mut Random,
        around: &mut AroundHer<'_>,
        confirms: &mut dyn ConfirmsAWay,
    ) {
        if step.is_pickup {
            self.marks = around.on.ground.city().map(ChalkMarks::of);
        }
        let placed = if let (Some(at), Some(marks)) = (pinned_mark, &self.marks) {
            let (ways, scene) = (&mut self.ways, &mut self.scene);
            pinned::place_the_mark(&step, at, marks, (ways, scene), around, confirms)
        } else {
            let tiles = self.marks.as_ref().map_or(&[][..], ChalkMarks::tiles);
            place_at_dawn(&step, tiles, chance, &mut self.ways, around, confirms)
        };
        let Some(offer) = placed else {
            // Nowhere to go in this city: the day has no task.
            return;
        };
        tell_it_is_on_offer(&offer, &self.ways, around);
        if let Some(marks) = &self.marks
            && self.day >= FIRST_GUARDED_DAY
        {
            let clear = guard::ClearOf::TheDoor;
            self.guard =
                guard::set_over_the_mark(marks, offer.at, clear, self.mark_guards_within, around);
        }
        if step.is_pickup {
            keep_ways_ahead(&step, around);
        }
        self.today = Today::Open { offer, pulsed: 0.0 };
    }

    /// The resistance's part of a walked step, before she moves in it: the thing the day's place rides on may be gone,
    /// and a mark she has not noticed may move.
    pub fn step(&mut self, delta: f64, around: &mut AroundHer<'_>, lent: &mut ForTheTask<'_>) {
        let Today::Open { offer, .. } = &mut self.today else {
            if let (Some(task), Some(chance)) = (&mut self.task, &mut self.chance) {
                let mut lent = Lent {
                    around,
                    task: lent,
                    chance,
                    ways: &mut self.ways,
                    pursuers: &mut self.pursuers,
                    scene: &mut self.scene,
                    day: self.day,
                };
                task.after(delta, &mut lent);
            }
            return;
        };
        if let Some(rider) = offer.rider
            && contact::there(around, rider).is_none()
        {
            let index = offer.step.index;
            self.expire(
                index,
                "lost its contact when the thing it rode on finished",
                around,
            );
            return;
        }
        if let Some(task) = &mut self.task
            && let Some(why) = task.why_lost(offer, around)
        {
            let index = offer.step.index;
            self.expire(index, why, around);
            return;
        }
        if offer.step.is_pickup {
            self.watch_the_mark(delta, around, lent.confirms);
        } else if let (Some(task), Some(chance)) = (&mut self.task, &mut self.chance) {
            let mut lent = Lent {
                around,
                task: lent,
                chance,
                ways: &mut self.ways,
                pursuers: &mut self.pursuers,
                scene: &mut self.scene,
                day: self.day,
            };
            task.step(delta, offer, &mut lent);
        }
    }

    /// A warning delivered late is not a warning: the step is failed, and gone for the rest of the run.
    fn expire(&mut self, index: i64, why: &str, around: &mut AroundHer<'_>) {
        let line = format!("step {index} {why}; the contact is gone");
        around.trace.note("contact", line);
        let mut news = Vec::new();
        around.run.fail_resistance_step(index, &mut news);
        tell_the_news(&news, around);
        self.today = Today::Nothing;
    }

    fn watch_the_mark(
        &mut self,
        delta: f64,
        around: &mut AroundHer<'_>,
        confirms: &mut dyn ConfirmsAWay,
    ) {
        if self.notice.is_seen() {
            return;
        }
        let Today::Open { offer, .. } = &mut self.today else {
            return;
        };
        let (at, index) = (offer.at, offer.step.index);
        let in_view = around.view.sees(at);
        if self.notice.look(delta, at, around.her.place, in_view) {
            around.on.told.push(Told::ResistanceMarkSeen(number(index)));
            let tile = run_trace::tile(around.on.ground.world_to_tile(at));
            let line = format!("step {index} seen at {tile} after 1.0s within 150px");
            around.trace.note("contact", line);
            return;
        }
        // While she looks it stays where it is.
        if matches!(self.notice, Notice::Looking(_)) {
            return;
        }
        let Some(marks) = &self.marks else {
            return;
        };
        let Some(new_place) =
            mark::where_it_goes(marks, at, self.guard, self.mark_guards_within, around)
        else {
            return;
        };
        let old = around.on.ground.world_to_tile(at);
        let new = around.on.ground.world_to_tile(new_place);
        let stands = self.ways.lead_to(
            new,
            WayOnFoot::Open,
            &mut |around| mark::nothing_stands_on(around, new),
            around,
            confirms,
        );
        if !stands {
            let line = format!(
                "step {index} stays at {}: no way stands to {} over ground that has drawn",
                run_trace::tile(old),
                run_trace::tile(new)
            );
            around.trace.note("contact", line);
            return;
        }
        offer.at = new_place;
        let line = format!(
            "step {index} moved to {}: never seen at {}",
            run_trace::tile(new),
            run_trace::tile(old)
        );
        around.trace.note("contact", line);
        if self.day < FIRST_GUARDED_DAY {
            return;
        }
        if let Some(robber) = self.guard.take()
            && contact::there(around, robber).is_some()
        {
            let her = Some(around.her);
            around
                .events
                .tell(&mut around.on, her, robber, EventWord::TakeAway);
        }
        self.guard = guard::set_over_the_mark(
            marks,
            new_place,
            guard::ClearOf::Her,
            self.mark_guards_within,
            around,
        );
    }

    /// Whether she touches the day's place in this step, from her place of now. The place goes with what it rides on.
    pub fn touch(&mut self, delta: f64, around: &AroundHer<'_>) {
        let Today::Open { offer, pulsed } = &mut self.today else {
            return;
        };
        *pulsed += delta;
        if let Some(rider) = offer.rider {
            let Some(event) = contact::there(around, rider) else {
                return;
            };
            offer.at = event.place + offer.off_the_rider;
        }
        if contact::completes(
            around,
            &offer.step,
            offer.touch,
            offer.at,
            offer.reach,
            offer.rider,
            around.her.place,
        ) {
            self.today = Today::Touched(offer.clone());
        }
    }

    /// She crossed a door of the districts at `at`, going along `axis`, let through after an inspection where `inspected`:
    /// day 9's task is done where it is that door. The root says it for each crossing told
    /// ([`Told::DoorCrossed`]) and carries out the touch right after.
    pub fn crossed_a_door(
        &mut self,
        at: Vec2,
        axis: Vec2,
        inspected: bool,
        around: &mut AroundHer<'_>,
    ) {
        let (Today::Open { offer, .. }, Some(task)) = (&self.today, &self.task) else {
            return;
        };
        let Some(door) = task.door_crossed(at, axis, around) else {
            return;
        };
        let tile = run_trace::tile(around.on.ground.world_to_tile(door));
        let how = if inspected {
            "let through after the inspection"
        } else {
            "under the boom, not inspected"
        };
        self.under_the_boom = !inspected;
        let index = offer.step.index;
        let line = format!("step {index}: she crossed the district door at {tile}, {how}");
        around.trace.note("contact", line);
        self.today = Today::Touched(offer.clone());
    }

    /// What the place she touched in this step does. A mark places the task it names at once, so a task is one day.
    pub fn carry_out_the_touch(&mut self, around: &mut AroundHer<'_>, lent: &mut ForTheTask<'_>) {
        let Today::Touched(offer) = &self.today else {
            return;
        };
        let offer = offer.clone();
        self.today = Today::Done(offer.clone());
        let (step, index) = (&offer.step, offer.step.index);
        around
            .trace
            .note("contact", format!("step {index} completed"));
        let mut news = Vec::new();
        around
            .run
            .complete_resistance_step(index, step.grants_progress, &mut news);
        tell_the_news(&news, around);
        if step.is_pickup {
            let tile = around.on.ground.world_to_tile(offer.at);
            around.run.facts_mut().record_completed_alley_tile(tile);
            self.read_mark = Some(offer.at);
            self.place_the_task(index + 1, offer.at, around, lent);
            return;
        }
        if step.applies_package_weight {
            around.run.resistance_mut().pick_up_package();
            let line = "the package is heavier now; the rest of today costs more";
            around.trace.note("contact", line.to_owned());
        }
        if let (Some(task), Some(chance)) = (&mut self.task, &mut self.chance) {
            let mut lent = Lent {
                around,
                task: lent,
                chance,
                ways: &mut self.ways,
                pursuers: &mut self.pursuers,
                scene: &mut self.scene,
                day: self.day,
            };
            task.done(&offer, &mut lent);
        }
        self.send_somebody_after_her(step, around);
        if step.needs_goal {
            around.run.resistance_mut().record_the_sabotage();
        }
    }

    /// Every task sends somebody after her as she has done it, but the neighbor's, whom nobody guards, and the roadblock,
    /// whose own guard comes.
    fn send_somebody_after_her(&mut self, step: &Step, around: &mut AroundHer<'_>) {
        if step.is_a_guarded_band || step.target_kind() == TargetKind::Neighbor {
            return;
        }
        if self.under_the_boom {
            let line = "task done under the boom: the door's own guard is after her, and nobody else is sent";
            around.trace.note("roll", line.to_owned());
            return;
        }
        if let (Some(row), Some(chance)) = (around.rows.by_id(step.trap_row), &mut self.chance) {
            let is_at_a_front =
                step.at_a_front_door || step.target_kind() == TargetKind::StationDoor;
            self.pursuers
                .send(&row, is_at_a_front, step.trap_noun, chance, around);
        }
    }

    fn place_the_task(
        &mut self,
        index: i64,
        mark: Vec2,
        around: &mut AroundHer<'_>,
        lent: &mut ForTheTask<'_>,
    ) {
        self.today = Today::Nothing;
        let steps = resistance_steps::all();
        let Some(step) = resistance_steps::by_index(index, &steps) else {
            return;
        };
        let (Some(line), Some(chance)) = (
            self.lines.iter().find(|line| (line.is_of)(&step)),
            &mut self.chance,
        ) else {
            return;
        };
        let mut task = (line.make)();
        let placed = task.place(
            &step,
            mark,
            &mut Lent {
                around,
                task: lent,
                chance,
                ways: &mut self.ways,
                pursuers: &mut self.pursuers,
                scene: &mut self.scene,
                day: self.day,
            },
        );
        if let Some(offer) = placed {
            tell_it_is_on_offer(&offer, &self.ways, around);
            let away = words::fixed(mark.distance_to(offer.at), 0);
            let line = format!("step {index} stands {away}px from the mark it was read at");
            around.trace.note("contact", line);
            let mut told = Lent {
                around,
                task: lent,
                chance,
                ways: &mut self.ways,
                pursuers: &mut self.pursuers,
                scene: &mut self.scene,
                day: self.day,
            };
            task.is_told_of(&offer, &mut told);
            self.today = Today::Open { offer, pulsed: 0.0 };
            self.task = Some(task);
        } else {
            around.reach.keep_a_way_to(None);
        }
        lay_its_row_on_her_way(&step, lent.sender, around);
    }

    /// The step she is offered, done or not, `None` on a day without one.
    pub fn on_offer(&self) -> Option<&OnOffer> {
        match &self.today {
            Today::Nothing => None,
            Today::Open { offer, .. } | Today::Touched(offer) | Today::Done(offer) => Some(offer),
        }
    }

    fn open(&self) -> Option<&OnOffer> {
        match &self.today {
            Today::Open { offer, .. } => Some(offer),
            _ => None,
        }
    }

    /// Where the day's chalk mark stands while it is on offer, for the thought about a mark she sees.
    pub fn mark_on_offer(&self) -> Option<Vec2> {
        self.open()
            .filter(|offer| offer.step.is_pickup)
            .map(|offer| offer.at)
    }

    /// Where she would touch what is on offer, the mark or its task, as it stands now, for the log.
    pub fn contact_stands_at(&self) -> Option<Vec2> {
        self.open().map(|offer| offer.at)
    }

    /// How long the day's mark has been on offer, in seconds, which its picture's strength goes by.
    pub fn pulsed_for(&self) -> f64 {
        match &self.today {
            Today::Open { pulsed, .. } => *pulsed,
            _ => 0.0,
        }
    }

    /// Where the mark she read stands, for its picture with her line under it.
    pub fn read_mark(&self) -> Option<Vec2> {
        self.read_mark
    }

    /// Where the red arrow ends, on the thing itself as it stands now. **A mark has none**: it is found, and only the
    /// task it names is pointed at.
    pub fn arrow_points_at(&self, events: &dyn LiveEvents) -> Option<Vec2> {
        let offer = self.open().filter(|offer| !offer.step.is_pickup)?;
        let thing = self.task.as_ref().and_then(|task| task.arrow());
        let at = thing
            .and_then(|id| events.now(id))
            .filter(|event| event.phase != EventPhase::Gone)
            .map(|event| event.place);
        Some(at.unwrap_or(offer.at))
    }

    /// Where a protest's placards point: where the red arrow ends, and **still there once a task of one place is done**,
    /// for the rest of the day. A task several places answer is over for them with it, and one that is lost is for all.
    pub fn placards_point_at(&self, events: &dyn LiveEvents) -> Option<Vec2> {
        match &self.today {
            Today::Touched(offer) | Today::Done(offer) => {
                let step = &offer.step;
                let is_of_one_place = !resistance_steps::answers_at_several_places(step.clone());
                (!step.is_pickup && is_of_one_place).then_some(offer.at)
            }
            Today::Nothing | Today::Open { .. } => self.arrow_points_at(events),
        }
    }

    /// The robber who waits by the mark, by his number.
    pub fn guard_of_the_mark(&self) -> Option<EventId> {
        self.guard
    }
}

/// A second of the task's things is on her way within the next few she meets, for the tasks any of them does. It is asked
/// for whether or not the task found its place.
fn lay_its_row_on_her_way(step: &Step, sender: &mut dyn SendsToHer, around: &mut AroundHer<'_>) {
    let Ok(size @ 1..) = u32::try_from(step.rigs_within) else {
        return;
    };
    let row = if step.target_kind() == TargetKind::Mast {
        around.rows.mast()
    } else {
        around.rows.by_id(step.task_event_id)
    };
    let ask = SendAsk::OnHerRoute {
        rows: row.into_iter().collect(),
        size,
        just_ahead: step.lays_its_rigged_row_just_ahead(),
    };
    let Sent::NextOnHerRoute(names) = sender.ask(ask, around) else {
        return;
    };
    if !names.is_empty() {
        let line = format!(
            "the next {} on her route are drawn from a rigged bag: {}",
            names.len(),
            names.join(", ")
        );
        around.trace.note("roll", line);
    }
}

fn tell_it_is_on_offer(offer: &OnOffer, ways: &Ways, around: &mut AroundHer<'_>) {
    let index = offer.step.index;
    around
        .on
        .told
        .push(Told::ResistanceContactAvailable(number(index)));
    let tile = around.on.ground.world_to_tile(offer.at);
    let line = format!("step {index} on offer at {}", run_trace::tile(tile));
    around.trace.note("contact", line);
    if !ways.leads_openly_to(offer.ground) {
        let line = format!(
            "step {index}: no place of today has an open way; this one is reached along a road"
        );
        around.trace.note("contact", line);
    }
}

fn tell_the_news(news: &[RunNews], around: &mut AroundHer<'_>) {
    for one in news {
        match *one {
            RunNews::ResistanceProgressChanged(progress) => {
                let progress = i32::try_from(progress).expect("a few tasks");
                around.on.told.push(Told::ResistanceProgress(progress));
            }
            RunNews::ResistanceStepCompleted(step) => {
                around
                    .on
                    .told
                    .push(Told::ResistanceStepCompleted(number(step)));
            }
            RunNews::ResistanceStepFailed(step) => {
                around
                    .on
                    .told
                    .push(Told::ResistanceStepFailed(number(step)));
            }
            _ => {}
        }
    }
}
/// The place of what a dawn offers: a chalk mark one tile into an alley, or on the last night the station's front door,
/// reached from the sidewalk before it. No other step is offered at a dawn ([`resistance_steps::for_day`]).
fn place_at_dawn(
    step: &Step,
    marks: &[Cell],
    chance: &mut Random,
    ways: &mut Ways,
    around: &mut AroundHer<'_>,
    confirms: &mut dyn ConfirmsAWay,
) -> Option<OnOffer> {
    let city = around.on.ground.city()?;
    let lattice = city.map.lattice();
    let door = city.map.power_station_door_position()
        + Vec2::UP * base::frontage::door_over_frontage(lattice);
    let touched = contact::of_a_place(step, around.rows.mast().as_deref(), lattice);
    let (tiles, legal) = if step.is_pickup {
        (marks.to_vec(), StartRule::LegalGround)
    } else {
        debug_assert_eq!(step.target_kind(), TargetKind::StationDoor);
        (
            facts::narrow_target_tiles(step, city, None),
            StartRule::GroundEvenIfHeld,
        )
    };
    let ground = way::openly_first(|by| {
        pick::pick_reachable(
            &tiles,
            pick::Wanted::at_dawn(legal, by),
            chance,
            ways,
            around,
            confirms,
        )
    })?;
    if step.is_pickup {
        let at = around.on.ground.tile_to_world(ground);
        return Some(OnOffer::of_a_place(
            step.clone(),
            at,
            ground,
            Touch::Near,
            REACH,
        ));
    }
    let (touch, reach) = touched;
    Some(OnOffer::of_a_place(
        step.clone(),
        door,
        ground,
        touch,
        reach,
    ))
}

/// The task behind the mark is placed in the one step she touches it in. What that step will ask is worked out ahead of
/// it: where the day still lets her get to, and the way to a task that has one place alone. It changes no answer.
fn keep_ways_ahead(mark: &Step, around: &mut AroundHer<'_>) {
    around.reach.keep_flooded_ahead();
    let steps = resistance_steps::all();
    let Some(task) = resistance_steps::by_index(mark.index + 1, &steps) else {
        return;
    };
    let Some(city) = around.on.ground.city() else {
        return;
    };
    // The doors of the districts are many and are drawn from at the touch, so none is asked for here.
    if let [only] = facts::narrow_target_tiles(&task, city, None)[..] {
        around.reach.keep_a_way_to(Some(only));
    }
}

fn number(step: i64) -> u32 {
    u32::try_from(step).expect("a step's number is its place in the calendar")
}

#[cfg(test)]
mod lending;
#[cfg(test)]
mod old_game;
#[cfg(test)]
mod old_walks;
#[cfg(test)]
mod tests;
#[cfg(test)]
mod walk_tests;
