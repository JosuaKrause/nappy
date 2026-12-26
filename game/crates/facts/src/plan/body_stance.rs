//! Where a row's body stands: its pieces on the ground, turned the way the street or the place turns them.
//!
//! Replaces `src/events/model/body_stance.gd`.

use crate::below::*;

/// How a body built at a point stands on its street, derived once from the row, the map, the build point and the
/// way the body was sited facing, and then handed round: where its center stands, whether it lies down the screen,
/// whether a vehicle standing still shows its side, the direction its spine lies along, and its pieces where they
/// stand.
#[derive(Clone, Debug)]
pub struct BodyStance {
    /// The row this stance is of: whether its body drives, how it lies, the pieces it is made of.
    row: Rc<EventDef>,
    /// Where its center stands, the build point moved to where the row stands a body.
    center: Vec2,
    /// Whether it lies down the screen rather than across it, the street's own direction.
    vertical: bool,
    /// Whether a vehicle standing still shows its side rather than its end: the moving van stands along its street
    /// while the burnt car lies across it, and a junction, off-street ground or open ground follows its facing.
    side_on: bool,
    /// The way it was sited facing, which a car that drives lies along and a body on a junction or on ground
    /// outside the lattice takes its side from.
    facing: Vec2,
    /// The direction its spine lies along on its street, for every row but a car that drives.
    street_spine: Vec2,
    /// The pieces it is made of laid round the origin along its street's spine, made the first time they are asked
    /// for and kept: a body that does not drive never turns.
    round_the_origin: Vec<StandingPiece>,
    /// What `parked_ground()` answers for a body that stands on its ground, worked out the first time it is asked
    /// for and kept: a stance never changes, and every event's box is asked on every tick.
    parked_ground: Rect,
    /// How far up the screen its solid body reaches past its footprint (`SidewalkStance.hidden_behind()`).
    hidden_behind: f64,
    /// From its middle to the middle of the row that stands on the road beside it (`row_on_the_road()`), and that
    /// row's ground; none where there is none.
    to_the_row: Vec2,
    row_ground: GroundShape,
    /// Its sidewalk from the houses to the curb and as far along as the vehicle backed into the house beside it is
    /// wide (`backs_in_over()`), round its middle as the origin; no area for every other body.
    backs_in_over: Rect,
    /// Whether it stands on a street with no road (`WorldMap.street_kind_at()`): false for a stance made with no
    /// map.
    is_paved: bool,
}

impl BodyStance {
    /// Not asked for directly: `of()` and `of_plan()` are how a stance is made.
    /// The old default of `tile_grid`: `null`.
    /// The old default of `street_lattice`: `null`.
    pub fn new(
        row: &Rc<EventDef>,
        center: Vec2,
        vertical: bool,
        side_on: bool,
        facing: Vec2,
        tile_grid: Option<&TileGrid>,
        street_lattice: Option<&StreetLattice>,
    ) -> Self {
        todo!()
    }

    /// How a body of `row` built at `at` and sited facing `facing` stands: its center where the row stands it
    /// (`_stood_at()`), and, read at that point, the way its street runs (`lies_vertically_at()`) and the side a
    /// vehicle standing still shows.
    pub fn of(map: &dyn WorldMap, row: &Rc<EventDef>, at: Vec2, facing: Vec2) -> Self {
        todo!()
    }

    /// How a body of `row` built at `at` stands, as far as the lattice says without a map: the stance `of()` gives
    /// it on a sidewalk beside a road, where every parked vehicle stands. What a plan, holding no map, reads the
    /// ground of its body from (`EventPlan.shut_ground()`, `EventPlan.body_ground()`).
    pub fn by_the_lattice(row: &Rc<EventDef>, at: Vec2, facing: Vec2) -> Self {
        todo!()
    }

    /// How a planned body stands once it is built: `of()` of where its plan was placed (`EventPlan.placed_at()`)
    /// and the way it is sited facing (`EventPlan.faces()`), the one stance the walk's ground, the plan builder
    /// (`PlanBuilder.body_stands_at()`) and the route rig ask. `EventInstance.setup()` stands the built body from
    /// the same point.
    pub fn of_plan(map: &dyn WorldMap, plan: &EventPlan) -> Self {
        todo!()
    }

    /// Where a body of `row` built at `at` stands, as far as the lattice says without a map: on the kerb beside its
    /// carriageway lane when the row stands at its kerb (`EventDef.stands_at_its_kerb()`, the open roadblock,
    /// `StreetLattice.curb_beside()`), on the middle of its street when the row stands there
    /// (`EventDef.stands_mid_street()`, the closing roadblock, `StreetLattice.street_middle_beside()`), across its
    /// sidewalk as the row is parked or backs into a building (`EventDef.stands_by_its_lane()`, `SidewalkStance`),
    /// otherwise `at`.
    pub fn stands_without_a_map(row: &Rc<EventDef>, at: Vec2) -> Vec2 {
        todo!()
    }

    /// The row it is the stance of.
    pub fn row(&self) -> &Rc<EventDef> {
        todo!()
    }

    /// Where its center stands: the build point moved across its sidewalk to where the row stands on one
    /// (`SidewalkStance`: a parked vehicle, a body nothing pins to an edge), onto the line of its lane for a body
    /// in the road, to the kerb beside its carriageway lane for a row that stands at its kerb, and the build point
    /// itself for any other.
    pub fn center(&self) -> Vec2 {
        todo!()
    }

    /// Whether it lies down the screen rather than across it, as its street runs (`lies_vertically_at()`): never a
    /// per-row field, since two rows on the same street face the same way for the same reason, and a row that had
    /// to say so itself could disagree with the street it was actually placed on.
    pub fn lies_vertically(&self) -> bool {
        todo!()
    }

    /// Which of the four sidewalks it stands on, for a thing that is drawn for each (`SidewalkFilling`): the upper
    /// one where its middle is on no one street's sidewalk (a junction box, open ground), as that picture faces
    /// her, or the left one where it faces up or down the screen there (the mouth of an alley).
    pub fn sidewalk_place(&self) -> SidewalkFillingPlace {
        todo!()
    }

    /// The picture of what fills its sidewalk there, the way it faces; none for every other body.
    pub fn filling_picture(&self) -> Option<SidewalkFillingPicture> {
        todo!()
    }

    /// What it is drawn from there, for what shuts its whole street; none for every other body.
    pub fn street_loop(&self) -> Option<StreetLoopId> {
        todo!()
    }

    /// Whether the ground of what stands on it lies along a street running up the screen (`BodySpec.shape_on()`).
    pub fn runs_up(&self) -> bool {
        todo!()
    }

    /// The rectangle a parked vehicle, or what fills its sidewalk, keeps her off, the strip hidden behind it
    /// included; no area for any other body.
    pub fn parked_ground(&self) -> Rect {
        todo!()
    }

    /// The ground a parked vehicle covers, round its own middle in world space, without the strip hidden behind it:
    /// its footprint as seen on its street. No area for any other body.
    pub fn footprint(&self) -> Rect {
        todo!()
    }

    /// The ground its body covers as it is seen to stand there: its pieces (`pieces()`), a parked vehicle without
    /// the strip hidden behind it, and what stands on the road beside it. What nothing else is put down on
    /// (`EventPlan.shares_ground_with()`).
    pub fn ground_it_covers(&self) -> ShutGround {
        todo!()
    }

    /// The sidewalk a vehicle backed into the house beside it stands across, from the houses to the curb, round its
    /// own middle as the origin; no area for every other body.
    pub fn backs_in_over(&self) -> Rect {
        todo!()
    }

    /// The box of the row that stands on the road beside it (`BodySpec.row_on_the_road()`), round its own middle as
    /// the origin; no area where there is none.
    pub fn row_on_the_road(&self) -> Rect {
        todo!()
    }

    /// The direction its spine lies along while it heads along `heading`: the heading for a car that drives
    /// (`EventDef.drives()`; the way it is driving, turned by `EventCarDriving.turn_the_body()`), and its street's
    /// lay for every other row, whatever the heading: a spread-drawn row down the screen on a street laid that way
    /// and across it otherwise, a stationary vehicle along whichever of the street's axes it shows.
    pub fn spine_along(&self, heading: Vec2) -> Vec2 {
        todo!()
    }

    /// Its pieces where they stand, each at its own offset along its street's axis from where its center stands
    /// (`BodySpec.pieces()`, each by its own reading of the picture in use), its spine along `spine_along()` the
    /// way it was sited facing. Nothing for a row with no body or no ground shape. It does not filter a row that
    /// moves or a door's body: each caller asks for the rows it counts.
    pub fn pieces(&self) -> Vec<StandingPiece> {
        todo!()
    }

    /// Its pieces laid out round `center`, a body that is standing or driving there and heading along `heading`:
    /// the one layout, which a live body's own footprint and its shadow are laid out by round the origin, and a
    /// live body's solid pieces by round where it is now. A new array every time.
    pub fn pieces_at(&self, center: Vec2, heading: Vec2) -> Vec<StandingPiece> {
        todo!()
    }

    /// Its pieces laid out round the origin along its street's spine, made once and kept: what its shadow is drawn
    /// from on every frame for a body that does not drive. Read only: the array is the one the stance keeps, so a
    /// caller that changed it would change every later answer. A car that drives has its pieces laid out for each
    /// heading (`pieces_at()`).
    pub fn round_the_origin(&self) -> Vec<StandingPiece> {
        todo!()
    }

    /// The sidewalk lanes it leaves her a strip too narrow to pass on, as the tiles that name them: on the sidewalk
    /// its center stands on, each lane whose line lies in a strip it leaves free narrower than she is
    /// (`SidewalkStance.lanes_she_cannot_pass()`, read where across the sidewalk its center stands), in every row
    /// along the street where its pieces stand on that sidewalk (`pieces()`).
    pub fn lanes_beside_it_she_cannot_pass(&self) -> Vec<Cell> {
        todo!()
    }

    /// A spread's rotation is a property of the street it stands on, not a field on the row: a barrier that lies
    /// correctly across a north-south street lies along the kerb — parallel to the traffic, blocking nothing — on
    /// an east-west one, unless the direction it spreads in changes with the street.
    pub fn lies_vertically_at(map: &dyn WorldMap, at: Vec2) -> bool {
        todo!()
    }
}
