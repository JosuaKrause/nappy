//! The posters on one long front: a row of houses over a sidewalk, a place before each tile.

use super::super::{AroundTheWalls, Pastes, PosterWalls};
use super::{EAST, Street, dressed};
use base::{Cell, CellRect, Vec2};
use facts::{CityNow, WorldMap};
use ports::{FakeDressing, HerNow, LiveEvents, PastePlace, PasteWall, TagNow, Told};

const NORTH: Vec2 = Vec2 { x: 0.0, y: -1.0 };

struct Walls {
    street: Street,
    posters: PosterWalls,
    dressing: FakeDressing,
}

fn place(x: i32) -> PastePlace {
    PastePlace {
        column: i64::from(x) * 10,
        tile: Cell::new(x, 1),
        takes_a_sign: true,
        is_glass: false,
    }
}

impl Walls {
    /// So many houses of `places` places each, side by side.
    fn new(houses: i32, places: i32) -> Self {
        let mut street = Street::new(dressed::nothing);
        let (roofs, line) = ("#".repeat(80), ".".repeat(80));
        let lattice = street.ground.map.lattice().clone();
        let drawn = [&*roofs, &*line, &*line, &*line, &*line];
        let map = facts::CityDraft::drawn(&lattice, &drawn).expect("letters it knows");
        street.ground = ports::FakeCity::new(map.finish());
        let wall = |house: i32| PasteWall {
            house: house as u32,
            is_burnt: false,
            places: (0..places)
                .map(|at| place(1 + house * places + at))
                .collect(),
        };
        street.fronts.walls = (0..houses).map(wall).collect();
        street.run.header_mut().use_seed(42);
        Self {
            street,
            posters: PosterWalls::default(),
            dressing: FakeDressing::default(),
        }
    }

    fn with<R>(&mut self, call: impl FnOnce(&mut PosterWalls, &mut AroundTheWalls<'_>) -> R) -> R {
        let street = &mut self.street;
        let mut lent = AroundTheWalls {
            city: CityNow {
                map: &street.ground.map,
                today: &street.ground.today,
            },
            run: &mut street.run,
            fronts: &mut street.fronts,
            dressing: &self.dressing,
            told: &mut street.told,
            trace: &mut street.trace,
        };
        call(&mut self.posters, &mut lent)
    }

    fn dawn(&mut self, day: i64) {
        self.with(|posters, lent| posters.begin_day(day, Pastes::ThisMorning(None), lent));
    }

    fn step(&mut self, delta: f64) -> bool {
        let (her, view) = (self.street.her.clone(), self.street.view);
        let events = std::mem::replace(
            &mut self.street.manager,
            Street::new(dressed::nothing).manager,
        );
        let sends =
            self.with(|posters, lent| posters.step(delta, &her, &view, events.living(), lent));
        self.street.manager = events;
        sends
    }

    fn sheets(&self) -> Vec<i32> {
        let has = |x: &i32| self.street.run.posters().has_sheet(Cell::new(*x, 1));
        (0..80).filter(has).collect()
    }

    fn hangs_everywhere(&mut self) {
        for x in 1..60 {
            let state = self.street.run.posters_mut();
            state.paste(Cell::new(x, 1), 0, false, 1);
        }
    }

    /// She stands at the wall before this tile and steers `way`.
    fn she_pushes(&mut self, x: i32, way: Vec2) {
        let at = self.street.ground.grid().middle_of(Cell::new(x, 1));
        self.street.her = HerNow::standing(at, NORTH);
        self.street.her.steering = way;
    }

    fn intact(&self, x: i32) -> bool {
        self.street.run.posters().has_intact_sheet(Cell::new(x, 1))
    }
}

#[test]
fn nothing_hangs_before_day_4_and_each_morning_adds_to_the_last() {
    let mut walls = Walls::new(15, 4);
    walls.dawn(3);
    assert!(walls.sheets().is_empty());
    walls.dawn(4);
    let first = walls.sheets();
    assert!(!first.is_empty() && first.len() < 60);
    walls.dawn(4);
    assert_eq!(walls.sheets(), first, "a morning is pasted once");
    walls.dawn(8);
    assert!(walls.sheets().len() > first.len());
    assert_eq!(walls.street.run.posters().pasted_through(), 8);
    // A run begun on day 8 has the same walls.
    let mut later = Walls::new(15, 4);
    later.dawn(8);
    assert_eq!(later.sheets(), walls.sheets());
}

#[test]
fn a_burnt_house_gets_no_sheet_and_the_escape_only_shows_what_hangs() {
    let mut walls = Walls::new(4, 4);
    walls.street.fronts.walls[1].is_burnt = true;
    walls.dawn(13);
    assert!(walls.sheets().iter().all(|x| !(5..9).contains(x)));
    let hung = walls.sheets();
    walls.street.fronts.hung.clear();
    walls.with(|posters, lent| posters.begin_day(14, Pastes::Nothing, lent));
    assert_eq!(
        (walls.sheets(), walls.street.fronts.hung.len()),
        (hung.clone(), 4)
    );
    walls.she_pushes(hung[0], NORTH);
    assert!(!walls.step(1.0));
    assert!(walls.intact(hung[0]));
}

#[test]
fn a_bare_place_and_one_behind_a_heap_get_no_first_sheet_and_a_tag_on_glass_gets_one() {
    let mut walls = Walls::new(1, 4);
    walls.dressing.bare = vec![Cell::new(1, 1), Cell::new(2, 1)];
    walls.street.fronts.walls[0].places[1].is_glass = true;
    walls.posters.leave_bare(&[Cell::new(3, 1)]);
    // Enough mornings for each wall to have been worked whole.
    walls.dawn(14);
    assert_eq!(walls.sheets(), [2, 4]);
}

#[test]
fn a_push_of_four_tenths_of_a_second_tears_the_sheet_and_held_on_the_next_at_once() {
    let mut walls = Walls::new(4, 4);
    walls.dawn(1);
    walls.hangs_everywhere();
    walls.she_pushes(2, NORTH);
    walls.step(0.39);
    assert!(walls.intact(2));
    // Letting go begins it anew.
    walls.she_pushes(2, EAST);
    walls.step(0.1);
    walls.she_pushes(2, NORTH);
    walls.step(0.39);
    assert!(walls.intact(2));
    let sends = walls.step(0.02);
    assert!(
        !walls.intact(2) && !sends,
        "the first tear of a run is safe"
    );
    assert_eq!(walls.street.told, [Told::PosterTorn]);
    let (house, hung) = walls.street.fronts.hung.last().expect("its house is told");
    assert!(
        *house == 0
            && hung
                .posters
                .iter()
                .any(|(at, sheet)| *at == 20 && sheet.tear >= 0)
    );
    walls.she_pushes(3, NORTH);
    walls.step(0.01);
    assert!(!walls.intact(3));
    // Away from the wall's face it is no push.
    walls.she_pushes(4, NORTH);
    let tile = CellRect::new(4, 1, 1, 1);
    let face = walls.street.ground.tile_rect_to_world(tile).position.y();
    let far = face + rows::picture_names::PRESS_REACH;
    walls.street.her.place = Vec2::new(walls.street.her.place.x(), far + 0.5);
    walls.step(1.0);
    assert!(walls.intact(4));
}

#[test]
fn one_tear_in_ten_after_the_first_brings_somebody() {
    let mut walls = Walls::new(15, 4);
    walls.dawn(1);
    walls.hangs_everywhere();
    let mut sent = 0;
    for x in 1..22 {
        walls.she_pushes(x, NORTH);
        sent += i32::from(walls.step(0.5));
        assert!(!walls.intact(x), "{x} at {:?}", walls.street.her.place);
    }
    assert_eq!(sent, 2);
    assert_eq!(walls.street.run.posters().tears_made(), 21);
}

#[test]
fn a_crew_she_sees_pastes_its_wall_a_sheet_at_a_time_and_a_tag_goes_beneath() {
    let mut walls = Walls::new(1, 3);
    // The mornings so far left this wall bare.
    walls.street.run.posters_mut().mark_pasted_through(5);
    walls.dawn(5);
    let tag = TagNow {
        sign: rows::GraffitiSign::Sprout,
        picture: 0,
        shift: 0.0,
    };
    walls.dressing.tags = vec![(Cell::new(2, 1), tag)];
    walls.street.spawn("poster_crew", Vec2::new(80.0, 48.0));
    assert_eq!(LiveEvents::ids(walls.street.manager.living()).len(), 1);
    walls.street.her.steering = Vec2::ZERO;
    walls.step(0.7);
    assert!(walls.sheets().is_empty());
    walls.step(0.2);
    assert_eq!(walls.sheets(), [2], "the place it stands at");
    let (_, hung) = walls.street.fronts.hung.last().expect("its house is told");
    assert!(hung.over.is_empty() && hung.under == [(20, tag)]);
    walls.step(1.9);
    assert_eq!(walls.sheets(), [2]);
    walls.step(0.2);
    assert_eq!(walls.sheets(), [2, 3]);
    // Out of her picture nobody works.
    walls.street.view.picture = walls.street.view.picture.grow(-190.0);
    walls.street.view.picture.position = Vec2::new(900.0, 0.0);
    walls.step(3.0);
    assert_eq!(walls.sheets(), [2, 3]);
}
