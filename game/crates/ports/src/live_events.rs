//! **The seam "the live events"**: what stands and moves in the world as an event, by number.
//!
//! Others hold an [`facts::EventId`] and never an event. What they read is one value, [`EventNow`], which `an-event` makes at
//! the end of each event's own step and the manager keeps; what they want done they ask of [`EventsAtHand`]. What a look
//! draws is another value, [`EventSeen`]. Replaces what the 45 scripts that name `EventInstance` read of it, and what
//! `EventManager` gave out.

use base::{Cell, Color, GroundShape, Rect, ShutLanes, Vec2};
use facts::{BodyOwner, CityNow, EventId, EventPlan, PlanId, PlanToday, WorldMap};
use rows::EventDef;
use std::rc::Rc;

/// What others read of one live event. Nothing here is worked out by a reader again: a flag says what the event answers
/// for itself, a reach how far.
#[derive(Clone, Debug)]
pub struct EventNow {
    pub id: EventId,
    /// The plan it came from, `None` for one a scene or a task sent.
    pub plan: Option<PlanId>,
    pub row: Rc<EventDef>,
    /// Its name in the log, which tells two of a row apart.
    pub logged_name: String,
    pub place: Vec2,
    /// Where its solid part stands; a boom's guard stands beside the boom's middle.
    pub body_place: Vec2,
    pub facing: Vec2,
    /// Where it goes and how fast, in px a second.
    pub velocity: Vec2,
    pub phase: EventPhase,
    /// Seconds since it began, its telegraph taken off.
    pub age: f64,
    pub reach: EventReach,
    pub is: EventIs,
    /// What it stands on, `None` for one with no solid part.
    pub solid: Option<(GroundShape, Vec2)>,
    /// The box round that, turned as it is.
    pub solid_box: Option<Rect>,
    /// What it draws, on the ground.
    pub drawn: Rect,
    pub ways: Vec<Vec2>,
    pub guard: Option<GuardNow>,
    pub vehicle: Option<VehicleNow>,
}

/// Where an event is in its life. The two kinds of end differ: one on its way out is still drawn and costs nothing.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum EventPhase {
    /// It waits for her to come near.
    Waiting,
    /// Its warning is up.
    Telegraphing,
    Running,
    /// It is over and goes, where nobody sees it vanish.
    Leaving,
    Gone,
}

/// How far an event reaches, in px from its place.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct EventReach {
    /// Where its noise ends.
    pub heard: f64,
    /// Where it hurts most; for one that ends the day, where it does.
    pub core: f64,
    /// Where its body stops her middle.
    pub solid: f64,
    /// Beyond this from her nobody sees it go.
    pub out_of_sight: f64,
}

/// What an event is, each asked of the event's row and its state together.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct EventIs {
    pub ending_the_day: bool,
    pub pursuing: bool,
    pub driving: bool,
    pub moving: bool,
    pub ambient: bool,
    pub silenced: bool,
    /// It was warned of before it existed.
    pub warned_of: bool,
    pub sent_at_her: bool,
    pub after_a_passer_by: bool,
    pub holding_somebody: bool,
    pub given_up: bool,
    pub drawn_as_the_pelican: bool,
    pub counted_as_one_barrier: bool,
}

/// What a barrier with a guard is, for the checkpoint that takes her through it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct GuardNow {
    pub is_a_boom: bool,
    pub is_raised: bool,
    /// He stops her, and whether he would again after he did once.
    pub detains_her: bool,
    pub detains_again: bool,
    pub inspects_her: bool,
    pub is_chatting: bool,
    pub has_chatted: bool,
    pub is_warning: bool,
    /// He left after her and the barrier stands alone.
    pub is_gone: bool,
    /// Within this of her he stops her, and for how long.
    pub detain_distance: f64,
    pub detains_for: f64,
    pub feet: Vec2,
}

/// What a vehicle that lets men out is, for the director that sends them.
#[derive(Clone, Debug)]
pub struct VehicleNow {
    pub has_parked: bool,
    /// How many still have to get out, and as which row.
    pub officers_owed: u32,
    pub lets_out: Option<Rc<EventDef>>,
    /// The ways from its door where one may get out clear of her, best first.
    pub doors: Vec<Vec<Vec2>>,
}

/// What stands in the world, to read.
pub trait LiveEvents {
    /// Every live event, in the order they came in. An asker that wants a few filters by [`EventNow`]: what shows at all
    /// is what `drawn` and [`crate::InView::sees_any`] say, half of it [`crate::InView::share_seen`], all of it
    /// [`crate::InView::sees_all`], each of an event that is neither gone nor leaving.
    fn ids(&self) -> &[EventId];
    /// What it is now, `None` for one that is gone.
    fn now(&self, id: EventId) -> Option<&EventNow>;
    /// Those whose solid box touches `stretch`, in the order they came.
    fn bodies_on(&self, stretch: Rect) -> Vec<EventId>;
    /// The most it gives at `place` over its whole beat, a second.
    fn loudest_at(&self, id: EventId, place: Vec2) -> f64;
    /// What it gives at `place` over its beat on average, a second.
    fn mean_at(&self, id: EventId, place: Vec2) -> f64;
    /// Whether something that ends the day and was warned of is still after her: neither gone nor on its way out, and not
    /// so far off that she has left it behind, as a man still running down the stairs she came down. The doors of the
    /// escape's building turn her back while it holds.
    fn is_chased(&self, her: &crate::HerNow) -> bool {
        self.ids()
            .iter()
            .filter_map(|id| self.now(*id))
            .any(|event| {
                event.is.ending_the_day
                    && event.is.warned_of
                    && event.phase < EventPhase::Leaving
                    && event.place.distance_to(her.place) <= event.reach.out_of_sight
            })
    }
}

/// What stands in the world, to change. The manager implements it, and hands it to who sends things to her, to the
/// resistance before the events' step, and to the cordon. Every call takes effect at once, since the asker goes on with
/// the number it is given in the same step.
pub trait EventsAtHand: LiveEvents {
    /// Sets an event down.
    fn spawn(&mut self, on: &mut GroundAndPlans<'_>, asked: &Spawn) -> EventId;
    /// Whether the next one of this row comes as the pelican. It takes a draw, so it is asked once for each that comes.
    fn rolls_a_pelican(&mut self, row: &Rc<EventDef>) -> bool;
    /// Tells a live event something. A number that finds nothing is let pass, since the event may have ended this step.
    fn tell(&mut self, on: &mut GroundAndPlans<'_>, id: EventId, word: EventWord);
    /// Brings the plan's event into the world now, or takes it out and keeps its state in the plan.
    fn stream(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        plan: PlanId,
        into_the_world: bool,
    ) -> Option<EventId>;
    /// The plan's event stands at its plan's new place.
    fn move_the_body(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId);
    /// The plans `gone` leave the street for `new` in one step, so that no gap is seen; the new event where it is live.
    fn swap_section(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        gone: &[PlanId],
        new: PlanId,
    ) -> Option<EventId>;
    /// Whether the plan's waiting event may set off unseen.
    fn may_set_off(&self, plan: PlanId) -> bool;
    /// Lets it set off, `None` where it may not after all.
    fn set_off(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId) -> Option<EventId>;
    /// A plan that comes whenever she steps on its ground lets go of the event it sent last, so that it can send again.
    fn let_go_of_the_last(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId, her: Vec2);
}

/// What an event that comes, goes or moves is written on: the ground its body shuts, and the plan that keeps its state.
/// Handed along with each word to [`EventsAtHand`], since both change at once and the next question reads them.
pub struct GroundAndPlans<'a> {
    pub ground: &'a mut dyn HoldsGround,
    pub plans: &'a mut dyn DaysPlans,
}

/// The ground of now, to read and to hold: the city with its day, or the building. The root implements it over the map and
/// [`facts::Today`], which it owns in separate fields.
pub trait HoldsGround: WorldMap {
    /// The city, `None` in the building.
    fn city(&self) -> Option<CityNow<'_>>;
    /// A body shuts these tiles, and these lanes of theirs where it leaves some open. Whatever the same one held before
    /// is open again.
    fn obstruct(&mut self, owner: BodyOwner, tiles: &[Cell], lanes_shut: &ShutLanes);
    fn release(&mut self, owner: BodyOwner);
}

/// An event to set down.
#[derive(Clone, Debug)]
pub struct Spawn {
    pub row: Rc<EventDef>,
    pub at: Vec2,
    pub facing: Vec2,
    /// Its route, empty for one that stands.
    pub route: Vec<Vec2>,
    pub goes_on_by: crate::GoesOnBy,
    pub is_the_pelican: bool,
    /// Its warning was given at the picture's edge, so it comes in with its telegraph spent.
    pub was_warned: bool,
    /// How old it is, for one sent into the middle of its beat.
    pub aged: f64,
}

/// What a live event may be told. The old game's calls of an `EventInstance` from another part are these, one each.
#[derive(Clone, Debug)]
pub enum EventWord {
    /// It ends and goes out of sight.
    Retire,
    /// It is taken out of the world at once, seen or not.
    TakeAway,
    /// It makes no noise from here on.
    Silence,
    GoOnBy(crate::GoesOnBy),
    /// It stands this many seconds more before it moves.
    HoldStill(f64),
    /// One of its men is out, as this event.
    LetOut(EventId),
    LetsOutAs(Rc<EventDef>),
    /// It notices her here, with this notice in place of its own, and stands for it or not.
    NoticeHer {
        her: Vec2,
        notice: Option<f64>,
        stand: bool,
    },
    /// It goes away because its task is done.
    LeaveForACompletedTask,
    /// It walks this way out, at this speed (its own where `None`), and keeps off this ground.
    LeaveAlong {
        way: Vec<Vec2>,
        speed: Option<f64>,
        keep_off: base::CellRect,
    },
    /// It goes in at this door and is gone there.
    GoInAt(DoorIn),
    MoveTo(Vec2),
    /// The guard's own words, from the checkpoint.
    StartTheChat,
    GiveUpTheChase,
    RaiseTheGuardsHand(bool),
    LetAGuardOut,
}

/// A door a figure goes in at.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct DoorIn {
    pub door: Vec2,
    pub inward: Vec2,
    /// It waits its turn in this hut's line first.
    pub through: Option<facts::GateId>,
}

/// What a look draws an event from. It is made for every event the picture may show, once a step, and holds nothing a
/// look could decide anything by.
#[derive(Clone, Debug)]
pub struct EventSeen {
    pub id: EventId,
    pub row: Rc<EventDef>,
    pub place: Vec2,
    /// The place of the step before; a picture is drawn between the two.
    pub place_before: Vec2,
    pub facing: Vec2,
    /// The way its long side runs.
    pub axis: Vec2,
    pub phase: EventPhase,
    /// Seconds it has existed, telegraph included.
    pub clock: f64,
    pub age: f64,
    /// The distance it covered since it began, which its stride is read from.
    pub travelled: f64,
    pub covered_last_step: f64,
    pub is_walking: bool,
    /// How loud it is now, of its own most.
    pub intensity: f64,
    /// Which of several pictures of its row.
    pub variant: u32,
    pub is_the_pelican: bool,
    pub is_silenced: bool,
    pub is_on_a_call: bool,
    /// The way to her, where the figure looks at her.
    pub looks_at_her: Option<Vec2>,
    /// The caret over it, `None` for none.
    pub caret: Option<Caret>,
    pub guard: Option<GuardNow>,
    /// The pieces a barrier of several is made of: each piece's name and where it stands.
    pub pieces: Vec<(&'static str, Vec2)>,
    /// Somebody it holds, where he stood and his coat.
    pub holds: Option<(Vec2, Color)>,
    /// The birds or beasts it is made of: place round its own, velocity, and how far each is in its stride.
    pub flock: Vec<(Vec2, Vec2, f64)>,
    /// The solid part of a body of several slices, along its long side.
    pub footprint: Rect,
    /// How far it stepped into a doorway, 0 to 1.
    pub into_the_door: f64,
}

/// A caret over a thing.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Caret {
    /// It ends the day: doubled and red.
    pub is_lethal: bool,
    /// It has not started: hollow, and it flashes.
    pub is_hollow: bool,
    /// How strong, 0 to 1.
    pub strength: f64,
}

/// The live events of a test: what is given or spawned is live, what is told to them is written down, and a plan streamed
/// in stands where it was placed.
#[derive(Clone, Debug, Default)]
pub struct FakeEvents {
    pub live: crate::Seats<EventNow>,
    pub loudest: Vec<(EventId, f64)>,
    pub spawned: Vec<(EventId, Spawn)>,
    pub told: Vec<(EventId, EventWord)>,
    pub streamed: Vec<(PlanId, bool)>,
    pub swapped: Vec<(Vec<PlanId>, PlanId)>,
    /// The plans whose event may set off.
    pub may_set_off: Vec<PlanId>,
    /// Every one that comes is the pelican.
    pub rolls_the_pelican: bool,
}

impl FakeEvents {
    /// Makes an event live, `event` with the number it gets.
    pub fn stand(&mut self, event: EventNow) -> EventId {
        let id = self.live.seat(event);
        self.live.get_mut(id).expect("it just sat down").id = id;
        id
    }

    fn of_plan(&self, plan: PlanId) -> Option<EventId> {
        let is_its = |id: &&EventId| {
            self.live
                .get(**id)
                .is_some_and(|event| event.plan == Some(plan))
        };
        self.live.ids().iter().find(is_its).copied()
    }
}

impl EventNow {
    /// An event of `row` that runs at `place`, does nothing and is solid nowhere: what a test changes from.
    pub fn standing(row: &Rc<EventDef>, place: Vec2) -> Self {
        Self {
            id: EventId {
                seat: 0,
                filling: 0,
            },
            plan: None,
            row: Rc::clone(row),
            logged_name: row.id().to_owned(),
            place,
            body_place: place,
            facing: Vec2::new(0.0, 1.0),
            velocity: Vec2::new(0.0, 0.0),
            phase: EventPhase::Running,
            age: 0.0,
            reach: EventReach::default(),
            is: EventIs::default(),
            solid: None,
            solid_box: None,
            drawn: Rect::at(place, Vec2::new(0.0, 0.0)),
            ways: Vec::new(),
            guard: None,
            vehicle: None,
        }
    }
}

impl LiveEvents for FakeEvents {
    fn ids(&self) -> &[EventId] {
        self.live.ids()
    }
    fn now(&self, id: EventId) -> Option<&EventNow> {
        self.live.get(id)
    }
    fn bodies_on(&self, stretch: Rect) -> Vec<EventId> {
        let on = |id: &&EventId| {
            self.now(**id).is_some_and(|event| {
                event
                    .solid_box
                    .is_some_and(|solid| solid.intersects(stretch))
            })
        };
        self.ids().iter().filter(on).copied().collect()
    }
    fn loudest_at(&self, id: EventId, _place: Vec2) -> f64 {
        self.loudest
            .iter()
            .find(|line| line.0 == id)
            .map_or(0.0, |line| line.1)
    }
    fn mean_at(&self, id: EventId, place: Vec2) -> f64 {
        self.loudest_at(id, place)
    }
}

impl EventsAtHand for FakeEvents {
    fn rolls_a_pelican(&mut self, _row: &Rc<EventDef>) -> bool {
        self.rolls_the_pelican
    }
    fn spawn(&mut self, _on: &mut GroundAndPlans<'_>, asked: &Spawn) -> EventId {
        let mut event = EventNow::standing(&asked.row, asked.at);
        event.facing = asked.facing;
        event.ways.clone_from(&asked.route);
        event.age = asked.aged;
        event.is.warned_of = asked.was_warned;
        event.is.drawn_as_the_pelican = asked.is_the_pelican;
        let id = self.stand(event);
        self.spawned.push((id, asked.clone()));
        id
    }
    fn tell(&mut self, _on: &mut GroundAndPlans<'_>, id: EventId, word: EventWord) {
        match word {
            EventWord::TakeAway => drop(self.live.take(id)),
            EventWord::Retire => {
                if let Some(event) = self.live.get_mut(id) {
                    event.phase = EventPhase::Leaving;
                }
            }
            _ => {}
        }
        self.told.push((id, word));
    }
    fn stream(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        plan: PlanId,
        into_the_world: bool,
    ) -> Option<EventId> {
        self.streamed.push((plan, into_the_world));
        if let Some(here) = self.of_plan(plan) {
            if !into_the_world {
                self.live.take(here);
            }
            return into_the_world.then_some(here);
        }
        into_the_world.then(|| {
            let what = on.plans.plan(plan);
            let mut event = EventNow::standing(what.row(), what.placed_at());
            event.plan = Some(plan);
            self.stand(event)
        })
    }
    fn move_the_body(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId) {
        let at = on.plans.plan(plan).placed_at();
        if let Some(event) = self.of_plan(plan).and_then(|id| self.live.get_mut(id)) {
            event.place = at;
        }
    }
    fn swap_section(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        gone: &[PlanId],
        new: PlanId,
    ) -> Option<EventId> {
        self.swapped.push((gone.to_vec(), new));
        for plan in gone {
            self.stream(on, *plan, false);
        }
        self.stream(on, new, true)
    }
    fn may_set_off(&self, plan: PlanId) -> bool {
        self.may_set_off.contains(&plan)
    }
    fn set_off(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId) -> Option<EventId> {
        self.may_set_off(plan)
            .then(|| self.stream(on, plan, true))
            .flatten()
    }
    fn let_go_of_the_last(&mut self, _on: &mut GroundAndPlans<'_>, plan: PlanId, _her: Vec2) {
        if let Some(event) = self.of_plan(plan).and_then(|id| self.live.get_mut(id)) {
            event.plan = None;
        }
    }
}

/// The day's plans while she walks: dawn's, and what her walk adds to them. One list, kept by `events-sent-to-her` and
/// read by the manager (which streams them), the resistance and the cordon. Replaces what others ask of
/// `src/events/simulation/walk_events.gd` and `plans_within_reach.gd`.
///
/// **A plan and its day stand apart**: what was decided ([`EventPlan`]), and what the walk made of it ([`PlanToday`]:
/// spent, has been in the world, silenced, where its event stands now, what it was in the middle of). Both are found by
/// the plan's number.
pub trait DaysPlans {
    /// Every plan's number, dawn's first, in the order they were laid. The order decides who is streamed in first, so a
    /// plan that is laid again keeps its number and its place.
    fn ids(&self) -> &[PlanId];
    /// The plan. A number is never taken off the day's list.
    fn plan(&self, id: PlanId) -> &EventPlan;
    fn today(&self, id: PlanId) -> &PlanToday;
    /// Those that stand within `reach` of `at` by where they were placed, in the list's order.
    fn within(&self, at: Vec2, reach: f64) -> Vec<PlanId>;
    /// Lays a new plan down at the end of the list.
    fn add(&mut self, plan: EventPlan) -> PlanId;
    /// The plan stands where `sited` does: its place, its route, its facing and its role are taken over
    /// ([`EventPlan::stand_where`]), and nothing else of it changes. This is how her walk lays what is already owed, and
    /// lays it again where she turned away. [`DaysPlans::within`] finds it at its new place from then on.
    fn stand_where(&mut self, id: PlanId, sited: &EventPlan);
    /// To change what its place does not hang on: its facing, its role, its mast.
    fn plan_mut(&mut self, id: PlanId) -> &mut EventPlan;
    fn today_mut(&mut self, id: PlanId) -> &mut PlanToday;
}

/// Plans in a list, as the real ones are but for the speed of [`DaysPlans::within`].
#[derive(Clone, Debug, Default)]
pub struct FakePlans {
    ids: Vec<PlanId>,
    plans: Vec<(EventPlan, PlanToday)>,
}

impl FakePlans {
    fn line(&self, id: PlanId) -> usize {
        self.ids
            .iter()
            .position(|here| *here == id)
            .expect("a plan of this day")
    }
}

impl DaysPlans for FakePlans {
    fn ids(&self) -> &[PlanId] {
        &self.ids
    }
    fn plan(&self, id: PlanId) -> &EventPlan {
        &self.plans[self.line(id)].0
    }
    fn today(&self, id: PlanId) -> &PlanToday {
        &self.plans[self.line(id)].1
    }
    fn within(&self, at: Vec2, reach: f64) -> Vec<PlanId> {
        let near = |id: &&PlanId| {
            let plan = self.plan(**id);
            plan.is_placed() && plan.placed_at().distance_to(at) <= reach
        };
        self.ids.iter().filter(near).copied().collect()
    }
    fn add(&mut self, plan: EventPlan) -> PlanId {
        let id = PlanId(u32::try_from(self.ids.len()).expect("few"));
        self.ids.push(id);
        let today = PlanToday::of(&plan);
        self.plans.push((plan, today));
        id
    }
    fn stand_where(&mut self, id: PlanId, sited: &EventPlan) {
        self.plan_mut(id).stand_where(sited);
    }
    fn plan_mut(&mut self, id: PlanId) -> &mut EventPlan {
        let line = self.line(id);
        &mut self.plans[line].0
    }
    fn today_mut(&mut self, id: PlanId) -> &mut PlanToday {
        let line = self.line(id);
        &mut self.plans[line].1
    }
}

/// Any world of a test, with what was laid on its ground written down. The world itself does not change: a test that needs
/// ground shut by a body draws it shut.
#[derive(Clone, Debug)]
pub struct FakeGround<W> {
    pub world: W,
    pub held: Vec<(BodyOwner, Vec<Cell>)>,
}

impl<W: WorldMap> WorldMap for FakeGround<W> {
    fn blocked(&self) -> &facts::BlockedLayer {
        self.world.blocked()
    }
    fn day_record_version(&self) -> i64 {
        self.world.day_record_version()
    }
    fn fixtures(&self) -> &facts::CityFixtures {
        self.world.fixtures()
    }
    fn grid(&self) -> &base::TileGrid {
        self.world.grid()
    }
    fn ground_rule(&self) -> &base::GroundRule {
        self.world.ground_rule()
    }
    fn size_in_tiles(&self) -> Cell {
        self.world.size_in_tiles()
    }
    fn is_walkable(&self, tile: Cell) -> bool {
        self.world.is_walkable(tile)
    }
    fn walk_tiles(&self) -> &[u8] {
        self.world.walk_tiles()
    }
}

impl<W: WorldMap> HoldsGround for FakeGround<W> {
    fn city(&self) -> Option<CityNow<'_>> {
        None
    }
    fn obstruct(&mut self, owner: BodyOwner, tiles: &[Cell], _lanes_shut: &ShutLanes) {
        self.release(owner);
        self.held.push((owner, tiles.to_vec()));
    }
    fn release(&mut self, owner: BodyOwner) {
        self.held.retain(|(here, _)| *here != owner);
    }
}

/// The city of a test: a map and its day, which a body laid on the ground really changes.
#[derive(Clone, Debug)]
pub struct FakeCity {
    pub map: facts::CityMap,
    pub today: facts::Today,
}

impl FakeCity {
    fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }
}

impl WorldMap for FakeCity {
    fn blocked(&self) -> &facts::BlockedLayer {
        self.today.blocked()
    }
    fn has_ground(&self) -> bool {
        true
    }
    fn day_record_version(&self) -> i64 {
        self.now().day_record_version()
    }
    fn fixtures(&self) -> &facts::CityFixtures {
        self.map.fixtures()
    }
    fn lattice(&self) -> Option<&base::StreetLattice> {
        Some(self.map.lattice())
    }
    fn grid(&self) -> &base::TileGrid {
        self.map.grid()
    }
    fn ground_rule(&self) -> &base::GroundRule {
        self.map.ground_rule()
    }
    fn size_in_tiles(&self) -> Cell {
        self.map.size_in_tiles()
    }
    fn is_walkable(&self, tile: Cell) -> bool {
        self.map.is_walkable(tile)
    }
    fn walk_tiles(&self) -> &[u8] {
        self.today.walk_tiles()
    }
}

impl HoldsGround for FakeCity {
    fn city(&self) -> Option<CityNow<'_>> {
        Some(self.now())
    }
    fn obstruct(&mut self, owner: BodyOwner, tiles: &[Cell], lanes_shut: &ShutLanes) {
        self.today.obstruct_body(owner, tiles, lanes_shut);
    }
    fn release(&mut self, owner: BodyOwner) {
        self.today.release_obstruction(owner);
    }
}
