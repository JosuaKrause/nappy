//! The crowd of a still: walkers spread evenly over the sidewalks of the field, each on its own tile.

use super::*;
use facts::{CrowdLanes, WorldMap};

const FEW: f64 = 0.25;

impl Street {
    /// A still's day round `focus`, with `by` times the walkers of the day and no car; the day's stream is seeded with 7.
    fn still(&mut self, focus: Vec2, by: f64) -> Vec<(Vec2, Vec2)> {
        let mut day = self.day();
        (day.focus, day.walkers_uniformly) = (Some(focus), true);
        (day.walkers_by, day.cars_by) = (by, 0.0);
        self.starts(&day, None);
        let bodies = self.keeper.bodies.iter().map(|body| body.now());
        bodies.map(|now| (now.place, now.heading)).collect()
    }

    /// Where a walker may stand on the field's tiles, and the way each tile's street runs: on each tile of a sidewalk
    /// lane that lies whole inside the field and in no crossing street. The streets across the picture come first, then
    /// each street, lane and tile in the order of the map.
    fn tiles_of_the_field(&self) -> Vec<(Vec2, bool)> {
        let lattice = self.map.lattice();
        let field = &self.keeper.grounds.field;
        let mut tiles = Vec::new();
        for runs_up in [false, true] {
            let street = lattice.streets(runs_up);
            let crossing = lattice.cross_streets(runs_up);
            let (first, last) = ports::CrowdField::corridors(field, runs_up, None);
            let (low, high) = ports::CrowdField::along_bounds(field, runs_up);
            let (low, high) = (f64::from(low as f32), f64::from(high as f32));
            for corridor in first..=last {
                for &lane in street.sidewalk_lanes() {
                    for tile in 0.. {
                        if crossing.px_of(tile) >= crossing.px_of(200)
                            || crossing.px_of(tile + 1) > high
                        {
                            break;
                        }
                        if crossing.px_of(tile) < low || crossing.offset_at(tile) >= 0 {
                            continue;
                        }
                        let offsets =
                            CrowdLanes::walkable_offsets(&self.map, runs_up, corridor, tile);
                        let across =
                            CrowdLanes::walker_lane_center(street, corridor, lane, offsets);
                        let along = crossing.axis().middle_of(tile);
                        let at = if runs_up {
                            Vec2::new(across, along)
                        } else {
                            Vec2::new(along, across)
                        };
                        tiles.push((at, runs_up));
                    }
                }
            }
        }
        tiles
    }
}

/// The middle of the city, and a place from which the field's near edge is the very start of a tile on both ways.
fn focuses(street: &Street) -> [Vec2; 2] {
    let lattice = street.map.lattice();
    let reach = tuning::CROWD_FIELD_RADIUS;
    let exact = Vec2::new(
        lattice.cross_streets(false).px_of(40) + reach,
        lattice.cross_streets(true).px_of(45) + reach,
    );
    [street.city().world_size() * 0.5, exact]
}

/// Asked for more than there is room for, every tile has its walker, in the middle of the tile along the street and
/// going one way or the other by the day's stream, which gives each his way and then his seed.
#[test]
fn a_still_has_a_walker_on_every_tile_of_the_fields_sidewalks() {
    for which in 0..2 {
        let mut street = Street::new();
        let focus = focuses(&street)[which];
        let walkers = street.still(focus, 40.0);
        let tiles = street.tiles_of_the_field();
        assert_eq!(walkers.len(), tiles.len(), "{focus:?}");
        let mut draws = base::Random::new(7);
        for ((place, heading), (at, runs_up)) in walkers.iter().zip(tiles) {
            let way = if draws.randf() < 0.5 { 1.0 } else { -1.0 };
            draws.randi();
            let ahead = if runs_up { Vec2::DOWN } else { Vec2::RIGHT };
            assert_eq!((*place, *heading), (at, ahead * way));
        }
        let cruises = street
            .keeper
            .bodies
            .iter()
            .map(|body| body.now().cruise.to_bits());
        let cruises: std::collections::BTreeSet<u64> = cruises.collect();
        assert!(cruises.len() > 3, "each has a speed of his own");
        assert_eq!(street.moves.proposed.size(), walkers.len() as i64);
    }
}

/// Asked for fewer, they are spread evenly: each stands for the middle of its share of the tiles, and nobody else is
/// left in the street.
#[test]
fn a_still_of_fewer_walkers_spreads_them_over_the_tiles() {
    let focus = focuses(&Street::new())[0];
    let all = Street::new().still(focus, 40.0);
    let mut street = Street::new();
    let few = street.still(focus, FEW);
    let asked = (tuning::crowd_pedestrians(1) as f64 * FEW).round() as usize;
    assert_eq!(few.len(), asked);
    for (number, walker) in few.iter().enumerate() {
        let share = (number as f64 + 0.5) * all.len() as f64 / asked as f64;
        assert_eq!(*walker, all[share.floor() as usize], "{number}");
    }
    assert_eq!(street.moves.proposed.size(), asked as i64);
}
