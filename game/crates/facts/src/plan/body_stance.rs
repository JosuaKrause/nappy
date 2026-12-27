//! Where a row's body stands: its pieces on the ground, turned the way the street or the place turns them.
//!
//! Replaces `src/events/model/body_stance.gd`.

use std::cell::OnceCell;

use base::Edge;
use base::floats::{ceili, is_equal_approx, is_zero_approx, maxf, minf};
use rows::body_spec::Lie;
use rows::event_def::Pavement;
use rows::{BodyPiece, SidewalkFilling, SidewalkStance, StreetLoop};

use crate::below::*;

/// How far apart the discs that stand for a body's ground are laid, in px. The old `WalkGround.Solid.DISC_PITCH`.
const DISC_PITCH: f64 = 8.0;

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
    round_the_origin: OnceCell<Vec<StandingPiece>>,
    /// What `parked_ground()` answers for a body that stands on its ground, worked out the first time it is asked
    /// for and kept: a stance never changes, and every event's box is asked on every tick.
    parked_ground: OnceCell<Rect>,
    /// How far up the screen its solid body reaches past its footprint (`SidewalkStance.hidden_behind()`).
    hidden_behind: f64,
    /// From its middle to the middle of the row that stands on the road beside it (`row_on_the_road()`), and that
    /// row's ground; none where there is none.
    row_on_the_road: Option<(Vec2, GroundShape)>,
    /// Its sidewalk from the houses to the curb and as far along as the vehicle backed into the house beside it is
    /// wide (`backs_in_over()`), round its middle as the origin; no area for every other body.
    backs_in_over: Rect,
    /// Whether it stands on a street with no road (`WorldMap.street_kind_at()`): false for a stance made with no
    /// map.
    is_paved: bool,
    /// What `sidewalk_place()` answers.
    place: SidewalkFillingPlace,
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
        let lies = row.body().lies();
        let on = tile_grid
            .zip(street_lattice)
            .and_then(|(grid, lattice)| OnASidewalk::at(lattice, grid, center));
        let mut stance = Self {
            row: Rc::clone(row),
            center,
            vertical,
            side_on,
            facing,
            street_spine: match lies {
                Lie::Spread | Lie::Along if vertical => Vec2::DOWN,
                Lie::Spread | Lie::Along => Vec2::RIGHT,
                Lie::AsItFaces | Lie::Across | Lie::ParkedAlong if side_on => Vec2::RIGHT,
                Lie::AsItFaces | Lie::Across | Lie::ParkedAlong => Vec2::DOWN,
            },
            round_the_origin: OnceCell::new(),
            parked_ground: OnceCell::new(),
            hidden_behind: 0.0,
            row_on_the_road: None,
            backs_in_over: Rect::default(),
            is_paved: false,
            place: match &on {
                Some(on) => on.place(),
                None if side_on => SidewalkFillingPlace::Upper,
                None => SidewalkFillingPlace::Left,
            },
        };
        let Some(on) = on else {
            return stance;
        };
        let body = row.body();
        if body.stands_on_its_ground() {
            stance.hidden_behind = on.stance_of(row, center).hidden_behind();
            if !body.row_on_the_road().is_empty() {
                stance.row_on_the_road = Some(on.row_on_the_road(body.row_on_the_road(), center));
            }
        } else if !body.vehicles().is_empty()
            && row.sidewalk_lane() == Pavement::AgainstTheBuilding
            && on.vertical
        {
            stance.backs_in_over = on.across_it(body.vehicles()[0], center);
        }
        stance
    }

    /// How a body of `row` built at `at` and sited facing `facing` stands: its center where the row stands it
    /// (`_stood_at()`), and, read at that point, the way its street runs (`lies_vertically_at()`) and the side a
    /// vehicle standing still shows.
    pub fn of(map: &dyn WorldMap, row: &Rc<EventDef>, at: Vec2, facing: Vec2) -> Self {
        let center = stood_at(map, row, at);
        let offsets = map.corridor_offsets(map.world_to_tile(center));
        let mut stance = Self::new(
            row,
            center,
            Self::lies_vertically_at(map, center),
            shows_its_side(row.body(), offsets, facing),
            facing,
            Some(map.grid()),
            map.lattice(),
        );
        if !row.body().loops_as().is_empty() {
            stance.is_paved = map.street_kind_at(stance.runs_up(), map.world_to_tile(center))
                == StreetKind::Pedestrian;
        }
        stance
    }

    /// How a body of `row` built at `at` stands, as far as the lattice says without a map: the stance `of()` gives
    /// it on a sidewalk beside a road, where every parked vehicle stands. What a plan, holding no map, reads the
    /// ground of its body from (`EventPlan.shut_ground()`, `EventPlan.body_ground()`).
    pub fn by_the_lattice(row: &Rc<EventDef>, at: Vec2, facing: Vec2) -> Self {
        let lattice = row.lattice();
        let grid = lattice.grid();
        let mut center = Self::stands_without_a_map(row, at);
        if row.stands_on_its_band_middle() {
            let offsets = lattice.offsets_at(grid.tile_at(at));
            center = across_its_sidewalk(Some(lattice), offsets, row, at);
        }
        let offsets = lattice.offsets_at(grid.tile_at(center));
        Self::new(
            row,
            center,
            offsets.y >= 0 && offsets.x < 0,
            shows_its_side(row.body(), offsets, facing),
            facing,
            Some(grid),
            Some(lattice),
        )
    }

    /// How a planned body stands once it is built: `of()` of where its plan was placed (`EventPlan.placed_at()`)
    /// and the way it is sited facing (`EventPlan.faces()`), the one stance the walk's ground, the plan builder
    /// (`PlanBuilder.body_stands_at()`) and the route rig ask. `EventInstance.setup()` stands the built body from
    /// the same point.
    pub fn of_plan(map: &dyn WorldMap, plan: &EventPlan) -> Self {
        Self::of(map, plan.row(), plan.placed_at(), plan.faces())
    }

    /// Where a body of `row` built at `at` stands, as far as the lattice says without a map: on the kerb beside its
    /// carriageway lane when the row stands at its kerb (`EventDef.stands_at_its_kerb()`, the open roadblock,
    /// `StreetLattice.curb_beside()`), on the middle of its street when the row stands there
    /// (`EventDef.stands_mid_street()`, the closing roadblock, `StreetLattice.street_middle_beside()`), across its
    /// sidewalk as the row is parked or backs into a building (`EventDef.stands_by_its_lane()`, `SidewalkStance`),
    /// otherwise `at`.
    pub fn stands_without_a_map(row: &Rc<EventDef>, at: Vec2) -> Vec2 {
        if row.stands_mid_street() {
            return row.lattice().street_middle_beside(at);
        }
        if row.stands_at_its_kerb() {
            return in_from_the_curb(row.lattice(), row.lattice().curb_beside(at));
        }
        if row.stands_by_its_lane() {
            let lattice = row.lattice();
            let offsets = lattice.offsets_at(lattice.grid().tile_at(at));
            return across_its_sidewalk(Some(lattice), offsets, row, at);
        }
        at
    }

    /// The row it is the stance of.
    pub fn row(&self) -> &Rc<EventDef> {
        &self.row
    }

    /// Where its center stands: the build point moved across its sidewalk to where the row stands on one
    /// (`SidewalkStance`: a parked vehicle, a body nothing pins to an edge), onto the line of its lane for a body
    /// in the road, to the kerb beside its carriageway lane for a row that stands at its kerb, and the build point
    /// itself for any other.
    pub fn center(&self) -> Vec2 {
        self.center
    }

    /// Whether it lies down the screen rather than across it, as its street runs (`lies_vertically_at()`): never a
    /// per-row field, since two rows on the same street face the same way for the same reason, and a row that had
    /// to say so itself could disagree with the street it was actually placed on.
    pub fn lies_vertically(&self) -> bool {
        self.vertical
    }

    /// Which of the four sidewalks it stands on, for a thing that is drawn for each (`SidewalkFilling`): the upper
    /// one where its middle is on no one street's sidewalk (a junction box, open ground), as that picture faces
    /// her, or the left one where it faces up or down the screen there (the mouth of an alley).
    pub fn sidewalk_place(&self) -> SidewalkFillingPlace {
        self.place
    }

    /// The picture of what fills its sidewalk there, the way it faces; none for every other body.
    pub fn filling_picture(&self) -> Option<SidewalkFillingPicture> {
        let thing = self.row.body().fills_as();
        (!thing.is_empty())
            .then(|| SidewalkFilling::of(thing).at(self.sidewalk_place(), self.facing))
    }

    /// What it is drawn from there, for what shuts its whole street; none for every other body.
    pub fn street_loop(&self) -> Option<StreetLoopId> {
        let thing = self.row.body().loops_as();
        (!thing.is_empty())
            .then(|| StreetLoop::of(thing).on_a_street(self.runs_up(), self.is_paved))
    }

    /// Whether the ground of what stands on it lies along a street running up the screen (`BodySpec.shape_on()`).
    pub fn runs_up(&self) -> bool {
        !self.side_on
    }

    /// The rectangle a parked vehicle, or what fills its sidewalk, keeps her off, the strip hidden behind it
    /// included; no area for any other body.
    pub fn parked_ground(&self) -> Rect {
        *self.parked_ground.get_or_init(|| {
            if self.row.body().stands_on_its_ground() {
                self.pieces().first().map_or_else(Rect::default, box_under)
            } else {
                Rect::default()
            }
        })
    }

    /// The ground a parked vehicle covers, round its own middle in world space, without the strip hidden behind it:
    /// its footprint as seen on its street. No area for any other body.
    pub fn footprint(&self) -> Rect {
        let ground = self.parked_ground();
        if ground.has_area() {
            ground.grow_side(Edge::Top, -self.hidden_behind)
        } else {
            ground
        }
    }

    /// The ground its body covers as it is seen to stand there: its pieces (`pieces()`), a parked vehicle without
    /// the strip hidden behind it, and what stands on the road beside it. What nothing else is put down on
    /// (`EventPlan.shares_ground_with()`).
    pub fn ground_it_covers(&self) -> ShutGround {
        let mut discs = Vec::new();
        let mut rects = Vec::new();
        for piece in self.pieces() {
            if piece.ground_shape().is_rect() {
                rects.push(box_under(&piece));
            } else {
                discs.extend(discs_under(
                    piece.center(),
                    piece.ground_shape(),
                    piece.axis(),
                ));
            }
        }
        if self.row.body().stands_on_its_ground() {
            // The first piece is the vehicle, the second what stands on the road beside it.
            if let Some(first) = rects.first_mut() {
                *first = self.footprint();
            }
        }
        ShutGround::new(&discs, &rects)
    }

    /// The sidewalk a vehicle backed into the house beside it stands across, from the houses to the curb, round its
    /// own middle as the origin; no area for every other body.
    pub fn backs_in_over(&self) -> Rect {
        self.backs_in_over
    }

    /// The box of the row that stands on the road beside it (`BodySpec.row_on_the_road()`), round its own middle as
    /// the origin; no area where there is none.
    pub fn row_on_the_road(&self) -> Rect {
        let Some((to_the_row, shape)) = &self.row_on_the_road else {
            return Rect::default();
        };
        let mut half = shape.rect_half_extents();
        if is_zero_approx(to_the_row.y()) {
            half = Vec2::new(half.y(), half.x());
        }
        Rect::at(*to_the_row - half, half * 2.0)
    }

    /// The direction its spine lies along while it heads along `heading`: the heading for a car that drives
    /// (`EventDef.drives()`; the way it is driving, turned by `EventCarDriving.turn_the_body()`), and its street's
    /// lay for every other row, whatever the heading: a spread-drawn row down the screen on a street laid that way
    /// and across it otherwise, a stationary vehicle along whichever of the street's axes it shows.
    pub fn spine_along(&self, heading: Vec2) -> Vec2 {
        if !self.row.drives() {
            self.street_spine
        } else if heading.is_zero_approx() {
            Vec2::RIGHT
        } else {
            heading.normalized()
        }
    }

    /// Its pieces where they stand, each at its own offset along its street's axis from where its center stands
    /// (`BodySpec.pieces()`, each by its own reading of the picture in use), its spine along `spine_along()` the
    /// way it was sited facing. Nothing for a row with no body or no ground shape. It does not filter a row that
    /// moves or a door's body: each caller asks for the rows it counts.
    pub fn pieces(&self) -> Vec<StandingPiece> {
        if self.row.ground_shape().is_none() || !self.row.has_a_body() {
            return Vec::new();
        }
        self.pieces_at(self.center, self.facing)
    }

    /// Its pieces laid out round `center`, a body that is standing or driving there and heading along `heading`:
    /// the one layout, which a live body's own footprint and its shadow are laid out by round the origin, and a
    /// live body's solid pieces by round where it is now. A new array every time.
    pub fn pieces_at(&self, center: Vec2, heading: Vec2) -> Vec<StandingPiece> {
        self.laid_out(center, self.spine_along(heading))
    }

    /// Its pieces laid out round the origin along its street's spine, made once and kept: what its shadow is drawn
    /// from on every frame for a body that does not drive. A car that drives has its pieces laid out for each
    /// heading (`pieces_at()`).
    pub fn round_the_origin(&self) -> &[StandingPiece] {
        self.round_the_origin
            .get_or_init(|| self.laid_out(Vec2::ZERO, self.street_spine))
    }

    /// The sidewalk lanes it leaves her a strip too narrow to pass on, as the tiles that name them: on the sidewalk
    /// its center stands on, each lane whose line lies in a strip it leaves free narrower than she is
    /// (`SidewalkStance.lanes_she_cannot_pass()`, read where across the sidewalk its center stands), in every row
    /// along the street where its pieces stand on that sidewalk (`pieces()`). `map` is the one it stands on.
    pub fn lanes_beside_it_she_cannot_pass(&self, map: &dyn WorldMap) -> Vec<Cell> {
        let grid = map.grid();
        let Some(on) = map
            .lattice()
            .and_then(|lattice| OnASidewalk::at(lattice, grid, self.center))
        else {
            return Vec::new();
        };
        let lanes = on.stance_of(&self.row, self.center).lanes_she_cannot_pass();
        if lanes.is_empty() {
            return Vec::new();
        }
        let (street, vertical) = (on.street, on.vertical);
        let own = grid.tile_at(self.center);
        let index = street.index_at(i64::from(if vertical { own.x } else { own.y }));
        let mut rows: Vec<i32> = Vec::new();
        for piece in self.pieces() {
            for tile in piece.tiles(grid) {
                let (across, row) = if vertical {
                    (tile.x, tile.y)
                } else {
                    (tile.y, tile.x)
                };
                let offset = street.offset_at(i64::from(across));
                if street.index_at(i64::from(across)) == index
                    && offset >= 0
                    && !street.is_road(offset)
                    && (offset < street.road_start()) == on.is_low()
                    && !rows.contains(&row)
                {
                    rows.push(row);
                }
            }
        }
        let base = street.start_of(index);
        rows.iter()
            .flat_map(|&row| {
                lanes.iter().map(move |lane| {
                    let across = (base + lane) as i32;
                    if vertical {
                        Cell::new(across, row)
                    } else {
                        Cell::new(row, across)
                    }
                })
            })
            .collect()
    }

    /// A spread's rotation is a property of the street it stands on, not a field on the row: a barrier that lies
    /// correctly across a north-south street lies along the kerb — parallel to the traffic, blocking nothing — on
    /// an east-west one, unless the direction it spreads in changes with the street.
    pub fn lies_vertically_at(map: &dyn WorldMap, at: Vec2) -> bool {
        let tile = map.world_to_tile(at);
        let alley = map.alley_at(tile);
        if alley.has_area() {
            return alley.size.x > alley.size.y;
        }
        let offsets = map.corridor_offsets(tile);
        offsets.y >= 0 && offsets.x < 0
    }

    fn laid_out(&self, center: Vec2, spine: Vec2) -> Vec<StandingPiece> {
        let body = self.row.body();
        if body.stands_on_its_ground() {
            let mut ground = body
                .shape_on(self.runs_up())
                .expect("a body that stands on its ground has its shape");
            if self.hidden_behind > 0.0 {
                ground = GroundShape::rect(
                    ground.rect_half_extents() + Vec2::new(0.0, self.hidden_behind * 0.5),
                );
            }
            let middle = center + Vec2::UP * self.hidden_behind * 0.5;
            let mut laid = vec![StandingPiece::new(middle, &ground, spine)];
            if let Some((to_the_row, shape)) = &self.row_on_the_road {
                laid.push(
                    StandingPiece::new(center + *to_the_row, shape, spine).leaves_its_lane_open(),
                );
            }
            return laid;
        }
        if self.backs_in_over.has_area() {
            let ground = GroundShape::rect(self.backs_in_over.size * 0.5);
            let middle = center + self.backs_in_over.center();
            return vec![StandingPiece::new(middle, &ground, Vec2::RIGHT)];
        }
        if body.is_one_of_a_row() {
            let ground = VehicleFootprint::of(body.vehicles()[0]).shape(true);
            return vec![StandingPiece::new(center, &ground, Vec2::DOWN)];
        }
        if self.row.drives_at_its_real_size() {
            return self
                .row
                .ground_shape_along(spine)
                .map(|ground| StandingPiece::new(center, &ground, spine))
                .into_iter()
                .collect();
        }
        body.pieces()
            .iter()
            .chain(body.people_beside())
            .map(|piece| Self::lay_a_piece(piece, center, spine, self.vertical))
            .collect()
    }

    /// One declared piece of a body laid round `center` on a street along `spine`. Asked by name too by a look, which
    /// casts a figure's shadows from what it sees of the event and has no stance.
    pub fn lay_a_piece(
        piece: &BodyPiece,
        center: Vec2,
        spine: Vec2,
        lies_vertically: bool,
    ) -> StandingPiece {
        let runs_up = !lies_vertically;
        let along = if piece.lies_as_its_street() {
            spine
        } else {
            Vec2::RIGHT
        };
        StandingPiece::new(
            center + piece.middle_on(runs_up),
            &piece.shape_on(runs_up),
            along,
        )
    }
}

/// A tile across one street's sidewalk, and the street: what a body beside a road is laid out by. There is none in a
/// junction box, off the streets and on a road.
struct OnASidewalk<'a> {
    street: &'a StreetSection,
    /// Whether the street runs up the screen.
    vertical: bool,
    /// Which tile across the street it is.
    offset: i64,
}

impl<'a> OnASidewalk<'a> {
    fn at(lattice: &'a StreetLattice, grid: &TileGrid, at: Vec2) -> Option<Self> {
        Self::of(lattice, lattice.offsets_at(grid.tile_at(at)))
    }

    fn of(lattice: &'a StreetLattice, offsets: Cell) -> Option<Self> {
        let (vertical, offset) = across_one_street(offsets)?;
        let street = lattice.streets(vertical);
        (!street.is_road(offset)).then_some(Self {
            street,
            vertical,
            offset,
        })
    }

    /// Whether it is the sidewalk before the road, the left or the upper one.
    fn is_low(&self) -> bool {
        self.offset < self.street.road_start()
    }

    fn place(&self) -> SidewalkFillingPlace {
        match (self.vertical, self.is_low()) {
            (true, true) => SidewalkFillingPlace::Left,
            (true, false) => SidewalkFillingPlace::Right,
            (false, true) => SidewalkFillingPlace::Upper,
            (false, false) => SidewalkFillingPlace::Lower,
        }
    }

    /// How far into its street `at` is, in px.
    fn px_into(&self, at: Vec2) -> f64 {
        self.street
            .into_px(if self.vertical { at.x() } else { at.y() })
    }

    fn stance_of(&self, row: &EventDef, center: Vec2) -> SidewalkStance {
        SidewalkStance::standing_at(row, self.street, self.offset, self.px_into(center))
    }

    /// The row of `vehicle` on the road against the curb: from `center` to its middle, and its shape.
    fn row_on_the_road(&self, vehicle: &str, center: Vec2) -> (Vec2, GroundShape) {
        let shape = VehicleFootprint::of(vehicle).shape(self.vertical);
        let deep = shape.rect_half_extents().y();
        let across = if self.is_low() {
            self.street.px_of(self.street.road_start()) + deep
        } else {
            self.street.px_of(self.street.road_end()) + -deep
        } - self.px_into(center);
        let to_the_row = if self.vertical {
            Vec2::new(across, 0.0)
        } else {
            Vec2::new(0.0, across)
        };
        (to_the_row, shape)
    }

    /// The sidewalk from the houses to the curb, as far along as `vehicle` is wide, round `center` as the origin.
    fn across_it(&self, vehicle: &str, center: Vec2) -> Rect {
        let wide = VehicleFootprint::of(vehicle).half_width(false);
        let sidewalk = self.street.sidewalk_px();
        let low =
            self.street.sidewalk_middle_px(self.offset) - sidewalk * 0.5 - self.px_into(center);
        Rect::new(low, -wide, sidewalk, wide * 2.0)
    }
}

/// The street a tile is across, up the screen or not, and which tile across it; none where it is across both (a junction
/// box) or neither.
fn across_one_street(offsets: Cell) -> Option<(bool, i64)> {
    match (offsets.x >= 0, offsets.y >= 0) {
        (true, false) => Some((true, i64::from(offsets.x))),
        (false, true) => Some((false, i64::from(offsets.y))),
        (true, true) | (false, false) => None,
    }
}

/// `at` moved across its sidewalk to where `row` stands on one; `at` itself anywhere else.
fn across_its_sidewalk(
    lattice: Option<&StreetLattice>,
    offsets: Cell,
    row: &EventDef,
    at: Vec2,
) -> Vec2 {
    let Some(on) = lattice.and_then(|lattice| OnASidewalk::of(lattice, offsets)) else {
        return at;
    };
    let middle = SidewalkStance::of(row, on.street, on.offset).middle_px();
    at + across(on.vertical) * (middle - on.px_into(at))
}

/// The way across a street, toward its far side.
fn across(vertical: bool) -> Vec2 {
    if vertical { Vec2::RIGHT } else { Vec2::DOWN }
}

/// The place in from `curb` toward the road that leaves as much of the road beside it as a sidewalk is wide.
fn in_from_the_curb(lattice: &StreetLattice, curb: Vec2) -> Vec2 {
    let offsets = lattice.offsets_at(lattice.grid().tile_at(curb));
    let Some((vertical, _)) = across_one_street(offsets) else {
        return curb;
    };
    let street = lattice.streets(vertical);
    let into = street.into_px(if vertical { curb.x() } else { curb.y() });
    let toward_the_road = if is_equal_approx(into, street.px_of(street.road_start())) {
        across(vertical)
    } else if is_equal_approx(into, street.px_of(street.road_end())) {
        if vertical { Vec2::LEFT } else { Vec2::UP }
    } else {
        Vec2::ZERO
    };
    curb + toward_the_road * 0.5 * (street.road_px() - street.sidewalk_px())
}

fn stood_at(map: &dyn WorldMap, row: &Rc<EventDef>, at: Vec2) -> Vec2 {
    if !row.stands_on_its_band_middle() {
        return BodyStance::stands_without_a_map(row, at);
    }
    let tile = map.world_to_tile(at);
    if map.sidewalk_inward(tile) != Cell::ZERO {
        return across_its_sidewalk(map.lattice(), map.corridor_offsets(tile), row, at);
    }
    match map.lattice() {
        Some(lattice) if map.is_carriageway(tile) => {
            on_its_lane(lattice, map.corridor_offsets(tile), at)
        }
        Some(_) | None => at,
    }
}

/// `at`, in the middle of a tile of the road, moved onto the line of its lane.
fn on_its_lane(lattice: &StreetLattice, offsets: Cell, at: Vec2) -> Vec2 {
    let Some((vertical, offset)) = across_one_street(offsets) else {
        return at;
    };
    let street = lattice.streets(vertical);
    let Some(lane) = street.lane(offset).filter(|lane| lane.is_road()) else {
        return at;
    };
    let into = street.into_px(if vertical { at.x() } else { at.y() });
    if !is_equal_approx(
        into,
        (street.px_of(offset) + street.px_of(offset + 1)) * 0.5,
    ) {
        return at;
    }
    at + across(vertical) * (lane.line() - into)
}

/// Whether a vehicle standing still shows her its side there: along a street running across, or across one running up; by
/// its facing where it is on no one street.
fn shows_its_side(body: &BodySpec, offsets: Cell, facing: Vec2) -> bool {
    match across_one_street(offsets) {
        Some((vertical, _)) => vertical == (body.lies() == Lie::Across),
        None => facing.x().abs() >= facing.y().abs(),
    }
}

/// The rectangle a piece that is one stands on, its longer side along its spine.
fn box_under(piece: &StandingPiece) -> Rect {
    let mut half = piece.ground_shape().rect_half_extents();
    if piece.axis().y().abs() > piece.axis().x().abs() {
        half = Vec2::new(half.y(), half.x());
    }
    Rect::at(piece.center() - half, half * 2.0)
}

/// The ground of a solid body as discs, close enough together that nobody fits between two: a disc is itself, and a
/// capsule and a rectangle are a row of them along their spine or their longer side. The old
/// `WalkGround.Solid.discs()`, which stands here since the ground a plan covers and shuts is read from it.
pub fn discs_under(center: Vec2, shape: &GroundShape, axis: Vec2) -> Vec<Disc> {
    let axis = axis.normalized();
    if shape.is_segment() {
        let along = axis * shape.spine_half_length();
        let count = ceili(shape.spine_half_length() * 2.0 / DISC_PITCH) + 1;
        let pitch = shape.spine_half_length() * 2.0 / (count - 1) as f64;
        let grown = Vec2::new(shape.rounding_radius(), pitch * 0.5).length();
        return (0..count)
            .map(|i| {
                let share = 2.0 * i as f64 / (count - 1) as f64;
                Disc::new(center - along + along * share, grown)
            })
            .collect();
    }
    if shape.is_rect() {
        let half = shape.rect_half_extents();
        let down = if half.x() >= half.y() {
            axis
        } else {
            axis.orthogonal()
        };
        let length = maxf(half.x(), half.y());
        let steps = ceili(length * 2.0 / DISC_PITCH);
        let each = length * 2.0 / steps as f64;
        let radius = Vec2::new(minf(half.x(), half.y()), each * 0.5).length();
        return (0..steps)
            .map(|i| Disc::new(center + down * (each * (i as f64 + 0.5) - length), radius))
            .collect();
    }
    vec![Disc::new(center, shape.rounding_radius())]
}

#[cfg(test)]
mod tests;
