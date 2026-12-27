//! The day's plan: what stands in the city as she steps out, made at dawn in phases that run one after another
//! ([`plan_the_dawn`], or a piece at a time by [`Dawning`]), and what they and those who place something later ask with
//! them: the masts' sites ([`mast_sites_of`]), a view's bag of marbles ([`Bags`]), the pieces a roadblock is laid out of
//! ([`pieces_of_a_roadblock`]), a roadblock across a section and a scene's row at its tile, and whether she can be sent
//! to a place ([`WayConfirmation`]).
//!
//! **What stands elsewhere.** The calm areas and the day's events are `facts`' ([`facts::CalmAreas`],
//! [`facts::DayEvents`]), and so is how far a mark reaches; the roads to a burning front and what a rule under way
//! answers are the street judge's.

mod ambient;
mod draw;
mod given;
#[cfg(test)]
mod hand;
mod kept_clean;
mod made;
mod mast_sites;
mod masts;
mod order;
mod owed;
mod roadblock_pieces;
mod roadblocks;
mod scars;
mod scripted;
mod sited;
mod spoilers;
mod tutorial;
mod view_bag;
mod way_confirmation;

pub use given::{Given, Standing};
pub use made::{Made, Note, PartsOfADay};
pub use mast_sites::mast_sites_of;
pub use masts::SILENCED_MAST;
pub use order::{Dawn, Dawning, plan_the_dawn};
pub use roadblock_pieces::{Laid, pieces_of_a_roadblock};
pub use sited::{RecipeRow, across_the_section, recipe_placement, street_ground};
pub use view_bag::Bags;
pub use way_confirmation::WayConfirmation;
