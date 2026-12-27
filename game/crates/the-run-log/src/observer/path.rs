//! The ground under her: the day's corridor, the road and the calm ground.

use super::Walk;
use crate::Book;
use crate::session::{tenth, whole};
use base::{Cell, StreetKind, TileType, run_trace};
use facts::Tile;

/// A stretch on the road longer than this was no crossing.
const ROAD_LINGER: f64 = 2.5;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Side {
    On,
    Off,
    /// Calm ground: a destination and no choice of route.
    Away,
}

/// Whether she walks the day's routes.
#[derive(Debug, Default)]
pub(super) struct Corridor {
    side: Option<Side>,
    since: f64,
    last: f64,
    on: f64,
    off: f64,
    away: f64,
    branches: Vec<i64>,
    /// The day has routes at all.
    has_routes: bool,
}

impl Corridor {
    pub(super) fn watch(&mut self, book: &mut Book, walk: &Walk<'_>) {
        let (Some(city), Some(streets)) = (walk.city, walk.streets) else {
            return;
        };
        let Some(tree) = streets.routes() else { return };
        self.has_routes = true;
        let now = book.clock();
        let tile = walk.world.world_to_tile(walk.her.place);
        let side = if Tile::is_calm(city.tile_at(tile)) {
            Side::Away
        } else if tree.corridor().depth(tile) == 0 {
            Side::On
        } else {
            Side::Off
        };
        if side == Side::On {
            self.branch(book, tile, tree.branches_on(tile));
        } else {
            self.branches.clear();
        }
        if let Some(before) = self.side {
            if side != before {
                let way = match side {
                    Side::On => "onto",
                    Side::Off => "off",
                    Side::Away => "away from",
                };
                let was = match before {
                    Side::On => "on",
                    Side::Off => "off",
                    Side::Away => "away",
                };
                let text = format!(
                    "{way} the corridor at {}, after {}s {was} it",
                    run_trace::tile(tile),
                    tenth(now - self.since)
                );
                book.note("path", &text);
                self.since = now;
            }
            self.add(before, now - self.last);
        }
        self.side = Some(side);
        self.last = now;
    }

    fn add(&mut self, side: Side, seconds: f64) {
        match side {
            Side::On => self.on += seconds,
            Side::Off => self.off += seconds,
            Side::Away => self.away += seconds,
        }
    }

    /// Leaving one strand of the corridor for another that shares no branch with it.
    fn branch(&mut self, book: &mut Book, tile: Cell, branches: Vec<i64>) {
        if branches.is_empty() || branches == self.branches {
            return;
        }
        let shares = branches.iter().any(|one| self.branches.contains(one));
        if !self.branches.is_empty() && !shares {
            let text = format!(
                "switched routes at {}, branch {:?} -> {branches:?}",
                run_trace::tile(tile),
                self.branches
            );
            book.note("path", &text);
        }
        self.branches = branches;
    }

    /// Where the day was spent, at its end.
    pub(super) fn flush(&mut self, book: &mut Book) {
        if !self.has_routes {
            return;
        }
        if let Some(side) = self.side {
            self.add(side, book.clock() - self.last);
            self.last = book.clock();
        }
        let streets = self.on + self.off;
        let share = 100.0 * self.on / base::floats::maxf(streets, 0.001);
        let text = format!(
            "{}% of her street time on the corridor ({}s on, {}s off, {}s off the streets)",
            whole(share),
            tenth(self.on),
            tenth(self.off),
            tenth(self.away)
        );
        book.note("path", &text);
    }
}

/// Steps into the road, stretches on it, and calm ground come to and left.
#[derive(Debug, Default)]
pub(super) struct Ground {
    was_calm: bool,
    calm_lot: Cell,
    was_road: bool,
    road_since: f64,
    road_from: Cell,
    carriageway: f64,
}

impl Ground {
    /// What she stands on as the walk begins.
    pub(super) fn start(&mut self, walk: &Walk<'_>) {
        let here = walk.her.place;
        self.road_from = walk.world.world_to_tile(here);
        self.calm_lot = Cell::new(-1, -1);
        let Some(city) = walk.city else { return };
        self.was_calm = city.is_calm_zone(here);
        if self.was_calm {
            self.calm_lot = city.map.lot_holding(here);
        }
        self.was_road = Tile::is_road(city.tile_type_at_world(here));
    }

    pub(super) fn watch(&mut self, book: &mut Book, walk: &Walk<'_>, delta: f64) {
        let Some(city) = walk.city else { return };
        let here = walk.her.place;
        let kind = city.tile_type_at_world(here);
        let is_road = Tile::is_road(kind);
        if is_road {
            if !self.was_road {
                self.road_since = book.clock();
                self.road_from = walk.world.world_to_tile(here);
                self.carriageway = 0.0;
                let place = if kind == TileType::Crossing {
                    let up = city.map.lattice().up();
                    let is_vertical = up.is_road(up.offset_at(i64::from(self.road_from.x)));
                    let street = city.map.street_kind_at(is_vertical, self.road_from);
                    if street == StreetKind::Main {
                        "at a signalled crossing"
                    } else {
                        "at a zebra"
                    }
                } else {
                    "mid-block"
                };
                let from = run_trace::tile(self.road_from);
                book.note(
                    "cross",
                    &format!("stepped into the road at {from}, {place}"),
                );
            }
            if kind == TileType::Road {
                self.carriageway += delta;
            }
        } else if self.was_road {
            self.flush_road(book, walk);
        }
        self.was_road = is_road;

        let is_calm = city.is_calm_zone(here);
        if is_calm != self.was_calm {
            if is_calm {
                self.calm_lot = city.map.lot_holding(here);
            }
            let plans = city.map.plans_by_block();
            let what = run_trace::purpose(walk.arcs.purpose_of(plans, self.calm_lot));
            let (entry, verb) = if is_calm {
                ("calm", "entered")
            } else {
                ("left", "left")
            };
            let text = format!(
                "{verb} {what} {}, sleep {}",
                run_trace::tile(self.calm_lot),
                whole(walk.baby.sleepiness)
            );
            book.note(entry, &text);
        }
        self.was_calm = is_calm;
    }

    /// A stretch on the road, written where it was longer than crossing takes: as she steps off, and as the day ends
    /// while she is still on it.
    pub(super) fn flush_road(&mut self, book: &mut Book, walk: &Walk<'_>) {
        if !self.was_road || walk.city.is_none() {
            return;
        }
        let stayed = book.clock() - self.road_since;
        if stayed < ROAD_LINGER {
            return;
        }
        let text = format!(
            "{}s on the road ({}s of it carriageway), {} -> {}",
            tenth(stayed),
            tenth(self.carriageway),
            run_trace::tile(self.road_from),
            walk.tile(walk.her.place)
        );
        book.note("road", &text);
        self.was_road = false;
    }
}
