//! What is built into the sidewalks for the whole run: street trees, the lamps of the crossings, posts.
//!
//! Replaces `src/city/city_fixtures.gd`.

use crate::below::*;

use base::floats::maxf;
use base::sort::sort_custom;

/// Every kind of fixture, in the order of the old enum.
const KINDS: [FixtureKind; 12] = [
    FixtureKind::StreetTree,
    FixtureKind::StreetLamp,
    FixtureKind::SideLamp,
    FixtureKind::TrafficLight,
    FixtureKind::WalkLight,
    FixtureKind::Hydrant,
    FixtureKind::Mailbox,
    FixtureKind::RelayBox,
    FixtureKind::NewsBoxes,
    FixtureKind::BikeStand,
    FixtureKind::Bicycle,
    FixtureKind::Bin,
];

/// How many tiles past a body a thing the day stands keeps clear, on a side whose lane stays open.
const CLEAR_TILES: i64 = 2;
/// How much of a tile a fixture's cross-section has to take for a walker to step round it, in px.
const TOUCHES_BY: f64 = 4.0;
/// How far along a figure steps aside before and after a body, in px.
const STEPS_ASIDE_OVER: f64 = 24.0;

/// The city's fixtures, laid once from the finished map and asked of this one object: what stands where for the
/// whole run (a `Fixture` each), and what follows from it, the tiles the day is refused, whether something may
/// stand on a piece of ground, what a picture hides, where a walker and a figure step aside, the streets that have
/// one of a kind, and which one is nearest a place.
#[derive(Clone, Debug)]
pub struct CityFixtures {
    /// `Fixture.Kind` -> every fixture of it (`Array`Fixture``), in the order its placer laid them.
    by_kind: OrderedMap<FixtureKind, Vec<Fixture>>,
    /// `Fixture.Kind` -> the keys of the streets one of it stands on, as a set.
    streets: OrderedMap<FixtureKind, StreetSet>,
    /// Every tile the day is refused, as a set.
    refused: CellSet,
    /// The fixtures with a foot, in the order they were handed in, and which of them a box near it can meet: each
    /// is kept by the ground of all its answers (`_ground_asked_of()`).
    footed: Vec<Fixture>,
    near: RectBuckets,
    /// The ground of every street tree's pit (`has_a_pit_under()`).
    pits: Vec<Rect>,
    /// Which of them a box can meet.
    pits_near: RectBuckets,
    /// Every curb tile the crowd's walkers step round, as a set.
    walked_round: CellSet,
}

impl CityFixtures {
    /// How near what the day stands or parks may come to a foot, in px.
    pub const CLEAR_OF_A_FOOT: f64 = 8.0;

    /// How far a street tree's pit reaches from its middle, in px.
    pub const PIT_REACH: f64 = 16.0;

    /// The fixtures `standing`, on the tiles of `grid`.
    pub fn new(standing: &[Fixture], grid: &TileGrid) -> Self {
        let mut fixtures = Self {
            by_kind: KINDS.iter().map(|&kind| (kind, Vec::new())).collect(),
            streets: KINDS.iter().map(|&kind| (kind, StreetSet::new())).collect(),
            refused: CellSet::new(),
            footed: Vec::new(),
            near: RectBuckets::new(&[]),
            pits: Vec::new(),
            pits_near: RectBuckets::new(&[]),
            walked_round: CellSet::new(),
        };
        for fixture in standing {
            let kind = fixture.kind();
            fixtures
                .by_kind
                .get_mut(&kind)
                .expect("every kind has its list")
                .push(fixture.clone());
            if fixture.is_on_a_street() {
                fixtures
                    .streets
                    .get_mut(&kind)
                    .expect("every kind has its set")
                    .insert(fixture.street());
            }
            fixtures.refuse_the_ground_of(fixture, grid);
            if fixture.foot().has_area() {
                fixtures.footed.push(fixture.clone());
            }
            if fixture.body().is_some() {
                fixtures.walk_round(fixture, grid);
            }
        }
        let asked: Vec<Rect> = fixtures.footed.iter().map(ground_asked_of).collect();
        fixtures.near = RectBuckets::new(&asked);
        fixtures.pits = fixtures
            .of_kind(FixtureKind::StreetTree)
            .iter()
            .map(|tree| Rect::at(tree.place(), Vec2::ZERO).grow(Self::PIT_REACH))
            .collect();
        fixtures.pits_near = RectBuckets::new(&fixtures.pits);
        fixtures
    }

    /// The fixtures of a map nothing stands on.
    pub fn none() -> Self {
        // A map nothing stands on refuses no tile, so the grid it would be measured on is never asked.
        Self::new(&[], &TileGrid::even())
    }

    /// Every fixture of `kind`, in the order its placer laid them.
    pub fn of_kind(&self, kind: FixtureKind) -> Vec<&Fixture> {
        self.by_kind[&kind].iter().collect()
    }

    /// Every tile a fixture stands on or keeps the day off (`Fixture.refused_extent()`), as a set: the ground
    /// `RowGround` refuses a candidate row, the same way it refuses a closed street, and the ground `SealPlanner`
    /// steps its own bodies aside from. Every fixture, including a tree today's fallen tree took out of its pit.
    pub fn refused_tiles(&self) -> &CellSet {
        &self.refused
    }

    /// The curb tiles the crowd's walkers step round, as a set.
    pub fn tiles_walked_round(&self) -> &CellSet {
        &self.walked_round
    }

    /// Whether a piece of `body` reaches over the foot of a fixture, in px: what a body wider than the tile it was
    /// put on is asked (`FixtureGroundRule`), where `refused_tiles()` answers for the tile. A street tree has no
    /// foot here (`FixtureKinds` has no row for it): its ground is refused by tiles, and a vehicle, which lies over
    /// several, asks for its pit (`has_a_pit_under()`).
    pub fn has_a_foot_under(&self, body: &[StandingPiece]) -> bool {
        body.iter().any(|piece| {
            let shape = piece.ground_shape();
            let area = Rect::at(piece.center(), Vec2::ZERO).grow(shape.reach());
            self.near.near(area).into_iter().any(|index| {
                shape.reaches_over(self.footed[index].foot(), piece.center(), piece.axis())
            })
        })
    }

    /// The fixtures of `kind` whose foot a piece of `body` reaches over, in the order their placer laid them.
    pub fn under(&self, kind: FixtureKind, body: &[StandingPiece]) -> Vec<&Fixture> {
        self.of_kind(kind)
            .into_iter()
            .filter(|fixture| reach_over(body, fixture.foot()))
            .collect()
    }

    /// Whether `ground` lies over a street tree's pit: what a parked vehicle is asked, which is several tiles long
    /// and would stand round the trunk of a tree beside the tile it was put on.
    pub fn has_a_pit_under(&self, ground: Rect) -> bool {
        self.pits_near
            .near(ground)
            .into_iter()
            .any(|index| self.pits[index].intersects(ground))
    }

    /// Whether `ground` lies over a street tree's pit or a fixture's foot: what covers a closed street from house
    /// to house is asked.
    pub fn stand_on(&self, ground: Rect, grid: &TileGrid) -> bool {
        let piece = StandingPiece::new(
            ground.center(),
            &GroundShape::rect(ground.size * 0.5),
            Vec2::RIGHT,
        );
        self.has_a_pit_under(ground) || self.has_a_foot_under(&[piece])
    }

    /// Whether what the day stands or parks may stand on `ground`, the pieces it covers: it comes no nearer to a
    /// foot than `CLEAR_OF_A_FOOT`.
    pub fn may_stand(&self, ground: &[StandingPiece], has_a_body: bool) -> bool {
        for piece in ground {
            let area = Rect::at(piece.center(), Vec2::ZERO)
                .grow(piece.ground_shape().reach() + Self::CLEAR_OF_A_FOOT);
            for index in self.near.near(area) {
                let fixture = &self.footed[index];
                if reach_over(ground, fixture.foot().grow(Self::CLEAR_OF_A_FOOT)) {
                    return false;
                }
                if !has_a_body || fixture.body().is_none() {
                    continue;
                }
                let side = fixture.side().expect("a body stands on a side of a street");
                let keeps_open = !reach_over(ground, side.curb_lane());
                let tiles = if keeps_open { CLEAR_TILES } else { 0 };
                if reach_over(ground, side.cross_section(fixture.foot(), tiles)) {
                    return false;
                }
            }
        }
        true
    }

    /// Whether somebody standing at `place` stands behind a fixture's picture (`Fixture.hides()`).
    pub fn hides(&self, place: Vec2) -> bool {
        self.near
            .near(Rect::at(place, Vec2::ZERO))
            .into_iter()
            .any(|index| self.footed[index].hides().has_point(place))
    }

    /// How far a figure `radius` px round at `place` on a sidewalk steps aside for a fixture's body, in px and
    /// toward the houses: as far as carries it past the foot while it is beside it, rising to that over
    /// `_STEPS_ASIDE_OVER` px along before it and falling again after it. Zero away from a body, and off its
    /// sidewalk. It follows from the place alone, so a figure on a route is as far aside whichever way it comes.
    pub fn step_aside(&self, place: Vec2, radius: f64) -> Vec2 {
        let mut aside = Vec2::ZERO;
        let mut furthest = 0.0;
        for index in self.near.near(Rect::at(place, Vec2::ZERO)) {
            let fixture = &self.footed[index];
            if fixture.body().is_none() {
                continue;
            }
            let side = fixture.side().expect("a body stands on a side of a street");
            if !side.ground().has_point(place) {
                continue;
            }
            let foot = fixture.foot();
            let toward = side.toward_the_road().to_vec2();
            let off = place - foot.center();
            let half = foot.size * 0.5;
            let along = (if side.runs_up() {
                off.y().abs() - half.y()
            } else {
                off.x().abs() - half.x()
            }) - radius;
            let short = toward.dot(half).abs() + radius + toward.dot(off);
            if short <= 0.0 || along >= STEPS_ASIDE_OVER {
                continue;
            }
            let far = short * (1.0 - maxf(along, 0.0) / STEPS_ASIDE_OVER);
            if far > furthest {
                furthest = far;
                aside = -toward * far;
            }
        }
        aside
    }

    /// The keys of the streets at least one fixture of `kind` stands on, as a set, a thing in a junction's box
    /// being on none of them (`Fixture.is_on_a_street()`): for the street trees, what `ClosurePlanner` and
    /// `SealPlanner` read to decide whether a fallen tree may happen on a street at all.
    pub fn streets_with(&self, kind: FixtureKind) -> &StreetSet {
        &self.streets[&kind]
    }

    /// The fixtures of `kind` on the street `street`, the one nearest `to` first: which tree falls when the nearest
    /// pit's fallen tree would stand where it may not (`SealPlanner._seal_along_tile()`).
    pub fn nearest_first(&self, kind: FixtureKind, street: StreetId, to: Vec2) -> Vec<&Fixture> {
        let mut found: Vec<&Fixture> = self
            .of_kind(kind)
            .into_iter()
            .filter(|fixture| fixture.is_on(street))
            .collect();
        sort_custom(&mut found, |a, b| {
            a.place().distance_to(to) < b.place().distance_to(to)
        });
        found
    }

    /// The fixture of `kind` on `street` nearest `to`, or none when that street has none: how a planner picks which
    /// tree fell. Stated as "nearest the thing that felled it" rather than "the first one" so that the gap in the
    /// row is where the picture is, which is the whole of what the player asked for: *"one spot should be empty
    /// (the fallen tree's spot)"*.
    pub fn nearest(&self, kind: FixtureKind, street: StreetId, to: Vec2) -> Option<&Fixture> {
        self.nearest_first(kind, street, to).first().copied()
    }
}

fn reach_over(body: &[StandingPiece], ground: Rect) -> bool {
    body.iter().any(|piece| {
        piece
            .ground_shape()
            .reaches_over(ground, piece.center(), piece.axis())
    })
}

/// The ground of all the answers of a fixture: its foot, what its picture covers, and its cross-sections.
fn ground_asked_of(fixture: &Fixture) -> Rect {
    let hides = fixture.hides();
    let mut ground = if hides.has_area() {
        fixture.foot().merge(hides)
    } else {
        fixture.foot()
    };
    if fixture.body().is_some() {
        let side = fixture.side().expect("a body stands on a side of a street");
        ground = ground.merge(side.cross_section(fixture.foot(), CLEAR_TILES));
    }
    ground
}

impl CityFixtures {
    fn refuse_the_ground_of(&mut self, fixture: &Fixture, grid: &TileGrid) {
        let low = grid.tile_at(fixture.place() - fixture.refused_extent());
        let end = fixture.place() + fixture.refused_extent();
        let mut high = grid.tile_at(end);
        // A body's refused ground ends where a tile starts without taking that tile.
        if fixture.body().is_some() {
            let starts = grid.start_of(high);
            high -= Cell::new(i32::from(starts.x >= end.x), i32::from(starts.y >= end.y));
        }
        for y in low.y..=high.y {
            for x in low.x..=high.x {
                self.refused.insert(Cell::new(x, y));
            }
        }
    }

    fn walk_round(&mut self, fixture: &Fixture, grid: &TileGrid) {
        let side = fixture.side().expect("a body stands on a side of a street");
        let beside = side
            .cross_section(fixture.foot(), 0)
            .intersection(side.curb_lane());
        let low = grid.tile_at(beside.position);
        let high = grid.tile_at(beside.end() - Vec2::ONE * 0.5);
        for y in low.y..=high.y {
            for x in low.x..=high.x {
                let shared = grid.rect_of(CellRect::new(x, y, 1, 1)).intersection(beside);
                let across = if side.runs_up() {
                    shared.size.y()
                } else {
                    shared.size.x()
                };
                if across >= TOUCHES_BY {
                    self.walked_round.insert(Cell::new(x, y));
                }
            }
        }
    }
}

#[cfg(test)]
mod tests;
