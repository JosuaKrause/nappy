//! The rows of the catalogue, one function each, in the order the old catalogue lists them.
//!
//! **A row is written as a draft and then built**: a statement for each thing it has, in the terms of the part that owns
//! it, and nothing for what it has none of, which keeps that part's default. Three stand here whole, one of each kind,
//! as the pattern for the rest: a thing that is part of the map, a pursuer that ends the day, and a body that is put
//! down on a given day and leaves a scar.
//!
//! Replaces the functions of `src/events/data/event_catalogue.gd` that build a row (`_playground()` and its siblings).

use std::rc::Rc;

use base::VehicleFootprint;

use crate::body_spec::Span;
use crate::car_crash;
use crate::event_catalogue::*;
use crate::event_def::{Pavement, Role};
use crate::pursuit_spec::Start;
use crate::wall_fall::{self, Wall};
use crate::{FlockSpec, HoldSpec, HuntSpec, RouteSpec, SentAhead, TakeSpec, VehicleSpec};

use base::{GroundShape, StreetLattice, TileType, tuning};

use crate::event_def::{AmbientSource, Look, SpawnMode};
use crate::look_spec::WarningPicture;
use crate::placement_ground::Kind as Ground;
use crate::{
    Aftermath, BodySpec, ChargerTiming, EventDef, EventDraft, FieldSpec, LethalSpec, LookSpec,
    NoticeSpec, Pictogram, PursuitSpec, ThingSign, ThoughtSpec, WarningSpec,
};

/// What every row is written with: the streets its widths are measured on, and how long a charger warns.
#[derive(Clone, Copy)]
pub(crate) struct Writing<'a> {
    pub(crate) lattice: &'a Rc<StreetLattice>,
    pub(crate) chargers: &'a ChargerTiming,
    /// Built once and before the others: what an explosion leaves is the very row `by_id()` answers.
    pub(crate) lane_crater: &'a Rc<EventDef>,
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
    row.look = LookSpec::of(Look::ChargingDog)
        .warning_as(WarningPicture::DogAlert)
        .announced_as(Pictogram::Dog);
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

pub(crate) fn neighbor(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("neighbor");
    row.scripted_on(0, 1);
    row.look = LookSpec::of(Look::Neighbor);
    row.body = BodySpec::footprint(GroundShape::point(9.0))
        .walked_through()
        .going_on()
        .walked_into();
    row.ground(&[TileType::Sidewalk]);
    row.field = FieldSpec::of(0.0, 20.0, 40.0);
    row.warning = WarningSpec::lasting(0.5);
    row.route = RouteSpec::at(NEIGHBOR_WALK_SPEED, crate::route_spec::Kind::None);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn squirrels(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("squirrels");
    row.ambient(AmbientSource::ParkLawn);
    row.last_day = 11;
    row.look = LookSpec::of(Look::Squirrels).casting_no_shadow();
    row.body = BodySpec::footprint(GroundShape::point(3.0))
        .walked_through()
        .going_on();
    row.field = FieldSpec::of(0.0, 12.0, 60.0);
    row.flock = FlockSpec::of(3, 36.0).on_the_ground();
    row.notice = Some(NoticeSpec::at(SQUIRRELS_NOTICE_SECONDS * tuning::WALK_SPEED).quietly());
    row.warning = WarningSpec::lasting(0.45).unannounced();
    row.duration = 0.2;
    row.departs_at = tuning::RUN_SPEED + 2.0;
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn cat_dash(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("cat_dash");
    row.look = LookSpec::of(Look::Cat);
    row.body = BodySpec::footprint(GroundShape::point(7.0))
        .walked_through()
        .going_on();
    row.ground(&[TileType::Road, TileType::Crossing]);
    row.sited(SpawnMode::AheadOfPlayer);
    row.warning = WarningSpec::lasting(2.81).holding_still().unannounced();
    row.field = FieldSpec::of(17.0, 30.0, 120.0);
    row.duration = 2.0 * writing.lattice.widest_street_px() / 240.0 + 0.2;
    row.route = RouteSpec::at(240.0, crate::route_spec::Kind::None);
    row.drawn(2.5, 8);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn alley_mouse(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("alley_mouse");
    row.warning = WarningSpec::lasting(MOUSE_HOLDS_FOR_GROUND / tuning::WALK_SPEED)
        .holding_still()
        .unannounced();
    row.look = LookSpec::of(Look::Mouse);
    row.body = BodySpec::footprint(GroundShape::point(4.0))
        .walked_through()
        .going_on();
    row.ground(&[TileType::Alley]);
    row.field = FieldSpec::of(21.0, 15.0, 60.0);
    row.duration = 1.0;
    row.route = RouteSpec::at(200.0, crate::route_spec::Kind::AcrossItsAlley);
    row.notice = Some(NoticeSpec::at(150.0));
    row.drawn(1.5, 4);
    row.drawn_to_sack_piles = true;
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn homeless_yeller(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("homeless_yeller");
    row.look = LookSpec::of(Look::Yeller);
    row.body = BodySpec::footprint(GroundShape::point(9.0))
        .walked_through()
        .going_on()
        .walked_into();
    row.ground(&[TileType::Sidewalk, TileType::Square]);
    row.field = FieldSpec::of(20.0, 45.0, 210.0).pulsing_every(5.0);
    row.warning = WarningSpec::lasting(2.6);
    row.route = RouteSpec::at(30.0, crate::route_spec::Kind::AlongStreet)
        .up_to_a_side_of(writing.lattice.block_size())
        .pacing();
    row.departs_at = 60.0;
    row.drawn(2.0, 18);
    row.weighed_on(Ground::Open, 0.0042);
    row.thought = ThoughtSpec::to_avoid()
        .crossed_for()
        .called("yeller")
        .shown_by(ThingSign::Shouting);
    row.build()
}

pub(crate) fn dog_walker(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("dog_walker");
    row.look = LookSpec::of(Look::DogWalker);
    row.body = BodySpec::footprint(GroundShape::point(8.0))
        .walked_through()
        .going_on()
        .walked_into();
    row.ground(&[TileType::Sidewalk]);
    row.field = FieldSpec::of(33.0, 26.0, 105.0).pulsing_every(3.5);
    row.warning = WarningSpec::lasting(1.4);
    row.route = RouteSpec::at(32.0, crate::route_spec::Kind::AlongStreet).up_to_tiles(30);
    row.sent_ahead(&SentAhead::at_once());
    row.drawn(4.5, 26);
    row.thought = ThoughtSpec::to_avoid()
        .crossed_for()
        .called("dog")
        .shown_by(ThingSign::Dog);
    row.build()
}

pub(crate) fn cafe_tables(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("cafe_tables");
    row.look = LookSpec::of(Look::Cafe);
    row.body = filling_its_sidewalk(writing, "restaurant");
    row.ground(&[TileType::Sidewalk]);
    row.field = FieldSpec::of(12.0, 38.0, 64.0).pulsing_every(6.0);
    row.warning = WarningSpec::lasting(1.6);
    row.drawn(4.0, 24);
    row.weighed_on(Ground::Junction, 0.0);
    row.thought = ThoughtSpec::to_avoid()
        .crossed_for()
        .called("cafe")
        .shown_by(ThingSign::Restaurant);
    row.build()
}

pub(crate) fn delivery_van(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("delivery_van");
    row.look = LookSpec::of(Look::DeliveryVan).in_variants(3);
    row.body = BodySpec::vehicle(&["delivery_van", "boxy_truck", "mail_truck"])
        .walked_round()
        .parked()
        .parked_along_its_street();
    row.ground(&[TileType::Sidewalk]);
    row.pavement_side = Pavement::Parked;
    row.field = FieldSpec::of(0.0, 40.0, 150.0);
    row.warning = WarningSpec::lasting(1.3);
    row.drawn(2.0, 18);
    row.weighed_on(Ground::Junction, 0.0);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn busker(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("busker");
    row.look = LookSpec::of(Look::Busker);
    row.body = BodySpec::solid(GroundShape::point(PERSON_BODY))
        .walked_through()
        .parked();
    row.first_day = 2;
    row.ground(&[TileType::Park, TileType::Square]);
    row.field = FieldSpec::of(19.3, 45.0, 190.0).pulsing_every(7.0);
    row.warning = WarningSpec::lasting(1.7);
    row.drawn(2.0, 10);
    row.thought = ThoughtSpec::to_avoid()
        .crossed_for()
        .called("musician")
        .shown_by(ThingSign::Music);
    row.build()
}

pub(crate) fn construction(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("construction");
    row.look = LookSpec::of(Look::Roadworks).in_variants(2);
    row.body = filling_its_sidewalk(writing, "dug_up_sidewalk");
    row.first_day = 2;
    row.ground(&[TileType::Sidewalk]);
    row.field = FieldSpec::of(0.0, 46.0, 200.0);
    row.warning = WarningSpec::lasting(1.8);
    row.drawn(1.5, 15);
    row.weighed_on(Ground::Junction, 0.0);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn repair_van(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("repair_van");
    row.look = LookSpec::of(Look::RepairVan)
        .casting_no_shadow()
        .in_variants(3);
    row.body = BodySpec::vehicle(&["repair_van", "repair_van_cable", "repair_van_power"])
        .with_a_row_on_the_road("repair_van_cones")
        .walked_round()
        .parked()
        .parked_along_its_street();
    row.first_day = 2;
    row.ground(&[TileType::Sidewalk]);
    row.pavement_side = Pavement::Parked;
    row.field = FieldSpec::of(0.0, 40.0, 150.0);
    row.warning = WarningSpec::lasting(1.3);
    row.drawn(1.0, 9);
    row.weighed_on(Ground::Junction, 0.0);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn fire_truck(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("fire_truck");
    row.scripted_on(0, 1);
    row.look = LookSpec::of(Look::FireEngine).announced_as(Pictogram::FireTruck);
    row.body = BodySpec::footprint(VehicleFootprint::of("fire_truck").shape(false))
        .walked_round()
        .parked();
    row.vehicle = Some(
        VehicleSpec::driving()
            .on_the_ground_of("fire_truck")
            .called_to_a_scene(),
    );
    row.field = FieldSpec::of(26.0, 70.0, 340.0).from_its_centre();
    row.warning = WarningSpec::lasting(tuning::WARNING_ALONE_MAX).warned_first();
    row.route = RouteSpec::at(190.0, crate::route_spec::Kind::None).parking_where_it_arrives();
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn burning_building(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("burning_building");
    row.one_shot();
    row.look = LookSpec::of(Look::BurningBuilding).casting_no_shadow();
    row.body = BodySpec::footprint(GroundShape::point(30.0))
        .unmet()
        .parked();
    row.first_day = 3;
    row.last_day = 3;
    row.ground(&[TileType::Sidewalk]);
    row.pavement_side = Pavement::AtTheFront;
    row.sited_from_her_walk(false);
    row.field = FieldSpec::of(0.0, 60.0, 260.0);
    row.warning = WarningSpec::lasting(2.2);
    row.aftermath = Aftermath::none()
        .scarring(BURNT_SHELL_ID)
        .calling_in("fire_truck");
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn burnt_shell(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row(BURNT_SHELL_ID);
    row.scripted_on(0, 1);
    row.look = LookSpec::of(Look::BurntShell).casting_no_shadow();
    row.body = BodySpec::footprint(GroundShape::band(36.0))
        .unmet()
        .parked()
        .as_a_spread();
    row.field = FieldSpec::of(2.5, 24.0, 78.0);
    row.warning = WarningSpec::lasting(0.7);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn loose_dog(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("loose_dog");
    row.look = LookSpec::of(Look::LooseDog).trailing(LOOSE_LEAD_REACH);
    row.body = BodySpec::footprint(GroundShape::point(9.0))
        .walked_through()
        .going_on();
    row.ground(&[TileType::Sidewalk, TileType::Square]);
    row.sited(SpawnMode::TowardPlayer);
    row.field = FieldSpec::of(39.0, 30.0, 140.0).pulsing_every(2.2);
    row.warning = WarningSpec::lasting(tuning::WARNING_ALONE_MAX).unannounced();
    row.route = RouteSpec::at(tuning::WALK_SPEED + 40.0, crate::route_spec::Kind::None);
    row.drawn(3.0, 24);
    row.thought = ThoughtSpec::to_avoid()
        .called("loose_dog")
        .shown_by(ThingSign::Dog);
    row.build()
}

pub(crate) fn schoolchildren(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("schoolchildren");
    row.look = LookSpec::of(Look::Schoolchildren)
        .trailing(SCHOOLCHILDREN_TRAIL)
        .casting_no_shadow();
    row.body = BodySpec::footprint(GroundShape::point(8.0))
        .walked_through()
        .going_on()
        .walked_into();
    row.first_day = 2;
    row.last_day = 7;
    row.ground(&[TileType::Sidewalk, TileType::Square]);
    row.sited(SpawnMode::TowardPlayer);
    row.field = FieldSpec::of(24.0, 34.0, 120.0);
    row.warning = WarningSpec::lasting(tuning::WARNING_ALONE_MAX).unannounced();
    row.route = RouteSpec::at(tuning::WALK_SPEED + 28.0, crate::route_spec::Kind::None);
    row.drawn(1.5, 6);
    row.thought = ThoughtSpec::to_avoid()
        .called("kids")
        .shown_by(ThingSign::Kids);
    row.build()
}

pub(crate) fn street_chase(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("street_chase");
    row.look = LookSpec::of(Look::StreetChase).trailing(CHASE_TRAIL);
    row.body = BodySpec::footprint(GroundShape::point(9.0))
        .walked_through()
        .going_on()
        .walked_into();
    row.first_day = 3;
    row.last_day = 3;
    row.ground(&[TileType::Sidewalk, TileType::Square]);
    row.sited(SpawnMode::TowardPlayer);
    row.field = FieldSpec::of(20.0, 26.0, 110.0);
    row.warning = WarningSpec::lasting(tuning::WARNING_ALONE_MAX).unannounced();
    row.route = RouteSpec::at(tuning::WALK_SPEED + 58.0, crate::route_spec::Kind::None);
    row.drawn(0.5, 1);
    row.thought = ThoughtSpec::to_avoid()
        .called("chase")
        .shown_by(ThingSign::Shouting);
    row.build()
}

pub(crate) fn market_stall(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("market_stall");
    row.look = LookSpec::of(Look::Stall);
    row.body = filling_its_sidewalk(writing, "market_stall");
    row.ground(&[TileType::Sidewalk, TileType::Square]);
    row.field = FieldSpec::of(14.0, 38.0, 64.0).pulsing_every(8.0);
    row.warning = WarningSpec::lasting(1.7);
    row.drawn(1.6, 13);
    row.weighed_on(Ground::Junction, 0.0);
    row.weighed_on(Ground::Open, 0.00098);
    row.thought = ThoughtSpec::to_avoid()
        .crossed_for()
        .called("market_stall")
        .shown_by(ThingSign::Shouting);
    row.build()
}

pub(crate) fn leaf_blower(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("leaf_blower");
    row.look = LookSpec::of(Look::LeafBlower).facing_along_its_street();
    row.body = BodySpec::solid(GroundShape::point(PERSON_BODY))
        .walked_through()
        .parked();
    row.ground(&[TileType::Sidewalk, TileType::Park, TileType::Square]);
    row.field = FieldSpec::of(19.3, 45.0, 190.0)
        .with_a_core(35.0, writing.lattice.widest_sidewalk_px())
        .pulsing_every(4.0);
    row.warning = WarningSpec::lasting(1.8);
    row.drawn(3.0, 24);
    row.weighed_on(Ground::Open, 0.0006);
    row.weighed_on(Ground::Junction, 0.3);
    row.thought = ThoughtSpec::to_avoid()
        .crossed_for()
        .called("leaf_blower")
        .shown_by(ThingSign::LeafBlower);
    row.build()
}

pub(crate) fn pigeon_flock(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("pigeon_flock");
    row.warning = WarningSpec::lasting(1.7).unannounced();
    row.look = LookSpec::of(Look::Birds);
    row.body = BodySpec::footprint(GroundShape::point(5.0))
        .walked_through()
        .going_on();
    row.ground(&[TileType::Sidewalk, TileType::Square, TileType::Park]);
    row.sited(SpawnMode::Map);
    row.notice = Some(NoticeSpec::at(150.0).quietly());
    row.field = FieldSpec::of(42.0, 26.0, 168.0).swelling_by(0.4);
    row.flock = FlockSpec::of(11, 62.0);
    row.duration = 4.0;
    row.departs_at = tuning::RUN_SPEED + 22.0;
    row.drawn(1.5, 5);
    row.role = Role::Scenery;
    row.weighed_on(Ground::Open, 0.0038);
    row.thought = ThoughtSpec::to_avoid()
        .called("pigeons")
        .shown_by(ThingSign::Birds);
    row.build()
}

pub(crate) fn cyclist(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("cyclist");
    row.look = LookSpec::of(Look::Cyclist)
        .maybe_a_pelican()
        .announced_as(Pictogram::Bicycle);
    row.body = BodySpec::footprint(GroundShape::point(12.0))
        .walked_through()
        .going_on();
    row.first_day = 2;
    row.ground(&[TileType::Sidewalk, TileType::Square]);
    row.sited(SpawnMode::TowardPlayer);
    row.field = FieldSpec::of(21.6, 33.0, 90.0);
    row.warning = WarningSpec::lasting(tuning::WARNING_ALONE_MAX);
    row.route = RouteSpec::at(165.0, crate::route_spec::Kind::None);
    row.lethal = LethalSpec::at_its_core();
    row.drawn(1.5, 14);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn ice_cream_van(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("ice_cream_van");
    row.look = LookSpec::of(Look::IceCreamVan);
    row.body = BodySpec::vehicle(&["ice_cream_truck"])
        .walked_round()
        .parked()
        .parked_along_its_street();
    row.first_day = 2;
    row.ground(&[TileType::Sidewalk]);
    row.pavement_side = Pavement::Parked;
    row.field = FieldSpec::of(13.0, 48.0, 240.0).pulsing_every(11.0);
    row.warning = WarningSpec::lasting(2.2);
    row.drawn(1.5, 5);
    row.weighed_on(Ground::Junction, 0.0);
    row.thought = ThoughtSpec::to_avoid()
        .crossed_for()
        .called("ice_cream_van");
    row.build()
}

pub(crate) fn food_cart(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("food_cart");
    row.look = LookSpec::of(Look::FoodCart);
    row.body = BodySpec::solid(GroundShape::point(14.0))
        .walked_round()
        .parked();
    row.first_day = 2;
    row.last_day = 7;
    row.ground(&[TileType::Sidewalk]);
    row.pavement_side = Pavement::AtTheKerb;
    row.leaves_a_lane = true;
    row.field = FieldSpec::of(10.0, 16.0, 38.0);
    row.warning = WarningSpec::lasting(1.0);
    row.drawn(1.2, 8);
    row.weighed_on(Ground::Junction, 0.0);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn reversing_lorry(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("reversing_lorry");
    row.look = LookSpec::of(Look::Lorry);
    row.body = BodySpec::solid(GroundShape::point(28.0))
        .drawn_as(&["backing_truck"])
        .walked_round()
        .parked();
    row.first_day = 3;
    row.ground(&[TileType::Sidewalk]);
    row.pavement_side = Pavement::AgainstTheBuilding;
    row.field = FieldSpec::of(16.0, 46.0, 175.0).pulsing_every(1.6);
    row.warning = WarningSpec::lasting(3.0);
    row.lethal = LethalSpec::at_its_core();
    row.drawn(1.2, 12);
    row.weighed_on(Ground::Junction, 0.0);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn chatting_mother(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("chatting_mother");
    row.look = LookSpec::of(Look::ChattingMother);
    row.body = BodySpec::footprint(GroundShape::point(14.0))
        .walked_through()
        .going_on()
        .walked_into();
    row.first_day = 1;
    row.ground(&[TileType::Sidewalk]);
    row.field = FieldSpec::of(4.5, 56.0, 70.0);
    row.warning = WarningSpec::lasting(1.0);
    row.route = RouteSpec::at(26.0, crate::route_spec::Kind::AlongStreet)
        .up_to_a_side_of(writing.lattice.block_size())
        .pacing();
    row.drawn(2.0, 2);
    row.hold = HoldSpec::for_seconds(5.0).from(48.0);
    row.thought = ThoughtSpec::none();
    row.weighed_on(Ground::Street, 0.29);
    row.weighed_on(Ground::Junction, 0.1);
    row.build()
}

pub(crate) fn police_patrol(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("police_patrol");
    row.warning = WarningSpec::lasting(1.97).unannounced();
    row.look = LookSpec::of(Look::PoliceCar);
    row.body = BodySpec::footprint(VehicleFootprint::of("police_car").shape(false))
        .walked_round()
        .going_on();
    row.vehicle = Some(
        VehicleSpec::driving()
            .on_the_ground_of("police_car")
            .called_by_her(),
    );
    row.first_day = 4;
    row.ground(&[TileType::Road, TileType::Crossing]);
    row.field = FieldSpec::of(10.0, 44.0, 185.0).from_its_centre();
    row.route = RouteSpec::at(74.0, crate::route_spec::Kind::AlongStreet).up_to_tiles(40);
    row.sent_ahead(&SentAhead::at_once());
    row.drawn(3.0, 12);
    row.hunts = Some(HuntSpec::pressing());
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn poster_crew(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("poster_crew");
    row.look = LookSpec::of(Look::PosterCrew);
    row.body = BodySpec::solid(GroundShape::point(PERSON_BODY))
        .walked_through()
        .parked();
    row.first_day = 4;
    row.ground(&[TileType::Sidewalk]);
    row.pavement_side = Pavement::AgainstTheBuilding;
    row.leaves_a_lane = true;
    row.sited_from_her_walk(true);
    row.field = FieldSpec::of(5.0, 30.0, 110.0);
    row.warning = WarningSpec::lasting(1.0);
    row.drawn(2.5, 12);
    row.weighed_on(Ground::Junction, 0.0);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn poster_crew_square(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("poster_crew_square");
    row.look = LookSpec::of(Look::PosterCrewSquare);
    row.body = BodySpec::solid(GroundShape::point(PERSON_BODY))
        .walked_through()
        .parked();
    row.first_day = 4;
    row.ground(&[TileType::Square]);
    row.field = FieldSpec::of(5.0, 30.0, 110.0);
    row.warning = WarningSpec::lasting(1.0);
    row.drawn(0.03, 1);
    row.weighed_on(Ground::Open, 0.39);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn loudspeaker(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("loudspeaker");
    row.role = Role::Mast;
    row.scripted_on(0, 2);
    row.look = LookSpec::of(Look::LoudspeakerMast);
    row.body = BodySpec::solid(GroundShape::point(MAST_BODY))
        .walked_round()
        .parked();
    row.field = FieldSpec::of(20.0, 45.0, 210.0).pulsing_every(22.0);
    row.warning = WarningSpec::lasting(3.0);
    row.drawn(1.0, tuning::MAST_COUNT);
    row.thought = ThoughtSpec::to_avoid()
        .called("loudspeaker")
        .shown_by(ThingSign::LoudMachine);
    row.build()
}

pub(crate) fn curfew_announce(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("curfew_announce");
    row.scripted_on(0, 2);
    row.look = LookSpec::none();
    row.body = BodySpec::none().unmet().parked();
    row.field = FieldSpec::of(30.0, 45.0, 210.0).swelling_by(0.2);
    row.duration = 26.0;
    row.warning = WarningSpec::lasting(2.0);
    row.drawn(1.0, tuning::MAST_COUNT);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn roadblock(writing: Writing) -> Rc<EventDef> {
    let mut row = roadblock_draft(writing, "roadblock", Span::KerbAndRoad, Look::Roadblock);
    row.drawn(2.0, 6);
    row.build()
}

pub(crate) fn closing_roadblock(writing: Writing) -> Rc<EventDef> {
    let mut row = roadblock_draft(
        writing,
        "closing_roadblock",
        Span::WholeStreet,
        Look::ClosingRoadblock,
    );
    row.closes_its_street = true;
    row.drawn(1.0, 4);
    row.build()
}

pub(crate) fn abduction(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("abduction");
    row.vehicle = Some(VehicleSpec::driving());
    row.look = LookSpec::of(Look::UnmarkedVan).announced_as(Pictogram::Van);
    row.body = BodySpec::footprint(GroundShape::segment(VAN_BODY_HALF_LENGTH, VAN_BODY_RADIUS))
        .walked_round()
        .going_on();
    row.first_day = 8;
    row.ground(&[TileType::Road, TileType::Crossing]);
    row.field = FieldSpec::of(VAN_PEAK, 54.0, 250.0);
    row.route =
        RouteSpec::at(tuning::PURSUER_SPEED, crate::route_spec::Kind::AlongStreet).up_to_tiles(50);
    row.warning = WarningSpec::lasting(VAN_TELEGRAPH);
    row.sent_ahead(&SentAhead::warned_first());
    row.drawn(2.0, 2);
    row.catch_named_as = "unmarked_van";
    let its_man = HuntSpec::letting_out(1)
        .keeping_his_least_gap()
        .warning_by_his_raised_hand_alone();
    row.hunts = Some(
        its_man
            .counting_its_men_as("van_hunter")
            .naming_its_mens_catch()
            .one_in(2),
    );
    row.hunting = Some(
        its_man
            .counting_its_men_as("van_taker")
            .taking_a_passer_by(&TakeSpec::a_passer_by()),
    );
    row.notice = Some(NoticeSpec::at(base::floats::minf(
        writing.chargers.notice(crate::event_def::HEAT_HUNTS_WITHIN),
        250.0,
    )));
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn alley_robbery(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("alley_robbery");
    row.look = LookSpec::of(Look::Robber)
        .warning_as(WarningPicture::RobberAlert)
        .announced_as(Pictogram::Robber);
    row.body = BodySpec::footprint(GroundShape::point(9.0))
        .walked_through()
        .going_on();
    row.first_day = 8;
    row.ground(&[TileType::Alley]);
    let written = robber_field();
    row.field = written.reaching(writing.chargers.field_reach(written.heard_within(), 180.0));
    row.warning = WarningSpec::lasting(1.8);
    row.duration = tuning::PURSUIT_TIME;
    row.pursuit = Some(
        PursuitSpec::at(tuning::PURSUER_SPEED)
            .lunging_from(38.0)
            .walking_at(40.0)
            .warning_for(writing.chargers.warning()),
    );
    row.notice = Some(NoticeSpec::at(writing.chargers.notice(180.0)));
    row.departs_at = 100.0;
    row.lethal = LethalSpec::at_its_core();
    row.drawn(1.5, 4);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn robber_giving_chase(writing: Writing) -> Rc<EventDef> {
    let alley = alley_robbery(writing);
    let mut row = writing.row("robber_giving_chase");
    row.scripted_on(0, 2);
    row.look = LookSpec::of(Look::RobberGivingChase).announced_as(Pictogram::Robber);
    row.body = BodySpec::footprint(alley.ground_shape().expect("the row has a footprint"))
        .walked_through()
        .going_on();
    row.field = robber_field();
    let dog = charging_dog(writing);
    row.warning = WarningSpec::lasting(0.0)
        .warned_first()
        .badged_for(dog.warning().badge_notice());
    row.duration = dog.lasts_for();
    row.pursuit = Some(
        PursuitSpec::at(alley.pursuit().expect("the row pursues").speed())
            .starting_by(Start::ArrivesChasing)
            .lunging_from(alley.pursuit().expect("the row pursues").lunge_reach()),
    );
    row.departs_at = alley.departure_speed();
    row.lethal = alley.lethal().clone();
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn van_guard_giving_chase(writing: Writing) -> Rc<EventDef> {
    let guard = door_guard(writing);
    let alley = alley_robbery(writing);
    let mut row = writing.row("van_guard_giving_chase");
    row.scripted_on(0, 2);
    row.look = LookSpec::of(Look::VanGuardGivingChase).announced_as(Pictogram::Soldier);
    row.body = BodySpec::footprint(guard.ground_shape().expect("the row has a footprint"))
        .walked_through()
        .going_on();
    row.field = guard.field().clone();
    let dog = charging_dog(writing);
    row.warning = WarningSpec::lasting(0.0)
        .warned_first()
        .badged_for(dog.warning().badge_notice());
    row.duration = dog.lasts_for();
    row.pursuit = Some(
        PursuitSpec::at(guard.pursuit().expect("the row pursues").speed())
            .starting_by(Start::ArrivesChasing),
    );
    row.departs_at = alley.departure_speed();
    row.lethal = guard.lethal().clone();
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn policeman_giving_chase(writing: Writing) -> Rc<EventDef> {
    let robber = robber_giving_chase(writing);
    let mut draft = robber.redraft();
    draft.body = robber.body().walked_through().going_on();
    draft.id = "policeman_giving_chase";
    draft.look = LookSpec::of(Look::PolicemanGivingChase).announced_as(Pictogram::Policeman);
    draft.counted_as("policeman", "policemen");
    draft.build()
}

pub(crate) fn guardsman_giving_chase(writing: Writing) -> Rc<EventDef> {
    let policeman = policeman_giving_chase(writing);
    let mut draft = policeman.redraft();
    draft.id = "guardsman_giving_chase";
    draft.look = LookSpec::of(Look::GuardsmanGivingChase).announced_as(Pictogram::Soldier);
    draft.body = policeman.body().walked_through().going_on();
    draft.counted_as("guardsman", "guardsmen");
    draft.build()
}

pub(crate) fn night_raid(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("night_raid");
    row.scripted_on(10, 3);
    row.look = LookSpec::of(Look::RiotVan);
    row.body = BodySpec::vehicle(&["riot_van"])
        .walked_round()
        .parked()
        .parked_along_its_street();
    row.ground(&[TileType::Sidewalk]);
    row.pavement_side = Pavement::Parked;
    row.field = FieldSpec::of(24.0, 70.0, 330.0).pulsing_every(6.0);
    row.warning = WarningSpec::lasting(3.0);
    row.hunts = Some(HuntSpec::letting_out(2));
    row.thought = ThoughtSpec::to_avoid().called("raid_van");
    row.build()
}

pub(crate) fn military_convoy(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("military_convoy");
    row.look = LookSpec::of(Look::ArmyTruck).announced_as(Pictogram::ArmyTruck);
    row.body = BodySpec::footprint(GroundShape::point(26.0))
        .walked_round()
        .going_on();
    row.first_day = 13;
    row.ground(&[TileType::Road]);
    row.field = FieldSpec::of(22.0, 76.0, 300.0);
    row.warning = WarningSpec::lasting(4.43);
    row.route = RouteSpec::at(
        tuning::WALK_SPEED + 28.0,
        crate::route_spec::Kind::AlongStreet,
    )
    .up_to_tiles(50);
    row.sent_ahead(&SentAhead::warned_first());
    row.drawn(2.0, 1);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn protest(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("protest");
    row.look = LookSpec::of(Look::Protest);
    row.body = BodySpec::solid(GroundShape::band(55.0))
        .walked_through()
        .parked()
        .along_its_street();
    row.first_day = 12;
    row.ground(&[TileType::Square, TileType::Crossing]);
    row.field = FieldSpec::of(19.5, 39.0, 269.0)
        .pulsing_every(8.0)
        .swelling_by(1.9);
    row.duration = 150.0;
    row.warning = WarningSpec::lasting(2.6);
    row.drawn(2.5, 12);
    row.weighed_on(Ground::Junction, 2.8);
    row.weighed_on(Ground::Open, 0.074);
    row.thought = ThoughtSpec::to_avoid()
        .called("protest")
        .shown_by(ThingSign::Shouting);
    row.build()
}

pub(crate) fn firefight(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("firefight");
    row.scripted_on(13, 4);
    row.look = LookSpec::of(Look::Firefight);
    row.body = BodySpec::solid(GroundShape::band(30.0))
        .walked_through()
        .parked()
        .along_its_street();
    row.ground(&[TileType::Crossing, TileType::Square]);
    row.field = FieldSpec::of(30.0, 84.0, 374.0).pulsing_every(2.5);
    row.warning = WarningSpec::lasting(6.5);
    row.lethal = LethalSpec::at_its_core();
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn fallen_tree(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("fallen_tree");
    row.scripted_on(0, 1);
    row.look = LookSpec::of(Look::FallenTree);
    row.body = spanning_the_widest_street(
        writing,
        BodySpec::solid(GroundShape::band(0.0))
            .walked_round()
            .parked()
            .as_a_spread(),
        Span::WholeStreet,
    );
    row.field = FieldSpec::of(0.0, 40.0, 120.0);
    row.warning = WarningSpec::lasting(0.9);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn car_accident(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("car_accident");
    row.scripted_on(0, 1);
    row.look = LookSpec::of(Look::CarAccident);
    row.body = spanning_the_widest_street(
        writing,
        BodySpec::solid(GroundShape::band(0.0))
            .in_pieces(&car_crash::cars())
            .with_people_beside(&car_crash::people())
            .walked_round()
            .parked()
            .as_a_spread(),
        Span::WholeStreet,
    );
    let gaps = FieldSpec::of(
        CAR_ACCIDENT_INTENSITY,
        base::ground_shape::BAND_RADIUS,
        96.0,
    );
    row.field = gaps.clone();
    row.warning = WarningSpec::lasting(0.9);
    if CAR_ACCIDENT_GAPS_ARE_LETHAL {
        row.lethal = LethalSpec::at_its_core();
        row.field = gaps.holding_to(CAR_ACCIDENT_LETHAL_INNER_RADIUS);
        row.warning = WarningSpec::lasting(1.2);
    }
    row.thought = ThoughtSpec::to_avoid()
        .called("crash")
        .shown_by(ThingSign::Crash);
    row.build()
}

pub(crate) fn skip(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("skip");
    row.scripted_on(0, 1);
    row.look = LookSpec::of(Look::Skip);
    row.body = filling_its_sidewalk(writing, "dumpster");
    row.field = FieldSpec::of(0.0, 40.0, 120.0);
    row.warning = WarningSpec::lasting(0.9);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn scaffolding(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("scaffolding");
    row.scripted_on(0, 1);
    row.look = LookSpec::of(Look::Scaffolding);
    row.body = filling_its_sidewalk(writing, "scaffolding");
    row.field = FieldSpec::of(0.0, 40.0, 120.0);
    row.warning = WarningSpec::lasting(0.9);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn burst_water_main(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("burst_water_main");
    row.scripted_on(0, 1);
    row.look = LookSpec::of(Look::BurstMain).casting_no_shadow();
    row.body = BodySpec::filling_a_street(
        "burst_water_main",
        writing.lattice.across().width_px(),
        writing.lattice.up().width_px(),
    )
    .walked_round()
    .parked();
    row.field = FieldSpec::of(0.0, 40.0, 120.0);
    row.warning = WarningSpec::lasting(0.9);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn works_fence(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("works_fence");
    row.scripted_on(0, 1);
    row.look = LookSpec::of(Look::WorksFence);
    row.body = BodySpec::filling_a_street(
        "works_fence",
        writing.lattice.across().width_px(),
        writing.lattice.up().width_px(),
    )
    .walked_round()
    .parked();
    row.field = FieldSpec::of(0.0, 40.0, 120.0);
    row.warning = WarningSpec::lasting(0.9);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn moving_van(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("moving_van");
    row.scripted_on(0, 1);
    row.look = LookSpec::of(Look::MovingVan);
    row.body = BodySpec::vehicle(&["moving_van"])
        .walked_round()
        .parked()
        .parked_along_its_street();
    row.ground(&[TileType::Sidewalk]);
    row.pavement_side = Pavement::Parked;
    row.field = FieldSpec::of(0.0, 40.0, 120.0);
    row.warning = WarningSpec::lasting(0.9);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn burnt_out_car(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("burnt_out_car");
    row.scripted_on(0, 2);
    row.look = LookSpec::of(Look::BurntOutCar).in_variants(4);
    row.body = BodySpec::solid(GroundShape::band(24.0))
        .drawn_as(&[
            "burnt_out_car_shut",
            "burnt_out_car_hood",
            "burnt_out_car_trunk",
            "burnt_out_car_rusted",
        ])
        .walked_round()
        .parked()
        .across_its_street();
    row.field = FieldSpec::of(0.0, 40.0, 120.0);
    row.warning = WarningSpec::lasting(0.9);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn collapsed_frontage(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("collapsed_frontage");
    row.scripted_on(0, 2);
    row.look = LookSpec::of(Look::CollapsedFrontage);
    // A heap with no house: which wall fell, and with it the color of the bricks, is the seals'.
    row.body = BodySpec::filling_a_street(
        wall_fall::heap_of(Wall::North, 1),
        writing.lattice.across().width_px(),
        writing.lattice.up().width_px(),
    )
    .walked_round()
    .parked();
    row.field = FieldSpec::of(0.0, 40.0, 120.0);
    row.warning = WarningSpec::lasting(0.9);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn checkpoint_hut(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("checkpoint_hut");
    row.scripted_on(0, 2);
    row.look = LookSpec::of(Look::CheckpointHut);
    row.body = BodySpec::solid(GroundShape::point(32.0))
        .walked_round()
        .parked();
    row.field = FieldSpec::of(4.0, 84.0, 98.0).as_one_barrier();
    row.warning = WarningSpec::lasting(1.0);
    row.hold = HoldSpec::for_seconds(CHECKPOINT_DETAIN_SECONDS)
        .from(CHECKPOINT_DETAIN_REACH)
        .again();
    row.thought = ThoughtSpec::none().called("hut");
    row.build()
}

pub(crate) fn checkpoint_gate(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("checkpoint_gate");
    row.scripted_on(0, 2);
    row.look = LookSpec::of(Look::CheckpointGate);
    row.body = spanning_the_widest_street(
        writing,
        BodySpec::solid(GroundShape::segment(0.0, CHECKPOINT_BOOM_RADIUS))
            .across_its_street()
            .while_lowered()
            .walked_round()
            .parked(),
        Span::Road,
    );
    row.field = FieldSpec::of(0.0, 84.0, 120.0).as_one_barrier();
    row.warning = WarningSpec::lasting(0.9);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn door_guard(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("door_guard");
    row.scripted_on(0, 3);
    row.look = LookSpec::of(Look::DoorGuard);
    row.body = BodySpec::footprint(GroundShape::point(9.0))
        .walked_through()
        .going_on();
    row.field = FieldSpec::of(18.0, MASKED_MAN_REACH, 120.0);
    row.warning = WarningSpec::lasting(0.0);
    row.duration = tuning::PURSUIT_TIME;
    row.pursuit = Some(PursuitSpec::at(tuning::PURSUER_SPEED).starting_by(Start::ChargesAtOnce));
    // Once he has given up he walks back to his hut, as every other guard who gave up walks off.
    row.departs_at = alley_robbery(writing).departure_speed();
    row.lethal = LethalSpec::at_its_core();
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn finale_explosion(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("finale_explosion");
    row.scripted_on(0, 4);
    row.look = LookSpec::of(Look::Explosion)
        .announced_as(Pictogram::Explosion)
        .drawn_only_in_its_badge()
        .casting_no_shadow()
        .flashing_as_it_goes_off();
    row.body = BodySpec::none().unmet().parked();
    row.ground(&[TileType::Road]);
    row.field = FieldSpec::of(24.0, 300.0, FINALE_EXPLOSION_HEARD_WITHIN);
    row.warning = WarningSpec::lasting(tuning::WARNING_ALONE_MAX).warned_first();
    row.set_off_within = FINALE_EXPLOSION_SET_OFF_WITHIN;
    row.duration = FINALE_EXPLOSION_SECONDS;
    row.aftermath = Aftermath::none().then(writing.lane_crater);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn build_lane_crater(lattice: &Rc<StreetLattice>) -> Rc<EventDef> {
    let mut row = EventDraft::new("lane_crater", lattice);
    row.scripted_on(0, 4);
    row.look = LookSpec::of(Look::LaneCrater);
    row.body = BodySpec::solid(GroundShape::point(16.0)).unmet().parked();
    row.field = FieldSpec::of(0.0, 40.0, 120.0);
    row.warning = WarningSpec::lasting(0.9);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn impact_crater(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("impact_crater");
    row.scripted_on(0, 4);
    row.look = LookSpec::of(Look::ImpactCrater);
    row.body = BodySpec::solid(GroundShape::point(32.0)).unmet().parked();
    row.field = FieldSpec::of(0.0, 40.0, 120.0);
    row.warning = WarningSpec::lasting(0.9);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn masked_pursuer(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("masked_pursuer");
    row.scripted_on(0, 4);
    row.look = LookSpec::of(Look::MaskedPursuer).announced_as(Pictogram::Soldier);
    row.body = BodySpec::footprint(GroundShape::point(9.0))
        .walked_through()
        .going_on();
    row.field = FieldSpec::of(18.0, MASKED_MAN_REACH, 120.0);
    row.warning = WarningSpec::lasting(MASKED_PURSUER_BADGE_ALONE).warned_first();
    row.route = RouteSpec::at(tuning::PURSUER_SPEED, crate::route_spec::Kind::None);
    row.set_off_within = MASKED_PURSUER_STARTS_WITHIN;
    row.lethal = LethalSpec::within(MASKED_PURSUER_CATCH);
    row.thought = ThoughtSpec::none();
    row.build()
}

pub(crate) fn basement_steam(writing: Writing) -> Rc<EventDef> {
    let mut row = writing.row("basement_steam");
    row.scripted_on(0, 4);
    row.look = LookSpec::of(Look::Steam);
    row.body = BodySpec::solid(GroundShape::point(STEAM_VENT_BODY))
        .once_it_starts()
        .unmet()
        .parked();
    row.field = FieldSpec::of(25.0, 24.0, 90.0).pulsing_every(4.0);
    row.warning = WarningSpec::lasting(1.2);
    row.duration = FINALE_STEAM_BLOWS_FOR;
    row.thought = ThoughtSpec::to_avoid()
        .called("steam")
        .shown_by(ThingSign::LoudMachine);
    row.build()
}

fn filling_its_sidewalk(writing: Writing, thing: &'static str) -> BodySpec {
    BodySpec::filling_a_sidewalk(
        thing,
        writing.lattice.across().sidewalk_px(),
        writing.lattice.up().sidewalk_px(),
    )
    .walked_round()
    .parked()
}

fn spanning_the_widest_street(writing: Writing, spec: BodySpec, span: Span) -> BodySpec {
    let lattice = writing.lattice;
    let widest = if lattice.up().width_px() >= lattice.across().width_px() {
        lattice.up()
    } else {
        lattice.across()
    };
    spec.spanning(span).on_a_street_of(widest)
}

fn roadblock_draft(writing: Writing, id: &'static str, span: Span, picture: Look) -> EventDraft {
    let mut row = writing.row(id);
    row.look = LookSpec::of(picture);
    row.body = spanning_the_widest_street(
        writing,
        BodySpec::solid(GroundShape::band(0.0))
            .walked_round()
            .going_on()
            .keeping_off_tree_pits()
            .as_a_spread(),
        span,
    );
    row.first_day = 7;
    row.ground(&[TileType::Road]);
    row.field = FieldSpec::of(0.0, 86.0, 179.0).as_one_barrier();
    row.warning = WarningSpec::lasting(1.8);
    let chase = PursuitSpec::at(0.0)
        .standing()
        .warning_for(writing.chargers.warning())
        .leaving_its_body()
        .over_the_street()
        .round_buildings();
    row.hunts = Some(HuntSpec::pursuing(
        &chase,
        &LethalSpec::within(MASKED_MAN_REACH),
    ));
    row.spans_the_street = true;
    row.weighed_on(Ground::Junction, 0.0);
    row.thought = ThoughtSpec::none();
    row
}

fn robber_field() -> FieldSpec {
    FieldSpec::of(16.0, 26.0, 200.0)
}

/// Every row, in the order the old catalogue lists them.
pub(crate) fn build(writing: Writing) -> Vec<Rc<EventDef>> {
    vec![
        playground(writing),
        squirrels(writing),
        cat_dash(writing),
        alley_mouse(writing),
        dog_walker(writing),
        cafe_tables(writing),
        delivery_van(writing),
        homeless_yeller(writing),
        busker(writing),
        construction(writing),
        repair_van(writing),
        fire_truck(writing),
        burning_building(writing),
        burnt_shell(writing),
        loose_dog(writing),
        schoolchildren(writing),
        street_chase(writing),
        market_stall(writing),
        leaf_blower(writing),
        pigeon_flock(writing),
        cyclist(writing),
        ice_cream_van(writing),
        food_cart(writing),
        reversing_lorry(writing),
        charging_dog(writing),
        chatting_mother(writing),
        police_patrol(writing),
        poster_crew(writing),
        poster_crew_square(writing),
        loudspeaker(writing),
        curfew_announce(writing),
        roadblock(writing),
        closing_roadblock(writing),
        checkpoint_hut(writing),
        checkpoint_gate(writing),
        door_guard(writing),
        abduction(writing),
        alley_robbery(writing),
        night_raid(writing),
        military_convoy(writing),
        barricade(writing),
        protest(writing),
        firefight(writing),
        fallen_tree(writing),
        car_accident(writing),
        skip(writing),
        scaffolding(writing),
        burst_water_main(writing),
        moving_van(writing),
        burnt_out_car(writing),
        collapsed_frontage(writing),
        works_fence(writing),
        neighbor(writing),
        robber_giving_chase(writing),
        van_guard_giving_chase(writing),
        policeman_giving_chase(writing),
        guardsman_giving_chase(writing),
        finale_explosion(writing),
        Rc::clone(writing.lane_crater),
        impact_crater(writing),
        masked_pursuer(writing),
        basement_steam(writing),
    ]
}
