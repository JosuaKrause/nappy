//! Places, shapes, the street lattice, random draws, hash, sort, the float helpers, the angles, and the game's numbers.
//!
//! The lowest contract: it names no other crate of the game, and every other one may name it. Nothing here moves by
//! itself, keeps the time, or knows what an event is.
//!
//! **Numbers.** What a script holds in an `int` is `i64` here and what it holds in a `float` is `f64`; the parts of a
//! [`Vec2`] are `f32` and those of a [`Cell`] `i32`, as in Godot. That is what makes the new game's sums the old
//! game's to the bit, so no head narrows one.
//!
//! The types stand at the root of the crate (`base::Vec2`, `base::TileType`), the numbers and the plain functions in
//! their modules (`base::tuning::WALK_SPEED`, `base::floats::maxf`).
//!
//! **"The engine"** in a doc is Godot 4.7-stable, and a body is laid beside its source: `core/math/math_funcs.h`,
//! `vector2.cpp`, `rect2.h`, `geometry_2d.h` and `random_pcg.h`, `core/templates/sort_array.h` and `hashfuncs.h`,
//! `core/string/ustring.cpp`, `core/io/json.cpp`.
//!
//! **What the docs name.** A class that no crate has yet is the old game's under `src/`, and a `tests/*.gd` is the old
//! suite that holds the sentence, until its rule is carried over.

// Heads whose bodies are still to be written neither read their fields nor their arguments. The two expectations fail
// the build once the last body stands, and then go.
#![expect(
    dead_code,
    unused_variables,
    reason = "the bodies are still to be written"
)]

pub mod angles;
mod build_info;
mod city_exit;
pub mod city_sizes;
mod color;
pub mod compass;
pub mod crowd_numbers;
mod disc;
mod drawn_step;
pub mod eight_direction;
pub mod field;
pub mod floats;
mod frame_timing;
pub mod front_grid;
mod front_places;
pub mod frontage;
mod game_enums;
pub mod ground_rule;
pub mod ground_shape;
pub mod hash;
mod her_ground;
pub mod her_numbers;
mod json;
pub mod marble_bag;
pub mod offscreen;
mod ordered_map;
pub mod palette;
pub mod polygons;
pub mod pursuit;
mod random;
mod rect;
mod rect_buckets;
pub mod rolling_wheels;
pub mod run_trace;
pub mod scenery_regions;
pub mod screen;
pub mod seeded_order;
mod shut_lanes;
pub mod sixteen_direction;
pub mod sort;
mod street_id;
mod street_lane;
mod street_lattice;
pub mod street_section;
mod street_side;
mod stride;
#[cfg(test)]
mod test_lattices;
mod tile_axis;
mod tile_grid;
pub mod tuning;
mod unshortened_ground;
mod vec2;
pub mod vehicle_footprint;
mod vehicle_there;
pub mod vehicle_touch;
pub mod wheel_bob;
pub mod whole;
pub mod words;
pub mod work_budgets;

pub use build_info::BuildInfo;
pub use city_exit::CityExit;
pub use city_sizes::{CitySizes, StreetSizes};
pub use color::Color;
pub use disc::Disc;
pub use drawn_step::DrawnStep;
pub use frame_timing::{Bucket, DrawKind, FrameTiming, NoFrameTiming};
pub use front_grid::FrontGrid;
pub use front_places::FrontPlaces;
pub use game_enums::*;
pub use ground_rule::GroundRule;
pub use ground_shape::GroundShape;
pub use her_ground::HerGround;
pub use json::{Json, JsonFault};
pub use marble_bag::MarbleBag;
pub use ordered_map::{OrderedMap, OrderedSet};
pub use random::Random;
pub use rect::{CellRect, Edge, Rect};
pub use rect_buckets::RectBuckets;
pub use run_trace::RunTrace;
pub use shut_lanes::ShutLanes;
pub use street_id::{SideId, StreetId};
pub use street_lane::StreetLane;
pub use street_lattice::StreetLattice;
pub use street_section::StreetSection;
pub use street_side::StreetSide;
pub use stride::Stride;
pub use tile_axis::TileAxis;
pub use tile_grid::TileGrid;
pub use unshortened_ground::UnshortenedGround;
pub use vec2::{Cell, Vec2};
pub use vehicle_footprint::VehicleFootprint;
pub use vehicle_there::VehicleThere;
pub use vehicle_touch::{Touched, VehicleTouch};
