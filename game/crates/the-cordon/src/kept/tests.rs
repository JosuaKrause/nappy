//! The walk home: whatever was asked before, the field is the sweep over what is asked now. Carried from
//! `test_kept_walk_field.gd` and `test_park_cordon_ground.gd`.

use super::*;
use crate::rig::{PARK, drawn_city};
use facts::{BodyOwner, WorldMap};
use ports::HoldsGround;

struct Ground {
    city: ports::FakeCity,
    door: Cell,
}

impl Ground {
    fn new() -> Self {
        let city = ports::FakeCity::new(drawn_city());
        let door = city.map.home_tile_rect().position;
        Self { city, door }
    }
    fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.city.map,
            today: &self.city.today,
        }
    }
    fn swept(&self, door: Cell, shut: &OrderedSet<Cell>) -> Vec<i32> {
        self.now().walk_field(door, shut)
    }
    /// A tile of the sidewalk just north of the park, `x` along it.
    fn beside(&self, x: i32) -> Cell {
        let area = self.city.map.calm_area_rect(PARK);
        Cell::new(area.position.x + x, area.position.y - 1)
    }
}

fn shut(tiles: &[Cell]) -> OrderedSet<Cell> {
    tiles.iter().copied().collect()
}

#[test]
fn the_field_is_the_sweep_over_what_is_asked_now_whatever_was_asked_before() {
    let ground = Ground::new();
    let mut kept = KeptWalkField::default();
    let (one, two, three) = (ground.beside(1), ground.beside(2), ground.beside(3));
    // The first ask, more shut, more shut again, and a tile open again beside one shut since.
    for tiles in [
        vec![one],
        vec![one, two],
        vec![one, two, three],
        vec![two, three, ground.beside(5)],
        vec![],
    ] {
        let asked = shut(&tiles);
        let field = kept.lay(ground.now(), ground.door, &asked).to_vec();
        assert_eq!(field, ground.swept(ground.door, &asked), "{tiles:?}");
    }
}

#[test]
fn the_same_ground_asked_again_is_the_field_held() {
    let ground = Ground::new();
    let mut kept = KeptWalkField::default();
    let asked = shut(&[ground.beside(1)]);
    let first = kept.lay(ground.now(), ground.door, &asked).as_ptr();
    assert_eq!(kept.lay(ground.now(), ground.door, &asked).as_ptr(), first);
    // Tiles off the map shut nothing.
    let more = shut(&[ground.beside(1), Cell::new(-4, 3), Cell::new(100_000, 3)]);
    assert_eq!(kept.lay(ground.now(), ground.door, &more).as_ptr(), first);
}

#[test]
fn another_door_and_another_days_record_are_swept_afresh() {
    let mut ground = Ground::new();
    let mut kept = KeptWalkField::default();
    let asked = shut(&[ground.beside(1)]);
    kept.lay(ground.now(), ground.door, &asked);
    let other = ground.beside(8);
    assert_eq!(
        kept.lay(ground.now(), other, &asked),
        ground.swept(other, &asked)
    );
    let tiles = [ground.beside(4), ground.beside(5)];
    let lanes = ShutLanesOf::under(&ground.city, &tiles);
    ground
        .city
        .obstruct(BodyOwner::Cordon(0), &tiles, lanes.as_ref());
    assert_eq!(
        kept.lay(ground.now(), other, &asked),
        ground.swept(other, &asked)
    );
}

struct ShutLanesOf;

impl ShutLanesOf {
    fn under(city: &ports::FakeCity, tiles: &[Cell]) -> Option<base::ShutLanes> {
        city.lattice()
            .map(|lattice| base::ShutLanes::under(lattice, tiles))
    }
}

#[test]
fn the_ground_it_was_made_with_is_shut_in_every_sweep() {
    let ground = Ground::new();
    let also = shut(&[ground.beside(6)]);
    let mut kept = KeptWalkField::new(also);
    let asked = shut(&[ground.beside(1)]);
    let both = shut(&[ground.beside(1), ground.beside(6)]);
    let first = kept.lay(ground.now(), ground.door, &asked).to_vec();
    assert_eq!(first, ground.swept(ground.door, &both));
    // A tile of both asked as shut changes nothing, and ground shut since is made over with it.
    assert_eq!(kept.lay(ground.now(), ground.door, &both), first.as_slice());
    let more = shut(&[ground.beside(1), ground.beside(6), ground.beside(3)]);
    assert_eq!(
        kept.lay(ground.now(), ground.door, &more),
        ground.swept(ground.door, &more)
    );
}

#[test]
fn a_forgotten_field_is_swept_afresh() {
    let ground = Ground::new();
    let mut kept = KeptWalkField::default();
    let asked = shut(&[ground.beside(1)]);
    kept.lay(ground.now(), ground.door, &asked);
    kept.forget();
    assert_eq!(
        kept.lay(ground.now(), ground.door, &asked),
        ground.swept(ground.door, &asked)
    );
}

#[test]
fn the_sweep_outside_the_park_is_from_home_with_the_park_and_the_obstruction_shut() {
    let ground = Ground::new();
    let mut kept = KeptWalkField::default();
    let park = ground.city.map.calm_area_rect(PARK);
    let blocked = shut(&[ground.beside(1)]);
    let mut all = blocked.clone();
    for tile in ground.city.map.rect_tiles(park) {
        all.insert(tile);
    }
    assert_eq!(
        kept.outside(ground.now(), park, &blocked),
        ground.swept(ground.door, &all)
    );
    assert_eq!(
        blocked.len(),
        1,
        "what it was asked under is left as it was"
    );
}

#[test]
fn asked_as_the_resistance_asks_it_the_same_sweeps_are_laid_over_what_it_names() {
    let ground = Ground::new();
    let mut kept = KeptWalkField::default();
    let asked: &mut dyn KeptWalk = &mut kept;
    let tiles = [ground.beside(1), ground.beside(2)];
    let field = asked.lay(ground.now(), ground.door, &tiles).to_vec();
    assert_eq!(field, ground.swept(ground.door, &shut(&tiles)));
    let park = ground.city.map.calm_area_rect(PARK);
    let field = asked.outside(ground.now(), park, &tiles).to_vec();
    let mut all = shut(&tiles);
    for tile in ground.city.map.rect_tiles(park) {
        all.insert(tile);
    }
    let home = ground.city.map.home_tile_rect().position;
    assert_eq!(field, ground.swept(home, &all));
    asked.forget();
    assert_eq!(
        asked.lay(ground.now(), ground.door, &tiles),
        ground.swept(ground.door, &shut(&tiles))
    );
}
