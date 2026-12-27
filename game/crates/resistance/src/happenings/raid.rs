//! Day 10's raid: **what she comes home to**. Two riot vans in the street at her building with a patrol car pacing
//! between them, and the doorstep stays reachable: the vans stand on the far sidewalk of her own street, since a van's
//! body closes the sidewalk it stands on.

use crate::raid_vans;
use base::{Cell, Vec2, tuning};
use facts::{CityNow, CrowdLanes, WorldMap};
use ports::{AroundHer, FrontOrder, Sight, Spawn, StartAsk, StartRule};
use rows::{EventDef, VehicleSpec, picture_names};
use std::rc::Rc;

/// How far along her street the raid's patrol car paces either way from her door, in tiles.
const PATROL_REACH_TILES: i32 = 7;

/// The raid of a day: where it will stand, worked out at dawn, and whether it has arrived.
#[derive(Clone, Debug, Default)]
pub(super) struct Raid {
    vans: Vec<Vec2>,
    /// The two ends of the patrol car's beat, empty where either is not walkable.
    beat: Vec<Vec2>,
    is_here: bool,
}

impl Raid {
    pub(super) fn plan(&mut self, around: &AroundHer<'_>) {
        let Some(city) = around.on.ground.city() else {
            return;
        };
        let van = around
            .rows
            .by_id("night_raid")
            .expect("the raid's van is a row of the catalogue");
        self.vans = raid_vans::stand_on(city, &van);
        self.beat = beat(city);
    }

    /// The raid arrives once she has left, is out of sight of her door and none of it would be on screen, so that it is
    /// waiting at home and nothing is seen to appear. Cold whatever the run's heat: men sent after her from her own
    /// door would make the doorstep the one place she is hunted.
    pub(super) fn step(&mut self, around: &mut AroundHer<'_>) {
        if self.vans.is_empty() || self.is_here {
            return;
        }
        let Some(city) = around.on.ground.city() else {
            return;
        };
        let door = city.map.doorstep_world_position();
        if around.her.place.distance_to(door) < tuning::OUT_OF_SIGHT {
            return;
        }
        let van = around
            .rows
            .by_id("night_raid")
            .expect("the raid's van is a row of the catalogue");
        let patrol = around
            .rows
            .by_id("police_patrol")
            .expect("the patrol is a row of the catalogue");
        if !is_off_the_view(around, &van, &self.vans)
            || !is_off_the_view(around, &patrol, &self.beat)
        {
            return;
        }
        let mut stands = 0;
        for &at in &self.vans {
            spawn(around, &van, at, Vec::new());
            stands += 1;
        }
        if self.beat.len() == 2 {
            let pacing = pacing(&patrol);
            spawn(around, &pacing, self.beat[0], self.beat.clone());
            stands += 1;
        }
        self.is_here = true;
        // Her own street door, sealed, out of her sight as the vans are. The scar is what every later day and a
        // reloaded save read it from.
        around.fronts_do.push(FrontOrder::SealHomeDoor);
        around.run.add_scar(picture_names::SEALED_DOOR_SCAR, door);
        // The count is of the patrol car too, as the old game's line has it.
        let line = format!("the raid is at her building: {stands} vans and a patrol");
        around.trace.note("contact", line);
    }
}

/// The patrol car, pacing its beat and called to a scene.
fn pacing(patrol: &Rc<EventDef>) -> Rc<EventDef> {
    let mut draft = patrol.redraft();
    draft.route = patrol.route().pacing();
    draft.vehicle = Some(
        VehicleSpec::driving()
            .on_the_ground_of("police_car")
            .called_to_a_scene(),
    );
    draft.build()
}

/// The patrol's beat: along the lane of her street, on its line, as every car drives.
fn beat(city: CityNow<'_>) -> Vec<Vec2> {
    let door = city.world_to_tile(city.map.doorstep_world_position());
    let street = city.map.lattice().across();
    let corridor = i64::from(door.y) - street.offset_at(i64::from(door.y));
    let lane = CrowdLanes::road_lane(street, -1.0);
    let row = i32::try_from(corridor + lane).expect("a row of the map");
    let from = Cell::new(door.x - PATROL_REACH_TILES, row);
    let to = Cell::new(door.x + PATROL_REACH_TILES, row);
    if !city.map.is_walkable(from) || !city.map.is_walkable(to) {
        return Vec::new();
    }
    let line = CrowdLanes::lane_center(street, street.index_at(i64::from(door.y)), lane);
    vec![
        Vec2::new(city.tile_to_world(from).x(), line),
        Vec2::new(city.tile_to_world(to).x(), line),
    ]
}

/// Whether nothing `row` draws at any of `places` would be in the camera's view.
fn is_off_the_view(around: &AroundHer<'_>, row: &EventDef, places: &[Vec2]) -> bool {
    let asked = StartAsk {
        her: around.her.place,
        drawing: rows::event_boxes::footprint_of(around.sizes, row),
        mover: None,
        in_sight: false,
    };
    let sight = Sight {
        world: &*around.on.ground,
        view: around.view,
    };
    places.iter().all(|&at| {
        around
            .starts
            .allows(sight, &[StartRule::DrawingOffTheView], &asked, at)
    })
}

fn spawn(around: &mut AroundHer<'_>, row: &Rc<EventDef>, at: Vec2, route: Vec<Vec2>) {
    let facing = facts::unplanned_heading(&*around.on.ground, row, at);
    let asked = Spawn {
        route,
        ..Spawn::at(row, at, facing)
    };
    around.events.spawn(&mut around.on, &asked);
}

#[cfg(test)]
mod tests;
