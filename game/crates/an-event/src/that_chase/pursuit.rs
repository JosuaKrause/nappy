//! **Coming after her**: the notice along a clear line, the close to a stand-off and the lunge from it, the charge once a
//! warning has run, and giving up when she runs. The one kind of thing running is the answer to; its contract in seconds
//! is `Tuning.validate_pursuit()`'s, and in px [`base::pursuit::standoff`].
//!
//! **It comes through its own warning**: one that stood through it would give her a head start she simply walks away with.
//! **But it closes to a stand-off and holds it**, since one that arrived early would stand inside its own deadly reach for
//! the rest of its warning and end her day from a standing start the moment it may.
//!
//! **One that waited for her warns inside its one radius, on a clock**: her back outside stops the warning and it waits
//! again from where it stands; still inside once the warning has run, it charges, along a clear line. Walking away from
//! the warning is safe; standing in it is not.
//!
//! **It gives up when it is outrun**, not when a gap has reached a size: it is faster than a walk and slower than a run,
//! so seconds of her running end a chase and walking away never does.
//!
//! **It never stands running against something shut.** Making no ground for [`LOOKS_ROUND_AFTER`] it looks for a way
//! round, and takes one that is short and that she sees the whole of, since one that left her view and came back from
//! another side would come at her with no warning. Where there is none it stops, faces her over what is shut for a moment
//! and turns away. A guard whose row walks round buildings goes however far it is.
//!
//! Replaces `src/events/simulation/behaviours/event_pursuit.gd`.

use super::kept::{is, number, record};
use base::crowd_numbers::MAKES_GROUND;
use base::floats::{clampf, minf};
use base::{Json, Vec2, tuning};
use facts::WorldMap;
use ports::{
    Ability, AbilityAsk, AbilityKind, AroundAnEvent, Begin, EventCore, EventNow, EventPhase,
    EventSeen, EventState, GroundAndPlans, HerNow, LOOKS_ROUND_AFTER, mover_for,
};
use rows::EventDef;
use rows::pursuit_spec::Start;
use std::rc::Rc;

/// How long it makes no ground, at the least, before a chase with no way ends, in seconds; a sweep of a whole city that
/// finds none can take it a little further.
const LETS_GO_AFTER: f64 = 1.0;
/// How many times the straight way to her a way round is at the most, and how many tiles longer than it.
const ROUND_AT_MOST_TIMES: f64 = 2.0;
const ROUND_AT_MOST_LONGER: u32 = 6;
/// How many times that most a man a vehicle let out takes: he stands in her view, and what keeps him from her is as a rule
/// the van he got out of, whose way round is just past the short one.
const OUT_OF_A_VEHICLE_TIMES: f64 = 2.0;
/// How near its stand-off counts as at it, in px: a place is two rounded numbers, so the gap it comes to rest at is a few
/// millionths to either side, and it would hold there for its whole warning instead of lunging.
const AT_THE_STAND_OFF: f64 = 0.01;
/// How long one that closes on her from out of sight is in the world before her running shakes it off, in seconds: shorter
/// than the notice it owes her, since it comes to its lunge in a few tenths of a second.
const HOLDS_ON_FOR: f64 = 1.25;

pub(super) struct Pursuit {
    /// **A wall has held its lunge back**: she came inside its stand-off with no clear line between them, or it first
    /// noticed her there. A lunge merely put off until the line clears would come from a fraction of the stand-off at an
    /// alley's mouth, so it holds its ground while she is nearer, follows at the stand-off once she is farther, and lunges
    /// as she is back at the whole of it with the line clear; its notice does not run out while she is inside.
    lunge_is_held: bool,
    /// How long she has run from it, in seconds; anything that is not her running puts it back to nothing.
    outrun_for: f64,
    /// How long something shut has kept it from making ground, in seconds.
    held_for: f64,
    /// It walks round what is shut and not straight at her: from the first where its row says so, else from when it was
    /// set on her or looked for a way itself. Not saved, as the way itself is not.
    has_a_way: bool,
    /// The way is one it looked for itself, which it takes only where that is short and in her view.
    has_looked_round: bool,
    /// It is on the way it looked for, until it has a clear line to her again.
    goes_round: bool,
    /// Where she was in its last turn.
    her_at: Option<Vec2>,
}

impl Pursuit {
    pub(super) fn of(row: &Rc<EventDef>) -> Self {
        Self {
            lunge_is_held: false,
            outrun_for: 0.0,
            held_for: 0.0,
            has_a_way: row
                .pursuit()
                .is_some_and(|chase| chase.walks_round_buildings()),
            has_looked_round: false,
            goes_round: false,
            her_at: None,
        }
    }

    fn sees_her(core: &dyn EventCore, around: &AroundAnEvent<'_>, her: Vec2) -> bool {
        core.clear_line_to(&*around.on.ground, around.ways, her)
    }

    fn chase(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        her: Vec2,
        delta: f64,
    ) {
        let toward = her - core.place();
        let gap = toward.length();
        if gap < 1.0 {
            return;
        }
        let standoff = core.charge_radius();
        if core.is_waiting() {
            self.notice(core, around, her, standoff);
            return;
        }
        if core.is_telegraphing()
            && core.warns_by_radius()
            && core.body_place().distance_to(her) > core.row().notice_within()
        {
            self.stop_warning(core, around);
            return;
        }
        let is_warning = core.is_telegraphing() && core.notice_is_a_warning();
        if is_warning {
            core.warning_went_up(&mut around.on);
        }
        // Once his notice is over a man who takes a passer-by is moved by his grab, never at her.
        let takes_a_passer_by = core.row().is_after_a_passer_by();
        if takes_a_passer_by && !core.is_telegraphing() {
            return;
        }
        // A warning she can walk out of is no chase.
        if !is_warning {
            core.charge_began(&mut around.on);
        }
        if !takes_a_passer_by {
            core.turn_to(toward.normalized());
        }
        if self.is_shaken_off(core, around.her, delta) {
            core.give_up(&mut around.on);
            return;
        }
        let mut px = minf(core.row().chase_speed() * delta, gap);
        if core.is_telegraphing() {
            px = self.close_through_the_warning(core, around, her, delta, px, gap, standoff);
        }
        if self.has_a_way && self.takes_no_other_way(core, around, her, px) {
            core.is_shut_off(&mut around.on);
            return;
        }
        // **No body**: one that comes after her and has one would pin her against a house on a narrow sidewalk.
        let by = core.heading() * px;
        let moved = core.step_by(by, around);
        self.let_go_of_what_is_shut(core, around, her, delta, moved < px * MAKES_GROUND);
    }

    /// Turns it along its way round, for the step it is about to take. Yes where the way it was on is now neither short nor
    /// in her view, which ends the chase.
    fn takes_no_other_way(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        her: Vec2,
        px: f64,
    ) -> bool {
        let (from, mover) = (core.place(), mover_for(core.row()));
        let world: &dyn WorldMap = &*around.on.ground;
        around.chase.keep_fresh(world, mover, her, from);
        self.goes_round = self.goes_round && !Self::sees_her(core, around, her);
        if self.goes_round
            && around.chase.knows_the_way(world, from)
            && !(Self::is_a_short_way(core, around) || Self::she_sees_it_whole(core, around))
        {
            return true;
        }
        if px > 0.0 && (self.goes_round || !self.has_looked_round) {
            let along = around.chase.toward(world, mover, from, her, core.heading());
            core.turn_to(along);
        }
        false
    }

    /// Something shut stands between them: `is_stopped`, its step kept from making ground, or a lunge the wall holds back.
    /// One that is still stopped with a way in hand lets go as well, so none stands there for longer; but a held lunge
    /// that has a way it would take goes on holding.
    fn let_go_of_what_is_shut(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        her: Vec2,
        delta: f64,
        is_stopped: bool,
    ) {
        let is_holding =
            self.lunge_is_held && core.is_telegraphing() && !Self::sees_her(core, around, her);
        if !(is_stopped || is_holding) {
            self.held_for = 0.0;
            return;
        }
        self.held_for += delta;
        if self.held_for < LOOKS_ROUND_AFTER {
            return;
        }
        if !self.has_a_way {
            (self.has_a_way, self.has_looked_round) = (true, true);
            return;
        }
        let (world, from): (&dyn WorldMap, _) = (&*around.on.ground, core.place());
        let mut takes_it = around
            .chase
            .tiles_from(world, mover_for(core.row()), from)
            .is_some();
        if self.has_looked_round {
            takes_it = Self::is_a_short_way(core, around) && Self::she_sees_it_whole(core, around);
            self.goes_round = takes_it;
        }
        if self.held_for < LETS_GO_AFTER
            || !around.chase.knows_the_way(world, from)
            || (is_holding && takes_it)
        {
            return;
        }
        core.is_shut_off(&mut around.on);
    }

    fn is_a_short_way(core: &dyn EventCore, around: &AroundAnEvent<'_>) -> bool {
        let (world, from): (&dyn WorldMap, _) = (&*around.on.ground, core.place());
        let straight = around.chase.tiles_straight_from(from);
        let mut most = minf(
            f64::from(straight) * ROUND_AT_MOST_TIMES,
            f64::from(straight + ROUND_AT_MOST_LONGER),
        );
        if core.row().starts_by(Start::SetsOffBesideHer) {
            most *= OUT_OF_A_VEHICLE_TIMES;
        }
        around
            .chase
            .tiles_from(world, mover_for(core.row()), from)
            .is_some_and(|tiles| f64::from(tiles) <= most)
    }

    /// The whole of the way from where it stands, itself included; yes before there is any picture.
    fn she_sees_it_whole(core: &dyn EventCore, around: &AroundAnEvent<'_>) -> bool {
        if !around.view.picture().has_area() {
            return true;
        }
        let from = core.place();
        around.view.sees(from)
            && around
                .chase
                .way_from(&*around.on.ground, mover_for(core.row()), from)
                .iter()
                .all(|at| around.view.sees(*at))
    }

    /// She has gone back out of its radius. A roadblock's guard is back at the barrier he stood at.
    fn stop_warning(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>) {
        core.wait_for_her_again();
        self.lunge_is_held = false;
        core.begin(Begin::BackAtTheBarrier, &mut around.on);
    }

    /// **It notices her only along a clear line**, and one that waits for her only once its warning would stand whole in
    /// her view.
    fn notice(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        her: Vec2,
        standoff: f64,
    ) {
        let toward = her - core.place();
        let gap = toward.length();
        if gap > core.row().notice_within()
            || !Self::sees_her(core, around, her)
            || !core.would_stand_in_her_view(around)
        {
            return;
        }
        core.notice_her();
        let warns_by_radius = core.warns_by_radius();
        if warns_by_radius {
            core.warning_went_up(&mut around.on);
        }
        core.turn_to(toward.normalized());
        if gap <= standoff && !warns_by_radius {
            self.lunge_is_held = true;
        }
    }

    /// One that waits for her is shaken off only once it has charged: while it warns, running inside its radius counts for
    /// nothing. One that was warned of before it came may be shaken off while it is still out of the picture.
    fn is_shaken_off(&mut self, core: &dyn EventCore, her: Option<&HerNow>, delta: f64) -> bool {
        let runs = her.is_some_and(|her| her.run_excess > 0.0);
        if runs && !(core.warns_by_radius() && core.is_telegraphing()) {
            self.outrun_for += delta;
        } else {
            self.outrun_for = 0.0;
        }
        let row = core.row();
        let closes_from_out_of_sight = row.starts_by(Start::Notices) && !row.waits_for_her();
        let holds_on = if closes_from_out_of_sight {
            HOLDS_ON_FOR
        } else {
            tuning::PURSUIT_MIN_NOTICE
        };
        let may_give_up = row.starts_by(Start::ArrivesChasing)
            || row.starts_by(Start::ChargesAtOnce)
            || core.warns_by_radius()
            || core.chase_age() >= holds_on;
        self.outrun_for >= tuning::PURSUIT_SHAKEN_OFF && may_give_up
    }

    /// How far it goes in this step while its warning runs, and whether it lunges, whichever comes first of her and the
    /// clock:
    /// - one that set off beside her was made inside its own stand-off, so it neither lunges early nor backs off;
    /// - a held one keeps the same ground and lunges from the whole stand-off, at its chase's speed;
    /// - one with a pace for its notice closes at that;
    /// - one that warns by radius charges on its clock, and holds at the stand-off;
    /// - one that stands for its notice goes nowhere, and every lunge above still comes, so she is never the one who walks
    ///   the last of the gap into a catch.
    #[expect(
        clippy::too_many_arguments,
        reason = "the numbers of one step, asked once"
    )]
    fn close_through_the_warning(
        &mut self,
        core: &mut dyn EventCore,
        around: &AroundAnEvent<'_>,
        her: Vec2,
        delta: f64,
        chases: f64,
        gap: f64,
        standoff: f64,
    ) -> f64 {
        let is_beside_her = core.row().starts_by(Start::SetsOffBesideHer);
        let walks_at = core.row().pursuit().map_or(0.0, |chase| chase.walk_speed());
        let mut px = chases;
        if walks_at > 0.0 && !(is_beside_her || self.lunge_is_held) {
            px = minf(walks_at * delta, gap);
        }
        let is_clear = Self::sees_her(core, around, her);
        if is_beside_her || self.lunge_is_held {
            px = clampf(gap - standoff, 0.0, px);
            if self.lunge_is_held && is_clear && gap >= standoff - AT_THE_STAND_OFF {
                core.go_to(EventPhase::Running);
            }
        } else if core.warns_by_radius() {
            px = clampf(gap - standoff, 0.0, px);
        } else if gap <= standoff + AT_THE_STAND_OFF {
            if is_clear {
                core.go_to(EventPhase::Running);
            } else {
                self.lunge_is_held = true;
                px = 0.0;
            }
        } else {
            px = minf(px, gap - standoff);
        }
        if core.is_standing_for_its_notice() {
            px = 0.0;
        }
        px
    }
}

impl Ability for Pursuit {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Pursuit
    }

    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, delta: f64) {
        self.her_at = around.her.map(|her| her.place);
        let Some(her) = self.her_at else { return };
        if core.says(AbilityAsk::HasStoppedHer)
            || core.is_telegraphing_still()
            || core.phase() == EventPhase::BarrierAlone
        {
            return;
        }
        self.chase(core, around, her, delta);
    }

    /// Holds a held lunge's notice still while she is inside its stand-off, so the step it would have run out in is never
    /// seen as the chase starting. A chase already under way is never turned back into a notice.
    fn mind_the_notice(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        delta: f64,
    ) {
        let Some(her) = around.her.filter(|_| self.lunge_is_held) else {
            return;
        };
        if core.chase_age() - delta < core.notice_time()
            && core.place().distance_to(her.place) < core.charge_radius() - AT_THE_STAND_OFF
        {
            core.hold_the_notice();
        }
    }

    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        her: Option<&HerNow>,
        _on: &mut GroundAndPlans<'_>,
    ) -> bool {
        if let Begin::TheChase { her, .. } = what {
            // He may start a city away, so he walks round buildings from here on.
            self.has_a_way = true;
            self.has_looked_round = false;
            self.goes_round = false;
            self.lunge_is_held = core.place().distance_to(*her) <= core.charge_radius();
        } else if let Begin::ComingOutOf(_) = what {
            if let Some(her) = her.filter(|her| her.place != core.place())
                && !core.row().is_after_a_passer_by()
            {
                core.turn_to((her.place - core.place()).normalized());
            }
        } else if *what == Begin::ForgettingHerRun {
            self.outrun_for = 0.0;
        } else {
            return false;
        }
        true
    }

    /// He is at her within his lunge: what a man drawn running is drawn reaching for her by. It decides nothing.
    fn shows(&self, now: &mut EventNow, _seen: &mut EventSeen) {
        now.is.at_her = now.is.past_its_warning
            && !now.is.stopping_her
            && !now.row.is_after_a_passer_by()
            && self
                .her_at
                .is_some_and(|her| now.place.distance_to(her) <= now.row.standoff_reach());
    }

    fn save(&self, _core: &dyn EventState) -> Option<Json> {
        Some(record([
            ("lunge_held", Json::Bool(self.lunge_is_held)),
            ("outrun_for", Json::Number(self.outrun_for)),
            ("held_for", Json::Number(self.held_for)),
        ]))
    }
    fn restore(&mut self, state: &Json, _core: &mut dyn EventCore, _on: &mut GroundAndPlans<'_>) {
        self.lunge_is_held = is(state, "lunge_held");
        self.outrun_for = number(state, "outrun_for").unwrap_or(0.0);
        self.held_for = number(state, "held_for").unwrap_or(0.0);
    }
}

#[cfg(test)]
mod tests;
