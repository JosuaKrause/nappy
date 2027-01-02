//! The event rows and their pictures beside the old game's own answers, to the last digit.
//!
//! `answers/` holds what the old game said; `game/recordings/rows/ask.sh` asks it again. The rows are asked in one test
//! since every row made out of another is written down by what it answers otherwise than the row it is made of.
//!
//! One question goes through a power whose last digit is the machine's own, the wait between two far flashes: it is held
//! to the last digit in a build with the features `old-game-angles` and `base/old-game-angles`, on the machine the old
//! game answered on ([`base::angles`]), and to 1e-12 everywhere else.

mod pictures;
mod rows;
mod said;

use ::rows::PictureSizes;
use base::{CitySizes, Json, StreetLattice};
use said::Tables;
use std::rc::Rc;

fn sizes() -> PictureSizes {
    let file =
        Json::parse(include_str!("../../data/picture_sizes.json")).expect("the data file is JSON");
    PictureSizes::read(&file).expect("the data file is the table of the pictures' sizes")
}

/// What this game says otherwise than the old one on purpose. The guard of a checkpoint's hut has a pace to walk back at
/// once he has given up; in the old game he was gone where he stood.
const CHANGED: [&str; 2] = [
    "# the rows / row.departure_speed / door_guard",
    "# the rows / row.departure_speed / made:door_guard",
];

#[test]
fn every_row_answers_as_in_the_old_game() {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let mut tables = Tables::default();
    rows::ask_all(&mut tables, &sizes(), &lattice);
    tables.hold_to(include_str!("answers/event_rows.tsv"), &[], &CHANGED);
}

#[test]
fn every_picture_is_asked_by_the_old_name_and_size() {
    let mut tables = Tables::default();
    pictures::ask_all(&mut tables, &sizes());
    let near: &[&str] = if cfg!(feature = "old-game-angles") {
        &[]
    } else {
        &["distant_flash_wait("]
    };
    tables.hold_to(include_str!("answers/event_pictures.tsv"), near, &[]);
}
