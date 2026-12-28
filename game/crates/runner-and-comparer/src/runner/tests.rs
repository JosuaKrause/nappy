//! The runner with the toy as its game, over walks that the toy has recorded.

use super::{Given, play};
use crate::groups::GROUPS;
use crate::head::{Head, MovedBy};
use crate::runner::Game;
use crate::step::{Kept, Step};
use crate::toy::{SMALL, Toy, head, keys_at, read, recorded, steps};
use crate::writer::{StepBook, WalkWriter};
use base::Vec2;
use ports::fingerprint::Value::{self, F32, F64, U8};

const STEPS: u32 = 40;

fn played(walk: &[u8], game: &mut dyn Game, by: MovedBy) -> Vec<u8> {
    let mut written = Vec::new();
    let mut walk = read("a walk", walk).expect("a head");
    play(&mut walk, game, by, steps(2, 2), &mut written).expect("it is played");
    written
}

/// The steps' bytes, without the head that names the game and without the sum.
fn steps_of(file: &[u8]) -> &[u8] {
    let long = u32::from_le_bytes(file[8..12].try_into().expect("four")) as usize;
    &file[12 + long..file.len() - 16]
}

#[test]
fn the_same_game_makes_the_same_walk_either_way() {
    let walk = recorded(Toy::new(SMALL), STEPS, steps(2, 2));
    for by in [MovedBy::Keys, MovedBy::Places] {
        let again = played(&walk, &mut Toy::new(SMALL), by);
        assert!(steps_of(&walk) == steps_of(&again), "by {}", by.word());
        let again = read("again", &again).expect("a head");
        let wanted = Head {
            game: "new".to_string(),
            moved_by: by,
            ..head(STEPS)
        };
        assert_eq!(again.head(), &wanted);
    }
}

/// Writes down what it is handed, and says nothing.
#[derive(Default)]
struct Listens {
    begun: Vec<Head>,
    given: Vec<Given>,
    is_over_at: Option<usize>,
    is_tried_again: bool,
    times_asked: u32,
}

impl Game for Listens {
    fn begin(&mut self, head: &Head) -> Result<(), String> {
        self.begun.push(head.clone());
        Ok(())
    }

    fn step(&mut self, given: &Given) -> bool {
        self.given.push(*given);
        self.is_over_at != Some(self.given.len())
    }

    fn goes_on(&mut self) -> bool {
        self.times_asked += 1;
        self.is_tried_again
    }

    fn tell(&mut self, book: &mut StepBook) {
        for group in &GROUPS {
            book.does_not_say(group.name);
        }
    }
}

/// A walk of one step whose `given` is `thing`, or says none.
fn given_as(thing: Option<&[Value]>) -> Vec<u8> {
    let mut to = WalkWriter::new(Vec::new(), &head(1), vec![]).expect("a head");
    let tell = |book: &mut StepBook| {
        for group in &GROUPS {
            match thing {
                Some(thing) if group.name == "given" => {
                    book.begin("given");
                    book.thing(thing);
                }
                _ => book.does_not_say(group.name),
            }
        }
    };
    to.step(1, tell).expect("a list takes all");
    to.end().expect("a list takes all")
}

/// Each number arrives as what it is: were two of them swapped, the toy, which reads her place alone, would not see it.
#[test]
fn the_game_is_handed_what_the_recording_says() {
    let walk = given_as(Some(&[
        F32(1.0),
        F32(2.0),
        U8(1),
        F32(3.0),
        F32(4.0),
        F32(5.0),
        F32(6.0),
        F32(7.0),
        F32(8.0),
        F64(9.0),
        F64(10.0),
        F32(11.0),
        F32(12.0),
        F64(13.0),
    ]));
    let mut game = Listens::default();
    played(&walk, &mut game, MovedBy::Places);
    assert_eq!(game.begun[0].seed, head(1).seed);
    let given = game.given[0];
    assert_eq!(
        (given.keys.way, given.keys.runs),
        (Vec2::new(1.0, 2.0), true)
    );
    let her = given.her.expect("her place is given");
    assert_eq!(her.place, Vec2::new(3.0, 4.0));
    assert_eq!(her.facing, Vec2::new(5.0, 6.0));
    assert_eq!(her.velocity, Vec2::new(7.0, 8.0));
    assert_eq!((her.run_excess, her.stride), (9.0, 10.0));
    assert_eq!(
        (her.camera, her.camera_margin),
        (Vec2::new(11.0, 12.0), 13.0)
    );
    let mut game = Listens::default();
    played(&walk, &mut game, MovedBy::Keys);
    assert_eq!(game.given[0].keys, given.keys);
    assert_eq!(game.given[0].her, None);
}

#[test]
fn every_step_has_its_own_keys() {
    let walk = recorded(Toy::new(SMALL), STEPS, vec![]);
    let mut game = Listens::default();
    played(&walk, &mut game, MovedBy::Keys);
    let handed: Vec<_> = game.given.iter().map(|given| given.keys).collect();
    let wanted: Vec<_> = (1..=STEPS).map(keys_at).collect();
    assert_eq!(handed, wanted);
}

#[test]
fn the_walk_ends_with_the_games_day_and_the_steps_asked_for_are_whole() {
    let walk = recorded(Toy::new(SMALL), STEPS, vec![]);
    let mut game = Listens {
        is_over_at: Some(7),
        ..Listens::default()
    };
    played(&walk, &mut game, MovedBy::Keys);
    assert_eq!(game.given.len(), 7, "nothing is played after the day");
    let short = played(&walk, &mut Toy::new(SMALL).ends_at(7), MovedBy::Keys);
    let mut short = read("short", &short).expect("a head");
    let mut step = Step::default();
    while short.next(&mut step).expect("it is sound") {
        assert_eq!(step.kept("walkers") == Kept::Whole, step.number() == 2);
    }
    assert_eq!(short.steps(), 7, "the step in which it ended is there");
}

/// A section that is lost has more of the recording behind it. A game that has nothing to go on with is asked once.
#[test]
fn a_walk_goes_on_past_an_end_where_the_game_does() {
    let walk = recorded(Toy::new(SMALL), STEPS, vec![]);
    for (is_tried_again, steps) in [(true, STEPS as usize), (false, 7)] {
        let mut game = Listens {
            is_over_at: Some(7),
            is_tried_again,
            ..Listens::default()
        };
        played(&walk, &mut game, MovedBy::Keys);
        assert_eq!((game.given.len(), game.times_asked), (steps, 1));
    }
}

/// The step an earlier end came in may be one she never took, as the walk's last is.
#[test]
fn an_end_within_the_walk_may_say_nothing_of_what_was_given() {
    let toy = Toy::new(SMALL).changed_by(move |step, said| {
        if step == 7 {
            said.of("given").clear();
            said.of("day")[0][0] = U8(2);
        }
    });
    let walk = recorded(toy, STEPS, vec![]);
    let mut game = Listens::default();
    played(&walk, &mut game, MovedBy::Places);
    assert_eq!(game.given.len(), STEPS as usize);
    assert_eq!(game.given[5], game.given[6]);
}

fn refused(walk: &[u8], game: &mut dyn Game) -> (String, Vec<u8>) {
    let mut written = Vec::new();
    let mut walk = read("a walk", walk).expect("a head");
    let why = play(&mut walk, game, MovedBy::Places, vec![], &mut written)
        .expect_err("it is refused")
        .to_string();
    (why, written)
}

#[test]
fn a_walk_that_does_not_say_what_was_given_is_not_played() {
    let (why, _) = refused(&given_as(None), &mut Listens::default());
    assert!(
        why.starts_with("a walk: step 1 does not say what was given"),
        "{why}"
    );
}

/// Played from a walk that was cut, a file has no end either, so that nobody takes it for a day.
#[test]
fn from_a_walk_that_was_cut_comes_no_whole_file() {
    let walk = recorded(Toy::new(SMALL), STEPS, vec![]);
    let cut = &walk[..walk.len() - 100];
    for ends_at in [3, STEPS + 1] {
        let (why, written) = refused(cut, &mut Toy::new(SMALL).ends_at(ends_at));
        assert!(why.starts_with("a walk: cut short"), "{why}");
        let mut half = read("half", &written).expect("a head");
        let mut step = Step::default();
        let end = loop {
            match half.next(&mut step) {
                Ok(true) => {}
                end => break end,
            }
        };
        assert!(end.is_err(), "it is not whole");
    }
}

#[test]
fn what_a_game_cannot_begin_is_refused_before_anything_is_written() {
    let other = Head {
        settings: "--force pelican 6".to_string(),
        ..head(1)
    };
    let mut to = WalkWriter::new(Vec::new(), &other, vec![]).expect("a head");
    let tell = |book: &mut StepBook| Listens::default().tell(book);
    to.step(1, tell).expect("a list takes all");
    let walk = to.end().expect("a list takes all");
    let (why, written) = refused(&walk, &mut Toy::new(SMALL));
    assert!(why.contains("it does not know --force pelican 6"), "{why}");
    assert!(written.is_empty());
}

/// The day ended in the resistance's step or by its clock, so she never took hers: the game is handed what it was in the
/// step before, and what it says of that step is written.
#[test]
fn a_last_step_in_which_nothing_was_given_is_played() {
    let walk = recorded(
        Toy::new(SMALL).ends_before_her_at(STEPS),
        STEPS,
        steps(2, 2),
    );
    let mut game = Listens::default();
    played(&walk, &mut game, MovedBy::Places);
    assert_eq!(game.given.len(), STEPS as usize);
    assert_eq!(game.given[38], game.given[39]);
    assert_ne!(game.given[37], game.given[38]);
    let again = played(
        &walk,
        &mut Toy::new(SMALL).ends_before_her_at(STEPS),
        MovedBy::Places,
    );
    assert!(steps_of(&walk) == steps_of(&again));
}

#[test]
fn a_step_in_which_nothing_was_given_is_refused_before_the_walks_last() {
    let nothing_in = |at: u32, all: u32| {
        let toy = Toy::new(SMALL).changed_by(move |step, said| {
            if step == at {
                said.of("given").clear();
            }
        });
        recorded(toy, all, vec![])
    };
    for (walk, step) in [
        (nothing_in(7, 9), 7),
        (nothing_in(8, 9), 8),
        (nothing_in(1, 1), 1),
    ] {
        let (why, _) = refused(&walk, &mut Listens::default());
        assert!(
            why.starts_with(&format!("a walk: step {step} does not say what was given")),
            "{why}"
        );
    }
}
