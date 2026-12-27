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
//! **Where [`Day::over`] first answers**, the root reads the cause ([`what_ended_the_day`]) and settles the day
//! ([`finish_day`]) at once. What follows the end begins behind the part of that step which would run it, and runs from the
//! next step on: [`Day::walk_into_the_way_out`] between the scenes that lead her and her own step, and
//! [`Day::hold_the_loss`] once the scenes have run.
//!
//! **The next dawn**, which is made in one step and hangs the page for as long, has two moments where nothing moves:
//! while the screen after a day stands (once [`SceneNews::LossShown`] was told of a loss, and at the end itself of a
//! won day; [`finish_day`] has moved the calendar by then), and at the morning fade's black ([`Day::advance_the_fade`]).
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
