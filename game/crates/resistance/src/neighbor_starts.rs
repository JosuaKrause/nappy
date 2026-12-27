//! **The starts day 10's neighbor may be drawn from**: the sidewalk tiles whose walk home is within a band of the walk
//! asked for, off her screen and on ground a contact may stand on. The draw takes the n-th tile offered, so the tiles are
//! listed in the order [`facts::CityNow::tiles_of_type`] has them and the same day offers the same tiles.
//!
//! **The ground is asked in its two halves.** Legal ground is fixed at dawn, so [`NeighborStarts::prime`] asks it of the
//! band the dawn's walk offers and keeps each answer for the day; the step that reads the mark then asks it of a tile
//! only where the day's draws moved the band. The kept answers stand while the map's record of the day is the one they
//! were asked under: a street closed or held during the walk changes it, and then the rules are asked afresh. What
//! stands on a tile is the day's draws' to change, so it is asked of every tile in the band at the start's own step.
//!
//! Replaces `src/resistance/neighbor_starts.gd`.

use base::{Cell, TileType, Vec2};
use facts::{CityNow, WorldMap};
use ports::{Sight, StartAsk, StartRule, WhereToStart};

/// What a tile's kept answer of legal ground is.
const UNKNOWN: u8 = 0;
const LEGAL: u8 = 1;
const NOT_LEGAL: u8 = 2;

/// What a start is judged by, lent for one asking.
#[derive(Clone, Copy)]
pub struct StartsAmong<'a> {
    pub city: CityNow<'a>,
    pub view: &'a dyn ports::InView,
    pub starts: &'a dyn WhereToStart,
    /// The walk's length home from each tile, by the map's own numbering of tiles ([`ports::KeptWalk`]).
    pub field: &'a [i32],
    /// Who is to start: what it draws and how it walks. Its `her` is where she is.
    pub asked: StartAsk,
}

impl StartsAmong<'_> {
    fn sight(&self) -> Sight<'_> {
        Sight {
            world: &self.city,
            view: self.view,
        }
    }
    fn allows(&self, rule: StartRule, at: Vec2) -> bool {
        self.starts.allows(self.sight(), &[rule], &self.asked, at)
    }
}

/// The starts of a day's neighbor, with what was kept of the ground.
#[derive(Clone, Debug)]
pub struct NeighborStarts {
    /// How far either side of the walk asked for a start's own walk may be, in tiles.
    band: i64,
    /// How far from her a start has to be, in px.
    clear_of_her: f64,
    /// A tile's flat index to whether it is legal ground; empty before [`NeighborStarts::prime`].
    legal: Vec<u8>,
    /// The map's record of the day the kept answers were asked under, none when nothing is kept.
    primed_under: Option<i64>,
}

impl NeighborStarts {
    pub fn new(band: i64, clear_of_her: f64) -> Self {
        Self {
            band,
            clear_of_her,
            legal: Vec::new(),
            primed_under: None,
        }
    }

    /// Asks legal ground of every tile the band offers, ahead of the step that draws the start: at dawn, where the work
    /// is part of a load and not of the walk. Places nothing and rolls nothing.
    pub fn prime(&mut self, wanted: i64, among: &StartsAmong<'_>) {
        self.keep_afresh(among.city);
        for &tile in among.city.tiles_of_type(TileType::Sidewalk) {
            if self.is_in_the_band(tile, wanted, among) {
                self.is_legal(tile, among);
            }
        }
    }

    /// Drops what [`NeighborStarts::prime`] kept: the next day's ground is its own.
    pub fn forget(&mut self) {
        self.legal = Vec::new();
        self.primed_under = None;
    }

    /// Every tile the draw chooses among: a sidewalk tile whose walk is within the band of `wanted`, at least the clear
    /// distance from her with nothing drawn there in her view, and on ground a contact may stand on.
    pub fn offered(&mut self, wanted: i64, among: &StartsAmong<'_>) -> Vec<Cell> {
        let mut found = Vec::new();
        for &tile in among.city.tiles_of_type(TileType::Sidewalk) {
            if self.is_offered(wanted, tile, among) {
                found.push(tile);
            }
        }
        found
    }

    /// Whether `tile` is one [`NeighborStarts::offered`] lists.
    pub fn is_offered(&mut self, wanted: i64, tile: Cell, among: &StartsAmong<'_>) -> bool {
        self.is_in_the_band(tile, wanted, among)
            && self.is_clear_of_her(tile, among)
            && self.stands_on(tile, among)
    }

    fn is_in_the_band(&self, tile: Cell, wanted: i64, among: &StartsAmong<'_>) -> bool {
        let walk = among.city.map.distance_at(among.field, tile);
        walk >= 0 && (walk - wanted).abs() <= self.band
    }

    fn is_clear_of_her(&self, tile: Cell, among: &StartsAmong<'_>) -> bool {
        let at = among.city.tile_to_world(tile);
        at.distance_to(among.asked.her) >= self.clear_of_her
            && among.allows(StartRule::DrawingOffTheView, at)
    }

    /// Ground a contact may stand on: legal ground, then open to the mover.
    fn stands_on(&mut self, tile: Cell, among: &StartsAmong<'_>) -> bool {
        self.is_legal(tile, among)
            && among
                .starts
                .is_open_where_legal(among.sight(), &among.asked, tile)
    }

    fn keep_afresh(&mut self, city: CityNow<'_>) {
        self.primed_under = Some(city.day_record_version());
        let size = city.size_in_tiles();
        self.legal = vec![UNKNOWN; (size.x * size.y).max(0) as usize];
    }

    fn is_legal(&mut self, tile: Cell, among: &StartsAmong<'_>) -> bool {
        let at = among.city.tile_to_world(tile);
        let Some(version) = self.primed_under else {
            return among.allows(StartRule::LegalGround, at);
        };
        if version != among.city.day_record_version() {
            self.keep_afresh(among.city);
        }
        let width = among.city.size_in_tiles().x;
        let index = usize::try_from(tile.y * width + tile.x).expect("a tile of the map");
        if self.legal[index] == UNKNOWN {
            self.legal[index] = if among.allows(StartRule::LegalGround, at) {
                LEGAL
            } else {
                NOT_LEGAL
            };
        }
        self.legal[index] == LEGAL
    }
}

#[cfg(test)]
mod tests;
