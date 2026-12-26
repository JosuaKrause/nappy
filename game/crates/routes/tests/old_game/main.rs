//! The day's routes and the lesson walks beside the old game's, to the last node: cities the old game made, the ground of
//! each day as it had it, and the trees and walks it found there.
//!
//! `dawns.rs` holds it to the whole dawns of `game/recordings/dawn/record.sh`, in the folder `OLD_GAME_DAWNS` names, which
//! stands outside the repository, so it runs only when it is asked for:
//!
//! ```sh
//! OLD_GAME_DAWNS=FOLDER cargo test --release -p routes --test old_game -- --ignored
//! ```

mod dawns;
mod files;
mod written;
