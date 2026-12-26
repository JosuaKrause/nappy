//! Replaces `src/events/data/event_draft.gd`.

use crate::{
    Aftermath, BodySpec, DaySwitch, EventDef, FieldSpec, FlockSpec, HoldSpec, HuntSpec, LethalSpec,
    LookSpec, NoticeSpec, OnHerWay, PursuitSpec, RouteSpec, SentAhead, ThoughtSpec, VehicleSpec,
    WarningSpec, event_def, placement_ground,
};
use base::{EventKind, OrderedMap, StreetLattice, TileType};
use std::rc::Rc;

/// **The one way a row is written**: one statement per line a row declares, then `build()`, which hands back
/// the `EventDef`. A row is made once from a draft and never changed after, so a part it holds is shared by
/// reference between the row and every copy of it; a copy is a draft started from the row
/// (`EventDef::redraft()`), the parts it changes written over it, built again.
///
/// **A draft is written one statement at a time and checks nothing**: `build()` does not validate.
/// `EventCatalogue::all()` validates every shape of every row on load, and a suite builds a partial row on
/// purpose (a field and a telegraph, no body declared), which a validating `build()` would refuse. What a
/// writer is handed is the row's own value, so a part is never copied here.
///
/// A writer named for a part (`body()`, `field()`, `warning()`) takes that part's value, which is what a row
/// says once per ability it has; the others write the row's own settings. A row that says nothing of a part
/// holds that part's plain default, as `EventDef` always has.
///
/// The `drafted_<setting>()` readers are asked by `EventDef` alone, when it takes a draft's settings, and by
/// nothing else: a draft is written, and the row it builds is what is asked.
#[derive(Clone, Debug)]
pub struct EventDraft {
    /// The row's name, the key the catalogue, a plan, a save and the run log know it by.
    /// Starts as `""`.
    pub id: &'static str,
    /// How the streets the row stands on are laid out: what `ahead_of_player_lead()`, `reaches_the_far_lane()`
    /// and `_way_across_reach_bound()` measure, and what `BodyStance` finds the curb and the middle of its
    /// street by.
    /// The streets the row stands on: what its reaches across a street are worked out from.
    pub lattice: Rc<StreetLattice>,
    /// Starts as `EventKind::Recurring`.
    pub kind: EventKind,
    /// Starts as `event_def::AmbientSource::None`.
    pub ambient_source: event_def::AmbientSource,
    /// What the run log calls one of it and several of it, for a pursuer on foot whose line names him ("a
    /// policeman", "two guardsmen"): `EventsAhead`'s poster-tear and vehicle notes. Empty for any other row.
    /// Starts as `""`.
    pub noun: &'static str,
    /// Starts as `""`.
    pub noun_plural: &'static str,
    /// Day gating, 1-based and inclusive. `last_day = 0` means it never expires.
    /// Starts as `1`.
    pub first_day: i64,
    /// Starts as `0`.
    pub last_day: i64,
    /// For SCRIPTED events: the exact day it fires.
    /// Starts as `0`.
    pub scripted_day: i64,
    /// Which act a **scripted** row belongs to, narratively (`EventDraft::scripted_on()` writes it): the one
    /// thing it is read for is `own_first_day()`, the first day of its act. A row of any other kind says no
    /// act, and nothing asks it one: `_first_day` decides when such a row can appear. `tests/test_acts.gd`
    /// holds a scripted row's own first day against the day it fires on.
    /// Starts as `1`.
    pub act_tag: i64,
    /// Relative likelihood: how often the row is drawn against the others, in a unit's bag (before the view's
    /// own weight for its role and the row's weight on the unit's ground, `UnitFills`), in the moments
    /// (`DawnMoments`) and in her route's bag (`EventDirector`). Read through `drawn_as_often()`.
    /// Starts as `1.0`.
    pub weight: f64,
    /// Starts as `1`.
    pub max_per_day: i64,
    /// **How many times its `_weight` the row weighs on each kind of ground it is set for**
    /// (`PlacementGround::Kind` -> times), set by the catalogue (`EventDraft::weighed_on()`). A copy of the row
    /// keeps it, since a copy is a draft started from the row (`redraft()`) and the draft carries it.
    pub ground_weights: OrderedMap<placement_ground::Kind, f64>,
    /// Tile types an instance may be placed on.
    pub placement: Vec<TileType>,
    /// **A planned row that comes again**, on its plan's own clock (`EventManager`): seconds from one of its
    /// instances coming to the next coming, kept on the clock whatever the last one did. 0 for a row that comes
    /// once. A plan may carry its own (`EventPlan::comes_again_every()`), as each of the basement's vents keeps
    /// its own period.
    /// Starts as `0.0`.
    pub repeat_every: f64,
    /// Starts as `0.0`.
    pub duration: f64,
    /// Starts as `event_def::SpawnMode::Map`.
    pub spawn_mode: event_def::SpawnMode,
    /// **How the row is sited and noticed from the day after its first appearance**, or `None` for a row that
    /// is the same every day (see `DaySwitch`). `charging_dog` is the one row that carries it. Read through
    /// `spawn_mode_on()` and `_notice_on()`, never by hand.
    pub from_day_after: Option<DaySwitch>,
    /// **Where her walk sites this row**, or `None` for a row the dawn places — see `OnHerWay`.
    pub on_her_way: Option<OnHerWay>,
    /// **How the director sends this row ahead of her on an ordinary day**, or `None` for a row it does not
    /// send (`SentAhead`): the dog walker, the police patrol and the military convoy. A row with one is drawn
    /// by no unit (`is_drawn_by_units()`), is a marble of her route's bag (`EventDirector`) and counts among
    /// the moments the dawn owes her (`DawnMoments`). Whatever else places the row (the escape's bag, a scene
    /// recipe, a happening) reads none of it. Written by the draft (`EventDraft::sent_ahead()`).
    pub sent_ahead: Option<SentAhead>,
    /// How fast it removes itself from the scene when it is over, in px/s.
    ///
    /// **Nothing vanishes while you are looking at it.** Anything **mobile** leaves at its own route speed.
    /// This field is for the rest: a flock that has to fly off, a dog that has lost interest and trots away.
    /// Zero means it simply ends, which is right for a *place* rather than a moment: a cafe does not walk home.
    /// Starts as `0.0`.
    pub departs_at: f64,
    /// Starts as `event_def::Pavement::Any`.
    pub pavement_side: event_def::Pavement,
    /// Starts as `false`.
    pub leaves_a_lane: bool,
    /// Whether a placement of this row takes a whole section of its street rather than one sidewalk location
    /// (inbox #1185 in gentle-owl: "events that span the street get placed in a section (eg roadblock in the
    /// middle of the street)"). The two roadblocks, the open and the closing one. Read through
    /// `spans_the_street()`.
    /// Starts as `false`.
    pub spans_the_street: bool,
    /// Whether the row's band covers its whole street from the middle of it
    /// (`EventDraft::closes_its_street`): the closing roadblock, beside the open one that stands on its kerb
    /// and leaves the far sidewalk whole ("there are two kinds of roadblocks. one that is open and one that is
    /// closing the street", inbox #1491 in silky-lemur). Read through `stands_mid_street()`.
    /// Starts as `false`.
    pub closes_its_street: bool,
    /// Whether the row stands by a garbage-sack pile when the ground lets it (`is_drawn_to_sack_piles()`): the
    /// alley mouse alone. Read through that method.
    /// Starts as `false`.
    pub drawn_to_sack_piles: bool,
    /// Starts as `event_def::Role::None`.
    pub role: event_def::Role,
    /// The name its charges are counted under when it is not its own id (`EventInstance::_charger_name()`):
    /// `task_guard` for the task guard sent from out of her view, whose charges are the task guard's. `""` for
    /// every other row.
    /// Starts as `""`.
    pub counts_charges_as: &'static str,
    /// The id a day lost to this row's own catch or strike is named by when it is not its own id, or `""`. For
    /// a man let out of a van, the vehicle he was let out of (`EventCatalogue::man_out_of()`), whose line the
    /// loss shows; for the van itself, the id of the car's strike when it runs her over, which must not be the
    /// id its man's catch is named by.
    /// Starts as `""`.
    pub catch_named_as: &'static str,
    /// **How near she comes to where the row starts before it is set off**, in px, or 0 for a row no place sets
    /// off (`EventDraft::set_off_within()`): the masked man on the escape's stairs and the escape city's
    /// explosions. A plan of such a row is not in the world until she comes within this of where it starts
    /// (`SetOffWatch`), and then comes under its warning, its badge pointing at that place, with its telegraph
    /// spent. **The masked man is sent by her step onto a door instead**
    /// (`EventPlan::come_whenever_she_steps_on()`), and this is how far from where he starts that door puts
    /// her, which `warning_time()` counts from. Starts as `0.0`.
    /// Starts as `0.0`.
    pub set_off_within: f64,
    /// **How it is drawn** (`LookSpec`): its picture, the picture it warns in, whether it casts a shadow, how
    /// far behind it what it trails reaches, whether a rider of it may be the pelican and the sides its guards
    /// stand on. Written by the draft (`EventDraft::look()`); asked through `look()` and the questions below.
    /// Every visible row states its own picture; `tests/test_events_catalogue.gd` names the two that are
    /// legitimately invisible. `LookSpec::none()` is a row with no picture.
    /// Starts as `LookSpec::none()`.
    pub look: LookSpec,
    /// **What it is on the ground**: its shape, whether it is solid and in which pieces, when it is solid, what
    /// a crowd walker takes it for, whether it parks and how it lies on its street, as one value (`BodySpec`).
    /// Written by the draft (`EventDraft::body()`); asked through `body()` and the questions below that forward
    /// to it. A row that says nothing has none: no shape, nothing solid, and not yet saying what it stands as
    /// or whether it parks, which `validate()` refuses.
    /// Starts as `BodySpec::none()`.
    pub body: BodySpec,
    /// **The noise it adds**: the field of excitement the baby is charged for, as one value (`FieldSpec`).
    /// Written by the draft (`EventDraft::field()`); asked through `field()` and the questions below that
    /// forward to it. A row that says nothing has the catalogue's plain field.
    /// Starts as `FieldSpec::of(6.0, 40.0, 150.0)`.
    pub field: FieldSpec,
    /// **How the row warns of its coming** (`WarningSpec`): the seconds of telegraph it gives, whether it holds
    /// still through them, whether its coming is announced at the screen edge, whether it is warned of before
    /// it exists, and the notice its badge gives from off screen. Written by the draft
    /// (`EventDraft::warning()`); asked through `warning()` and the questions below. The default is a telegraph
    /// of `WarningSpec::DEFAULT_SECONDS`, announced.
    ///
    /// Two readings of the notice, by how the row arrives:
    ///
    /// - **A pursuer warned of before it exists** (`charging_dog` sent at her on the day it teaches the run,
    ///   the resistance's own `robber_giving_chase` and `van_guard_giving_chase`): its badge, up alone with
    ///   nothing in the world, before it is placed just out of sight (`warned_for()`). Its telegraph is then
    ///   the approach she watches.
    /// - **A row created at once from off screen** (the patrol the director sends ahead of her down the road,
    ///   `EventDirector::_toward_her_on_the_road()`): seconds of closing beyond the edge of the view it is
    ///   never created nearer than (`nearest_it_is_created()`, `offscreen::min_lead()`).
    ///
    /// A non-pursuer warned of before it exists (`cyclist`, the fire engine, day 13's column) does not read it:
    /// its badge is its telegraph (`warned_for()`). Nothing but the part's own factory and the row's copies
    /// write it.
    /// Starts as `WarningSpec::lasting(warning_spec::DEFAULT_SECONDS)`.
    pub warning: WarningSpec,
    /// **How the row travels** (`RouteSpec`): whether it moves along a route of its own, how fast, how the
    /// route is built and how long, whether it paces a beat on it, and whether it stops where it arrives.
    /// Written by the draft (`EventDraft::route()`); asked through the questions below. `RouteSpec::none()`
    /// stays where it is placed, which is every row that does not move.
    /// Starts as `RouteSpec::none()`.
    pub route: RouteSpec,
    /// **How many creatures the row is and how far they spread** (`FlockSpec`): a row that is several bodies
    /// rather than one thing drawn several times. Written by the draft (`EventDraft::flock()`);
    /// `FlockSpec::none()` is every row that is one body.
    /// Starts as `FlockSpec::none()`.
    pub flock: FlockSpec,
    /// **What the row holds her for when she comes to it** (`HoldSpec`): the seconds her controls are taken,
    /// how far past its own solid edge she has to come, and whether it takes her again. Written by the draft
    /// (`EventDraft::hold()`); asked through the questions below. `HoldSpec::none()` holds nobody, which is
    /// every row but `chatting_mother` and a door's hut.
    ///
    /// **The one mechanic in the catalogue that takes the controls away rather than costing a meter.**
    /// Everything else that stops her is a choice, which is why `validate()` refuses it on anything that ends
    /// the day or has a `_pursuit`. See `Stroller::detain()` for the lock itself, which runs out through the
    /// ordinary friction rather than stopping her dead.
    ///
    /// **The reach is stated over the body rather than over her** (`detain_distance()`): a radius from the
    /// middle has to be bigger than whatever she pushes in front of her, so it silently switches the mechanic
    /// off the day that changes (PLAYTEST-57). Checked by `validate()` against `core_within()`: the capture has
    /// to sit strictly inside the field she is already fully charged for. `chatting_mother` carries no body
    /// (nothing mobile may), so her 48px is a radius from her centre, chosen against the spacing between the
    /// two lanes of a sidewalk (`StreetSection::far_lane_px()`), 36px on a street running across and 40 on one
    /// running up: under that, the far lane of a two-tile sidewalk is never inside it, whatever a pacing route
    /// does, and distance stays the counterplay.
    /// Starts as `HoldSpec::none()`.
    pub hold: HoldSpec,
    /// **Whether its catch ends the day, and where it is measured from** (`LethalSpec`): entering the lethal
    /// radius ends the day immediately. Written by the draft (`EventDraft::lethal()`); asked through
    /// `ends_the_day()` and `lethal_reach()`. `LethalSpec::none()` is a row that cannot end her day.
    /// Starts as `LethalSpec::none()`.
    pub lethal: LethalSpec,
    /// **How it comes after her**, or `None` for a row that does not pursue (see `PursuitSpec`).
    ///
    /// Pursuit is what makes running ever the right move: running costs more than walking against everything
    /// that merely emits, so it is right only if the alternative is losing the day. A pursuer is lethal, faster
    /// than a walk and slower than a run. One kind is a cost rather than the end of the day: the man an
    /// investigating patrol car lets out, whose catch is a stop (`PursuitSpec::stop_excitement()`).
    pub pursuit: Option<PursuitSpec>,
    /// **How it notices her**, or `None` for a row with no wait (see `NoticeSpec`). A row with none is a moment
    /// from the frame it exists (`charging_dog` sited ahead of her on the day it teaches the run); a row with
    /// one is a place that becomes a moment when she walks up to it. Read off the def an instance was handed; a
    /// row whose notice changes by day says so with `_from_day_after` (`_notice_on()`).
    pub notice: Option<NoticeSpec>,
    /// **How this row hunts her once the resistance has heated it** (`HuntSpec`): a vehicle that lets men out,
    /// or a man who pursues her himself. Authored on the cold row of every `PRESSES` and `HUNTS` row;
    /// `at_heat()` attaches it to the copy (`_hunting`) at and past its rung's threshold. Null for a row that
    /// answers to nothing.
    pub hunts: Option<HuntSpec>,
    /// **The hunting behaviour this copy carries**: the row's `_hunts`, attached by `at_heat()` at and past its
    /// rung's threshold, or `None` on every cold row and on a heated copy below its threshold.
    pub hunting: Option<HuntSpec>,
    /// **A car that drives**, or `None` for anything else — see `VehicleSpec`: `police_patrol` and every copy
    /// of it, `fire_truck` and `abduction`, the unmarked van, with its escape copy.
    pub vehicle: Option<VehicleSpec>,
    /// **The rows this one brings after it** — see `Aftermath`; empty for a row that brings none.
    /// Starts as `Aftermath::none()`.
    pub aftermath: Aftermath,
    /// **Which thought about a thing she has seen the row may raise** (`ThoughtSpec`): to avoid, with the
    /// answer true of it, or none. Every row declares one (`validate()` refuses a row that does not), and
    /// `SeenThings` names only the cases a row declares. Written by the draft (`EventDraft::thought()`).
    /// Starts as `ThoughtSpec::undeclared()`.
    pub thought: ThoughtSpec,
}

impl EventDraft {
    /// A draft of the row called `row_id`, for a city whose streets are laid out on `lattice`.
    pub fn new(row_id: &'static str, lattice: &Rc<StreetLattice>) -> Self {
        Self {
            id: row_id,
            lattice: Rc::clone(lattice),
            kind: EventKind::Recurring,
            ambient_source: event_def::AmbientSource::None,
            noun: "",
            noun_plural: "",
            first_day: 1,
            last_day: 0,
            scripted_day: 0,
            act_tag: 1,
            weight: 1.0,
            max_per_day: 1,
            ground_weights: OrderedMap::new(),
            placement: Vec::new(),
            repeat_every: 0.0,
            duration: 0.0,
            spawn_mode: event_def::SpawnMode::Map,
            from_day_after: None,
            on_her_way: None,
            sent_ahead: None,
            departs_at: 0.0,
            pavement_side: event_def::Pavement::Any,
            leaves_a_lane: false,
            spans_the_street: false,
            closes_its_street: false,
            drawn_to_sack_piles: false,
            role: event_def::Role::None,
            counts_charges_as: "",
            catch_named_as: "",
            set_off_within: 0.0,
            look: LookSpec::none(),
            body: BodySpec::none(),
            field: FieldSpec::of(6.0, 40.0, 150.0),
            warning: WarningSpec::lasting(crate::warning_spec::DEFAULT_SECONDS),
            route: RouteSpec::none(),
            flock: FlockSpec::none(),
            hold: HoldSpec::none(),
            lethal: LethalSpec::none(),
            pursuit: None,
            notice: None,
            hunts: None,
            hunting: None,
            vehicle: None,
            aftermath: Aftermath::none(),
            thought: ThoughtSpec::undeclared(),
        }
    }

    /// The row this draft describes. It is handed a copy, so a draft written again after this call changes
    /// nothing already built.
    pub fn build(&self) -> Rc<EventDef> {
        Rc::new(EventDef::new(self))
    }

    /// A set piece a day owes once, which `validate()` requires to be sited from her walk.
    pub fn one_shot(&mut self) {
        self.kind = EventKind::OneShot;
    }

    /// A row something places itself, on the exact `day` (0, the day nobody plays, for the rows only a director
    /// or a building places), and the act it belongs to narratively: a scripted row's own first day is the
    /// first day of its act (`EventDef::own_first_day()`), the one thing the act is read for.
    pub fn scripted_on(&mut self, day: i64, act: i64) {
        self.kind = EventKind::Scripted;
        self.scripted_day = day;
        self.act_tag = act;
    }

    /// Stands from dawn where `source` puts it (`EventDef::AmbientSource`), never drawn from a bag.
    pub fn ambient(&mut self, source: event_def::AmbientSource) {
        self.kind = EventKind::Ambient;
        self.ambient_source = source;
    }

    /// The tiles an instance may be placed on.
    pub fn ground(&mut self, tiles: &[TileType]) {
        self.placement = tiles.to_vec();
    }

    /// How many times its weight the row weighs on one kind of ground (`EventDef::weight_on()`).
    pub fn weighed_on(&mut self, on_ground: placement_ground::Kind, times: f64) {
        self.ground_weights.insert(on_ground, times);
    }

    /// How often the row is drawn against the others (`weight`) and the most of it a day stands (`most`).
    pub fn drawn(&mut self, weight: f64, most: i64) {
        self.weight = weight;
        self.max_per_day = most;
    }

    /// What the run log calls one of the row and several of it.
    pub fn counted_as(&mut self, noun: &'static str, noun_plural: &'static str) {
        self.noun = noun;
        self.noun_plural = noun_plural;
    }

    /// How the row is sited.
    pub fn sited(&mut self, mode: event_def::SpawnMode) {
        self.spawn_mode = mode;
    }

    /// From the day after `day` the row is sited as `mode` says and notices her as `how` says (`None` for no
    /// wait).
    pub fn switching_after(
        &mut self,
        day: i64,
        mode: event_def::SpawnMode,
        how: Option<NoticeSpec>,
    ) {
        self.from_day_after = Some(DaySwitch::after(day, mode, how));
    }

    /// Her walk sites the row (`OnHerWay`): on a tile of its own ground, or at a building's front it pastes.
    pub fn sited_from_her_walk(&mut self, at_a_front: bool) {
        self.on_her_way = Some(if at_a_front {
            OnHerWay::at_a_front()
        } else {
            OnHerWay::on_its_ground()
        });
    }

    /// The dawn or a unit's draw places the row, not her walk: what a copy of a row her walk sites says when
    /// its building alone places it.
    pub fn not_sited_from_her_walk(&mut self) {
        self.on_her_way = None;
    }

    /// The director sends the row ahead of her on an ordinary day, the way `how` says.
    pub fn sent_ahead(&mut self, how: &SentAhead) {
        self.sent_ahead = Some(how.clone());
    }
}
