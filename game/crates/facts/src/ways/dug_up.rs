//! The road of a closed street dug up, and how pieces are spread over a street.
//!
//! Replaces `src/routes/road_dug_up.gd`, `src/routes/street_spread.gd`.

use crate::below::*;

/// Where the road of a street closed for roadworks is dug up, wall to wall, and the ground that takes. Nobody walks
/// over a trench: its tiles are closed ground to everybody (`CityMap.close_streets()`), and its body stops her
/// (`City`). It is dug only where it is in nobody's way (`in_the_street()`). An alley or an archway may open on a
/// closed street between its two barriers, and whoever comes out of it walks there.
#[derive(Clone, Debug, PartialEq)]
pub struct RoadDugUp {
    filling: StreetFillingPicture,
    middle: Vec2,
    tiles: Vec<Cell>,
}

impl RoadDugUp {
    pub fn new(filling: StreetFillingPicture, at: Vec2, tiles_taken: &[Cell]) -> Self {
        todo!()
    }

    /// The road of the street `closure` closes on `map` dug up, or none where every place for it is in somebody's
    /// way. `doors` is where the doors of the houses above a street running across are, in px across the screen: it
    /// keeps clear of them where it can.
    pub fn in_the_street(closure: &RoadClosure, map: &CityMap, doors: &[f64]) -> Option<RoadDugUp> {
        todo!()
    }

    /// What it is drawn from.
    pub fn filling(&self) -> StreetFillingPicture {
        todo!()
    }

    /// The middle of the street where it is dug up.
    pub fn middle(&self) -> Vec2 {
        todo!()
    }

    /// Every tile it takes.
    pub fn tiles(&self) -> &[Cell] {
        todo!()
    }
}

/// Where the bodies of what stands across a street stand, across the street's width and at the middle of the strip
/// it is stood on: a hard seal's bodies in a row from house to house (`of_a_row()`), and a region wall's and a
/// door's one body on each of the street's bands (`by_bands()`). Arithmetic only: it names no map and no row, and
/// `SealPlanner` and `RegionPlanner` ask it.
#[derive(Clone, Debug, PartialEq)]
pub struct StreetSpread {
}

impl StreetSpread {
    /// The index in `by_bands()`'s answer of the body that stands on the road: the low sidewalk's first, the high
    /// one's last.
    pub const ROAD: i64 = 1;

    /// Where the bodies of a row of `body` stand across `world`: whole vehicles one after the other with none on
    /// top of the next (`_end_to_end()`), and any other body as close as its circles touch (`_by_reach()`).
    pub fn of_a_row(world: Rect, horizontal: bool, body: &BodySpec) -> Vec<Vec2> {
        todo!()
    }

    /// One body on the middle of each sidewalk and one on the middle of the road, the low sidewalk's first and the
    /// road's `ROAD`, whatever the street's width, asked of the street's section
    /// (`StreetSection.sidewalk_middle_px()`, `width_px()`) and not counted by a body's radius: what a region
    /// wall's and a door's three bodies are placed by.
    pub fn by_bands(world: Rect, horizontal: bool, street: &StreetSection) -> Vec<Vec2> {
        todo!()
    }
}
