//! Why a row may not stand in the catalogue: the checks of the old `EventDef.validate()`, message for message, and
//! the three fairness checks of the old `Tuning` it asks.
//!
//! Replaces `EventDef.validate()` of `src/events/data/event_def.gd` and `Tuning.validate_pursuit()`,
//! `validate_event()` and `validate_warning()` of `src/autoload/tuning.gd`.

use base::{EventKind, pursuit, tuning};

use crate::EventDef;
use crate::body_spec::SolidWhen;
use crate::event_def::SpawnMode;
use crate::pursuit_spec::Start;
use crate::sidewalk_stance::SidewalkStance;

/// What the pursuit contract is asked about.
struct Chase {
    speed: f64,
    lasts: f64,
    inner: f64,
    telegraph: f64,
    notice_within: f64,
    outer: f64,
    standoff_from: f64,
    arrives_chasing: bool,
    sets_off_beside_her: bool,
    least_gap: f64,
}

fn refusal_of_pursuit(id: &str, c: &Chase) -> Option<String> {
    let speed = c.speed;
    if speed < tuning::pursuit_speed_floor() {
        return Some(format!(
            "Unfair pursuit '{id}': {speed:.0}px/s is not enough faster than a walk ({:.0})",
            tuning::WALK_SPEED
        ));
    }
    if speed > tuning::pursuit_speed_ceiling() {
        return Some(format!(
            "Unfair pursuit '{id}': {speed:.0}px/s cannot be outrun ({:.0})",
            tuning::RUN_SPEED
        ));
    }
    if c.lasts <= 0.0 || c.lasts > tuning::PURSUIT_TIME * 2.0 {
        return Some(format!(
            "Unfair pursuit '{id}': a {:.1}s chase is not something a run can end",
            c.lasts
        ));
    }
    let opened = (tuning::RUN_SPEED - speed) * c.lasts;
    if opened < c.inner {
        return Some(format!(
            "Unfair pursuit '{id}': running opens {opened:.0}px over {:.1}s, less than the {:.0}px that ends the day",
            c.lasts, c.inner
        ));
    }
    let least_notice = if c.sets_off_beside_her {
        tuning::OFFSCREEN_WARNING_MIN
    } else {
        tuning::PURSUIT_MIN_NOTICE
    };
    if !c.arrives_chasing && c.telegraph < least_notice {
        return Some(format!(
            "Unfair pursuit '{id}': {:.1}s of notice is not enough ({least_notice:.1}s)",
            c.telegraph
        ));
    }
    if c.lasts <= tuning::PURSUIT_SHAKEN_OFF {
        return Some(format!(
            "Unfair pursuit '{id}': a {:.1}s chase is shorter than the {:.1}s of being outrun that ends it, so nothing she does matters",
            c.lasts,
            tuning::PURSUIT_SHAKEN_OFF
        ));
    }
    let forward_reach = c.outer * base::field::scale(base::field::eccentricity(speed));
    let from = if c.standoff_from > 0.0 {
        c.standoff_from
    } else {
        c.inner
    };
    let standoff = pursuit::standoff(speed, from);
    if standoff > forward_reach && c.outer > 0.0 {
        return Some(format!(
            "Unfair pursuit '{id}': it stands off at {standoff:.0}px and reaches {forward_reach:.0}px, so its whole notice is spent outside its own field"
        ));
    }
    if c.least_gap > 0.0 {
        if !pursuit::leaves_her_room_to_answer(c.least_gap, from) {
            return Some(format!(
                "Unfair pursuit '{id}': it is put down {:.0}px from her, less than the {:.0}px that leaves her room to answer his raised hand",
                c.least_gap,
                pursuit::least_gap_beside_her(from)
            ));
        }
        if !pursuit::lasts_until_she_can_run(c.telegraph) {
            return Some(format!(
                "Unfair pursuit '{id}': {:.2}s of notice is less than the {:.2}s she needs to be running away from a walk toward him",
                c.telegraph,
                pursuit::time_to_run_from_a_walk()
            ));
        }
    }
    if c.notice_within <= 0.0 {
        return None;
    }
    if c.notice_within <= standoff {
        return Some(format!(
            "Unfair pursuit '{id}': it notices her at {:.0}px and stands off at {standoff:.0}px, so its whole notice is spent standing still",
            c.notice_within
        ));
    }
    if c.notice_within > forward_reach {
        return Some(format!(
            "Unfair pursuit '{id}': it notices her at {:.0}px and reaches {forward_reach:.0}px, so it decides about her before she can feel it at all",
            c.notice_within
        ));
    }
    None
}

impl EventDef {
    /// The first thing wrong with the row, in the order the old game asks, or nothing.
    pub(crate) fn refusal(&self) -> Option<String> {
        self.refusal_of_what_it_says()
            .or_else(|| self.refusal_of_how_it_hunts())
            .or_else(|| self.refusal_of_how_it_is_fair())
            .or_else(|| self.refusal_of_its_badge())
    }

    /// Her whole notice of what is warned of first is its badge at the screen's edge, and that says what is coming.
    fn refusal_of_its_badge(&self) -> Option<String> {
        let has_a_badge =
            self.warns_before_it_exists() && self.announces_its_coming(tuning::WALK_SPEED);
        (has_a_badge && self.look().pictogram().is_none()).then(|| {
            format!(
                "event '{}' is warned of before it is there and does not say what its badge shows (`LookSpec....announced_as(Pictogram)`)",
                self.id()
            )
        })
    }

    fn refusal_of_what_it_says(&self) -> Option<String> {
        let id = self.id();
        let thought = self.thought();
        let body = self.body();
        let route = self.route();
        let said = |what: &str| Some(format!("event '{id}' {what}"));
        if !thought.is_declared() {
            return said(
                "does not declare its thought (`row.thought(ThoughtSpec....)`): to avoid or none",
            );
        }
        if self.is_heard_at_the_far_column() {
            return Some(format!(
                "event '{id}' comes down a sidewalk on foot slower than she walks with a line reach of {:.1}px, not under the {:.1}px from a sidewalk's curb edge to the far column",
                self.line_reach(),
                self.way_across_reach_bound()
            ));
        }
        if thought.raises() && thought.called_as().is_empty() {
            return said(
                "raises a thought but does not say what she calls the thing (`ThoughtSpec....called(key)`)",
            );
        }
        if self.hold().detains_again() && thought.called_as().is_empty() {
            return said(
                "is a door she may walk through but does not say which (`ThoughtSpec.none().called(key)`)",
            );
        }
        if self.comes_again_every() < 0.0 {
            return said("repeats after a negative wait");
        }
        if self.comes_again_every() > 0.0 && !self.is_placed_on_the_map() {
            return said("repeats but is not MAP-sited: only a plan can bring it again");
        }
        if !body.says_what_it_stands_as() {
            return said(
                "does not say what it stands as (`walked_through()`, `walked_round()` or `unmet()` on its body): a person or an animal, an object or a vehicle, or nothing on the ground",
            );
        }
        if !body.says_whether_it_parks() {
            return said(
                "does not say whether it parks once it stands (`parked()` or `going_on()` on its body)",
            );
        }
        if route.parks_where_it_arrives() && !body.parks() {
            return said("stops where it arrives and says it goes on: it parks there");
        }
        if body.parks() {
            if route.moves() && !route.parks_where_it_arrives() {
                return said(
                    "parks and moves without stopping where it arrives: it has no stand to park at",
                );
            }
            if self.pursuit().is_some() || self.flock().is_a_flock() {
                return said("parks and chases her or wheels as a flock: it moves again");
            }
        }
        if self.look().is_drawn_in_the_world() && self.ground_shape().is_none() {
            return said("has a look but no shape to draw its shadow and body from");
        }
        if self.is_bumped_into()
            && (self.obstructs_within() > 0.0
                || self.ends_the_day()
                || self.flock().is_a_flock()
                || !(self.moves() || self.pursues()))
        {
            return said("is bumped into as somebody who walks, and is something else to touch");
        }
        if body.is_solid_with_no_shape() {
            return said("says its body is solid but has no shape to be solid as");
        }
        for piece in body.declared_pieces() {
            if piece.reach() > self.obstructs_within() + 0.001 {
                return Some(format!(
                    "event '{id}' has a solid part reaching {:.1}px, past the {:.1}px its own shape claims: nothing cleared the ground it would stand on",
                    piece.reach(),
                    self.obstructs_within()
                ));
            }
        }
        if self.core_rate() > 0.0 {
            if self.core_rate() <= self.peak() {
                return Some(format!(
                    "event '{id}' has a {:.1}/s core inside a {:.1}/s field: a core quieter than what it sits in is never the larger of the two and changes nothing",
                    self.core_rate(),
                    self.peak()
                ));
            }
            if self.core_reach() <= self.core_within() || self.core_reach() > self.heard_within() {
                return Some(format!(
                    "event '{id}' has a core falling to nothing at {:.0}px, outside its own field's {:.0}\u{2013}{:.0}px band",
                    self.core_reach(),
                    self.core_within(),
                    self.heard_within()
                ));
            }
            if self.flock().is_a_flock() {
                return Some(format!(
                    "event '{id}' is {} bodies wheeling and has a core: a flock's field is a sum over bodies, and one disc over the top of it prices ground neither shape describes",
                    self.flock().count()
                ));
            }
        }
        None
    }

    /// What is asked of every row but an ambient one, up to what its hunts say.
    fn refusal_of_how_it_hunts(&self) -> Option<String> {
        if self.is_ambient() {
            return None;
        }
        let id = self.id();
        let said = |what: &str| Some(format!("event '{id}' {what}"));
        let draft = self.redraft();
        let across_a_sidewalk = SidewalkStance::refusal_of(self);
        if !across_a_sidewalk.is_empty() {
            return said(&across_a_sidewalk);
        }
        if !self.is_placed_on_the_map() && self.obstructs_within() > 0.0 {
            return Some(format!(
                "event '{id}' is director-sited and obstructs {:.0}px: nothing checks that it leaves a route to a park",
                self.obstructs_within()
            ));
        }
        if let Some(switch) = &draft.from_day_after
            && switch.spawn_mode() != SpawnMode::Map
            && self.obstructs_within() > 0.0
        {
            return Some(format!(
                "event '{id}' is director-sited from day {} onward and obstructs {:.0}px: nothing checks that it leaves a route to a park",
                switch.after_day() + 1,
                self.obstructs_within()
            ));
        }
        if self.is_a_one_shot_off_her_way() {
            return said(
                "is a one-shot not sited from her walk: a set piece has to be met wherever she goes, and one placed at dawn is met only if she walks there",
            );
        }
        if self.is_weighed_on_ground_it_cannot_stand_on() {
            return said("is weighed on a kind of ground none of its placement tiles lies on");
        }
        if draft.on_her_way.is_some() {
            if draft.kind != EventKind::OneShot && draft.kind != EventKind::Recurring {
                return said(
                    "is sited from her walk and is neither a one-shot nor recurring: nothing but DawnOneShots and MarbleDraw leaves a plan for her walk to site",
                );
            }
            if !self.is_placed_on_the_map() {
                return said(
                    "is sited from her walk and is director-sited besides: it is a place chosen late, not a moment with no place at all",
                );
            }
            if self.moves() {
                return said(
                    "is sited from her walk and moves: a row that may be re-sited until it is real needs one place to stop being re-sited at",
                );
            }
        }
        if self.flock().is_a_flock() && self.obstructs_within() > 0.0 {
            return Some(format!(
                "event '{id}' is {} bodies wheeling and obstructs {:.0}px: a flock has no one silhouette to be solid at, and being walked into is what it is for",
                self.flock().count(),
                self.obstructs_within()
            ));
        }
        if self.parks_where_it_arrives() && !self.leaves_behind().is_empty() {
            return Some(format!(
                "event '{id}' stops where it arrives and spawns '{}' when it finishes: it does one or the other, never both",
                self.leaves_behind()
            ));
        }
        if self.pursues() && !(draft.kind == EventKind::Scripted && draft.scripted_day == 0) {
            let mut awake_on_the_map = self.is_placed_on_the_map() && draft.notice.is_none();
            if let Some(switch) = &draft.from_day_after
                && switch.spawn_mode() == SpawnMode::Map
                && switch.notice().is_none()
            {
                awake_on_the_map = true;
            }
            if awake_on_the_map {
                return said(
                    "is placed on the map and pursues from the moment it exists: its notice and its chase would run out wherever the stream put it \u{2014} only a row nothing but a director sets on her (SCRIPTED, day 0) may have no notice",
                );
            }
        }
        let later = draft
            .from_day_after
            .as_ref()
            .and_then(|switch| switch.notice());
        for notice in [draft.notice.as_ref(), later].into_iter().flatten() {
            if notice.within() <= 0.0 {
                return Some(format!(
                    "event '{id}' notices her at {:.0}px: a notice needs a distance",
                    notice.within()
                ));
            }
        }
        if let Some(hunts) = &draft.hunts
            && (hunts.lets_out() > 0) == hunts.pursuit().is_some()
        {
            return said("hunts neither by letting men out nor by pursuing, or both");
        }
        let both = || [&draft.hunts, &draft.hunting].into_iter().flatten();
        if both().any(|hunt| hunt.warns_by_his_raised_hand_alone() && hunt.lets_out() == 0) {
            return said("has its man warn by his raised hand alone but lets no man out");
        }
        if draft
            .hunts
            .as_ref()
            .is_some_and(|hunt| hunt.keeps_his_least_gap() && hunt.lets_out() == 0)
        {
            return said("keeps its men's least gap but lets no man out");
        }
        if both().any(|hunt| hunt.take().is_some() && (hunt.lets_out() == 0 || hunt.presses())) {
            return said("takes a passer-by but lets no man out, or presses");
        }
        if both().any(|hunt| {
            hunt.comes_for_her_one_in() > 1 && (hunt.lets_out() == 0 || hunt.take().is_some())
        }) {
            return said(
                "shares its vehicles between two errands but lets no man out, or its men take a passer-by: the share is the men who come for her",
            );
        }
        if draft.hunts.as_ref().is_some_and(|hunt| hunt.presses()) && self.ends_the_day() {
            return said("presses but would end the day or chase her itself");
        }
        None
    }

    fn refusal_of_how_it_is_fair(&self) -> Option<String> {
        if self.is_ambient() {
            return None;
        }
        let id = self.id();
        let said = |what: &str| Some(format!("event '{id}' {what}"));
        let draft = self.redraft();
        let body = self.body();
        let chase = self.pursuit();
        let later_notice = draft
            .from_day_after
            .as_ref()
            .and_then(|switch| switch.notice());
        let waits_on_some_day = draft.notice.is_some() || later_notice.is_some();
        if self.warns_by_the_raised_hand_alone()
            && !chase
                .is_some_and(|c| c.stands_for_its_notice() && c.start() == Start::SetsOffBesideHer)
        {
            return said(
                "warns by its raised hand alone but is not a man who sets off beside her and stands for his notice: it would silence a warning that has no picture",
            );
        }
        if let Some(c) = chase {
            if c.stands_for_its_notice()
                && !waits_on_some_day
                && c.start() != Start::SetsOffBesideHer
            {
                return said(
                    "stands for a notice it never takes: it neither waits for her nor sets off beside her",
                );
            }
            if c.walk_speed() > 0.0
                && (c.stands_for_its_notice() || !waits_on_some_day || c.walk_speed() >= c.speed())
            {
                return Some(format!(
                    "event '{id}' walks {:.0}px/s through a notice it never walks: it must wait for her, not stand, and walk slower than its {:.0}px/s chase",
                    c.walk_speed(),
                    c.speed()
                ));
            }
        }
        if body.solid_from() == SolidWhen::OnceItStarts && self.obstructs_within() <= 0.0 {
            return said("waits for its own notice to become solid and has no body");
        }
        if body.solid_from() == SolidWhen::OnceItStarts && self.telegraphs_for() <= 0.0 {
            return said("waits for a notice it does not have before it becomes solid");
        }
        if draft.spawn_mode == SpawnMode::TowardPlayer {
            let floor_lead = self.nearest_it_is_created();
            if self.heard_within() >= floor_lead {
                return Some(format!(
                    "event '{id}' comes toward the player with a {:.0}px field, at or past the {floor_lead:.0}px it is created at on the worst axis: it would arrive already inside its own reach there",
                    self.heard_within()
                ));
            }
        }
        if self.ends_the_day()
            && chase.is_none()
            && body.nearest_side() > 0.0
            && body.nearest_side() + tuning::PLAYER_BODY_RADIUS >= self.lethal_reach()
        {
            return Some(format!(
                "event '{id}' is lethal inside {:.0}px and solid to {:.0}px: with her own {:.0}px she is stopped before she can ever reach it",
                self.lethal_reach(),
                body.nearest_side(),
                tuning::PLAYER_BODY_RADIUS
            ));
        }
        if self.lethal_reach() > self.core_within() {
            return Some(format!(
                "event '{id}' catches at {:.0}px, outside the {:.0}px core of its own field",
                self.lethal_reach(),
                self.core_within()
            ));
        }
        if self.detains_her() {
            if self.ends_the_day() || chase.is_some() {
                return Some(format!(
                    "event '{id}' detains and is also {}: a conversation may not also be a threat",
                    if self.ends_the_day() {
                        "a place that ends the day"
                    } else {
                        "a pursuer"
                    }
                ));
            }
            if !(self.detain_distance() < self.core_within()
                && self.core_within() <= self.heard_within())
            {
                return Some(format!(
                    "event '{id}' detains at {:.0}px ({:.0}px past a {:.0}px body), which does not sit inside its own field (inner {:.0} <= outer {:.0})",
                    self.detain_distance(),
                    self.hold().past_its_edge(),
                    self.obstructs_within(),
                    self.core_within(),
                    self.heard_within()
                ));
            }
        }
        if self.investigates()
            && (chase.is_some() || draft.notice.is_none() || self.ground_shape().is_none())
        {
            return said(
                "investigates but is not a vehicle with a reach to notice her in, a body to let men out of and men to let out, that stays where it is",
            );
        }
        if let Some(c) = chase
            && c.stop_excitement() > 0.0
            && (self.ends_the_day() || c.stop_excitement() >= tuning::METER_MAX)
        {
            return Some(format!(
                "event '{id}' stops her for {:.0} points but is not a pursuer whose catch is only a cost under the whole meter",
                c.stop_excitement()
            ));
        }
        if self.drives() {
            if !self.moves()
                || self.speed() < tuning::CAR_STRIKE_MIN_SPEED
                || self.ground_shape().is_none()
            {
                return Some(format!(
                    "event '{id}' drives but has no route, speed ({:.0}) or shape to drive with",
                    self.speed()
                ));
            }
            if self.obstructs_within() > 0.0 || self.ends_the_day() {
                return Some(format!(
                    "event '{id}' drives and is also {}: a car closes no ground and kills only in front of it",
                    if self.obstructs_within() > 0.0 {
                        "an obstruction"
                    } else {
                        "a place that ends the day"
                    }
                ));
            }
        }
        if self.warns_before_it_exists() && self.warned_for() > tuning::WARNING_ALONE_MAX + 0.001 {
            return Some(format!(
                "event '{id}' is warned of {:.2}s before it exists, longer than the {:.2}s a badge may be up alone",
                self.warned_for(),
                tuning::WARNING_ALONE_MAX
            ));
        }
        if let Some(c) = chase.filter(|_| self.lunge_is_inside_the_catch()) {
            return Some(format!(
                "Unfair pursuit '{id}': its lunge is measured from {:.0}px, inside its own {:.0}px catch",
                c.lunge_reach(),
                self.lethal_reach()
            ));
        }
        if let Some(take) = chase.and_then(|c| c.take())
            && self.runs_at_a_passer_by_outside_the_band()
        {
            return Some(format!(
                "Unfair pursuit '{id}': its man runs at a passer-by at {:.0}px/s, outside the {:.0} to {:.0}px/s every pursuer on foot is held to",
                take.runs_at(),
                tuning::pursuit_speed_floor(),
                tuning::pursuit_speed_ceiling()
            ));
        }
        if self.is_set_off_by_a_place()
            && (!self.warning().is_warned_first()
                || !self.is_placed_on_the_map()
                || draft.notice.is_some()
                || chase.is_some())
        {
            return said(
                "is set off by a place but is not a MAP row warned of first that neither waits for her nor pursues her",
            );
        }
        if self.starts_by(Start::ChargesAtOnce) && draft.notice.is_some() {
            return said("charges at once but waits for her as well");
        }
        if self.starts_by(Start::ArrivesChasing)
            && !(self.warns_before_it_exists() && self.warned_for() > 0.0)
        {
            return said("arrives chasing but is not a pursuer warned of first");
        }
        if let Some(c) = chase {
            let mut asked = Chase {
                speed: c.speed(),
                lasts: self.lasts_for(),
                inner: self.lethal_reach(),
                telegraph: self.telegraphs_for(),
                notice_within: self.notice_within(),
                outer: self.heard_within(),
                standoff_from: self.standoff_reach(),
                arrives_chasing: c.start() == Start::ArrivesChasing
                    || c.start() == Start::ChargesAtOnce,
                sets_off_beside_her: c.start() == Start::SetsOffBesideHer,
                least_gap: self.gets_out_no_nearer_than(),
            };
            if let Some(refusal) = refusal_of_pursuit(id, &asked) {
                return Some(refusal);
            }
            if let Some(notice) = later_notice {
                asked.notice_within = notice.within();
                asked.arrives_chasing = false;
                asked.sets_off_beside_her = false;
                asked.least_gap = 0.0;
                if let Some(refusal) = refusal_of_pursuit(id, &asked) {
                    return Some(refusal);
                }
            }
            if c.start() == Start::Notices
                && waits_on_some_day
                && c.warns_for() < tuning::OFFSCREEN_WARNING_MIN
            {
                return Some(format!(
                    "event '{id}' waits for her but warns for {:.1}s, less than the {:.1}s heads-up",
                    c.warns_for(),
                    tuning::OFFSCREEN_WARNING_MIN
                ));
            }
            return None;
        }
        if !self.telegraphs_its_coming() && self.comes_down_her_line() {
            return None;
        }
        if self.warns_before_it_exists() {
            let (warning, minimum) = (self.warning_time(), self.minimum_telegraph());
            return (warning + 0.001 < minimum).then(|| {
                format!("Unfair event '{id}': warned {warning:.2}s before it can reach her < required {minimum:.2}s")
            });
        }
        let warning = self.warning_time();
        let (inner, outer, hard_fail) =
            (self.core_within(), self.heard_within(), self.ends_the_day());
        let required = tuning::required_telegraph_time(inner, outer, hard_fail, self.speed());
        (warning + 0.001 < required).then(|| {
            format!(
                "Unfair event '{id}': warned {warning:.2}s before it can reach her < required {required:.2}s (inner {inner:.0}, outer {outer:.0}, hard_fail {hard_fail})"
            )
        })
    }
}

#[cfg(test)]
mod tests;
