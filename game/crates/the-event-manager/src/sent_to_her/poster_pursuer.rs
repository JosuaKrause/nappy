//! Who comes for a torn poster: a policeman on foot, and a guardsman once guards walk the city. He is sent from out of her
//! sight at once, one at a time; where no way at her is open he is owed, and looked for again as she walks on.
//!
//! Replaces the pursuer on foot of `src/events/simulation/events_ahead.gd` and
//! `send_from_out_of_sight()` of `src/events/simulation/warning_board.gd`.

use base::{Vec2, hash, run_trace, whole};
use facts::EventId;
use ports::{
    AroundHer, AskedAgain, Comes, ComesBy, EventPhase, Owed, Sent, Sight, Start, StartAsk,
    StartRule, Told, Warned, WarnedBy,
};
use rows::{DaySpec, EventDef, event_boxes};
use std::f64::consts::PI;
use std::rc::Rc;

#[cfg(test)]
mod tests;

/// The ways he is looked for along, besides straight up and down her street: this far to either side of it.
const CONE: f64 = PI / 6.0;
/// What a place has to pass for him to keep it from his badge on.
const STILL_STANDS: [StartRule; 4] = [
    StartRule::OutOfSight,
    StartRule::LegalGround,
    StartRule::OffTheView,
    StartRule::ClearOfTheBoundary,
];

/// The one who is on his way, if there is one.
#[derive(Clone, Debug, Default)]
pub(super) struct PosterPursuer {
    /// Asked for and not in the world yet: his badge is up, or he is owed.
    sending: Option<Sending>,
    after_her: Option<EventId>,
}

#[derive(Clone, Copy, Debug)]
struct Sending {
    looks_up_first: bool,
    /// Kept over his badges, since a second refusal says nothing in the log.
    again: AskedAgain,
    was_told_of: bool,
    /// Where she stood when his place was asked for last.
    asked_at: Vec2,
}

impl PosterPursuer {
    /// A poster is torn.
    pub(super) fn ask_for_one(&mut self, spec: &DaySpec, around: &mut AroundHer<'_>) -> Sent {
        if !spec.sends_a_pursuer_for_a_torn_poster() || self.is_one_after_her(around) {
            return Sent::Nothing;
        }
        let row = around.rows.on_foot_on(spec);
        let run_seed = around.run.header().run_seed();
        let tears = around.run.posters().tears_made();
        let drawn = hash::hash_text(&format!("{run_seed}:{tears}:tear-pursuer"));
        self.sending = Some(Sending {
            looks_up_first: whole::posmod(drawn, 2) == 0,
            again: AskedAgain::default(),
            was_told_of: false,
            asked_at: around.her.place,
        });
        self.look_for_a_start(row, around);
        Sent::Owed
    }

    /// One who is owed is looked for again.
    pub(super) fn search_again(&mut self, owed: Owed, around: &mut AroundHer<'_>) {
        if let Some(sending) = &mut self.sending {
            sending.again = owed.again;
            self.look_for_a_start(owed.row, around);
        }
    }

    /// His badge has run. He keeps the start he was given for as long as it is one, else he is looked for again on the
    /// same bearing first.
    pub(super) fn comes(
        &mut self,
        warning: &Warned,
        start: Start,
        bearing: Vec2,
        around: &mut AroundHer<'_>,
    ) -> Comes {
        let Some(sending) = &mut self.sending else {
            return Comes::Never;
        };
        let her = around.her.place;
        sending.asked_at = her;
        let row = &warning.row;
        let asked = asked_of(row, her, around);
        let stands = around
            .starts
            .allows(sight(around), &STILL_STANDS, &asked, start.at);
        let start = if stands {
            Some(start)
        } else {
            where_he_starts(row, bearing, sending.looks_up_first, around)
        };
        let Some(start) = start else {
            return Comes::NotYet;
        };
        let world = &*around.on.ground;
        let is_clear = around
            .ways
            .clear_line(world, start.at, her, ports::mover_for(row), &[]);
        let spawn = crate::manager::warned_to_come(row, vec![start.at], world);
        let id = around.events.spawn(&mut around.on, &spawn);
        self.after_her = Some(id);
        self.sending = None;
        let text = format!(
            "poster tear: a {} sent after her from {}, {:.0}px off ({})",
            row.noun_for(1),
            run_trace::tile(around.on.ground.world_to_tile(start.at)),
            her.distance_to(start.at),
            if is_clear {
                "a clear run at her"
            } else {
                "no clear run at her"
            },
        );
        around.trace.note("roll", text);
        Comes::Came(vec![id])
    }

    /// His badge came down with nobody: he is owed.
    pub(super) fn was_withdrawn(&mut self, warning: &Warned, around: &mut AroundHer<'_>) {
        if let Some(sending) = self.sending {
            self.owe(warning.row.clone(), sending.asked_at, around);
        }
    }

    fn look_for_a_start(&mut self, row: Rc<EventDef>, around: &mut AroundHer<'_>) {
        let Some(sending) = &mut self.sending else {
            return;
        };
        let her = around.her.place;
        let found = where_he_starts(&row, Vec2::ZERO, sending.looks_up_first, around);
        let Some(start) = found else {
            self.owe(row, her, around);
            return;
        };
        let row = super::as_warned(&row);
        around.warnings.put_up(Warned {
            logged_name: row.id().to_owned(),
            row,
            is_the_pelican: false,
            by: WarnedBy::Sender,
            way: ComesBy::OutOfSight {
                start,
                bearing: (start.at - her).normalized(),
            },
            place: start.at,
            her,
            along: None,
        });
        if !sending.was_told_of {
            sending.was_told_of = true;
            around.on.told.push(Told::PosterPursuitSent);
        }
    }

    fn owe(&mut self, row: Rc<EventDef>, her: Vec2, around: &mut AroundHer<'_>) {
        let Some(sending) = &mut self.sending else {
            return;
        };
        if !sending.again.was_refused() {
            let text = format!(
                "{} has no open way at her from out of her sight at {}; asked again as she walks on",
                row.id(),
                run_trace::tile(around.on.ground.world_to_tile(her)),
            );
            around.trace.note("ahead", text);
        }
        let again = sending.again;
        sending.again.refuse(her);
        around.warnings.owe(
            Owed {
                row,
                by: WarnedBy::Sender,
                which: 0,
                again,
            },
            her,
        );
    }

    fn is_one_after_her(&self, around: &AroundHer<'_>) -> bool {
        self.sending.is_some()
            || self
                .after_her
                .and_then(|id| around.events.now(id))
                .is_some_and(|now| now.phase < EventPhase::Leaving)
    }
}

/// Along the way he was looked for on, then up and down her street, a little to either side of it, and across it.
fn where_he_starts(
    row: &EventDef,
    prefer: Vec2,
    looks_up_first: bool,
    around: &AroundHer<'_>,
) -> Option<Start> {
    let asked = asked_of(row, around.her.place, around);
    let up = if looks_up_first { Vec2::UP } else { Vec2::DOWN };
    let mut bearings = Vec::new();
    if prefer != Vec2::ZERO {
        bearings.push(prefer);
    }
    bearings.extend([
        up,
        -up,
        up.rotated(CONE),
        up.rotated(-CONE),
        (-up).rotated(CONE),
        (-up).rotated(-CONE),
        Vec2::RIGHT,
        Vec2::LEFT,
    ]);
    around
        .starts
        .start_out_of_sight(sight(around), &asked, &bearings, false)
}

fn sight<'a>(around: &'a AroundHer<'_>) -> Sight<'a> {
    Sight {
        world: &*around.on.ground,
        view: around.view,
    }
}

fn asked_of(row: &EventDef, her: Vec2, around: &AroundHer<'_>) -> StartAsk {
    StartAsk {
        her,
        drawing: event_boxes::arriving_footprint_of(around.sizes, row),
        mover: Some(ports::mover_for(row)),
        in_sight: false,
    }
}
