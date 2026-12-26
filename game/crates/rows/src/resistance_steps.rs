//! The resistance subquest, as data. See docs/NARRATIVE.md.
//!
//! The design constraint every step obeys: joining the resistance must cost the core resource. A task is one
//! day: she touches the chalk mark, the task is announced there and then — in the world, never in the day brief
//! — and it is performed the same day. Every task day still owns two entries here, a mark and the perform it
//! unlocks, because the mark is found by walking past it and the task is a place or a rider the mark cannot
//! also be — but both carry the same `day`, and `ResistanceDirector` activates the perform half the instant the
//! mark is touched rather than waiting for the next day's dawn. Only the perform half grants progress toward
//! `tuning::RESISTANCE_GOAL`; picking up a note is not the errand.
//!
//! Replaces `src/resistance/resistance_steps.gd`.

/// How a perform step's contact is placed once its mark is touched.
/// - `EVENT` rides a freshly spawned `EventInstance` of `task_event_id`, at a tile from `placement` — the man
///   shouting, the van, the roadblock.
/// - `SCAR` rides the run's own recorded scar for `task_event_id` (`RunState::attempt_spend().scars()`), or
///   falls back to `EVENT`'s own placement when the run has no such scar.
/// - `DOOR` sits at one of today's region-wall doors, a bare point rather than a rider.
/// - `PARK_SWING` sits at the swing of one specific park's playground, also a bare point.
/// - `STATION_DOOR` sits on the pavement in front of the power station's front door
///   (`CityMap::power_station_door_tiles()`), a bare point — the last night's hand-over.
/// - `MAST` sits beside the foot of one of today's live loudspeaker masts, a bare point; reaching it silences
///   that mast for the rest of the run.
/// - `NEIGHBOR` rides the neighbor (`task_event_id`), spawned out in the city walking home along a real path;
///   the walk is the deadline — see `ResistanceDirector::_send_the_neighbor_home()`.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum TargetKind {
    Event,
    Scar,
    Door,
    ParkSwing,
    StationDoor,
    Mast,
    Neighbor,
}

/// The day the neighbor is out in the city rather than leaving at dawn, and the day of the raid. Held with the
/// steps (data) because the run's model reads it to say whether she was taken, and `ResistanceHappenings` reads
/// it for the neighbor's mornings.
pub const NEIGHBOR_DAY: i64 = 10;

/// The same for day 11: once she has read its mark, a second loudspeaker mast's marble is one of the next this
/// many events, and the mast is put on her route once her walk finds it a site, beside the one near the mark
/// the task points at first. *(inbox #561 in coral-bunny: "day 11 is going to be a x=3", then "let's make the
/// other rigged bags smaller".)*
pub const MAST_WITHIN_THE_NEXT: i64 = 2;

/// How many of the events handed out on her route after day 6's mark a man shouting's marble is one of: the
/// route's bag is rigged (`MarbleBag::rig()`) with a bag of this many marbles, one `homeless_yeller` and the
/// rest drawn from the bag she was drawing from, and he is put on her route once her walk finds him a site
/// (`EventDirector::_place_on_her_route()`). *(olive-koala, statement 2: "after touching the mark a marble bag
/// with 1/3 chance of yeller should be put in so the yeller is guaranteed to encounter a yeller in the next
/// three events" · inbox #561 in coral-bunny, on the size of a rigged bag: "x defines how soon we want to get
/// the guaranteed event", and, told how sparse the route's events are: "maybe let's make the other rigged bags
/// smaller, too".)* The second of the next two: at `EventDirector::AHEAD_INTERVAL`, within a minute of walking.
/// He is laid just ahead of her (`Step::lays_its_rigged_row_just_ahead()`).
pub const TASK_CONTACT_WITHIN_THE_NEXT: i64 = 2;

/// The same for day 7: once she has read its mark, a second `delivery_van`'s marble is one of the next this
/// many events, and the van is put on her route once her walk finds it a site, besides the one near the mark
/// the task points at. *(inbox #586 in olive-hedgehog: "each olive badger rigged bag should be 2 or 3. use your
/// own judgement on how soon the events should happen"; inbox #650 in mossy-beaver, of which forced cases get
/// one: "I guess that leaves only the van?")* Two is the filer's proposal inside the player's "2 or 3", the
/// size day 6's and day 11's rigs have. The van is laid just ahead of her
/// (`Step::lays_its_rigged_row_just_ahead()`).
pub const VAN_WITHIN_THE_NEXT: i64 = 2;

/// The kinds whose contact is a bare point the director computes from today's city rather than a tile type or a
/// rider — and so the kinds `narrow_target_on()` answers for.
pub const NARROW_KINDS: &[TargetKind] = &[
    TargetKind::Door,
    TargetKind::ParkSwing,
    TargetKind::StationDoor,
];

pub fn all() -> Vec<Step> {
    todo!()
}

/// **The row of `day`'s guarded-band task** (`Step::is_a_guarded_band`: day 13's roadblock), whose copies dawn
/// stands beside her routes (`DawnRoadblocks`), or `""` on a day with none.
pub fn guarded_row_on(day: i64) -> &'static str {
    todo!()
}

/// Only ever returns a pickup or the finale — a perform step is never offered at dawn, it is activated the
/// instant its own mark is touched (`ResistanceDirector::_on_contact_completed()`), so `for_day()` has nothing
/// to say about one. Asked of `steps`, or of the run's own calendar (`all()`) when none is handed: a director
/// handed another calendar (`ResistanceDirector. use_steps()`) asks of that one.
///
/// Where a caller has none of its own: `steps` is `&[]`.
pub fn for_day(
    day: i64,
    completed: &[i64],
    failed: &[i64],
    goal_met: bool,
    steps: &[Step],
) -> Option<Step> {
    todo!()
}

/// The step whose task is warning the neighbor — the one `RunState::neighbor_was_taken()` asks about. Null on a
/// calendar without one.
pub fn warning_step() -> Option<Step> {
    todo!()
}

/// The day of the step whose task is the swing in one park — the day that park is forced open
/// (`CityGenerator::_plan_the_swing_park()`) — or 0 on a calendar without one.
pub fn swing_day() -> i64 {
    todo!()
}

/// Whether more than one place can answer `step` at once, so the red arrow has a choice to make: the
/// any-instance tasks (the man shouting, a roadblock) and day 11's mast, whose task any live mast answers
/// (`ResistanceDirector::_mast_answers()`). Every other task is one place and its arrow has nothing to choose.
pub fn answers_at_several_places(step: Step) -> bool {
    todo!()
}

/// Whether `step`'s contact is a bare point this director computes from today's city rather than a rider — the
/// narrow kinds and a mast's foot. A mast is not narrow: six of them stand across the city, and the task takes
/// whichever live one the day's draw lands on.
pub fn sits_on_a_bare_point(step: Step) -> bool {
    todo!()
}

/// Whether `step`'s contact may stand on held ground (`CityMap::is_held_at`). A hold keeps a catalogue row off
/// ground something else has taken, and a contact is not a row: day 9's door stands on a region door's own
/// segment, which is held so no row sits in the doorway, and the station's front door can face a street the
/// day's spur turned into a region door. Day 8's burnt building door is the third case, and it asks
/// differently: its contact is not placed from a candidate pool through this, but
/// `ResistanceDirector::_frontage_below()` skips the hold for where she *stands* within reach of the door,
/// because the door on the facade is the task whatever holds the street in front of it. Nothing else asks, so
/// every other contact keeps the hold as one more refusal.
pub fn stands_on_held_ground(step: Step) -> bool {
    todo!()
}

/// The step numbered `index` in `steps`, or in the run's own calendar (`all()`) when none is handed, or `None`.
///
/// Where a caller has none of its own: `steps` is `&[]`.
pub fn by_index(index: i64, steps: &[Step]) -> Option<Step> {
    todo!()
}

/// The step on `day` whose contact is one narrow place the day has to keep a route to — day 9's door, day 12's
/// swing, the power station's front door on the last night — or `None` on every other day. A pure function of
/// the day, never of what the run has done: the day's corridor is a pure function of the city and the day
/// (`RouteTree::for_day`), and it is planned around this answer, so a day plans the same whether or not this
/// run will actually be offered the step.
///
/// **Narrow is the shape of the pool, not the importance of the task.** A mark's alleys and a rider's sidewalks
/// are hundreds of tiles across the whole city, of which the day's obstruction seals off some but never
/// plausibly all; a door, a swing and the station's front door are a handful of tiles in one place, which the
/// day's own seals and bodies can ring entirely. These three are what the day's planning keeps a route to
/// (`docs/CITY.md`, "Guarantees", the day's own half).
pub fn narrow_target_on(day: i64) -> Option<Step> {
    todo!()
}

#[derive(Clone, Debug)]
pub struct Step {
    /// Starts as `0`.
    index: i64,
    /// Starts as `""`.
    title: &'static str,
    /// The calendar day this task belongs to. A mark and the perform it unlocks share one day — the perform is
    /// never offered at dawn (see `ResistanceSteps::for_day()`), only activated by the mark that precedes it in
    /// `_build()`. Starts as `0`.
    day: i64,
    /// True for a chalk-mark pickup. False for a perform step and for the finale. Starts as `false`.
    is_pickup: bool,
    /// Whether completing this step counts toward `tuning::RESISTANCE_GOAL`. False for a pickup — the errand is
    /// the perform half, not the note. Starts as `true`.
    grants_progress: bool,
    /// Tile types the contact may sit on. For a pickup this is where the mark waits; for an `EVENT` or a `SCAR`
    /// fallback it is where the task's own `EventInstance` is sited. Unused by `DOOR`, `PARK_SWING` and
    /// `STATION_DOOR`, which compute their own point from today's city.
    placement: Vec<i64>,
    /// The `EventDef` id a perform step's contact rides on, or the scar id a `SCAR` step looks up. "" for a
    /// pickup and for the kinds that compute a bare point, none of which name a row. Starts as `""`.
    task_event_id: &'static str,
    /// Starts as `TargetKind::Event`.
    target_kind: TargetKind,
    /// True for a one-place task: its rider or point is fixed for the day, and its contact is never subject to
    /// `ResistanceDirector::_follow_her_between_look_alikes()`'s retargeting. False for the two tasks any live
    /// instance answers (the man shouting, a roadblock), which retarget onto whichever instance she is within
    /// reach of, so the one she hands it to is the one that counts. **Every task draws the red arrow**,
    /// one-place or not; where several places answer it points at the closest by walking distance
    /// (`ResistanceDirector::red_arrow_target()`). Day 11's mast is one-place by this flag (its contact is a
    /// bare point, not a rider) and still answers at any live mast (`answers_at_several_places()`). Unused by a
    /// pickup, which never draws the arrow; true for the finale, whose door is one place. Starts as `true`.
    is_one_place: bool,
    /// Fraction of the day after which the step is gone for good. 0 means no deadline, which is every task in
    /// the calendar: day 10's deadline is the neighbor's own walk home, not a clock. Starts as `0.0`.
    deadline_fraction: f64,
    /// Only offered once the goal is already met — the finale. Starts as `false`.
    needs_goal: bool,
    /// The chalk mark's own words, announced the instant she touches it — see
    /// `ResistanceDirector::_on_contact_completed()` and `Hud::_on_resistance_step_completed()`. "" for
    /// anything that is not a pickup. Starts as `""`.
    brief: &'static str,
    /// The HUD header's own line while this perform step is on offer — `Step::title` stays for the progress
    /// dots, never the header, because a bare noun ("A note for a stranger") is what playtest 69 could not use
    /// ("note for a stranger contains less information than won't stop shouting"). The wording rule: this is
    /// the associated pickup's own `brief` text, cut to the one clause that is the instruction rather than the
    /// framing. "" for a pickup and the finale, neither of which the header names this way — see
    /// `hud.gd:_refresh_resistance()`. Starts as `""`.
    header: &'static str,
    /// True for the one perform step that makes the pram heavier for the rest of the day. Starts as `false`.
    applies_package_weight: bool,
    /// True only for day 6's note (M205, "the note costs, and the ordinary day"). `ContactPoint` completes this
    /// step the instant she is inside the rider's own core (`EventInstance::core_reaches()`, 45px, his
    /// full-strength field) rather than the contact's own `ContactPoint::reach` (`REACH`, 36px, on every step
    /// but day 8's, whose door reaches half the sidewalk) — still instant, not a dwell: a fork proposed making
    /// her stand there for a couple of seconds first, and the player rejected it outright: "the player should
    /// stand for 2.5s? no way. the moment the player touches the inner circle it counts as delivered." False
    /// for every other step, whose contact's own `reach` decides regardless of the rider's geometry. Starts as
    /// `false`.
    completes_at_inner_radius: bool,
    /// **A roadblock's task** (day 13): its row is placed near the mark the moment she reads it, under the
    /// day's own rules, and its own guard waits in a band round it rather than being sent after her
    /// (`ResistanceDirector::_keeps_a_waiting_guard()`). Starts as `false`.
    is_a_guarded_band: bool,
    /// The row a done task sends after her from off screen (`ResistanceDirector::_sets_a_trap_on_her()`): the
    /// robber, or the van's own guard for the van, whose package is what he comes for. Starts as
    /// `"robber_giving_chase"`.
    trap_row: &'static str,
    /// Who `trap_row` is, as the run log names him when he is sent (`ResistanceDirector. _note_the_trap()`): a
    /// robber, or a guard for the van's guard. Starts as `"a robber"`.
    trap_noun: &'static str,
    /// Whether the task's target is a door on a building's front, where she stands on the sidewalk below the
    /// facade (`ResistanceDirector::_is_at_a_front_door()`): the burnt building's, and the power station's,
    /// which its `TargetKind::StationDoor` already says. Starts as `false`.
    at_a_front_door: bool,
    /// Whether its rider stays and keeps shouting for `ResistanceDirector::NOTE_HANDOVER_LINGER_SECONDS` once
    /// she has handed it over (day 6's man shouting). Starts as `false`.
    lingers_after_handover: bool,
    /// How many of her route's next marbles the task's row is rigged within once she has read its mark
    /// (`ResistanceDirector::_rig_her_route_for()`), or 0 for a task that rigs nothing there. The row is the
    /// mast's, for a `TargetKind::Mast` task. Starts as `0`.
    rigs_within: i64,
    /// Whether her walk lays the rigged row just ahead of her, on her path and out of her view
    /// (`WalkSiting::lay_just_ahead()`), rather than past the streaming band (`WalkSiting::lay_ahead()`): day
    /// 6's second man shouting and day 7's second van. Set by `lay_the_rigged_row_just_ahead()`. *(inbox #1520
    /// in breezy-magpie: "the bag gets the biased bag in front (via the chained bags mechanism) and the next
    /// draw (whenever that happens) will guarantee the shouting man" · inbox #1549: "you would draw only for
    /// the path and only just ahead".)* Starts as `false`.
    lays_its_rigged_row_just_ahead: bool,
}

impl Step {
    /// What it sends her to.
    pub fn target_kind(&self) -> TargetKind {
        self.target_kind
    }

    /// Makes her walk lay the rigged row just ahead of her.
    pub fn lay_the_rigged_row_just_ahead(&mut self) {
        todo!()
    }

    /// Whether her walk lays the rigged row just ahead of her (`lay_the_rigged_row_just_ahead()`).
    pub fn lays_its_rigged_row_just_ahead(&self) -> bool {
        todo!()
    }
}
