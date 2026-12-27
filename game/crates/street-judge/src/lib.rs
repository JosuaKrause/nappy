//! A verdict on whether an event may stand at a place.
//!
//! The rules of the street, each a value of its own ([`rules`]), are asked in one order by the [`judge`]; the ground each
//! row may stand on ([`row_ground`]) and the plan a row gets at a tile ([`plan_builder`]) stand beside it, and
//! [`StreetRules`] makes all of them in the middle of a dawn.
//!
//! **What the rules read of a plan is read once** ([`reads`]): a day asks thousands of candidates among hundreds of plans
//! that stand still, so the judge knows a plan again by what it is and keeps every reading beside it.

mod bands;
mod front_stops;
mod judge;
mod line_ground;
mod maker;
mod plan_builder;
mod reads;
mod row_ground;
mod rules;
mod walk_ground;
mod window;

#[cfg(test)]
mod drawn;
#[cfg(test)]
mod tests;

pub use maker::StreetRules;
pub use plan_builder::PlanBuilder;
