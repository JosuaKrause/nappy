//! The hand-drawn ground the tests of this crate stand on: a city drawn a letter a tile, on tiles of 32 px, with the
//! day's bodies and records laid on it by the writers a dawn uses.

use base::{Cell, CellRect, CitySizes, StreetLattice, StreetSizes, Vec2};
use facts::{BodyOwner, CityDraft, CityMap, CityNow, Today};

/// A tile's side on this ground.
pub(crate) const TILE: f64 = 32.0;

/// Streets six tiles wide with tiles of 32 px, round blocks of eight.
pub(crate) fn lattice() -> StreetLattice {
    let street = StreetSizes::new(64, 64, 2, 2);
    let game = CitySizes::of_the_game();
    let sizes = CitySizes::new(
        Cell::new(8, 8),
        Cell::new(32, 32),
        &street,
        &street,
        2,
        game.archways(),
        game.roof_reach(),
    );
    StreetLattice::new(&sizes, None)
}

pub(crate) struct Ground {
    pub(crate) map: CityMap,
    pub(crate) today: Today,
    bodies: u32,
}

impl Ground {
    /// The ground `rows` draw (`facts::CityDraft::drawn()`): `.` sidewalk, `#` building, `=` road.
    pub(crate) fn drawn(rows: &[&str]) -> Self {
        let map = CityDraft::drawn(&lattice(), rows)
            .expect("it is well drawn")
            .finish();
        let today = Today::new(&map);
        Self {
            map,
            today,
            bodies: 0,
        }
    }

    /// Sidewalk all over, `wide` tiles by `deep`, with a building on each tile of `walls`.
    pub(crate) fn yard(wide: i32, deep: i32, walls: &[CellRect]) -> Self {
        let rows: Vec<String> = (0..deep)
            .map(|y| {
                (0..wide)
                    .map(|x| {
                        let built = walls.iter().any(|wall| wall.has_cell(Cell::new(x, y)));
                        if built { '#' } else { '.' }
                    })
                    .collect()
            })
            .collect();
        let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
        Self::drawn(&rows)
    }

    pub(crate) fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }

    /// Stands one solid body on `tiles`, and says whose it is.
    pub(crate) fn body(&mut self, tiles: &[Cell]) -> BodyOwner {
        self.bodies += 1;
        let owner = BodyOwner::Garbage(self.bodies);
        self.today.obstruct_tiles(owner, tiles, false);
        owner
    }
}

/// The middle of the tile at (`x`, `y`).
pub(crate) fn middle(x: i32, y: i32) -> Vec2 {
    Vec2::new((f64::from(x) + 0.5) * TILE, (f64::from(y) + 0.5) * TILE)
}

/// The tiles of a rect, one by one.
pub(crate) fn tiles(x: i32, y: i32, wide: i32, deep: i32) -> Vec<Cell> {
    CellRect::new(x, y, wide, deep).cells().collect()
}
