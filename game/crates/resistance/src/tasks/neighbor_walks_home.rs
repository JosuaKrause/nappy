//! **Day 10's neighbor**: out in the city, walking home into the raid. The walk is the deadline: she has as long as it
//! takes from where it begins to the door. Reached, the neighbor is warned and runs; home, taken with the raid.

use super::contact::{self, Touch};
use super::{Lent, OnOffer, REACH, Task, mark, way};
use crate::{NeighborStarts, StartsAmong};
use base::{Cell, OrderedSet, Rect, Vec2, floats::roundi, run_trace, tuning, words};
use facts::{CityNow, EventId, WorldMap};
use ports::{AroundHer, EventPhase, EventWord, SendAsk, Spawn, StartAsk, WayOnFoot};
use rows::EventDef;
use rows::resistance_steps::Step;

/// How long the walk home is to take, in seconds.
const WALKS_FOR: f64 = 55.0;
/// How far the walk may be from that, either way, in tiles.
const BAND: i64 = 8;
/// How far from her the walk begins at the least, in px.
const CLEAR_OF_HER: f64 = 400.0;
/// How often the walk is laid again after more of the city was drawn for it.
const PASSES: u32 = 8;
/// The city is drawn along the walk at every so many px of it.
const STRIDE: f64 = 8.0 * tuning::TILE_SIZE as f64;

/// The walks a start is looked for on, in turn: by the kind of way that leads her to it, and by which of the two walks
/// home it is.
const WALKS: [(WayOnFoot, usize); 4] = [
    (WayOnFoot::Open, 0),
    (WayOnFoot::Open, 1),
    (WayOnFoot::AlongARoad, 0),
    (WayOnFoot::AlongARoad, 1),
];

/// The ways on from a tile, the one tried first where several lead home.
const STEPS: [Cell; 4] = [Cell::RIGHT, Cell::DOWN, Cell::LEFT, Cell::UP];

pub(super) struct NeighborWalksHome {
    starts: NeighborStarts,
    /// Home and taken, but still where she would see it: gone from the street once she does not.
    taken: Option<EventId>,
}

impl Default for NeighborWalksHome {
    fn default() -> Self {
        Self {
            starts: NeighborStarts::new(BAND, CLEAR_OF_HER),
            taken: None,
        }
    }
}

impl Task for NeighborWalksHome {
    fn place(&mut self, step: &Step, _mark: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<OnOffer> {
        let row = lent.around.rows.neighbor_heading_home();
        let (start, walk) = self.where_the_walk_begins(&row, lent)?;
        let around = &mut *lent.around;
        let city = around.on.ground.city()?;
        let facing = facts::unplanned_heading(&city, &row, walk[0]);
        let asked = Spawn {
            route: walk.clone(),
            ..Spawn::at(&row, walk[0], facing)
        };
        let rider = around.events.spawn(&mut around.on, &asked);
        let way = way::openly_first(|by| {
            let free = &mut |around: &mut AroundHer<'_>| mark::nothing_stands_on(around, start);
            let stands = lent
                .ways
                .lead_to(start, by, free, around, lent.task.confirms);
            stands.then_some(())
        });
        around.reach.keep_a_way_to(None);
        if way.is_none() {
            let tile = run_trace::tile(start);
            let index = step.index;
            let line = format!(
                "step {index}: no way stands to {tile} over ground that has drawn; it has no place"
            );
            around.trace.note("contact", line);
            let her = Some(around.her);
            around
                .events
                .tell(&mut around.on, her, rider, EventWord::TakeAway);
            return None;
        }
        let at = contact::there(around, rider).map_or(walk[0], |event| event.place);
        let mut offer = OnOffer::of_a_place(step.clone(), at, start, Touch::Near, REACH);
        offer.rider = Some(rider);
        Some(offer)
    }

    fn why_lost(&mut self, offer: &OnOffer, around: &AroundHer<'_>) -> Option<&'static str> {
        let rider = offer.rider?;
        let is_home = contact::there(around, rider)?.phase == EventPhase::Parked;
        is_home.then(|| {
            self.taken = Some(rider);
            "expired: the neighbor walked home into the vans"
        })
    }

    fn done(&mut self, offer: &OnOffer, lent: &mut Lent<'_, '_, '_>) {
        let around = &mut *lent.around;
        let Some(rider) = offer.rider else {
            return;
        };
        let her = Some(around.her);
        let leave = EventWord::LeaveForACompletedTask;
        around.events.tell(&mut around.on, her, rider, leave);
        let line = "the neighbor is warned and runs".to_owned();
        around.trace.note("contact", line);
    }

    fn after(&mut self, _: f64, lent: &mut Lent<'_, '_, '_>) {
        let around = &mut *lent.around;
        let Some(rider) = self.taken else {
            return;
        };
        let Some(event) = around.events.now(rider) else {
            self.taken = None;
            return;
        };
        if !mark::is_unseen(around, drawn(around, &event.row), event.place) {
            return;
        }
        let her = Some(around.her);
        around
            .events
            .tell(&mut around.on, her, rider, EventWord::TakeAway);
        self.taken = None;
        let line = "the neighbor is taken with the raid".to_owned();
        around.trace.note("contact", line);
    }
}

fn drawn(around: &AroundHer<'_>, row: &EventDef) -> Rect {
    rows::event_boxes::footprint_of(around.sizes, row)
}

impl NeighborWalksHome {
    /// The tile the walk begins on and its corners from there home: along the sidewalks where such a walk is as long as
    /// asked for, else over the roads too. From a tile an open way leads her to, where there is one of either.
    ///
    /// **The city along the walk is drawn before it is taken**, which may put something in its way: then it is laid
    /// again, from the same tile where that still does.
    fn where_the_walk_begins(
        &mut self,
        row: &EventDef,
        lent: &mut Lent<'_, '_, '_>,
    ) -> Option<(Cell, Vec<Vec2>)> {
        let drawing = drawn(lent.around, row);
        let map = lent.around.on.ground.city()?.map;
        let asked_for = Walk {
            px: WALKS_FOR * row.speed(),
            tile: map.mean_tile_of_walk(),
        };
        let mut kept = None;
        for pass in 0..PASSES {
            let mut is_laid_again = false;
            for (by, which) in WALKS {
                let begins = self.a_start((by, which), &asked_for, kept, drawing, lent);
                let Some((start, walk, tiles)) = begins else {
                    continue;
                };
                let drew = draw_the_ground_along(&walk, lent);
                if drew && pass + 1 < PASSES {
                    kept = Some(start);
                    is_laid_again = true;
                    break;
                }
                if drew && !is_open(&walk, lent.around.on.ground.city()?) {
                    continue;
                }
                let tile = run_trace::tile(start);
                let line = format!("the neighbor is {tiles} tiles of walk from home at {tile}");
                lent.around.trace.note("contact", line);
                return Some((start, walk));
            }
            if !is_laid_again {
                break;
            }
        }
        if let Some(pinned) = lent.scene.neighbor() {
            lent.scene.refuse(format!(
                "setup.task.neighbor {} is not a start the day could draw: a sidewalk tile centre {}±{BAND} tiles and about {} s of walk from home, {}px or more from her",
                words::vec2(pinned),
                asked_for.tiles(),
                words::fixed(WALKS_FOR, 0),
                words::fixed(CLEAR_OF_HER, 0),
            ));
        }
        None
    }

    /// Where the walk of the sweep `which` begins, the walk, and how many tiles it is: at `kept` where that will still do,
    /// else drawn from all that will.
    fn a_start(
        &mut self,
        (by, which): (WayOnFoot, usize),
        asked_for: &Walk,
        kept: Option<Cell>,
        drawing: Rect,
        lent: &mut Lent<'_, '_, '_>,
    ) -> Option<(Cell, Vec<Vec2>, i64)> {
        let around = &*lent.around;
        let city = around.on.ground.city()?;
        let door = city.world_to_tile(city.map.doorstep_world_position());
        let mut shut = around.reach.shut().to_vec();
        shut.extend(standing_but_on(door, city).iter());
        let field = lent.task.neighbors_walks[which].lay(city, door, &shut);
        let among = StartsAmong {
            city,
            view: around.view,
            starts: around.starts,
            field,
            asked: StartAsk {
                her: around.her.place,
                drawing,
                mover: None,
                in_sight: false,
            },
        };
        let wanted = asked_for.tiles();
        let walk_from = |start: Cell| {
            if !around.reach.reaches(start, by) {
                return None;
            }
            let walk = walk_home(city, field, start);
            asked_for.is_as_long(&walk, city).then_some(walk)
        };
        let tiles = |start: Cell| city.map.distance_at(field, start);
        if let Some(start) = kept
            && self.starts.is_offered(wanted, start, &among)
            && let Some(walk) = walk_from(start)
        {
            return Some((start, walk, tiles(start)));
        }
        let mut offered = self.starts.offered(wanted, &among);
        if let Some(pinned) = lent.scene.neighbor() {
            // One of the starts the day would draw among, or none: never the nearest in its place.
            let start = city.world_to_tile(pinned);
            let is_one =
                offered.contains(&start) && city.tile_to_world(start).is_equal_approx(pinned);
            let walk = is_one.then(|| walk_from(start)).flatten()?;
            return Some((start, walk, tiles(start)));
        }
        while !offered.is_empty() {
            let last = i64::try_from(offered.len()).expect("few tiles") - 1;
            let drawn = usize::try_from(lent.chance.randi_range(0, last)).expect("one of them");
            let start = offered.remove(drawn);
            if let Some(walk) = walk_from(start) {
                return Some((start, walk, tiles(start)));
            }
        }
        None
    }
}

/// The walk asked for: its length in px, and how long a tile of walk is.
struct Walk {
    px: f64,
    tile: f64,
}

impl Walk {
    fn tiles(&self) -> i64 {
        roundi(self.px / self.tile)
    }

    /// Whether `walk` takes the time asked for, by the ground it covers and not by its tiles.
    fn is_as_long(&self, walk: &[Vec2], city: CityNow<'_>) -> bool {
        let travel = city.map.ground_rule().travel();
        let mut px = 0.0;
        for leg in walk.windows(2) {
            px += travel.length(leg[1] - leg[0]);
        }
        (px - self.px).abs() <= BAND as f64 * self.tile
    }
}

/// The tiles a body stands on today, but for her own door's.
fn standing_but_on(door: Cell, city: CityNow<'_>) -> OrderedSet<Cell> {
    let tiles = city.obstructed_tiles().keys().copied();
    tiles.filter(|tile| *tile != door).collect()
}

/// Whether nothing stands on the tiles of `walk`.
fn is_open(walk: &[Vec2], city: CityNow<'_>) -> bool {
    let door = city.world_to_tile(city.map.doorstep_world_position());
    let standing = standing_but_on(door, city);
    walk.windows(2).all(|leg| {
        let (mut tile, to) = (city.world_to_tile(leg[0]), city.world_to_tile(leg[1]));
        let heading = Cell::new((to.x - tile.x).signum(), (to.y - tile.y).signum());
        while tile != to {
            if standing.has(&tile) {
                return false;
            }
            tile += heading;
        }
        !standing.has(&to)
    })
}

/// Draws the city along the walk and says whether any of it had not been yet.
fn draw_the_ground_along(walk: &[Vec2], lent: &mut Lent<'_, '_, '_>) -> bool {
    let reach = lent.around.draw.draw_ahead();
    let mut drew = false;
    let mut draw_round = |at: Vec2| {
        drew |= !lent.around.draw.undrawn_within(at, reach).is_empty();
        let ask = SendAsk::TheGroundRound(at, reach);
        lent.task.sender.ask(ask, lent.around);
    };
    for (index, &corner) in walk.iter().enumerate() {
        draw_round(corner);
        let Some(&next) = walk.get(index + 1) else {
            break;
        };
        let mut along = STRIDE;
        while along < corner.distance_to(next) {
            draw_round(corner.move_toward(next, along));
            along += STRIDE;
        }
    }
    drew
}

/// The corners of the walk from `start` to her door, a tile nearer at each step and straight on as long as that is.
fn walk_home(city: CityNow<'_>, field: &[i32], start: Cell) -> Vec<Vec2> {
    let far = |tile: Cell| city.map.distance_at(field, tile);
    let mut corners = vec![city.tile_to_world(start)];
    let mut at = start;
    let mut heading: Option<Cell> = None;
    while far(at) > 0 {
        let nearer = far(at) - 1;
        let leads = |step: &Cell| far(at + *step) == nearer;
        let Some(next) = heading
            .filter(leads)
            .or_else(|| STEPS.into_iter().find(leads))
        else {
            break;
        };
        if heading.is_some_and(|heading| heading != next) {
            corners.push(city.tile_to_world(at));
        }
        heading = Some(next);
        at += next;
    }
    corners.push(city.map.doorstep_world_position());
    corners
}

#[cfg(test)]
mod tests;
