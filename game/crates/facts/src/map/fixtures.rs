//! What is built into the sidewalks for the whole run: street trees, the lamps of the crossings, posts.
//!
//! Replaces `src/city/city_fixtures.gd`.

use crate::below::*;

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
    /// The fixtures `standing`, on the tiles of `grid`.
    pub fn new(standing: &[Fixture], grid: &TileGrid) -> Self {
        todo!()
    }

    /// The fixtures of a map nothing stands on.
    pub fn none() -> Self {
        todo!()
    }

    /// Every fixture of `kind`, in the order its placer laid them.
    pub fn of_kind(&self, kind: FixtureKind) -> Vec<&Fixture> {
        todo!()
    }

    /// Every tile a fixture stands on or keeps the day off (`Fixture.refused_extent()`), as a set: the ground
    /// `RowGround` refuses a candidate row, the same way it refuses a closed street, and the ground `SealPlanner`
    /// steps its own bodies aside from. Every fixture, including a tree today's fallen tree took out of its pit.
    pub fn refused_tiles(&self) -> &CellSet {
        todo!()
    }

    /// Whether a piece of `body` reaches over the foot of a fixture, in px: what a body wider than the tile it was
    /// put on is asked (`FixtureGroundRule`), where `refused_tiles()` answers for the tile. A street tree has no
    /// foot here (`FixtureKinds` has no row for it): its ground is refused by tiles, and a vehicle, which lies over
    /// several, asks for its pit (`has_a_pit_under()`).
    pub fn has_a_foot_under(&self, body: &[StandingPiece]) -> bool {
        todo!()
    }

    /// The fixtures of `kind` whose foot a piece of `body` reaches over, in the order their placer laid them.
    pub fn under(&self, kind: FixtureKind, body: &[StandingPiece]) -> Vec<&Fixture> {
        todo!()
    }

    /// Whether `ground` lies over a street tree's pit: what a parked vehicle is asked, which is several tiles long
    /// and would stand round the trunk of a tree beside the tile it was put on.
    pub fn has_a_pit_under(&self, ground: Rect) -> bool {
        todo!()
    }

    /// Whether `ground` lies over a street tree's pit or a fixture's foot: what covers a closed street from house
    /// to house is asked.
    pub fn stand_on(&self, ground: Rect, grid: &TileGrid) -> bool {
        todo!()
    }

    /// Whether what the day stands or parks may stand on `ground`, the pieces it covers: it comes no nearer to a
    /// foot than `CLEAR_OF_A_FOOT`.
    pub fn may_stand(&self, ground: &[StandingPiece], has_a_body: bool) -> bool {
        todo!()
    }

    /// Whether somebody standing at `place` stands behind a fixture's picture (`Fixture.hides()`).
    pub fn hides(&self, place: Vec2) -> bool {
        todo!()
    }

    /// How far a figure `radius` px round at `place` on a sidewalk steps aside for a fixture's body, in px and
    /// toward the houses: as far as carries it past the foot while it is beside it, rising to that over
    /// `_STEPS_ASIDE_OVER` px along before it and falling again after it. Zero away from a body, and off its
    /// sidewalk. It follows from the place alone, so a figure on a route is as far aside whichever way it comes.
    pub fn step_aside(&self, place: Vec2, radius: f64) -> Vec2 {
        todo!()
    }

    /// The keys of the streets at least one fixture of `kind` stands on, as a set, a thing in a junction's box
    /// being on none of them (`Fixture.is_on_a_street()`): for the street trees, what `ClosurePlanner` and
    /// `SealPlanner` read to decide whether a fallen tree may happen on a street at all.
    pub fn streets_with(&self, kind: FixtureKind) -> &StreetSet {
        todo!()
    }

    /// The fixtures of `kind` on the street `street`, the one nearest `to` first: which tree falls when the nearest
    /// pit's fallen tree would stand where it may not (`SealPlanner._seal_along_tile()`).
    pub fn nearest_first(&self, kind: FixtureKind, street: StreetId, to: Vec2) -> Vec<&Fixture> {
        todo!()
    }

    /// The fixture of `kind` on `street` nearest `to`, or none when that street has none: how a planner picks which
    /// tree fell. Stated as "nearest the thing that felled it" rather than "the first one" so that the gap in the
    /// row is where the picture is, which is the whole of what the player asked for: *"one spot should be empty
    /// (the fallen tree's spot)"*.
    pub fn nearest(&self, kind: FixtureKind, street: StreetId, to: Vec2) -> Option<&Fixture> {
        todo!()
    }
}
