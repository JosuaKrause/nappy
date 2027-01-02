//! **The seam "the live events"**: what stands and moves in the world as an event, by number.
//!
//! Others hold an [`facts::EventId`] and never an event. What they read is one value, [`EventNow`], which `an-event` makes at
//! the end of each event's own step and the manager keeps; what they want done they ask of [`EventsAtHand`]. What a look
//! draws is another value, [`EventSeen`]. What the manager itself does with an event is [`crate::LiveEvent`]. Replaces what the 45 scripts that name `EventInstance` read of it, and what
//! `EventManager` gave out.

use crate::WhatComesToStand;
use base::{Cell, Color, GroundShape, Rect, ShutLanes, Vec2, floats::maxf};
use facts::{
    BodyOwner, BodyStance, CityNow, EventId, EventPlan, Gates, Moves, PlanId, PlanToday, WorldMap,
};
use rows::EventDef;
use std::rc::Rc;

/// What others read of one live event. Nothing here is worked out by a reader again: a flag says what the event answers
/// for itself, a reach how far.
#[derive(Clone, Debug)]
pub struct EventNow {
    pub id: EventId,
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
    /// Seconds it has existed, its telegraph and its wait included.
    pub age: f64,
    pub reach: EventReach,
    pub is: EventIs,
    /// What it stands on, `None` for one with no solid part. It lies along [`EventSeen::axis`]. A car has one as soon as it
    /// stood clear of her once, driving or not.
    pub solid: Option<(GroundShape, Vec2)>,
    /// The box round that, turned as it is. **A car that drives has an empty one at its middle**: its body is
    /// [`EventNow::solid`], as long as its vehicle, and closes no ground.
    pub solid_box: Option<Rect>,
    /// What it draws, on the ground.
    pub drawn: Rect,
    /// The places of the way it was given; none, or one, for a thing that stands.
    pub ways: Vec<Vec2>,
    /// The way it still has on its way out, where it was given one ([`EventWord::LeaveAlong`]); empty for none.
    pub way_left: Vec<Vec2>,
    /// What a loss by it is called in the log and the counts: the row's own word for it, else [`EventNow::logged_name`].
    pub loss_name: String,
    pub guard: Option<GuardNow>,
    pub vehicle: Option<VehicleNow>,
}

/// Where an event is in its life. The two kinds of end differ: one on its way out is still drawn and costs nothing. All
/// before [`EventPhase::Leaving`] stand in the world as what they are.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum EventPhase {
    /// It waits for her to come near.
    Waiting,
    /// Its warning is up.
    Telegraphing,
    Running,
    /// The officer has reached her and stands with her.
    Stopped,
    /// It stands where its route ended, for the rest of the day.
    Parked,
    /// Its guard is gone for good and it is only its barrier.
    BarrierAlone,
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
    /// As [`crate::EventState::is_waiting`], [`crate::EventState::is_telegraphing`],
    /// [`crate::EventState::is_past_its_warning`] and [`crate::EventState::is_standing_for_its_notice`]: none of the four is
    /// a phase by another name.
    pub waiting: bool,
    pub telegraphing: bool,
    pub past_its_warning: bool,
    pub standing_for_its_notice: bool,
    /// It warns by how near she is ([`crate::EventState::warns_by_radius`]).
    pub warning_by_radius: bool,
    /// Its guard's raised hand is all the warning it gives, so nothing is marked over her for it.
    pub warning_by_his_hand_alone: bool,
    /// It pursues her and its charge has begun, and it neither waits nor is over or on its way out.
    pub chasing: bool,
    /// It stands at her, so near that it need not come nearer, and has not stopped her.
    pub at_her: bool,
    /// The officer has stopped her.
    pub stopping_her: bool,
    /// It answers a call: its lights are on.
    pub on_a_call: bool,
    /// It stands facing her for a moment, since the way to her is shut.
    pub facing_her_shut_off: bool,
    /// It is inside a hut and drawn nowhere.
    pub inside: bool,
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
    /// When the boom last went up or down, on the event's own clock; as long ago as can be for one that has not moved.
    pub moved_at: f64,
    /// He stops her, and whether he would again after he did once.
    pub detains_her: bool,
    pub detains_again: bool,
    pub inspects_her: bool,
    pub is_chatting: bool,
    pub has_chatted: bool,
    pub is_warning: bool,
    /// He left after her and the barrier stands alone. True from when he sets off for good, while he still walks away,
    /// since the mark over her head leaves his barrier alone from then on.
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
    /// Those that are out: it waits until each is gone, and the one that stops her calls the others off.
    pub officers: Vec<EventId>,
    /// For each man of [`VehicleNow::officers_owed`], in their order, the **places** he may get out at, in the order they are
    /// tried: the door on her side, the other door, the vehicle's own place, which is taken where none is open. The first
    /// that is open is his. None is left out for being near her, which was asked before the vehicle stopped, and nobody
    /// sorts them again. They hold for the row last told by [`EventWord::LetsOutAs`].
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
    /// What its look draws it from, `None` for one that is gone. The root hands it to the look.
    fn seen(&self, id: EventId) -> Option<&EventSeen>;
    /// Those whose solid box touches `stretch`, in the order they came.
    fn bodies_on(&self, stretch: Rect) -> Vec<EventId>;
    /// The most it gives at `place` over its whole beat, a second.
    fn loudest_at(&self, id: EventId, place: Vec2) -> f64;
    /// What it gives at `place` over its beat on average, a second.
    fn mean_at(&self, id: EventId, place: Vec2) -> f64;
    /// What it has put on her meter so far, nothing for one that is gone.
    fn landed(&self, id: EventId) -> crate::Landed;
    /// The solid pieces of its body, each with its own middle, shape and axis, `None` for a row with no fixed body: for
    /// whether a barrier holds her off, which [`EventNow::solid_box`] is too wide to say of a turned one.
    fn stance(&self, id: EventId) -> Option<&BodyStance>;
    /// Whether it ends her day with her as she stands ([`crate::LiveEvent::ends_her_day_at`]). [`EventReach::core`] is not
    /// that answer for a car, nor for one that chases her from behind a wall.
    fn ends_her_day_at(
        &self,
        id: EventId,
        world: &dyn WorldMap,
        ways: &dyn crate::WayFinder,
        her: &crate::HerNow,
    ) -> bool;
    /// Whether a car of the events comes at her where she stands within its horn's time; no for whatever does not drive.
    fn closes_on(&self, id: EventId, world: &dyn WorldMap, her: &crate::HerNow) -> bool;
    /// Whether its noise reaches `at`, in the shape it is priced in: an ellipse stretched ahead of one that moves, a line
    /// round a long body, each bird by itself. [`EventReach::heard`] is the farthest of it and no circle.
    fn field_reaches(&self, id: EventId, at: Vec2) -> bool;
    /// The checkpoint that would begin to hold her with her at `at`, `None` where none would: the nearest of those she is
    /// near enough to. Only the manager knows it, of its doors.
    fn would_hold_her(&self, at: Vec2) -> Option<EventId>;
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
    /// Makes an event and puts it into the world at the end of the list. The heaps where it will stand give way before it
    /// is made ([`HoldsGround::make_way_for`]), its body is written after.
    fn spawn(&mut self, on: &mut GroundAndPlans<'_>, asked: &Spawn) -> EventId;
    /// Whether the next one of this row comes as the pelican. It takes a draw from the pelican's own bag, which goes on
    /// over the days of a run, so it is asked once for each that comes, and every draw is told, whatever came up
    /// ([`crate::Told::PelicanDrawn`]).
    fn rolls_a_pelican(&mut self, on: &mut GroundAndPlans<'_>, row: &Rc<EventDef>) -> bool;
    /// Tells a live event something, which it does at once. A number that finds nothing is let pass, since the event may
    /// have ended this step.
    fn tell(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        her: Option<&crate::HerNow>,
        id: EventId,
        word: EventWord,
    );
    /// The same, lent the crowd ([`LiveEvent::hear_in_the_crowd`]): how the manager says which vehicle a man got out of.
    fn tell_in_the_crowd(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        her: Option<&crate::HerNow>,
        crowd: &crate::CrowdAtHand<'_>,
        id: EventId,
        word: EventWord,
    );
    /// Brings the plan's event into the world now, or takes it out and keeps its state in the plan.
    fn stream(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        plan: PlanId,
        into_the_world: bool,
    ) -> Option<EventId>;
    /// The plan stands at a new place, and so does its event where it is in the world. The ground the plan's body held is
    /// given back, then the new one is taken ([`GroundAndPlans::take_the_ground_of`]). Whoever calls
    /// [`DaysPlans::stand_where`] calls this right after, and writes no ground itself.
    fn move_the_body(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId);
    /// The plans `gone` leave the street for `new` in one step, so that no gap is seen; the new event where it is live.
    /// `new` is in the day's list with its ground taken ([`GroundAndPlans::lay`]) as this is called; of `gone` the ground
    /// is given back here.
    fn swap_section(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        gone: &[PlanId],
        new: PlanId,
    ) -> Option<EventId>;
    /// The plan's event, where it is in the world. Whoever brings the events in and out keeps this, and no event says it of
    /// itself: a plan may let go of one that stays ([`EventsAtHand::let_go_of_the_last`]).
    fn of_plan(&self, plan: PlanId) -> Option<EventId>;
    /// Whether the plan's waiting event may set off: it has a place, is not over for the day and has no event in the
    /// world. Asked before a warning of it goes up, so that none goes up for a plan that is over.
    fn may_set_off(&self, plans: &dyn DaysPlans, plan: PlanId) -> bool;
    /// Lets it set off, `None` where it may not after all.
    fn set_off(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId) -> Option<EventId>;
    /// A plan that comes whenever she steps on its ground lets go of the event it sent last, so that it can send again.
    fn let_go_of_the_last(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId, her: Vec2);
}

/// What an event that comes, goes or moves is written on: the ground its body shuts, the plan that keeps its state, the
/// list of who stands where, and the list of what happened. Handed along with each word to [`EventsAtHand`], since all of
/// it changes at once and the next question reads it. The way-finder stands with it, since a thing that is made or comes
/// back is set where the ground lets it stand.
pub struct GroundAndPlans<'a> {
    pub ground: &'a mut dyn HoldsGround,
    pub ways: &'a dyn crate::WayFinder,
    pub plans: &'a mut dyn DaysPlans,
    /// Who stands where and means to step where. An event joins the list as it is made and leaves it as it is taken out.
    pub moves: &'a mut Moves,
    /// The booms of the day's checkpoints, up or down. `crowd` moves them, for the cars and for her; the event
    /// that draws one reads it.
    pub gates: &'a Gates,
    pub told: &'a mut Vec<crate::Told>,
}

impl GroundAndPlans<'_> {
    /// Lays a plan down after dawn, at the end of the day's list, with its ground taken: the one way to do it, for a unit
    /// drawn as she comes near, for what is sent to her and for the resistance. A plan with no place yet takes no ground
    /// until it is given one ([`EventsAtHand::move_the_body`]).
    ///
    /// Dawn's own plans are in the list as the day begins. The manager writes the ground of each then, in the list's
    /// order; there is no car and no heap yet that could be in the way.
    pub fn lay(&mut self, plan: EventPlan) -> PlanId {
        let id = self.plans.add(plan);
        self.take_the_ground_of(id);
        id
    }

    /// The body of a plan laid after dawn takes its ground, in this order: the heaps on it give way, the body's tiles are
    /// written on the map, and the cars on those tiles are to be taken off. A car so taken off is set down again with the
    /// body already there.
    pub fn take_the_ground_of(&mut self, id: PlanId) {
        let plan = self.plans.plan(id);
        if !plan.is_placed() {
            return;
        }
        self.ground
            .make_way_for(WhatComesToStand::Plan(id), &*self.plans);
        if !plan.row().stands_as_a_fixed_body() {
            return;
        }
        let stance = BodyStance::of_plan(&*self.ground, plan);
        let tiles = obstruct_with(self.ground, BodyOwner::Plan(id), &stance);
        self.ground.clear_of_cars(&tiles);
    }
}

/// Writes the tiles and the lanes a body shuts on the ground, and answers with the tiles, each once, in the order of the
/// body's pieces; nothing for a row with no fixed body. Replaces `EventSpawner.record_the_stance()`.
pub fn obstruct_with(
    ground: &mut dyn HoldsGround,
    owner: BodyOwner,
    stance: &BodyStance,
) -> Vec<Cell> {
    let mut shut = ground.lattice().map(ShutLanes::new);
    let mut tiles = Vec::new();
    if stance.row().stands_as_a_fixed_body() {
        for piece in stance.pieces() {
            if let Some(lanes) = &mut shut {
                piece.shut_lanes(lanes);
            }
            for tile in piece.tiles(ground.grid()) {
                if !tiles.contains(&tile) {
                    tiles.push(tile);
                }
            }
        }
        if let Some(lanes) = &mut shut {
            lanes.shut_to_walkers(&stance.lanes_beside_it_she_cannot_pass(&*ground));
        }
    }
    ground.obstruct(owner, &tiles, shut.as_ref());
    tiles
}

/// The ground of now, to read and to hold: the city with its day, or the building. The root implements it over the map,
/// [`facts::Today`] and the day's heaps ([`crate::Dressing`]), which it owns in separate fields.
pub trait HoldsGround: WorldMap {
    /// The city, `None` in the building.
    fn city(&self) -> Option<CityNow<'_>>;
    /// A body shuts these tiles, and of the streets' lanes these; `None` on ground with no streets. Whatever the same one
    /// held before is open again.
    fn obstruct(&mut self, owner: BodyOwner, tiles: &[Cell], lanes_shut: Option<&ShutLanes>);
    fn release(&mut self, owner: BodyOwner);
    /// The calm ground of the day is worked out anew, at once, since a block's arc has gone on in the middle of the day:
    /// a park that is taken stops being calm for whatever is placed or asked next. Nothing in the building. The root does
    /// it by [`facts::Today::recompute_calm`].
    fn recompute_calm(&mut self, blocks: &facts::CityState);
    /// The heaps of garbage where `what` will stand are moved aside now, each written anew where it went, since the
    /// next question about the ground reads them ([`crate::Dressing::make_way_for`]). Nothing for a thing that stands
    /// on no ground.
    fn make_way_for(&mut self, what: WhatComesToStand<'_>, plans: &dyn DaysPlans);
    /// Notes tiles a body was laid on after dawn, for the cars on them. The root hands them to
    /// [`crate::CarsMakeWay::recycle_cars_on`] when the part that laid the body has stepped
    /// ([`crate::StepPart::CarsMakeWay`]), always before the crowd steps.
    fn clear_of_cars(&mut self, tiles: &[Cell]);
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
    /// How long it rests after its men are back, in seconds, where its plan says one.
    pub rests_for: f64,
    /// The boom it draws, for the barrier of a street door.
    pub gate: Option<facts::GateId>,
}

impl Spawn {
    /// A row that comes to stand at `at` and faces `facing`, new, with no route and nothing said of it.
    pub fn at(row: &Rc<EventDef>, at: Vec2, facing: Vec2) -> Self {
        Self {
            row: Rc::clone(row),
            at,
            facing,
            route: Vec::new(),
            goes_on_by: crate::GoesOnBy::ItsRouteAlone,
            is_the_pelican: false,
            was_warned: false,
            aged: 0.0,
            rests_for: 0.0,
            gate: None,
        }
    }

    /// What the manager streams in for `plan`; its save is restored after.
    pub fn of_plan(plan: &EventPlan) -> Self {
        Self {
            route: plan.walks().to_vec(),
            rests_for: plan.rests_for(),
            gate: plan.gate(),
            ..Self::at(plan.row(), plan.placed_at(), plan.faces())
        }
    }
}

/// What a live event may be told. The old game's calls of an `EventInstance` from another part, and from another event,
/// are these, one each.
#[derive(Clone, Debug)]
pub enum EventWord {
    /// It is over: it goes its own way out of her sight, or parks where its row parks.
    Retire,
    /// It is gone at once, seen or not, and leaves the list at the next [`crate::EventsPart::Repeats`].
    TakeAway,
    /// It makes no noise from here on.
    Silence,
    GoOnBy(crate::GoesOnBy),
    /// It stands this many seconds more before it moves.
    HoldStill(f64),
    /// One of its men is out, as this event. The manager tells that one in turn whose man he is
    /// ([`EventWord::GotOutOf`]).
    LetOut(EventId),
    /// This event is a man who got out of that vehicle or hut, which stands `at`, and the one he walks back to
    /// (`EventInstance.walk_back_to()`). He turns away from it, unless he stands on it, and in the same breath to the one
    /// he is after where there is one ([`crate::Begin::ComingOutOf`]). Nothing for one that is no man on foot.
    GotOutOf {
        vehicle: EventId,
        at: Vec2,
    },
    LetsOutAs(Rc<EventDef>),
    /// It notices her here, with this notice in place of its own, and stands for it or not.
    NoticeHer {
        her: Vec2,
        notice: Option<f64>,
        stand: bool,
    },
    /// It goes away because its task is done.
    LeaveForACompletedTask,
    /// It walks this way out, at this speed (its own where `None`), and keeps off this ground. One on its way out already
    /// takes this one; nothing for one that is gone, parked, only its barrier or a guard who left it. It parks nowhere, and
    /// one that leaves something behind is simply gone.
    LeaveAlong {
        way: Vec<Vec2>,
        speed: Option<f64>,
        keep_off: base::CellRect,
    },
    /// It goes in at this door and is gone there.
    GoInAt(DoorIn),
    /// It stands here from now on. The manager moves its body with it: it gives the ground back, has the heaps at the new
    /// place give way ([`HoldsGround::make_way_for`]), tells the event, and writes the new ground.
    MoveTo(Vec2),
    /// The guard's own words, from the checkpoint.
    StartTheChat,
    GiveUpTheChase,
    RaiseTheGuardsHand(bool),
    /// A guard goes through this hut's door, out or in: it opens for him and shuts by itself.
    OpenTheDoor,
    /// A scene recipe takes it into its hand: from here on it steps only as it is walked on by so many seconds.
    HoldByHand,
    WalkOnByHand(f64),
    /// How she ran past it so far is forgotten, for a recipe that begins anew.
    ForgetHerRun,
}

/// A figure is sent in at the power station's front door, and is gone there.
///
/// **Which door is not this word's to say.** It goes to the station's (`facts::StationWay`) and waits at every hut in
/// front of it, so nobody reads the three fields. Whoever sends it owes the first way alone, as the event's route, which
/// `facts::StationWay::first_way` lays. The event lays the flood toward the door anew as it hears this, and by it gives
/// the figure its way again where ground shuts on it.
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
    /// The place of the step before; a picture is drawn between the two. It is [`EventSeen::place`] once the event was put
    /// down, moved or came back, so that nothing slides there.
    pub place_before: Vec2,
    /// Where its solid part stands: its place, or where the barrier stands whose guard walks elsewhere.
    pub body_place: Vec2,
    pub facing: Vec2,
    /// The way its long side runs.
    pub axis: Vec2,
    pub phase: EventPhase,
    /// What the event is, whole, for the rule of a pose, which asks more of it than the three below say again.
    pub is: EventIs,
    /// As the three of [`EventIs`], none of which is a phase by another name: a pose hangs on them. One that holds still
    /// through its warning does so while it is telegraphing and its row says so ([`EventDef::holds_still`]).
    pub is_waiting: bool,
    pub is_telegraphing: bool,
    pub is_standing_for_its_notice: bool,
    /// It was given a way of more than one place, so what it draws may bob as it goes.
    pub has_a_way: bool,
    /// Seconds it has existed, telegraph included.
    pub clock: f64,
    pub age: f64,
    /// The distance it covered since it began, which its stride is read from.
    pub travelled: f64,
    pub covered_last_step: f64,
    pub is_walking: bool,
    /// How each figure of it holds itself while it stands: its own, then those of the men at its posts, by side; at a barrier
    /// nobody has left there is none of its own. Empty for a thing that is no figure. The event keeps a [`crate::StandingMotion`] for each and takes it on in its step.
    pub stands: Vec<crate::StandsNow>,
    /// The way of eight it is drawn in, kept until it has turned well past it.
    pub way: u8,
    /// The street has power, so its lamp burns.
    pub has_power: bool,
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
    /// Who stands and walks at a barrier whose guard may leave it, `None` for any other row.
    pub posts: Option<PostsSeen>,
    /// Where the placards of a protest point ([`crate::AroundAnEvent::placards_point_at`]), `None` for nowhere.
    pub placards_point_at: Option<Vec2>,
    /// Somebody it holds, where he stood and his coat.
    pub holds: Option<(Vec2, Color)>,
    /// The birds or beasts it is made of, in the order they were scattered; empty for a thing that is no flock.
    pub flock: Vec<BirdSeen>,
    /// The solid part of a body of several slices, along its long side.
    pub footprint: Rect,
    /// How far it stepped into a doorway, 0 to 1.
    pub into_the_door: f64,
    /// The way it came, the oldest place first and its own last, for those who go behind it ([`place_back`]); empty for
    /// one nobody follows.
    pub trail: Vec<Vec2>,
    /// The ground those behind it have covered since it began, whatever moved it, which their strides go by; 0 with an empty
    /// trail.
    pub trail_covered: f64,
    /// The door of its hut stands open, for a guard who comes out of it.
    pub is_its_door_open: bool,
    /// What its figures and animals are drawn by that goes on from step to step; the event takes it on in its step.
    pub carried: crate::Carried,
    /// How it stands on its street, made where it is put down: what a parked vehicle, what fills a sidewalk, what
    /// shuts a whole street and a roadblock's pieces are drawn from. `None` until it stands somewhere.
    pub stance: Option<Rc<BodyStance>>,
    /// The way from a hut's place to its doorway ([`facts::hut_doorway`]), which picks its booth.
    pub doorway: Cell,
    /// The front behind a street fire, asked once, `None` where it burns on none or the row is no such fire.
    pub front: Option<Rc<crate::FrontParts>>,
}

/// One bird or beast of a flock.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct BirdSeen {
    /// On the ground, round the flock's own place.
    pub place: Vec2,
    /// How far over the ground it is, in px; 0 for one that stands.
    pub lift: f64,
    /// The way it flies or pecks, a unit step.
    pub heading: Vec2,
    /// How fast it goes, for the shape of what it gives.
    pub velocity: Vec2,
    /// Where in its wingbeat it is, in radians.
    pub wingbeat: f64,
}

/// The guards of a roadblock. A side is -1 or 1 along the barrier's long side.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct PostsSeen {
    /// The side the guard who went after her stood on, 0 while nobody has.
    pub chaser_side: i32,
    /// The sides somebody still stands on, in the row's order.
    pub posted: Vec<i32>,
    /// The guard of the far side as he walks away, `None` while he stands and once he is out of the picture.
    pub far_guard: Option<FarGuardSeen>,
}

/// The guard of the far side on his way.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct FarGuardSeen {
    pub place: Vec2,
    /// Where he was a step before, for drawing him between the two.
    pub place_before: Vec2,
    pub heading: Vec2,
    /// px he has walked, which his stride is read from.
    pub travelled: f64,
    /// The way of eight he is drawn in, kept until he has turned well past it.
    pub way: u8,
}

/// The place `back` px behind the last of `trail`, along it; past its oldest place on in the same line. The old
/// `EventTrail.place_back()`.
///
/// **A trail is empty only until its event's first step, and holds two places from then on.** The old one then goes
/// straight back behind its event's heading, which this is not handed: whoever asks with an empty trail does that
/// itself, and is answered the world's corner here.
pub fn place_back(trail: &[Vec2], back: f64) -> Vec2 {
    let Some((&newest, older)) = trail.split_last() else {
        return Vec2::ZERO;
    };
    let mut left = maxf(back, 0.0);
    let mut from = newest;
    for &to in older.iter().rev() {
        let span = from.distance_to(to);
        if left <= span {
            return from.lerp(to, left / span);
        }
        left -= span;
        from = to;
    }
    match trail {
        [oldest, next, ..] => *oldest + next.direction_to(*oldest) * left,
        // One place has no line to go on along.
        _ => from,
    }
}

impl EventSeen {
    /// Whether it lies up and down the picture, its street running across: what a spread, the side a cart shows and a
    /// barrier's kit go by. [`EventSeen::axis`] is another question, and a cart in most streets has another answer to it;
    /// only what stands nowhere yet is taken to lie as its long side runs.
    pub fn lies_up(&self) -> bool {
        let runs_up = || self.axis.y().abs() > self.axis.x().abs();
        let stance = self.stance.as_deref();
        stance.map_or_else(runs_up, BodyStance::lies_vertically)
    }

    /// What a look sees of `event` as it stands, standing still and alone: what a test changes from.
    pub fn of(event: &EventNow) -> Self {
        Self {
            id: event.id,
            row: Rc::clone(&event.row),
            place: event.place,
            place_before: event.place,
            body_place: event.body_place,
            facing: event.facing,
            axis: event.facing,
            phase: event.phase,
            is: event.is,
            is_waiting: event.is.waiting,
            is_telegraphing: event.is.telegraphing,
            is_standing_for_its_notice: event.is.standing_for_its_notice,
            has_a_way: event.ways.len() > 1,
            clock: event.age,
            age: event.age,
            travelled: 0.0,
            covered_last_step: 0.0,
            is_walking: false,
            stands: Vec::new(),
            way: 0,
            has_power: true,
            intensity: 0.0,
            variant: 0,
            is_the_pelican: event.is.drawn_as_the_pelican,
            is_silenced: event.is.silenced,
            is_on_a_call: false,
            looks_at_her: None,
            caret: None,
            guard: event.guard,
            posts: None,
            placards_point_at: None,
            holds: None,
            flock: Vec::new(),
            footprint: Rect::default(),
            into_the_door: 0.0,
            trail: Vec::new(),
            trail_covered: 0.0,
            is_its_door_open: false,
            carried: crate::Carried::default(),
            stance: None,
            doorway: Cell::ZERO,
            front: None,
        }
    }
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
    /// Which event is whose plan's.
    pub of_plans: Vec<(PlanId, EventId)>,
    pub loudest: Vec<(EventId, f64)>,
    pub seen: Vec<EventSeen>,
    pub spawned: Vec<(EventId, Spawn)>,
    /// Where an event comes to stand that is made at the first of the two places, for a vehicle or a
    /// roadblock that is set to its curb.
    pub set_aside: Option<(Vec2, Vec2)>,
    pub told: Vec<(EventId, EventWord)>,
    /// Those of `told` that were lent the crowd, each with the picture that came with it.
    pub told_in_the_crowd: Vec<(EventId, EventWord, base::Rect)>,
    /// Where she stood, for each word of `told` that came with her.
    pub told_of_her: Vec<(EventId, Vec2)>,
    pub streamed: Vec<(PlanId, bool)>,
    pub swapped: Vec<(Vec<PlanId>, PlanId)>,
    /// The plans whose event may set off.
    pub may_set_off: Vec<PlanId>,
    /// Every one that comes is the pelican.
    pub rolls_the_pelican: bool,
    pub landed: Vec<(EventId, crate::Landed)>,
    pub stances: Vec<(EventId, BodyStance)>,
    /// Those that end her day wherever she is, and the one whose door would hold her.
    pub deadly: Vec<EventId>,
    pub would_hold_her: Option<EventId>,
}

impl FakeEvents {
    /// Where one made at `at` comes to stand.
    fn stands_aside(&self, at: Vec2) -> Vec2 {
        let stands = self.set_aside.filter(|(from, _)| *from == at);
        stands.map_or(at, |(_, to)| to)
    }

    /// Makes an event live, `event` with the number it gets.
    pub fn stand(&mut self, event: EventNow) -> EventId {
        let id = self.live.seat(event);
        self.live.get_mut(id).expect("it just sat down").id = id;
        id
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
            way_left: Vec::new(),
            loss_name: row.id().to_owned(),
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
    fn seen(&self, id: EventId) -> Option<&EventSeen> {
        self.seen.iter().find(|seen| seen.id == id)
    }
    fn bodies_on(&self, stretch: Rect) -> Vec<EventId> {
        bodies_on(self, stretch)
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
    fn landed(&self, id: EventId) -> crate::Landed {
        let mut landed = self.landed.iter();
        landed
            .find(|line| line.0 == id)
            .map_or(crate::Landed::default(), |line| line.1)
    }
    fn stance(&self, id: EventId) -> Option<&BodyStance> {
        let mut stances = self.stances.iter();
        stances.find(|line| line.0 == id).map(|line| &line.1)
    }
    fn ends_her_day_at(
        &self,
        id: EventId,
        _world: &dyn WorldMap,
        _ways: &dyn crate::WayFinder,
        _her: &crate::HerNow,
    ) -> bool {
        self.deadly.contains(&id)
    }
    fn closes_on(&self, id: EventId, _world: &dyn WorldMap, _her: &crate::HerNow) -> bool {
        self.live.get(id).is_some_and(|event| event.is.driving)
    }
    fn field_reaches(&self, id: EventId, at: Vec2) -> bool {
        self.live
            .get(id)
            .is_some_and(|event| event.place.distance_to(at) <= event.reach.heard)
    }
    fn would_hold_her(&self, _at: Vec2) -> Option<EventId> {
        self.would_hold_her
    }
}

impl EventsAtHand for FakeEvents {
    fn rolls_a_pelican(&mut self, _on: &mut GroundAndPlans<'_>, _row: &Rc<EventDef>) -> bool {
        self.rolls_the_pelican
    }
    fn spawn(&mut self, _on: &mut GroundAndPlans<'_>, asked: &Spawn) -> EventId {
        let mut event = EventNow::standing(&asked.row, self.stands_aside(asked.at));
        event.facing = asked.facing;
        event.ways.clone_from(&asked.route);
        event.age = asked.aged;
        event.is.warned_of = asked.was_warned;
        event.is.drawn_as_the_pelican = asked.is_the_pelican;
        let id = self.stand(event);
        self.spawned.push((id, asked.clone()));
        id
    }
    fn tell(
        &mut self,
        _on: &mut GroundAndPlans<'_>,
        her: Option<&crate::HerNow>,
        id: EventId,
        word: EventWord,
    ) {
        self.told_of_her.extend(her.map(|her| (id, her.place)));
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
    fn tell_in_the_crowd(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        her: Option<&crate::HerNow>,
        crowd: &crate::CrowdAtHand<'_>,
        id: EventId,
        word: EventWord,
    ) {
        self.told_in_the_crowd
            .push((id, word.clone(), crowd.picture));
        self.tell(on, her, id, word);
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
            let at = self.stands_aside(what.placed_at());
            let id = self.stand(EventNow::standing(what.row(), at));
            self.of_plans.push((plan, id));
            id
        })
    }
    fn move_the_body(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId) {
        on.ground.release(BodyOwner::Plan(plan));
        on.take_the_ground_of(plan);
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
    fn of_plan(&self, plan: PlanId) -> Option<EventId> {
        let mut its = self.of_plans.iter();
        its.find(|(whose, id)| *whose == plan && self.live.get(*id).is_some())
            .map(|(_, id)| *id)
    }
    fn may_set_off(&self, _plans: &dyn DaysPlans, plan: PlanId) -> bool {
        self.may_set_off.contains(&plan)
    }
    fn set_off(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId) -> Option<EventId> {
        self.may_set_off
            .contains(&plan)
            .then(|| self.stream(on, plan, true))
            .flatten()
    }
    fn let_go_of_the_last(&mut self, _on: &mut GroundAndPlans<'_>, plan: PlanId, _her: Vec2) {
        self.of_plans.retain(|(whose, _)| *whose != plan);
    }
}

/// Those of `events` whose solid box touches `stretch`: the one answer of [`LiveEvents::bodies_on`].
pub fn bodies_on(events: &dyn LiveEvents, stretch: Rect) -> Vec<EventId> {
    let on = |id: &&EventId| {
        events.now(**id).is_some_and(|event| {
            event
                .solid_box
                .is_some_and(|solid| solid.intersects(stretch))
        })
    };
    events.ids().iter().filter(on).copied().collect()
}

/// The day's plans while she walks: dawn's, and what her walk adds to them. One list, kept by `the-event-manager` and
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
    /// Puts a new plan at the end of the list and does nothing else. After dawn a plan is laid by [`GroundAndPlans::lay`],
    /// which calls this and takes the plan's ground.
    fn add(&mut self, plan: EventPlan) -> PlanId;
    /// The plan stands where `sited` does: its place, its route, its facing and its role are taken over
    /// ([`EventPlan::stand_where`]), and nothing else of it changes. This is how her walk lays what is already owed, and
    /// lays it again where she turned away. [`DaysPlans::within`] finds it at its new place from then on. Its ground is
    /// moved by [`EventsAtHand::move_the_body`], which is called right after.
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
    /// Where each plan was placed that heaps gave way to, and the tiles the cars have to leave, in the order asked.
    pub made_way: Vec<Vec2>,
    pub cars_leave: Vec<Cell>,
    /// How often the day's calm was worked out anew.
    pub calm_again: u32,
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
    fn has_ground(&self) -> bool {
        self.world.has_ground()
    }
    fn walkable_lut(&self) -> &[u8] {
        self.world.walkable_lut()
    }
    fn ground_lets(&self, tile: Cell, layers: i64) -> bool {
        self.world.ground_lets(tile, layers)
    }
    fn ground_stops(&self, tile: Cell, layers: i64, from: Vec2, to: Vec2) -> bool {
        self.world.ground_stops(tile, layers, from, to)
    }
    fn is_open_to_sight(&self, x: i64, y: i64) -> bool {
        self.world.is_open_to_sight(x, y)
    }
    fn ground_for(&self, mover: facts::Mover) -> Vec<i32> {
        self.world.ground_for(mover)
    }
    fn lattice(&self) -> Option<&base::StreetLattice> {
        self.world.lattice()
    }
    fn is_street(&self, tile: Cell) -> bool {
        self.world.is_street(tile)
    }
    fn is_carriageway(&self, tile: Cell) -> bool {
        self.world.is_carriageway(tile)
    }
    fn is_crossing(&self, tile: Cell) -> bool {
        self.world.is_crossing(tile)
    }
    fn sidewalk_inward(&self, tile: Cell) -> Cell {
        self.world.sidewalk_inward(tile)
    }
    fn corridor_offsets(&self, tile: Cell) -> Cell {
        self.world.corridor_offsets(tile)
    }
    fn junction_box_at(&self, tile: Cell) -> Cell {
        self.world.junction_box_at(tile)
    }
    fn street_kind_at(&self, vertical: bool, tile: Cell) -> base::StreetKind {
        self.world.street_kind_at(vertical, tile)
    }
    fn alley_at(&self, tile: Cell) -> base::CellRect {
        self.world.alley_at(tile)
    }
    fn lot_at(&self, tile: Cell) -> base::CellRect {
        self.world.lot_at(tile)
    }
    fn slope_dir_at(&self, world_position: Vec2) -> i64 {
        self.world.slope_dir_at(world_position)
    }
    fn goes_along_a_wall_from(&self) -> f64 {
        self.world.goes_along_a_wall_from()
    }
}

impl<W: WorldMap> HoldsGround for FakeGround<W> {
    fn city(&self) -> Option<CityNow<'_>> {
        None
    }
    fn obstruct(&mut self, owner: BodyOwner, tiles: &[Cell], _lanes_shut: Option<&ShutLanes>) {
        self.release(owner);
        self.held.push((owner, tiles.to_vec()));
    }
    fn release(&mut self, owner: BodyOwner) {
        self.held.retain(|(here, _)| *here != owner);
    }
    fn recompute_calm(&mut self, _blocks: &facts::CityState) {
        self.calm_again += 1;
    }
    fn make_way_for(&mut self, what: WhatComesToStand<'_>, plans: &dyn DaysPlans) {
        self.made_way.push(what.plan(plans).placed_at());
    }
    fn clear_of_cars(&mut self, tiles: &[Cell]) {
        self.cars_leave.extend_from_slice(tiles);
    }
}

/// The city of a test: a map and its day, which a body laid on the ground really changes.
#[derive(Clone, Debug)]
pub struct FakeCity {
    pub map: facts::CityMap,
    pub today: facts::Today,
    /// As in [`FakeGround`].
    pub made_way: Vec<Vec2>,
    /// How many tiles bodies held each time the heaps gave way, which look for ground none holds.
    pub held_at_each_way: Vec<usize>,
    pub cars_leave: Vec<Cell>,
}

impl FakeCity {
    /// The city as a day begins, with nobody on it.
    pub fn new(map: facts::CityMap) -> Self {
        let today = facts::Today::new(&map);
        Self {
            map,
            today,
            made_way: Vec::new(),
            held_at_each_way: Vec::new(),
            cars_leave: Vec::new(),
        }
    }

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
    fn walkable_lut(&self) -> &[u8] {
        &facts::Tile::WALKABLE
    }
    fn ground_lets(&self, tile: Cell, layers: i64) -> bool {
        self.now().ground_lets(tile, layers)
    }
    fn is_open_to_sight(&self, x: i64, y: i64) -> bool {
        self.now().is_open_to_sight(x, y)
    }
    fn ground_for(&self, mover: facts::Mover) -> Vec<i32> {
        self.now().ground_for(mover)
    }
    fn is_street(&self, tile: Cell) -> bool {
        self.now().is_street(tile)
    }
    fn is_carriageway(&self, tile: Cell) -> bool {
        self.now().is_carriageway(tile)
    }
    fn is_crossing(&self, tile: Cell) -> bool {
        self.now().is_crossing(tile)
    }
    fn sidewalk_inward(&self, tile: Cell) -> Cell {
        self.now().sidewalk_inward(tile)
    }
    fn corridor_offsets(&self, tile: Cell) -> Cell {
        self.now().corridor_offsets(tile)
    }
    fn junction_box_at(&self, tile: Cell) -> Cell {
        self.now().junction_box_at(tile)
    }
    fn street_kind_at(&self, vertical: bool, tile: Cell) -> base::StreetKind {
        self.now().street_kind_at(vertical, tile)
    }
    fn alley_at(&self, tile: Cell) -> base::CellRect {
        self.now().alley_at(tile)
    }
    fn lot_at(&self, tile: Cell) -> base::CellRect {
        self.now().lot_at(tile)
    }
}

impl HoldsGround for FakeCity {
    fn city(&self) -> Option<CityNow<'_>> {
        Some(self.now())
    }
    fn obstruct(&mut self, owner: BodyOwner, tiles: &[Cell], lanes_shut: Option<&ShutLanes>) {
        let lanes = lanes_shut.expect("a city has streets");
        self.today.obstruct_body(owner, tiles, lanes);
    }
    fn release(&mut self, owner: BodyOwner) {
        self.today.release_obstruction(owner);
    }
    fn recompute_calm(&mut self, blocks: &facts::CityState) {
        self.today.recompute_calm(&self.map, blocks);
    }
    fn make_way_for(&mut self, what: WhatComesToStand<'_>, plans: &dyn DaysPlans) {
        self.held_at_each_way.push(self.obstructed_tiles().len());
        self.made_way.push(what.plan(plans).placed_at());
    }
    fn clear_of_cars(&mut self, tiles: &[Cell]) {
        self.cars_leave.extend_from_slice(tiles);
    }
}

#[cfg(test)]
mod tests;
