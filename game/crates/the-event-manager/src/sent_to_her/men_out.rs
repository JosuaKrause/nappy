//! The men of a vehicle that has stopped get out, each at the first of his doors that is open and from where he comes to
//! her.
//!
//! Replaces `let_the_officers_out()` of `src/events/simulation/events_ahead.gd`.

use base::{Rect, Vec2, run_trace};
use facts::EventId;
use ports::{AroundHer, CrowdAtHand, EventWord, Sight, Spawn, StartAsk, StartRule};
use rows::{DaySpec, EventDef};
use std::rc::Rc;

#[cfg(test)]
mod tests;

/// One step, over every vehicle that lets men out.
pub(super) fn step(spec: &DaySpec, around: &mut AroundHer<'_>) {
    for id in around.events.ids().to_vec() {
        let Some(now) = around.events.now(id).filter(|now| now.vehicle.is_some()) else {
            continue;
        };
        // Told in every step, before it may stop: whether its men would get out in her view is asked of the places this man
        // may get out at.
        let man = around.rows.man_out_of(&now.row, spec);
        let word = EventWord::LetsOutAs(man.clone());
        around
            .events
            .tell(&mut around.on, Some(around.her), id, word);
        let_out_of(id, &man, around);
    }
}

fn let_out_of(id: EventId, man: &Rc<EventDef>, around: &mut AroundHer<'_>) {
    let Some(now) = around.events.now(id) else {
        return;
    };
    let Some(vehicle) = now
        .vehicle
        .as_ref()
        .filter(|vehicle| vehicle.officers_owed > 0)
    else {
        return;
    };
    let (place, owed, doors) = (now.place, vehicle.officers_owed, vehicle.doors.clone());
    let stops = if now.row.drives() {
        format!("{} stops", now.row.id())
    } else {
        format!("{}, standing,", now.row.id())
    };
    for places in doors {
        let at = where_he_gets_out(man, &places, around).unwrap_or(place);
        let facing = facts::unplanned_heading(&*around.on.ground, man, at);
        let officer = around
            .events
            .spawn(&mut around.on, &Spawn::at(man, at, facing));
        let word = EventWord::LetOut(officer);
        let crowd = CrowdAtHand {
            passers_by: around.passers_by,
            picture: around.view.picture(),
        };
        around
            .events
            .tell_in_the_crowd(&mut around.on, Some(around.her), &crowd, id, word);
    }
    let mut who = if owed == 1 {
        format!("a {} gets out", man.noun_for(1))
    } else {
        format!("{owed} {} get out", man.noun_for(i64::from(owed)))
    };
    if man.is_after_a_passer_by() {
        who += " for a passer-by";
    } else if man.ends_the_day() {
        who += " for her";
    }
    let text = format!(
        "{stops} at {}, {:.0}px from her, and {who}",
        run_trace::tile(around.on.ground.world_to_tile(place)),
        place.distance_to(around.her.place),
    );
    around.trace.note("ahead", text);
}

/// Of the places that are open to him the first with a clear run at her, else the first he reaches her from, else the
/// first; with none open, the last of all, which is the vehicle's own.
fn where_he_gets_out(man: &EventDef, places: &[Vec2], around: &AroundHer<'_>) -> Option<Vec2> {
    let sight = Sight {
        world: &*around.on.ground,
        view: around.view,
    };
    let asked = StartAsk {
        her: around.her.place,
        drawing: Rect::default(),
        mover: Some(ports::mover_for(man)),
        in_sight: false,
    };
    let holds = |rule: StartRule, at: Vec2| around.starts.allows(sight, &[rule], &asked, at);
    let open: Vec<Vec2> = places
        .iter()
        .copied()
        .filter(|at| holds(StartRule::OpenToIt, *at))
        .collect();
    [StartRule::ClearRun, StartRule::ReachesHer]
        .into_iter()
        .find_map(|rule| open.iter().copied().find(|at| holds(rule, *at)))
        .or_else(|| open.first().copied())
        .or_else(|| places.last().copied())
}
