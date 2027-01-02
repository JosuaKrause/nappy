//! For whom ground is open: the layers of ground a mover is stopped by, and the ground each layer shuts today.
//!
//! Replaces `src/world/mover.gd`, `src/world/blocked_layer.gd`.

use base::floats::is_zero_approx;

use crate::below::*;

/// Who is asking whether a piece of ground can be walked or driven: which layers of a map's blocked record stop it
/// (`BlockedLayer`), and how wide it is. The one argument `CityMap.passable()`, `CityMap.clear_line()` and every
/// `Navigator` call take, so "can this mover stand here" has one answer per mover rather than one per caller. The
/// layers are the solids of the world, in the order they are laid down.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Mover {
    /// The layers that stop this mover, `GROUND | POSTS | ...`.
    blocked_by: i64,
    /// How far its body reaches round the point it stands on, in px: a step is refused when this much past where it
    /// would land is solid (`Navigator.step()`).
    radius: f64,
}

impl Mover {
    /// The ground's own tile type: a building, the void round an authored stretch, off the map.
    pub const GROUND: i64 = 1;

    /// A precinct's posts (`CityMap.post_tiles()`).
    pub const POSTS: i64 = 2;

    /// Today's closures and the fenced park's ground (`CityMap.closed_tile_set()`).
    pub const CLOSED: i64 = 4;

    /// The sidewalk tiles a soft seal shuts to walkers (`CityMap.soft_sealed_tiles()`).
    pub const SOFT_SEALS: i64 = 8;

    /// The tiles under a stationary solid body (`CityMap.obstructed_tiles`).
    pub const BODIES: i64 = 16;

    /// Street ground only — sidewalk, carriageway or crossing (`CityMap.is_street()`): what a car keeps to when it
    /// has to find its own way.
    pub const STREETS: i64 = 32;

    /// The lane tiles a stationary solid body shuts to the cars of the streets running up the screen
    /// (`ShutLanes.up()`): asked by a car of its own lane's tile, and of no other ground.
    pub const LANES_UP: i64 = 64;

    /// The same of the streets running across the screen (`ShutLanes.across()`).
    pub const LANES_ACROSS: i64 = 128;

    /// The ground a walker of the crowd keeps off for the bodies standing today: the tiles under them, as `BODIES`,
    /// and the sidewalk lane tiles beside them whose line lies in a strip a body leaves free that she cannot pass
    /// (`ShutLanes.walkers()`).
    pub const WALKER_GROUND: i64 = 256;

    /// The tiles under those of the bodies that stay where they are when a figure is put down on them: all of
    /// `BODIES` but a large garbage heap, which goes from under whoever comes to stand there
    /// (`CityDressing.make_way_for()`) and holds nobody who only runs through and begins inside it. Asked in place of `BODIES` by whoever chooses such a figure's place
    /// (`put_down()`), and by nobody who walks.
    pub const BODIES_THAT_STAY: i64 = 512;

    /// Every layer kept in the day's records rather than read off the ground itself.
    pub const ON_RECORD: i64 = Self::TODAY
        | Self::LANES_UP
        | Self::LANES_ACROSS
        | Self::WALKER_GROUND
        | Self::BODIES_THAT_STAY;

    /// The layers a mover already inside of may leave.
    pub const LEFT_FROM_INSIDE: i64 = Self::TODAY | Self::WALKER_GROUND | Self::BODIES_THAT_STAY;

    /// What stands today: closed ground, soft seals and bodies.
    pub const TODAY: i64 = Self::CLOSED | Self::SOFT_SEALS | Self::BODIES;

    /// The old default of `layers`: `GROUND | POSTS`.
    /// The old default of `body_radius`: `0.0`.
    pub fn new(layers: i64, body_radius: f64) -> Self {
        Self {
            blocked_by: layers,
            radius: body_radius,
        }
    }

    /// Every layer this mover is stopped by, as the bits of the layer constants above.
    pub fn layers_blocked(&self) -> i64 {
        self.blocked_by
    }

    /// The reach of the mover's body round its feet; zero for a point.
    pub fn body_reach(&self) -> f64 {
        self.radius
    }

    /// Whether `layer` (one of the constants above) stops this mover.
    pub fn is_blocked_by(&self, layer: i64) -> bool {
        self.blocked_by & layer != 0
    }

    /// The mover of no body stopped by `layers`, shared: one is built per set of layers and handed to every caller
    /// that asks, so a question asked every frame by hundreds of walkers builds nothing.
    pub fn of(layers: i64) -> Self {
        Self::new(layers, 0.0)
    }

    /// The city as it is built: the ground and the posts, nothing a day puts down. What every plan that guarantees
    /// the city stays walkable floods over (`CityMap.walk_field_from()`, `ReachabilityGrid`), and what
    /// `CityMap.is_walkable()` answers.
    pub fn lattice() -> Self {
        Self::of(Self::GROUND | Self::POSTS)
    }

    /// The ground alone, posts left open: the lattice the route tree grows on (`RouteTree`), where a route crossing
    /// a mouth's row of posts is a detour by the sidewalk inside the same junction box.
    pub fn ground() -> Self {
        Self::of(Self::GROUND)
    }

    /// A figure on foot: stopped by everything that stops her — the ground, the posts, today's closures, the soft
    /// seals and every stationary body. What every event figure walks as, and what the red arrow's sweep and a
    /// placement that has to be reachable today ask.
    /// The old default of `body_radius`: `0.0`.
    pub fn on_foot(body_radius: f64) -> Self {
        if is_zero_approx(body_radius) {
            return Self::of(Self::GROUND | Self::POSTS | Self::TODAY);
        }
        Self::new(Self::GROUND | Self::POSTS | Self::TODAY, body_radius)
    }

    /// A figure on foot whose place is being chosen: stopped by what stops `on_foot()`, less the garbage, which
    /// gives way to it once it stands, or lets it run off (`BODIES_THAT_STAY`). So no heap refuses it a place, and none hides one end
    /// of a line asked with this from the other. A way walked to a place still goes round the heaps (`on_foot()`),
    /// so whoever chooses a place by a way may choose another than with none about.
    pub fn put_down() -> Self {
        Self::of(
            Self::GROUND | Self::POSTS | Self::CLOSED | Self::SOFT_SEALS | Self::BODIES_THAT_STAY,
        )
    }

    /// A car that drives: stopped by the ground, the posts, today's closures and every stationary body, and kept to
    /// street ground. A soft seal takes only the sidewalks, so its carriageway stays open to a car
    /// (`CityMap.soft_sealed_tiles()`).
    /// The old default of `body_radius`: `0.0`.
    pub fn vehicle(body_radius: f64) -> Self {
        Self::new(
            Self::GROUND | Self::POSTS | Self::CLOSED | Self::BODIES | Self::STREETS,
            body_radius,
        )
    }

    /// The lanes the bodies shut to a crowd car driving along a street that runs up the screen where `vertical`, or
    /// across it: what stops it of what stands in the street, asked of its lane's own tile.
    /// The old default of `layers`: `0`.
    pub fn in_a_lane(vertical: bool, layers: i64) -> Self {
        Self::of(
            layers
                | if vertical {
                    Self::LANES_UP
                } else {
                    Self::LANES_ACROSS
                },
        )
    }
}

/// Which layers hold each tile of the map, a bit a layer ([`Mover`]'s constants): what the layers' own records say, by tile.
/// Hundreds of walkers ask it in every step and a dawn asks it a million times, so an answer is one look and not a search
/// of every record.
#[derive(Clone, Debug, Default)]
struct OnTiles {
    /// The map's, in tiles; nothing where the record was made for no map.
    size: Cell,
    layers: Vec<u16>,
}

impl OnTiles {
    /// Where a tile of the map stands; none off it, where the records themselves have to be asked.
    fn at(&self, tile: Cell) -> Option<usize> {
        let is_on_the_map =
            tile.x >= 0 && tile.y >= 0 && tile.x < self.size.x && tile.y < self.size.y;
        is_on_the_map.then(|| (tile.y * self.size.x + tile.x) as usize)
    }

    fn enters(&mut self, tile: Cell, layer: i64) {
        if let Some(at) = self.at(tile) {
            self.layers[at] |= layer as u16;
        }
    }

    fn leaves(&mut self, tile: Cell, layer: i64) {
        if let Some(at) = self.at(tile) {
            self.layers[at] &= !(layer as u16);
        }
    }

    /// The tiles of `layer` are `now` in place of `before`.
    fn change<'a>(
        &mut self,
        layer: i64,
        before: impl Iterator<Item = &'a Cell>,
        now: impl Iterator<Item = &'a Cell>,
    ) {
        before.for_each(|tile| self.leaves(*tile, layer));
        now.for_each(|tile| self.enters(*tile, layer));
    }
}

/// One layer of bodies: how many of them hold each tile.
#[derive(Clone, Debug)]
struct Bodies {
    /// Which of [`Mover`]'s layers it is.
    layer: i64,
    counts: OrderedMap<Cell, i64>,
}

impl Bodies {
    fn of(layer: i64) -> Self {
        Self {
            layer,
            counts: OrderedMap::new(),
        }
    }

    /// Counts one more body on each of `tiles`; `version` moves on for every tile that enters the layer.
    fn count_in(&mut self, tiles: &[Cell], on_tiles: &mut OnTiles, version: &mut i64) {
        for &tile in tiles {
            let count = self.counts.get_or_insert_with(tile, || 0);
            *count += 1;
            if *count == 1 {
                *version += 1;
                on_tiles.enters(tile, self.layer);
            }
        }
    }

    /// Counts one body fewer on each of `tiles`; `version` moves on for every tile that leaves the layer.
    fn count_out(&mut self, tiles: &[Cell], on_tiles: &mut OnTiles, version: &mut i64) {
        for &tile in tiles {
            let left = self.counts.get(&tile).copied().unwrap_or(0) - 1;
            if left > 0 {
                self.counts.insert(tile, left);
            } else {
                self.counts.erase(&tile);
                *version += 1;
                on_tiles.leaves(tile, self.layer);
            }
        }
    }

    fn clear(&mut self, on_tiles: &mut OnTiles) {
        on_tiles.change(self.layer, self.counts.keys(), [].iter());
        self.counts.clear();
    }
}

/// One map's record of what stands on its ground today, the half of "can this mover stand here" that is not the
/// ground's own tile type: a precinct's posts, today's closures, the tiles a soft seal shuts to walkers, and the
/// tiles under every stationary solid body with the lanes it shuts: of the road to the cars, and of the sidewalk
/// beside it to the crowd's walkers (`ShutLanes`).
#[derive(Clone, Debug)]
pub struct BlockedLayer {
    /// What the records below hold, by tile.
    on_tiles: OnTiles,
    /// Tile -> true where a precinct's post stands.
    posts: CellSet,
    /// Tile -> true for today's closed ground (`CityMap.close_streets()`, the fenced park).
    closed: CellSet,
    /// Tile -> true where a soft seal's body shuts the sidewalk to walkers today.
    soft_sealed: CellSet,
    /// Tile -> how many stationary solid bodies stand on it.
    bodies: Bodies,
    /// Tile -> how many of them stay when a figure is put down there (`Mover.BODIES_THAT_STAY`).
    staying: Bodies,
    /// Lane tile -> how many stationary solid bodies shut that lane there, of the streets running up the screen and
    /// of those running across it.
    lanes_up: Bodies,
    lanes_across: Bodies,
    /// Tile -> how many stationary solid bodies keep the crowd's walkers off it: those standing on it, and those
    /// that shut the sidewalk lane it names to walkers (`Mover.WALKER_GROUND`).
    walker_ground: Bodies,
    /// Owner id -> true for a body that gives way to a figure put down on it.
    giving_way: Vec<BodyOwner>,
    /// Owner id -> the lanes it recorded as shut.
    shut_by: OrderedMap<BodyOwner, ShutLanes>,
    /// Owner id -> the tiles it recorded, so `release()` gives exactly those back.
    owners: OrderedMap<BodyOwner, Vec<Cell>>,
    /// Bumped whenever a tile enters or leaves `bodies` or the lanes they shut — a version a reader only compares
    /// with the one its own answer was built from (the red arrow's sweeps, a figure's walk to her).
    body_version: i64,
}

/// The record of no map, whose every answer is searched for.
impl Default for BlockedLayer {
    fn default() -> Self {
        Self::of_a_map(Cell::ZERO)
    }
}

impl BlockedLayer {
    /// Nothing recorded yet, on a map of `size` tiles.
    pub fn of_a_map(size: Cell) -> Self {
        Self {
            on_tiles: OnTiles {
                size,
                layers: vec![0; (size.x.max(0) * size.y.max(0)) as usize],
            },
            posts: CellSet::new(),
            closed: CellSet::new(),
            soft_sealed: CellSet::new(),
            bodies: Bodies::of(Mover::BODIES),
            staying: Bodies::of(Mover::BODIES_THAT_STAY),
            lanes_up: Bodies::of(Mover::LANES_UP),
            lanes_across: Bodies::of(Mover::LANES_ACROSS),
            walker_ground: Bodies::of(Mover::WALKER_GROUND),
            giving_way: Vec::new(),
            shut_by: OrderedMap::new(),
            owners: OrderedMap::new(),
            body_version: 0,
        }
    }

    /// Records the precinct's posts afresh: the tiles under `at`, replacing whatever was laid before
    /// (`CityMap.index_posts()`).
    pub fn lay_posts(&mut self, at: &[Cell]) {
        self.on_tiles
            .change(Mover::POSTS, self.posts.iter(), at.iter());
        self.posts = at.iter().copied().collect();
    }

    /// Today's closed ground as the record itself, tile -> true, not a copy: what a closure writes into and a flood
    /// reads (`CityMap.closed_tile_set()`).
    pub fn todays_closed_tiles(&self) -> &CellSet {
        &self.closed
    }

    /// Lets go of today's closed ground and records `tiles` as the closed ground instead.
    pub fn replace_closed_tiles(&mut self, tiles: CellSet) {
        self.on_tiles
            .change(Mover::CLOSED, self.closed.iter(), tiles.iter());
        self.closed = tiles;
    }

    /// Today's soft-sealed sidewalk as the record itself, tile -> true (`CityMap.soft_sealed_tiles()`).
    pub fn todays_soft_sealed_tiles(&self) -> &CellSet {
        &self.soft_sealed
    }

    /// Marks one tile as soft-sealed to walkers for today.
    pub(crate) fn seal_soft_tile(&mut self, tile: Cell) {
        self.on_tiles.enters(tile, Mover::SOFT_SEALS);
        self.soft_sealed.insert(tile);
    }

    /// Lets go of today's soft seals.
    pub(crate) fn clear_soft_seals(&mut self) {
        self.on_tiles
            .change(Mover::SOFT_SEALS, self.soft_sealed.iter(), [].iter());
        self.soft_sealed.clear();
    }

    /// The tiles under today's stationary solid bodies as the record itself, tile -> how many bodies stand on it
    /// (`CityMap.obstructed_tiles`).
    pub fn todays_body_tiles(&self) -> &OrderedMap<Cell, i64> {
        &self.bodies.counts
    }

    /// How many times a tile has entered or left the bodies' ground: a version a reader compares with the one its
    /// own answer was built from (`CityMap.obstruction_version`).
    pub fn body_ground_changes(&self) -> i64 {
        self.body_version
    }

    /// Whether anything on this record of `layers` (a `Mover`'s `layers_blocked()`, or part of it) stands on
    /// `tile`. The ground's own type is the map's question (`CityMap.passable()`).
    pub fn blocks(&self, tile: Cell, layers: i64) -> bool {
        if let Some(at) = self.on_tiles.at(tile) {
            return i64::from(self.on_tiles.layers[at]) & layers != 0;
        }
        (layers & Mover::POSTS != 0 && self.posts.has(&tile))
            || (layers & Mover::CLOSED != 0 && self.closed.has(&tile))
            || (layers & Mover::SOFT_SEALS != 0 && self.soft_sealed.has(&tile))
            || (layers & Mover::BODIES != 0 && self.bodies.counts.has(&tile))
            || (layers & Mover::LANES_UP != 0 && self.lanes_up.counts.has(&tile))
            || (layers & Mover::LANES_ACROSS != 0 && self.lanes_across.counts.has(&tile))
            || (layers & Mover::WALKER_GROUND != 0 && self.walker_ground.counts.has(&tile))
            || (layers & Mover::BODIES_THAT_STAY != 0 && self.staying.counts.has(&tile))
    }

    /// Writes `value` into `ground` (a flat grid `width` wide and `height` deep, indexed `y * width + x`) at every
    /// tile this record holds in `layers`: how a flood lays the record out once rather than asking it per neighbor.
    pub fn lay_out(&self, ground: &mut [i32], width: i64, height: i64, layers: i64, value: i32) {
        let mut write = |tile: Cell| {
            let (x, y) = (i64::from(tile.x), i64::from(tile.y));
            if x >= 0 && y >= 0 && x < width && y < height {
                ground[(y * width + x) as usize] = value;
            }
        };
        for (layer, record) in [
            (Mover::POSTS, &self.posts),
            (Mover::CLOSED, &self.closed),
            (Mover::SOFT_SEALS, &self.soft_sealed),
        ] {
            if layers & layer != 0 {
                record.iter().for_each(|&tile| write(tile));
            }
        }
        for (layer, record) in [
            (Mover::BODIES, &self.bodies.counts),
            (Mover::BODIES_THAT_STAY, &self.staying.counts),
        ] {
            if layers & layer != 0 {
                record.keys().for_each(|&tile| write(tile));
            }
        }
    }

    /// Every tile this record holds in `layers`, as one set: what a flood over another grid (`ReachabilityGrid`) is
    /// handed as its blocked tiles.
    pub fn tiles_of(&self, layers: i64) -> CellSet {
        let mut found = CellSet::new();
        for (layer, record) in [
            (Mover::POSTS, &self.posts),
            (Mover::CLOSED, &self.closed),
            (Mover::SOFT_SEALS, &self.soft_sealed),
        ] {
            if layers & layer != 0 {
                for &tile in record.iter() {
                    found.insert(tile);
                }
            }
        }
        for (layer, record) in [
            (Mover::BODIES, &self.bodies.counts),
            (Mover::BODIES_THAT_STAY, &self.staying.counts),
        ] {
            if layers & layer != 0 {
                for &tile in record.keys() {
                    found.insert(tile);
                }
            }
        }
        found
    }

    /// Records one body's tiles, and the lanes it shuts, under `owner`, whom the caller
    /// names again to give them back. Re-recording the same owner replaces its old tiles, so a body that moved or a plan
    /// recorded again on a second day cannot leave tiles behind. One that `gives_way` goes from under a figure put
    /// down on it, so whoever chooses the figure's place overlooks it (`Mover.put_down()`).
    pub fn obstruct(
        &mut self,
        owner: BodyOwner,
        tiles: &[Cell],
        shut: Option<&ShutLanes>,
        gives_way: bool,
    ) {
        self.release(owner);
        if tiles.is_empty() {
            return;
        }
        let (on_tiles, version) = (&mut self.on_tiles, &mut self.body_version);
        self.bodies.count_in(tiles, on_tiles, version);
        if gives_way {
            self.giving_way.push(owner);
        } else {
            self.staying.count_in(tiles, on_tiles, version);
        }
        if let Some(shut) = shut {
            self.lanes_up.count_in(shut.up(), on_tiles, version);
            self.lanes_across.count_in(shut.across(), on_tiles, version);
        }
        self.walker_ground.count_in(tiles, on_tiles, version);
        if let Some(shut) = shut {
            self.walker_ground
                .count_in(shut.walkers(), on_tiles, version);
            self.shut_by.insert(owner, shut.clone());
        }
        self.owners.insert(owner, tiles.to_vec());
    }

    /// Gives one body's tiles back. An unknown owner is a no-op, so every way a body can stop existing may call
    /// this without checking first.
    pub fn release(&mut self, owner: BodyOwner) {
        let Some(tiles) = self.owners.erase(&owner) else {
            return;
        };
        let shut = self.shut_by.erase(&owner);
        let (on_tiles, version) = (&mut self.on_tiles, &mut self.body_version);
        self.bodies.count_out(&tiles, on_tiles, version);
        if let Some(at) = self.giving_way.iter().position(|&other| other == owner) {
            self.giving_way.remove(at);
        } else {
            self.staying.count_out(&tiles, on_tiles, version);
        }
        if let Some(shut) = &shut {
            self.lanes_up.count_out(shut.up(), on_tiles, version);
            self.lanes_across
                .count_out(shut.across(), on_tiles, version);
        }
        self.walker_ground.count_out(&tiles, on_tiles, version);
        if let Some(shut) = &shut {
            self.walker_ground
                .count_out(shut.walkers(), on_tiles, version);
        }
    }

    /// Clears every body, at the start of a day.
    pub fn clear_bodies(&mut self) {
        let on_tiles = &mut self.on_tiles;
        self.bodies.clear(on_tiles);
        self.staying.clear(on_tiles);
        self.giving_way.clear();
        self.lanes_up.clear(on_tiles);
        self.lanes_across.clear(on_tiles);
        self.walker_ground.clear(on_tiles);
        self.owners.clear();
        self.shut_by.clear();
        self.body_version += 1;
    }
}

#[cfg(test)]
mod tests;
