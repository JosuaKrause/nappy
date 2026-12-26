//! The rows of the catalogue, one function each, in the order the old catalogue lists them.
//!
//! **A row is written as a draft and then built**: a statement for each thing it has, in the terms of the part that owns
//! it, and nothing for what it has none of, which keeps that part's default. Three stand here whole, one of each kind,
//! as the pattern for the rest: a thing that is part of the map, a pursuer that ends the day, and a body that is put
//! down on a given day and leaves a scar.
//!
//! Replaces the functions of `src/events/data/event_catalogue.gd` that build a row (`_playground()` and its siblings).

use std::rc::Rc;

use base::{GroundShape, StreetLattice, TileType, tuning};

use crate::event_def::{AmbientSource, Look, SpawnMode};
use crate::look_spec::WarningPicture;
use crate::placement_ground::Kind as Ground;
use crate::{
    Aftermath, BodySpec, ChargerTiming, EventDef, EventDraft, FieldSpec, LethalSpec, LookSpec,
    NoticeSpec, PursuitSpec, ThoughtSpec, WarningSpec,
};

/// What every row is written with: the streets its widths are measured on, and how long a charger warns.
#[derive(Clone, Copy)]
pub(crate) struct Writing<'a> {
    pub(crate) lattice: &'a Rc<StreetLattice>,
    pub(crate) chargers: &'a ChargerTiming,
}

impl Writing<'_> {
    fn row(&self, id: &'static str) -> EventDraft {
        EventDraft::new(id, self.lattice)
    }
}

/// The children at a playground: heard, and never in her way.
pub(crate) fn playground(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("playground");
    row.ambient(AmbientSource::Playground);
    row.look = LookSpec::none();
    row.body = BodySpec::none().unmet().parked();
    row.field = FieldSpec::of(0.0, 40.0, 150.0).pulsing_every(9.0);
    row.warning = WarningSpec::lasting(0.0);
    // Thought: none. A playground is harmless, and no thought says that a thing is.
    row.thought = ThoughtSpec::none();
    row.build()
}

/// The dog of day 3 that comes at her and can only be run from. On that day it is sent ahead of her; afterwards it
/// stands on the map and notices her when she comes near.
pub(crate) fn charging_dog(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("charging_dog");
    row.look = LookSpec::of(Look::ChargingDog).warning_as(WarningPicture::DogAlert);
    row.body = BodySpec::footprint(GroundShape::point(13.0))
        .walked_through()
        .going_on();
    row.first_day = tuning::RUN_TAUGHT_DAY;
    row.ground(&[TileType::Sidewalk, TileType::Square]);
    row.sited(SpawnMode::AheadOfPlayer);
    row.switching_after(
        tuning::RUN_TAUGHT_DAY,
        SpawnMode::Map,
        Some(NoticeSpec::at(writing.chargers.notice(130.0))),
    );
    row.field = FieldSpec::of(12.0, 26.0, writing.chargers.field_reach(150.0, 130.0));
    row.duration = tuning::PURSUIT_TIME;
    row.warning = WarningSpec::lasting(4.5).badged_for(0.5);
    row.pursuit = Some(
        PursuitSpec::at(tuning::PURSUER_SPEED)
            .warning_for(writing.chargers.warning())
            .standing(),
    );
    row.departs_at = 110.0;
    row.lethal = LethalSpec::at_its_core();
    row.drawn(1.4, 3);
    row.weighed_on(Ground::Street, 0.22);
    row.weighed_on(Ground::Junction, 0.29);
    row.weighed_on(Ground::Open, 0.0015);
    // Thought: none. The dog has a warning of its own.
    row.thought = ThoughtSpec::none();
    row.build()
}

/// A barricade across a street, put up on a day the run settles, and burnt ground on the days after.
pub(crate) fn barricade(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("barricade");
    row.scripted_on(0, 4);
    row.look = LookSpec::of(Look::Barricade);
    row.body = BodySpec::solid(GroundShape::band(62.0))
        .walked_round()
        .parked()
        .as_a_spread();
    row.field = FieldSpec::of(0.0, 40.0, 120.0);
    row.warning = WarningSpec::lasting(0.9);
    row.aftermath = Aftermath::none().scarring("barricade");
    // Thought: none. A barricade is neither to avoid nor to point at.
    row.thought = ThoughtSpec::none();
    row.build()
}
