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
    let tag = a_tag();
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

fn a_tag() -> TagNow {
    TagNow {
        sign: rows::GraffitiSign::Sprout,
        picture: 0,
        shift: 0.0,
    }
}

/// Each wall of `walls` that one morning, of `day`, worked, over the runs of `seeds`: the sheet on its first tile that
/// has one.
fn worked_on(day: i64, seeds: std::ops::Range<i64>, houses: i32) -> Vec<rows::poster_art::Kind> {
    let mut found = Vec::new();
    for seed in seeds {
        let mut walls = Walls::new(houses, 4);
        walls.street.run.header_mut().use_seed(seed);
        walls.street.run.posters_mut().mark_pasted_through(day - 1);
        walls.dawn(day);
        for house in 0..houses {
            let mut tiles = 1 + house * 4..5 + house * 4;
            let state = walls.street.run.posters();
            let sheet = tiles.find_map(|x| state.sheet_at(Cell::new(x, 1)));
            found.extend(sheet.map(|sheet| kind_of(sheet.kind)));
        }
    }
    found
}

fn kind_of(number: i64) -> rows::poster_art::Kind {
    use rows::poster_art::Kind::{Curfew, Leader, Rules, Uniform, Wanted};
    let kinds = [Leader, Rules, Curfew, Uniform, Wanted];
    let kind = kinds.into_iter().find(|kind| *kind as i64 == number);
    kind.expect("a kind")
}

#[test]
fn a_kind_joins_the_walls_on_its_day_and_each_act_leans_to_its_own() {
    use rows::poster_art::Kind::{Curfew, Leader, Rules, Uniform, Wanted};
    let counts = |day: i64| {
        let found = worked_on(day, 1..80, 19);
        [Leader, Rules, Curfew, Uniform, Wanted]
            .map(|kind| found.iter().filter(|one| **one == kind).count())
    };
    let [leader, rules, curfew, uniform, wanted] = counts(5);
    assert!(leader > 0 && rules > 0);
    assert_eq!([curfew, uniform, wanted], [0, 0, 0]);
    let [leader, rules, curfew, uniform, wanted] = counts(6);
    assert!(leader > 0 && rules > 0 && curfew > 0);
    assert_eq!([uniform, wanted], [0, 0]);
    // Act 3: the uniform three times as often as each other one.
    let [leader, rules, curfew, uniform, wanted] = counts(9);
    assert!(
        uniform > leader + rules && uniform > 2 * curfew,
        "{uniform}"
    );
    assert_eq!(wanted, 0);
    // Act 4: the leader first, then the wanted notice, and the rules and the curfew half as often as the uniform.
    let [leader, rules, curfew, uniform, wanted] = counts(13);
    assert!(leader > wanted && wanted > uniform && uniform > rules && uniform > curfew);
    assert!(rules > 0 && curfew > 0);
}

#[test]
fn a_dawn_works_more_walls_on_the_first_morning_of_an_act() {
    let worked = |day: i64| worked_on(day, 1..25, 10).len();
    // 0.65 of the walls on the first morning of act 3, 0.65 of them on a later one of act 3 too.
    let (first_of_two, later_in_two) = (worked(4), worked(5));
    let (first_of_three, later_in_three) = (worked(8), worked(9));
    assert!(
        first_of_two * 2 > later_in_two * 3,
        "{first_of_two} {later_in_two}"
    );
    assert!(
        first_of_three * 6 > later_in_three * 7,
        "{first_of_three} {later_in_three}"
    );
    assert!(later_in_two < 120 && later_in_three < 180);
}

/// A route through the sidewalk tile before the first house works its wall as often as one she uses.
#[test]
fn a_wall_on_the_days_routes_is_worked_more_often() {
    let worked = |on_route: bool| {
        let mut count = 0;
        for seed in 1..60 {
            let mut walls = Walls::new(1, 4);
            walls.street.run.header_mut().use_seed(seed);
            walls.street.run.posters_mut().mark_pasted_through(4);
            if on_route {
                walls.street.routes = super::routes_through(&walls.street, Cell::new(1, 1));
            }
            let routes = walls.street.routes.clone();
            walls.with(|posters, lent| {
                posters.begin_day(5, Pastes::ThisMorning(Some(&routes)), lent);
            });
            count += usize::from(!walls.sheets().is_empty());
        }
        count
    };
    let (on, off) = (worked(true), worked(false));
    assert!(on > off + 8, "{on} {off}");
}

/// A sheet she would not reach gets none, but on glass, where a tag is painted on one: so a sheet hangs there whatever
/// the roll. One that hangs is left as it is on a wall that is not worked.
#[test]
fn glass_takes_a_sheet_on_a_bare_place_and_under_a_tag_whatever_the_roll() {
    let count = |glass: bool, tagged: bool, bare: bool| {
        (1..30)
            .filter(|&seed| {
                let mut walls = Walls::new(1, 4);
                walls.street.run.header_mut().use_seed(seed);
                walls.street.run.posters_mut().mark_pasted_through(4);
                walls.street.fronts.walls[0].places[1].is_glass = glass;
                if tagged {
                    walls.dressing.tags = vec![(Cell::new(2, 1), a_tag())];
                }
                if bare {
                    walls.dressing.bare = vec![Cell::new(2, 1)];
                }
                walls.dawn(5);
                walls.sheets().contains(&2)
            })
            .count()
    };
    assert_eq!(count(true, true, false), 29);
    assert_eq!(count(true, false, true), 29);
    let untagged = count(true, false, false);
    assert!((1..29).contains(&untagged), "{untagged}");
    assert_eq!(count(false, true, true), 0);
    assert!(count(false, true, false) < 29);

    let kept = (1..30).filter(|&seed| {
        let mut walls = Walls::new(1, 4);
        walls.street.run.header_mut().use_seed(seed);
        walls.street.run.posters_mut().mark_pasted_through(4);
        walls.street.fronts.walls[0].places[1].is_glass = true;
        walls.dressing.tags = vec![(Cell::new(2, 1), a_tag())];
        let wanted = rows::poster_art::Kind::Wanted as i64;
        let state = walls.street.run.posters_mut();
        state.paste(Cell::new(2, 1), wanted, false, 1);
        walls.dawn(5);
        let sheet = walls.street.run.posters().sheet_at(Cell::new(2, 1));
        sheet.expect("it hangs").kind == wanted
    });
    assert!(kept.count() > 0);
}

#[test]
fn a_wall_that_is_worked_is_worked_whole() {
    let mut worked_with_a_torn_one = 0;
    for seed in 1..60 {
        let mut walls = Walls::new(1, 8);
        walls.street.run.header_mut().use_seed(seed);
        walls.street.run.posters_mut().mark_pasted_through(4);
        let state = walls.street.run.posters_mut();
        state.paste(Cell::new(1, 1), 0, false, 1);
        state.tear(Cell::new(1, 1), 0);
        walls.dawn(5);
        if walls.sheets().len() > 1 {
            worked_with_a_torn_one += 1;
            assert!(walls.intact(1), "run {seed}");
        } else {
            assert!(!walls.intact(1), "run {seed}");
        }
    }
    assert!(worked_with_a_torn_one > 10);
}

#[test]
fn a_tag_lies_over_a_sheet_of_the_night_and_beneath_a_torn_one_and_the_raid_is_told() {
    let mut walls = Walls::new(1, 3);
    let tag = a_tag();
    walls.dressing.tags = vec![(Cell::new(1, 1), tag), (Cell::new(2, 1), tag)];
    walls.street.run.posters_mut().mark_pasted_through(20);
    let state = walls.street.run.posters_mut();
    for x in [1, 2] {
        state.paste(Cell::new(x, 1), 0, false, 1);
    }
    state.tear(Cell::new(2, 1), 0);
    for (day, taken) in [(10, false), (11, true)] {
        walls.street.run.header_mut().set_day(day);
        walls.dawn(day);
        let (_, hung) = walls.street.fronts.hung.last().expect("its house is told");
        assert_eq!(hung.over, [(10, tag)]);
        assert_eq!(hung.under, [(20, tag)]);
        assert_eq!(hung.neighbor_was_taken, taken);
    }
}

#[test]
fn of_two_places_before_one_tile_the_first_counts() {
    let mut walls = Walls::new(1, 3);
    let again = PastePlace {
        column: 15,
        ..place(1)
    };
    walls.street.fronts.walls[0].places.insert(1, again);
    walls.street.run.posters_mut().mark_pasted_through(9);
    walls
        .street
        .run
        .posters_mut()
        .paste(Cell::new(1, 1), 0, false, 1);
    walls.dawn(9);
    let (_, hung) = walls.street.fronts.hung.last().expect("its house is told");
    let columns: Vec<i64> = hung.posters.iter().map(|(column, _)| *column).collect();
    assert_eq!(columns, [10]);
}

/// Only a crew pastes, only one she sees, and each day anew: its first sheet after its wait, a note as it starts and one
/// as its wall is done.
#[test]
fn a_crew_is_written_down_as_it_starts_and_ends_and_begins_anew_each_day() {
    let tag = a_tag();
    let a_wall_with = |row: &str| {
        let mut walls = Walls::new(1, 3);
        walls.street.run.posters_mut().mark_pasted_through(9);
        walls.dressing.tags = vec![(Cell::new(2, 1), tag)];
        walls.dawn(5);
        walls.street.spawn(row, Vec2::new(80.0, 48.0));
        walls
    };
    let mut walls = a_wall_with("dog_walker");
    for _ in 0..8 {
        walls.step(2.0);
    }
    assert!(walls.sheets().is_empty());

    let mut walls = a_wall_with("poster_crew");
    walls.street.view.picture.position = Vec2::new(900.0, 0.0);
    for _ in 0..8 {
        walls.step(2.0);
    }
    assert!(walls.sheets().is_empty(), "she does not see it");
    walls.street.view.picture.position = Vec2::new(-300.0, -200.0);
    walls.street.trace.take();
    for _ in 0..8 {
        walls.step(2.0);
    }
    let pasted = walls.sheets().len();
    let notes: Vec<String> = walls
        .street
        .trace
        .take()
        .into_iter()
        .map(|one| one.text)
        .collect();
    let starts = format!("sheets on the wall, {pasted} to go");
    assert_eq!(notes.len(), 2, "{notes:?}");
    assert!(notes[0].starts_with("a poster crew at (2,1) starts pasting "));
    assert!(notes[0].ends_with(&starts), "{notes:?}");
    assert!(notes[1].starts_with("the poster crew at (2,1) has pasted its wall: "));
    assert!(notes[1].contains(&format!(": {pasted} ")), "{notes:?}");

    walls.dawn(6);
    let (_, hung) = walls.street.fronts.hung.last().expect("its house is told");
    assert_eq!(
        hung.over,
        [(20, tag)],
        "yesterday's paste is under the night's tag"
    );
    walls.street.trace.take();
    walls.step(0.9);
    let anew = walls.street.trace.take();
    assert!(anew[0].text.contains("starts pasting"), "{}", anew[0].text);
}

/// The sidewalk row on the north side of a street, with houses over it: a door at tile 27, where no sheet hangs, and
/// open ground to the north of tile 30.
const FRONT_ROW: i32 = 18;

fn a_front_with_a_door() -> Walls {
    let mut walls = Walls::new(1, 4);
    let lattice = walls.street.ground.map.lattice().clone();
    let roofs = format!("{}.{}", "#".repeat(30), "#".repeat(49));
    let line = ".".repeat(80);
    let mut drawn: Vec<&str> = vec![&line; 20];
    drawn[17] = &roofs;
    let map = facts::CityDraft::drawn(&lattice, &drawn).expect("letters it knows");
    walls.street.ground = ports::FakeCity::new(map.finish());
    walls.street.fronts.walls[0].places = [25, 26, 28, 29, 32]
        .map(|x| PastePlace {
            tile: Cell::new(x, FRONT_ROW),
            ..place(x)
        })
        .to_vec();
    walls.dawn(1);
    for x in [25, 26, 28, 29, 32] {
        let state = walls.street.run.posters_mut();
        state.paste(Cell::new(x, FRONT_ROW), 0, false, 1);
    }
    walls
}

#[test]
fn a_push_held_on_goes_past_a_door_and_ends_where_the_front_does() {
    let torn_along = |tiles: &[i32]| {
        let mut walls = a_front_with_a_door();
        let push = |walls: &mut Walls, x: i32, delta: f64| {
            let at = walls
                .street
                .ground
                .grid()
                .middle_of(Cell::new(x, FRONT_ROW));
            walls.street.her = HerNow::standing(at, NORTH);
            walls.street.her.steering = NORTH;
            walls.step(delta);
        };
        push(&mut walls, tiles[0], 0.5);
        for &x in &tiles[1..] {
            push(&mut walls, x, 0.01);
        }
        let last = Cell::new(*tiles.last().expect("one"), FRONT_ROW);
        !walls.street.run.posters().has_intact_sheet(last)
    };
    assert!(torn_along(&[25, 26]));
    assert!(torn_along(&[26, 27, 28]), "the door is part of the front");
    assert!(!torn_along(&[29, 30, 32]), "open ground ends it");
}

#[test]
fn a_push_begun_one_day_is_not_carried_into_the_next() {
    let mut walls = Walls::new(4, 4);
    walls.dawn(1);
    walls.hangs_everywhere();
    walls.she_pushes(2, NORTH);
    walls.step(0.39);
    walls.dawn(1);
    walls.step(0.02);
    assert!(walls.intact(2));
}

/// The bag of tears is the run's: walls taken up again in the middle of a run send somebody at the same tear.
#[test]
fn a_run_taken_up_again_draws_the_same_marbles() {
    let sent_at = |taken_up_after: i32| {
        let mut walls = Walls::new(15, 4);
        walls.dawn(1);
        walls.hangs_everywhere();
        let mut sent = Vec::new();
        for x in 1..40 {
            if x == taken_up_after {
                walls.posters = PosterWalls::default();
                walls.dawn(1);
            }
            walls.she_pushes(x, NORTH);
            if walls.step(0.5) {
                sent.push(x);
            }
        }
        sent
    };
    let whole = sent_at(100);
    assert!(whole.len() >= 3);
    for cut in [2, whole[0], whole[0] + 1, 20] {
        assert_eq!(sent_at(cut), whole, "taken up before tear {cut}");
    }
    // Another run has other marbles, also where the walls are kept from one to the next.
    let mut walls = Walls::new(15, 4);
    walls.dawn(1);
    walls.hangs_everywhere();
    walls.she_pushes(1, NORTH);
    walls.step(0.5);
    walls.street.run = facts::RunState::new();
    walls.street.run.header_mut().use_seed(7);
    walls.hangs_everywhere();
    let mut fresh = Walls::new(15, 4);
    fresh.street.run.header_mut().use_seed(7);
    fresh.dawn(1);
    fresh.hangs_everywhere();
    let mut both = [Vec::new(), Vec::new()];
    for x in 1..40 {
        for (walls, sent) in [&mut walls, &mut fresh].into_iter().zip(&mut both) {
            walls.she_pushes(x, NORTH);
            sent.extend(walls.step(0.5).then_some(x));
        }
    }
    assert_eq!(both[0], both[1]);
    // A lost day gives the run back its tears, and the same marbles come again.
    let mut walls = Walls::new(15, 4);
    walls.dawn(1);
    let mut rounds = [Vec::new(), Vec::new()];
    for sent in &mut rounds {
        walls.street.run = facts::RunState::new();
        walls.street.run.header_mut().use_seed(42);
        walls.hangs_everywhere();
        for x in 1..40 {
            walls.she_pushes(x, NORTH);
            sent.extend(walls.step(0.5).then_some(x));
            walls.she_pushes(x, EAST);
            walls.step(0.1);
        }
    }
    assert_eq!(rounds[0], rounds[1]);
}

/// Which way a sheet tears is the run's, the place's and the count's: one place torn again tears another way.
#[test]
fn sheets_tear_in_more_than_one_way() {
    let mut walls = Walls::new(4, 4);
    walls.dawn(1);
    let tears: Vec<i64> = (0..48)
        .map(|turn| {
            let x = 1 + turn % 3;
            let state = walls.street.run.posters_mut();
            state.paste(Cell::new(x, 1), 0, false, 1);
            walls.she_pushes(x, EAST);
            walls.step(0.1);
            walls.she_pushes(x, NORTH);
            walls.step(0.5);
            let sheet = walls.street.run.posters().sheet_at(Cell::new(x, 1));
            sheet.expect("it hangs").tear
        })
        .collect();
    assert!(tears.iter().any(|tear| *tear != tears[0]), "{tears:?}");
    let of_one: Vec<i64> = tears.iter().step_by(3).copied().collect();
    assert!(of_one.iter().any(|tear| *tear != of_one[0]), "{of_one:?}");
}

#[test]
fn a_push_is_steering_at_least_half_into_the_wall() {
    let torn_steering = |into: f64| {
        let mut walls = Walls::new(4, 4);
        walls.dawn(1);
        walls.hangs_everywhere();
        walls.she_pushes(2, Vec2::new(1.0, -into));
        walls.step(0.5);
        !walls.intact(2)
    };
    // The sine of the angle with the wall's line: 0.6 over its length is 0.51, 0.55 is 0.48.
    assert!(torn_steering(0.6));
    assert!(!torn_steering(0.55));
}

/// One new sheet in four leaves the older one to be seen beside it, and none does beside its own kind.
#[test]
fn a_new_sheet_covers_the_old_one_or_hangs_beside_it_one_time_in_four() {
    let wanted = rows::poster_art::Kind::Wanted as i64;
    let (mut beside, mut pasted) = (0, 0);
    for seed in 1..40 {
        let mut walls = Walls::new(10, 4);
        walls.street.run.header_mut().use_seed(seed);
        walls.street.run.posters_mut().mark_pasted_through(4);
        for x in 1..41 {
            let state = walls.street.run.posters_mut();
            state.paste(Cell::new(x, 1), wanted, false, 1);
        }
        walls.dawn(5);
        let state = walls.street.run.posters();
        for (_, sheet) in state.cells().iter() {
            if sheet.kind != wanted {
                pasted += 1;
                beside += usize::from(sheet.under == wanted);
            }
        }
    }
    let share = beside * 100 / pasted;
    assert!((20..30).contains(&share), "{beside} of {pasted}");
}

#[test]
fn the_uniforms_working_covers_its_whole_wall() {
    let uniform = rows::poster_art::Kind::Uniform as i64;
    let mut walls_of_it = 0;
    for seed in 1..20 {
        let mut walls = Walls::new(8, 8);
        walls.street.run.header_mut().use_seed(seed);
        walls.street.run.posters_mut().mark_pasted_through(8);
        walls.dawn(9);
        let state = walls.street.run.posters();
        for house in 0..8 {
            let kinds: Vec<Option<i64>> = (1 + house * 8..9 + house * 8)
                .map(|x| state.sheet_at(Cell::new(x, 1)).map(|sheet| sheet.kind))
                .collect();
            if kinds.contains(&Some(uniform)) {
                walls_of_it += 1;
                assert!(kinds.iter().all(|kind| *kind == Some(uniform)), "{kinds:?}");
            }
        }
    }
    assert!(walls_of_it > 20);
}

/// A crew's draws are its day's and its tile's; no sheet goes where a solid body stands before the wall, and what is torn
/// anywhere along it goes under new paste.
#[test]
fn a_crew_works_its_own_wall_by_its_own_day() {
    let worked = |day: i64, shut: &[i32], torn: &[i32]| {
        let mut walls = Walls::new(1, 8);
        walls.street.run.posters_mut().mark_pasted_through(30);
        for &x in torn {
            let state = walls.street.run.posters_mut();
            let wanted = rows::poster_art::Kind::Wanted as i64;
            state.paste(Cell::new(x, 1), wanted, false, 1);
            state.tear(Cell::new(x, 1), 0);
        }
        walls.dawn(day);
        for &x in shut {
            let tile = [Cell::new(x, 1)];
            let owner = facts::BodyOwner::Plan(facts::PlanId(0));
            walls
                .street
                .ground
                .today
                .obstruct_tiles(owner, &tile, false);
        }
        walls.street.spawn("poster_crew", Vec2::new(48.0, 48.0));
        for _ in 0..20 {
            walls.step(2.0);
        }
        walls
    };
    let kinds: Vec<i64> = (13..30)
        .map(|day| {
            let walls = worked(day, &[], &[]);
            let sheet = walls.street.run.posters().sheet_at(Cell::new(1, 1));
            sheet.expect("its own place first").kind
        })
        .collect();
    assert!(kinds.iter().any(|kind| *kind != kinds[0]), "{kinds:?}");

    let free = worked(5, &[], &[]).sheets();
    assert!(
        free.len() >= 2 && free.len() <= 4 && free.contains(&1),
        "{free:?}"
    );
    let shut = worked(5, &[2], &[]).sheets();
    assert!(!shut.contains(&2) && shut.len() >= 2, "{shut:?}");

    assert!(worked(5, &[], &[8]).intact(8));
    assert!(!worked(5, &[8], &[8]).intact(8));
}

/// From act 4 a working covers at least half a wall, sheets hang to either side, and none beside one of its own kind.
#[test]
fn an_act_four_working_covers_half_its_wall_at_least() {
    let mut sides = std::collections::BTreeSet::new();
    let mut fewest = 8;
    for seed in 1..20 {
        let mut walls = Walls::new(8, 8);
        walls.street.run.header_mut().use_seed(seed);
        walls.street.run.posters_mut().mark_pasted_through(12);
        walls.dawn(13);
        walls.street.run.posters_mut().mark_pasted_through(13);
        walls.dawn(15);
        let state = walls.street.run.posters();
        for house in 0..8 {
            let sheets = (1 + house * 8..9 + house * 8)
                .filter(|&x| state.has_sheet(Cell::new(x, 1)))
                .count();
            if sheets > 0 {
                fewest = fewest.min(sheets);
            }
        }
        for (_, sheet) in state.cells().iter() {
            sides.insert(sheet.side);
            assert_ne!(sheet.under, sheet.kind);
        }
    }
    assert_eq!(fewest, 4);
    assert_eq!(sides.into_iter().collect::<Vec<_>>(), [-1, 1]);
}

/// A wall that has no house front before its tile is no place to slide across.
#[test]
fn only_a_house_front_on_a_north_sidewalk_keeps_a_push_going() {
    let mut walls = Walls::new(1, 3);
    walls.street.fronts.walls[0].places = [7, 8].map(place).to_vec();
    walls.dawn(1);
    walls.hangs_everywhere();
    walls.she_pushes(7, NORTH);
    walls.step(0.5);
    walls.she_pushes(6, NORTH);
    walls.step(0.01);
    walls.she_pushes(8, NORTH);
    walls.step(0.01);
    assert!(!walls.intact(7) && walls.intact(8));
}

#[test]
fn a_tag_may_stand_where_a_sign_has_room_and_no_alley_is_within_three_tiles_of_the_wall() {
    let mut street = Street::new(dressed::nothing);
    // The walls are on row 4. Alley ground three tiles down and three up counts, four tiles down and up does not.
    let mut drawn = vec![vec![b'.'; 40]; 10];
    for (x, y) in [(4, 7), (13, 8), (20, 1), (29, 0)] {
        drawn[y][x] = b'a';
    }
    let drawn: Vec<&str> = drawn
        .iter()
        .map(|row| std::str::from_utf8(row).expect("letters"))
        .collect();
    let lattice = street.ground.map.lattice().clone();
    let map = facts::CityDraft::drawn(&lattice, &drawn).expect("letters it knows");
    street.ground = ports::FakeCity::new(map.finish());
    let before = |x: i32, takes_a_sign: bool| PastePlace {
        column: i64::from(x) * 10,
        tile: Cell::new(x, 5),
        takes_a_sign,
        is_glass: false,
    };
    let mut places: Vec<PastePlace> = (1..37).map(|x| before(x, x != 34 && x != 36)).collect();
    // Of two before one tile the first counts.
    places.push(before(36, true));
    street.fronts.walls = vec![PasteWall {
        house: 0,
        is_burnt: true,
        places,
    }];
    let city = CityNow {
        map: &street.ground.map,
        today: &street.ground.today,
    };
    let may: Vec<i32> = PosterWalls::cells_for_tags(city, &street.fronts)
        .iter()
        .map(|tile| tile.x)
        .collect();
    let clear = |x: &i32| !(1..=7).contains(x) && !(17..=23).contains(x) && *x != 34 && *x != 36;
    let expected: Vec<i32> = (1..37).filter(clear).collect();
    assert_eq!(may, expected);
}
