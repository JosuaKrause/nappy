//! A day begun and ended, and the run from day to day: how a morning goes, which moment a day is in, how it ends and
//! what comes next.
//!
//! The root makes a [`Day`] once the world of a walk stands, steps it where the order of a step says, and reads off it
//! what runs ([`Day::pause`]), what the others are told of the day ([`Day::now`]) and how it ended ([`DayOver`]).
//! [`RunFlow`] says which screen stands in front of the walk and where its continue leads.
//!
//! **In a step** the root asks, by the parts of [`ports::StepPart`]:
//!
//! - `Header`: [`Day::watch_the_doorstep`];
//! - `Day`: [`Day::tick`];
//! - `LedByAScene`: [`Day::lead`], and she is set on the height it answers;
//! - wherever the baby's state turns or something strikes or catches her: [`Day::hear`], before the next part runs;
//! - `Scenes`: [`Day::scenes`].
//!
//! Each asks for what it wants done by the lists it is handed: orders to her ([`ports::HerOrder`]), to her door
//! ([`ports::FrontOrder`]) and to the root ([`SceneNews`]).
//!
//! **The step in which [`Day::lead`] tells [`SceneNews::DayBegins`] is a running one**, as the old game ran the whole
//! of it, while the parts before `LedByAScene` went by as a morning. `lead` makes up the day's own tick. Behind it the
//! root owes the rest: the step counted as played (the run's header), the doorstep watched
//! ([`Day::watch_the_doorstep`]), the resistance's tick with what it has the cars and the fronts do, and [`Day::pause`]
//! asked anew for every part after.
//!
//! **Where [`Day::end_to_settle`] answers**, the root reads the cause ([`what_ended_the_day`]) and settles the day
//! ([`finish_day`]) at once. What follows the end begins behind the part of that step which would run it, and runs from
//! the next step on: [`Day::walk_into_the_way_out`] between the scenes that lead her and her own step, and
//! [`Day::hold_the_loss`] once the scenes have run. Each of the three is done once: the moment moves on, so a root
//! keeps no flag of its own.
//!
//! **The next dawn** is the root's to make: a next day in pieces behind the evening's screen, one a picture, so
//! that no picture waits for the whole of it, and a section of the escape, or the first day in a new city, at once.
//! A day is followed by one where a screen's continue answers [`Step::NextDay`] or [`Step::RetrySection`], and the
//! escape's city is made at the end of the building itself, behind the exit's black. No dawn follows here once the
//! run is over, at the hand-over into the escape or back to a checkpoint (each a reload), or once she is out of
//! the city. Nothing of a day moves while the screen after it stands, nor at the morning fade's black, but neither
//! moment is free by itself:
//!
//! - Behind the screen after a day the world is still drawn, dimmed, after a loss from [`Day::framed`], which a turned
//!   screen asks anew ([`Day::screen_turned`]). A root that makes the dawn there keeps the picture behind the screen as
//!   it was, and the old `Day` for its view.
//! - At the black the cover is drawn by the `Day` that fades ([`Day::draw`]). A new `Day` made there has no fade, so
//!   the picture would be whole at once: the old one stays for the cover until the fade is done.
//!
//! **In a picture**, after hers: [`Day::watch_the_door`], [`Day::advance_the_fade`], [`Day::draw`].

mod clock;
mod day;
mod door;
mod doorstep;
mod end;
mod fade;
mod flow;
mod loss;
mod shot;
mod start;
mod step_out;
mod walk_in;

pub use clock::Clock;
pub use day::{Day, DayOver, DayRules, Ground, Leg, Moment, Morning, SceneNews};
pub use end::{
    Behind, TheLoss, WhatLanded, finish_day, hands_over_to_the_escape, what_ended_the_day,
};
pub use fade::{MorningFade, MorningFadeClock};
pub use flow::{Mode, Opening, RunFlow, Step};
pub use loss::{LossFraming, LossHold, LossMarks, LossView};
pub use shot::{OpeningShot, ShotWay};
pub use start::{Start, WalkStart, start_of_a_walk};
pub use step_out::{StepOut, Walked};
