//! A day begun and ended, and the run from day to day: how a morning goes, which moment a day is in, how it ends and
//! what comes next.
//!
//! The root makes a [`Day`] once the world of a walk stands, steps it where the order of a step says, and reads off it
//! what runs ([`Day::pause`]), what the others are told of the day ([`Day::now`]) and how it ended ([`DayOver`]).
//! [`RunFlow`] says which screen stands in front of the walk and where its continue leads.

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
pub use door::DoorOpening;
pub use doorstep::DoorstepHold;
pub use end::{
    Behind, TheLoss, WhatLanded, finish_day, hands_over_to_the_escape, what_ended_the_day,
};
pub use fade::{MorningFade, MorningFadeClock};
pub use flow::{Mode, Opening, RunFlow, Step};
pub use loss::{LossFraming, LossHold, LossMarks, LossView};
pub use shot::{OpeningShot, ShotWay};
pub use start::{Start, WalkStart, start_of_a_walk};
pub use step_out::{StepOut, Walked};
pub use walk_in::EscapeWalkIn;
