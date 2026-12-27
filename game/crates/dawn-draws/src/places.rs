//! The book of the day's places: every street's three sections and their sidewalks, then the alleys' thirds, the
//! cells of the parks and squares and the junction boxes, and which plan holds which.
//!
//! Replaces `src/events/model/day_locations.gd` and `src/events/model/street_locations.gd`.

use base::floats::{floori, roundi};
use base::{Cell, CellRect, OrderedMap, OrderedSet, StreetId, TileType};
use facts::{CityNow, Corridor, DayWalk, Location, LocationKind, PlanId, Segment, WorldMap as _};
use ports::{LocationId, PlaceBook};
use rows::PlacementView;
use std::cell::OnceCell;

/// Where a street's sections end, as shares of its length: three, the middle one longer on a block of 10 tiles (3, 4
/// and 3), so that a roadblock across the street's middle has a middle to stand in. An alley is split at the same
/// shares.
const SECTION_ENDS: [f64; 3] = [1.0 / 3.0, 2.0 / 3.0, 1.0];

/// The side of an open lot's cells, in tiles: about a section's ground.
const OPEN_CELL: i32 = 4;

/// The places of one street, by their numbers in the book.
#[derive(Clone, Debug, Default)]
struct Street {
    sections: Vec<LocationId>,
    sidewalks: Vec<LocationId>,
}

/// The day's places and who holds each.
#[derive(Clone, Debug, Default)]
pub(crate) struct Book {
    places: Vec<Location>,
    /// The plan each place holds, beside `places`.
    held: Vec<Option<PlanId>>,
    /// The streets in the order laid out.
    streets: Vec<Street>,
    /// Which of `streets` a place is on; none for the ground beyond the streets.
    street_of: Vec<Option<u32>>,
    standing_writes: u64,
    /// Tile to the places whose rect holds it, in the order `holding()` meets them; built at the first ask, since her
    /// walk asks it of every tile on her way each look.
    index: OnceCell<OrderedMap<Cell, Vec<u32>>>,
}

impl Book {
    /// The day's places on `city`, each told its view: for a walk with a corridor every street the city has and the
    /// ground beyond them, for one with none the streets the walk names, each on the route.
    pub(crate) fn of(city: CityNow<'_>, walk: &DayWalk) -> Self {
        match walk.corridor() {
            Some(corridor) => Self::lay_out(city, corridor),
            None => Self::along(city, walk.streets_on_the_walk()),
        }
    }

    fn lay_out(city: CityNow<'_>, corridor: &Corridor) -> Self {
        let mut book = Self::default();
        let segments = city.map.street_segments();
        for segment in &segments {
            book.add_street(city, segment, corridor.view_of(segment));
        }
        for (lot, _) in lots(city, &[TileType::Alley]).iter() {
            book.split_in_three(city, corridor, *lot);
        }
        book.add_cells(city, corridor, &[TileType::Park, TileType::Square]);
        book.add_junction_boxes(city, corridor, &segments);
        book
    }

    /// The streets named, in their order; such a walk stands what it stands on them and on nothing else.
    fn along(city: CityNow<'_>, streets: &[StreetId]) -> Self {
        let mut book = Self::default();
        for key in streets {
            let segment = city
                .map
                .street_network()
                .by_key(*key)
                .copied()
                .expect("a street of the walk is a street of the city");
            book.add_street(city, &segment, PlacementView::OnTheRoute);
        }
        book
    }

    fn push(&mut self, place: Location, street: Option<u32>) -> LocationId {
        let id = LocationId(u32::try_from(self.places.len()).expect("a day has few places"));
        self.places.push(place);
        self.held.push(None);
        self.street_of.push(street);
        id
    }

    /// One street's places: its three sections, then the two sidewalks of each in order along it. A place is not there
    /// today where any tile of its section is closed or on a street held today.
    fn add_street(&mut self, city: CityNow<'_>, segment: &Segment, view: PlacementView) {
        let rect = segment.tile_rect();
        let horizontal = segment.is_horizontal();
        let length = f64::from(if horizontal { rect.size.x } else { rect.size.y });
        let along = if horizontal { Cell::RIGHT } else { Cell::DOWN };
        let lattice = city.map.lattice();
        let mut sections = Vec::new();
        let mut sidewalks = Vec::new();
        let mut start = 0;
        for (index, share) in (0i64..).zip(SECTION_ENDS) {
            let end = roundi(length * share) as i32;
            let size = if horizontal {
                Cell::new(end - start, rect.size.y)
            } else {
                Cell::new(rect.size.x, end - start)
            };
            let whole = CellRect::at(rect.position + along * start, size);
            let available = whole
                .cells()
                .all(|tile| !city.today.is_closed(tile) && !city.is_held_at(tile));
            let located = |tiles: CellRect, kind| {
                Location::new(
                    Some(*segment),
                    index,
                    tiles,
                    city.tile_rect_to_world(tiles).center(),
                    view,
                    available,
                    kind,
                    CellRect::default(),
                )
            };
            sections.push(located(whole, LocationKind::Section));
            for band in lattice.sidewalk_bands(whole, horizontal) {
                sidewalks.push(located(band, LocationKind::Sidewalk));
            }
            start = end;
        }
        let street = u32::try_from(self.streets.len()).expect("a city has few streets");
        let mut held = Street::default();
        for place in sections {
            held.sections.push(self.push(place, Some(street)));
        }
        for place in sidewalks {
            held.sidewalks.push(self.push(place, Some(street)));
        }
        self.streets.push(held);
    }

    /// A place of no street over `tiles`, part of `whole`, told the view of the nearest of its tiles to the routes.
    fn add_ground(
        &mut self,
        city: CityNow<'_>,
        corridor: &Corridor,
        tiles: CellRect,
        section: i64,
        kind: LocationKind,
        whole: CellRect,
    ) {
        let available = tiles.cells().all(|tile| !city.today.is_closed(tile));
        let place = Location::new(
            None,
            section,
            tiles,
            city.tile_rect_to_world(tiles).center(),
            corridor.view_of_ground(tiles),
            available,
            kind,
            whole,
        );
        self.push(place, None);
    }

    /// An alley's three places, split along its longer side.
    fn split_in_three(&mut self, city: CityNow<'_>, corridor: &Corridor, alley: CellRect) {
        let across = alley.size.x >= alley.size.y;
        let along = if across { Cell::RIGHT } else { Cell::DOWN };
        let length = f64::from(if across { alley.size.x } else { alley.size.y });
        let mut start = 0;
        for (index, share) in (0i64..).zip(SECTION_ENDS) {
            let end = roundi(length * share) as i32;
            if end > start {
                let size = if across {
                    Cell::new(end - start, alley.size.y)
                } else {
                    Cell::new(alley.size.x, end - start)
                };
                let tiles = CellRect::at(alley.position + along * start, size);
                self.add_ground(city, corridor, tiles, index, LocationKind::Alley, alley);
            }
            start = end;
        }
    }

    /// The `OPEN_CELL`-tile cells holding any tile of `types`, row by row, each part of the lot of its first such tile.
    fn add_cells(&mut self, city: CityNow<'_>, corridor: &Corridor, types: &[TileType]) {
        let mut lot_of: OrderedMap<Cell, CellRect> = OrderedMap::new();
        for (lot, tiles) in lots(city, types).iter() {
            for tile in tiles {
                lot_of.insert(*tile, *lot);
            }
        }
        let side = f64::from(OPEN_CELL);
        let mut cells: OrderedSet<Cell> = OrderedSet::new();
        for kind in types {
            for tile in city.tiles_of_type(*kind) {
                cells.insert(Cell::new(
                    floori(f64::from(tile.x) / side) as i32,
                    floori(f64::from(tile.y) / side) as i32,
                ));
            }
        }
        let mut keys: Vec<Cell> = cells.iter().copied().collect();
        keys.sort_by_key(|cell| (cell.y, cell.x));
        for cell in keys {
            let rect = CellRect::at(cell * OPEN_CELL, Cell::new(OPEN_CELL, OPEN_CELL));
            let lot = rect
                .cells()
                .find_map(|tile| lot_of.get(&tile).copied())
                .unwrap_or(rect);
            self.add_ground(city, corridor, rect, 0, LocationKind::Open, lot);
        }
    }

    /// Each junction box a street of the day meets, one place each, row by row. A box no street meets, inside a calm
    /// area that absorbed its streets, is that area's ground.
    fn add_junction_boxes(&mut self, city: CityNow<'_>, corridor: &Corridor, segments: &[Segment]) {
        let mut boxes: OrderedSet<Cell> = OrderedSet::new();
        for segment in segments {
            let key = segment.key();
            boxes.insert(key.junction);
            let step = if key.runs_up { Cell::DOWN } else { Cell::RIGHT };
            boxes.insert(key.junction + step);
        }
        let mut keys: Vec<Cell> = boxes.iter().copied().collect();
        keys.sort_by_key(|cell| (cell.y, cell.x));
        for junction in keys {
            let box_rect = city.map.lattice().box_rect(junction);
            self.add_ground(
                city,
                corridor,
                box_rect,
                0,
                LocationKind::Junction,
                box_rect,
            );
        }
    }

    pub(crate) fn place(&self, id: LocationId) -> &Location {
        &self.places[id.0 as usize]
    }

    /// The places of the street `id` is on; none off the streets.
    fn street_of(&self, id: LocationId) -> Option<&Street> {
        let line = self.street_of[id.0 as usize]?;
        Some(&self.streets[line as usize])
    }

    /// A section of a street and its two sidewalks, which go where it goes.
    fn with_its_sidewalks(&self, section: LocationId) -> Vec<LocationId> {
        let beside = self.street_of(section).into_iter().flat_map(|street| {
            let sidewalks = street.sidewalks.iter().copied();
            sidewalks.filter(|one| self.place(*one).shares_a_section_with(self.place(section)))
        });
        std::iter::once(section).chain(beside).collect()
    }

    /// The section takes `plan`, its two sidewalks with it.
    fn take_section(&mut self, section: LocationId, plan: PlanId) {
        for id in self.with_its_sidewalks(section) {
            self.take(id, plan);
        }
    }

    fn take(&mut self, id: LocationId, plan: PlanId) {
        self.places[id.0 as usize].take(plan);
        self.held[id.0 as usize] = Some(plan);
    }

    /// Dawn gives `id` away, as `take_one` marks a place: a section goes with its sidewalks, and a sidewalk closes its
    /// section.
    fn give_away(&mut self, id: LocationId, mut take_one: impl FnMut(&mut Self, LocationId)) {
        self.standing_writes += 1;
        let kind = self.place(id).kind();
        if kind == LocationKind::Section && self.street_of(id).is_some() {
            for one in self.with_its_sidewalks(id) {
                take_one(self, one);
            }
        } else {
            take_one(self, id);
            if kind == LocationKind::Sidewalk {
                self.close_the_section_of(id);
            }
        }
    }

    /// The section of a sidewalk a phase has filled is drawn as the empty event: an event that spans the street would
    /// take the whole section over the sidewalk's own.
    fn close_the_section_of(&mut self, sidewalk: LocationId) {
        let Some(street) = self.street_of(sidewalk) else {
            return;
        };
        for section in street.sections.clone() {
            let place = self.place(section);
            if self.place(sidewalk).shares_a_section_with(place)
                && !place.is_drawn()
                && !place.is_taken()
            {
                self.places[section.0 as usize].record(None);
            }
        }
    }

    /// Every place in the order `holding()` meets them: each street's sidewalks and sections, then the ground beyond.
    fn sidewalks_first(&self) -> impl Iterator<Item = LocationId> {
        let on_streets = self
            .streets
            .iter()
            .flat_map(|street| street.sidewalks.iter().chain(&street.sections))
            .copied();
        let count = u32::try_from(self.places.len()).expect("a day has few places");
        let beyond = (0..count)
            .map(LocationId)
            .filter(|id| self.street_of[id.0 as usize].is_none());
        on_streets.chain(beyond)
    }

    fn index_every_tile(&self) -> OrderedMap<Cell, Vec<u32>> {
        let mut index: OrderedMap<Cell, Vec<u32>> = OrderedMap::new();
        for id in self.sidewalks_first() {
            for tile in self.place(id).tiles().cells() {
                index.get_or_insert_with(tile, Vec::new).push(id.0);
            }
        }
        index
    }
}

impl PlaceBook for Book {
    fn holding(&self, tile: Cell, kind: TileType) -> Option<LocationId> {
        let index = self.index.get_or_init(|| self.index_every_tile());
        index
            .get(&tile)?
            .iter()
            .map(|line| LocationId(*line))
            .find(|id| self.place(*id).takes(kind))
    }

    fn all(&self) -> Vec<LocationId> {
        let count = u32::try_from(self.places.len()).expect("a day has few places");
        (0..count).map(LocationId).collect()
    }

    fn open(&self) -> Vec<LocationId> {
        self.sidewalks_first()
            .filter(|id| self.place(*id).is_open())
            .collect()
    }

    fn sections_in(&self, view: PlacementView) -> Vec<LocationId> {
        self.streets
            .iter()
            .flat_map(|street| &street.sections)
            .copied()
            .filter(|id| {
                let section = self.place(*id);
                section.view() == view && section.is_available() && !section.is_taken()
            })
            .collect()
    }

    fn get(&self, id: LocationId) -> Option<&Location> {
        self.places.get(id.0 as usize)
    }

    fn held_by(&self, id: LocationId) -> Option<PlanId> {
        self.held.get(id.0 as usize).copied().flatten()
    }

    fn record(&mut self, id: LocationId, plan: Option<PlanId>) {
        // An event drawn into a section spans the street or drives its carriageway, and takes the sidewalks with it.
        if let Some(plan) = plan
            && self.place(id).kind() == LocationKind::Section
        {
            self.take_section(id, plan);
        }
        self.places[id.0 as usize].record(plan);
        if plan.is_some() {
            self.held[id.0 as usize] = plan;
        }
    }

    fn assign(&mut self, id: LocationId, plan: PlanId) {
        self.give_away(id, |book, one| book.take(one, plan));
    }

    fn hold_for_the_wall(&mut self, id: LocationId) {
        self.give_away(id, |book, one| {
            book.places[one.0 as usize].take_for_the_wall();
        });
    }

    fn take_for_her_walk(&mut self, id: LocationId, plan: PlanId) {
        self.standing_writes += 1;
        self.places[id.0 as usize].take_for_her_walk(plan);
        self.held[id.0 as usize] = Some(plan);
    }

    fn give_back(&mut self, id: LocationId, plan: PlanId) {
        self.standing_writes += 1;
        self.places[id.0 as usize].give_back(plan);
        if self.held[id.0 as usize] == Some(plan) {
            self.held[id.0 as usize] = None;
        }
    }

    fn standing_writes(&self) -> u64 {
        self.standing_writes
    }
}

/// The connected pieces of `city` made of `kinds`, each by the rect round it, with its tiles: the alleys, or the parks
/// and squares. In the order the city meets their first tiles, kind by kind.
fn lots(city: CityNow<'_>, kinds: &[TileType]) -> OrderedMap<CellRect, Vec<Cell>> {
    let mut seen: OrderedSet<Cell> = OrderedSet::new();
    let mut found = OrderedMap::new();
    for kind in kinds {
        for start in city.tiles_of_type(*kind) {
            if !seen.insert(*start) {
                continue;
            }
            let mut rect = CellRect::at(*start, Cell::new(1, 1));
            let mut tiles = vec![*start];
            let mut queue = vec![*start];
            while let Some(at) = queue.pop() {
                rect = rect.expand(at).expand(at + Cell::new(1, 1));
                for step in [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN] {
                    let next = at + step;
                    if !seen.has(&next)
                        && city.in_bounds(next)
                        && kinds.contains(&city.tile_at(next))
                    {
                        seen.insert(next);
                        tiles.push(next);
                        queue.push(next);
                    }
                }
            }
            found.insert(rect, tiles);
        }
    }
    found
}

#[cfg(test)]
pub(crate) mod tests_support;

#[cfg(test)]
mod tests;
