//! The chalk marks of the resistance's alleys, the traffic lights of the main road, and which junctions a car may drive on from.
//!
//! Replaces `src/city/chalk_marks.gd`, `src/city/traffic_signals.gd`, `src/city/through_roads.gd`.

use base::floats::fposmod;

use crate::below::*;

/// The ways traffic comes to a junction, one head to each, in the order the heads are listed.
const HEADINGS: [Vec2; 4] = [Vec2::UP, Vec2::DOWN, Vec2::LEFT, Vec2::RIGHT];

/// The steps to a tile's four neighbors, in the order they are tried.
const WAYS: [Cell; 4] = [Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT];

/// Whether `tile`, one of the alley tiles, is a mouth: of a through-alley, one of its end tiles along its long axis;
/// of a courtyard passage, the tile that opens onto walkable ground that is neither alley nor courtyard.
fn is_a_mouth(now: CityNow<'_>, tile: Cell) -> bool {
    for rect in now.map.alley_lots() {
        if !rect.has_cell(tile) {
            continue;
        }
        if rect.size.y >= rect.size.x {
            return tile.y == rect.position.y || tile.y == rect.end().y - 1;
        }
        return tile.x == rect.position.x || tile.x == rect.end().x - 1;
    }
    for step in WAYS {
        let next = tile + step;
        let kind = now.tile_at(next);
        if kind != TileType::Alley && kind != TileType::Courtyard && now.map.is_walkable(next) {
            return true;
        }
    }
    false
}

/// One step in from `mouth` along the alley's long axis for a through-alley, and for a courtyard's passage the next
/// tile toward the courtyard. `mouth` itself when no tile lies in from it.
fn one_step_in(now: CityNow<'_>, mouth: Cell) -> Cell {
    for rect in now.map.alley_lots() {
        if !rect.has_cell(mouth) {
            continue;
        }
        let step = if rect.size.y >= rect.size.x {
            if mouth.y == rect.position.y {
                Cell::DOWN
            } else {
                Cell::UP
            }
        } else if mouth.x == rect.position.x {
            Cell::RIGHT
        } else {
            Cell::LEFT
        };
        let inner = mouth + step;
        return if rect.has_cell(inner) { inner } else { mouth };
    }
    for step in WAYS {
        let inner = mouth + step;
        let kind = now.tile_at(inner);
        if (kind == TileType::Alley || kind == TileType::Courtyard) && now.map.is_walkable(inner) {
            return inner;
        }
    }
    mouth
}

/// Where the head stands that faces `heading` at `at_junction`: the middle of the sidewalk tile against the curb at
/// the driver's right, the first tile out of the junction box along `heading`. `heading` is one of the four axis
/// directions.
fn place_of(lattice: &StreetLattice, at_junction: Cell, heading: Vec2) -> Vec2 {
    let vertical = heading.x() == 0.0;
    let right = Vec2::new(-heading.y(), heading.x());
    let half = lattice.cross_streets(vertical).width_px() * 0.5;
    let curb = lattice.streets(vertical).road_px() * 0.5;
    let grid = lattice.grid();
    let middle = grid.rect_of(lattice.box_rect(at_junction)).center();
    // Half a px past the box's edge and past the curb: inside the tile the head stands on.
    grid.middle_of(grid.tile_at(middle - heading * (half + 0.5) + right * (curb + 0.5)))
}

/// Where a chalk mark of the resistance may stand in the city, worked out from the map alone: one tile into its
/// alley from each mouth. The day's mark is placed on one of these tiles and moved to another of them
/// (`ResistanceDirector`), and nothing the city puts down for looks hides one (`TakenGround`).
#[derive(Clone, Debug)]
pub struct ChalkMarks {
    /// The tile of each mouth, in the order of the map's alley tiles (`CityMap.tiles_of_type()`), so that a seeded
    /// draw over them is the same every time.
    tiles: Vec<Cell>,
    /// Mouth -> the tile its mark stands on.
    by_mouth: OrderedMap<Cell, Cell>,
    /// Every tile of `_tiles`, as a set.
    set: CellSet,
    /// The ground each one's picture lies on.
    pictures: Vec<Rect>,
    pictures_near: RectBuckets,
}

impl ChalkMarks {
    /// Half as wide and half as deep as a mark is drawn, in px.
    pub const HALF_EXTENT: Vec2 = Vec2::new(16.0, 16.0);

    /// The marks of the city as it is laid, before the first day: what `CityMap.chalk_marks()` hands out.
    pub fn new(map: &CityMap) -> Self {
        let today = Today::new(map);
        Self::of(CityNow { map, today: &today })
    }

    /// The marks of the ground as `now` has it. **A day's repaint moves some of them**: a courtyard that becomes
    /// another block makes further ends of passages mouths, and the old game makes its marks again after any tile
    /// changes, so whoever places or hides one on a day asks this and not the laid city's.
    pub fn of(now: CityNow<'_>) -> Self {
        let map = now.map;
        let mut tiles = Vec::new();
        let mut by_mouth = OrderedMap::new();
        let mut set = CellSet::new();
        let mut pictures = Vec::new();
        for &mouth in now.today.tiles_of_type(TileType::Alley) {
            if !is_a_mouth(now, mouth) {
                continue;
            }
            let tile = one_step_in(now, mouth);
            tiles.push(tile);
            by_mouth.insert(mouth, tile);
            if set.insert(tile) {
                pictures.push(Rect {
                    position: map.grid().middle_of(tile) - Self::HALF_EXTENT,
                    size: Self::HALF_EXTENT * 2.0,
                });
            }
        }
        let pictures_near = RectBuckets::new(&pictures);
        Self {
            tiles,
            by_mouth,
            set,
            pictures,
            pictures_near,
        }
    }

    /// The tiles a mark may stand on, one for each mouth, so touching it within `ContactPoint.REACH` (36px) of its
    /// centre, 48px in from the street's edge, takes her at least 12px inside the alley.
    pub fn tiles(&self) -> &[Cell] {
        &self.tiles
    }

    /// Whether a mark may stand on `tile`.
    pub fn may_stand_on(&self, tile: Cell) -> bool {
        self.set.has(&tile)
    }

    /// Whether `mouth` is an alley's mouth whose mark stands on `tile`.
    pub fn belongs_to(&self, tile: Cell, mouth: Cell) -> bool {
        self.by_mouth.get(&mouth) == Some(&tile)
    }

    /// Whether `picture`, a world rect, lies over any part of a mark that may stand somewhere under it.
    pub fn is_hidden_by(&self, picture: Rect) -> bool {
        self.pictures_near
            .near(picture)
            .into_iter()
            .any(|index| self.pictures[index].intersects(picture))
    }
}

/// The four states of a junction, in cycle order. Amber belongs to the arm that is *losing* the green — it is a
/// clearance period, so the crossing arm stays red through it.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum SignalPhase {
    MainGreen,
    MainAmber,
    SideGreen,
    SideAmber,
}

/// Which arm of a signalled junction is being let through, and when. A signal is a timing problem where a zebra is
/// a gap-hunting one, and that is the whole reason main roads have them. An ordinary street is crossed by watching
/// for a gap and by traffic that gives way to somebody standing at the kerb; a main road is crossed by waiting for
/// the light.
#[derive(Clone, Debug)]
pub struct TrafficSignals {
    /// The corridor the main road runs down (`CityMap.main_road_corridor()`), which decides every junction that has
    /// lights: the old class asks the map it holds.
    main_road: i64,
    /// Every light of the city (`heads()`), read off the map once.
    heads: Vec<SignalHead>,
    /// Simulated seconds since the day began (`Crowd.start_day()` sets it back to zero).
    elapsed: f64,
    /// Whether the lights have power.
    powered: bool,
    /// How far apart two of its junctions lie along the main road, in px: one period of the streets that cross it.
    apart: f64,
    /// How long a junction box is along the main road, in px: as long as the streets that cross it are wide.
    bounds: f64,
}

impl TrafficSignals {
    /// Whether whoever comes along a street that runs up the screen (`vertical`), or across it, has to stop at the
    /// crossroads `junction` now: a light decides it and shows no green. **Amber is not green.** The old `GiveWay.is_red()`,
    /// which was handed the signals.
    pub fn is_red(&self, junction: Cell, vertical: bool) -> bool {
        self.is_signalled(junction) && !self.green_for(junction, vertical)
    }

    /// Whether the lights have power (see `_powered`).
    pub fn is_powered(&self) -> bool {
        self.powered
    }

    /// Switches the lights' power: the blackout puts it out and restores it, and a scripted scene puts it out
    /// before it draws. A light stands where it stood either way (`has_lights()`).
    pub fn use_power(&mut self, on: bool) {
        self.powered = on;
    }

    /// Takes the lights back to the top of their cycle, as `Crowd.start_day()` does with the traffic.
    pub fn restart_cycle(&mut self) {
        self.elapsed = 0.0;
    }

    pub fn new(map: &CityMap) -> Self {
        let lattice = map.lattice();
        let mut signals = Self {
            main_road: map.main_road_corridor(),
            heads: Vec::new(),
            elapsed: 0.0,
            powered: true,
            apart: lattice.across().period_px(),
            bounds: lattice.across().width_px(),
        };
        let count = StreetNetwork::junction_count();
        for x in 0..count.x {
            for y in 0..count.y {
                let junction = Cell::new(x, y);
                if !signals.has_lights(junction) {
                    continue;
                }
                for heading in HEADINGS {
                    let at = place_of(lattice, junction, heading);
                    if map.is_walkable(map.grid().tile_at(at)) {
                        signals.heads.push(SignalHead::new(junction, heading, at));
                    }
                }
            }
        }
        signals
    }

    pub fn advance(&mut self, delta: f64) {
        self.elapsed += delta;
    }

    /// Where the cycle of `junction` stands now.
    fn phase_of(&self, junction: Cell) -> SignalPhase {
        let main_green = tuning::signal_main_green_seconds(self.apart, self.bounds);
        let side_green = tuning::SIGNAL_SIDE_GREEN_SECONDS;
        let amber = tuning::signal_amber_seconds(self.bounds);
        let at = fposmod(
            self.elapsed + self.offset(junction),
            tuning::signal_cycle_seconds(self.apart),
        );
        if at < main_green {
            SignalPhase::MainGreen
        } else if at < main_green + amber {
            SignalPhase::MainAmber
        } else if at < main_green + amber + side_green {
            SignalPhase::SideGreen
        } else {
            SignalPhase::SideAmber
        }
    }

    /// How far along the wave a junction sits: one junction's travelling time per junction down the main road, the
    /// index being the one the main arm travels along, so the wave runs down the spine and the side streets take what
    /// they are given. The wave runs one way: an arithmetic fact about this geometry.
    fn offset(&self, junction: Cell) -> f64 {
        let along = if self.main_arm_is_vertical(junction) {
            junction.y
        } else {
            junction.x
        };
        fposmod(
            f64::from(along) * tuning::signal_travel_seconds(self.apart),
            tuning::signal_cycle_seconds(self.apart),
        )
    }

    /// Whether a junction has lights standing on it at all: one of the two corridors crossing there is a main road.
    /// Every junction on the spine has them and no other one does, which is what makes the lights a property of the
    /// street rather than a scattering of them. A fact about the lattice, so the blackout does not change it — see
    /// `is_signalled()` for the question the traffic asks. A junction past the ends of the city, on the same
    /// corridor, answers as those on it: the question is of the corridor alone.
    pub fn has_lights(&self, junction: Cell) -> bool {
        i64::from(junction.x) == self.main_road
    }

    /// Every head of the city, junction by junction down each street with lights and one to each of `HEADINGS`, but
    /// where the city has no sidewalk under it: what the city draws and what the map's fixtures place the lights by
    /// (`StreetFixturePlan`). A fact about the lattice, as `has_lights()` is.
    pub fn heads(&self) -> &[SignalHead] {
        &self.heads
    }

    /// Whether a light is deciding this junction right now: it has lights, and they have power. A dark light
    /// decides nothing, so a spine junction in the blackout is a junction of two streets with nobody deciding it,
    /// and the crowd's own give-way rule — nearest first, then right before left — takes it, exactly as it takes
    /// every side street's.
    pub fn is_signalled(&self, junction: Cell) -> bool {
        self.powered && self.has_lights(junction)
    }

    /// Which axis is the *main* arm of a junction — the one that gets the long green. Always the north-south one,
    /// because there is one main road and it runs north to south. Kept as a function rather than folded away
    /// because everything below reads better stated over an arm than over an axis, and because a city with a second
    /// spine would change this and nothing else.
    pub fn main_arm_is_vertical(&self, _junction: Cell) -> bool {
        true
    }

    /// Whether one arm of a junction has green right now. Amber is not green: a car far enough out to stop must
    /// stop for it, which is what `stopping_for` decides.
    pub fn green_for(&self, junction: Cell, vertical: bool) -> bool {
        let main = self.main_arm_is_vertical(junction) == vertical;
        let phase = self.phase_of(junction);
        if main {
            phase == SignalPhase::MainGreen
        } else {
            phase == SignalPhase::SideGreen
        }
    }

    /// Whether the walk over the main road at a junction is open to people on foot: while the street that crosses
    /// it has its green, which is while the main road's cars are held. What the light for people on foot shows
    /// (`WalkLight`). It closes with that green and not when the cars go: they stand on through the amber, which is
    /// the time somebody who set out in the last moment has to get over. Never open with the power out.
    pub fn walk_is_open(&self, junction: Cell) -> bool {
        self.is_signalled(junction)
            && self.green_for(junction, !self.main_arm_is_vertical(junction))
    }

    /// In how many seconds one arm of a junction has green next: nothing while it has, and never (`INF`) where no
    /// light decides. What a car that comes to a crosswalk she waits at for her light has to know before the light
    /// changes (`HerCrossing`).
    pub fn seconds_until_green(&self, junction: Cell, vertical: bool) -> f64 {
        if !self.is_signalled(junction) {
            return f64::INFINITY;
        }
        if self.green_for(junction, vertical) {
            return 0.0;
        }
        let mut begins = 0.0;
        if self.main_arm_is_vertical(junction) != vertical {
            begins = tuning::signal_main_green_seconds(self.apart, self.bounds)
                + tuning::signal_amber_seconds(self.bounds);
        }
        fposmod(
            begins - self.elapsed - self.offset(junction),
            tuning::signal_cycle_seconds(self.apart),
        )
    }

    /// Whether the light is telling this arm to stop — red, or the amber that precedes its own red. Split out from
    /// `green_for` because a car and a person want opposite halves of it: a driver on amber may carry on if it
    /// cannot stop, and a person must never step out on one.
    pub fn amber_for(&self, junction: Cell, vertical: bool) -> bool {
        let main = self.main_arm_is_vertical(junction) == vertical;
        let phase = self.phase_of(junction);
        if main {
            phase == SignalPhase::MainAmber
        } else {
            phase == SignalPhase::SideAmber
        }
    }
}

/// One head: its junction, the way the traffic it stops drives, and the place it stands at in px.
#[derive(Clone, Debug)]
pub struct SignalHead {
    junction: Cell,
    heading: Vec2,
    place: Vec2,
}

impl SignalHead {
    pub fn new(at_junction: Cell, stopping: Vec2, at: Vec2) -> Self {
        Self {
            junction: at_junction,
            heading: stopping,
            place: at,
        }
    }

    pub fn junction(&self) -> Cell {
        self.junction
    }

    pub fn heading(&self) -> Vec2 {
        self.heading
    }

    pub fn place(&self) -> Vec2 {
        self.place
    }
}

/// The streets a car can drive into and go on from, without turning round: of the stretches of carriageway between
/// two junction boxes, the ones that are a car's from the middle of one box to the middle of the next, and whose
/// two boxes each keep a second such stretch to leave by once every box with fewer than two has been dropped, with
/// its stretches, until none is left to drop (the 2-core of the graph of boxes and stretches).
#[derive(Clone, Debug, PartialEq)]
pub struct ThroughRoads {
    /// The open stretches: `Vector3i(box.x, box.y, 0)` for the one east of box `(x, y)` and `Vector3i(box.x, box.y,
    /// 1)` for the one south of it, boxes numbered by their corridors.
    stretches: StreetSet,
}

impl ThroughRoads {
    /// The through roads of the city as `as_it_drives` may stand on it now: its ground, a precinct's paving and posts,
    /// today's closures and the bodies standing on it.
    pub fn over(now: CityNow<'_>, as_it_drives: Mover) -> Self {
        let map = now.map;
        // One box more each way than the blocks the map's size holds.
        let boxes = map.lattice().block_of(map.size_in_tiles()) + Cell::ONE;
        let mut ways: OrderedMap<Cell, Vec<Cell>> = OrderedMap::new();
        for y in 0..boxes.y {
            for x in 0..boxes.x {
                let junction = Cell::new(x, y);
                for toward in [Cell::RIGHT, Cell::DOWN] {
                    let next = junction + toward;
                    if next.x >= boxes.x || next.y >= boxes.y {
                        continue;
                    }
                    if !is_a_cars(now, as_it_drives, junction, toward) {
                        continue;
                    }
                    ways.get_or_insert_with(junction, Vec::new).push(next);
                    ways.get_or_insert_with(next, Vec::new).push(junction);
                }
            }
        }
        Self {
            stretches: two_core(ways),
        }
    }

    /// Whether a car at junction box `box` (its corridors' indices) may take the street leaving it `toward` (one
    /// step along one axis): that stretch is a car's to the next box, and from the next box there is a way on that
    /// is not the way back.
    pub fn goes_on(&self, bounds: Cell, toward: Cell) -> bool {
        self.stretches.has(&key(bounds, toward))
    }
}

/// The stretch leaving junction box `bounds` `toward`, as the street it lies on.
fn key(bounds: Cell, toward: Cell) -> StreetId {
    let junction = if toward.x + toward.y > 0 {
        bounds
    } else {
        bounds + toward
    };
    StreetId {
        junction,
        runs_up: toward.x == 0,
    }
}

/// Drops, until none is left to drop, each box with fewer than two ways and its stretches with it: what is left is
/// where a car always has a way on, as the stretches between them.
fn two_core(mut ways: OrderedMap<Cell, Vec<Cell>>) -> StreetSet {
    let mut dead: Vec<Cell> = ways
        .iter()
        .filter(|(_, others)| others.len() < 2)
        .map(|(&junction, _)| junction)
        .collect();
    while let Some(junction) = dead.pop() {
        let Some(others) = ways.get(&junction).cloned() else {
            continue;
        };
        for other in others {
            if let Some(list) = ways.get_mut(&other) {
                if let Some(at) = list.iter().position(|&back| back == junction) {
                    list.remove(at);
                }
                if list.len() < 2 && !dead.contains(&other) {
                    dead.push(other);
                }
            }
        }
        ways.erase(&junction);
    }
    let mut stretches = StreetSet::new();
    for (&junction, others) in ways.iter() {
        for &other in others {
            stretches.insert(key(junction, other - junction));
        }
    }
    stretches
}

/// Whether the whole road from the middle of `junction` to the middle of the next box `toward` is a car's:
/// carriageway (so not a street a calm zone absorbed), no precinct's paving, on the map, and ground `as_it_drives`
/// may stand on.
fn is_a_cars(now: CityNow<'_>, as_it_drives: Mover, junction: Cell, toward: Cell) -> bool {
    let vertical = toward.y != 0;
    let street = now.map.lattice().streets(vertical);
    let crossing = now.map.lattice().cross_streets(vertical);
    let along_box = i64::from(if vertical { junction.y } else { junction.x });
    let along_from = crossing.start_of(along_box) + crossing.road_start();
    let along_to = crossing.start_of(along_box + 1) + crossing.road_end();
    let across = street.start_of(i64::from(if vertical { junction.x } else { junction.y }));
    for lane in street.road_start()..street.road_end() {
        for along in along_from..along_to {
            let tile = if vertical {
                Cell::new((across + lane) as i32, along as i32)
            } else {
                Cell::new(along as i32, (across + lane) as i32)
            };
            if !now.in_bounds(tile)
                || !now.is_carriageway(tile)
                || !now.map.is_driveable_at(vertical, tile)
                || !now.passable(tile, as_it_drives)
            {
                return false;
            }
        }
    }
    true
}

#[cfg(test)]
mod tests;
