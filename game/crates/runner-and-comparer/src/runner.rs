//! Plays a recorded walk again, with no screen, and writes what this game made of it.

use crate::fault::Fault;
use crate::groups::GIVEN_NAME;
use crate::head::{Head, MovedBy};
use crate::reader::WalkReader;
use crate::step::{Kept, Step};
use crate::writer::{StepBook, WalkWriter};
use base::Vec2;
use ports::HerKeys;
use ports::fingerprint::Value;
use std::io::{Read, Write};
use std::ops::RangeInclusive;

/// What a game is asked to be played by a recording. The root answers it, and a test's toy.
pub trait Game {
    /// Makes the run and the day the head names, up to its first step. What it cannot make is refused with the reason: a
    /// setting that is let pass unread plays another day.
    fn begin(&mut self, head: &Head) -> Result<(), String>;

    /// Takes one step, in the order of [`ports::CITY_STEP`]. False where the day ended in it: that step is the walk's last.
    fn step(&mut self, given: &Given) -> bool;

    /// Whether the walk goes on past the end the step just taken came to: a section of the escape that is tried again.
    fn goes_on(&mut self) -> bool {
        false
    }

    /// Says everything about the step just taken, every group of [`crate::GROUPS`] once, and takes the picture after it.
    fn tell(&mut self, book: &mut StepBook);

    /// The lines of the run's log since this was asked last.
    fn log(&mut self) -> Vec<String> {
        Vec::new()
    }

    /// All that was planned and shut anywhere as each walk began and ended, a line each; nothing where the game has no plan.
    fn plans(&self) -> Vec<String> {
        Vec::new()
    }

    /// The run as it is now, as a save written between two days has it.
    fn run_left(&self) -> String {
        String::new()
    }
}

/// What a step is handed. In the last step of a recording, where the day ended before she took hers, it is what the step
/// before was handed: a game whose day ends there too reads none of it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Given {
    /// The keys held in it. They are handed in either way, since the hints and the lessons read them.
    pub keys: HerKeys,
    /// Where she and the camera are put in place of her own step and the camera's; `None` where her keys move her.
    pub her: Option<GivenHer>,
}

/// She and the camera as they were right after her own step and the camera's.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct GivenHer {
    pub place: Vec2,
    pub facing: Vec2,
    pub velocity: Vec2,
    pub run_excess: f64,
    pub stride: f64,
    pub camera: Vec2,
    pub camera_margin: f64,
}

/// Plays `walk` with `game` from its first step to its last, or to the step in which this game's day ends, and writes it
/// to `to`, the steps of `whole` whole. What comes back is how many steps were played.
pub fn play<R: Read, W: Write>(
    walk: &mut WalkReader<R>,
    game: &mut dyn Game,
    moved_by: MovedBy,
    whole: Vec<RangeInclusive<u32>>,
    to: W,
) -> Result<u32, Fault> {
    let head = Head {
        game: "new".to_string(),
        moved_by,
        ..walk.head().clone()
    };
    game.begin(&head)
        .map_err(|why| Fault::new(format!("this game cannot begin the walk: {why}")))?;
    let mut written = WalkWriter::new(to, &head, whole)?;
    let mut step = Step::default();
    let mut played = 0;
    let mut goes_on = true;
    let mut before = None;
    // Read to its end also where the game is done, since only there it says that it is whole.
    while walk.next(&mut step)? {
        // An end with more of the recording behind it: the old game was sent on, and so is this one where it can be.
        goes_on = goes_on || played == step.number() - 1 && game.goes_on();
        if goes_on {
            let given = given_in(&step, moved_by)
                .and_then(|given| match given.or(before) {
                    Some(given) if step.things(GIVEN_NAME) > 0 || is_an_end(&step, &head) => {
                        Ok(given)
                    }
                    _ => Err(says_nothing(&step)),
                })
                .map_err(|fault| fault.of_file(walk.name()))?;
            before = Some(given);
            goes_on = game.step(&given);
            written.step(step.number(), |book| game.tell(book))?;
            played += 1;
        }
    }
    written.end()?;
    Ok(played)
}

/// The step a day or a section of the escape ends in, which she may not have taken.
fn is_an_end(step: &Step, head: &Head) -> bool {
    step.number() == head.steps
        || step
            .thing("day", 0)
            .is_some_and(|day| day[0] == Value::U8(2))
}

fn says_nothing(step: &Step) -> Fault {
    Fault::new(format!(
        "step {} does not say what was given in it, so it cannot be played from; only the last step of a \
         day may be without, and not where it is the first",
        step.number()
    ))
}

/// What the recording says was given in a step, `None` where it was nothing.
fn given_in(step: &Step, moved_by: MovedBy) -> Result<Option<Given>, Fault> {
    if step.kept(GIVEN_NAME) == Kept::Whole && step.things(GIVEN_NAME) == 0 {
        return Ok(None);
    }
    let refused = || says_nothing(step);
    let thing = step.thing(GIVEN_NAME, 0).ok_or_else(refused)?;
    use Value::{F32, F64, U8};
    let [
        F32(keys_x),
        F32(keys_y),
        U8(runs),
        F32(place_x),
        F32(place_y),
        F32(facing_x),
        F32(facing_y),
        F32(velocity_x),
        F32(velocity_y),
        F64(run_excess),
        F64(stride),
        F32(camera_x),
        F32(camera_y),
        F64(camera_margin),
    ] = thing[..]
    else {
        return Err(refused());
    };
    let place = |x: f32, y: f32| Vec2 { x, y };
    Ok(Some(Given {
        keys: HerKeys {
            way: place(keys_x, keys_y),
            runs: runs != 0,
        },
        her: (moved_by == MovedBy::Places).then(|| GivenHer {
            place: place(place_x, place_y),
            facing: place(facing_x, facing_y),
            velocity: place(velocity_x, velocity_y),
            run_excess,
            stride,
            camera: place(camera_x, camera_y),
            camera_margin,
        }),
    }))
}

#[cfg(test)]
mod tests;
