//! **What the resistance's tasks sent among the live events, as the old game wrote it down: a stand-in for the director of
//! the tasks, who is not written yet, for the comparison with a recorded walk alone.** It goes, with whoever names it, as
//! soon as he steps in [`ports::StepPart::Resistance`].

use crate::events::{AmongTheOthers, Events};
use base::Vec2;
use facts::EventId;
use ports::{DoorIn, EventWord, Spawn};

/// One thing the tasks did in a step. The number is that of who was sent, from 0, in the order they were.
#[derive(Clone, Debug, PartialEq)]
pub enum Sent {
    /// The ground round a place was drawn, before a way was laid over it.
    Draws {
        at: Vec2,
        reach: f64,
    },
    Spawns {
        row: String,
        at: Vec2,
        facing: Vec2,
        way: Vec<Vec2>,
    },
    /// Who was sent goes in at the door its way leads to.
    GoesIn(usize),
    Retires(usize),
}

/// What is sent in which step, 0 for the dawn, in the order it was, and who was sent so far.
#[derive(Clone, Debug, Default)]
pub(crate) struct StandsIn {
    sent: Vec<(u32, Sent)>,
    next: usize,
    step: u32,
    who: Vec<EventId>,
}

impl StandsIn {
    pub fn of(sent: Vec<(u32, Sent)>) -> Self {
        Self {
            sent,
            ..Self::default()
        }
    }

    /// What was sent in the step that comes, the dawn first. Every call is a step.
    pub fn step(&mut self, events: &mut Events, among: &mut AmongTheOthers<'_>) {
        while let Some((_, sent)) = self
            .sent
            .get(self.next)
            .filter(|(step, _)| *step <= self.step)
        {
            self.next += 1;
            match sent {
                Sent::Draws { at, reach } => events.draw_round(*at, *reach, among),
                Sent::Spawns {
                    row,
                    at,
                    facing,
                    way,
                } => {
                    let Some(row) = among.city.rows.by_id(row) else {
                        continue;
                    };
                    let asked = Spawn {
                        route: way.clone(),
                        ..Spawn::at(&row, *at, *facing)
                    };
                    self.who.push(events.spawn(&asked, among));
                }
                Sent::GoesIn(who) => {
                    let door = DoorIn {
                        door: Vec2::ZERO,
                        inward: Vec2::UP,
                        through: None,
                    };
                    if let Some(id) = self.who.get(*who) {
                        events.tell(*id, EventWord::GoInAt(door), among);
                    }
                }
                Sent::Retires(who) => {
                    if let Some(id) = self.who.get(*who) {
                        events.tell(*id, EventWord::TakeAway, among);
                    }
                }
            }
        }
        self.step += 1;
    }
}
