//! Replaces `src/city/street_side.gd`.

use crate::{Cell, CellRect, Rect, SideId, StreetId, StreetLattice, TileGrid, Vec2};

/// **One sidewalk of one street between two crossings, in px**: what a street fixture is placed on. Its tiles
/// are counted from either end, the tile at the crossing being the first, and a place across it from the edge
/// of its road, so a placer writes the rule as it is said (the third tile from this end, 6 px behind the road)
/// whatever the street's direction, the length of its blocks and the size of its tiles.
///
/// A value over the city's lattice (`StreetLattice`), with no map: what is painted on the side, and what opens
/// onto it, is the map's.
#[derive(Clone, Debug)]
pub struct StreetSide {
    key: StreetId,
    lane: i64,
    runs_up: bool,
    toward_the_road: Cell,
    tiles: CellRect,
    ground: Rect,
    curb_lane: Rect,
    grid: TileGrid,
}

impl StreetSide {
    /// The side of the street `key` (`StreetNetwork::Segment::key()`) on `lattice` whose lane against the curb
    /// is the one `curb_offset` tiles into the street (`StreetSection::curb_lanes()`).
    pub fn new(lattice: &StreetLattice, key: StreetId, curb_offset: i64) -> Self {
        let grid = lattice.grid().clone();
        let runs_up = key.runs_up;
        let is_the_low_one = curb_offset < lattice.streets(runs_up).road_start();
        let across = if runs_up { Cell::RIGHT } else { Cell::DOWN };
        let between = lattice.street_rect(key.junction, !runs_up);
        let tiles = lattice.sidewalk_bands(between, !runs_up)[usize::from(!is_the_low_one)];
        let mut curb = CellRect::at(between.position + across * curb_offset as i32, tiles.size);
        if runs_up {
            curb.size.x = 1;
        } else {
            curb.size.y = 1;
        }
        Self {
            key,
            lane: curb_offset,
            runs_up,
            toward_the_road: if is_the_low_one { across } else { -across },
            tiles,
            ground: grid.rect_of(tiles),
            curb_lane: grid.rect_of(curb),
            grid,
        }
    }

    /// Which side it is, as one value: its street's key and its curb lane's offset. What a set of sides is
    /// keyed on.
    pub fn identity(&self) -> SideId {
        SideId {
            street: self.key,
            curb_lane: self.lane as i32,
        }
    }

    /// The key of its street.
    pub fn street(&self) -> StreetId {
        self.key
    }

    /// The offset of its lane against the curb, as its street counts its tiles.
    pub fn lane(&self) -> i64 {
        self.lane
    }

    /// Whether its street runs up the screen.
    pub fn runs_up(&self) -> bool {
        self.runs_up
    }

    /// The step across the street from it to its road.
    pub fn toward_the_road(&self) -> Cell {
        self.toward_the_road
    }

    /// Its tiles.
    pub fn tiles(&self) -> CellRect {
        self.tiles
    }

    /// Its ground, in px.
    pub fn ground(&self) -> Rect {
        self.ground
    }

    /// The ground of its lane against the curb, in px.
    pub fn curb_lane(&self) -> Rect {
        self.curb_lane
    }

    /// The tile of it `place` lies in.
    pub fn tile_at(&self, place: Vec2) -> Cell {
        self.grid.tile_at(place)
    }

    /// The block it runs along, which lies past the edge of the lattice for the outer side of the city's edge.
    pub fn block(&self) -> Cell {
        let after = self.key.junction;
        if self.toward_the_road.x + self.toward_the_road.y < 0 {
            after
        } else {
            after - self.toward_the_road
        }
    }

    /// The ground of `count` of its tiles along, as wide as it is, from the tile `first` (1 at the crossing) of
    /// the end at the higher coordinate where `from_the_far_end` and of the other where not.
    pub fn stretch(&self, from_the_far_end: bool, first: i64, count: i64) -> Rect {
        let (first, count) = (first as i32, count as i32);
        let from = if from_the_far_end {
            self.length() - (first - 1) - count
        } else {
            first - 1
        };
        let CellRect { position, size } = self.tiles;
        self.grid.rect_of(if self.runs_up {
            CellRect::new(position.x, position.y + from, size.x, count)
        } else {
            CellRect::new(position.x + from, position.y, count, size.y)
        })
    }

    /// A foot of `size` px whose low edge along the side lies at `along` and whose near face lies `behind` px
    /// behind the edge of the road.
    pub fn foot_at(&self, along: f64, size: Vec2, behind: f64) -> Rect {
        let (start, end) = (self.ground.position, self.ground.end());
        let at = if self.runs_up {
            let x = if self.toward_the_road.x > 0 {
                end.x() - behind - size.x()
            } else {
                start.x() + behind
            };
            Vec2::new(x, along)
        } else {
            let y = if self.toward_the_road.y > 0 {
                end.y() - behind - size.y()
            } else {
                start.y() + behind
            };
            Vec2::new(along, y)
        };
        Rect::at(at, size)
    }

    /// **The cross-sections `foot` takes**: the ground of the side as wide as it is, as far along as the foot
    /// goes, and `more_tiles` tiles further to either side.
    ///
    /// Where a caller has none of its own: `more_tiles` is `0`.
    pub fn cross_section(&self, foot: Rect, more_tiles: i64) -> Rect {
        let tile = self.grid.size_of(self.tiles.position);
        let (start, size) = (self.ground.position, self.ground.size);
        if self.runs_up {
            let up = tile.y() * more_tiles as f64;
            let (from, long) = (foot.position.y() - up, foot.size.y() + 2.0 * up);
            return Rect::new(start.x(), from, size.x(), long);
        }
        let on = tile.x() * more_tiles as f64;
        let (from, long) = (foot.position.x() - on, foot.size.x() + 2.0 * on);
        Rect::new(from, start.y(), long, size.y())
    }

    /// The ground of the side before `opening`, tiles of the block an alley or an archway takes, and
    /// `more_tiles` tiles further to either side; an empty rect where the opening does not touch the side.
    pub fn ground_before(&self, opening: CellRect, more_tiles: i64) -> Rect {
        let frontage = CellRect::at(self.tiles.position - self.toward_the_road, self.tiles.size);
        if !frontage.intersects(opening) {
            return Rect::default();
        }
        self.cross_section(self.grid.rect_of(opening), more_tiles)
    }

    fn length(&self) -> i32 {
        if self.runs_up {
            self.tiles.size.y
        } else {
            self.tiles.size.x
        }
    }
}

#[cfg(test)]
mod tests;
