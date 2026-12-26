//! Replaces `src/events/data/parts/pursuit_spec.gd`.

use crate::TakeSpec;

/// How a pursuer's chase begins.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Start {
    /// **It notices her first.** One that waits for her (`EventDef::waits_for_her()`) warns inside its one
    /// radius for `warns_for` and charges if she is still inside once that has run; one with no notice closes
    /// on her through its telegraph and lunges at its stand-off (the day-3 dog).
    Notices,
    /// **It is put down beside her, inside its own stand-off, to charge her** — the men a vehicle lets out
    /// (`EventCatalogue::man_out_of()`). Its notice is the ground it holds: it never lunges early and never
    /// backs off, and it charges when its notice has run its whole length.
    SetsOffBesideHer,
    /// **It charges from its first frame, because its warning came before it was set on her** — the checkpoint
    /// guard, whose warning is the hut guard's raised hand for `ChargerTiming::warning()` after she crossed the
    /// door's line. It owes no notice of its own (inbox #788 in minty-lemur).
    ChargesAtOnce,
    /// **It is warned of by its badge alone and created already chasing her** — the robber and the guard a done
    /// task sends. Running while it is still off screen counts toward shaking it off (tall-owl).
    ArrivesChasing,
}

/// **How a row comes after her**: faster than her walk and slower than her run, so walking away loses and
/// running away wins. `tuning::unfair_in_pursuit()` is its fairness contract, stated over the numbers here and
/// the row's notice (`NoticeSpec`); `standoff()` is that contract in distance.
///
/// A row has a `PursuitSpec` only when it pursues; one that only pursues once it hunts (the roadblock) keeps
/// the spec its hunting copy takes in its `HuntSpec`, and `EventDef::at_heat()` gives that copy its speed
/// (`at_speed()`) and its notice.
///
/// A value: built by `at()`, refined by methods that each return a new pursuit, never changed, so a row and its
/// heated copy share one.
#[derive(Clone, Debug)]
pub struct PursuitSpec {
    /// How fast it comes, in px/s: strictly between `tuning::WALK_SPEED` and `tuning::RUN_SPEED`. Starts as
    /// `0.0`.
    speed: f64,
    /// Starts as `Start::Notices`.
    start: Start,
    /// **How long a pursuer that waited for her warns before it charges**, in seconds, from the frame it
    /// notices her inside its one radius (inbox #788 in minty-lemur). `validate()` holds a pursuer that waits
    /// to at least `tuning::OFFSCREEN_WARNING_MIN`. Starts as `0.0`.
    warns_for: f64,
    /// Whether it **stands still in its alert pose for its notice** rather than closing on her (woolly-penguin
    /// #748): the waiting dog, the roadblock's guard, the men a vehicle lets out. Only the closing stops; every
    /// lunge and charge is decided as for one that closes. The alley robber does not stand: he walks at her
    /// through his notice. Starts as `false`.
    stands: bool,
    /// How fast it **walks at her through its notice**, in px/s, when that is slower than its chase, or 0 to
    /// close at `speed` (the alley robber's slow alert walk, so it can be seen). Starts as `0.0`.
    walk_speed: f64,
    /// Where its lunge is measured from when that is not its catch, in px, or 0 for its catch: the alley robber
    /// catches at 26px and lunges from 38px. `EventDef::standoff_reach()` reads it. Starts as `0.0`.
    lunge_reach: f64,
    /// **How near her a man may get out**, in px, or 0 for a man who may get out anywhere: the least gap
    /// `least_gap_beside_her()` derives, which the man a vehicle lets out is given when the vehicle's hunt
    /// keeps it (`HuntSpec::keeping_his_least_gap()`). The vehicle does not stop for her while a place his man
    /// may get out is nearer her than this (`EventInvestigation`). Starts as `0.0`.
    least_gap: f64,
    /// **Whom he comes after when it is not her**: a passer-by on a sidewalk (`TakeSpec`, `EventGrab`), or
    /// `None` for a man who comes for her. A mode of the pursuit, set when the man's copy is derived
    /// (`EventCatalogue::man_out_of()`): after his notice he runs at the nearest passer-by, never at her, and
    /// never ends her day or stops her.
    take: Option<TakeSpec>,
    /// **A catch that is a stop rather than the end of the day**, in points of the excitement meter, or 0 for a
    /// catch that is what the row's `LethalSpec` says. When he reaches her he stops, his own field lands this
    /// much on her standing beside him over `tuning::OFFICER_STOP_SECONDS`, and he walks back to the vehicle
    /// that let him out (inbox #669 in coral-lark). Only the man an investigating patrol car lets out sets it
    /// (`EventCatalogue::man_out_of()`); `EventDef::validate()` holds it under the whole meter and refuses it
    /// on a row that ends the day. Starts as `0.0`.
    stop_excitement: f64,
    /// Whether the row's body is **a fixture of the street the man leaves standing** when he sets off, rather
    /// than his own bulk: the roadblock, whose barrier stays shut behind its guard. The body is pinned where it
    /// was left (`EventBarrierPost`) and drawn there, so the picture and the street agree. A moving pursuer
    /// otherwise drops its body the frame it stops waiting, since a moving wall pins her. Starts as `false`.
    leaves_its_body: bool,
    /// Whether the man is **drawn over the street's other figures while he stands for his notice**
    /// (`DrawLayer::Layer::WARNING`), and sorts with them again once he charges: the roadblock's guard at his
    /// post, whom a van parked in front of the post would otherwise hide while his raised hand is the warning
    /// (inbox #771 in minty-lemur). Starts as `false`.
    warns_over_the_street: bool,
    /// Whether the man **walks round buildings toward her once he is after her**: where no clear line runs to
    /// her he follows the walk to her over the ground she can walk (`ChaseWay`, made by `Navigator::way_to()`),
    /// refreshed as she moves, rather than the straight line every other chase slides along walls. The
    /// roadblock's posted guard, so a walker who goes straight past his post and turns the next corner is
    /// caught as a straight walker is *(inbox #1534 in velvet-alpaca: asked whether he follows her round the
    /// corner or she may get away, "sure, your pick", the pick being that he follows her)*. Only the way he
    /// heads changes: his notice, his warning, his speed and when he gives up are the row's. Day 13's task
    /// guard has a way too, given when she is set on him from wherever he stands
    /// (`EventInstance::notice_her_at()`), not by his row. Starts as `false`.
    paths_round_buildings: bool,
}

impl PursuitSpec {
    /// A pursuer at `chase_speed` that notices her first, the shape most rows start from.
    pub fn at(chase_speed: f64) -> Self {
        Self {
            speed: chase_speed,
            start: Start::Notices,
            warns_for: 0.0,
            stands: false,
            walk_speed: 0.0,
            lunge_reach: 0.0,
            least_gap: 0.0,
            take: None,
            stop_excitement: 0.0,
            leaves_its_body: false,
            warns_over_the_street: false,
            paths_round_buildings: false,
        }
    }

    /// The same pursuer at another speed: the heated copy's, at the ladder's own.
    pub fn at_speed(&self, chase_speed: f64) -> Self {
        let mut next = self.clone();
        next.speed = chase_speed;
        next
    }

    /// The same pursuer whose chase begins as `how` says.
    pub fn starting_by(&self, how: Start) -> Self {
        let mut next = self.clone();
        next.start = how;
        next
    }

    /// The same pursuer warning for `seconds` before it charges.
    pub fn warning_for(&self, seconds: f64) -> Self {
        let mut next = self.clone();
        next.warns_for = seconds;
        next
    }

    /// The same pursuer standing still in its alert pose for its notice rather than closing on her.
    pub fn standing(&self) -> Self {
        let mut next = self.clone();
        next.stands = true;
        next
    }

    /// The same pursuer walking at her through its notice at `pace`, in px/s.
    pub fn walking_at(&self, pace: f64) -> Self {
        let mut next = self.clone();
        next.walk_speed = pace;
        next
    }

    /// The same pursuer lunging from `reach`, in px, where that is not its catch.
    pub fn lunging_from(&self, reach: f64) -> Self {
        let mut next = self.clone();
        next.lunge_reach = reach;
        next
    }

    /// The same pursuer, put down no nearer her than `px` (`least_gap()`).
    pub fn let_out_no_nearer_than(&self, px: f64) -> Self {
        let mut next = self.clone();
        next.least_gap = px;
        next
    }

    /// The same pursuer, coming after a passer-by as `take` says instead of after her.
    pub fn after_a_passer_by(&self, take: &TakeSpec) -> Self {
        let mut next = self.clone();
        next.take = Some(take.clone());
        next
    }

    /// The same pursuer whose catch is a stop costing her `points` of the excitement meter.
    pub fn stopping_her_for(&self, points: f64) -> Self {
        let mut next = self.clone();
        next.stop_excitement = points;
        next
    }

    /// The same pursuer leaving its body standing as a fixture of the street when it sets off.
    pub fn leaving_its_body(&self) -> Self {
        let mut next = self.clone();
        next.leaves_its_body = true;
        next
    }

    /// The same pursuer drawn over the street's other figures while it stands for its notice.
    pub fn over_the_street(&self) -> Self {
        let mut next = self.clone();
        next.warns_over_the_street = true;
        next
    }

    /// The same pursuer walking round buildings toward her once it is after her.
    pub fn round_buildings(&self) -> Self {
        let mut next = self.clone();
        next.paths_round_buildings = true;
        next
    }

    /// How fast it comes, in px/s: strictly between `tuning::WALK_SPEED` and `tuning::RUN_SPEED`.
    pub fn speed(&self) -> f64 {
        self.speed
    }

    /// How its chase begins.
    pub fn start(&self) -> Start {
        self.start.clone()
    }

    /// How long a pursuer that waited for her warns before it charges, in seconds.
    pub fn warns_for(&self) -> f64 {
        self.warns_for
    }

    /// Whether it stands still in its alert pose for its notice rather than closing on her.
    pub fn stands_for_its_notice(&self) -> bool {
        self.stands
    }

    /// How fast it walks at her through its notice, in px/s, or 0 to close at `speed()`.
    pub fn walk_speed(&self) -> f64 {
        self.walk_speed
    }

    /// Where its lunge is measured from when that is not its catch, in px, or 0 for its catch.
    pub fn lunge_reach(&self) -> f64 {
        self.lunge_reach
    }

    /// How near her it may be put down, in px, or 0 for anywhere.
    pub fn least_gap(&self) -> f64 {
        self.least_gap
    }

    /// Whether he comes after a passer-by and not after her.
    pub fn is_after_a_passer_by(&self) -> bool {
        self.take.is_some()
    }

    /// How he takes a passer-by, or `None` for a man who comes for her.
    pub fn take(&self) -> Option<&TakeSpec> {
        self.take.as_ref()
    }

    /// What its catch costs her when it is a stop rather than the end of the day, in points of the excitement
    /// meter, or 0 for a catch that is what the row's `LethalSpec` says.
    pub fn stop_excitement(&self) -> f64 {
        self.stop_excitement
    }

    /// Whether the row's body is a fixture of the street the man leaves standing when he sets off.
    pub fn leaves_its_body_standing(&self) -> bool {
        self.leaves_its_body
    }

    /// Whether the man is drawn over the street's other figures while he stands for his notice.
    pub fn is_drawn_over_the_street(&self) -> bool {
        self.warns_over_the_street
    }

    /// Whether the man walks round buildings toward her once he is after her.
    pub fn walks_round_buildings(&self) -> bool {
        self.paths_round_buildings
    }
}
