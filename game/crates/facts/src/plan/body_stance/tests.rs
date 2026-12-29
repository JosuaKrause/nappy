//! How a body stands on its street, on rows of the catalogue and maps that answer what a test sets: no city is
//! generated, and the street a body lies along is the one the test says. The old `tests/test_body_stance.gd`, and the
//! cases of `tests/test_events_catalogue.gd` that need a body stood: the roadblocks and what spans a street.

use super::*;
use rows::body_spec::BodySpec;

/// A map with no ground of its own that answers which street each tile is across.
struct Streets {
    open: OpenGround,
    answers: Answers,
}

enum Answers {
    /// The same answer for every tile, and no lattice: a street the test says, wherever it is asked.
    Every(Cell),
    /// Every tile of the lattice's columns, where the street runs up the screen, or of its rows: sidewalk, road and
    /// sidewalk as that street is laid, with the lattice and its tiles.
    OneWay(Rc<StreetLattice>, bool),
    /// Both, as a city's lattice answers, with tiles of one size and no lattice.
    Both(Rc<StreetLattice>),
}

fn a_map(answers: Answers) -> Streets {
    Streets {
        open: OpenGround::new(GroundRule::shipped()),
        answers,
    }
}

fn north_south() -> Streets {
    a_map(Answers::Every(Cell::new(0, -1)))
}

fn east_west() -> Streets {
    a_map(Answers::Every(Cell::new(-1, 0)))
}

fn one_way(lattice: &Rc<StreetLattice>, vertical: bool) -> Streets {
    a_map(Answers::OneWay(Rc::clone(lattice), vertical))
}

fn open_ground() -> OpenGround {
    OpenGround::new(GroundRule::shipped())
}

impl WorldMap for Streets {
    fn blocked(&self) -> &BlockedLayer {
        self.open.blocked()
    }

    fn fixtures(&self) -> &CityFixtures {
        self.open.fixtures()
    }

    fn grid(&self) -> &TileGrid {
        match &self.answers {
            Answers::OneWay(lattice, _) => lattice.grid(),
            Answers::Every(_) | Answers::Both(_) => self.open.grid(),
        }
    }

    fn ground_rule(&self) -> &GroundRule {
        self.open.ground_rule()
    }

    fn size_in_tiles(&self) -> Cell {
        Cell::ZERO
    }

    fn is_walkable(&self, _: Cell) -> bool {
        true
    }

    fn walk_tiles(&self) -> &[u8] {
        &[]
    }

    fn walkable_lut(&self) -> &[u8] {
        &[1]
    }

    fn ground_lets(&self, _: Cell, _: i64) -> bool {
        true
    }

    fn is_open_to_sight(&self, _: i64, _: i64) -> bool {
        true
    }

    fn lattice(&self) -> Option<&StreetLattice> {
        match &self.answers {
            Answers::OneWay(lattice, _) => Some(lattice),
            Answers::Every(_) | Answers::Both(_) => None,
        }
    }

    fn corridor_offsets(&self, tile: Cell) -> Cell {
        let of = |street: &StreetSection, coordinate: i32| {
            street.offset_at(i64::from(coordinate)) as i32
        };
        match &self.answers {
            Answers::Every(answer) => *answer,
            Answers::OneWay(lattice, true) => Cell::new(of(lattice.up(), tile.x), -1),
            Answers::OneWay(lattice, false) => Cell::new(-1, of(lattice.across(), tile.y)),
            Answers::Both(lattice) => {
                Cell::new(of(lattice.up(), tile.x), of(lattice.across(), tile.y))
            }
        }
    }

    fn sidewalk_inward(&self, tile: Cell) -> Cell {
        let Answers::OneWay(lattice, vertical) = &self.answers else {
            return Cell::ZERO;
        };
        let offsets = self.corridor_offsets(tile);
        let offset = i64::from(offsets.x.max(offsets.y));
        let step = if *vertical { Cell::RIGHT } else { Cell::DOWN };
        let street = lattice.streets(*vertical);
        if offset < street.road_start() {
            Cell::ZERO - step
        } else if offset >= street.road_end() {
            step
        } else {
            Cell::ZERO
        }
    }

    fn is_carriageway(&self, tile: Cell) -> bool {
        let Answers::OneWay(lattice, vertical) = &self.answers else {
            return false;
        };
        let offsets = self.corridor_offsets(tile);
        let offset = i64::from(offsets.x.max(offsets.y));
        offset >= 0 && lattice.streets(*vertical).is_road(offset)
    }
}

/// A lattice of blocks of `block` tiles and tiles of 32 px but where a street's px say otherwise: sidewalks of
/// `sidewalk` tiles, the roads of the streets across and up the screen in tiles, then in px the sidewalk and the road
/// of a street across and of one up.
fn a_lattice(
    block: i32,
    sidewalk: i64,
    roads: (i64, i64),
    px_across: (i64, i64),
    px_up: (i64, i64),
) -> Rc<StreetLattice> {
    let game = CitySizes::of_the_game();
    let rows = game
        .house_rows()
        .min((i64::from(block) - tuning::ALLEY_WIDTH_TILES) / 4 * 2);
    let street = |road: i64, px: (i64, i64)| base::StreetSizes::new(px.0, px.1, sidewalk, road);
    Rc::new(StreetLattice::new(
        &CitySizes::new(
            Cell::new(block, block),
            Cell::new(32, 32),
            &street(roads.1, px_up),
            &street(roads.0, px_across),
            rows,
            game.archways(),
            game.roof_reach(),
        ),
        None,
    ))
}

/// A lattice of tiles of 32 px.
fn of_tiles(block: i32, sidewalk: i64, road_across: i64, road_up: i64) -> Rc<StreetLattice> {
    let side = sidewalk * 32;
    a_lattice(
        block,
        sidewalk,
        (road_across, road_up),
        (side, road_across * 32),
        (side, road_up * 32),
    )
}

fn the_lattice() -> Rc<StreetLattice> {
    Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None))
}

fn seven_up_six_across() -> Rc<StreetLattice> {
    of_tiles(8, 2, 2, 3)
}

fn nine_up_eight_across() -> Rc<StreetLattice> {
    of_tiles(8, 2, 4, 5)
}

/// Square tiles: a sidewalk and a road of two tiles are 64 px each.
fn square_tiles() -> Rc<StreetLattice> {
    of_tiles(8, 2, 2, 2)
}

/// The widths the player chose: a street up the screen has sidewalks of 80 px and a road of 128, one across it 72 and
/// 96.
fn the_players_streets() -> Rc<StreetLattice> {
    a_lattice(10, 2, (2, 3), (72, 96), (80, 128))
}

fn spanning_lattices() -> [Rc<StreetLattice>; 4] {
    [
        the_lattice(),
        seven_up_six_across(),
        nine_up_eight_across(),
        the_players_streets(),
    ]
}

fn rows_on(lattice: &Rc<StreetLattice>) -> EventCatalogue {
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), lattice)
}

fn row(id: &str) -> Rc<EventDef> {
    rows_on(&the_lattice()).by_id(id).expect("a row")
}

/// Every row of `catalogue` that some day has, once each.
fn every_row_of(catalogue: &EventCatalogue) -> Vec<Rc<EventDef>> {
    let mut found: Vec<Rc<EventDef>> = Vec::new();
    for day in 0..=tuning::RUN_LENGTH_DAYS {
        for row in catalogue.available_on(day, 0) {
            if !found.iter().any(|have| Rc::ptr_eq(have, &row)) {
                found.push(row);
            }
        }
    }
    found
}

fn every_row() -> Vec<Rc<EventDef>> {
    every_row_of(&rows_on(&the_lattice()))
}

/// The rows that stand on their band's middle, of which the catalogue has some.
fn rows_on_the_band_middle(catalogue: &EventCatalogue) -> Vec<Rc<EventDef>> {
    let rows: Vec<_> = every_row_of(catalogue)
        .into_iter()
        .filter(|row| row.stands_on_its_band_middle())
        .collect();
    assert!(!rows.is_empty());
    rows
}

const AT: Vec2 = Vec2::new(336.0, 336.0);

fn stance(map: &dyn WorldMap, row: &Rc<EventDef>, at: Vec2) -> BodyStance {
    BodyStance::of(map, row, at, Vec2::RIGHT)
}

/// Whether a vehicle standing still shows its side: its spine lies across the screen.
fn shows_its_side(stance: &BodyStance) -> bool {
    stance.spine_along(Vec2::RIGHT).x().abs() > 0.5
}

/// Where the tile counted in tiles and their fractions lies on the game's grid.
fn px_at(tile_x: f64, tile_y: f64) -> Vec2 {
    let lattice = the_lattice();
    let grid = lattice.grid();
    let whole = Cell::new(tile_x.floor() as i32, tile_y.floor() as i32);
    let size = grid.size_of(whole);
    grid.start_of(whole)
        + Vec2::new(
            (tile_x - f64::from(whole.x)) * size.x(),
            (tile_y - f64::from(whole.y)) * size.y(),
        )
}

/// A point in the first lane of the road of the game's street running up the screen.
fn a_road_lane() -> Vec2 {
    px_at(2.5, 10.5)
}

/// Where a row that stands at its kerb stands, put in that lane: the curb is 80 px into the street, and half of what
/// the road (128 px) is wider than the sidewalk (80 px) is 24 px further.
fn in_from_the_kerb() -> Vec2 {
    Vec2::new(104.0, a_road_lane().y())
}

#[test]
fn the_crash_lies_as_each_street_is_seen() {
    let crash = row("car_accident");
    let body = crash.body();
    let parts: Vec<_> = body.pieces().iter().chain(body.people_beside()).collect();
    assert_eq!(body.pieces().len(), 2);
    assert!(parts.len() > 2);
    for (map, runs_up) in [(north_south(), true), (east_west(), false)] {
        let stance = stance(&map, &crash, AT);
        let pieces = stance.pieces();
        assert_eq!(pieces.len(), parts.len());
        for (piece, part) in pieces.iter().zip(&parts) {
            assert_eq!(piece.center(), stance.center() + part.middle_on(runs_up));
            assert_eq!(*piece.ground_shape(), part.shape_on(runs_up));
            assert_eq!(piece.axis(), Vec2::RIGHT);
        }
    }
}

#[test]
fn whoever_stands_by_the_crash_takes_the_tile_under_his_feet() {
    let crash = row("car_accident");
    let cars = crash.body().pieces().len();
    for map in [north_south(), east_west()] {
        for piece in stance(&map, &crash, AT).pieces().iter().skip(cars) {
            let own = map.world_to_tile(piece.center());
            assert!(piece.tiles(map.grid()).contains(&own));
        }
    }
}

#[test]
fn the_crashs_cars_take_tiles_of_the_road_and_somebody_one_of_each_sidewalk() {
    let map = north_south();
    let crash = row("car_accident");
    let stance = stance(&map, &crash, AT);
    let half_road = the_lattice().up().road_px() * 0.5;
    let mut beside_the_road = 0;
    for (n, piece) in stance.pieces().iter().enumerate() {
        let tiles = piece.tiles(map.grid());
        assert!(!tiles.is_empty());
        for tile in tiles {
            let out = (map.tile_to_world(tile).x() - stance.center().x()).abs();
            assert!(
                out <= half_road || n >= crash.body().pieces().len(),
                "{tile:?}"
            );
            beside_the_road += usize::from(out > half_road);
        }
    }
    assert_eq!(beside_the_road, 2);
}

#[test]
fn a_row_that_spans_the_street_stands_on_the_kerb_beside_its_lane() {
    let pieces = stance(&open_ground(), &row("roadblock"), a_road_lane()).pieces();
    assert_eq!(pieces.len(), 1);
    assert_eq!(pieces[0].center(), in_from_the_kerb());
}

#[test]
fn a_row_with_a_shape_and_no_body_has_no_pieces() {
    let mut draft = EventDraft::new("", &the_lattice());
    draft.body = BodySpec::footprint(GroundShape::point(10.0));
    let row = draft.build();
    assert!(!row.has_a_body());
    assert!(stance(&open_ground(), &row, AT).pieces().is_empty());
}

/// The tile `lane` tiles across the first street that runs up the screen where `vertical`, or across it, at a block's
/// middle along it.
fn a_lane_tile(lattice: &StreetLattice, vertical: bool, lane: i64) -> Cell {
    let first = lattice.streets(vertical).start_of(1);
    let along = lattice.streets(!vertical).block_middle(1) as i32;
    let over = (first + lane) as i32;
    if vertical {
        Cell::new(over, along)
    } else {
        Cell::new(along, over)
    }
}

#[test]
fn a_stood_point_is_stood_where_it_is() {
    let lattice = the_lattice();
    let catalogue = rows_on(&lattice);
    let mut rows = rows_on_the_band_middle(&catalogue);
    rows.extend(
        every_row_of(&catalogue)
            .into_iter()
            .filter(|row| row.sidewalk_lane() == Pavement::Parked),
    );
    for vertical in [false, true] {
        let map = one_way(&lattice, vertical);
        let over = if vertical { Vec2::RIGHT } else { Vec2::DOWN };
        for lane in 0..lattice.streets(vertical).width() {
            let tile = a_lane_tile(&lattice, vertical, lane);
            for from_the_middle in [0.0, 5.0, -9.0] {
                let built = map.tile_to_world(tile) + over * from_the_middle;
                for row in &rows {
                    let once = stance(&map, row, built).center();
                    let twice = stance(&map, row, once).center();
                    assert!(twice.is_equal_approx(once), "{} at {built:?}", row.id());
                    // The guard that the sweep asks points that move: from a sidewalk lane's middle they do.
                    if from_the_middle == 0.0 && map.sidewalk_inward(tile) != Cell::ZERO {
                        assert!(!once.is_equal_approx(built), "{} at {built:?}", row.id());
                    }
                }
            }
        }
    }
    let kerb = stance(&open_ground(), &row("roadblock"), in_from_the_kerb()).center();
    assert_eq!(kerb, in_from_the_kerb());
}

#[test]
fn a_stance_made_from_a_stood_point_lays_out_the_pieces_its_build_point_does() {
    let lattice = the_lattice();
    let rows = rows_on_the_band_middle(&rows_on(&lattice));
    for vertical in [false, true] {
        let map = one_way(&lattice, vertical);
        for lane in 0..lattice.streets(vertical).width() {
            let built = map.tile_to_world(a_lane_tile(&lattice, vertical, lane));
            for row in &rows {
                let from_build = stance(&map, row, built);
                let from_stood = stance(&map, row, from_build.center());
                let (a, b) = (from_build.pieces(), from_stood.pieces());
                assert_eq!(a.len(), b.len(), "{}", row.id());
                for (a, b) in a.iter().zip(&b) {
                    assert!(a.center().is_equal_approx(b.center()), "{}", row.id());
                }
            }
        }
    }
}

#[test]
fn a_planned_body_stands_as_one_built_at_the_plans_point_and_facing() {
    let lattice = the_lattice();
    let map = one_way(&lattice, false);
    let at = map.tile_to_world(a_lane_tile(&lattice, false, 0));
    for id in ["market_stall", "roadblock", "car_accident"] {
        let plan = EventPlan::new(&row(id), at, &[]);
        let of_plan = BodyStance::of_plan(&map, &plan);
        let of_row = stance(&map, &row(id), at);
        assert_eq!(of_plan.center(), of_row.center(), "{id}");
        assert_eq!(of_plan.lies_vertically(), of_row.lies_vertically(), "{id}");
        assert_eq!(shows_its_side(&of_plan), shows_its_side(&of_row), "{id}");
    }
    // Off the streets a vehicle's side follows the facing its plan was given.
    let mut van = EventPlan::new(&row("moving_van"), AT, &[]);
    van.face(Vec2::DOWN);
    assert!(!shows_its_side(&BodyStance::of_plan(&open_ground(), &van)));
}

#[test]
fn a_stance_lays_the_same_pieces_out_round_any_point() {
    let elsewhere = Vec2::new(120.0, -40.0);
    for map in [north_south(), east_west()] {
        for id in ["car_accident", "market_stall", "moving_van"] {
            let stance = stance(&map, &row(id), AT);
            let own = stance.pieces();
            let round = stance.pieces_at(Vec2::ZERO, Vec2::RIGHT);
            let moved = stance.pieces_at(elsewhere, Vec2::RIGHT);
            let kept = stance.round_the_origin();
            assert!(!own.is_empty(), "{id}");
            assert_eq!(
                [round.len(), moved.len(), kept.len()],
                [own.len(); 3],
                "{id}"
            );
            for (((own, round), moved), kept) in own.iter().zip(&round).zip(&moved).zip(kept) {
                let shift = round.center();
                assert!(
                    own.center().is_equal_approx(stance.center() + shift),
                    "{id}"
                );
                assert!(moved.center().is_equal_approx(elsewhere + shift), "{id}");
                assert!(kept.center().is_equal_approx(shift), "{id}");
                assert_eq!(own.axis(), round.axis(), "{id}");
                assert_eq!(own.axis(), moved.axis(), "{id}");
                assert_eq!(own.axis(), kept.axis(), "{id}");
            }
        }
    }
}

#[test]
fn only_a_car_that_drives_lies_along_its_heading() {
    let map = north_south();
    let (mut drivers, mut others) = (0, 0);
    for row in every_row()
        .iter()
        .filter(|row| row.ground_shape().is_some())
    {
        let stance = stance(&map, row, AT);
        let up = stance.spine_along(Vec2::UP);
        let down = stance.spine_along(Vec2::DOWN);
        if row.drives() {
            drivers += 1;
            assert_eq!(up, Vec2::UP, "{}", row.id());
            assert_eq!(down, Vec2::DOWN, "{}", row.id());
            assert_eq!(stance.spine_along(Vec2::ZERO), Vec2::RIGHT, "{}", row.id());
        } else {
            others += 1;
            assert_eq!(up, down, "{}", row.id());
        }
    }
    assert!(
        drivers > 0 && others > 0,
        "{drivers} drive, {others} do not"
    );
}

#[test]
fn on_a_sidewalk_an_unpinned_body_is_centred_a_parked_one_moved_across_and_the_rest_left() {
    let lattice = the_lattice();
    let map = one_way(&lattice, false);
    let tile = a_lane_tile(&lattice, false, 0);
    assert_ne!(map.sidewalk_inward(tile), Cell::ZERO);
    let at = map.tile_to_world(tile);
    let mut centred = 0;
    for row in every_row() {
        let is_centred = row.stands_on_its_band_middle();
        let is_parked = row.sidewalk_lane() == Pavement::Parked;
        centred += usize::from(is_centred);
        let moved = stance(&map, &row, at).center() != at;
        assert_eq!(moved, is_centred || is_parked, "{}", row.id());
    }
    assert!(centred > 0);
}

#[test]
fn in_the_road_a_spanning_row_goes_to_its_kerb_a_closing_one_to_the_middle_and_the_rest_stay() {
    let lane = a_road_lane();
    // The street is 80 + 128 + 80 px wide.
    let middle = Vec2::new(144.0, lane.y());
    let (mut at_the_kerb, mut in_the_middle) = (0, 0);
    for row in every_row() {
        let stands = stance(&open_ground(), &row, lane).center();
        let expected = if row.stands_at_its_kerb() {
            at_the_kerb += 1;
            in_from_the_kerb()
        } else if row.stands_mid_street() {
            in_the_middle += 1;
            middle
        } else {
            lane
        };
        assert_eq!(stands, expected, "{}", row.id());
    }
    assert!(at_the_kerb > 0 && in_the_middle > 0);
}

#[test]
fn a_body_pinned_to_the_curb_is_left_there_and_an_unpinned_one_is_centred() {
    let lattice = the_lattice();
    let map = one_way(&lattice, true);
    // The tile of the low sidewalk whose neighbor is the road.
    let kerb_tile = Cell::new(1, (lattice.across().width() + 3) as i32);
    let at = map.tile_to_world(kerb_tile);
    assert_eq!(stance(&map, &row("food_cart"), at).center(), at);
    // The middle of the sidewalk's 80 px.
    let centred = stance(&map, &row("construction"), at).center();
    assert!(
        centred.is_equal_approx(Vec2::new(40.0, at.y())),
        "{centred:?}"
    );
}

/// The place across the street and the place a tile of it lies, for a street leaving the junction `(1, 1)`: east
/// where `across`, south where not.
struct Street {
    map: Streets,
    first: Cell,
    start: Vec2,
    across: bool,
}

impl Street {
    fn of(lattice: &Rc<StreetLattice>, across: bool) -> Self {
        let rect = lattice.street_rect(Cell::new(1, 1), across);
        Self {
            map: one_way(lattice, !across),
            first: rect.position,
            start: lattice.grid().rect_of(rect).position,
            across,
        }
    }

    /// The tile `offset` tiles across it and three along it.
    fn tile(&self, offset: i64) -> Cell {
        let offset = offset as i32;
        self.first
            + if self.across {
                Cell::new(3, offset)
            } else {
                Cell::new(offset, 3)
            }
    }

    /// How far from its low edge `at` lies.
    fn px_across(&self, at: Vec2) -> f64 {
        if self.across {
            at.y() - self.start.y()
        } else {
            at.x() - self.start.x()
        }
    }
}

/// The curb lane's offset on the low sidewalk, or the high one.
fn curb_lane(lattice: &StreetLattice, across: bool, high: bool) -> i64 {
    lattice.streets(!across).curb_lanes()[usize::from(high)]
}

#[test]
fn a_parked_vehicle_stands_across_its_sidewalk() {
    // By hand, in px from the street's low edge: the low and the high sidewalk of a street up, the middle, and of
    // one across, the line the vehicle's front side stands on.
    let square = [32.0, 160.0, 57.5, 179.5];
    let players = [40.0, 248.0, 65.5, 227.5];
    let by_hand = [
        (square_tiles(), "delivery_van", square),
        (square_tiles(), "ice_cream_van", square),
        (square_tiles(), "moving_van", square),
        (square_tiles(), "night_raid", square),
        (the_players_streets(), "delivery_van", players),
        (the_players_streets(), "repair_van", players),
        (the_players_streets(), "night_raid", players),
    ];
    let mut hiding = 0;
    for (lattice, id, wants) in by_hand {
        let row = rows_on(&lattice).by_id(id).expect("a row");
        for across in [false, true] {
            let street = Street::of(&lattice, across);
            for high in [false, true] {
                let mut want = wants[2 * usize::from(across) + usize::from(high)];
                let tile = street.tile(curb_lane(&lattice, across, high));
                let plan = EventPlan::new(&row, street.map.tile_to_world(tile), &[]);
                let body = plan.row().body();
                if across && body.stands_on_its_ground() {
                    want -= VehicleFootprint::of(body.vehicles()[0]).half_width(false);
                }
                let stance = BodyStance::of_plan(&street.map, &plan);
                let stands = stance.center();
                let name = format!("{id}, across {across}, high {high}");
                assert!(
                    (street.px_across(stands) - want).abs() < 0.001,
                    "{name}: {stands:?}"
                );
                assert!(
                    plan.body_at().is_equal_approx(stands),
                    "{name}, with no map"
                );
                if body.stands_on_its_ground() {
                    // The vehicle stands round its middle, and what is hidden behind it lies up the screen only.
                    let (vehicle, solid) = (stance.footprint(), stance.parked_ground());
                    assert!(
                        vehicle.center().is_equal_approx(stands),
                        "{name}: {vehicle:?}"
                    );
                    assert!(
                        (solid.end().y() - vehicle.end().y()).abs() < 0.001,
                        "{name}"
                    );
                    assert!(solid.position.y <= vehicle.position.y, "{name}");
                    hiding += usize::from(solid.position.y < vehicle.position.y);
                }
            }
        }
    }
    assert!(hiding > 0);
}

#[test]
fn a_body_shuts_the_sidewalk_lanes_it_leaves_her_too_narrow_a_strip_on() {
    type Lanes = [&'static [i64]; 4];
    // The lanes shut on the low and the high sidewalk of a street up and of one across, as offsets across it.
    let by_hand: [(Rc<StreetLattice>, &str, Lanes); 7] = [
        (square_tiles(), "delivery_van", [&[], &[], &[0], &[4]]),
        (
            the_players_streets(),
            "delivery_van",
            [&[], &[], &[0], &[4]],
        ),
        (square_tiles(), "reversing_lorry", [&[1], &[4], &[1], &[4]]),
        (
            the_players_streets(),
            "reversing_lorry",
            [&[1], &[5], &[1], &[4]],
        ),
        (
            square_tiles(),
            "leaf_blower",
            [&[0, 1], &[4, 5], &[0, 1], &[4, 5]],
        ),
        (
            the_players_streets(),
            "leaf_blower",
            [&[], &[], &[0, 1], &[4, 5]],
        ),
        (the_players_streets(), "food_cart", [&[], &[], &[], &[]]),
    ];
    for (lattice, id, lanes) in by_hand {
        let row = rows_on(&lattice).by_id(id).expect("a row");
        for across in [false, true] {
            let street = Street::of(&lattice, across);
            for high in [false, true] {
                let tile = street.tile(curb_lane(&lattice, across, high));
                let facing = if across { Vec2::RIGHT } else { Vec2::DOWN };
                let mut shut =
                    BodyStance::of(&street.map, &row, street.map.tile_to_world(tile), facing)
                        .lanes_beside_it_she_cannot_pass(&street.map);
                // A parked vehicle shuts its lane over its whole length, five tiles.
                let along = if row.body().stands_on_its_ground() {
                    1..6
                } else {
                    3..4
                };
                let mut want = Vec::new();
                for &lane in lanes[2 * usize::from(across) + usize::from(high)] {
                    for step in along.clone() {
                        let (lane, first) = (lane as i32, street.first);
                        want.push(if across {
                            Cell::new(first.x + step, first.y + lane)
                        } else {
                            Cell::new(first.x + lane, first.y + step)
                        });
                    }
                }
                shut.sort_by_key(|tile| (tile.x, tile.y));
                want.sort_by_key(|tile| (tile.x, tile.y));
                assert_eq!(shut, want, "{id}, across {across}, high {high}");
            }
        }
    }
}

#[test]
fn the_rows_it_shuts_lanes_in_are_those_its_pieces_stand_in_on_its_own_sidewalk() {
    let lattice = square_tiles();
    let blower = rows_on(&lattice).by_id("leaf_blower").expect("a row");
    let street = Street::of(&lattice, false);
    let at = street.map.tile_to_world(street.tile(0));
    // Somebody beside him, two tiles along: on his own sidewalk, and on the far one, 128 px across the street.
    for (across, rows) in [(0.0, vec![3, 5]), (128.0, vec![3])] {
        let mut draft = blower.redraft();
        let beside = Vec2::new(across, 64.0);
        draft.body = draft
            .body
            .with_people_beside(&[BodyPiece::somebody_at(beside, beside, 8.0)]);
        let shut = BodyStance::of(&street.map, &draft.build(), at, Vec2::DOWN)
            .lanes_beside_it_she_cannot_pass(&street.map);
        let mut along: Vec<_> = shut.iter().map(|tile| tile.y - street.first.y).collect();
        along.sort_unstable();
        along.dedup();
        assert_eq!(along, rows, "{across} px across");
    }
}

#[test]
fn a_body_in_the_road_stands_on_its_lanes_line() {
    let lattice = the_players_streets();
    let crater = rows_on(&lattice).by_id("lane_crater").expect("a row");
    // Whether the street runs across, the tile across it, and the px from the street's low edge. The middle tile
    // of a road three wide names no lane, and a body stays on it.
    for (across, offset, want) in [
        (false, 2, 112.0),
        (false, 3, 144.0),
        (false, 4, 176.0),
        (true, 2, 96.0),
        (true, 3, 144.0),
    ] {
        let street = Street::of(&lattice, across);
        let at = street.map.tile_to_world(street.tile(offset));
        let stands = stance(&street.map, &crater, at).center();
        let px = street.px_across(stands);
        assert!(
            (px - want).abs() < 0.001,
            "across {across}, tile {offset}: {px}"
        );
    }
}

#[test]
fn a_spread_lies_down_the_screen_on_an_east_west_street_alone() {
    let lattice = the_lattice();
    let map = a_map(Answers::Both(Rc::clone(&lattice)));
    let (up, across) = (lattice.up().width() as i32, lattice.across().width() as i32);
    let spread = row("construction");
    let lies = |x: i32, y: i32| {
        stance(&map, &spread, map.tile_to_world(Cell::new(x, y))).lies_vertically()
    };
    assert!(!lies(up / 2, across + 3), "a north-south street");
    assert!(lies(up + 3, across / 2), "an east-west street");
    assert!(!lies(up / 2, across / 2), "a junction");
    assert!(!lies(up + 3, across + 3), "off the streets");
    assert!(!stance(&open_ground(), &spread, Vec2::ZERO).lies_vertically());
}

#[test]
fn a_stationary_vehicle_faces_its_street() {
    let lattice = the_lattice();
    let map = a_map(Answers::Both(Rc::clone(&lattice)));
    let (up, across) = (lattice.up().width() as i32, lattice.across().width() as i32);
    let north_south = map.tile_to_world(Cell::new(up / 2, across + 3));
    let east_west = map.tile_to_world(Cell::new(up + 3, across / 2));
    let side = |id: &str, at: Vec2| shows_its_side(&stance(&map, &row(id), at));
    // The van stands along its street, the burnt car across it.
    assert!(!side("moving_van", north_south));
    assert!(side("moving_van", east_west));
    assert!(side("burnt_out_car", north_south));
    assert!(!side("burnt_out_car", east_west));
    assert!(shows_its_side(&stance(
        &open_ground(),
        &row("moving_van"),
        Vec2::ZERO
    )));
}

/// Halfway, a vehicle shows its side: one faced on the diagonal and one faced nowhere, where no one street says
/// which way it lies.
#[test]
fn off_one_street_a_vehicle_shows_its_side_unless_it_faces_more_down_than_across() {
    let junction = a_map(Answers::Every(Cell::new(3, 3)));
    let van = row("moving_van");
    let side = |x: f64, y: f64| {
        let facing = Vec2::new(x, y);
        shows_its_side(&BodyStance::of(&junction, &van, AT, facing))
    };
    assert!(side(1.0, 1.0));
    assert!(side(-1.0, 1.0));
    assert!(side(0.0, 0.0));
    assert!(side(4.0, 3.0));
    assert!(!side(3.0, 4.0));
}

/// How far a piece lies across the street from the scene's middle, and how far it reaches either way.
fn across_and_half(stance: &BodyStance, piece: &StandingPiece) -> (f64, f64) {
    let offset = piece.center() - stance.center();
    let shape = piece.ground_shape();
    let half = if !shape.is_rect() {
        shape.reach()
    } else if stance.lies_vertically() {
        shape.rect_half_extents().y()
    } else {
        shape.rect_half_extents().x()
    };
    let across = if stance.lies_vertically() {
        offset.y()
    } else {
        offset.x()
    };
    (across, half)
}

/// Whether her centre may not stand `offset` px across from the scene's middle: within her radius of a piece.
fn is_blocked_at(stance: &BodyStance, offset: f64) -> bool {
    stance.pieces().iter().any(|piece| {
        let (across, half) = across_and_half(stance, piece);
        (offset - across).abs() < half + tuning::PLAYER_BODY_RADIUS
    })
}

/// The widest way past the crash on one side of it, from the scene's edge to its cars, with her body on it.
fn widest_way_past(stance: &BodyStance, out_to: f64, side: f64) -> f64 {
    let (mut widest, mut run) = (0.0_f64, 0.0);
    let mut offset = out_to - tuning::PLAYER_BODY_RADIUS;
    while offset > 0.0 {
        run = if is_blocked_at(stance, side * offset) {
            0.0
        } else {
            run + 1.0
        };
        widest = widest.max(run);
        offset -= 1.0;
    }
    if widest > 0.0 {
        widest + 2.0 * tuning::PLAYER_BODY_RADIUS
    } else {
        0.0
    }
}

#[test]
fn a_crash_is_solid_only_where_its_cars_are() {
    let crash = row("car_accident");
    let her = 2.0 * tuning::PLAYER_BODY_RADIUS;
    for (map, runs_up) in [(north_south(), true), (east_west(), false)] {
        let road_half = the_lattice().streets(runs_up).road_px() * 0.5;
        let stance = stance(&map, &crash, AT);
        for piece in stance.pieces().iter().take(crash.body().pieces().len()) {
            let (across, half) = across_and_half(&stance, piece);
            assert!(across.abs() + half <= road_half, "a car on a sidewalk");
        }
        for side in [-1.0, 1.0] {
            let past = widest_way_past(&stance, crash.obstructs_within(), side);
            assert!(past >= her, "side {side}, up {runs_up}: {past}");
        }
        assert!(is_blocked_at(&stance, 0.0));
    }
}

/// The row a plan of `id` holds at the road lane `offset` of a street of `lattice`, how it stands there, and whether
/// it is solid a given px from that street's low edge, on the line across the street through the place it was put.
struct Spanning {
    row: Rc<EventDef>,
    stance: BodyStance,
    placed: Vec2,
    over: Vec2,
}

impl Spanning {
    fn at(lattice: &Rc<StreetLattice>, id: &str, runs_up: bool, offset: i64) -> Self {
        let map = one_way(lattice, runs_up);
        let along = (lattice.widest_street() + 3) as i32;
        let offset = offset as i32;
        let tile = if runs_up {
            Cell::new(offset, along)
        } else {
            Cell::new(along, offset)
        };
        let placed = map.tile_to_world(tile);
        let catalogue_row = rows_on(lattice).by_id(id).expect("a row");
        let row = Rc::clone(EventPlan::new(&catalogue_row, placed, &[]).row());
        let stance = stance(&map, &row, placed);
        Self {
            row,
            stance,
            placed,
            over: if runs_up { Vec2::RIGHT } else { Vec2::DOWN },
        }
    }

    fn stands_across(&self) -> f64 {
        self.stance.center().dot(self.over)
    }

    fn is_solid(&self, px: f64) -> bool {
        let point = self.placed + self.over * (px - self.placed.dot(self.over));
        let local = point - self.stance.center();
        let axis = self.stance.pieces()[0].axis();
        let spine = Vec2::new(local.dot(axis), local.dot(axis.orthogonal()));
        let shape = self.row.ground_shape().expect("a spanning row has a shape");
        shape.distance_to_spine(spine) <= shape.rounding_radius()
    }
}

/// The px along a street's width, a px apart, each in the middle of its px.
fn every_px(width: f64) -> impl Iterator<Item = f64> {
    (0..width as i64).map(|px| px as f64 + 0.5)
}

#[test]
fn a_roadblock_covers_its_own_sidewalk_and_the_road_and_leaves_the_far_sidewalk_whole() {
    for lattice in spanning_lattices() {
        for runs_up in [true, false] {
            let street = lattice.streets(runs_up);
            let (width, sidewalk) = (street.width_px(), street.sidewalk_px());
            for lane in [street.road_start(), street.road_end() - 1] {
                let block = Spanning::at(&lattice, "roadblock", runs_up, lane);
                let own_low = lane * 2 < street.width();
                // Counted from the roadblock's own frontage.
                let from_its_own = |px: f64| if own_low { px } else { width - px };
                let name = format!("lane {lane} of {width} px, up {runs_up}");
                assert!(block.is_solid(from_its_own(0.5)), "{name}: its frontage");
                assert!(!block.is_solid(from_its_own(-0.5)), "{name}: the buildings");
                let (mut run, mut widest) = (0.0_f64, 0.0_f64);
                for px in every_px(width - sidewalk) {
                    run = if block.is_solid(from_its_own(px)) {
                        0.0
                    } else {
                        run + 1.0
                    };
                    widest = widest.max(run);
                }
                assert!(
                    widest < 2.0 * tuning::PLAYER_BODY_RADIUS,
                    "{name}: {widest}"
                );
                let open = every_px(sidewalk)
                    .filter(|px| !block.is_solid(from_its_own(width - px)))
                    .count();
                assert!(open as f64 >= sidewalk, "{name}: {open} of {sidewalk} open");
            }
        }
    }
}

#[test]
fn a_closing_roadblock_covers_all_of_its_street_from_its_middle() {
    for lattice in spanning_lattices() {
        for runs_up in [true, false] {
            let street = lattice.streets(runs_up);
            let width = street.width_px();
            for lane in [street.road_start(), street.road_end() - 1] {
                let block = Spanning::at(&lattice, "closing_roadblock", runs_up, lane);
                let name = format!("lane {lane} of {width} px, up {runs_up}");
                assert!(
                    (block.stands_across() - width * 0.5).abs() < 0.001,
                    "{name}"
                );
                let open = every_px(width).filter(|&px| !block.is_solid(px)).count();
                assert_eq!(open, 0, "{name}");
                assert!(
                    !block.is_solid(-0.5) && !block.is_solid(width + 0.5),
                    "{name}"
                );
            }
        }
    }
}

#[test]
fn nothing_that_spans_a_street_reaches_past_its_frontages() {
    for lattice in spanning_lattices() {
        let catalogue = rows_on(&lattice);
        let along = (lattice.widest_street() + 3) as i32;
        let mut spanning = 0;
        for runs_up in [true, false] {
            let street = lattice.streets(runs_up);
            let width = street.width_px();
            let map = one_way(&lattice, runs_up);
            let over = if runs_up { Vec2::RIGHT } else { Vec2::DOWN };
            for lane in [street.road_start(), street.road_end() - 1] {
                let tile = if runs_up {
                    Cell::new(lane as i32, along)
                } else {
                    Cell::new(along, lane as i32)
                };
                let placed = map.tile_to_world(tile);
                for row in every_row_of(&catalogue) {
                    if !row.body().spans_a_street() {
                        continue;
                    }
                    spanning += 1;
                    // A row that moves itself from a lane is put in one; any other in the street's middle.
                    let put = if row.stands_at_its_kerb() || row.stands_mid_street() {
                        placed
                    } else {
                        placed + over * (width * 0.5 - placed.dot(over))
                    };
                    let plan = EventPlan::new(&row, put, &[]);
                    let stands = stance(&map, plan.row(), put).center().dot(over);
                    let reach = plan.obstructs_within();
                    assert!(
                        stands - reach >= -0.5 && stands + reach <= width + 0.5,
                        "{} in lane {lane} of {width} px: {} to {}",
                        row.id(),
                        stands - reach,
                        stands + reach
                    );
                }
            }
        }
        // Three rows at least, on two lanes of each of the two directions.
        assert!(spanning >= 12, "{spanning}");
    }
}

#[test]
fn a_body_lies_down_the_screen_on_a_street_across_it_and_along_the_longer_side_of_an_alley() {
    let lies = |map: &dyn WorldMap| BodyStance::lies_vertically_at(map, AT);
    assert!(!lies(&north_south()));
    assert!(lies(&east_west()));
    assert!(!lies(&a_map(Answers::Every(Cell::new(3, 3)))), "a junction");
    assert!(!lies(&open_ground()));
}

#[test]
fn a_body_stood_without_a_map_goes_to_its_kerb_its_street_or_its_side_of_the_sidewalk() {
    let lane = a_road_lane();
    let stood = |id: &str, at: Vec2| BodyStance::stands_without_a_map(&row(id), at);
    assert_eq!(stood("roadblock", lane), in_from_the_kerb());
    // The middle of the game's street running up the screen, 288 px wide.
    assert_eq!(stood("closing_roadblock", lane), Vec2::new(144.0, lane.y()));
    assert_eq!(stood("market_stall", lane), lane);
    // A parked vehicle is moved across the sidewalk it is put on, and not along it.
    let walked = px_at(0.5, 10.5);
    let parked = stood("delivery_van", walked);
    assert_eq!(parked.y(), walked.y());
    assert_ne!(parked.x(), walked.x());
}

#[test]
fn a_stance_by_the_lattice_is_the_one_on_a_sidewalk_beside_a_road() {
    let lattice = the_lattice();
    let map = one_way(&lattice, true);
    let at = px_at(0.5, 10.5);
    for id in ["delivery_van", "roadblock", "market_stall"] {
        let row = row(id);
        let without = BodyStance::by_the_lattice(&row, at, Vec2::UP);
        let with = BodyStance::of(&map, &row, at, Vec2::UP);
        assert_eq!(without.center(), with.center(), "{id}");
        assert_eq!(without.lies_vertically(), with.lies_vertically(), "{id}");
        assert_eq!(without.parked_ground(), with.parked_ground(), "{id}");
        assert_eq!(without.pieces().len(), with.pieces().len(), "{id}");
        for (one, other) in without.pieces().iter().zip(with.pieces()) {
            assert_eq!((one.center(), one.axis()), (other.center(), other.axis()));
        }
    }
}

/// The discs under `shape` round (100, 200), lying along `axis`, each as how far it is from there and its radius.
fn discs_of(shape: GroundShape, axis: Vec2) -> Vec<(Vec2, f32)> {
    let center = Vec2::new(100.0, 200.0);
    discs_under(center, &shape, axis)
        .iter()
        .map(|disc| (disc.middle - center, disc.radius))
        .collect()
}

#[test]
fn a_disc_is_itself_and_a_longer_shape_a_row_of_discs_nobody_fits_between() {
    assert_eq!(
        discs_of(GroundShape::point(9.0), Vec2::RIGHT),
        [(Vec2::ZERO, 9.0_f32)]
    );
    // A spine of 24 px takes four discs 8 px apart, each grown to cover half of that way.
    let grown = Vec2::new(3.0, 4.0).length() as f32;
    assert_eq!(
        discs_of(GroundShape::segment(12.0, 3.0), Vec2::DOWN),
        [-12.0, -4.0, 4.0, 12.0].map(|down| (Vec2::new(0.0, down), grown))
    );
    // A rectangle of 32 by 6 px takes four along its longer side.
    let each = Vec2::new(3.0, 4.0).length() as f32;
    assert_eq!(
        discs_of(GroundShape::rect(Vec2::new(16.0, 3.0)), Vec2::RIGHT),
        [-12.0, -4.0, 4.0, 12.0].map(|along| (Vec2::new(along, 0.0), each))
    );
}

/// Wherever the day still offers a van's tile with her put down beside it, her body is off the ground the van covers:
/// the clearance round where she steps out is longer than the van reaches from its tile (the old
/// `tests/test_events_start_clearance.gd`).
#[test]
fn a_parked_vans_clearance_keeps_her_own_body_off_it_on_every_side() {
    for lattice in spanning_lattices() {
        let van = rows_on(&lattice).by_id("delivery_van").expect("a row");
        let clear = rows::event_rules::clearance_around_her(&van);
        for across in [false, true] {
            let street = Street::of(&lattice, across);
            for high in [false, true] {
                let at = street
                    .map
                    .tile_to_world(street.tile(curb_lane(&lattice, across, high)));
                let plan = EventPlan::new(&van, at, &[]);
                let solid = BodyStance::of_plan(&street.map, &plan).parked_ground();
                for step in 0..64 {
                    let turn = f64::from(step) / 64.0 * std::f64::consts::TAU;
                    let toward = Vec2::from_angle(turn);
                    let spot = at + toward * (clear + 0.5);
                    let off = spot.distance_to(spot.clamp(solid.position, solid.end()));
                    assert!(
                        off >= tuning::PLAYER_BODY_RADIUS,
                        "across {across}, high {high}: {off} px off the van"
                    );
                }
            }
        }
    }
}
