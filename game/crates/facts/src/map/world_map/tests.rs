//! What `WorldMap` works out for every map: lines, walls and the day's records, on hand-drawn ground.

use super::*;
use base::StreetSizes;
use std::f64::consts::TAU;

/// Tiles of 32 px throughout.
fn even_tiles() -> StreetLattice {
    let street = StreetSizes::new(64, 64, 2, 2);
    lattice_of(Cell::new(8, 8), &street, &street)
}

/// Streets whose tiles are 36 to 48 px, up the screen and across it otherwise, round blocks of 32.
fn uneven_tiles() -> StreetLattice {
    let up = StreetSizes::new(80, 128, 2, 3);
    let across = StreetSizes::new(72, 96, 2, 2);
    lattice_of(Cell::new(10, 10), &up, &across)
}

fn lattice_of(block: Cell, up: &StreetSizes, across: &StreetSizes) -> StreetLattice {
    let game = CitySizes::of_the_game();
    let sizes = CitySizes::new(
        block,
        Cell::new(32, 32),
        up,
        across,
        2,
        game.archways(),
        game.roof_reach(),
    );
    StreetLattice::new(&sizes, None)
}

/// Twelve tiles by twelve of sidewalk with a building on each tile of `walls`.
fn yard(lattice: &StreetLattice, walls: &[CellRect]) -> CityDraft {
    let mut draft = CityDraft::drawn(lattice, &["............"; 12]).expect("it is well drawn");
    for wall in walls {
        draft.fill_rect(*wall, TileType::Building);
    }
    draft
}

/// The buildings of the uneven yard: a block, a wall one tile thick, and a block with an open corner and a court.
fn houses(lattice: &StreetLattice) -> CityDraft {
    let walls = [
        CellRect::new(2, 2, 4, 3),
        CellRect::new(8, 5, 1, 5),
        CellRect::new(1, 7, 4, 4),
    ];
    let mut draft = yard(lattice, &walls);
    draft.set_tile(Cell::new(2, 8), TileType::Sidewalk);
    draft.set_tile(Cell::new(3, 9), TileType::Sidewalk);
    draft
}

fn blocked(ground: &CityDraft, from: (f64, f64), to: (f64, f64)) -> bool {
    let now = ground.so_far();
    let (from, to) = (Vec2::new(from.0, from.1), Vec2::new(to.0, to.1));
    let (depth, thin) = (tuning::WALL_SHIELD_DEPTH, tuning::THIN_WALL_SHIELD_DEPTH);
    let there = now.wall_between(from, to, depth, thin);
    let back = now.wall_between(to, from, depth, thin);
    assert_eq!(there, back, "a wall stands between two places from either");
    there
}

fn clear(ground: &CityDraft, from: (f64, f64), to: (f64, f64)) -> bool {
    let (from, to) = (Vec2::new(from.0, from.1), Vec2::new(to.0, to.1));
    ground.so_far().clear_line(from, to, None, &CellSet::new())
}

/// The two depths keep her body in a wall's edge unshielded, and are no more than the eight tiles round one can answer.
#[test]
fn the_depth_lies_between_her_body_and_a_tile() {
    let tile = tuning::TILE_SIZE as f64;
    let (thick, thin) = (tuning::WALL_SHIELD_DEPTH, tuning::THIN_WALL_SHIELD_DEPTH);
    assert!(thin > tuning::PLAYER_BODY_RADIUS);
    assert!(thin <= tile * 0.5 && thin <= thick && thick <= tile);
}

#[test]
fn a_wall_one_tile_thick_blocks_at_its_middle() {
    let ground = yard(&even_tiles(), &[CellRect::new(4, 0, 1, 12)]);
    assert!(blocked(&ground, (112.0, 80.0), (176.0, 80.0)));
    assert!(blocked(&ground, (100.0, 40.0), (190.0, 150.0)));
    assert!(!blocked(&ground, (112.0, 80.0), (143.0, 80.0)));
    assert!(!blocked(&ground, (112.0, 20.0), (112.0, 360.0)));
}

#[test]
fn a_thicker_building_blocks_a_tile_deep() {
    let two = yard(&even_tiles(), &[CellRect::new(4, 0, 2, 12)]);
    assert!(blocked(&two, (112.0, 80.0), (208.0, 80.0)));
    assert!(blocked(&two, (100.0, 40.0), (220.0, 190.0)));
    assert!(!blocked(&two, (112.0, 80.0), (150.0, 80.0)));
    assert!(!blocked(&two, (112.0, 80.0), (159.0, 80.0)));
    let four = yard(&even_tiles(), &[CellRect::new(4, 0, 4, 12)]);
    assert!(blocked(&four, (112.0, 80.0), (162.0, 80.0)));
    assert!(!blocked(&four, (112.0, 80.0), (158.0, 80.0)));
}

#[test]
fn an_open_end_is_shallower() {
    let thick = yard(&even_tiles(), &[CellRect::new(4, 2, 2, 8)]);
    assert!(!blocked(&thick, (112.0, 95.0), (208.0, 95.0)));
    assert!(blocked(&thick, (112.0, 97.0), (208.0, 97.0)));
    let thin = yard(&even_tiles(), &[CellRect::new(4, 2, 1, 8)]);
    assert!(!blocked(&thin, (112.0, 79.0), (176.0, 79.0)));
    assert!(blocked(&thin, (112.0, 81.0), (176.0, 81.0)));
}

#[test]
fn the_bend_of_a_wall_one_tile_thick_blocks_too() {
    let walls = [CellRect::new(4, 0, 1, 6), CellRect::new(5, 5, 7, 1)];
    let ground = yard(&even_tiles(), &walls);
    assert!(blocked(&ground, (110.0, 210.0), (180.0, 140.0)));
    assert!(!blocked(&ground, (110.0, 210.0), (139.0, 181.0)));
}

#[test]
fn a_line_that_grazes_a_corner_is_not_shielded_and_one_deep_across_it_is() {
    let ground = yard(&even_tiles(), &[CellRect::new(4, 3, 3, 4)]);
    assert!(!blocked(&ground, (112.0, 112.0), (150.0, 88.0)));
    assert!(!blocked(&ground, (104.0, 120.0), (152.0, 72.0)));
    assert!(!blocked(&ground, (80.0, 140.0), (168.0, 84.0)));
    assert!(!blocked(&ground, (100.0, 164.0), (196.0, 68.0)));
    assert!(blocked(&ground, (100.0, 196.0), (232.0, 64.0)));
    assert!(blocked(&ground, (112.0, 160.0), (240.0, 160.0)));
}

#[test]
fn her_body_in_the_edge_of_a_wall_is_not_shielded() {
    let inside = 128.0 + tuning::PLAYER_BODY_RADIUS;
    let thin = yard(&even_tiles(), &[CellRect::new(4, 0, 1, 12)]);
    assert!(!blocked(&thin, (inside, 80.0), (60.0, 80.0)));
    assert!(!blocked(&thin, (inside, 80.0), (inside, 300.0)));
    assert!(blocked(&thin, (inside, 80.0), (200.0, 80.0)));
    let thick = yard(&even_tiles(), &[CellRect::new(4, 0, 3, 12)]);
    assert!(!blocked(&thick, (inside, 20.0), (inside, 340.0)));
    assert!(!blocked(&thick, (inside, 80.0), (60.0, 80.0)));
    assert!(blocked(&thick, (inside, 80.0), (240.0, 80.0)));
}

#[test]
fn a_corner_open_only_across_is_shallow_round_its_point() {
    let mut ground = yard(&even_tiles(), &[CellRect::new(3, 3, 4, 4)]);
    ground.set_tile(Cell::new(4, 4), TileType::Sidewalk);
    assert!(!blocked(&ground, (150.0, 150.0), (180.0, 180.0)));
    assert!(blocked(&ground, (150.0, 150.0), (185.0, 185.0)));
}

/// How deep `at` is in a building: how far from the nearest open tile, 0 on one.
fn depth(now: &CityNow, at: Vec2) -> f64 {
    let tile = now.world_to_tile(at);
    CellRect::new(tile.x - 2, tile.y - 2, 5, 5)
        .cells()
        .filter(|near| now.is_walkable(*near))
        .map(|near| {
            let rect = now.tile_rect_to_world(CellRect::at(near, Cell::ONE));
            at.clamp(rect.position, rect.end()).distance_to(at)
        })
        .fold(f64::INFINITY, f64::min)
}

/// The depth asked in the closed tile `tile`: a whole one where one of its corners is that far from open ground.
fn depth_asked_in(now: &CityNow, tile: Cell) -> f64 {
    let rect = now.tile_rect_to_world(CellRect::at(tile, Cell::ONE));
    let (low, high) = (rect.position, rect.end());
    let is_thick = [
        (low.x() + 0.001, low.y() + 0.001),
        (high.x() - 0.001, low.y() + 0.001),
        (low.x() + 0.001, high.y() - 0.001),
        (high.x() - 0.001, high.y() - 0.001),
    ]
    .iter()
    .any(|(x, y)| depth(now, Vec2::new(*x, *y)) >= tuning::WALL_SHIELD_DEPTH - 0.02);
    if is_thick {
        tuning::WALL_SHIELD_DEPTH
    } else {
        tuning::THIN_WALL_SHIELD_DEPTH
    }
}

/// A line from beside a building, up to `longest` px long.
fn a_line(draws: &mut Random, now: &CityNow, longest: f64) -> (Vec2, Vec2) {
    loop {
        let x = draws.randf_range(0.0, now.world_size().x());
        let from = Vec2::new(x, draws.randf_range(0.0, now.world_size().y()));
        let away = Vec2::from_angle(draws.randf() * TAU) * draws.randf_range(1.0, longest);
        if now.is_walkable(now.world_to_tile(from)) {
            return (from, from + away);
        }
    }
}

/// The meaning of `wall_between()` written out: it walks the line in steps of a px and asks how deep each place is.
/// A line that comes within half a px of the depth is left out, since a step may miss it.
#[test]
fn the_walk_from_tile_to_tile_finds_the_depth_that_is_measured_px_by_px() {
    for lattice in [even_tiles(), uneven_tiles()] {
        let ground = houses(&lattice);
        let now = ground.so_far();
        let mut draws = Random::new(554);
        let (mut walled, mut grazed) = (0, 0);
        for _ in 0..600 {
            let (from, to) = a_line(&mut draws, &now, 200.0);
            let steps = from.distance_to(to).ceil();
            let (mut deepest, mut margin) = (0.0_f64, f64::NEG_INFINITY);
            for step in 0..=steps as i64 {
                let at = from.lerp(to, step as f64 / steps);
                let here = depth(&now, at);
                if here > 0.0 {
                    deepest = deepest.max(here);
                    margin = margin.max(here - depth_asked_in(&now, now.world_to_tile(at)));
                }
            }
            if margin.abs() < 0.75 {
                continue;
            }
            let (thick, thin) = (tuning::WALL_SHIELD_DEPTH, tuning::THIN_WALL_SHIELD_DEPTH);
            let found = now.wall_between(from, to, thick, thin);
            assert_eq!(found, margin > 0.0, "from {from:?} to {to:?}");
            walled += i32::from(found);
            grazed += i32::from(!found && deepest > 0.0);
        }
        assert!(
            walled > 30 && grazed > 10,
            "{walled} walled, {grazed} grazed"
        );
    }
}

#[test]
fn a_line_at_a_corner_at_an_edge_and_from_its_own_start() {
    let on = |walls: &[(i32, i32)]| {
        let walls: Vec<_> = walls
            .iter()
            .map(|(x, y)| CellRect::new(*x, *y, 1, 1))
            .collect();
        yard(&even_tiles(), &walls)
    };
    assert!(clear(&on(&[]), (80.0, 80.0), (112.0, 112.0)));
    assert!(!clear(&on(&[(3, 2)]), (80.0, 80.0), (112.0, 112.0)));
    assert!(!clear(&on(&[(2, 3)]), (80.0, 80.0), (112.0, 112.0)));
    assert!(!clear(&on(&[(4, 2)]), (64.0, 80.0), (128.0, 80.0)));
    assert!(clear(&on(&[(4, 2)]), (64.0, 80.0), (127.5, 80.0)));
    assert!(!clear(&on(&[(2, 2)]), (80.0, 80.0), (100.0, 80.0)));
    assert!(clear(&on(&[]), (66.0, 66.0), (90.0, 90.0)));
}

/// Whether the line meets the middle of `rect`, drawn in by `by` on each side: it is clipped to one axis after the other.
fn meets(rect: Rect, by: f64, from: Vec2, to: Vec2) -> bool {
    let (mut first, mut last) = (0.0_f64, 1.0_f64);
    let (low, high) = (rect.position, rect.end());
    for (start, end, low, high) in [
        (from.x(), to.x(), low.x() + by, high.x() - by),
        (from.y(), to.y(), low.y() + by, high.y() - by),
    ] {
        let (a, b) = (
            (low - start) / (end - start),
            (high - start) / (end - start),
        );
        first = first.max(a.min(b));
        last = last.min(a.max(b));
    }
    first <= last
}

/// Every closed tile's own rectangle is asked. A line that only touches one's edge is left out.
#[test]
fn a_clear_line_crosses_no_closed_tile() {
    for lattice in [even_tiles(), uneven_tiles()] {
        let ground = houses(&lattice);
        let now = ground.so_far();
        let walls: Vec<Rect> = ground
            .laid()
            .laid_tiles_of_type(TileType::Building)
            .into_iter()
            .map(|tile| now.tile_rect_to_world(CellRect::at(tile, Cell::ONE)))
            .collect();
        let yard = Rect::at(Vec2::ZERO, now.world_size());
        let mut draws = Random::new(544);
        let (mut open, mut shut) = (0, 0);
        for _ in 0..1200 {
            let (from, to) = a_line(&mut draws, &now, 150.0);
            let crossed = |by: f64| walls.iter().any(|wall| meets(*wall, by, from, to));
            if !yard.has_point(to) || crossed(0.01) != crossed(-0.01) {
                continue;
            }
            let is_clear = now.clear_line(from, to, None, &CellSet::new());
            assert_eq!(is_clear, !crossed(0.0), "from {from:?} to {to:?}");
            assert_eq!(is_clear, now.step_is_clear(from, to, Mover::lattice()));
            if is_clear { open += 1 } else { shut += 1 }
        }
        assert!(open > 100 && shut > 100, "{open} open, {shut} shut");
    }
}

/// The middle of the tile (`x`, 5).
fn along(now: &CityNow, x: i32) -> Vec2 {
    now.tile_to_world(Cell::new(x, 5))
}

#[test]
fn a_line_stops_at_a_body_and_sees_out_of_its_own() {
    let ground = yard(&even_tiles(), &[]);
    let map = ground.laid();
    let mut today = Today::new(map);
    let band = [Cell::new(5, 5), Cell::new(6, 5)];
    today.obstruct_tiles(BodyOwner::Garbage(1), &band, false);
    let now = CityNow { map, today: &today };
    let none = CellSet::new();
    let on_foot = Some(Mover::on_foot(0.0));
    let sees =
        |from: i32, to: i32| now.clear_line(along(&now, from), along(&now, to), on_foot, &none);
    assert!(now.clear_line(along(&now, 3), along(&now, 8), None, &none));
    assert!(!sees(3, 8), "a body stands between");
    assert!(sees(5, 9), "from inside the band he stands in");
    assert!(sees(2, 5), "the body on her own tile does not hide her");
    assert!(!sees(2, 6), "one in front of her does");
    let band: CellSet = band.into_iter().collect();
    let past_his_own = now.clear_line(along(&now, 3), along(&now, 8), on_foot, &band);
    assert!(past_his_own, "his own band never stops him");
}

/// The tile a step lands on is asked too, where a line leaves out the one it ends on. Out of a body one starts in, the
/// step goes until it has left it.
#[test]
fn a_step_does_not_go_into_a_body_and_goes_out_of_one() {
    let ground = yard(&even_tiles(), &[]);
    let map = ground.laid();
    let mut today = Today::new(map);
    today.obstruct_tiles(
        BodyOwner::Garbage(1),
        &[Cell::new(5, 5), Cell::new(6, 5)],
        false,
    );
    let now = CityNow { map, today: &today };
    let goes = |from: i32, to: i32| {
        now.step_is_clear(along(&now, from), along(&now, to), Mover::on_foot(0.0))
    };
    assert!(!goes(4, 5));
    assert!(goes(5, 6));
    assert!(goes(5, 7));
    assert!(!goes(4, 8), "nor past it in one long step");
}

#[test]
fn what_a_mover_may_stand_on_is_the_ground_and_the_days_records_it_is_stopped_by() {
    let ground = yard(&even_tiles(), &[CellRect::new(0, 0, 1, 1)]);
    let map = ground.laid();
    let mut today = Today::new(map);
    let (house, body, open) = (Cell::ZERO, Cell::new(5, 5), Cell::new(7, 7));
    today.obstruct_tiles(BodyOwner::Garbage(1), &[body], false);
    let now = CityNow { map, today: &today };
    let on_foot = Mover::on_foot(0.0);
    assert!(now.passable(open, on_foot) && !now.passable(body, on_foot));
    assert!(now.passable(body, Mover::lattice()) && now.is_obstructed(body));
    assert!(!now.passable(house, on_foot) && now.is_clear_today(house, on_foot));
    assert!(!now.is_clear_today(body, on_foot));
    for tile in CellRect::new(-1, -1, 14, 14).cells() {
        assert_eq!(now.is_walkable(tile), now.passable(tile, Mover::lattice()));
    }
}

#[test]
fn the_ground_of_a_sweep_is_shut_where_a_body_stands() {
    let ground = yard(&even_tiles(), &[CellRect::new(0, 0, 2, 1)]);
    let map = ground.laid();
    let mut today = Today::new(map);
    today.obstruct_tiles(BodyOwner::Garbage(1), &[Cell::new(3, 2)], false);
    let now = CityNow { map, today: &today };
    let swept = now.ground_for(Mover::on_foot(0.0));
    let shut: Vec<usize> = (0..swept.len())
        .filter(|at| swept[*at] == BLOCKED)
        .collect();
    assert_eq!(
        shut,
        [2 * 12 + 3],
        "the buildings are the sweep's own to see"
    );
    let to_a_building = now.ground_for(Mover::lattice());
    assert!(to_a_building.iter().all(|cell| *cell == UNREACHED));
    assert_eq!(now.tiles_shut_to(Mover::BODIES).len(), 1);
}

#[test]
fn a_map_ends_where_its_last_tile_does() {
    let ground = yard(&uneven_tiles(), &[]);
    let now = ground.so_far();
    // Up the screen 80, 128 and 80 px of street and five tiles of block; across it 72, 96, 72 and six.
    assert_eq!(now.world_size(), Vec2::new(448.0, 432.0));
    assert!(now.in_bounds(Cell::new(11, 11)) && !now.in_bounds(Cell::new(12, 0)));
    assert!(!now.in_bounds(Cell::new(0, -1)));
}

#[test]
fn open_ground_stops_nobody_and_has_no_street_and_no_wall() {
    let open = OpenGround::new(GroundRule::shipped());
    let (from, to) = (Vec2::ZERO, Vec2::new(5000.0, -300.0));
    let anywhere = Cell::new(-40, 900);
    assert!(open.clear_line(from, to, Some(Mover::on_foot(8.0)), &CellSet::new()));
    assert!(open.step_is_clear(from, to, Mover::vehicle(8.0)));
    assert!(!open.wall_between(from, to, 32.0, 16.0));
    assert!(open.passable(anywhere, Mover::vehicle(8.0)) && open.is_carriageway(anywhere));
    assert!(open.lattice().is_none() && !open.is_street(anywhere));
    assert_eq!(open.road_px_at(anywhere), 0.0);
    assert_eq!(open.world_size(), Vec2::ZERO);
}

/// A map that answers nothing but what it must: what the old base class answers holds for the rest.
struct Bare(OpenGround);

impl WorldMap for Bare {
    fn blocked(&self) -> &BlockedLayer {
        self.0.blocked()
    }
    fn fixtures(&self) -> &CityFixtures {
        self.0.fixtures()
    }
    fn grid(&self) -> &TileGrid {
        self.0.grid()
    }
    fn ground_rule(&self) -> &GroundRule {
        self.0.ground_rule()
    }
    fn size_in_tiles(&self) -> Cell {
        Cell::new(3, 2)
    }
    fn is_walkable(&self, _: Cell) -> bool {
        true
    }
    fn walk_tiles(&self) -> &[u8] {
        &[]
    }
    fn walkable_lut(&self) -> &[u8] {
        &[]
    }
    fn ground_lets(&self, _: Cell, _: i64) -> bool {
        false
    }
    fn is_open_to_sight(&self, _: i64, _: i64) -> bool {
        false
    }
}

#[test]
fn a_map_that_says_nothing_of_streets_has_none() {
    let map = Bare(OpenGround::new(GroundRule::shipped()));
    let tile = Cell::new(1, 1);
    let nowhere = Cell::new(-1, -1);
    let nothing = CellRect::default();
    assert!(!map.is_street(tile) && !map.is_carriageway(tile) && !map.is_crossing(tile));
    assert_eq!(map.sidewalk_inward(tile), Cell::ZERO);
    assert_eq!(map.corridor_offsets(tile), nowhere);
    assert_eq!(map.junction_box_at(tile), nowhere);
    assert_eq!(
        map.street_kind_at(true, tile),
        StreetKind::Main,
        "nothing gives way"
    );
    assert_eq!(map.street_kind_at(false, tile), StreetKind::Main);
    assert_eq!(map.alley_at(tile), nothing);
    assert_eq!(map.lot_at(tile), nothing);
    assert!(map.lattice().is_none());
    assert_eq!(map.road_px_at(tile), 0.0);
    assert_eq!(map.slope_dir_at(Vec2::new(40.0, 40.0)), 0);
    assert_eq!(map.day_record_version(), 0);
    assert_eq!(map.goes_along_a_wall_from(), deg_to_rad(15.0));
    assert!(map.ground_stops(tile, Mover::GROUND, Vec2::ZERO, Vec2::ONE));
}

/// With no ground of its own a map has no wall and no line to stop, whatever it says of single tiles.
#[test]
fn a_map_without_ground_has_no_wall_and_no_line_that_stops() {
    let map = Bare(OpenGround::new(GroundRule::shipped()));
    let (from, to) = (Vec2::ZERO, Vec2::new(300.0, 0.0));
    assert!(!map.has_ground());
    assert!(!map.wall_between(from, to, 24.0, 16.0));
    assert!(map.step_is_clear(from, to, Mover::lattice()));
}

#[test]
fn open_ground_lets_everybody_stand_everywhere_and_sweeps_nothing() {
    let open = OpenGround::new(GroundRule::shipped());
    let anywhere = Cell::new(-40, 900);
    assert!(open.is_walkable(anywhere));
    assert!(open.ground_lets(anywhere, Mover::GROUND | Mover::STREETS | Mover::POSTS));
    assert!(open.is_open_to_sight(-40, 900));
    assert!(open.walk_tiles().is_empty());
    assert_eq!(open.walkable_lut(), [1]);
    assert_eq!(open.size_in_tiles(), Cell::ZERO);
    assert!(!open.in_bounds(Cell::ZERO));
}

#[test]
fn a_map_ends_one_tile_past_its_last() {
    let ground = CityDraft::drawn(&even_tiles(), &["....."; 3]).expect("it is well drawn");
    let now = ground.so_far();
    assert!(now.in_bounds(Cell::new(4, 2)));
    for (x, y) in [(5, 0), (0, 3), (-1, 0), (0, -1)] {
        assert!(!now.in_bounds(Cell::new(x, y)), "{x}, {y}");
    }
    // Five tiles across and three down.
    let swept = now.ground_for(Mover::on_foot(0.0));
    assert_eq!(swept.len(), 15);
}

/// A sweep's field is laid by rows, as wide as the map.
#[test]
fn a_body_shuts_its_own_cell_of_a_sweep_on_a_map_wider_than_deep() {
    let ground = CityDraft::drawn(&even_tiles(), &["....."; 3]).expect("it is well drawn");
    let map = ground.laid();
    let mut today = Today::new(map);
    today.obstruct_tiles(BodyOwner::Garbage(1), &[Cell::new(4, 1)], false);
    let now = CityNow { map, today: &today };
    let swept = now.ground_for(Mover::on_foot(0.0));
    let shut: Vec<usize> = (0..swept.len())
        .filter(|at| swept[*at] == BLOCKED)
        .collect();
    assert_eq!(shut, [5 + 4]);
}

/// Through the point where four tiles meet, both tiles beside it are asked: of the ground, and of the day, except where
/// one of them is the tile the line ends on.
#[test]
fn a_line_through_a_corner_asks_the_tile_on_either_side_of_it() {
    let ground = yard(&even_tiles(), &[]);
    let map = ground.laid();
    for beside in [Cell::new(3, 2), Cell::new(2, 3)] {
        let mut today = Today::new(map);
        today.obstruct_tiles(BodyOwner::Garbage(1), &[beside], false);
        let now = CityNow { map, today: &today };
        let (from, to) = (Vec2::new(80.0, 80.0), Vec2::new(112.0, 112.0));
        let on_foot = Mover::on_foot(0.0);
        let none = CellSet::new();
        assert!(
            !now.clear_line(from, to, Some(on_foot), &none),
            "{beside:?}"
        );
        // The line that ends on the body itself reaches it.
        let end = now.tile_to_world(beside);
        assert!(now.clear_line(from, end, Some(on_foot), &none));
    }
}

/// A line that starts inside a body is not held by it, whether or not the body is its owner's.
#[test]
fn a_line_to_somebody_leaves_out_his_own_tiles_wherever_they_lie() {
    let ground = yard(&even_tiles(), &[]);
    let map = ground.laid();
    let mut today = Today::new(map);
    let own = Cell::new(2, 5);
    let other = Cell::new(3, 5);
    today.obstruct_tiles(BodyOwner::Garbage(1), &[own, other], false);
    let now = CityNow { map, today: &today };
    let his: CellSet = [own].into_iter().collect();
    let on_foot = Some(Mover::on_foot(0.0));
    let sees = now.clear_line(along(&now, 2), along(&now, 6), on_foot, &his);
    assert!(!sees, "the body next to his own is somebody else's");
}

/// How near a line may pass a corner that the wall meets only across.
#[test]
fn a_line_that_only_touches_the_disc_round_a_corner_reaches_the_middle() {
    let from = Vec2::new(0.0, 10.0);
    let touching = inside_disc(from, Vec2::new(20.0, 0.0), Vec2::new(10.0, 0.0), 10.0);
    assert_eq!(
        touching,
        Vec2::new(1.0, 0.0),
        "no stretch of the line is inside"
    );
    let through = inside_disc(from, Vec2::new(20.0, 0.0), Vec2::new(10.0, 10.0), 5.0);
    assert_eq!(through, Vec2::new(0.25, 0.75));
}

/// A line along one axis lies in the stretch of the other where it starts in it, its edges included.
#[test]
fn a_line_along_an_edge_is_in_the_stretch() {
    let whole = Vec2::new(0.0, 1.0);
    for (start, inside) in [
        (2.0, true),
        (4.0, true),
        (6.0, true),
        (1.9, false),
        (6.1, false),
    ] {
        let span = clip_to(start, 0.0, 2.0, 6.0, whole);
        assert_eq!(span.x <= span.y, inside, "{start}");
    }
}

/// A line that passes within a hair of a corner is taken as through it: the tiles on both sides of it are asked, the one
/// the line ends on excepted.
#[test]
fn a_line_within_a_hair_of_a_corner_asks_both_tiles_beside_it() {
    let ground = yard(&even_tiles(), &[]);
    let map = ground.laid();
    let (from, to) = (Vec2::new(80.0, 80.0), Vec2::new(96.00001, 95.99999));
    let (ends_in, other) = (Cell::new(3, 2), Cell::new(2, 3));
    assert_eq!(map.grid().tile_at(to), ends_in);
    for (body, clear) in [(ends_in, true), (other, false)] {
        let mut today = Today::new(map);
        today.obstruct_tiles(BodyOwner::Garbage(1), &[body], false);
        let now = CityNow { map, today: &today };
        let sees = now.clear_line(from, to, Some(Mover::on_foot(0.0)), &CellSet::new());
        assert_eq!(sees, clear, "{body:?}");
    }
}

/// Out of a body he started in, somebody goes through the very point where four of its tiles meet: the two beside it hold
/// him no more than the one he stands on.
#[test]
fn a_line_out_of_a_body_goes_through_the_point_where_its_tiles_meet() {
    let ground = yard(&even_tiles(), &[]);
    let map = ground.laid();
    let mut today = Today::new(map);
    let body: Vec<Cell> = CellRect::new(4, 4, 2, 2).cells().collect();
    today.obstruct_tiles(BodyOwner::Garbage(1), &body, false);
    let now = CityNow { map, today: &today };
    let (from, to) = (Vec2::new(144.0, 144.0), Vec2::new(240.0, 240.0));
    let on_foot = Mover::on_foot(0.0);
    assert!(now.clear_line(from, to, Some(on_foot), &CellSet::new()));
    assert!(now.step_is_clear(from, to, on_foot));
    assert!(!now.step_is_clear(to, from, on_foot), "nobody goes into it");
}

/// With no mover named a line is that of somebody who walks: a post stops it, though the ground there may be walked.
#[test]
fn a_line_nobody_is_named_for_stops_at_a_post() {
    let mut ground = yard(&even_tiles(), &[]);
    let post = Cell::new(5, 5);
    let mut layout = BlockLayout::new();
    layout.carve_monument(CellRect::at(post, Cell::ONE), Monument::Statue);
    ground.carve_block(Cell::ZERO, layout);
    ground.index_posts();
    let now = ground.so_far();
    let (from, to, none) = (along(&now, 3), along(&now, 8), CellSet::new());
    assert!(!now.clear_line(from, to, None, &none));
    assert!(now.clear_line(from, to, Some(Mover::ground()), &none));
}

/// The shallow ground round one corner may begin where that round another ends, whichever of them is asked first: a line
/// all of which is in one or the other meets no wall, from either end.
#[test]
fn a_line_through_the_shallow_ground_of_two_corners_meets_no_wall() {
    let walls = [CellRect::new(3, 0, 1, 2), CellRect::new(1, 2, 5, 2)];
    let ground = yard(&even_tiles(), &walls);
    let (left, right, y) = (3.0 * 32.0 + 1.0, 3.0 * 32.0 + 31.0, 2.0 * 32.0 + 10.0);
    assert!(!blocked(&ground, (right, y), (left, y)));
}

/// Somebody who stands where the source is: a line of no length is in the disc all the way or not at all.
#[test]
fn a_line_of_no_length_is_in_a_disc_where_its_place_is() {
    let center = Vec2::new(10.0, 0.0);
    let is_in = |x: f64| {
        let span = inside_disc(Vec2::new(x, 0.0), Vec2::ZERO, center, 5.0);
        span.x < 0.0 && span.y > 1.0
    };
    assert!(is_in(10.0) && is_in(14.0));
    assert!(!is_in(15.0), "on the rim");
    assert!(!is_in(16.0) && !is_in(0.0));
}

/// A sweep reads the raw bytes of the ground, where the city goes on past a scene's stretch, so the void is shut in what it
/// runs on: for whoever the ground stops, and for nobody else.
#[test]
fn a_sweep_does_not_walk_out_of_a_scenes_stretch() {
    let mut ground = CityDraft::drawn(&even_tiles(), &["....."; 2]).expect("it is well drawn");
    let stretch = Stretch {
        tiles: [1, 2]
            .map(|x| (Cell::new(x, 1), TileType::Sidewalk))
            .into_iter()
            .collect(),
        ..Stretch::default()
    };
    ground.lay_a_scene(AuthoredScene {
        stretch: Some(stretch),
        ..AuthoredScene::default()
    });
    let map = ground.finish();
    let mut today = Today::new(&map);
    today.obstruct_tiles(BodyOwner::Garbage(1), &[Cell::new(2, 1)], false);
    let open = |map: &CityMap, mover: Mover| -> Vec<usize> {
        let field = CityNow { map, today: &today }.ground_for(mover);
        (0..field.len())
            .filter(|at| field[*at] == UNREACHED)
            .collect()
    };
    let all: Vec<usize> = (0..10).collect();
    assert_eq!(open(&map, Mover::lattice()), [6, 7]);
    assert_eq!(open(&map, Mover::on_foot(0.0)), [6]);
    assert_eq!(open(&map, Mover::of(Mover::POSTS)), all);
    assert_eq!(open(&map.whole_city(), Mover::lattice()), all);
}

/// Outside a recipe's window the ground is an alley, which may be walked: nothing is shut there.
#[test]
fn a_sweep_walks_out_of_a_scenes_window() {
    let mut ground = CityDraft::drawn(&even_tiles(), &["....."]).expect("it is well drawn");
    ground.lay_a_scene(AuthoredScene {
        window: CellRect::new(1, 0, 2, 1),
        has_exterior: true,
        ..AuthoredScene::default()
    });
    let swept = ground.so_far().ground_for(Mover::lattice());
    assert!(swept.iter().all(|cell| *cell == UNREACHED));
}

/// Where a hut at tile `(x, y)` has its doorway, on the game's own streets drawn as `rows`.
fn doorway_on(rows: &[&str], x: i32, y: i32) -> Cell {
    let streets = StreetLattice::new(&CitySizes::of_the_game(), None);
    let draft = CityDraft::drawn(&streets, rows).expect("it is well drawn");
    let now = draft.so_far();
    hut_doorway(Some(&now), now.tile_to_world(Cell::new(x, y)))
}

/// A street running up the screen: two sidewalks and the road between, the houses east of it.
const UP_THE_SCREEN: [&str; 24] = ["..====..####"; 24];

#[test]
fn a_huts_doorway_faces_the_road_from_either_sidewalk() {
    assert_eq!(doorway_on(&UP_THE_SCREEN, 1, 16), Cell::new(1, 0));
    assert_eq!(doorway_on(&UP_THE_SCREEN, 6, 16), Cell::new(-1, 0));
}

#[test]
fn a_huts_doorway_faces_south_off_a_sidewalk_and_without_a_map() {
    assert_eq!(doorway_on(&UP_THE_SCREEN, 3, 16), Cell::new(0, 1));
    assert_eq!(hut_doorway(None, Vec2::new(40.0, 40.0)), Cell::new(0, 1));
}

#[test]
fn a_huts_doorway_faces_the_road_of_a_street_across_the_screen_too() {
    // The street across the lattice's top, and a column between the streets that run up the screen.
    let mut rows = vec!["................"; 2];
    rows.extend(["================"; 3]);
    rows.extend(["................"; 2]);
    assert_eq!(doorway_on(&rows, 12, 5), Cell::new(0, -1));
    assert_eq!(doorway_on(&rows, 12, 1), Cell::new(0, 1));
}
