//! What her heads work out themselves: the way she is drawn in, and what would go out of the baby's meter.

use super::*;
use base::{Cell, CitySizes, StreetLattice, TileType};
use facts::{CityDraft, PrecinctSpan, Today, WorldMap};

fn figure(is_carrying: bool) -> HerFigure {
    HerFigure {
        is_the_father: false,
        is_carrying,
    }
}

#[test]
fn she_is_drawn_in_sixteen_ways_with_the_stroller_and_in_eight_without() {
    for (is_carrying, ways) in [(false, 16u8), (true, 8)] {
        let mut seen: Vec<u8> = (0..32)
            .map(|turn| Vec2::from_angle(f64::from(turn) * std::f64::consts::TAU / 32.0 + 0.01))
            .map(|facing| figure(is_carrying).way_after(None, facing))
            .collect();
        seen.sort_unstable();
        seen.dedup();
        assert_eq!(seen, (0..ways).collect::<Vec<u8>>());
    }
}

#[test]
fn a_way_is_kept_until_she_is_well_past_its_edge() {
    for (is_carrying, ways) in [(false, 16.0), (true, 8.0)] {
        let figure = figure(is_carrying);
        let half = std::f64::consts::PI / ways;
        let way = figure.way_after(None, Vec2::from_angle(0.0));
        let past = |share: f64| Vec2::from_angle(half * share);
        assert_ne!(figure.way_after(None, past(1.05)), way);
        assert_eq!(figure.way_after(Some(way), past(1.05)), way);
        assert_ne!(figure.way_after(Some(way), past(1.9)), way);
    }
}

#[test]
fn what_would_go_out_is_no_more_than_the_meter_holds_with_what_comes_in() {
    let mut baby = BabyNow::awake();
    baby.decay_rate = 4.0;
    assert_eq!(decay_taken_over(&baby, &[0.0, 0.0], 0.5), 0.0);
    // 1 point comes in each half second and at once goes out again.
    assert_eq!(decay_taken_over(&baby, &[2.0, 2.0], 0.5), 2.0);
    // Of 3 points 2 go out, then the last one.
    baby.excitement = 3.0;
    assert_eq!(decay_taken_over(&baby, &[0.0, 0.0, 0.0], 0.5), 3.0);
    baby.incoming_from_herself = 14.0;
    assert_eq!(decay_taken_over(&baby, &[0.0, 0.0, 0.0], 0.5), 6.0);
}

/// Calm ground first, then an alley, then the streets, of which the pedestrian one counts where it crosses the main road.
/// The package halves all of them.
#[test]
fn the_ground_quiets_and_lulls_the_baby_by_what_it_is() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    draft.lay_main_road(1);
    draft.add_precinct(PrecinctSpan {
        runs_up: false,
        corridor: 1,
        from_block: 0,
        to_block: 2,
    });
    let (first, next) = (
        lattice.block_rect(Cell::new(0, 0)),
        lattice.block_rect(Cell::new(1, 1)),
    );
    draft.fill_rect(first, TileType::Park);
    let alley = next.position;
    draft.set_tile(alley, TileType::Alley);
    let map = draft.finish();
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let at = |tile: Cell, package: bool| {
        GroundForTheBaby::of_the_city(city, city.tile_to_world(tile), package)
    };
    // The main road is the column of streets behind the first block, the precinct the row under it.
    let main = Cell::new(first.end().x + 3, first.position.y + 3);
    let paved = Cell::new(first.position.x + 3, first.end().y + 3);
    let both = Cell::new(main.x, paved.y);
    let known = [
        (first.position, GroundForTheBaby::QUIETS_ON_CALM_GROUND),
        (alley, GroundForTheBaby::QUIETS_IN_AN_ALLEY),
        (main, GroundForTheBaby::QUIETS_BY_THE_MAIN_ROAD),
        (paved, GroundForTheBaby::QUIETS_IN_A_PRECINCT),
        (both, GroundForTheBaby::QUIETS_IN_A_PRECINCT),
        (next.position + Cell::new(3, 3), 1.0),
    ];
    for (tile, quiets) in known {
        let (free, laden) = (at(tile, false), at(tile, true));
        assert_eq!(free.quiets, quiets, "{tile:?}");
        assert_eq!(laden.quiets, quiets * 0.5, "{tile:?}");
        assert_eq!(free.is_an_alley, tile == alley, "{tile:?}");
        assert_eq!(free.lulls > 1.0, tile == first.position, "{tile:?}");
    }
}

const PUSHING: HerFigure = HerFigure {
    is_the_father: false,
    is_carrying: false,
};
const CARRYING: HerFigure = HerFigure {
    is_the_father: true,
    is_carrying: true,
};

/// A heading so many degrees clockwise of east.
fn turned(degrees: f64) -> Vec2 {
    Vec2::from_angle(base::floats::deg_to_rad(degrees))
}

#[test]
fn pushing_she_is_drawn_in_sixteen_ways_and_carrying_in_eight() {
    let off_east = turned(20.0);
    assert_eq!(PUSHING.way_after(None, off_east), 1);
    assert_eq!(CARRYING.way_after(None, off_east), 0);
    assert_eq!(PUSHING.way_after(None, turned(180.0)), 8);
    assert_eq!(CARRYING.way_after(None, turned(180.0)), 4);
}

#[test]
fn a_way_is_kept_until_she_has_turned_well_past_its_boundary() {
    // Of sixteen the boundary lies 11.25 degrees off the middle and the hold is 5 more.
    assert_eq!(PUSHING.way_after(Some(0), turned(15.0)), 0);
    assert_eq!(PUSHING.way_after(Some(0), turned(18.0)), 1);
    // Of eight it lies 22.5 off.
    assert_eq!(CARRYING.way_after(Some(0), turned(26.0)), 0);
    assert_eq!(CARRYING.way_after(Some(0), turned(29.0)), 1);
}

#[test]
fn one_who_carries_keeps_her_way_for_no_heading_at_all() {
    assert_eq!(CARRYING.way_after(Some(6), Vec2::ZERO), 6);
}

#[test]
fn the_fake_of_her_takes_the_place_and_the_camera_it_is_handed() {
    let mut her = FakeHer {
        now: HerNow::standing(Vec2::ZERO, Vec2::new(0.0, 1.0)),
        taken: Vec::new(),
        camera: None,
    };
    let at = HerPlaced {
        place: Vec2::new(3.0, 4.0),
        facing: Vec2::new(1.0, 0.0),
        velocity: Vec2::new(9.0, 0.0),
        run_excess: 0.5,
        stride: 2.0,
    };
    let world = facts::map::world_map::OpenGround::new(base::GroundRule::shipped());
    let now = her.step_to(0.1, &HerKeys::default(), &world, &at);
    assert_eq!(
        (now.place, now.facing, now.velocity, now.run_excess),
        (at.place, at.facing, at.velocity, 0.5)
    );
    her.note_the_camera_at(Vec2::new(1.0, 2.0), 8.0);
    assert_eq!(her.camera, Some((Vec2::new(1.0, 2.0), 8.0)));
}
