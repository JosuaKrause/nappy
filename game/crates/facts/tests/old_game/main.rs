//! `facts` beside the old game's own answers, to the bit. One file here for each thing the old game was asked about; what
//! asked it is in `game/recordings/facts/`, whose README names each of them, and the answers are in `answers/`. The
//! results of whole dawns, which `game/recordings/dawn/` writes, are in `dawns/`.
//!
//! They stand in one test program since they read the same cities and the same kinds of files.

mod a_whole_dawn;
mod asking;
mod blocks;
mod dawns;
mod days;
mod files;
mod places;
mod plans;
mod routes;
mod run;
mod streets;
mod the_city;
mod the_scenes;
