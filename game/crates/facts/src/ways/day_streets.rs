//! The streets of a day together: its routes, its closures, its walls and doors, and where a fire may be.
//!
//! Replaces `src/city/day_streets.gd`, `src/routes/route_source.gd`, the reading half of `src/routes/fire_streets.gd` and
//! `SpawnSiting.Region` of `src/world/spawn_siting.gd`.

use crate::below::*;
use crate::plan::placing::ground_of;

/// The walk a day is planned round: the old `RouteSource`, whose two makers were the tree of a day and the walk of the
/// escape's city.
#[derive(Clone, Debug)]
pub enum DayWalk {
    /// A day's own routes.
    Routes(Box<RouteTree>),
    /// The escape: one way through the city to the exit, with no choice in it.
    Escape(Box<EscapeWalk>),
}

/// The walk of the escape's city: the streets she runs along, from the building to the city's edge.
#[derive(Clone, Debug)]
pub struct EscapeWalk {
    pub streets: Vec<StreetId>,
    /// The ground of the walk: every tile of every cell a chain runs through (`open_cells`).
    pub tiles: CellSet,
    /// Every tile of the streets in `streets`, junction to junction: what the curb tint marks.
    pub street_tiles: CellSet,
    /// The mouths of the courts the walk goes through, the archways' own tiles (`end_tiles()`).
    pub end_tiles: CellSet,
    /// The street she sets off in.
    pub starts_in: Option<StreetId>,
    pub start: Vec2,
    pub ends: Vec<Vec2>,
    pub corridor: Option<Corridor>,
}

/// What both walks answer.
impl DayWalk {
    /// The streets the walk runs along, in order.
    pub fn streets_on_the_walk(&self) -> &[StreetId] {
        match self {
            Self::Routes(tree) => tree.streets_on_the_walk(),
            Self::Escape(walk) => &walk.streets,
        }
    }

    /// Whether the walk runs along `segment`; for the escape, along the tile `along` of it where one is named.
    pub fn walks_the_street(&self, segment: &Segment, along: Option<i64>) -> bool {
        match self {
            Self::Routes(tree) => tree.walks_the_street(segment),
            // Asked at the street's middle, or at `along`: a chain that only turns at a street's end does not walk
            // it.
            Self::Escape(walk) => cross_section(segment, along)
                .into_iter()
                .any(|tile| walk.tiles.has(&tile)),
        }
    }

    /// Whether the walk reaches an alley's ground.
    pub fn reaches_the_alley(&self, map: &CityMap, rect: CellRect) -> bool {
        match self {
            Self::Routes(tree) => tree.reaches_the_alley(map, rect),
            Self::Escape(_) => false,
        }
    }

    /// Whether a route runs over `tile`.
    pub fn carries_a_route(&self, tile: Cell) -> bool {
        match self {
            Self::Routes(tree) => tree.carries_a_route(tile),
            Self::Escape(walk) => walk.tiles.has(&tile),
        }
    }

    /// The tiles of the cells where the walk ends.
    pub fn end_tiles(&self) -> &CellSet {
        match self {
            Self::Routes(tree) => tree.end_tiles(),
            Self::Escape(walk) => &walk.end_tiles,
        }
    }

    /// Whether the curb at `tile` is marked for her.
    /// Old name: `marks_the_kerb_at`.
    pub fn marks_the_curb_at(&self, tile: Cell) -> bool {
        match self {
            Self::Routes(tree) => tree.marks_the_curb_at(tile),
            Self::Escape(walk) => walk.street_tiles.has(&tile),
        }
    }

    /// The street she sets off in; none where the walk names none.
    pub fn street_it_starts_in(&self) -> Option<StreetId> {
        match self {
            Self::Routes(tree) => tree.street_it_starts_in(),
            Self::Escape(walk) => walk.starts_in,
        }
    }

    /// The ground the walk runs through; none where nothing is placed by it.
    pub fn corridor(&self) -> Option<&Corridor> {
        match self {
            Self::Routes(tree) => Some(tree.corridor()),
            Self::Escape(walk) => walk.corridor.as_ref(),
        }
    }

    /// Where the walk begins, in the world.
    pub fn start(&self) -> Vec2 {
        match self {
            Self::Routes(tree) => tree.start(),
            Self::Escape(walk) => walk.start,
        }
    }

    /// Where it may end, in the world.
    pub fn ends(&self) -> Vec<Vec2> {
        match self {
            Self::Routes(_) => Vec::new(),
            Self::Escape(walk) => walk.ends.clone(),
        }
    }
}

/// The streets a building may burn on today, and the ones a fire must leave open. Making them is the part
/// `closures-and-regions`.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct FireStreets {
    /// Where the day may stand its fire.
    pub may_burn: StreetSet,
    /// Streets the fire's day keeps open, whatever else would close them.
    pub kept_open: StreetSet,
}

impl FireStreets {
    /// Whether a house may burn on the street `key`.
    pub fn may_burn_on(&self, key: StreetId) -> bool {
        self.may_burn.has(&key)
    }

    /// Whether the street `key` is kept open today: nothing may shut its road.
    pub fn keeps_open(&self, key: StreetId) -> bool {
        self.kept_open.has(&key)
    }

    /// Whether the day keeps no street open.
    pub fn is_empty(&self) -> bool {
        self.kept_open.is_empty()
    }

    /// How many streets a house may burn on and how many are kept open, as the run log prints them.
    pub fn summary_words(&self) -> String {
        format!(
            "a house may burn on {} streets, {} kept open for its engine",
            self.may_burn.len(),
            self.kept_open.len()
        )
    }
}

/// What stands in the walls and doors of the regions today, as a thing coming from out of her sight has to go round it.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct SitingRegion {
    pub walled_alleys: Vec<CellRect>,
    /// The bodies as discs, each where it stands with how far it obstructs.
    pub discs: Vec<Disc>,
}

/// The tiles across `segment` at its middle, or at `along` where one is named (`SealPlanner.runs_through()`).
fn cross_section(segment: &Segment, along: Option<i64>) -> Vec<Cell> {
    let rect = segment.tile_rect();
    let at = |middle: i32| along.map_or(middle, |along| along as i32);
    if segment.is_horizontal() {
        let x = at(rect.position.x + rect.size.x / 2);
        (0..rect.size.y)
            .map(|row| Cell::new(x, rect.position.y + row))
            .collect()
    } else {
        let y = at(rect.position.y + rect.size.y / 2);
        (0..rect.size.x)
            .map(|column| Cell::new(rect.position.x + column, y))
            .collect()
    }
}

impl SitingRegion {
    /// The region of `plan`'s wall and doors, each body laid as discs on `map` where it was placed, the wall's first.
    fn laid_on(map: CityNow<'_>, plan: &RegionPlan) -> Self {
        let mut discs = Vec::new();
        for body in plan.wall_plans().iter().chain(plan.door_plans()) {
            let ground = ground_of(&map, body, body.placed_at(), body.obstructs_within());
            discs.extend_from_slice(ground.as_discs());
        }
        Self {
            walled_alleys: plan.walled_alleys().to_vec(),
            discs,
        }
    }
}

/// The streets of a day, made at dawn and only read after it but for the region plan, which the day replaces once
/// where a door falls out of use (`replace_region_plan()`).
#[derive(Clone, Debug)]
pub struct DayStreets {
    walk: DayWalk,
    tutorial: Option<TutorialRoute>,
    region_plan: RegionPlan,
    closures: Vec<RoadClosure>,
    fires: FireStreets,
    /// Made with the region plan, since it follows from it.
    siting_region: SitingRegion,
}

impl DayStreets {
    /// The streets of a day. `map` is asked for the ground each body of the regions covers (`ground_of()`).
    pub fn new(
        map: CityNow<'_>,
        walk: DayWalk,
        tutorial: Option<TutorialRoute>,
        region_plan: RegionPlan,
        closures: Vec<RoadClosure>,
        fires: FireStreets,
    ) -> Self {
        let siting_region = SitingRegion::laid_on(map, &region_plan);
        Self {
            walk,
            tutorial,
            region_plan,
            closures,
            fires,
            siting_region,
        }
    }

    /// Puts another plan of the walls and doors in the place of today's, the siting region with it.
    pub fn replace_region_plan(&mut self, map: CityNow<'_>, plan: RegionPlan) {
        self.siting_region = SitingRegion::laid_on(map, &plan);
        self.region_plan = plan;
    }

    pub fn walk(&self) -> &DayWalk {
        &self.walk
    }

    /// The day's routes; none in the escape. The old `route_tree()`.
    pub fn routes(&self) -> Option<&RouteTree> {
        match &self.walk {
            DayWalk::Routes(tree) => Some(tree),
            DayWalk::Escape(_) => None,
        }
    }

    /// The lesson walk of days 1 and 2; none on every other day.
    pub fn tutorial(&self) -> Option<&TutorialRoute> {
        self.tutorial.as_ref()
    }

    pub fn region_plan(&self) -> &RegionPlan {
        &self.region_plan
    }

    pub fn closures(&self) -> &[RoadClosure] {
        &self.closures
    }

    pub fn fires(&self) -> &FireStreets {
        &self.fires
    }

    /// What a thing coming from out of her sight has to go round.
    pub fn siting_region(&self) -> &SitingRegion {
        &self.siting_region
    }

    /// The closures in words, for the run log.
    pub fn closure_summary(&self) -> String {
        let words: Vec<String> = self
            .closures
            .iter()
            .map(RoadClosure::summary_words)
            .collect();
        if words.is_empty() {
            "none".to_string()
        } else {
            words.join(", ")
        }
    }
}

#[cfg(test)]
mod tests;
