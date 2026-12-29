//! Which tiles a row may stand on today, and how many times over the day offers each.
//!
//! Replaces `src/events/model/row_ground.gd`. One ground lives one walk and holds the city as the dawn left it, since
//! nothing it reads moves inside one. **An answer is kept under the question and not under the row**: nearly every row asks
//! the same one, and an answer once made is lent for as long as the ground lives.

use base::floats::minf;
use base::{BlockerRole, Cell, CellRect, StreetKind, StreetSide, TileType, Vec2, tuning};
use facts::{CityMap, CityNow, Corridor, Today, WorldMap, a_mast_may_stand, ends_at_its_corners};
use ports::{FrontStop, GroundForRows, GroundWeights, is_short_of_road};
use rows::event_rules::WALL_WORTH_OF_COST;
use rows::{EventDef, event_def::Pavement, sidewalk_stance::HER_WIDTH};
use std::cell::OnceCell;
use std::rc::Rc;

/// How many times over a tile of a precinct is offered: it is a shopping street, so it carries more of the day.
pub(crate) const PRECINCT_WEIGHT: i64 = 4;

/// How many times over a tile of a route's street is offered to what is met on the way.
pub(crate) const ON_THE_ROUTES_WEIGHT: i64 = 4;

/// How many times over the rim of the routes is offered to a wall that costs and does not end the day, how many times over
/// again the street between two routes is, and how many times over the ground two turnings off is to one that ends it.
pub(crate) const RIM_WEIGHT: i64 = 4;
pub(crate) const GAP_WEIGHT: i64 = 6;
pub(crate) const DEEP_WEIGHT: i64 = 4;

type Offers = Vec<(Cell, f64)>;

/// Answers kept as they are first made, and lent for as long as this lives.
#[derive(Debug)]
struct Kept<K, V> {
    first: OnceCell<Box<KeptAnswer<K, V>>>,
}

#[derive(Debug)]
struct KeptAnswer<K, V> {
    key: K,
    answer: V,
    next: Kept<K, V>,
}

impl<K: PartialEq, V> Kept<K, V> {
    fn new() -> Self {
        Self {
            first: OnceCell::new(),
        }
    }

    fn get_or_make(&self, key: K, make: impl FnOnce() -> V) -> &V {
        let mut link = &self.first;
        while let Some(kept) = link.get() {
            if kept.key == key {
                return &kept.answer;
            }
            link = &kept.next.first;
        }
        let answer = make();
        // Making one may have kept another: the new one goes behind it.
        while let Some(kept) = link.get() {
            link = &kept.next.first;
        }
        let made = Box::new(KeptAnswer {
            key,
            answer,
            next: Self::new(),
        });
        &link.get_or_init(|| made).answer
    }
}

/// What a scan is asked: rows that ask the same share one.
#[derive(Clone, Debug, PartialEq)]
struct ScanKey {
    kinds: Vec<TileType>,
    lane: Pavement,
    burns: bool,
}

/// What a row asks of the ground beyond its scan: that it takes no corner, that it ends before its house's, and that a long
/// body leaves the crossing street's sidewalk open.
#[derive(Clone, Debug, PartialEq)]
struct GroundKey {
    scan: ScanKey,
    takes_no_corner: bool,
    fills_as: &'static str,
    long_body: Option<(Vec<&'static str>, [f64; 2])>,
    side: Option<CellRect>,
}

#[derive(Clone, Debug, PartialEq)]
struct RoleKey {
    ground: GroundKey,
    role: BlockerRole,
    is_lethal: bool,
    is_by_cost: bool,
}

/// What a ground is made of beside the city, for one day.
#[derive(Clone, Default)]
pub(crate) struct DaysSites {
    pub(crate) mast_row: Option<Rc<EventDef>>,
    pub(crate) masts: Vec<(String, Vec2)>,
    pub(crate) posters: Vec<Cell>,
}

/// The tiles of the street her door opens onto, or `None` where it opens onto none: a saved city written by hand may
/// put her home anywhere, and the old game then holds no street for her.
fn her_street(map: &CityMap) -> Option<CellRect> {
    let door = map.grid().tile_at(map.doorstep_world_position());
    let home = map.street_network().segment_containing(door);
    home.map(|home| home.tile_rect())
}

pub(crate) struct RowGround {
    map: CityMap,
    today: Today,
    corridor: Option<Corridor>,
    /// The street her door opens onto, on a walk that sets off there: she does not choose to be on it, so nothing stands
    /// there.
    doorstep: CellRect,
    sites: DaysSites,
    /// What a scan offers, and the fronts it leaves out for want of road alone.
    scans: Kept<ScanKey, (Offers, Vec<Cell>)>,
    /// Where a house may burn on her way, whatever the day has put there.
    to_burn: OnceCell<Vec<Cell>>,
    offers: Kept<GroundKey, Offers>,
    role_offers: Kept<RoleKey, Offers>,
}

impl RowGround {
    pub(crate) fn new(
        city: CityNow<'_>,
        corridor: Option<&Corridor>,
        from_her_door: bool,
        sites: DaysSites,
    ) -> Self {
        Self {
            doorstep: from_her_door
                .then(|| her_street(city.map))
                .flatten()
                .unwrap_or_default(),
            map: city.map.clone(),
            today: city.today.clone(),
            corridor: corridor.cloned(),
            sites,
            scans: Kept::new(),
            to_burn: OnceCell::new(),
            offers: Kept::new(),
            role_offers: Kept::new(),
        }
    }

    fn city(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }

    fn scan_key(row: &EventDef, lane: Pavement) -> ScanKey {
        ScanKey {
            kinds: row.ground_kinds(),
            // A parked vehicle is put where what stands at the curb is.
            lane: if lane == Pavement::Parked {
                Pavement::AtTheKerb
            } else {
                lane
            },
            burns: row.burns_its_front(),
        }
    }

    fn ground_key(&self, row: &EventDef, lane: Pavement, side: Option<&StreetSide>) -> GroundKey {
        let body = row.body();
        GroundKey {
            scan: Self::scan_key(row, lane),
            takes_no_corner: row.takes_no_corner(),
            fills_as: body.fills_as(),
            long_body: self.can_reach_a_corner(row).then(|| {
                let halves = [false, true].map(|runs_up| body.half_along_its_street(runs_up));
                (body.vehicles().to_vec(), halves)
            }),
            side: side.map(StreetSide::tiles),
        }
    }

    /// Whether the ground is refused to every row, whatever its kind: closed, held for something, her own street or block,
    /// or under a lamp or a tree.
    fn is_refused(&self, tile: Cell) -> bool {
        self.today.is_closed(tile)
            || self.doorstep.has_cell(tile)
            || self.city().is_held_at(tile)
            || self.map.is_on_home_block(tile)
            || self.map.fixtures().refused_tiles().has(&tile)
    }

    /// Whether what burns here would burn the power station's front, which is drawn whole whatever happens to it.
    fn is_the_stations_front(&self, burns: bool, tile: Cell) -> bool {
        burns
            && self.map.has_power_station()
            && self
                .map
                .lattice()
                .blocks_rect(self.map.power_station_blocks())
                .has_cell(tile + Cell::new(0, -1))
    }

    fn scan(&self, key: &ScanKey) -> (Offers, Vec<Cell>) {
        let city = self.city();
        let mut open = Vec::new();
        let mut short_of_road = Vec::new();
        for kind in &key.kinds {
            for tile in city.tiles_of_type(*kind).iter().copied() {
                if self.is_refused(tile)
                    || self.is_the_stations_front(key.burns, tile)
                    || !self.is_the_lane(tile, key.lane)
                {
                    continue;
                }
                if key.burns && is_short_of_road(city, tile) {
                    short_of_road.push(tile);
                    continue;
                }
                let is_a_precinct = [true, false].into_iter().any(|runs_up| {
                    self.map.street_kind_at(runs_up, tile) == StreetKind::Pedestrian
                });
                let times = if is_a_precinct { PRECINCT_WEIGHT } else { 1 };
                open.push((tile, times as f64));
            }
        }
        (open, short_of_road)
    }

    fn scanned(&self, row: &EventDef, lane: Pavement) -> &(Offers, Vec<Cell>) {
        let key = Self::scan_key(row, lane);
        self.scans.get_or_make(key.clone(), || self.scan(&key))
    }

    fn offers_in(&self, row: &Rc<EventDef>, lane: Pavement, side: Option<&StreetSide>) -> &Offers {
        let key = self.ground_key(row, lane, side);
        self.offers.get_or_make(key.clone(), || {
            let (open, _) = self.scanned(row, lane);
            let is_offered = |(tile, _): &&(Cell, f64)| {
                key.side.is_none_or(|side| side.has_cell(*tile))
                    && !self.is_refused_at_a_corner(row, *tile)
            };
            open.iter().filter(is_offered).copied().collect()
        })
    }

    /// A front a fire may take: what the day stands in a street or across it is no reason against one.
    fn may_burn(&self, row: &Rc<EventDef>, tile: Cell) -> bool {
        let is_held_for_good = self.city().is_held_at(tile) && !self.city().is_barred_at(tile);
        self.is_the_lane(tile, Pavement::AtTheFront)
            && !is_held_for_good
            && !self.today.is_closed(tile)
            && !self.doorstep.has_cell(tile)
            && !self.map.fixtures().refused_tiles().has(&tile)
            && !self.is_the_stations_front(true, tile)
            && !self.is_refused_at_a_corner(row, tile)
    }

    fn is_refused_at_a_corner(&self, row: &Rc<EventDef>, tile: Cell) -> bool {
        let offsets = self.map.corridor_offsets(tile);
        row.takes_no_corner() && offsets.x >= 0 && offsets.y >= 0
            || !ends_at_its_corners(&self.map, row.body(), self.city().tile_to_world(tile))
            || self.can_reach_a_corner(row) && !self.keeps_the_corner_open(row, tile)
    }

    /// Whether what shuts its sidewalk is so long that it shuts the crossing street's too from the tile beside a junction.
    fn can_reach_a_corner(&self, row: &EventDef) -> bool {
        let body = row.body();
        !body.keeps_to_its_house()
            && (row.sidewalk_lane() == Pavement::Parked || body.stands_on_its_ground())
            && body.half_along_its_street(false)
                > tuning::TILE_SIZE as f64 * 0.5 + self.map.lattice().narrowest_sidewalk_px()
                    - HER_WIDTH
    }

    /// Whether the row leaves her the crossing street's sidewalk at both ends of its street. On a corner it does not, and
    /// off every street there is none to shut.
    fn keeps_the_corner_open(&self, row: &Rc<EventDef>, tile: Cell) -> bool {
        let offsets = self.map.corridor_offsets(tile);
        if (offsets.x >= 0) == (offsets.y >= 0) {
            return offsets.x < 0;
        }
        let runs_up = offsets.x >= 0;
        let crossing = self.map.lattice().cross_streets(runs_up);
        let at = self.city().tile_to_world(tile);
        let past = crossing.into_px(if runs_up { at.y() } else { at.x() }) - crossing.width_px();
        let nearest = minf(past, crossing.period_px() - crossing.width_px() - past);
        let fitted = row.on_the_street_at(at);
        nearest + crossing.sidewalk_px() - fitted.body().half_along_its_street(runs_up) >= HER_WIDTH
    }

    /// Whether `tile` is the lane of the sidewalk a row wants. What backs in wants a building east or west of it, since its
    /// pictures are drawn from the side; a front is the north sidewalk's of a street across the screen, with a building of
    /// the map behind it.
    fn is_the_lane(&self, tile: Cell, lane: Pavement) -> bool {
        let city = self.city();
        let inward = self.map.sidewalk_inward(tile);
        if lane == Pavement::Any {
            return true;
        }
        if inward == Cell::ZERO {
            return false;
        }
        let is_a_building = || city.tile_at(tile + inward) == TileType::Building;
        match lane {
            Pavement::Any => true,
            Pavement::AtTheFront => {
                inward == Cell::new(0, -1) && city.in_bounds(tile + inward) && is_a_building()
            }
            Pavement::AtTheKerb | Pavement::Parked => {
                let beside = tile - inward;
                self.map.is_street(beside) && city.tile_at(beside) != TileType::Sidewalk
            }
            Pavement::AgainstTheBuilding => inward.y == 0 && is_a_building(),
        }
    }

    /// How many times over a tile is offered for what the day places there; 0 is not at all, and only a wall on ground a
    /// route runs along is that. A costly wall is drawn to the rim, most of all between two routes, and one that ends the
    /// day past it, so that the further she strays the worse it is.
    fn times_for(corridor: &Corridor, tile: Cell, key: &RoleKey) -> i64 {
        let away = corridor.depth(tile);
        let on_the_routes = if away == 0 { ON_THE_ROUTES_WEIGHT } else { 1 };
        match key.role {
            BlockerRole::Wall => {
                if corridor.carries_a_route(tile) {
                    0
                } else if !key.is_by_cost {
                    on_the_routes
                } else if key.is_lethal {
                    if away >= 2 { DEEP_WEIGHT } else { 1 }
                } else if away > 1 {
                    1
                } else if corridor.is_in_a_gap(tile) {
                    RIM_WEIGHT * GAP_WEIGHT
                } else {
                    RIM_WEIGHT
                }
            }
            BlockerRole::Friction => on_the_routes,
            BlockerRole::None | BlockerRole::SetPiece => 1,
        }
    }

    fn role_key(&self, row: &Rc<EventDef>, role: BlockerRole) -> RoleKey {
        RoleKey {
            ground: self.ground_key(row, row.sidewalk_lane(), None),
            role,
            is_lethal: row.ends_the_day(),
            is_by_cost: self.is_a_wall_by_cost(row),
        }
    }
}

impl GroundForRows for RowGround {
    fn offers_for(&self, row: &Rc<EventDef>, side: Option<StreetSide>) -> &[(Cell, f64)] {
        self.offers_in(row, row.sidewalk_lane(), side.as_ref())
    }

    fn fronts_for(&self, row: &Rc<EventDef>) -> &[(Cell, f64)] {
        self.offers_in(row, Pavement::AtTheFront, None)
    }

    fn offers_for_role(&self, row: &Rc<EventDef>, role: BlockerRole) -> &[(Cell, f64)] {
        let Some(corridor) = self.corridor.as_ref().filter(|_| role != BlockerRole::None) else {
            return self.offers_for(row, None);
        };
        let key = self.role_key(row, role);
        self.role_offers.get_or_make(key.clone(), || {
            let weighed = self.offers_for(row, None).iter().map(|(tile, times)| {
                (*tile, times * Self::times_for(corridor, *tile, &key) as f64)
            });
            weighed.filter(|(_, times)| *times > 0.0).collect()
        })
    }

    fn is_offered(&self, row: &Rc<EventDef>, role: BlockerRole, tile: Cell) -> bool {
        let city = self.city();
        if !city.in_bounds(tile)
            || !row.ground_kinds().contains(&city.tile_at(tile))
            || self.is_refused(tile)
            || self.is_the_stations_front(row.burns_its_front(), tile)
            || !self.is_the_lane(tile, row.sidewalk_lane())
            || row.burns_its_front() && is_short_of_road(city, tile)
            || self.is_refused_at_a_corner(row, tile)
        {
            return false;
        }
        match &self.corridor {
            Some(corridor) if role != BlockerRole::None => {
                Self::times_for(corridor, tile, &self.role_key(row, role)) > 0
            }
            Some(_) | None => true,
        }
    }

    fn weight_on_the_routes(&self) -> i64 {
        ON_THE_ROUTES_WEIGHT
    }

    fn fronts_short_of_road(&self, row: &Rc<EventDef>) -> &[Cell] {
        if row.burns_its_front() {
            &self.scanned(row, row.sidewalk_lane()).1
        } else {
            &[]
        }
    }

    fn fronts_to_burn(&self, row: &Rc<EventDef>) -> &[Cell] {
        if !row.burns_its_front() {
            return &[];
        }
        self.to_burn.get_or_init(|| {
            let city = self.city();
            let sidewalks = city.tiles_of_type(TileType::Sidewalk).iter().copied();
            sidewalks.filter(|tile| self.may_burn(row, *tile)).collect()
        })
    }

    fn stops_for(&self, city: CityNow<'_>, at: Vec2, within: f64, burning: Vec2) -> Vec<FrontStop> {
        crate::front_stops::stops_for(city, at, within, burning)
    }

    fn mast_sites(&self) -> &[(String, Vec2)] {
        &self.sites.masts
    }

    fn may_hold_a_mast(&self, city: CityNow<'_>, at: Vec2) -> bool {
        city.tile_at(city.world_to_tile(at)) == TileType::Sidewalk
            && self
                .sites
                .mast_row
                .as_ref()
                .is_some_and(|mast| a_mast_may_stand(mast, at, city, &[]))
    }

    fn posters_go_up_at(&self) -> &[Cell] {
        &self.sites.posters
    }

    fn is_a_wall_by_cost(&self, row: &Rc<EventDef>) -> bool {
        row.ends_the_day()
            || row.walk_through_cost() >= WALL_WORTH_OF_COST
            || row.reaches_the_far_lane()
    }

    fn weights(&self) -> GroundWeights {
        GroundWeights {
            precinct: PRECINCT_WEIGHT,
            rim: RIM_WEIGHT,
            gap: GAP_WEIGHT,
            deep: DEEP_WEIGHT,
        }
    }
}

#[cfg(test)]
mod tests;
