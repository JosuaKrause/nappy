//! One live event as its manager holds it, and who makes one.
//!
//! **Who does what.** `an-event` owns the event and implements [`LiveEvent`] over its core ([`crate::EventCore`]) and its
//! abilities ([`crate::Ability`]). The root's kit implements [`MakesEvents`]: it reads the row, puts the abilities in and
//! gives the box back. `the-event-manager` holds the boxes in one [`Seats`], gives each its number, and is the only one
//! that steps them. Everybody else reads [`LiveEvents`] and asks [`crate::EventsAtHand`].
//!
//! | The manager's part | What it calls |
//! |---|---|
//! | [`crate::EventsPart::Repeats`] | [`LiveEvent::leaves_behind`] of each in the list's order; what is left is made at once and joins at the end of the list; of what is gone, [`LiveEvent::leave_the_world`] |
//! | [`crate::EventsPart::Stream`] | in: [`MakesEvents::make`], [`LiveEvent::restore`]; out: [`LiveEvent::save`], [`LiveEvent::leave_the_world`] |
//! | [`crate::EventsPart::TellWhereSheIs`] | which barrier is the strongest where she stands, by what each was told last; then [`LiveEvent::mind_her`] of each, and [`LiveEvent::be_outranked`] of each |
//! | [`crate::EventsPart::EveryEvent`] | [`LiveEvent::step`] of each, over the list as it was when the part began |
//! | [`crate::EventsPart::MeetHer`] | [`LiveEvent::meet_her`] of each, and one [`crate::HerOrder::Shove`]: the pushes added up, but only the way of that sum, times the one speed of a bump (`push.normalized() * base::crowd_numbers::BUMP_SHOVE_SPEED`), so two who push shove her no harder than one; none for a sum of zero, and not while a door holds her |
//! | [`crate::EventsPart::HardFails`] | [`LiveEvent::ends_her_day_at`] of each until one does; that one is told [`ChargeEnd::Caught`] |
//!
//! Replaces what `EventManager`, `EventSpawner`, `EventStreaming` and `ShotEvents` call of `EventInstance`.

use crate::{
    AroundAnEvent, EventNow, EventPhase, EventSeen, EventWord, Gives, GroundAndPlans, HerNow,
    Landed, LiveEvents, Seats, Spawn, Told, WayFinder,
};
use base::{Rect, Vec2};
use facts::{BodyStance, EventId, EventSave, GateId, MoveProposal, WorldMap};
use rows::EventDef;
use std::rc::Rc;

/// One live event, from its making until it leaves the world.
///
/// What it answers is always its state of now: whatever changes it makes [`LiveEvent::now`] and [`LiveEvent::seen`] anew
/// before it returns, but for [`EventSeen::place_before`], which changes in [`LiveEvent::step`] and where the event is put somewhere else at once:
/// moved, come back, or out of a door.
pub trait LiveEvent: Gives {
    fn now(&self) -> &EventNow;
    fn seen(&self) -> &EventSeen;
    /// How its body stands, for the ground it shuts while it is in the world ([`crate::obstruct_with`]); `None` for a row
    /// with no fixed body.
    fn stance(&self) -> Option<&BodyStance>;
    /// As [`LiveEvents::loudest_at`] and [`LiveEvents::mean_at`].
    fn loudest_at(&self, place: Vec2) -> f64;
    fn mean_at(&self, place: Vec2) -> f64;
    /// What it has put on her meter.
    fn landed(&self) -> Landed;
    /// Whether it ends her day with her as she stands: a car that strikes ([`crate::Ability::strikes`]), or its deadly
    /// reach with nothing in between for one that chases. She is lent whole, since a car strikes her stroller as well.
    fn ends_her_day_at(&self, world: &dyn WorldMap, ways: &dyn WayFinder, her: &HerNow) -> bool;
    /// Whether its own way brings its deadly reach over her where she stands ([`crate::Ability::will_strike`]).
    fn will_strike(&self, world: &dyn WorldMap, her: &HerNow) -> bool;
    /// As [`LiveEvents::closes_on`] and [`LiveEvents::field_reaches`].
    fn closes_on(&self, world: &dyn WorldMap, her: &HerNow) -> bool;
    fn field_reaches(&self, at: Vec2) -> bool;
    /// This is where she is, how she goes and whether the baby is awake, and what it gives may hang on that: a warning she
    /// walks past is silent, a chat costs nothing while the baby sleeps. **It keeps this until it is told again**, once a
    /// step, in [`crate::EventsPart::TellWhereSheIs`] and nowhere else. She and the baby step before, so the
    /// baby's meter of the next step goes by it still: when she turns across the line of one who comes quietly, his noise
    /// is on her meter in that step and gone in the one after. A question that hands it her place (`her`) is about that
    /// place, and the rest of its answer goes by what it was told.
    ///
    /// The baby in `her` is the one after its step of now ([`HerNow::baby_is_awake`]). While she is not in the city nobody
    /// is told anything. One that is made knows what the others were told last ([`MakesEvents::make`]).
    fn mind_her(&mut self, her: &HerNow);

    /// Its step: it proposes its move in the list ([`GroundAndPlans::moves`]), its abilities take their turns, and what is
    /// left of the move is where it stands. Never called for one that is gone or held by a hand.
    fn step(&mut self, around: &mut AroundAnEvent<'_>, delta: f64);
    /// It meets her: it is pushed aside, and answers with the push it gives her, zero for none.
    fn meet_her(&mut self, around: &mut AroundAnEvent<'_>) -> Vec2;
    /// It does what it is told, at once.
    fn hear(&mut self, word: &EventWord, her: Option<&HerNow>, on: &mut GroundAndPlans<'_>);
    /// The same, lent the crowd: how [`EventWord::GotOutOf`] is said, so that the man who is after a passer-by looks at
    /// them as he is put down. Every other word is heard as [`LiveEvent::hear`] hears it.
    fn hear_in_the_crowd(
        &mut self,
        word: &EventWord,
        her: Option<&HerNow>,
        crowd: &crate::CrowdAtHand<'_>,
        on: &mut GroundAndPlans<'_>,
    );
    /// A stronger barrier of the same ground counts in its place, or no longer does.
    fn be_outranked(&mut self, is_outranked: bool);
    /// These points of it reached her meter ([`crate::ExcitementSources::take_what_landed`]).
    fn take_what_landed(&mut self, points: f64);
    /// Its charge at her is over in this way. It tells it where its row counts charges.
    fn charge_ends(&mut self, how: ChargeEnd, told: &mut Vec<Told>);
    /// The row that stands in its place from now on, answered once, when its time for it has come.
    fn leaves_behind(&mut self) -> Option<Rc<EventDef>>;

    /// What it is in the middle of, for its plan to keep while it is out of the world.
    fn save(&self) -> EventSave;
    /// It is what it was. A thing that moves is set on its route by the way-finder where it had come to
    /// ([`crate::Ability::stand_on_its_route`]), then each ability is given what it wrote.
    fn restore(&mut self, from: &EventSave, on: &mut GroundAndPlans<'_>);
    /// It is taken out: it leaves the list of moves. The manager gives back its ground and drops the box. Where it stood in
    /// a hut's line, that hut is the answer, and the manager gives its place back ([`crate::HutLines::leave`]) at the
    /// beginning of its next step: until then the hut is held, as in the old game, which freed it at the end of the
    /// picture.
    fn leave_the_world(&mut self, on: &mut GroundAndPlans<'_>) -> Option<GateId>;
}

/// How a charge at her ends.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ChargeEnd {
    /// It reached her.
    Caught,
    /// The day ended while it ran.
    CutShort,
    /// She left it behind.
    Outlasted,
}

/// Makes a live event. The root's kit implements it, the manager is lent it.
///
/// **The number is the manager's.** It is given with the seat ([`Seats::seat_made`]), so an event knows its own number from
/// its first moment.
///
/// **The order in which several are made is the order they are asked for**: the plans' order where several stream in, the
/// order of the calls where something is sent. Each joins the end of the list as it is made. What an event leaves behind
/// is made right after the one that left it is asked, and joins behind all who are in the list.
///
/// **The making takes no draw from any generator that somebody else draws from**, and neither does the event later. What
/// differs from one of a row to the next (its picture, where in its beat it stands, how its birds fly) it works out from
/// its row and its place. The one draw that belongs to it, whether a rider comes as the pelican, is asked before
/// ([`crate::EventsAtHand::rolls_a_pelican`]) and stands in the [`Spawn`].
pub trait MakesEvents {
    /// The event, in the world: its warning is told, it stands in the list of moves, and its body is ready to be written.
    /// One that was warned of comes with its telegraph spent and as old as the [`Spawn`] says. The manager writes its
    /// ground, then its scar, and restores what its plan kept. The way of a row that crosses its alley is cut to where it
    /// can walk as it is made, by the way-finder in `on`. `her` is what the manager told the others of her last
    /// ([`LiveEvent::mind_her`]), which it keeps for this: for one made before [`crate::EventsPart::TellWhereSheIs`] that is of
    /// the step before. `None` where nobody was told of her since the day began, and for an opening shot's.
    fn make(
        &self,
        id: EventId,
        asked: &Spawn,
        her: Option<&HerNow>,
        on: &mut GroundAndPlans<'_>,
    ) -> Box<dyn LiveEvent>;
}

/// The boxes as others read them. While one of them steps it is lent out ([`Seats::lend`]), and what is left here is what
/// it reads of the others ([`AroundAnEvent::others`]).
///
/// The manager answers [`LiveEvents`] over the same boxes and leaves out the figures of an opening shot, which sit among
/// them for their numbers' sake and are nobody's to meet. Which door would hold her is its checkpoints' to say, so the
/// boxes by themselves answer with none.
impl LiveEvents for Seats<Box<dyn LiveEvent>> {
    fn ids(&self) -> &[EventId] {
        Seats::ids(self)
    }
    fn now(&self, id: EventId) -> Option<&EventNow> {
        self.get(id).map(|event| event.now())
    }
    fn seen(&self, id: EventId) -> Option<&EventSeen> {
        self.get(id).map(|event| event.seen())
    }
    fn bodies_on(&self, stretch: Rect) -> Vec<EventId> {
        crate::bodies_on(self, stretch)
    }
    fn loudest_at(&self, id: EventId, place: Vec2) -> f64 {
        self.get(id).map_or(0.0, |event| event.loudest_at(place))
    }
    fn mean_at(&self, id: EventId, place: Vec2) -> f64 {
        self.get(id).map_or(0.0, |event| event.mean_at(place))
    }
    fn landed(&self, id: EventId) -> Landed {
        self.get(id)
            .map_or(Landed::default(), |event| event.landed())
    }
    fn stance(&self, id: EventId) -> Option<&BodyStance> {
        self.get(id)?.stance()
    }
    fn ends_her_day_at(
        &self,
        id: EventId,
        world: &dyn WorldMap,
        ways: &dyn WayFinder,
        her: &HerNow,
    ) -> bool {
        self.get(id)
            .is_some_and(|event| event.ends_her_day_at(world, ways, her))
    }
    fn closes_on(&self, id: EventId, world: &dyn WorldMap, her: &HerNow) -> bool {
        self.get(id)
            .is_some_and(|event| event.closes_on(world, her))
    }
    fn field_reaches(&self, id: EventId, at: Vec2) -> bool {
        self.get(id).is_some_and(|event| event.field_reaches(at))
    }
    fn would_hold_her(&self, _at: Vec2) -> Option<EventId> {
        None
    }
}

/// An event of a test: it goes on at its velocity, does nothing else, and writes down what it was told. A step is taken
/// through the list of moves as a real one's is.
#[derive(Clone, Debug)]
pub struct FakeLiveEvent {
    pub now: EventNow,
    pub seen: EventSeen,
    pub its_move: facts::MoveId,
    /// The body it stands with, for what takes and gives back its ground.
    pub stance: Option<BodyStance>,
    pub gives: f64,
    /// It ends her day within this of its place.
    pub ends_her_day_within: f64,
    /// What it pushes her by when it meets her.
    pub pushes: Vec2,
    pub leaves: Option<Rc<EventDef>>,
    pub in_the_line_of: Option<GateId>,
    pub told: Vec<EventWord>,
    /// The words it says to others in its next step.
    pub says: Vec<(EventId, EventWord)>,
    /// How many of the others it saw in its last step.
    pub others_seen: usize,
    pub ended: Vec<ChargeEnd>,
    pub is_outranked: bool,
    pub landed: Landed,
    pub restored: Option<EventSave>,
    /// How often it was told of her.
    pub minded_her: u32,
    /// How long the hold or the talk goes on that it was told to begin ([`EventWord::StartTheChat`]), in seconds.
    pub chats_for: f64,
    /// Whether it has something to say to all who listen in each step: a message, an order for her and a note.
    pub speaks: bool,
}

impl FakeLiveEvent {
    fn stands(&mut self, at: Vec2) {
        self.now.place = at;
        self.now.body_place = at;
        self.seen.place = at;
    }
}

impl Gives for FakeLiveEvent {
    fn gives_at(&self, _world: &dyn WorldMap, _at: Vec2, _after: f64) -> f64 {
        self.gives
    }
    fn horizon(&self) -> f64 {
        0.0
    }
    fn strikes(&self, _world: &dyn WorldMap, her: &base::HerGround) -> bool {
        self.now.place.distance_to(her.middle()) <= self.ends_her_day_within
    }
}

impl LiveEvent for FakeLiveEvent {
    fn now(&self) -> &EventNow {
        &self.now
    }
    fn seen(&self) -> &EventSeen {
        &self.seen
    }
    fn stance(&self) -> Option<&BodyStance> {
        self.stance.as_ref()
    }
    fn loudest_at(&self, _place: Vec2) -> f64 {
        self.gives
    }
    fn mean_at(&self, _place: Vec2) -> f64 {
        self.gives
    }
    fn landed(&self) -> Landed {
        self.landed
    }
    fn ends_her_day_at(&self, world: &dyn WorldMap, _ways: &dyn WayFinder, her: &HerNow) -> bool {
        self.now.phase == EventPhase::Running && self.strikes(world, &her.ground)
    }
    fn will_strike(&self, world: &dyn WorldMap, her: &HerNow) -> bool {
        self.strikes(world, &her.ground)
    }
    fn closes_on(&self, _world: &dyn WorldMap, _her: &HerNow) -> bool {
        self.now.is.driving
    }
    fn field_reaches(&self, at: Vec2) -> bool {
        self.now.place.distance_to(at) <= self.now.reach.heard
    }
    fn mind_her(&mut self, _her: &HerNow) {
        self.minded_her += 1;
    }
    fn step(&mut self, around: &mut AroundAnEvent<'_>, delta: f64) {
        self.others_seen = around
            .others
            .ids()
            .iter()
            .filter(|id| around.others.now(**id).is_some())
            .count();
        around.to_others.append(&mut self.says);
        if self.speaks {
            around.on.told.push(Told::PelicanDrawn);
            around.orders.push(crate::HerOrder::Detain(1.0));
            around.trace.note("chat", "speaks".to_owned());
            if around.her.is_some() {
                around.on.told.push(Told::LetOutOfTheHold);
            }
        }
        self.now.age += delta;
        if let Some(guard) = self.now.guard.as_mut().filter(|guard| guard.is_chatting) {
            self.chats_for -= delta;
            guard.is_chatting = self.chats_for > 0.0;
            guard.has_chatted = !guard.is_chatting;
        }
        self.seen.place_before = self.now.place;
        if let Some(proposal) = around.on.moves.proposed.the_move_mut(self.its_move) {
            proposal.propose_to(self.now.place, self.now.place + self.now.velocity * delta);
            let stands = proposal.commit();
            self.stands(stands);
        }
    }
    fn meet_her(&mut self, _around: &mut AroundAnEvent<'_>) -> Vec2 {
        self.pushes
    }
    fn hear_in_the_crowd(
        &mut self,
        word: &EventWord,
        her: Option<&HerNow>,
        _crowd: &crate::CrowdAtHand<'_>,
        on: &mut GroundAndPlans<'_>,
    ) {
        // What shows a test that the word came with the crowd lent.
        if matches!(word, EventWord::GotOutOf { .. }) {
            self.now.is.after_a_passer_by = true;
        }
        self.hear(word, her, on);
    }
    fn hear(&mut self, word: &EventWord, her: Option<&HerNow>, _on: &mut GroundAndPlans<'_>) {
        match word {
            // What shows a test where she was in what the word came with.
            EventWord::LeaveForACompletedTask => {
                self.now.ways = her.iter().map(|her| her.place).collect();
            }
            EventWord::Retire => self.now.phase = EventPhase::Leaving,
            EventWord::TakeAway => self.now.phase = EventPhase::Gone,
            EventWord::MoveTo(at) => {
                self.stands(*at);
                // A body goes where its event does.
                if let Some(stance) = &mut self.stance {
                    *stance = BodyStance::by_the_lattice(&self.now.row, *at, self.now.facing);
                }
            }
            // His way back ends at his vehicle.
            EventWord::GotOutOf { at, .. } => self.now.ways = vec![*at],
            EventWord::Silence => self.now.is.silenced = true,
            EventWord::RaiseTheGuardsHand(raise) => {
                if let Some(guard) = &mut self.now.guard {
                    guard.is_warning = *raise;
                }
            }
            EventWord::LetAGuardOut => {
                if let Some(guard) = &mut self.now.guard {
                    guard.is_gone = true;
                }
            }
            EventWord::GiveUpTheChase => {
                // His way ends where he stands.
                self.now.phase = EventPhase::Leaving;
                self.now.ways = vec![self.now.place];
            }
            EventWord::StartTheChat => {
                if let Some(guard) = &mut self.now.guard {
                    guard.is_chatting = true;
                    self.chats_for = guard.detains_for;
                }
            }
            _ => {}
        }
        self.told.push(word.clone());
    }
    fn be_outranked(&mut self, is_outranked: bool) {
        self.is_outranked = is_outranked;
    }
    fn take_what_landed(&mut self, points: f64) {
        self.landed.ever += points;
        self.landed.lately += points;
    }
    fn charge_ends(&mut self, how: ChargeEnd, told: &mut Vec<Told>) {
        self.ended.push(how);
        let row = self.now.row.id();
        told.push(match how {
            ChargeEnd::Caught => Told::PursuitCaught(row),
            ChargeEnd::CutShort => Told::PursuitCutShort(row),
            ChargeEnd::Outlasted => Told::PursuitEnded {
                row,
                shaken_off: false,
            },
        });
    }
    fn leaves_behind(&mut self) -> Option<Rc<EventDef>> {
        self.leaves.take()
    }
    fn save(&self) -> EventSave {
        EventSave::aged(self.now.age)
    }
    fn restore(&mut self, from: &EventSave, _on: &mut GroundAndPlans<'_>) {
        self.now.age = from.age();
        self.restored = Some(from.clone());
    }
    fn leave_the_world(&mut self, on: &mut GroundAndPlans<'_>) -> Option<GateId> {
        on.moves.proposed.leave(self.its_move);
        self.in_the_line_of.take()
    }
}

/// Makes a [`FakeLiveEvent`] of whatever is asked for, in the list of moves and told like a real one. It moves along its
/// route's first leg at `speed`; `dressed` changes it before it is handed over.
#[derive(Clone, Copy, Debug)]
pub struct FakeMakesEvents {
    pub speed: f64,
    pub dressed: fn(&mut FakeLiveEvent),
}

impl Default for FakeMakesEvents {
    fn default() -> Self {
        Self {
            speed: 0.0,
            dressed: |_| {},
        }
    }
}

impl MakesEvents for FakeMakesEvents {
    fn make(
        &self,
        id: EventId,
        asked: &Spawn,
        _her: Option<&HerNow>,
        on: &mut GroundAndPlans<'_>,
    ) -> Box<dyn LiveEvent> {
        let mut now = EventNow::standing(&asked.row, asked.at);
        now.id = id;
        now.facing = asked.facing;
        now.ways.clone_from(&asked.route);
        now.age = asked.aged;
        now.is.warned_of = asked.was_warned;
        now.is.drawn_as_the_pelican = asked.is_the_pelican;
        if let [from, to, ..] = asked.route.as_slice() {
            now.velocity = from.direction_to(*to) * self.speed;
        }
        on.told.push(Told::EventTelegraphed(id, asked.row.id()));
        let its_move = on.moves.proposed.join(MoveProposal::new(false), asked.at);
        let mut event = FakeLiveEvent {
            seen: EventSeen::of(&now),
            now,
            its_move,
            stance: None,
            gives: 0.0,
            ends_her_day_within: -1.0,
            pushes: Vec2::default(),
            leaves: None,
            in_the_line_of: None,
            told: Vec::new(),
            says: Vec::new(),
            others_seen: 0,
            ended: Vec::new(),
            is_outranked: false,
            landed: Landed::default(),
            restored: None,
            minded_her: 0,
            chats_for: 0.0,
            speaks: false,
        };
        (self.dressed)(&mut event);
        Box::new(event)
    }
}
