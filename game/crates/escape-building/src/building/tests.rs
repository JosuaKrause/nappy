use super::*;
use base::Vec2;

fn building() -> Building {
    Building::new(GroundRule::shipped())
}

fn near(building: &Building, at: Vec2, grown: f64) -> SolidNearHer {
    let mut out = SolidNearHer::new();
    building.solid_within(Rect::at(at, Vec2::ZERO).grow(grown), &mut out);
    out
}

#[test]
fn every_tile_is_floor_or_walled_those_between_the_parts_and_round_the_edge_too() {
    let here = building();
    let all = here.plan.footprint().grow(MARGIN);
    let mut walls = 0;
    for tile in all.cells() {
        let middle = here.tile_to_world(tile);
        let held = near(&here, middle, 1.0)
            .iter()
            .any(|thing| thing.at == middle);
        assert_eq!(held, !here.is_walkable(tile), "{tile:?}");
        walls += usize::from(held);
    }
    assert_eq!(all.position, here.plan.footprint().position - Cell::ONE);
    assert!(walls > 1000, "{walls}");
    // A tile between two parts is a whole wall of the city's own, and past the margin there is nothing.
    let gap = here.tile_to_world(Cell::new(30, 0));
    let wall = &near(&here, gap, 1.0)[0];
    assert_eq!(wall.shape, SolidShape::Rectangle(Vec2::new(16.0, 16.0)));
    assert_eq!((wall.of, wall.axis), (SolidOf::City, Vec2::RIGHT));
    assert!(near(&here, Vec2::new(-200.0, -200.0), 1.0).is_empty());
}

#[test]
fn a_tile_beside_a_flight_is_walled_along_the_slope() {
    let here = building();
    let cut: Vec<Cell> = here.cut.keys().copied().collect();
    assert!(!cut.is_empty());
    for tile in cut {
        if here.is_walkable(tile) {
            continue;
        }
        let things = near(&here, here.tile_to_world(tile), 1.0);
        let wall = things
            .iter()
            .find(|thing| thing.at == here.tile_to_world(tile))
            .expect("walled");
        assert!(matches!(wall.shape, SolidShape::Outline(_)), "{tile:?}");
    }
}

#[test]
fn the_ground_before_the_fire_and_the_steps_below_it_stop_whoever_comes_near_and_nobody_else() {
    let here = building();
    assert_eq!(here.burning.len(), 2);
    for (ground, solid) in &here.burning {
        let there = ground.center();
        assert!(near(&here, there, 4.0).contains(solid));
        assert!(!near(&here, there + Vec2::new(0.0, 500.0), 4.0).contains(solid));
    }
}

#[test]
fn she_starts_at_her_own_door_on_the_upper_floor() {
    let here = building();
    assert_eq!(here.start(), here.tile_to_world(here.plan.start));
    assert_eq!(here.part_at(here.start()), Some(Part::HallwaySecond));
}

#[test]
fn each_of_the_flags_words_for_a_part_puts_her_in_it_and_off_every_door() {
    let here = building();
    for (word, part) in [
        ("stairwell:left", Part::StairwellLeft),
        ("stairwell:right", Part::StairwellRight),
        ("floor:1", Part::HallwayFirst),
        ("lobby", Part::Lobby),
        ("basement", Part::Basement),
    ] {
        let at = here.start_in(word).expect(word);
        assert_eq!(here.part_at(at), Some(part), "{word}");
        assert!(here.is_walkable(here.world_to_tile(at)), "{word}");
        assert!(
            here.plan.door_on(here.world_to_tile(at)).is_none(),
            "{word}"
        );
    }
}

#[test]
fn the_flags_word_for_the_city_is_no_place_in_the_building() {
    assert_eq!(building().start_in("city"), None);
}

/// A part's name is none of the flag's words.
#[test]
fn any_other_word_and_a_bare_flag_begin_at_her_own_door() {
    let here = building();
    for word in [
        "",
        "floor:2",
        "stairwell_left",
        "hallway_first",
        "a typing slip",
    ] {
        assert_eq!(here.start_in(word), Some(here.start()), "{word:?}");
    }
}

#[test]
fn the_camera_sees_past_the_building_by_more_than_half_of_what_it_sees() {
    let here = building();
    let ground = here.tile_rect_to_world(here.plan.footprint());
    assert_eq!(here.camera_bounds(), ground.grow(400.0));
}

#[test]
fn the_door_on_his_stairs_puts_her_below_it_on_the_landing() {
    let here = building();
    for door in &here.plan.doors {
        let out = here.comes_out_at(door);
        assert_eq!(out.x(), here.tile_to_world(door.tile).x());
        assert!(here.is_walkable(here.world_to_tile(out)), "{}", door.id);
        let is_his = door.id == "stairwell_right:landing_first";
        assert_eq!(out != here.tile_to_world(door.tile), is_his, "{}", door.id);
    }
}

#[test]
fn it_answers_as_ground_with_no_street_and_sight_ends_at_its_walls() {
    let here = building();
    assert!(here.has_ground());
    let size = here.size_in_tiles();
    assert_eq!(size, here.plan.footprint().end());
    assert_eq!(here.walk_tiles().len(), (size.x * size.y) as usize);
    assert_eq!(here.walkable_lut(), [0, 1]);
    for tile in CellRect::at(Cell::ZERO, size).cells() {
        let walks = here.is_walkable(tile);
        let at = (tile.y * size.x + tile.x) as usize;
        assert_eq!(here.walk_tiles()[at] == 1, walks, "{tile:?}");
        assert_eq!(here.is_open_to_sight(tile.x.into(), tile.y.into()), walks);
        assert!(!here.ground_lets(tile, Mover::STREETS), "no street");
        assert_eq!(here.ground_lets(tile, Mover::GROUND), walks);
        assert!(here.ground_lets(tile, 0), "what no ground stops");
    }
    assert_eq!(here.goes_along_a_wall_from(), deg_to_rad(5.0));
}

/// A line beside a flight meets what her body meets there: it passes the cut part of a tile.
#[test]
fn a_line_passes_the_cut_corner_of_a_tile_and_stops_at_what_is_left_of_it() {
    let here = building();
    let whole = Cell::new(30, 0);
    let middle = here.tile_to_world(whole);
    assert!(here.ground_stops(whole, Mover::GROUND, middle, middle));
    // A wedge's point is gone: a line that runs past it, inside its tile, is not stopped.
    let (wedge, outline) = here
        .wedges
        .keys()
        .find_map(|tile| Some((*tile, here.cut.get(tile)?.clone())))
        .expect("a wedge that is cut");
    let middle = here.tile_to_world(wedge);
    let inside = outline.iter().fold(Vec2::ZERO, |sum, point| sum + *point) / outline.len() as f64;
    let beside = |dx: f64| Vec2::new(middle.x() + dx, middle.y());
    let way = if inside.x() < middle.x() { 1.0 } else { -1.0 };
    let (from, to) = (
        beside(way * 15.0) + Vec2::new(0.0, -15.0),
        beside(way * 15.0) + Vec2::new(0.0, 15.0),
    );
    assert!(!here.ground_stops(wedge, Mover::GROUND, from, to));
    assert!(here.ground_stops(wedge, Mover::GROUND, inside, inside));
    assert!(
        here.ground_stops(wedge, Mover::GROUND, from, inside),
        "ends in it"
    );
    assert!(
        here.ground_stops(wedge, Mover::GROUND, inside, from),
        "begins in it"
    );
    let across = Vec2::new(middle.x() - way * 20.0, middle.y());
    let back = Vec2::new(middle.x() + way * 20.0, middle.y());
    assert!(
        here.ground_stops(wedge, Mover::GROUND, back, across),
        "goes through it"
    );
    assert!(
        here.ground_stops(wedge, Mover::STREETS, from, to),
        "no street passes"
    );
}

/// The rat of the basement runs across the passage it stands in, as one in an alley does.
#[test]
fn a_passage_one_tile_wide_is_an_alley_as_long_as_it_is_narrow() {
    let here = building();
    let corner = Part::Basement.origin();
    let at = |x, y| corner + Cell::new(x, y);
    // The jog between the two southern stretches, and the one above it.
    assert_eq!(
        here.alley_at(at(4, 8)),
        CellRect::at(at(4, 8), Cell::new(1, 2))
    );
    assert_eq!(
        here.alley_at(at(4, 9)),
        CellRect::at(at(4, 8), Cell::new(1, 2))
    );
    assert_eq!(
        here.alley_at(at(2, 3)),
        CellRect::at(at(2, 2), Cell::new(1, 4))
    );
    // The pinch of the middle stretch has one row alone, running along.
    assert_eq!(
        here.alley_at(at(3, 6)),
        CellRect::at(at(3, 6), Cell::new(1, 1))
    );
    assert!(
        !here.alley_at(at(1, 0)).has_area(),
        "a two-row band is none"
    );
    assert!(!here.alley_at(at(9, 9)).has_area(), "and no floor is none");
}

#[test]
fn a_tile_of_a_flight_slopes_its_way_and_a_wedge_the_way_down() {
    let here = building();
    for (tile, kind) in here.plan.floor.iter() {
        let at = here.tile_to_world(*tile);
        if !here.wedges.has(tile) {
            assert_eq!(here.slope_dir_at(at), InteriorTile::flight_direction(*kind));
        }
    }
    assert_eq!(here.wedges.len(), 2);
    for (tile, down) in here.wedges.iter() {
        assert_eq!(here.slope_dir_at(here.tile_to_world(*tile)), *down);
        assert!(*down != 0);
    }
}

#[test]
fn a_body_stood_on_it_holds_its_tiles_until_it_is_taken_away() {
    let mut here = building();
    let tile = here.plan.start;
    let owner = BodyOwner::Garbage(1);
    assert!(!here.blocked().blocks(tile, Mover::BODIES));
    here.obstruct(owner, &[tile], None);
    assert!(here.blocked().blocks(tile, Mover::BODIES));
    assert!(here.blocked().blocks(tile, Mover::BODIES_THAT_STAY));
    here.release(owner);
    assert!(!here.blocked().blocks(tile, Mover::BODIES));
    assert!(here.city().is_none());
}

#[test]
fn the_planner_of_a_day_is_handed_the_buildings_own_plans() {
    let here = building();
    let lattice = std::rc::Rc::new(base::StreetLattice::new(
        &base::CitySizes::of_the_game(),
        None,
    ));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let ours = here.plans_of_the_building(&rows);
    assert_eq!(ours.len(), inside::plans(&rows, &here).len());
    assert!(!ours.is_empty());
}
