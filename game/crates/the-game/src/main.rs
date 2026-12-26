//! The page of the new game: the browser calls this, and the shell takes it from there.

use the_game::{FILES, Page};

fn main() {
    shell::run(&FILES, |_| painter::setup(), Page::setup);
}
