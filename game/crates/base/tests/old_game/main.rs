//! `base` beside the old game's own answers, to the bit.
//!
//! `answers/` holds what the old game said to a small set of inputs; `game/recordings/base/ask.sh` asks it again, and as
//! often as is wanted. With `OLD_GAME_ANSWERS` set to a folder of such files the same questions are held to those.
//!
//! What goes through an angle is asked only of a build with the feature `old-game-angles`, on the machine the answers
//! were made on: the last digit of a sine is that machine's own ([`base::angles`]).

mod asking;
mod bodies;
mod cuts;
mod grounds;
mod numbers;

use asking::Asking;

#[test]
fn the_engines_own_answers() {
    let mut asking = Asking::of("numbers");
    numbers::ask_all(&mut asking);
    asking.finish();
}

#[test]
fn the_streets_and_the_shapes_on_them() {
    let mut asking = Asking::of("grounds");
    grounds::ask_all(&mut asking);
    asking.finish();
}

#[test]
fn the_vehicles_her_ground_and_the_numbers_derived() {
    let mut asking = Asking::of("bodies");
    bodies::ask_all(&mut asking);
    asking.finish();
}

#[test]
fn outlines_cut_and_joined() {
    let mut asking = Asking::of("cuts");
    cuts::ask_all(&mut asking);
    asking.finish();
}

#[test]
fn the_outlines_the_old_game_cuts_in_its_cities() {
    cuts::the_cuts_of_cities(&asking::told("cities.cuts"));
}
