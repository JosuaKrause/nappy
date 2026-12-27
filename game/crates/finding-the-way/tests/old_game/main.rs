//! `finding-the-way` beside the old game, question by question, on city days of its runs and on ways and grounds that
//! are drawn. `game/recordings/finding-the-way/ask.sh` asks the old game and says how these are held to a larger set.

mod asking;
mod city;
mod drawn;
mod ground;

use asking::Asking;

#[test]
fn the_new_game_gives_the_old_answers() {
    let mut asking = Asking::of("ways");
    for day in ground::days() {
        city::ask_of_a_day(&mut asking, day);
    }
    drawn::ask_of_no_ground(&mut asking);
    asking.finish();
}
