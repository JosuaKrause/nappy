//! The live events, and the order in which their parts are stepped. Replaces
//! `src/events/simulation/event_manager.gd`.
//!
//! **The order is [`ports::EVENTS_STEP`]**, and [`EventManager::step`] is the one place that walks it: one arm for each
//! part, one call in each arm. What is sent to her is another module's ([`SendsToHer`]) and is lent; the rest is held here
//! in fields of their own, so that the list of the living can be lent to the sender while the doors are not.

mod around;
mod blackout;
mod dawn;
mod doors;
mod living;
mod posters;
mod shot;
mod solid;
mod sources;
mod streaming;
mod summons;
#[cfg(test)]
mod tests;
mod walk_plans;

pub use around::AroundTheEvents;
pub use blackout::Blackout;
pub use dawn::{BeforeTheRows, before_the_rows, hold_the_streets};
pub use living::Living;
pub(crate) use living::warned_to_come;
pub use posters::{AroundTheWalls, Pastes, PosterWalls};
pub use streaming::StreamsBy;
pub use walk_plans::WalkPlans;

use base::Vec2;
use base::crowd_numbers::BUMP_SHOVE_SPEED;
use doors::Doors;
use facts::EventId;
use ports::{
    Alert, AlertSource, CameraWay, ChargeEnd, EVENTS_STEP, EventsPart, HerOrder, LiveEvents,
    MakesEvents, SendAsk, SendsToHer, SourceId, Told, WarnedBy, WarningBoard,
};
use shot::ShotEvents;
use summons::Summons;

/// How long the mark over her head stands after the last step that raised it, in seconds, so that a gap between two
/// dangers does not take it down.
const MARK_HOLDS: f64 = 0.35;

/// Who planned the walk that begins, which says what is still to be laid while she walks.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum PlannedBy {
    /// Dawn: its bodies are on the ground, and what the day owes her is sent as she goes.
    Dawn,
    /// The escape, whole before she sets off: what comes again comes by its own clock.
    TheEscape,
    /// A scene's recipe, whole as well, its bodies on the ground as a day's are.
    AScene,
}

/// The live events of a day, and what goes on among them from step to step.
pub struct EventManager {
    living: Living,
    warnings: WarningBoard,
    summons: Summons,
    doors: Doors,
    shot: ShotEvents,
    /// Who ended the day, and the name the day's loss gives that one.
    struck_by: Option<(EventId, String)>,
}

impl EventManager {
    /// `makes` puts a live event together from its row, `makes_a_way` a way round to her for one who chases.
    pub fn new(
        makes: Box<dyn MakesEvents>,
        makes_a_way: fn() -> Box<dyn ports::ChaseWays>,
        crossing_warns_for: f64,
        door_guard: std::rc::Rc<rows::EventDef>,
    ) -> Self {
        Self {
            living: Living::new(makes, makes_a_way),
            warnings: WarningBoard::default(),
            summons: Summons::default(),
            doors: Doors::new(crossing_warns_for, door_guard),
            shot: ShotEvents::default(),
            struck_by: None,
        }
    }

    pub fn living(&self) -> &Living {
        &self.living
    }

    pub fn living_mut(&mut self) -> &mut Living {
        &mut self.living
    }

    /// The warnings that are up, for the badges at the picture's edge.
    pub fn warnings(&self) -> &WarningBoard {
        &self.warnings
    }

    /// The live events and the board side by side, for whoever sends something before the events' step.
    pub fn at_hand(&mut self) -> (&mut Living, &mut WarningBoard) {
        (&mut self.living, &mut self.warnings)
    }

    /// Who ended the day, and the name the day's loss gives that one ([`ports::EventNow::loss_name`]); `None` for a day no
    /// event's reach ended. The name is kept for the day, since the one it names may be gone when the loss is written.
    pub fn struck_by(&self) -> Option<(EventId, &str)> {
        self.struck_by
            .as_ref()
            .map(|(id, name)| (*id, name.as_str()))
    }

    /// A walk begins with her where she stands: its plans are in the day's list already, and the last walk was cleared
    /// ([`EventManager::clear`]). What is round her is in the world when this is through and does not come up before her.
    ///
    /// Whoever cannot wait for all of it in one go calls what it is made of: [`EventManager::begin_the_walk`], the ground round
    /// her drawn a few units at a time, nearest first, as one ask for all of it draws it, then
    /// [`EventManager::stand_what_is_round_her`].
    pub fn begin_day(
        &mut self,
        spec: &rows::DaySpec,
        planned: PlannedBy,
        sender: &mut dyn SendsToHer,
        around: &mut AroundTheEvents<'_>,
    ) {
        self.begin_the_walk(spec, planned, sender, around);
        let round_her = SendAsk::TheGroundRound(around.her.place, self.living.stream_radius());
        sender.ask(round_her, &mut self.around_her(around));
        self.stand_what_is_round_her(around);
    }

    /// The first of [`EventManager::begin_day`]: the walk's plans are its own, and nothing round her is drawn or stands yet.
    pub fn begin_the_walk(
        &mut self,
        spec: &rows::DaySpec,
        planned: PlannedBy,
        sender: &mut dyn SendsToHer,
        around: &mut AroundTheEvents<'_>,
    ) {
        let run = &*around.run;
        self.living
            .use_the_pelicans_bag(run.header().run_seed(), run.pelican().draws());
        if planned != PlannedBy::TheEscape {
            self.living.write_the_bodies(&mut around.on());
        }
        if planned != PlannedBy::Dawn {
            self.living.find_what_repeats(&*around.plans);
        }
        sender.begin_day(spec, &mut self.around_her(around));
    }

    /// The last of [`EventManager::begin_day`]: what is planned round her stands in the street.
    pub fn stand_what_is_round_her(&mut self, around: &mut AroundTheEvents<'_>) {
        let at = around.her.place;
        self.living.stream_around(at, &mut around.on());
    }

    /// **One step of the events.** Without her in the city only the parts that ask nothing of her run.
    pub fn step(
        &mut self,
        delta: f64,
        sender: &mut dyn SendsToHer,
        resistance: &mut dyn ports::OwnsWarnings,
        around: &mut AroundTheEvents<'_>,
    ) {
        self.living.give_back_the_huts(around.huts);
        let she_is_here = *around.she_is_here;
        for part in EVENTS_STEP {
            if !she_is_here && asks_for_her(part) {
                continue;
            }
            match part {
                EventsPart::Broadcast => self.living.advance_the_broadcast(delta),
                EventsPart::Repeats => self.living.repeats(delta, around),
                EventsPart::DrawWhatComesNear => {
                    sender.draw_what_comes_near(&mut self.around_her(around));
                }
                EventsPart::SiteWhatIsOnHerWay => {
                    if *around.sends_on_her_way {
                        sender.site_what_is_on_her_way(delta, &mut self.around_her(around));
                    }
                }
                EventsPart::Stream => {
                    let at = around.her.place;
                    self.living.stream_around(at, &mut around.on());
                }
                EventsPart::PlaceWhatIsOwed => {
                    if *around.sends_on_her_way {
                        sender.place_what_is_owed(delta, &mut self.around_her(around));
                    }
                }
                EventsPart::Summon => {
                    let turns = around.turns;
                    let mut lent = around.around_her(&mut self.living, &mut self.warnings);
                    self.summons.call_in_what_is_seen(delta, turns, &mut lent);
                }
                EventsPart::PelicansInView => {
                    self.living
                        .report_the_pelicans_in_view(around.view, around.told);
                }
                EventsPart::Encounters => {
                    sender.watch_the_encounters(delta, &mut self.around_her(around));
                }
                EventsPart::SetOff => {
                    sender.watch_what_sets_off(&mut self.around_her(around));
                }
                EventsPart::Warnings => {
                    self.run_the_warnings(delta, sender, resistance, around);
                }
                EventsPart::TellWhereSheIs => self.tell_where_she_is(around),
                EventsPart::EveryEvent => self.living.every_event(delta, &*sender, around),
                EventsPart::MeetHer => self.meet_her(&*sender, around),
                EventsPart::LetTheOfficersOut => {
                    sender.let_the_officers_out(&mut self.around_her(around));
                }
                EventsPart::ShotEvents => {
                    self.shot.step(delta, &mut self.living, &*sender, around);
                }
                EventsPart::WarnHer => {
                    let (level, _) =
                        ports::mark_over_her(&self.living, &*around.ground, around.her);
                    if level > Alert::None {
                        around
                            .orders
                            .push(HerOrder::Warn(level, MARK_HOLDS, AlertSource::Events));
                    }
                }
                EventsPart::Doors => self.doors.step(delta, &mut self.living, around),
                EventsPart::HardFails => self.hard_fails(sender, around),
            }
        }
    }

    fn around_her<'a>(&'a mut self, around: &'a mut AroundTheEvents<'_>) -> ports::AroundHer<'a> {
        around.around_her(&mut self.living, &mut self.warnings)
    }

    fn run_the_warnings(
        &mut self,
        delta: f64,
        sender: &mut dyn SendsToHer,
        resistance: &mut dyn ports::OwnsWarnings,
        around: &mut AroundTheEvents<'_>,
    ) {
        let mut lent = around.around_her(&mut self.living, &mut self.warnings);
        let summons = &mut self.summons;
        ports::run_the_warnings(delta, &mut lent, &mut |by, asks| match by {
            WarnedBy::Sender => asks(&mut *sender),
            WarnedBy::Resistance => asks(&mut *resistance),
            WarnedBy::Manager => asks(&mut *summons),
        });
    }

    /// Everybody hears where she is, and of the barriers that count as one all but the strongest hear that they are
    /// outranked: a caret over one of the others would promise a cost the meter does not take. The strongest is worked out
    /// before anybody hears, by what each was told in the step before.
    fn tell_where_she_is(&mut self, around: &mut AroundTheEvents<'_>) {
        let place = around.her.place;
        let strongest = self.living.strongest_barrier_at(&*around.ground, place);
        around.her.is_held_at_a_door = self.living.door_holding_her_at(place).is_some();
        self.living.tell_of_her(around.her, strongest);
    }

    /// Whoever she walks into is moved apart from her, and she takes one push for all of them, of a bump's one strength.
    fn meet_her(&mut self, sender: &dyn SendsToHer, around: &mut AroundTheEvents<'_>) {
        if around.her.is_held_at_a_door {
            return;
        }
        let push = self.living.meet_her(sender, around);
        if push != Vec2::ZERO {
            let shove = push.normalized() * BUMP_SHOVE_SPEED;
            around.orders.push(HerOrder::Shove(shove));
        }
    }

    /// The first in the list whose reach ends her day ends it, once a day.
    fn hard_fails(&mut self, sender: &mut dyn SendsToHer, around: &mut AroundTheEvents<'_>) {
        if self.struck_by.is_some() || !*around.she_is_here {
            return;
        }
        let ends = |id: &EventId| {
            self.living
                .ends_her_day_at(*id, &*around.ground, around.ways, around.her)
        };
        let Some(id) = LiveEvents::ids(&self.living).iter().copied().find(ends) else {
            return;
        };
        let now = self.living.now(id).expect("it was just asked").clone();
        self.struck_by = Some((id, now.loss_name));
        sender.caught_by(id, &mut self.around_her(around));
        self.living.charge_ends(id, ChargeEnd::Caught, around.told);
        // Ahead of the loss itself, which ends the day and sends its own word.
        if now.is.drawn_as_the_pelican {
            around.told.push(Told::PelicanStruckHer(id, now.row.id()));
        }
        // The row's own word, which picks the line the lost day shows: a pelican's is the cyclist's.
        around
            .told
            .push(Told::HardFail(now.row.loss_named_as().to_owned()));
    }

    /// The live event behind a lost day of this `cause`, its name in the log with hyphens: who struck her, or, on a day the
    /// baby cried, the one of that name that put the most on her meter, and never the nearest. `None` where it is gone.
    pub fn behind_the_loss(&self, cause: &str) -> Option<EventId> {
        let stands = |id: &EventId| {
            self.living
                .now(*id)
                .is_some_and(|now| now.phase != ports::EventPhase::Gone)
        };
        if let Some((id, _)) = &self.struck_by {
            return Some(*id).filter(stands);
        }
        let mut behind = None;
        let mut most = -1.0;
        for id in LiveEvents::ids(&self.living).iter().filter(|id| stands(id)) {
            let named = self
                .living
                .now(*id)
                .is_some_and(|now| now.logged_name.replace('_', "-") == cause);
            let landed = self.living.landed(*id).lately;
            if named && landed > most {
                behind = Some(*id);
                most = landed;
            }
        }
        behind
    }

    /// Shows the day along `way` to a camera that is not hers, until [`EventManager::show_no_more`]. The camera of each step
    /// is then [`AroundTheEvents::shot`].
    pub fn show_along(
        &mut self,
        way: &[Vec2],
        camera: &dyn CameraWay,
        sender: &dyn SendsToHer,
        around: &mut AroundTheEvents<'_>,
    ) {
        let will_be_sent = sender.what_the_route_will_send(&self.around_her(around));
        let Self { living, shot, .. } = self;
        shot.begin(way, camera, living, will_be_sent, around);
    }

    /// The shot is over, and what stood for it goes.
    pub fn show_no_more(&mut self, on: &mut ports::GroundAndPlans<'_>) {
        self.shot.end(&mut self.living, on);
    }

    /// The figures of the shot, by their numbers among the living, for whoever draws them; no list of the living has them.
    pub fn figures_of_the_shot(&self) -> &[EventId] {
        self.shot.figures()
    }

    /// Every charge that still runs is over, cut short, before the day's own end is told.
    pub fn end_the_charges_still_running(&mut self, told: &mut Vec<Told>) {
        for id in LiveEvents::ids(&self.living).to_vec() {
            self.living.charge_ends(id, ChargeEnd::CutShort, told);
        }
    }

    /// Everything goes: the day before a new one begins, or a world she has left.
    pub fn clear(&mut self, on: &mut ports::GroundAndPlans<'_>) {
        self.end_the_charges_still_running(on.told);
        self.shot.end(&mut self.living, on);
        self.living.clear(on);
        self.warnings.clear();
        self.summons.clear();
        self.doors.clear();
        self.struck_by = None;
    }
}

/// Whether a part has nothing to do while she is not in the city.
fn asks_for_her(part: EventsPart) -> bool {
    !matches!(
        part,
        EventsPart::Broadcast
            | EventsPart::Repeats
            | EventsPart::EveryEvent
            | EventsPart::ShotEvents
            | EventsPart::HardFails
    )
}

/// The number of an event among everything that charges her.
fn source(id: EventId) -> SourceId {
    SourceId::Event(id)
}
