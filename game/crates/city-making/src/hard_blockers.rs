//! What stands in the streets for the whole run: dead ends and large buildings. A day's closures cut the city anew each
//! morning; these are what she learns.

use crate::calm_ground::is_too_near_the_home;
use crate::purposes::single;
use crate::shuffle::shuffle;
use crate::street_kinds::touches_a_precinct;
use crate::zones::seal_the_stubs;
use crate::{CellSet, CityPins, Pieces, PinnedDeadEnd, Purposes, StreetSet, power_station};
use base::{BlockPurpose, Cell, CellRect, Random, StreetId, StreetKind, TileType, tuning, words};
use facts::{BlockLayout, BlockPlan, BlockSide, CalmArea, CityDraft, CityMap, RouteTree, Segment};
use ports::CityChecks;

/// The fewest dead ends of a city: enough that it has a shape somebody could describe, and few enough that it is no maze.
const MIN_CUL_DE_SACS: i64 = 4;

/// How deep the wall across a dead end is at the least, in tiles: one is a line and no building.
const CUL_DE_SAC_WALL_TILES: i64 = 2;

/// The fewest and the most large buildings of a city, its power station among them. One is a landmark, and five are none.
const MIN_BIG_BUILDINGS: i64 = 1;
const MAX_BIG_BUILDINGS: i64 = 2;

/// Places the dead ends and then the large buildings.
///
/// **They are placed against a tree**: a witness that reaches every calm area the run will ever use, so that what takes no
/// street off it cuts none of them off. It is grown once, on the city before anything was taken. On the first day all the
/// calm there will ever be is there, since a block's arc only takes calm away.
pub(crate) fn place(
    city: &mut CityDraft,
    purposes: &mut Purposes,
    pieces: &mut Pieces,
    draws: &mut Random,
    pins: &CityPins,
    checks: &dyn CityChecks,
) {
    let now = city.so_far();
    let areas = now.calm_areas();
    if areas.is_empty() {
        return;
    }
    let calm = now
        .today
        .calm_blocks_now()
        .iter()
        .flat_map(|anchor| now.map.lot_blocks(*anchor).cells())
        .collect();
    let mut blockers = Blockers {
        kept: Kept {
            home: *now.map.home_street(),
            witness: checks.runs_routes(now),
            areas,
            calm,
        },
        city,
        purposes,
        pieces,
    };
    blockers.place_dead_ends(draws, pins.dead_ends.as_deref());
    blockers.place_big_buildings(draws, pins.power_station, checks);
}

/// What nothing that is placed for good may touch.
pub(crate) struct Kept {
    /// The street outside her door.
    pub(crate) home: Segment,
    pub(crate) areas: Vec<CalmArea>,
    pub(crate) witness: RouteTree,
    /// Every block of every calm lot, so four for a zone of four: what matters is ground she could step onto.
    pub(crate) calm: CellSet,
}

/// The city while its hard blockers are placed, for one call.
pub(crate) struct Blockers<'a> {
    pub(crate) city: &'a mut CityDraft,
    pub(crate) purposes: &'a mut Purposes,
    pub(crate) pieces: &'a mut Pieces,
    pub(crate) kept: Kept,
}

impl Kept {
    /// Whether either block beside `street` is calm ground. The way in to a park is a street, and with a park beside it a dead
    /// end is a doorway: she walks in and steps out sideways.
    fn runs_beside_calm(&self, street: &Segment) -> bool {
        let StreetId { junction, runs_up } = street.key();
        let across = if runs_up { Cell::LEFT } else { Cell::UP };
        self.calm.has(&junction) || self.calm.has(&(junction + across))
    }

    /// Whether `street` may be taken for good, as far as a dead end and a large building ask the same: it is there, is not the
    /// one outside her door, is not on the witness, has no calm beside it, and is no main road and no precinct.
    fn may_go(&self, map: &CityMap, street: &Segment) -> bool {
        let key = street.key();
        map.has_street(key)
            && key != self.home.key()
            && !self.witness.is_on_the_tree(key)
            && !self.runs_beside_calm(street)
            && map.street_kind_at(!street.is_horizontal(), street.tile_rect().center())
                == StreetKind::Ordinary
    }
}

impl Blockers<'_> {
    /// Whether every calm area the run will use can still be walked to. It is asked for a way and not for two: a dead end takes
    /// one of an area's ways in, and dead ends are the point. A day may be bad and a run may not be lost before it begins.
    pub(crate) fn the_calm_survives(&self) -> bool {
        let now = self.city.so_far();
        let blocked = now.blocked_segments(&StreetSet::new());
        let network = now.map.street_network();
        self.kept
            .areas
            .iter()
            .all(|area| network.route_count(&self.kept.home, &area.access, &blocked, 1) >= 1)
    }

    /// Takes `street` out of the lattice where the calm survives it, and says whether it did.
    pub(crate) fn take_the_street(&mut self, street: StreetId) -> bool {
        self.city.mark_street_absent(street);
        let survives = self.the_calm_survives();
        if !survives {
            self.city.restore_street(street);
        }
        survives
    }

    // Dead ends.

    fn place_dead_ends(&mut self, draws: &mut Random, pinned: Option<&[PinnedDeadEnd]>) {
        let mut wanted = draws.randi_range(MIN_CUL_DE_SACS, tuning::MAX_CUL_DE_SACS);
        let mut candidates = self.dead_end_candidates(draws);
        let pinned = pinned.unwrap_or_default();
        for pin in pinned {
            if !candidates.iter().any(|street| street.key() == pin.street) {
                let street = words::street(pin.street);
                self.city
                    .note_diagnostic(&format!("dead_end.ineligible:{street}"));
            }
        }
        let end_of = |street: StreetId| {
            let pin = pinned.iter().rfind(|pin| pin.street == street);
            pin.map(|pin| pin.at_a)
        };
        if !pinned.is_empty() {
            candidates = the_pinned_first(&candidates, pinned);
            let streets: StreetSet = pinned.iter().map(|pin| pin.street).collect();
            wanted = wanted.max(streets.len() as i64);
        }
        let mut made = 0;
        for street in candidates {
            if made >= wanted {
                break;
            }
            let (key, pinned_end) = (street.key(), end_of(street.key()));
            if self.take_the_street(key) {
                let wall = self.wall_off_one_end(&street, draws, pinned_end);
                self.city.record_built_over(key, wall);
                made += 1;
            } else if pinned_end.is_some() {
                let street = words::street(key);
                self.city
                    .note_diagnostic(&format!("dead_end.calm_unreachable:{street}"));
            }
        }
    }

    /// Every street that may be a dead end, in the drawn order they are tried in: those that may go, but for what the tutorial
    /// keeps.
    fn dead_end_candidates(&self, draws: &mut Random) -> Vec<Segment> {
        let map = self.city.laid();
        let ground = map.tutorial_ground();
        let mut found: Vec<Segment> = map
            .street_network()
            .segments()
            .iter()
            .filter(|street| self.kept.may_go(map, street))
            .filter(|street| !ground.is_some_and(|ground| ground.marks(street.key())))
            .copied()
            .collect();
        shuffle(&mut found, draws);
        found
    }

    /// Builds the wall at one end of `street`, a drawn one, and gives back its tiles. With no wall it would be a hole in the
    /// map and no street that stops: she walks in and has to come back out.
    ///
    /// The wall reaches into the street and not into the junction, which keeps its crossings and its lights.
    fn wall_off_one_end(
        &mut self,
        street: &Segment,
        draws: &mut Random,
        pinned_end: Option<bool>,
    ) -> CellRect {
        let drawn = draws.randf() < 0.5;
        let at_a = pinned_end.unwrap_or(drawn);
        let mut wall = street.mouth_rect(at_a);
        let least = self.city.laid().least_building_rows();
        let into = dead_end_wall_tiles(street.is_horizontal(), least) as i32 - 1;
        let along = if street.is_horizontal() {
            Cell::RIGHT
        } else {
            Cell::DOWN
        };
        if !at_a {
            wall.position -= along * into;
        }
        wall.size += along * into;
        self.city.fill_rect(wall, TileType::Building);
        self.city.add_building_lot(wall);
        seal_the_stubs(self.city, wall);
        wall
    }

    // Large buildings.

    /// Places the large buildings: two blocks each, with the street between them built over. The power station is one of the
    /// number drawn and comes last, since where it may stand depends on every other street that is gone.
    ///
    /// They are blocks turned solid late, since the witness they are placed against needs the parks carved.
    fn place_big_buildings(
        &mut self,
        draws: &mut Random,
        pinned: Option<crate::PinnedStation>,
        checks: &dyn CityChecks,
    ) {
        let wanted = draws.randi_range(MIN_BIG_BUILDINGS, MAX_BIG_BUILDINGS);
        let mut pool = self.big_building_candidates(draws);
        let mut made = 0;
        for pair in &pool {
            if made >= wanted - 1 {
                break;
            }
            if pinned.is_some_and(|station| pair.intersects(station.blocks)) {
                continue;
            }
            // Asked again, since the pool is older than what was placed from it.
            let Some(between) = self.street_of_a_free_pair(*pair) else {
                continue;
            };
            if self.take_the_street(between.key()) {
                self.make_solid(*pair, &between);
                made += 1;
            }
        }
        if let Some(station) = pinned {
            pool = vec![station.blocks];
        }
        power_station::place(
            self,
            &pool,
            pinned.map(|station| station.door_block),
            checks,
        );
        if let Some(station) = pinned {
            let map = self.city.laid();
            let door = power_station::door_rect(station.door_block, map.lattice());
            if map.power_station_blocks() != station.blocks {
                self.city.note_diagnostic("power_station.ineligible");
            } else if map.power_station_door_tiles() != door {
                self.city.note_diagnostic("power_station.door_ineligible");
            }
        }
    }

    /// Every pair of blocks that may be one building, in the drawn order they are tried in. A block is offered with the one to
    /// its east and the one to its south, so each pair is there once.
    fn big_building_candidates(&self, draws: &mut Random) -> Vec<CellRect> {
        let inner = CellRect::at(Cell::ONE, tuning::CITY_BLOCKS - Cell::ONE * 2);
        let mut found: Vec<CellRect> = inner
            .cells()
            .flat_map(|block| {
                [Cell::new(2, 1), Cell::new(1, 2)].map(|size| CellRect::at(block, size))
            })
            .filter(|pair| self.street_of_a_free_pair(*pair).is_some())
            .collect();
        shuffle(&mut found, draws);
        found
    }

    /// The street between the two blocks of `pair`, where a building may stand over both and it: inside the outer ring of
    /// blocks, not near the home, on no precinct, on two lots of one block that are neither calm nor the tutorial's nor a
    /// building like it already, and with a street between them that may go.
    pub(crate) fn street_of_a_free_pair(&self, pair: CellRect) -> Option<Segment> {
        let map = self.city.laid();
        let (end, city) = (pair.end(), tuning::CITY_BLOCKS);
        if end.x > city.x - 1
            || end.y > city.y - 1
            || is_too_near_the_home(pair, map.lattice())
            || touches_a_precinct(map, map.lattice().blocks_rect(pair))
        {
            return None;
        }
        let ground = map.tutorial_ground();
        let is_taken = |block: Cell| {
            let is_no_ground = |purpose: &BlockPurpose| {
                BlockPlan::is_calm(*purpose) || *purpose == BlockPurpose::BigBuilding
            };
            ground.is_some_and(|ground| ground.claims(block))
                || map.lot_blocks(block) != single(block)
                || self.purposes.get(&block).is_some_and(is_no_ground)
        };
        if pair.cells().any(is_taken) {
            return None;
        }
        let between = street_between(map, pair)?;
        let may_go = self.kept.may_go(map, &between) && !map.is_hard_blocker(between.key());
        may_go.then_some(between)
    }

    /// Makes one mass of two carved blocks and the street `between` them. What was cut into them is gone, and the one rect of
    /// the whole stands for both, so that no seam is left where the street was.
    pub(crate) fn make_solid(&mut self, pair: CellRect, between: &Segment) {
        for block in pair.cells() {
            self.purposes.insert(block, BlockPurpose::BigBuilding);
            self.city
                .plan_block(block, BlockPlan::of(BlockPurpose::BigBuilding));
            // With nothing carved no later day paints anything here.
            self.city.carve_block(block, BlockLayout::new());
            self.pieces.insert(block, Vec::new());
        }
        self.city.add_big_building(pair);
        let mass = self.city.laid().lattice().blocks_rect(pair);
        self.city.fill_rect(mass, TileType::Building);
        self.pieces.insert(pair.position, vec![mass]);
        self.city
            .record_built_over(between.key(), between.tile_rect());
        seal_the_stubs(self.city, mass);
    }
}

/// `candidates` with the pinned ones before the others, in the order they are pinned.
fn the_pinned_first(candidates: &[Segment], pinned: &[PinnedDeadEnd]) -> Vec<Segment> {
    let is_pinned = |street: &Segment| pinned.iter().any(|pin| pin.street == street.key());
    let find = |pin: &PinnedDeadEnd| candidates.iter().find(|street| street.key() == pin.street);
    let others = candidates.iter().filter(|street| !is_pinned(street));
    pinned
        .iter()
        .filter_map(find)
        .chain(others)
        .copied()
        .collect()
}

/// How deep the wall across a dead end is: on a street that runs up the screen as many rows as a building needs.
fn dead_end_wall_tiles(is_horizontal: bool, least: i64) -> i64 {
    if is_horizontal {
        CUL_DE_SAC_WALL_TILES
    } else {
        CUL_DE_SAC_WALL_TILES.max(least)
    }
}

/// The one street between the two blocks of `pair`: the farther one's own to the west or the north.
fn street_between(map: &CityMap, pair: CellRect) -> Option<Segment> {
    let far = pair.end() - Cell::ONE;
    let side = if pair.size.x == 2 {
        BlockSide::West
    } else {
        BlockSide::North
    };
    map.street_network().beside_block(far, side).copied()
}

#[cfg(test)]
mod tests;
