//! The event row and its parts, the catalogue, the day's spec, the texts, the run's settings, the city's kinds and sizes.
//!
//! What the game is made of, as data: nothing here moves, asks the map, or is drawn. A row, once built, is never written
//! to, and whoever holds one holds an `Rc` of it, read and never changed.
//!
//! **Every module is open**, since the kinds and the numbers of each are read by name (`rows::event_def::Look`,
//! `rows::city_kit::Door`); the types a part names most stand at the root of the crate (`rows::EventDef`).
//!
//! **What the docs name.** A class that no crate has yet is the old game's under `src/`, and a `tests/*.gd` is the old
//! suite that holds the sentence, until its rule is carried over.
//!
//! **Text.** A question takes `&str`, since what is asked may come out of a save. What only hands a constant of a row back
//! (its id, its scar's, the word its losses are counted under) answers `&'static str`. A name that is put together, a
//! picture's with its number, is a `String`: in the field, where it is made and in the answer.

// Heads whose bodies are still to be written neither read their fields nor their arguments. The two expectations fail
// the build once the last body stands, and then go.
#![expect(
    dead_code,
    unused_variables,
    reason = "the bodies are still to be written"
)]

pub mod aftermath;
pub mod barrier_kit;
pub mod body_piece;
pub mod body_spec;
pub mod car_crash;
mod catalogue_rows;
pub mod charger_timing;
pub mod city_edge_sizes;
pub mod city_kit;
pub mod controls_mode;
pub mod cooling_machines;
pub mod crane_load;
pub mod day_spec;
pub mod day_switch;
pub mod dev_flags;
pub mod distant_flash;
pub mod event_boxes;
pub mod event_catalogue;
pub mod event_def;
pub mod event_draft;
pub mod event_pictures;
mod event_refusal;
pub mod event_rules;
pub mod event_scenery_parts;
pub mod field_spec;
pub mod fixture;
pub mod fixture_kinds;
pub mod flock_spec;
pub mod ground_kit;
pub mod ground_tiles;
pub mod hold_spec;
pub mod hunt_spec;
pub mod kit_fire;
pub mod lethal_spec;
pub mod look_boxes;
pub mod look_spec;
pub mod notice_spec;
pub mod on_her_way;
pub mod park_bin;
pub mod park_person_clock;
pub mod park_seat;
pub mod park_things;
pub mod passer_by;
pub mod picture_names;
pub mod picture_sizes;
pub mod place_person;
pub mod placement_density;
pub mod placement_ground;
pub mod poster_art;
pub mod pursuit_spec;
pub mod resistance_steps;
pub mod room_moves;
pub mod route_spec;
pub mod run_config;
pub mod seen_case;
pub mod sent_ahead;
pub mod sidewalk_filling;
pub mod sidewalk_people;
pub mod sidewalk_stance;
pub mod site_crew;
pub mod street_filling;
pub mod street_loop;
pub mod take_spec;
#[cfg(test)]
mod test_art;
pub mod texts;
pub mod thought_spec;
pub mod trash_kit;
pub mod tree_pictures;
pub mod tutorial_lessons;
pub mod vehicle_kit;
pub mod vehicle_spec;
pub mod warning_spec;
pub mod window_rooms;

pub use aftermath::Aftermath;
pub use body_piece::BodyPiece;
pub use body_spec::BodySpec;
pub use charger_timing::ChargerTiming;
pub use city_kit::GraffitiSign;
pub use day_spec::DaySpec;
pub use day_switch::DaySwitch;
pub use dev_flags::DevFlags;
pub use event_catalogue::EventCatalogue;
pub use event_def::EventDef;
pub use event_draft::EventDraft;
pub use field_spec::FieldSpec;
pub use fixture::Fixture;
pub use flock_spec::FlockSpec;
pub use hold_spec::HoldSpec;
pub use hunt_spec::HuntSpec;
pub use lethal_spec::LethalSpec;
pub use look_spec::LookSpec;
pub use notice_spec::NoticeSpec;
pub use on_her_way::OnHerWay;
pub use passer_by::PasserBy;
pub use picture_sizes::PictureSizes;
pub use place_person::PlacePerson;
pub use placement_density::PlacementView;
pub use pursuit_spec::PursuitSpec;
pub use route_spec::RouteSpec;
pub use run_config::RunConfig;
pub use sent_ahead::SentAhead;
pub use sidewalk_filling::SidewalkFilling;
pub use sidewalk_stance::SidewalkStance;
pub use street_loop::StreetLoop;
pub use take_spec::TakeSpec;
pub use thought_spec::ThoughtSpec;
pub use vehicle_kit::VehicleKit;
pub use vehicle_spec::VehicleSpec;
pub use warning_spec::WarningSpec;
