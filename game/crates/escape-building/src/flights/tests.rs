use super::*;

/// The two flights of a stairwell slope, one each way, and there are two stairwells.
#[test]
fn every_run_of_treads_of_one_slope_is_one_flight() {
    let plan = Layout::laid();
    let bands = bands_of(&plan);
    assert_eq!(
        bands.len(),
        4,
        "one down to the middle landing and one on, a stairwell"
    );
    for band in &bands {
        assert!(band.beside().count() > 4);
        assert!(band.beside().all(|tile| !plan.is_walkable(tile)));
    }
}

/// Between a flight's two edges her body of 28 px has room, which between the whole tiles beside it it would not.
#[test]
fn a_flight_cut_to_its_edges_has_room_for_her() {
    let between = HALF_WIDTH * 2.0 * (tuning::TILE_SIZE as f64) / 2.0_f64.sqrt();
    assert!(between > tuning::PLAYER_BODY_RADIUS * 2.0, "{between}");
}

/// Nothing of what stays solid of a tile beside a flight reaches into the flight's band: the cut is along the slope.
#[test]
fn no_cut_tile_reaches_into_the_flight_it_lies_beside() {
    let plan = Layout::laid();
    let bands = bands_of(&plan);
    let (mut cuts, mut nearest) = (0, f64::MAX);
    for band in &bands {
        for tile in band.beside() {
            let Some(outline) = cut_outline(&plan, &bands, tile) else {
                continue;
            };
            cuts += 1;
            let middle = tile.to_vec2() + HALF;
            let side = signf(band.normal.dot(middle) - band.center);
            for point in outline {
                let at = middle + point / (tuning::TILE_SIZE as f64);
                let off = side * (band.normal.dot(at) - band.center);
                // The old game's half width of a flight, in units of 22.6 px.
                assert!(off >= 1.125 - 1.0e-4, "{tile:?}: {off}");
                nearest = base::floats::minf(nearest, off);
                assert!(
                    point.x().abs() <= 16.001 && point.y().abs() <= 16.001,
                    "in its own tile: {point:?}"
                );
            }
        }
    }
    assert!(cuts > 20, "{cuts}");
    assert!(
        (nearest - 1.125).abs() < 1.0e-4,
        "the edges are cut to the band: {nearest}"
    );
}

/// The wedge between the flight that comes down to a landing and the one that leaves it has its point cut off too, so
/// that her middle is past the landing's edge wherever she comes against it.
#[test]
fn the_wedge_between_two_flights_stops_short_of_the_landing() {
    let plan = Layout::laid();
    let bands = bands_of(&plan);
    let mut wedges = 0;
    for tile in plan.floor.keys().copied() {
        if plan.is_walkable(tile) {
            continue;
        }
        let down = slope_down_from_the_wedge(&plan, &bands, tile);
        if down == 0 {
            continue;
        }
        wedges += 1;
        let beside_the_landing = plan.kind_at(tile + Cell::RIGHT) == Kind::StairwellFloor;
        let way = if beside_the_landing { 1.0 } else { -1.0 };
        let outline = cut_outline(&plan, &bands, tile).expect("cut");
        let furthest = outline
            .iter()
            .map(|point| way * point.x())
            .fold(f64::MIN, base::floats::maxf);
        let face = 16.0 - (tuning::PLAYER_BODY_RADIUS + 1.5);
        assert!((furthest - face).abs() < 1.0e-4, "{tile:?}: {furthest}");
        // It names the flight below, which is the one she walks down from there.
        assert_eq!(down, -(way as i64), "{tile:?}");
    }
    // One at the middle landing of each stairwell.
    assert_eq!(wedges, 2);
}

#[test]
fn a_tile_with_no_flight_beside_it_stays_whole() {
    let plan = Layout::laid();
    let bands = bands_of(&plan);
    assert_eq!(cut_outline(&plan, &bands, Cell::new(30, 0)), None);
    assert_eq!(
        slope_down_from_the_wedge(&plan, &bands, Cell::new(30, 0)),
        0
    );
}

/// A stairwell turned about, so that its landing lies west of the wedge: the wedge is found and cut from that side too,
/// and the way down from it is the other way.
#[test]
fn a_wedge_with_its_landing_to_the_west_is_cut_from_there() {
    let laid = Layout::laid();
    let origin = crate::layout::Part::StairwellLeft.origin();
    let mut plan = laid.clone();
    plan.floor = base::OrderedMap::new();
    for (tile, kind) in laid.floor.iter() {
        if crate::layout::Part::at(*tile) != Some(crate::layout::Part::StairwellLeft) {
            continue;
        }
        let turned = match kind {
            Kind::StairTopE => Kind::StairTopW,
            Kind::StairMiddleE => Kind::StairMiddleW,
            Kind::StairCornerE => Kind::StairCornerW,
            Kind::StairTopW => Kind::StairTopE,
            Kind::StairMiddleW => Kind::StairMiddleE,
            Kind::StairCornerW => Kind::StairCornerE,
            other => *other,
        };
        let x = origin.x + 9 - (tile.x - origin.x);
        plan.floor.insert(Cell::new(x, tile.y), turned);
    }
    plan.rubble = base::CellRect::new(0, 0, 0, 0);
    let bands = bands_of(&plan);
    let found: Vec<(Cell, i64)> = (0..18)
        .flat_map(|y| (0..10).map(move |x| origin + Cell::new(x, y)))
        .filter(|tile| !plan.is_walkable(*tile))
        .map(|tile| (tile, slope_down_from_the_wedge(&plan, &bands, tile)))
        .filter(|(_, down)| *down != 0)
        .collect();
    assert_eq!(found.len(), 1, "{found:?}");
    let (tile, down) = found[0];
    assert_eq!(plan.kind_at(tile + Cell::LEFT), Kind::StairwellFloor);
    assert_eq!(down, 1);
    let outline = cut_outline(&plan, &bands, tile).expect("cut");
    let furthest = outline
        .iter()
        .map(|point| -point.x())
        .fold(f64::MIN, base::floats::maxf);
    assert!(
        furthest <= 16.0 - (tuning::PLAYER_BODY_RADIUS + 1.5) + 1.0e-4,
        "{furthest}"
    );
}
