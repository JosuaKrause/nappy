//! The ways through the building, tile by tile: the way out, the run down the stairs, the basement's corridor. Replaces the
//! part of `src/interior/interior_map_plan.gd` under "places and walks".

use crate::building::Building;
use crate::layout::Part;
use base::{Cell, CellRect, OrderedMap, OrderedSet, Vec2};
use facts::WorldMap;
use facts::map::tiles::{InteriorTile, InteriorTileKind as Kind};

/// How far inside the middle of a landing the man who runs through runs, in tiles, on the side its flights leave from: the
/// shorter way round, and still within his reach of her wherever she stands on it.
const LANDING_RUN_INSIDE: f64 = 0.25;

impl Building {
    /// **The way out, from `from` to the exit**, as the legs it is walked in: each a walk inside one part that ends on a
    /// door's tile, where the next begins where that door puts her down, and the last on the exit. The fewest tiles, on no
    /// door but the one a leg ends on, since a door under her feet takes her, and on none of `keep_off`, as the fire's
    /// tile is. Empty where there is no way out.
    pub fn way_out(&self, from: Cell, keep_off: &OrderedSet<Cell>) -> Vec<Vec<Cell>> {
        let exit = self.plan.exit;
        let mut places = vec![from, exit];
        places.extend(self.plan.doors.iter().map(|door| door.tile));
        let mut shut = keep_off.clone();
        for door in &self.plan.doors {
            shut.insert(door.tile);
        }
        shut.insert(exit);
        let mut cost: OrderedMap<Cell, usize> = OrderedMap::new();
        cost.insert(from, 0);
        let mut came: OrderedMap<Cell, (Cell, Vec<Cell>)> = OrderedMap::new();
        let mut settled = OrderedSet::new();
        loop {
            let mut nearest: Option<(Cell, usize)> = None;
            for place in places.iter().filter(|place| !settled.has(*place)) {
                if let Some(cost) = cost.get(place)
                    && nearest.is_none_or(|(_, least)| *cost < least)
                {
                    nearest = Some((*place, *cost));
                }
            }
            let Some((here, so_far)) = nearest else {
                return Vec::new();
            };
            if here == exit {
                break;
            }
            settled.insert(here);
            let sets_off_at = if here == from {
                here
            } else {
                let leads_to = self.plan.door_on(here).map(|door| door.leads_to);
                let Some(other) = leads_to.and_then(|id| self.plan.door(id)) else {
                    continue;
                };
                self.world_to_tile(self.comes_out_at(other))
            };
            for place in &places {
                if *place == sets_off_at
                    || settled.has(place)
                    || Part::at(*place) != Part::at(sets_off_at)
                {
                    continue;
                }
                let leg = self.walk(sets_off_at, *place, &shut);
                if leg.is_empty() {
                    continue;
                }
                let total = so_far + leg.len();
                if cost.get(place).is_none_or(|known| total < *known) {
                    cost.insert(*place, total);
                    came.insert(*place, (here, leg));
                }
            }
        }
        let mut legs = Vec::new();
        let mut at = exit;
        while at != from {
            let Some((before, leg)) = came.get(&at) else {
                break;
            };
            legs.push(leg.clone());
            at = *before;
        }
        legs.reverse();
        legs
    }

    /// The fewest tiles from one to the other, both of them included, on none of `shut` but those two; empty where there
    /// is no walk. From corner to corner too, since a flight of stairs goes down so.
    fn walk(&self, from: Cell, to: Cell, shut: &OrderedSet<Cell>) -> Vec<Cell> {
        let mut before = OrderedMap::new();
        before.insert(from, from);
        let mut open = vec![from];
        let mut next_open = 0;
        while let Some(tile) = open.get(next_open).copied() {
            next_open += 1;
            if tile == to {
                break;
            }
            for next in (-1..=1).flat_map(|dx| (-1..=1).map(move |dy| tile + Cell::new(dx, dy))) {
                if before.has(&next) || !self.is_walkable(next) || (next != to && shut.has(&next)) {
                    continue;
                }
                before.insert(next, tile);
                open.push(next);
            }
        }
        let mut walk = Vec::new();
        let mut at = to;
        while let Some(previous) = before.get(&at) {
            walk.push(at);
            if at == from {
                break;
            }
            at = *previous;
        }
        walk.reverse();
        walk
    }

    fn shortest_walk(&self, from: Cell, to: Cell) -> Vec<Cell> {
        self.walk(from, to, &OrderedSet::new())
    }

    /// **The line somebody takes who runs down the right stairs from the top**, past her door in the middle and on to the
    /// lobby's landing. Each flight on its middle line, and the landing below her door along its inner side, so there is no
    /// edge, no corner and no doorway for her to stand in while he goes by. It ends on the lobby's landing and not in the
    /// lobby's door, whose tile stays out of his reach.
    pub(crate) fn run_down_the_right_stairs(&self) -> Vec<Vec2> {
        let top = self.plan.start_of(Part::StairwellRight);
        let doors = [
            "stairwell_right:landing_first",
            "stairwell_right:landing_lobby",
        ];
        let [Some(past), Some(lobby)] = doors.map(|id| self.plan.door(id)) else {
            return Vec::new();
        };
        let above = self.down_the_flights(&self.shortest_walk(top, past.tile));
        let below = self.down_the_flights(&self.shortest_walk(
            self.foot_tile_of_the_landing(past.tile),
            self.foot_tile_of_the_landing(lobby.tile),
        ));
        let (Some(last_above), Some(first_below)) = (above.last(), below.first()) else {
            return Vec::new();
        };
        let middle = self.tile_to_world(past.tile);
        let toward = if last_above.x() < middle.x() {
            Cell::LEFT
        } else {
            Cell::RIGHT
        };
        let inside = middle
            .lerp(self.tile_to_world(past.tile + toward), LANDING_RUN_INSIDE)
            .x();
        let turns = [
            Vec2::new(inside, last_above.y()),
            Vec2::new(inside, first_below.y()),
        ];
        let lowest = self.foot_tile_of_the_landing(lobby.tile);
        let foot = (self.tile_to_world(lowest) + self.tile_to_world(lowest + Cell::UP)) * 0.5;
        let mut line = vec![self.tile_to_world(top)];
        line.extend(&above);
        line.extend(turns);
        line.extend(&below);
        line.push(foot);
        line
    }

    /// The tiles of `walk` that are stairs, each as the point of its flight's middle line.
    fn down_the_flights(&self, walk: &[Cell]) -> Vec<Vec2> {
        let slope = |tile: Cell| InteriorTile::flight_direction(self.plan.kind_at(tile));
        walk.iter()
            .filter(|tile| slope(**tile) != 0)
            .map(|tile| {
                let at = self.tile_to_world(*tile);
                [Cell::DOWN, Cell::UP]
                    .into_iter()
                    .find(|side| slope(*tile + *side) == slope(*tile))
                    .map_or(at, |side| (at + self.tile_to_world(*tile + side)) * 0.5)
            })
            .collect()
    }

    /// The lowest tile of the landing below the door on `door`.
    fn foot_tile_of_the_landing(&self, door: Cell) -> Cell {
        let mut lowest = door;
        while self.plan.kind_at(lowest + Cell::DOWN) == Kind::StairwellFloor {
            lowest += Cell::DOWN;
        }
        lowest
    }

    /// The basement's corridor from its stair to the exit. It has no branch, so whatever stands on it is passed.
    pub(crate) fn basement_walk(&self) -> Vec<Cell> {
        self.plan
            .door("basement:entry")
            .map_or_else(Vec::new, |entry| {
                self.shortest_walk(entry.tile, self.plan.exit)
            })
    }

    /// The ground of the right stairs, landings and all.
    pub(crate) fn right_stairs(&self) -> CellRect {
        CellRect::at(Part::StairwellRight.origin(), crate::layout::STAIRWELL_SIZE)
    }
}

#[cfg(test)]
mod tests;
