//! The one place a day ends, the escape's sections included: what ended it, where that stands, the charges still
//! running closed, the line that says so, and what the calendar does next. Replaces the ending half of
//! `src/run/day_director.gd` (`finish_day()`).

use crate::day::{Day, DayOver};
use base::{DayResult, OrderedMap, RunTrace, Vec2};
use facts::{CauseBody, DayEnd, EventId, LossCause, RunNews, RunState};
use ports::{
    Crowd, CrowdId, EndsTheEventsDay, EventPhase, ExcitementSources, LiveEvents, SourceId, Told,
};
use rows::{day_spec::Goal, day_spec::Section, texts};

/// What the world says of a day in the frame it ended: who struck her, what has landed on the baby lately, and the
/// things themselves. Each is `None` or 0 where the world has no such thing, as the building has no crowd.
#[derive(Clone, Copy)]
pub struct TheLoss<'a> {
    /// The event whose reach ended the day, and the name the log gives it at a loss; `None` where no event's reach
    /// did.
    pub struck: Option<(EventId, &'a str)>,
    pub events: Option<&'a dyn LiveEvents>,
    pub crowd: Option<(&'a dyn Crowd, &'a dyn ExcitementSources)>,
    /// What she put on the meter herself by running and by standing in an alley, over the same window.
    pub from_herself: f64,
}

/// The one thing in the world that caused a lost day: which, and where it stood.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Behind {
    pub source: SourceId,
    pub at: Vec2,
}

/// What has landed on the baby over the halo's window, by group: each live event under its logged name, the crowd's
/// walkers as `crowd` and its cars as `traffic`, and her own share as `self`. Only positive shares.
pub type WhatLanded = OrderedMap<String, f64>;

/// The cause of a day that ended, as [`LossCause`] names it, and the one thing behind it where there is one. Empty
/// for a win and for dusk.
pub fn what_ended_the_day(over: &DayOver, loss: &TheLoss<'_>) -> (String, Option<Behind>) {
    let cause = match over.result {
        DayResult::LostHardFail => LossCause::of(
            over.result,
            &over.cause,
            loss.struck.map_or("", |(_, name)| name),
            &WhatLanded::new(),
        ),
        DayResult::LostCrying => LossCause::of(over.result, "", "", &landed_by_group(loss)),
        DayResult::Won | DayResult::LostTimeout => String::new(),
    };
    let behind = thing_behind(&cause, loss);
    (cause, behind)
}

fn landed_by_group(loss: &TheLoss<'_>) -> WhatLanded {
    let mut by_group = WhatLanded::new();
    let mut add = |name: &str, points: f64| {
        if points > 0.0 {
            *by_group.get_or_insert_with(name.to_owned(), || 0.0) += points;
        }
    };
    if let Some(events) = loss.events {
        for &id in events.ids() {
            if let Some(event) = events.now(id) {
                add(&event.logged_name, events.landed(id).lately);
            }
        }
    }
    if let Some((_, sources)) = loss.crowd {
        for source in sources.sources() {
            let SourceId::Crowd(body) = source else {
                continue;
            };
            let group = match body {
                CrowdId::Car(_) => "traffic",
                CrowdId::Walker(_) => "crowd",
            };
            add(group, sources.landed(source).lately);
        }
    }
    add("self", loss.from_herself);
    by_group
}

fn thing_behind(cause: &str, loss: &TheLoss<'_>) -> Option<Behind> {
    if !LossCause::names_one_thing(cause) {
        return None;
    }
    if cause == "car" {
        let (crowd, _) = loss.crowd?;
        let car = CrowdId::Car(crowd.car_that_struck_her()?);
        let body = crowd.bodies().into_iter().find(|body| body.id == car)?;
        return Some(Behind {
            source: SourceId::Crowd(car),
            at: body.place,
        });
    }
    let events = loss.events?;
    // One that is over keeps its number until the step's end, and shows nothing any more.
    let still_there = |id| {
        let event = events.now(id)?;
        (event.phase != EventPhase::Gone).then_some(event)
    };
    let id = match loss.struck {
        // The one that struck her, or nothing once it is gone: never another of its row.
        Some((id, _)) => id,
        // A crying day goes to the one of that name that landed the most.
        None => {
            let mut behind = None;
            let mut most = -1.0;
            for &id in events.ids() {
                let is_named = still_there(id)
                    .is_some_and(|event| event.logged_name.replace('_', "-") == cause);
                let landed = events.landed(id).lately;
                if is_named && landed > most {
                    behind = Some(id);
                    most = landed;
                }
            }
            behind?
        }
    };
    still_there(id).map(|event| Behind {
        source: SourceId::Event(id),
        at: event.place,
    })
}

/// Whether the day that just ended is the one the escape follows: won, the last day, and every task done.
/// `escape_follows` is false for an authored scene, whose won day plays the scene again.
pub fn hands_over_to_the_escape(result: DayResult, run: &RunState, escape_follows: bool) -> bool {
    escape_follows && result == DayResult::Won && run.is_final_day() && run.earned_good_ending()
}

/// Settles a day that has ended and says what was settled; the save and the screen are the caller's. `cause` and
/// `behind` are [`what_ended_the_day`]'s, read before this is called, and `her` is where she stands. Nothing of a day
/// that still runs, and nothing a second time: the end is taken ([`Day::end_to_settle`]).
#[allow(
    clippy::too_many_arguments,
    reason = "each is a different owner's, lent for this call"
)]
pub fn finish_day(
    day: &mut Day,
    (cause, behind): (&str, Option<Behind>),
    her: Vec2,
    escape_follows: bool,
    run: &mut RunState,
    events: &mut dyn EndsTheEventsDay,
    news: &mut Vec<RunNews>,
    told: &mut Vec<Told>,
    trace: &mut RunTrace,
) -> Option<DayEnd> {
    let over = day.settle()?;
    let spec = day.spec();
    let result = over.result;
    // A day's number is the calendar's; a section's is its own, after the last day.
    let finished_day = if spec.section_kind() == Section::None {
        run.day()
    } else {
        spec.day_number()
    };
    let elapsed = day.clock().seconds_lasted();
    let reason = if result == DayResult::LostCrying {
        texts::crying_reason(cause).to_owned()
    } else {
        over.loss_reason()
    };
    let exit = over.exit.map_or(-1, |exit| exit as i64);
    let mut end = DayEnd::new(result, &reason, elapsed, exit);
    // A day she wins with day 3's fire never met still burns, before the day's end is told, since it happened in
    // the day.
    if result == DayResult::Won && spec.goal_kind() == Goal::Home {
        events.light_what_she_never_met(her);
    }
    if result != DayResult::Won {
        end.mark_to_show_its_cause();
    }
    if let Some(behind) = behind {
        // A live event's number does not lead back to its plan, so only a car is named as the body.
        let body = match behind.source {
            SourceId::Crowd(CrowdId::Car(car)) => Some(CauseBody::Car(car.0)),
            SourceId::Crowd(CrowdId::Walker(_)) | SourceId::Event(_) | SourceId::Bump(_) => None,
        };
        end.mark_caused_at(behind.at, body.as_ref());
    }
    events.end_the_charges_still_running(told);
    // Before the calendar moves, so that the outcome is written above the nerve it cost.
    told.push(Told::DayEnded {
        day: u32::try_from(finished_day).unwrap_or(0),
        result,
        cause: cause.to_owned(),
        elapsed,
    });
    if spec.section_kind() != Section::None {
        end.mark_a_section();
        return Some(end);
    }
    // The last night hands over rather than ending: the calendar is not closed, which would end the run and clear
    // the save the escape needs.
    if hands_over_to_the_escape(result, run, escape_follows) {
        run.regain_a_nerve_for_a_won_day(news);
        end.mark_continuing_into_the_escape();
        return Some(end);
    }
    // Asked before the calendar goes back.
    if result != DayResult::Won && run.a_loss_goes_back_to_the_checkpoint() {
        end.mark_sending_the_run_back();
    }
    if !run.finish_day(result, None, news, trace) {
        end.mark_ending_the_run();
    }
    Some(end)
}

#[cfg(test)]
mod tests;
