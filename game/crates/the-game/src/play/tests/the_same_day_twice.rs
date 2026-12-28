//! **A day is a function of its seed and of what she does**: how many pictures are drawn between its steps is no input
//! of it. Carries over `tests/test_repeatable_day.gd`.
//!
//! The walk goes on until the director has sent something at her, and past it: the send is what is asked about where her
//! camera shows, so a walk that meets none compares only what stood there anyway.

use super::*;

/// The steps walked past the first send, and the most walked while waiting for it: longer than the director's longest
/// wait between two sends.
const PAST_THE_SEND: usize = 90;
const AT_MOST: usize = 900;

/// Where she, every event and everybody of the crowd are.
fn stands(play: &Play) -> String {
    let living = play.events().living();
    let events: Vec<_> = living
        .ids()
        .iter()
        .filter_map(|id| living.now(*id).map(|now| (*id, now.place)))
        .collect();
    let crowd = play.people().crowd().seen();
    let crowd: Vec<_> = crowd.iter().map(|body| (body.id, body.place)).collect();
    format!("{:?} {events:?} {crowd:?}", play.day().her().now().place)
}

/// Whether a line of the log tells of something the director has sent at her: the other lines of its kind tell of what it
/// could not send, or of what it laid on her way.
fn tells_of_a_send(line: &str) -> bool {
    let comes = ["px in front of her at", "down the road at her"];
    line.contains(" ahead ") && comes.iter().any(|words| line.contains(words))
}

struct Walked {
    /// What stands after each step.
    stands: Vec<String>,
    /// What the director sent, each with its step.
    sends: Vec<(usize, String)>,
}

/// Day 8 walked by the same keys, with `pictures` drawn before the step of each number, for as long as `goes_on` says of
/// the steps walked and the first send. She turns back every 300 steps, so that no wall ever stops her: nothing is sent
/// to one who stands.
fn walked(
    pictures: impl Fn(usize) -> u32,
    goes_on: impl Fn(usize, Option<usize>) -> bool,
) -> Walked {
    let mut play = play("day=8&invincible");
    let (mut seen, mut sends) = (Vec::new(), Vec::<(usize, String)>::new());
    let mut step = 0;
    while goes_on(step, sends.first().map(|(at, _)| *at)) {
        for picture in 0..pictures(step) {
            play.draw(f64::from(picture + 1) / 3.0);
            play.work_ahead();
        }
        let way = match step {
            0..40 => Vec2::DOWN,
            _ if (step - 40) / 300 % 2 == 0 => Vec2::RIGHT,
            _ => Vec2::LEFT,
        };
        play.step(STEP, HerKeys { way, runs: false });
        let lines = play.take_lines().into_iter();
        sends.extend(
            lines
                .filter(|line| tells_of_a_send(line))
                .map(|line| (step, line)),
        );
        seen.push(stands(&play));
        step += 1;
    }
    Walked {
        stands: seen,
        sends,
    }
}

#[test]
fn a_day_walked_alike_stands_everything_alike_however_many_pictures_are_drawn() {
    let every_step = walked(
        |_| 1,
        |step, sent| step < AT_MOST && sent.is_none_or(|at| step <= at + PAST_THE_SEND),
    );
    let steps = every_step.stands.len();
    assert!(
        !every_step.sends.is_empty(),
        "the director sent nothing in {steps} steps, so this walk holds nothing of what it sends"
    );
    let uneven = walked(
        |step| if step % 3 == 0 { 2 } else { 0 },
        |step, _| step < steps,
    );
    assert!(
        !uneven.sends.is_empty(),
        "the director sent nothing with the pictures drawn unevenly"
    );
    assert_eq!(uneven.sends, every_step.sends, "what was sent, and when");
    let apart = every_step
        .stands
        .iter()
        .zip(&uneven.stands)
        .position(|(a, b)| a != b);
    assert_eq!(apart, None, "the step they part at");
}
