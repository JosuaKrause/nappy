//! The live events, and the order in which their parts are stepped. Replaces
//! `src/events/simulation/event_manager.gd`.
//!
//! **The order is [`ports::EVENTS_STEP`]**, and [`EventManager::step`] is the one place that walks it: one arm for each
//! part, one call in each arm. What is sent to her is another module's ([`SendsToHer`]) and is lent; the rest is held here
//! in fields of their own, so that the list of the living can be lent to the sender while the doors are not.

mod around;
mod doors;
mod living;
mod sources;
mod streaming;
mod summons;
#[cfg(test)]
mod tests;

pub use around::AroundTheEvents;
pub use living::Living;
pub use streaming::StreamsBy;

use base::Vec2;
use base::crowd_numbers::BUMP_SHOVE_SPEED;
use doors::Doors;
use facts::EventId;
use ports::{
    Alert, AlertSource, ChargeEnd, EVENTS_STEP, EventsPart, HerOrder, LiveEvents, MakesEvents,
    SendsToHer, SourceId, Told, WarnedBy, WarningBoard,
};
use summons::Summons;

/// How long the mark over her head stands after the last step that raised it, in seconds, so that a gap between two
/// dangers does not take it down.
const MARK_HOLDS: f64 = 0.35;

/// The live events of a day, and what goes on among them from step to step.
pub struct EventManager {
    living: Living,
    warnings: WarningBoard,
    summons: Summons,
    doors: Doors,
    /// Who ended the day, and what that one is called in the log.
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

    /// Who ended the day, while it stands in the world, and what it is called in the log; `None` for a day no event's reach
    /// ended.
    pub fn struck_by(&self) -> Option<(EventId, &str)> {
        self.struck_by
            .as_ref()
            .map(|(id, name)| (*id, name.as_str()))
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
                // No event of an opening shot is made yet, so none goes on.
                EventsPart::ShotEvents => {}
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
        self.struck_by = Some((id, now.logged_name.clone()));
        sender.caught_by(id, &mut self.around_her(around));
        self.living.charge_ends(id, ChargeEnd::Caught, around.told);
        // Ahead of the loss itself, which ends the day and sends its own word.
        if now.is.drawn_as_the_pelican {
            around.told.push(Told::PelicanStruckHer(id, now.row.id()));
        }
        around.told.push(Told::HardFail(now.loss_name));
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

    /// Every charge that still runs is over, cut short, before the day's own end is told.
    pub fn end_the_charges_still_running(&mut self, told: &mut Vec<Told>) {
        for id in LiveEvents::ids(&self.living).to_vec() {
            self.living.charge_ends(id, ChargeEnd::CutShort, told);
        }
    }

    /// Everything goes: the day before a new one begins, or a world she has left.
    pub fn clear(&mut self, on: &mut ports::GroundAndPlans<'_>) {
        self.end_the_charges_still_running(on.told);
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
