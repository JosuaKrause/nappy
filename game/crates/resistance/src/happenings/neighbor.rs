//! The neighbor, going to work: out of the same door as she leaves by, beside her, then the walkers' way to the power
//! station's front door, where he steps into the doorway and is gone.
//!
//! **Nothing points at him**: no arrow, no field, no line of text, so he is a figure she may notice and never a task.
//! **No way to the station is guaranteed him**: a body shut on his way has his event lay it again from where he stands.

use base::{Cell, Random, Vec2, tuning};
use facts::{CityNow, StationWay, WorldMap};
use ports::{AroundHer, DoorIn, EventWord, SendAsk, SendsToHer, Spawn};

/// How far beside her he comes out of the door, along the street: enough that the two figures do not stand in one
/// another on the first frame, not so far that they read as strangers.
const BESIDE_HER: f64 = 1.5 * tuning::TILE_SIZE as f64;

/// Sends him, where the day has a station and a neighbor to send. **Which side of her door he comes out on** is a coin
/// flip between the two ways along her street that have room, and the units along that street are drawn as far as it
/// stays open to him.
pub(super) fn send_to_work(
    chance: &mut Random,
    around: &mut AroundHer<'_>,
    sender: &mut dyn SendsToHer,
) {
    let Some(city) = around.on.ground.city() else {
        return;
    };
    if !city.map.has_power_station() {
        return;
    }
    let Some(def) = around.rows.by_id("neighbor") else {
        return;
    };
    let door = city.map.doorstep_world_position();
    let tile = city.world_to_tile(door);
    let east = i64::from(around.builds.room_along(city, tile, Cell::RIGHT));
    let west = i64::from(around.builds.room_along(city, tile, Cell::LEFT));
    let period = city.map.lattice().up().period();
    let mut along = if east >= west {
        Cell::RIGHT
    } else {
        Cell::LEFT
    };
    if east.min(west) >= period && chance.randf() < 0.5 {
        along = Cell::new(-along.x, -along.y);
    }
    let mover = ports::mover_for(&def);
    for step in 1..=east.max(west) {
        let offset = i32::try_from(step).expect("a street's tiles");
        let next = tile + Cell::new(along.x * offset, along.y * offset);
        if (step - 1) % rows::picture_names::STEP == 0 {
            let at = around.on.ground.tile_to_world(next);
            let ask = SendAsk::TheGroundRound(at, around.draw.draw_ahead());
            sender.ask(ask, around);
        }
        if !around.on.ground.passable(next, mover) {
            break;
        }
    }
    let start = door + along.to_vec2() * BESIDE_HER;
    let Some(city) = around.on.ground.city() else {
        return;
    };
    let way = StationWay::lay(city, mover).first_way(city, start);
    if way.places.len() < 2 {
        return;
    }
    let facing = facts::unplanned_heading(&city, &def, start);
    let walk = length_of_the_walk(city, &way.places);
    let tiles = (walk / city.map.mean_tile_of_walk()).round() as i64;
    let asked = Spawn {
        route: way.places,
        ..Spawn::at(&def, start, facing)
    };
    let neighbor = around.events.spawn(&mut around.on, &asked);
    // Nobody reads which door the word names: it goes to the station's and lays its own way there again.
    let door_in = DoorIn {
        door: Vec2::ZERO,
        inward: Vec2::ZERO,
        through: None,
    };
    around.events.tell(
        &mut around.on,
        Some(around.her),
        neighbor,
        EventWord::GoInAt(door_in),
    );
    let ends = if way.reaches_the_door {
        "to the station door"
    } else {
        "ending short of the station door"
    };
    let line = format!("the neighbor leaves for work, {tiles} tiles of walk {ends}");
    around.trace.note("contact", line);
}

fn length_of_the_walk(city: CityNow<'_>, places: &[Vec2]) -> f64 {
    places.windows(2).fold(0.0, |walk, leg| {
        walk + city.map.ground_rule().travel().length(leg[1] - leg[0])
    })
}

#[cfg(test)]
mod tests;
